#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
EXECUTABLE_NAME="MenuBarCover"
DISPLAY_NAME="Menu Bar Cover"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$DISPLAY_NAME.app"
HANDOFF_BUNDLE="$ROOT_DIR/$DISPLAY_NAME.app"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
ICNS_PATH="$BUILD_DIR/AppIcon.icns"

trash_existing() {
  local path="$1"
  [[ -e "$path" ]] || return 0
  local base stamp target
  base="$(basename "$path")"
  stamp="$(date +%Y%m%d-%H%M%S)"
  target="$HOME/.Trash/${base}.${stamp}"
  while [[ -e "$target" ]]; do
    stamp="$(date +%Y%m%d-%H%M%S)-$RANDOM"
    target="$HOME/.Trash/${base}.${stamp}"
  done
  mv "$path" "$target"
}

trash_existing "$APP_BUNDLE"
trash_existing "$HANDOFF_BUNDLE"
trash_existing "$BUILD_DIR/MenuBarCover.app"
trash_existing "$ROOT_DIR/MenuBarCover.app"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

swift "$ROOT_DIR/Tools/MakeIcon.swift" "$ICONSET_DIR"
iconutil -c icns "$ICONSET_DIR" -o "$ICNS_PATH"

swiftc \
  "$ROOT_DIR/Sources/MenuBarCover/main.swift" \
  -o "$APP_BUNDLE/Contents/MacOS/$EXECUTABLE_NAME" \
  -framework AppKit \
  -framework Carbon

cp "$ROOT_DIR/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
cp "$ICNS_PATH" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

xattr -cr "$APP_BUNDLE" || true
xattr -d com.apple.FinderInfo "$APP_BUNDLE" 2>/dev/null || true
codesign --force --sign - --identifier "com.yihang.menubarcover" "$APP_BUNDLE" >/dev/null
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$APP_BUNDLE" "$HANDOFF_BUNDLE"
xattr -cr "$HANDOFF_BUNDLE" || true
xattr -d com.apple.FinderInfo "$HANDOFF_BUNDLE" 2>/dev/null || true
codesign --force --sign - --identifier "com.yihang.menubarcover" "$HANDOFF_BUNDLE" >/dev/null

echo "Built $HANDOFF_BUNDLE"
