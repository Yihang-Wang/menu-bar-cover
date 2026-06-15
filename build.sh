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

rm -rf "$BUILD_DIR" "$HANDOFF_BUNDLE"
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

COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$APP_BUNDLE" "$HANDOFF_BUNDLE"
xattr -cr "$HANDOFF_BUNDLE" || true
find "$HANDOFF_BUNDLE" -name '._*' -delete
find "$HANDOFF_BUNDLE" -name '.DS_Store' -delete
codesign --force --deep --sign - "$HANDOFF_BUNDLE" >/dev/null 2>&1 || true

echo "Built $HANDOFF_BUNDLE"
