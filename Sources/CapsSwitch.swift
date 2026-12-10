import Cocoa
import ApplicationServices
import CoreGraphics
import IOKit
import IOKit.hid
import Darwin

// MARK: - Metadata & Paths

let appVersion = "1.0.0"

func realHomeDir() -> String {
    if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
        return String(cString: dir)
    }
    return NSHomeDirectory()
}

let homePath = realHomeDir()
let configDirPath = homePath + "/.config/capsswitch"
let configPath = configDirPath + "/config.json"
let dataDirPath = homePath + "/.local/share/capsswitch"
let stateFilePath = dataDirPath + "/state.json"
let axPromptedFilePath = dataDirPath + "/.ax_prompted"

let f18KeyCode: Int64 = 79
let capsLockKeyCode: Int64 = 57

// Virtual KeyCode -> lowercase key name (Mac ANSI QWERTY)
let keyCodeToName: [Int64: String] = [
    0: "a", 1: "s", 2: "d", 3: "f", 4: "h", 5: "g", 6: "z", 7: "x",
    8: "c", 9: "v", 11: "b", 12: "q", 13: "w", 14: "e", 15: "r",
    16: "y", 17: "t", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5",
    24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0", 30: "]", 31: "o",
    32: "u", 33: "[", 34: "i", 35: "p", 37: "l", 38: "j", 39: "'",
    40: "k", 41: ";", 42: "\\", 43: ",", 44: "/", 45: "n", 46: "m", 47: ".",
    48: "tab", 49: "space", 50: "`"
]

// Left-side hardware modifier flags + standard modifier flags for optional Hyper passthrough
let leftHyperRawMask: UInt64 =
    CGEventFlags.maskCommand.rawValue |
    CGEventFlags.maskControl.rawValue |
    CGEventFlags.maskAlternate.rawValue |
    CGEventFlags.maskShift.rawValue |
    0x00000008 | // NX_DEVICELCMDKEYMASK
    0x00000020 | // NX_DEVICELALTKEYMASK
    0x00000001 | // NX_DEVICELCTLKEYMASK
    0x00000002   // NX_DEVICELSHIFTKEYMASK

struct AppTarget {
    let path: String
    let url: URL
    let bundleId: String?
}

struct ConfigFile: Codable {
    var bindings: [String: String]
    var hyperPassthroughKeys: [String]?
}

// MARK: - Runtime Engine

final class SwitchEngine {
    var targets: [String: AppTarget] = [:]
    var passthroughKeys: Set<String> = []
    var lastConfigMtime: TimeInterval = 0
    var lastConfigCheckMonoUs: UInt64 = 0

    var capsHeld: Bool = false
    var capsDownMonoUs: UInt64 = 0
    var swallowedKeyCodes: Set<Int64> = []
    var emittedHyperModDown: Bool = false

