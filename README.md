<div align="center">

# CapsSwitch

**Teleport between macOS apps with one hand — using the most wasted key on your keyboard.**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-000000?logo=apple&logoColor=white)](#quick-start)
[![Universal Binary](https://img.shields.io/badge/Arch-Apple%20Silicon%20%26%20Intel-2563eb)](#quick-start)
[![Size](https://img.shields.io/badge/Binary-~180%20KB-10b981)](#why-it-feels-so-good)
[![License: MIT](https://img.shields.io/badge/License-MIT-f97316)](LICENSE)

[English](README.md) · [简体中文](README_CN.md)

</div>

<p align="center">
  <img src="docs/keyboard-layout.svg" alt="CapsSwitch one-handed Mac keyboard and trackpad workflow" width="860" />
</p>

---

## The Everyday Friction on Mac

Think about how you actually use your Mac all day:

- Your **right hand** is on the trackpad or mouse.
- Your **left hand** rests naturally on the left side of the keyboard.
- And sitting right under your left pinky is **`Caps Lock`** — prime keyboard real estate that almost nobody uses anymore.

Yet every time you switch apps (200+ times a day), you have to break your flow:

- **`Cmd + Tab` is icon roulette.** The order constantly shifts. You press, squint at a row of tiny icons, overshoot, press back — it can *never* become muscle memory.
- **Clicking the Dock is a mouse marathon.** Drag your cursor to the bottom edge, hunt for the icon, click, drag all the way back.
- **Spotlight / Raycast interrupts your screen.** Shortcut → popup → type 3 letters → Enter. Great for launching an app once a day; exhausting for jumping back and forth every 10 seconds.
- **Right-hand shortcuts force your hand off the trackpad.** Any switcher triggered by Right Command makes you constantly bounce your right hand back and forth.

**CapsSwitch turns your idle `Caps Lock` into a dedicated, left-hand app-switching layer.**

Hold `Caps Lock` + press one letter (`Caps + F` → Browser, `Caps + V` → VS Code, `Caps + R` → Finder, `Caps + T` → Terminal).  
**Your right hand never moves. No popup flashes. You just teleport there in under 2 ms.**

| | One-Handed (Trackpad Friendly) | Fixed Muscle Memory | Zero Popup Delay | Footprint | Price |
| --- | :---: | :---: | :---: | :---: | :---: |
| **`Cmd + Tab`** | ✅ | ❌ order keeps shifting | ❌ | Built-in | Free |
| **Spotlight / Raycast** | ❌ needs typing + Enter | ❌ | ❌ | Medium–Heavy | Free / Paid |
| **Paid Switchers / Heavy Remappers** | ⚠️ often Right-Cmd or complex setup | ✅ | ✅ | 50–150 MB+ | Paid / Heavy |
| **`CapsSwitch`** | **✅ Left hand only** | **✅ 1 key = 1 app** | **✅ <2 ms** | **~180 KB / ~15 MB RAM** | **Free & Open Source** |

---

## Why It Feels So Good

- **True one-handed ergonomics** — Cover 10–15 daily apps comfortably with just your left hand while your right hand stays on the trackpad or mouse.
- **Pure muscle memory, zero visual noise** — `Caps + F` is *always* your browser, whether you have 3 apps open or 30. After two days, switching apps feels like playing a chord on a piano.
- **Customizable in 5 seconds** — Bind any key to any app with one command (`capsswitch bind f "Google Chrome"`) or edit a plain JSON file. Changes hot-reload instantly — no restart.
- **Thoughtful details out of the box**:
  - App isn't open yet? Automatically launches and focuses it.
  - App is hidden (`Cmd + H`) or buried? Unhides and brings it straight to the front.
  - App is already focused? Does nothing (so same-app window cycling stays cleanly on native `Cmd + \``).
  - Hit an unbound key while holding `Caps`? Silently ignored — no wrong app jump, no annoying macOS alert beep.
- **Featherlight & rock-solid** — A single native Swift binary (~180 KB, ~15 MB RAM, 0% idle CPU). No Electron, no kernel drivers, and it automatically self-heals after sleep/wake or reconnecting USB/Bluetooth keyboards.
- **Bonus for power users** — Optional `hyperPassthroughKeys` lets you keep specific `Caps + Key` combos as clean Hyper (`⌘⌃⌥⇧`) shortcuts for Raycast or window managers.

---

## Quick Start

> **Requirements:** macOS 14.0+ (Apple Silicon & Intel). Source install needs Xcode Command Line Tools (`xcode-select --install`).

### Option 1: Install from Source (Recommended — 1 second, no Gatekeeper warning)

```bash
git clone https://github.com/zhaoyizhang-ai/CapsSwitch.git
cd CapsSwitch
./scripts/install.sh
```

Grant Accessibility permission once so macOS allows global key interception:

```bash
capsswitch grant
```

Toggle **CapsSwitch** ON in **System Settings → Privacy & Security → Accessibility**. That's it — works immediately, auto-starts at login, no reboot needed.

### Option 2: Prebuilt Universal Binary

1. Download `CapsSwitch-v1.0.0-macos-universal.zip` from [Releases](https://github.com/zhaoyizhang-ai/CapsSwitch/releases).
2. Unzip and clear the quarantine flag (the app is ad-hoc signed without a paid Apple Developer ID):
   ```bash
   xattr -dr com.apple.quarantine CapsSwitch.app
   ```
3. Move `CapsSwitch.app` to `~/Applications/` and copy `bin/capsswitch` to `~/.local/bin/capsswitch`, then run `capsswitch grant`.

---

## Customize Your Keys

Manage bindings from the terminal anytime — everything takes effect immediately:

```bash
capsswitch bind f "Google Chrome"           # Bind by app name (auto-finds .app path)
capsswitch bind v "Visual Studio Code"      # Or pass an explicit /Applications/... path
capsswitch unbind v                         # Remove a binding
capsswitch list                             # Show all active Caps + Key bindings
capsswitch edit                             # Open ~/.config/capsswitch/config.json
capsswitch status                           # Check running status, RAM, and switch count
```

Or edit `~/.config/capsswitch/config.json` directly:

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

**Supported keys:** `a`–`z`, `0`–`9`, `` ` `` `-` `=` `[` `]` `\` `;` `'` `,` `.` `/`, `tab`, `space`.

---

## Uninstall

```bash
./scripts/uninstall.sh
```

Stops the background app, removes the LaunchAgent, `.app`, and CLI, and immediately restores macOS's default `Caps Lock` key. Your config at `~/.config/capsswitch/config.json` is kept safe unless you delete it manually.

---

## Under the Hood & Privacy

<details>
<summary>How CapsSwitch works (zero third-party drivers, 100% offline)</summary>

```text
Physical Caps Lock (0x700000039)
        │  macOS built-in hidutil mapping (auto-refreshed on wake & keyboard hotplug)
        ▼
     F18 (keyCode 79)
        │  Level-0 CGEventTap (cghidEventTap, headInsert)
        ▼
  ┌─ Bound key (e.g. F)   ──▶ Swallow event + NSRunningApplication.activate (<2ms)
  ├─ hyperPassthroughKeys ──▶ Attach clean left-Hyper flags (⌘⌃⌥⇧) and forward
  └─ Any other key        ──▶ Swallow silently (zero accidental triggers)
```

- **Zero network access, zero telemetry, zero keystroke logging.** CapsSwitch only inspects keycodes in memory while `Caps Lock` is held.
- **Anti-stuck protection:** Automatically resets modifier state on sleep/wake/lock and verifies physical key state if a hold exceeds 250 ms.

</details>

---

## License

[MIT](LICENSE) © 2026 Zhaoyi Zhang
