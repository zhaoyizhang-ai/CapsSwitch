# CapsSwitch

**Turn your idle `Caps Lock` key into a zero-latency, one-handed app switcher for macOS.**

[English](README.md) | [简体中文](README_CN.md)

![CapsSwitch Workflow](docs/keyboard-layout.svg)

---

## Why CapsSwitch?

On a Mac, your most common posture is **right hand on the trackpad/mouse, left hand resting on the left half of the keyboard**.

Meanwhile, `Caps Lock` sits on the single most ergonomic spot under your left pinky — and with modern input methods, it is almost never used.

Traditional app switching breaks that flow:

| Method | Friction |
| --- | --- |
| **`Cmd + Tab`** | App order constantly shifts; you have to press repeatedly and visually scan icons. No fixed muscle memory. |
| **Spotlight / Raycast** | Requires opening a launcher, typing letters, and pressing Enter (3–5 keystrokes + visual interruption). |
| **`rcmd` / `HyperKey + rcmd`** | Default Right-Command forces your right hand off the trackpad; chaining third-party `HyperKey` + `rcmd` + `wake-watcher` wastes ~100 MB+ RAM and frequently drops hooks when two event taps race. |
| **`CapsSwitch`** | **One native Swift binary (~180 KB, ~15 MB RAM).** Hold `Caps Lock` + a fixed letter (`Caps + F` → Chrome, `Caps + V` → VS Code, `Caps + R` → Finder) with your left hand only. **Zero popup, zero latency, deterministic muscle memory, 100% free & open source.** |

---

## Key Features

- **One-handed ergonomics**: Reach your entire daily toolkit with your left hand while your right hand stays on the trackpad.
- **Deterministic & instant**: Direct `NSRunningApplication.activate` handoff (<2 ms) — no UI overlay, no dynamic MRU reordering.
- **Zero third-party dependencies**: Single-file native Swift (`Cocoa` + `CGEventTap` + `IOKit`), compiled locally in ~1 second.
- **Level-0 event interception**: Runs at `cghidEventTap` (head-insert) with kernel-level `hidutil` (`Caps Lock -> F18`), so it never fights other apps or drops silently.
- **Self-healing across sleep & external keyboards**: Automatically re-applies `hidutil` on wake, screen unlock, and USB/Bluetooth keyboard hotplug (`IOHIDManager`), plus an anti-stuck key watchdog.
- **Smart activation behavior**:
  - App not running → launches and brings it to front.
  - App hidden (`Cmd + H`) or in background → unhides and focuses immediately.
  - App already frontmost → does nothing (use native `Cmd + \`` to cycle windows of the same app).
  - Unbound key while holding `Caps` → silently swallowed (no accidental app jumps, no macOS alert beep).
- **Live hot-reload & simple CLI**: Edit `~/.config/capsswitch/config.json` or run `capsswitch bind` — takes effect immediately with no restart.
- **Optional Hyper passthrough**: Reserve specific keys in `hyperPassthroughKeys` to forward clean `Cmd+Ctrl+Opt+Shift` (Hyper) shortcuts to Raycast or window managers.

---

## Quick Start

### Requirements

- macOS 14.0+ (Apple Silicon & Intel supported)
- Xcode Command Line Tools (`xcode-select --install`) for source installation

### Option 1: Install from Source (Recommended — no Gatekeeper warning)

```bash
git clone https://github.com/zhaoyizhang-ai/CapsSwitch.git
cd CapsSwitch
./scripts/install.sh
```

Then grant Accessibility permission once:

```bash
capsswitch grant
```

Toggle **CapsSwitch** ON in **System Settings → Privacy & Security → Accessibility**. It activates immediately — no reboot required.

### Option 2: Prebuilt Universal Binary (GitHub Releases)

1. Download `CapsSwitch-v1.0.0-macos-universal.zip` from [Releases](https://github.com/zhaoyizhang-ai/CapsSwitch/releases).
2. Unzip and remove the macOS quarantine attribute (since the app is ad-hoc signed without a paid Apple Developer certificate):
   ```bash
   xattr -dr com.apple.quarantine CapsSwitch.app
   ```
3. Move `CapsSwitch.app` to `~/Applications/` and copy `bin/capsswitch` to `~/.local/bin/capsswitch`, then run `capsswitch grant`.

---

## Configuration & CLI

Your bindings live in `~/.config/capsswitch/config.json` and hot-reload automatically:

```json
{
  "bindings": {
    "f": "/Applications/Google Chrome.app",
    "e": "/Applications/Safari.app",
    "r": "/System/Library/CoreServices/Finder.app",
    "t": "/System/Applications/Utilities/Terminal.app",
    "v": "/Applications/Visual Studio Code.app",
    "c": "/System/Applications/Notes.app",
    "w": "/System/Applications/Preview.app",
    "m": "/System/Applications/Music.app"
  },
  "hyperPassthroughKeys": []
}
```

Or manage everything from the terminal with `capsswitch`:

```bash
capsswitch status                              # Show PID, RAM usage, tap level, and switch count
capsswitch list                                # List all active Caps + Key bindings
capsswitch bind g "Visual Studio Code"         # Bind by app name (auto-resolves .app path)
capsswitch bind s "/Applications/Slack.app"    # Or bind by explicit .app path
capsswitch unbind s                            # Remove a binding
capsswitch edit                                # Open config.json in your editor
capsswitch restart                             # Restart background daemon
```

### Supported Keys

All letters `a`–`z`, digits `0`–`9`, punctuation `` ` `` `-` `=` `[` `]` `\` `;` `'` `,` `.` `/`, plus `tab` and `space`.

---

## How It Works

```text
Physical Caps Lock (0x700000039)
        │  macOS kernel hidutil mapping (auto-maintained on wake & keyboard hotplug)
        ▼
     F18 (keyCode 79)
        │  Level-0 CGEventTap (cghidEventTap, headInsert)
        ▼
  ┌─ Bound key (e.g. F)   ──▶ Swallow keyDown/keyUp + NSRunningApplication.activate (<2ms)
  ├─ hyperPassthroughKeys ──▶ Inject clean left-Hyper flags (⌘⌃⌥⇧) and pass through
  └─ Any other key        ──▶ Swallow silently (zero accidental triggers)
```

---

## Uninstall

```bash
./scripts/uninstall.sh
```

This stops the background daemon, removes the LaunchAgent, app bundle, and CLI, and restores macOS's default `Caps Lock` behavior via `hidutil`. Your `~/.config/capsswitch/config.json` is preserved unless you delete it manually.

---

## FAQ

**Q: Why not use Karabiner-Elements?**  
Karabiner installs a virtual HID kernel driver extension and consumes significantly more resources. CapsSwitch uses only built-in macOS APIs (`hidutil` + `CGEventTap` + `IOHIDManager`) in ~500 lines of Swift with zero driver extensions.

**Q: What if I accidentally leave Caps Lock stuck after waking from sleep?**  
CapsSwitch listens to sleep/wake/screen-lock notifications to reset state and also verifies physical key state (`CGEventSource.keyState`) if a hold lasts longer than 250 ms, so keys can never get stuck.

**Q: Does CapsSwitch collect any keystrokes or connect to the network?**  
No. It makes zero network requests, writes no keystroke logs, and only inspects keycodes in memory while `Caps Lock` is held.

---

## License

[MIT](LICENSE) © 2026 Zhaoyi Zhang