    var tapPort: CFMachPort? = nil
    var tapLevelName: String = "none"
    var status: String = "starting"
    var switchCount: Int64 = 0
    var stateDirty: Bool = false
    var startedEpochMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)

    private var hidManager: IOHIDManager? = nil
    private var pendingHidutilWork: DispatchWorkItem? = nil

    init() {
        try? FileManager.default.createDirectory(
            atPath: dataDirPath,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        ensureStarterConfigIfMissing()
        reloadConfigIfNeeded(force: true)
    }

    private func ensureStarterConfigIfMissing() {
        let fm = FileManager.default
        if fm.fileExists(atPath: configPath) { return }
        try? fm.createDirectory(atPath: configDirPath, withIntermediateDirectories: true)
        let starter = """
        {
          "bindings": {
            "e": "/Applications/Safari.app",
            "r": "/System/Library/CoreServices/Finder.app",
            "t": "/System/Applications/Utilities/Terminal.app",
            "c": "/System/Applications/Notes.app",
            "w": "/System/Applications/Preview.app"
          },
          "hyperPassthroughKeys": []
        }
        """
        try? starter.write(toFile: configPath, atomically: true, encoding: .utf8)
        fputs("[capsswitch] Created starter config at \(configPath)\n", stderr)
    }

    func reloadConfigIfNeeded(force: Bool = false) {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: configPath),
              let mtime = (attrs[.modificationDate] as? Date)?.timeIntervalSince1970 else {
            return
        }
        if !force && mtime == lastConfigMtime {
            return
        }
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: configPath)),
              let parsed = try? JSONDecoder().decode(ConfigFile.self, from: data) else {
            fputs("[capsswitch] Failed to parse \(configPath)\n", stderr)
            return
        }

        var newTargets: [String: AppTarget] = [:]
        for (rawKey, appPath) in parsed.bindings {
            let k = rawKey.lowercased()
            let expanded = appPath.hasPrefix("~/")
                ? homePath + String(appPath.dropFirst(1))
                : appPath
            let url = URL(fileURLWithPath: expanded)
            let bid = Bundle(url: url)?.bundleIdentifier
            newTargets[k] = AppTarget(path: expanded, url: url, bundleId: bid)
        }
        targets = newTargets
        passthroughKeys = Set((parsed.hyperPassthroughKeys ?? []).map { $0.lowercased() })
        lastConfigMtime = mtime
        stateDirty = true
        fputs("[capsswitch] Loaded \(targets.count) app bindings from \(configPath)\n", stderr)
    }

    func resetKeyState() {
        capsHeld = false
        swallowedKeyCodes.removeAll()
        if emittedHyperModDown {
            emittedHyperModDown = false
            postCleanModifierRelease()
        }
    }

    func postCleanModifierRelease() {
        guard let src = CGEventSource(stateID: .hidSystemState),
              let ev = CGEvent(keyboardEventSource: src, virtualKey: 55, keyDown: false) else {
            return
        }
        ev.type = .flagsChanged
        ev.flags = []
        ev.post(tap: .cghidEventTap)
    }

    // Apply kernel hidutil CapsLock (0x39) -> F18 (0x6D) mapping asynchronously
    func scheduleHidutilApply(delay: TimeInterval = 0.05) {
        pendingHidutilWork?.cancel()
        let work = DispatchWorkItem {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
            proc.arguments = [
                "property", "--set",
                "{\"UserKeyMapping\":[{\"HIDKeyboardModifierMappingSrc\":0x700000039,\"HIDKeyboardModifierMappingDst\":0x70000006D}]}"
            ]
            proc.standardOutput = FileHandle.nullDevice
            proc.standardError = FileHandle.nullDevice
            try? proc.run()
        }
        pendingHidutilWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    // Watch USB / Bluetooth keyboard connections so hidutil mapping never drops on reconnect
    func setupHIDDeviceHotplugWatcher() {
        guard hidManager == nil else { return }
        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matches: [[String: Any]] = [
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard],
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: kHIDUsage_GD_Keypad]
        ]
        IOHIDManagerSetDeviceMatchingMultiple(mgr, matches as CFArray)
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(mgr, { context, _, _, _ in
            guard let context = context else { return }
            let engine = Unmanaged<SwitchEngine>.fromOpaque(context).takeUnretainedValue()
            engine.scheduleHidutilApply(delay: 0.25)
        }, ctx)
        IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
        hidManager = mgr
    }

    func activateTarget(_ target: AppTarget) {
        // 1) If already frontmost -> do nothing (use Cmd+` to cycle same-app windows)
        if let front = NSWorkspace.shared.frontmostApplication {
            if let bid = target.bundleId, front.bundleIdentifier == bid {
                return
            }
            if front.bundleURL?.standardizedFileURL == target.url.standardizedFileURL {
                return
            }
        }

        // 2) Finder: openApplication focuses existing Finder windows, or opens one if none exist
        if target.bundleId == "com.apple.finder" {
            let cfg = NSWorkspace.OpenConfiguration()
            cfg.activates = true
            NSWorkspace.shared.openApplication(at: target.url, configuration: cfg, completionHandler: nil)
            return
        }

        // 3) Fast non-blocking path if target app is already running (<2ms direct WindowServer focus)
        var runningApp: NSRunningApplication? = nil
        if let bid = target.bundleId {
            runningApp = NSRunningApplication.runningApplications(withBundleIdentifier: bid)
                .first(where: { !$0.isTerminated })
        }
        if runningApp == nil {
            runningApp = NSWorkspace.shared.runningApplications.first(where: {
                !$0.isTerminated && $0.bundleURL?.standardizedFileURL == target.url.standardizedFileURL
            })
        }

        if let app = runningApp {
            if app.isHidden {
                app.unhide()
            }
            // rawValue 2 == activateIgnoringOtherApps for instant background focus handoff
            _ = app.activate(options: NSApplication.ActivationOptions(rawValue: 2))
            return
        }

        // 4) Not running yet -> launch and focus asynchronously
        let cfg = NSWorkspace.OpenConfiguration()
        cfg.activates = true
        NSWorkspace.shared.openApplication(at: target.url, configuration: cfg, completionHandler: nil)
    }

    func writeState() {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let axOk = AXIsProcessTrusted()
        stateDirty = false
        let escapedConfigPath = configPath
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let json = """
        {
          "version": "\(appVersion)",
          "pid": \(getpid()),
          "status": "\(status)",
          "accessibility_granted": \(axOk),
          "tap_level": "\(tapLevelName)",
          "bindings_count": \(targets.count),
          "switch_count": \(switchCount),
          "started_epoch_ms": \(startedEpochMs),
          "updated_epoch_ms": \(nowMs),
          "config_path": "\(escapedConfigPath)"
        }
        """
        try? json.write(toFile: stateFilePath, atomically: true, encoding: .utf8)
    }
}

