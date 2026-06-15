# Install Menu Bar Cover

## Option 1: DMG

1. Download `Menu-Bar-Cover-vX.Y.Z.dmg` from the latest release.
2. Open the DMG.
3. Drag `Menu Bar Cover.app` into `Applications`.
4. Open `Menu Bar Cover.app`.

If macOS says the developer cannot be verified, right-click the app and choose `Open`.

## Option 2: PKG installer

1. Download `Menu-Bar-Cover-Installer-vX.Y.Z.pkg`.
2. Open the installer.
3. Follow the installer steps.
4. Open `Menu Bar Cover.app` from `Applications`.

If macOS blocks the installer, right-click the `.pkg` and choose `Open`.

## If macOS says the app is damaged

This can happen with unsigned apps downloaded through browsers, chat apps, or cloud drives. The app is not necessarily damaged; macOS may have added a quarantine flag.

Try the PKG installer first. If needed, open Terminal and run:

```sh
xattr -dr com.apple.quarantine "/Applications/Menu Bar Cover.app"
open "/Applications/Menu Bar Cover.app"
```

## Uninstall

Quit Menu Bar Cover from the `MB` menu, then delete:

```sh
/Applications/Menu Bar Cover.app
```

Optional: remove saved settings:

```sh
defaults delete com.yihang.menubarcover
```
