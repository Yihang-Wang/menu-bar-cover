#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-0.1.0}"
APP_NAME="Menu Bar Cover.app"
APP_PATH="$ROOT_DIR/$APP_NAME"
DIST_DIR="$ROOT_DIR/dist"
TMP_DIR="$(mktemp -d /tmp/menu-bar-cover-release.XXXXXX)"

cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

"$ROOT_DIR/build.sh"

mkdir -p "$DIST_DIR"
rm -f \
  "$DIST_DIR/Menu-Bar-Cover-v$VERSION.dmg" \
  "$DIST_DIR/Menu-Bar-Cover-v$VERSION.app.zip" \
  "$DIST_DIR/Menu-Bar-Cover-Installer-v$VERSION.pkg" \
  "$DIST_DIR/Menu-Bar-Cover-Installer-v$VERSION.pkg.zip"

CLEAN_APP="$TMP_DIR/$APP_NAME"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$APP_PATH" "$CLEAN_APP"
xattr -cr "$CLEAN_APP" || true
find "$CLEAN_APP" -name '._*' -delete
find "$CLEAN_APP" -name '.DS_Store' -delete
codesign --force --deep --sign - "$CLEAN_APP" >/dev/null 2>&1 || true
codesign --verify --deep --strict "$CLEAN_APP" >/dev/null 2>&1 || true

DMG_STAGE="$TMP_DIR/dmg-stage"
mkdir -p "$DMG_STAGE"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$CLEAN_APP" "$DMG_STAGE/$APP_NAME"
ln -s /Applications "$DMG_STAGE/Applications"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$ROOT_DIR/docs/INSTALL.md" "$DMG_STAGE/INSTALL.md"
xattr -cr "$DMG_STAGE" || true
find "$DMG_STAGE" -name '._*' -delete
find "$DMG_STAGE" -name '.DS_Store' -delete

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
find "$PAYLOAD" "$SCRIPTS" -name '._*' -delete
find "$PAYLOAD" "$SCRIPTS" -name '.DS_Store' -delete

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