// Check CLI flags before initializing SwitchEngine (avoid filesystem side effects)
let cliArgs = CommandLine.arguments
if cliArgs.contains("--version") || cliArgs.contains("-v") {
    print("CapsSwitch \(appVersion)")
    exit(0)
}
if cliArgs.contains("--check-permission") {
    let ok = AXIsProcessTrusted()
    print(ok ? "granted" : "denied")
    exit(ok ? 0 : 1)
}

nonisolated(unsafe) let gEngine = SwitchEngine()

// MARK: - Level-0 CGEventTap Callback

let tapCallback: CGEventTapCallBack = { (_, type, event, _) -> Unmanaged<CGEvent>? in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        gEngine.resetKeyState()
        if let port = gEngine.tapPort {
            CGEvent.tapEnable(tap: port, enable: true)
        }
        return Unmanaged.passUnretained(event)
    }

    let code = event.getIntegerValueField(.keyboardEventKeycode)
    let monoUs = event.timestamp / 1000

    // Self-heal if an unmapped CapsLock event ever leaks before hidutil finishes on a new keyboard
    if type == .flagsChanged && code == capsLockKeyCode {
        gEngine.scheduleHidutilApply(delay: 0.01)
        return nil
    }

    // Intercept physical Caps Lock (mapped by hidutil to F18 = keyCode 79)
    if code == f18KeyCode {
        if type == .keyDown {
            if !gEngine.capsHeld {
                gEngine.capsHeld = true
                gEngine.capsDownMonoUs = monoUs
                // Hot-check config mtime at most once per second on Caps press
                if monoUs >= gEngine.lastConfigCheckMonoUs && (monoUs - gEngine.lastConfigCheckMonoUs > 1_000_000) {
                    gEngine.lastConfigCheckMonoUs = monoUs
                    gEngine.reloadConfigIfNeeded()
                }
            }
            return nil
        } else if type == .keyUp {
            gEngine.resetKeyState()
            return nil
        }
    }

    // Always swallow matching keyUp for any key whose keyDown we consumed (even if Caps released first)
    if type == .keyUp && gEngine.swallowedKeyCodes.remove(code) != nil {
        return nil
    }

    guard gEngine.capsHeld else {
        return Unmanaged.passUnretained(event)
    }

    // Anti-stuck safeguard: if >250ms elapsed since F18 down, verify physical F18 key is genuinely still held
    if monoUs >= gEngine.capsDownMonoUs && (monoUs - gEngine.capsDownMonoUs > 250_000) {
        if !CGEventSource.keyState(.hidSystemState, key: CGKeyCode(f18KeyCode)) {
            gEngine.resetKeyState()
            return Unmanaged.passUnretained(event)
        }
    }

    guard type == .keyDown || type == .keyUp else {
        return Unmanaged.passUnretained(event)
    }

    guard let name = keyCodeToName[code] else {
        return nil
    }

    // 1) Bound app switch key -> swallow event & switch immediately
    if let target = gEngine.targets[name] {
        if type == .keyDown {
            gEngine.swallowedKeyCodes.insert(code)
            let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
            if !isRepeat {
                gEngine.switchCount += 1
                gEngine.stateDirty = true
                DispatchQueue.main.async {
                    gEngine.activateTarget(target)
                }
            }
        }
        return nil
    }

    // 2) Optional Hyper passthrough key -> attach clean left-Hyper flags
    if gEngine.passthroughKeys.contains(name) {
        gEngine.emittedHyperModDown = true
        let merged = event.flags.rawValue | leftHyperRawMask
        event.flags = CGEventFlags(rawValue: merged)
        return Unmanaged.passUnretained(event)
    }

    // 3) Unbound key while Caps held -> swallow silently (no accidental app switch, no macOS alert beep)
    if type == .keyDown {
        gEngine.swallowedKeyCodes.insert(code)
    }
    return nil
}

