<div align="center">

# CapsSwitch

**用 Mac 键盘上最闲置的 `Caps Lock`，实现右手不离触控板的单手秒切应用。**

[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-000000?logo=apple&logoColor=white)](#快速开始)
[![Universal Binary](https://img.shields.io/badge/架构-Apple%20Silicon%20%26%20Intel-2563eb)](#快速开始)
[![Size](https://img.shields.io/badge/体积-~180%20KB-10b981)](#为什么用两天就回不去了)
[![License: MIT](https://img.shields.io/badge/License-MIT-f97316)](LICENSE)

[English](README.md) · [简体中文](README_CN.md)

</div>

<p align="center">
  <img src="docs/keyboard-layout.svg" alt="CapsSwitch 单手秒切应用键位与触控板工作流示意" width="860" />
</p>

---

## Mac 上每天重复 200 次的小痛点

想想你平时用 Mac 最高频的姿势：

- **右手**一直在触控板或鼠标上（滚动、点选、看文档）；
- **左手**自然搭在键盘左半区；
- 而左手小指正下方、位置最顺手的 **`Caps Lock`（大写锁定）键**，在现在的输入法习惯下几乎彻底闲置，一天按不了两次。

与此同时，你每天要在浏览器、编辑器、终端、聊天软件、Finder 之间切几百次，现有的办法却总在打断节奏：

- **`Cmd + Tab` 像抽盲盒**：应用顺序一直在变，每次都要按几下、盯着一排图标找、按过了还得退回来，**永远形成不了肌肉记忆**。
- **点程序坞（Dock）费手腕**：光标要拖到屏幕底端、找图标、点一下，再拖回工作区。
- **Spotlight / Raycast 步骤多**：快捷键唤起弹窗 → 遮挡视线 → 敲两三个字母 → 回车。偶尔启动软件很爽，每 10 秒切一次应用就很累。
- **右修饰键切换器打断右手**：不少切换工具默认用右 `Command`，每次切软件右手都得从触控板挪回键盘。

**CapsSwitch 把这块最黄金却最闲置的 `Caps Lock`，改造成你的「左手单手应用直达层」。**

按住 `Caps Lock` + 顺手的左手字母（例如 `Caps + F` 进浏览器、`Caps + V` 进 VS Code、`Caps + R` 进 Finder、`Caps + T` 进终端）——  
**右手全程不离触控板，没有弹窗、没有动画、不用眼睛找，2 毫秒内直接瞬移过去。**

| 切换方式 | 右手不离触控板 | 固定肌肉记忆 | 无弹窗零延迟 | 资源占用 | 价格 |
| --- | :---: | :---: | :---: | :---: | :---: |
| **`Cmd + Tab`** | ✅ | ❌ 顺序一直变 | ❌ | 系统自带 | 免费 |
| **Spotlight / Raycast** | ❌ 要敲字 + 回车 | ❌ | ❌ | 中等偏高 | 免费 / 付费 |
| **付费切换器 / 重型改键工具** | ⚠️ 常见右 Command 或配置繁琐 | ✅ | ✅ | 50–150 MB+ | 付费 / 较重 |
| **`CapsSwitch`** | **✅ 纯左手完成** | **✅ 一键一应用** | **✅ <2 ms** | **~180 KB / ~15 MB 内存** | **免费开源** |

---

## 为什么用两天就回不去了

- **真正的单手高效姿态** — 左手轻松覆盖 `Q W E R T / A S D F / Z X C V` 十几个高频软件，右手始终停在触控板或鼠标上。
- **纯粹的肌肉记忆，零视觉打扰** — 不管开了 3 个还是 30 个软件，`Caps + F` 永远是浏览器。适应两天后，切应用就像弹琴按和弦一样不经大脑。
- **5 秒完全自定义，改完即生效** — 一行命令就能把任意字母绑到任意 App（`capsswitch bind f "Google Chrome"`），也可以直接编辑纯文本 JSON，保存立刻生效，无需重启。
- **所有细节都替你想好了**：
  - 软件还没打开？按一下直接自动启动并置顶；
  - 软件被 `Cmd + H` 隐藏或在后台？瞬间唤醒置顶；
  - 软件已经在最前面？保持不动（同应用多窗口切换留给原生的 `Cmd + \``）；
  - 按住 `Caps` 时不小心碰了没绑定的键？静默吞掉，不会乱跳软件，也不会发出刺耳的系统报错声。
- **极致轻量、久用不掉链子** — 单文件原生 Swift 编译（~180 KB、内存仅 ~15 MB、闲置 0% CPU），无需装任何内核驱动；电脑合盖休眠唤醒、插拔外接/蓝牙键盘都会自动恢复映射。
- **进阶留白** — 如果你还想保留少数几个 `Caps + 字母` 给 Raycast 或窗口管理软件当 Hyper 组合键（`⌘⌃⌥⇧`），写进 `hyperPassthroughKeys` 即可透传。

---

## 快速开始

> **环境要求**：macOS 14.0+（同时支持 Apple Silicon 与 Intel）。源码编译安装需具备 Xcode Command Line Tools（如未安装，先执行 `xcode-select --install`）。

### 方式一：源码一键安装（推荐，1 秒编完，无 Gatekeeper 弹窗）

```bash
git clone https://github.com/zhaoyizhang-ai/CapsSwitch.git
cd CapsSwitch
./scripts/install.sh
```

随后授予一次「辅助功能」权限，允许拦截全局快捷键：

```bash
capsswitch grant
```

在弹出的 **系统设置 → 隐私与安全性 → 辅助功能** 中打开 **CapsSwitch** 开关即可——立即生效，并已配好开机自启，无需重启。

### 方式二：下载预编译通用包

1. 前往 [Releases](https://github.com/zhaoyizhang-ai/CapsSwitch/releases) 下载 `CapsSwitch-v1.0.0-macos-universal.zip`。
2. 解压并移除隔离属性（开源项目未购买付费 Apple 开发者证书公证）：
   ```bash
   xattr -dr com.apple.quarantine CapsSwitch.app
   ```
3. 将 `CapsSwitch.app` 放到 `~/Applications/`，把 `bin/capsswitch` 复制到 `~/.local/bin/capsswitch`，然后运行 `capsswitch grant` 授权即可。

---

## 随手自定义键位

随时在终端里增删改查，热重载免重启：

```bash
capsswitch bind f "Google Chrome"           # 直接写软件名即可，自动定位 .app 路径
capsswitch bind v "Visual Studio Code"      # 也支持传完整 /Applications/... 路径
capsswitch unbind v                         # 删除某个绑定
capsswitch list                             # 查看当前全部 Caps + 字母 绑定
capsswitch edit                             # 打开 ~/.config/capsswitch/config.json
capsswitch status                           # 查看运行状态、内存占用与切换次数
```

或直接编辑 `~/.config/capsswitch/config.json`：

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

**支持绑定的按键**：全部字母 `a`–`z`、数字 `0`–`9`、标点 `` ` `` `-` `=` `[` `]` `\` `;` `'` `,` `.` `/`，以及 `tab` 和 `space`。

---

## 一键卸载

```bash
./scripts/uninstall.sh
```

自动停止后台进程、清理开机自启、移除应用与命令行，并立刻恢复系统默认的 `Caps Lock` 功能。你的配置文件 `~/.config/capsswitch/config.json` 会保留，需要彻底删除再手动删掉即可。

---

## 实现原理与隐私说明

<details>
<summary>展开查看底层实现（免驱动、纯本地、零联网）</summary>

```text
物理 Caps Lock (0x700000039)
        │  macOS 内置 hidutil 映射（唤醒及键盘热插拔时自动维护）
        ▼
     F18 (keyCode 79)
        │  第 0 层 CGEventTap (cghidEventTap, headInsert)
        ▼
  ┌─ 已绑定键位（如 F）    ──▶ 吞掉按键事件 + NSRunningApplication.activate (<2ms 切焦)
  ├─ hyperPassthroughKeys ──▶ 附加干净的左 Hyper 修饰键 (⌘⌃⌥⇧) 透传
  └─ 其他未绑定键位        ──▶ 静默吞掉（不误触、不弹系统提示音）
```

- **零联网、零遥测、零按键日志**：程序只在按住 `Caps Lock` 时在内存里匹配键位，绝不记录你的打字内容。
- **防卡键机制**：监听睡眠/唤醒/锁屏事件自动重置状态，按住超过 250 ms 时自动校验物理按键状态，杜绝卡键。

</details>

---

## 开源协议

[MIT](LICENSE) © 2026 Zhaoyi Zhang
