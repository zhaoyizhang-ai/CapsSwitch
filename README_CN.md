# CapsSwitch

**把 macOS 上几乎闲置的 `Caps Lock` 键，变成零延迟的「单手秒切应用」快捷键层。**

[English](README.md) | [简体中文](README_CN.md)

![CapsSwitch 键位示意](docs/keyboard-layout.svg)

---

## 为什么做 CapsSwitch？

使用 Mac 时，最高频的姿态是：**右手放在触控板 / 鼠标上，左手自然搭在键盘左侧**。

而左手小指正下方最顺手的 **`Caps Lock`（大写锁定）键**，在现代输入法习惯下几乎用不到，白白浪费了键盘上最黄金的位置。

常见的切换方式在高频工作流里都有明显痛点：

| 方案 | 痛点 |
| --- | --- |
| **`Cmd + Tab`** | 应用顺序一直在变，需要反复按 + 眼睛找图标，无法形成固定肌肉记忆。 |
| **Spotlight / Raycast** | 需要唤起搜索框、敲字母、按回车，至少 3–5 步且有视觉打断。 |
| **`rcmd` / `HyperKey + rcmd`** | 默认右 Command 需要把右手从触控板挪回键盘；若再叠 `HyperKey` + `rcmd` + `wake-watcher` 改到左键，不仅收费、占 100 MB+ 内存，双事件钩子还经常互抢导致突然断联。 |
| **`CapsSwitch`** | **单个原生 Swift 程序（约 180 KB，内存 ~15 MB）。** 右手不离触控板，左手单手 `Caps + 固定字母`（如 `Caps + F` 进 Chrome、`Caps + V` 进 VS Code、`Caps + R` 进 Finder）。**0 弹窗、0 延迟、确定性肌肉记忆、100% 免费开源。** |

---

## 核心特性

- **极致单手效率**：左手覆盖全部高频软件，右手全程不离开触控板 / 鼠标。
- **确定性秒切**：直接调用 `NSRunningApplication.activate` 切焦（<2 ms），没有弹窗动画，也不受切换顺序变化影响。
- **零第三方依赖**：单文件原生 Swift 实现（仅用系统 `Cocoa` + `CGEventTap` + `IOKit`），本机 1 秒编译完成。
- **第 0 层事件拦截**：结合驱动层 `hidutil`（`Caps Lock → F18`）与 `cghidEventTap` 头部拦截，稳定不断联。
- **休眠唤醒 & 外接键盘自动自愈**：监听睡眠/唤醒/锁屏及 USB/蓝牙键盘热插拔（`IOHIDManager`），自动维持映射；内置防卡键保护。
- **克制顺手的切换行为**：
  - 软件未启动 → 自动启动并置顶；
  - 软件被 `Cmd + H` 隐藏或在后台 → 自动取消隐藏并置顶；
  - 软件已在最前台 → 保持不动（同应用多窗口切换交给原生 `Cmd + \``）；
  - 按住 `Caps` 时误触未绑定键 → 静默吞掉，不会乱跳应用也不会弹系统提示音。
- **配置热重载 + 极简 CLI**：修改 `~/.config/capsswitch/config.json` 或直接运行 `capsswitch bind` 即时生效，无需重启。
- **可选 Hyper 透传**：可在 `hyperPassthroughKeys` 中为少数键保留 `⌘⌃⌥⇧` 组合键透传，方便配合 Raycast 或窗口管理软件使用。

---

## 快速安装

### 环境要求

- macOS 14.0 及以上（同时支持 Apple Silicon 和 Intel）
- 源码编译安装需已安装 Xcode Command Line Tools（如未安装执行 `xcode-select --install`）

### 方式一：源码一键安装（推荐，完全绕过 macOS Gatekeeper 弹窗）

```bash
git clone https://github.com/zhaoyizhang-ai/CapsSwitch.git
cd CapsSwitch
./scripts/install.sh
```

随后授予一次「辅助功能」权限：

```bash
capsswitch grant
```

在弹出的 **系统设置 → 隐私与安全性 → 辅助功能** 中打开 **CapsSwitch** 开关，勾选后立即生效，无需重启。

### 方式二：下载预编译通用包（GitHub Releases）

1. 前往 [Releases](https://github.com/zhaoyizhang-ai/CapsSwitch/releases) 下载 `CapsSwitch-v1.0.0-macos-universal.zip`。
2. 解压后移除隔离属性（因开源项目未购买付费 Apple 开发者证书公证）：
   ```bash
   xattr -dr com.apple.quarantine CapsSwitch.app
   ```
3. 将 `CapsSwitch.app` 拖入 `~/Applications/`，将 `bin/capsswitch` 复制到 `~/.local/bin/capsswitch`，然后运行 `capsswitch grant` 授权即可。

---

## 自定义配置与命令行

所有键位保存在 `~/.config/capsswitch/config.json`，保存后自动热加载：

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

也可以直接用 `capsswitch` 命令随时增删改查：

```bash
capsswitch status                              # 查看运行状态、内存占用、拦截层与切换次数
capsswitch list                                # 列出所有 Caps + 字母 绑定
capsswitch bind g "Visual Studio Code"         # 支持直接传软件名（自动定位 .app 路径）
capsswitch bind s "/Applications/Slack.app"    # 也支持传完整 .app 路径
capsswitch unbind s                            # 删除某个绑定
capsswitch edit                                # 用编辑器打开 config.json
capsswitch restart                             # 重启后台服务
```

### 支持绑定的按键

全部字母 `a`–`z`、数字 `0`–`9`、标点 `` ` `` `-` `=` `[` `]` `\` `;` `'` `,` `.` `/`，以及 `tab` 和 `space`。

---

## 实现原理

```text
物理 Caps Lock (0x700000039)
        │  macOS 内核 hidutil 映射（唤醒与键盘热插拔时自动维护）
        ▼
     F18 (keyCode 79)
        │  系统第 0 层 CGEventTap (cghidEventTap, headInsert)
        ▼
  ┌─ 已绑定键位（如 F）    ──▶ 吞掉按键事件 + NSRunningApplication.activate (<2ms 切焦)
  ├─ hyperPassthroughKeys ──▶ 附加干净的左 Hyper 修饰键 (⌘⌃⌥⇧) 透传给其他软件
  └─ 其他未绑定键位        ──▶ 静默吞掉（不误触、不弹系统提示音）
```

---

## 完全卸载

```bash
./scripts/uninstall.sh
```

脚本会自动停止后台进程、删除开机自启、移除 `.app` 和 CLI，并通过 `hidutil` 立即恢复系统默认的 `Caps Lock` 行为。你的配置文件 `~/.config/capsswitch/config.json` 会被保留，如需一并删除执行 `rm -rf ~/.config/capsswitch`。

---

## 常见问题

**Q：为什么不用 Karabiner-Elements？**  
Karabiner 需要安装虚拟 HID 驱动扩展且常驻资源开销较大；CapsSwitch 只使用 macOS 原生系统 API（`hidutil` + `CGEventTap` + `IOHIDManager`），约 500 行单文件 Swift，免驱、零依赖、轻量稳定。

**Q：合盖休眠或切外接键盘后会失效或卡键吗？**  
不会。程序监听了休眠/唤醒/锁屏及键盘热插拔事件会自动重刷映射，并在按住超过 250 ms 时校验物理按键状态，防止卡键。

**Q：会记录打字内容或联网吗？**  
完全不会。零网络请求、不记录任何按键日志，只在按住 `Caps Lock` 时在内存里匹配快捷键。

---

## 开源协议

[MIT](LICENSE) © 2026 Zhaoyi Zhang