func tryActivateTap() -> Bool {
    if gEngine.tapPort != nil { return true }

    guard AXIsProcessTrusted() else {
        if gEngine.status != "waiting_accessibility" {
            gEngine.status = "waiting_accessibility"
            gEngine.writeState()
        }
        if !FileManager.default.fileExists(atPath: axPromptedFilePath) {
            FileManager.default.createFile(atPath: axPromptedFilePath, contents: Data())
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(opts)
        }
        return false
    }

    let mask: CGEventMask =
        (1 << CGEventType.keyDown.rawValue) |
        (1 << CGEventType.keyUp.rawValue) |
        (1 << CGEventType.flagsChanged.rawValue)

    // Prefer Level 0 (.cghidEventTap) so nothing at Session level can race ahead
    var level = "cghidEventTap"
    var port = CGEvent.tapCreate(
        tap: .cghidEventTap,
        place: .headInsertEventTap,
        options: .defaultTap,
        eventsOfInterest: mask,
        callback: tapCallback,
        userInfo: nil
    )
    if port == nil {
        level = "cgSessionEventTap"
        port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: tapCallback,
            userInfo: nil
        )
    }

    guard let validPort = port else {
        gEngine.status = "tap_failed"
        gEngine.writeState()
        return false
    }

    let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, validPort, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    CGEvent.tapEnable(tap: validPort, enable: true)

    gEngine.tapPort = validPort
    gEngine.tapLevelName = level
    gEngine.status = "active"
    gEngine.setupHIDDeviceHotplugWatcher()
    gEngine.scheduleHidutilApply(delay: 0.05)
    gEngine.writeState()
    fputs("[capsswitch] Active at \(level) with \(gEngine.targets.count) bindings.\n", stderr)
    return true
}

// MARK: - Entry Point

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

// Sleep / Wake / Lock observers: reset key state & re-apply hidutil
let wsCenter = NSWorkspace.shared.notificationCenter
for name in [
    NSWorkspace.willSleepNotification,
    NSWorkspace.screensDidSleepNotification,
    NSWorkspace.sessionDidResignActiveNotification
] {
    wsCenter.addObserver(forName: name, object: nil, queue: .main) { _ in
        gEngine.resetKeyState()
    }
}

for name in [
    NSWorkspace.didWakeNotification,
    NSWorkspace.screensDidWakeNotification,
    NSWorkspace.sessionDidBecomeActiveNotification
] {
    wsCenter.addObserver(forName: name, object: nil, queue: .main) { _ in
        gEngine.resetKeyState()
        gEngine.scheduleHidutilApply(delay: 0.2)
        // Re-apply once more 1.5s later for Bluetooth keyboards waking slightly after the Mac
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            gEngine.scheduleHidutilApply(delay: 0.05)
        }
    }
}

signal(SIGTERM, SIG_IGN)
signal(SIGINT, SIG_IGN)
let sigTerm = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
sigTerm.setEventHandler {
    gEngine.resetKeyState()
    gEngine.status = "stopped"
    gEngine.writeState()
    exit(0)
}
sigTerm.resume()

let sigInt = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
sigInt.setEventHandler {
    gEngine.resetKeyState()
    gEngine.status = "stopped"
    gEngine.writeState()
    exit(0)
}
sigInt.resume()

// Watchdog timer: polls permission until active, keeps tap enabled, and flushes state counters
let watchdog = DispatchSource.makeTimerSource(queue: .main)
watchdog.schedule(deadline: .now() + 1.5, repeating: 2.0, leeway: .seconds(1))
watchdog.setEventHandler {
    if let port = gEngine.tapPort {
        if !CGEvent.tapIsEnabled(tap: port) {
            gEngine.resetKeyState()
            CGEvent.tapEnable(tap: port, enable: true)
        }
        if gEngine.stateDirty {
            gEngine.writeState()
        }
    } else {
        _ = tryActivateTap()
    }
}
watchdog.resume()

_ = tryActivateTap()
app.run()
