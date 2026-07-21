# Install Menu Bar Cover / 安装 Menu Bar Cover

English | [中文](#中文)

## English

### Option 1: DMG

1. Download `Menu-Bar-Cover-vX.Y.Z.dmg` from the latest release.
2. Open the DMG.
3. Drag `Menu Bar Cover.app` into `Applications`.
4. Open `Menu Bar Cover.app`.

If macOS says the developer cannot be verified, right-click the app and choose `Open`.

### Option 2: PKG installer

1. Download `Menu-Bar-Cover-Installer-vX.Y.Z.pkg`.
2. Open the installer.
3. Follow the installer steps.
4. Open `Menu Bar Cover.app` from `Applications`.

If macOS blocks the installer, right-click the `.pkg` and choose `Open`.

### If macOS says the app is damaged

This can happen with unsigned apps downloaded through browsers, chat apps, or cloud drives. The app is not necessarily damaged; macOS may have added a quarantine flag.

Try the PKG installer first. If needed, open Terminal and run:

```sh
xattr -dr com.apple.quarantine "/Applications/Menu Bar Cover.app"
open "/Applications/Menu Bar Cover.app"
```

### Uninstall

Quit Menu Bar Cover from the `MB` menu or the Dock right-click menu, then delete:

```sh
/Applications/Menu Bar Cover.app
```

Optional: remove saved settings:

```sh
defaults delete com.yihang.menubarcover
```

## 中文

### 方式一：DMG

1. 从最新版 release 下载 `Menu-Bar-Cover-vX.Y.Z.dmg`。
2. 打开 DMG。
3. 把 `Menu Bar Cover.app` 拖进 `Applications`。
4. 打开 `Menu Bar Cover.app`。

如果 macOS 提示无法确认开发者，右键点击 app，选择 `Open`。

### 方式二：PKG 安装器

1. 下载 `Menu-Bar-Cover-Installer-vX.Y.Z.pkg`。
2. 打开安装器。
3. 按安装器提示安装。
4. 从 `Applications` 打开 `Menu Bar Cover.app`。

如果 macOS 阻止打开安装器，右键点击 `.pkg`，选择 `Open`。

### 如果 macOS 提示 app 已损坏

这通常发生在未签名 app 通过浏览器、聊天软件或网盘下载之后。app 不一定真的损坏，可能只是 macOS 添加了隔离标记。

请先尝试 PKG 安装器。如果仍然打不开，可以打开 Terminal，运行：

```sh
xattr -dr com.apple.quarantine "/Applications/Menu Bar Cover.app"
open "/Applications/Menu Bar Cover.app"
```

### 卸载

从 `MB` 菜单或 Dock 右键菜单退出 Menu Bar Cover，然后删除：

```sh
/Applications/Menu Bar Cover.app
```

可选：删除保存的设置：

```sh
defaults delete com.yihang.menubarcover
```
