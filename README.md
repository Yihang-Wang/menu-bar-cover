# Menu Bar Cover

A tiny macOS overlay for cleaning up your menu bar during screen recording, screen sharing, presentations, screenshots, and focused work.

Menu Bar Cover places a clean, color-matched strip over a selected part of your own menu bar. It is useful when transient status icons, meeting indicators, recording indicators, sync icons, or app menu-bar items make a recording or shared screen look messy.

It also includes an optional **Subtitle Cover** mode for language learners who want to hide hardcoded subtitles while practicing listening.

## Why

macOS menu bars can get noisy during recordings and meetings:

- microphone, camera, recording, meeting, and sync indicators appear temporarily;
- menu-bar apps can reveal private workflows or distract viewers;
- screenshots and demos look cleaner when the top-right status area is quiet;
- hardcoded subtitles can distract from listening practice.

Menu Bar Cover is a local visual overlay. It does not disable macOS privacy indicators, change system permissions, read your screen, record audio/video, inspect pixels, upload data, or modify other apps.

## Features

- **Menu Bar Cover mode**: the default mode for cleaning up top-right menu-bar distractions.
- **Horizontal-only adjustment**: move left/right and resize width without drifting off the menu bar.
- **Click-through lock**: when locked, mouse clicks pass through to the app or menu bar underneath.
- **Global shortcuts**: show/hide, lock/unlock, mode switch, move, and resize quickly.
- **Subtitle Cover mode**: an optional black bar for covering hardcoded subtitles in videos.
- **No screen recording permission**: the app uses a fixed visual overlay and does not capture the screen.
- **No network access or analytics**: everything runs locally on your Mac.
- **Menu-bar app**: no Dock icon; control it from the `MB` menu-bar item.

## Search Keywords

English keywords:

`menu bar cover`, `menubar cover`, `recording cover`, `screen recording cover`, `screen recording overlay`, `recording overlay`, `microphone indicator cover`, `camera indicator cover`, `presentation overlay`, `screen sharing overlay`, `menu bar cleanup`, `menu bar hider`, `menu bar mask`, `focus overlay`, `subtitle cover`, `caption cover`, `hardcoded subtitle cover`

中文关键词：

`菜单栏遮挡`, `菜单栏图标遮挡`, `录屏遮挡`, `录音图标遮挡`, `麦克风图标遮挡`, `摄像头图标遮挡`, `屏幕共享遮挡`, `演示遮挡`, `截图遮挡`, `状态栏遮挡`, `专注遮挡`, `字幕遮挡`, `硬字幕遮挡`, `英文听力字幕遮挡`

## Shortcuts

| Shortcut | Action |
|---|---|
| `Cmd + Option + B` | Show or hide the current cover |
| `Cmd + Option + L` | Lock or unlock click-through mode |
| `Cmd + Option + M` | Switch Menu Bar Cover / Subtitle Cover |
| `Cmd + Option + Left/Right` | Make the cover narrower or wider |
| `Cmd + Option + Shift + Left/Right` | Move Menu Bar Cover left or right |
| `Cmd + Option + Up/Down` | Move Subtitle Cover up or down |
| `Cmd + Option + Shift + Up/Down` | Change Subtitle Cover height |
| `Cmd + Option + ?` | Show the quick guide |

## Install

Download the latest release from the [Releases](../../releases) page.

Recommended files:

- `Menu-Bar-Cover-vX.Y.Z.dmg`: drag the app into Applications.
- `Menu-Bar-Cover-Installer-vX.Y.Z.pkg`: installer fallback, useful if your Mac shows a quarantine warning after downloading or receiving the app from a chat app.
- `Menu-Bar-Cover-vX.Y.Z.app.zip`: app-only fallback.

See [INSTALL.md](docs/INSTALL.md) for details.

## Build From Source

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
./scripts/package-release.sh 0.1.0
```

## Privacy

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

## Notes

- This is a local utility for the user's own screen.
- It does not remove, disable, or bypass macOS privacy indicators.
- It only draws a user-controlled overlay above the desktop.
- Some DRM or unusual full-screen apps may block overlays.
- Current menu-bar color tuning is optimized for a light pink/purple Steel-style macOS menu bar.

## License

MIT License. See [LICENSE](LICENSE).
