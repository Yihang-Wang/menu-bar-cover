#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-0.1.0}"
APP_NAME="Menu Bar Cover.app"
APP_PATH="$ROOT_DIR/$APP_NAME"
DIST_DIR="$ROOT_DIR/dist"
TMP_DIR="$(mktemp -d /tmp/menu-bar-cover-release.XXXXXX)"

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

cleanup() {
  trash_existing "$TMP_DIR"
}
trap cleanup EXIT

"$ROOT_DIR/build.sh"

mkdir -p "$DIST_DIR"
trash_existing "$DIST_DIR/Menu-Bar-Cover-v$VERSION.dmg"
trash_existing "$DIST_DIR/Menu-Bar-Cover-v$VERSION.app.zip"
trash_existing "$DIST_DIR/Menu-Bar-Cover-Installer-v$VERSION.pkg"
trash_existing "$DIST_DIR/Menu-Bar-Cover-Installer-v$VERSION.pkg.zip"
trash_existing "$DIST_DIR/SHA256SUMS-v$VERSION.txt"

CLEAN_APP="$TMP_DIR/$APP_NAME"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$APP_PATH" "$CLEAN_APP"
xattr -cr "$CLEAN_APP" || true
codesign --force --deep --sign - "$CLEAN_APP" >/dev/null 2>&1 || true
codesign --verify --deep --strict "$CLEAN_APP" >/dev/null 2>&1 || true

DMG_STAGE="$TMP_DIR/dmg-stage"
mkdir -p "$DMG_STAGE"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$CLEAN_APP" "$DMG_STAGE/$APP_NAME"
ln -s /Applications "$DMG_STAGE/Applications"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$ROOT_DIR/docs/INSTALL.md" "$DMG_STAGE/INSTALL.md"
xattr -cr "$DMG_STAGE" || true

hdiutil create \
  -volname "Menu Bar Cover" \
  -srcfolder "$DMG_STAGE" \
  -ov \
  -format UDZO \
  "$DIST_DIR/Menu-Bar-Cover-v$VERSION.dmg" >/dev/null

(
  cd "$TMP_DIR"
  COPYFILE_DISABLE=1 ditto -c -k --norsrc --noextattr --keepParent "$APP_NAME" "$DIST_DIR/Menu-Bar-Cover-v$VERSION.app.zip"
)

PAYLOAD="$TMP_DIR/pkg-payload"
SCRIPTS="$TMP_DIR/pkg-scripts"
mkdir -p "$PAYLOAD" "$SCRIPTS"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$CLEAN_APP" "$PAYLOAD/$APP_NAME"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$ROOT_DIR/scripts/postinstall" "$SCRIPTS/postinstall"
chmod 755 "$SCRIPTS/postinstall"
xattr -cr "$PAYLOAD" "$SCRIPTS" || true

COPYFILE_DISABLE=1 pkgbuild \
  --root "$PAYLOAD" \
  --install-location "/Applications" \
  --scripts "$SCRIPTS" \
  --identifier "com.yihang.menubarcover.installer" \
  --version "$VERSION" \
  "$DIST_DIR/Menu-Bar-Cover-Installer-v$VERSION.pkg" >/dev/null

(
  cd "$DIST_DIR"
  COPYFILE_DISABLE=1 ditto -c -k --norsrc --noextattr --keepParent "Menu-Bar-Cover-Installer-v$VERSION.pkg" "Menu-Bar-Cover-Installer-v$VERSION.pkg.zip"
  shasum -a 256 \
    "Menu-Bar-Cover-v$VERSION.dmg" \
    "Menu-Bar-Cover-v$VERSION.app.zip" \
    "Menu-Bar-Cover-Installer-v$VERSION.pkg" \
    "Menu-Bar-Cover-Installer-v$VERSION.pkg.zip" \
    > "SHA256SUMS-v$VERSION.txt"
)

echo "Release files written to $DIST_DIR"
