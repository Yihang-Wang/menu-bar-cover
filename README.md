# Menu Bar Cover

English | [中文](#中文)

## English

A tiny macOS overlay for cleaning up your menu bar during screen recording, screen sharing, presentations, screenshots, and focused work.

Menu Bar Cover places a clean, color-matched strip over a selected part of your own menu bar. It is useful when transient status icons, meeting indicators, recording indicators, sync icons, or app menu-bar items make a recording or shared screen look messy.

It also includes an optional **Subtitle Cover** mode for language learners who want to hide hardcoded subtitles while practicing listening.

### Why

macOS menu bars can get noisy during recordings and meetings:

- microphone, camera, recording, meeting, and sync indicators appear temporarily;
- menu-bar apps can reveal private workflows or distract viewers;
- screenshots and demos look cleaner when the top-right status area is quiet;
- hardcoded subtitles can distract from listening practice.

Menu Bar Cover is a local visual overlay. It does not disable macOS privacy indicators, change system permissions, read your screen, record audio/video, inspect pixels, upload data, or modify other apps.

### Features

- **Menu Bar Cover mode**: the default mode for cleaning up top-right menu-bar distractions.
- **Recording Wide preset**: starts just to the right of the MacBook notch and stops just before the date/time area.
- **Horizontal-only adjustment**: move left/right and resize width without drifting off the menu bar.
- **Click-through lock**: when locked, mouse clicks pass through to the app or menu bar underneath.
- **Global shortcuts**: show/hide, lock/unlock, mode switch, move, and resize quickly.
- **Subtitle Cover mode**: an optional black bar for covering hardcoded subtitles in videos.
- **No screen recording permission**: the app uses a fixed visual overlay and does not capture the screen.
- **No network access or analytics**: everything runs locally on your Mac.
- **Menu-bar and Dock controls**: use the `MB` menu-bar item, or right-click the Dock icon if the cover hides `MB`.

### Search Keywords

`menu bar cover`, `menubar cover`, `recording cover`, `screen recording cover`, `screen recording overlay`, `recording overlay`, `microphone indicator cover`, `camera indicator cover`, `presentation overlay`, `screen sharing overlay`, `menu bar cleanup`, `menu bar hider`, `menu bar mask`, `focus overlay`, `subtitle cover`, `caption cover`, `hardcoded subtitle cover`

### Shortcuts

| Shortcut | Action |
|---|---|
| `Cmd + Option + B` | Show or hide the current cover |
| `Cmd + Option + L` | Lock or unlock click-through mode |
| `Cmd + Option + M` | Switch Menu Bar Cover / Subtitle Cover |
| `Cmd + Option + Left/Right` | Make the cover narrower or wider |
| `Cmd + Option + Shift + Left/Right` | Move Menu Bar Cover left or right |
| `Cmd + Option + Up/Down` | Move Subtitle Cover up or down |
| `Cmd + Option + Shift + Up/Down` | Change Subtitle Cover height |
| `Cmd + Option + R` | Toggle the Recording Wide preset |
| `Cmd + Option + ?` | Show the quick guide |

### Install

Download the latest release from the [Releases](../../releases) page.

Recommended:

- `Menu-Bar-Cover-vX.Y.Z.dmg`: drag the app into Applications.

Fallbacks:

- `Menu-Bar-Cover-Installer-vX.Y.Z.pkg`: installer fallback, useful if your Mac shows a quarantine warning after downloading or receiving the app from a chat app.
- `Menu-Bar-Cover-vX.Y.Z.app.zip`: app-only fallback.

See [INSTALL.md](docs/INSTALL.md) for details.

### Build From Source

Requirements:

- macOS 13 or later
- Xcode Command Line Tools

Build:

```sh
./build.sh
```

Install locally:

```sh
./scripts/install-local.sh
```

Create release assets:

```sh
./scripts/package-release.sh 0.1.1
```

### Privacy

Menu Bar Cover is intentionally simple:

- no screen recording;
- no OCR;
- no microphone or camera access;
- no Accessibility permission;
- no Automation permission;
- no network access;
- no analytics;
- no file scanning.

See [PRIVACY.md](PRIVACY.md).

### Notes

- This is a local utility for the user's own screen.
- It does not remove, disable, or bypass macOS privacy indicators.
- It only draws a user-controlled overlay above the desktop.
- Some DRM or unusual full-screen apps may block overlays.
- Current menu-bar color tuning is optimized for a light pink/purple Steel-style macOS menu bar.

### License

MIT License. See [LICENSE](LICENSE).

## 中文

一个轻量的 macOS 菜单栏遮挡工具。它可以在录屏、屏幕共享、会议演示、截图和专注工作时，遮住右上角菜单栏里一小段容易分心或不想展示的状态图标。

Menu Bar Cover 会在你自己的屏幕上放一个干净、贴近菜单栏颜色的遮挡条。它适合用来整理临时出现的状态图标，例如麦克风、摄像头、录制、会议、同步、后台 app 图标等，让录屏或共享屏幕看起来更干净。

它还附带一个 **Subtitle Cover** 模式，可以用黑条遮住视频硬字幕，适合练英语听力时减少中文字幕干扰。

### 为什么做这个

macOS 的菜单栏在录屏、会议、演示时经常会变得很乱：

- 麦克风、摄像头、录制、会议、同步等临时图标会突然出现；
- 一些菜单栏 app 可能暴露私人工作流，或者让观众分心；
- 截图、演示、教程录制时，右上角状态区越干净越好；
- 看英文视频练听力时，硬字幕容易让人忍不住去看字幕。

Menu Bar Cover 只是一个本地视觉遮挡层。它不会关闭 macOS 隐私提示，不会修改系统权限，不会读取屏幕，不会录屏录音，不会识别像素，不会上传数据，也不会修改其他 app。

### 功能

- **Menu Bar Cover 模式**：默认模式，用于遮住右上角菜单栏的一段视觉干扰。
- **Recording Wide 预设**：默认从 MacBook 刘海右侧开始，到日期时间左侧结束。
- **只能横向调整**：菜单栏遮挡块只能左右移动、横向变宽变窄，不会被拖离顶部菜单栏。
- **点击穿透锁定**：锁定后，鼠标点击会穿透到下面的 app 或菜单栏。
- **全局快捷键**：快速显示/隐藏、锁定/解锁、切换模式、移动和调整大小。
- **Subtitle Cover 模式**：可选黑色字幕遮挡条，用于遮住视频硬字幕。
- **不需要屏幕录制权限**：使用固定视觉遮挡，不截屏、不录屏。
- **无网络、无统计**：所有功能都在本地运行。
- **菜单栏和 Dock 双入口**：可以用右上角 `MB` 菜单控制；如果 `MB` 被遮住，可以右键 Dock 图标操作。

### 搜索关键词

`菜单栏遮挡`, `菜单栏图标遮挡`, `录屏遮挡`, `录音图标遮挡`, `麦克风图标遮挡`, `摄像头图标遮挡`, `屏幕共享遮挡`, `演示遮挡`, `截图遮挡`, `状态栏遮挡`, `专注遮挡`, `字幕遮挡`, `硬字幕遮挡`, `英文听力字幕遮挡`, `menu bar cover`, `recording cover`, `screen recording overlay`, `microphone indicator cover`, `subtitle cover`

### 快捷键

| 快捷键 | 功能 |
|---|---|
| `Cmd + Option + B` | 显示或隐藏当前遮挡块 |
| `Cmd + Option + L` | 锁定或解锁点击穿透 |
| `Cmd + Option + M` | 切换菜单栏遮挡 / 字幕遮挡 |
| `Cmd + Option + Left/Right` | 让遮挡块变窄或变宽 |
| `Cmd + Option + Shift + Left/Right` | 左右移动菜单栏遮挡块 |
| `Cmd + Option + Up/Down` | 上下移动字幕遮挡条 |
| `Cmd + Option + Shift + Up/Down` | 调整字幕遮挡条高度 |
| `Cmd + Option + R` | 切换 Recording Wide 宽版预设 |
| `Cmd + Option + ?` | 打开快速说明 |

### 安装

从 [Releases](../../releases) 页面下载最新版。

推荐：

- `Menu-Bar-Cover-vX.Y.Z.dmg`：打开后把 app 拖进 Applications。

备用：

- `Menu-Bar-Cover-Installer-vX.Y.Z.pkg`：安装器版本。如果聊天软件、浏览器或网盘下载后出现隔离提示，可以试这个。
- `Menu-Bar-Cover-vX.Y.Z.app.zip`：只包含 app 的备用压缩包。

详细说明见 [INSTALL.md](docs/INSTALL.md)。

### 从源码构建

要求：

- macOS 13 或更新版本
- Xcode Command Line Tools

构建：

```sh
./build.sh
```

安装到本机：

```sh
./scripts/install-local.sh
```

生成 release 包：

```sh
./scripts/package-release.sh 0.1.1
```

### 隐私

Menu Bar Cover 刻意保持简单：

- 不录屏；
- 不做 OCR；
- 不访问麦克风或摄像头；
- 不需要辅助功能权限；
- 不需要自动化权限；
- 不联网；
- 不做数据统计；
- 不扫描文件。

详见 [PRIVACY.md](PRIVACY.md)。

### 说明

- 这是给用户自己屏幕使用的本地小工具。
- 它不会移除、关闭或绕过 macOS 隐私提示。
- 它只是在桌面上方画一个由用户控制的视觉遮挡层。
- 某些 DRM 或特殊全屏 app 可能会阻止浮层显示。
- 当前菜单栏颜色更适合浅粉紫 / Steel 风格的 macOS 菜单栏。

### License

MIT License. See [LICENSE](LICENSE).
