#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Menu Bar Cover.app"
SOURCE_APP="$ROOT_DIR/$APP_NAME"
TARGET_DIR="$HOME/Applications"
TARGET_APP="$TARGET_DIR/$APP_NAME"

if [[ ! -d "$SOURCE_APP" ]]; then
  "$ROOT_DIR/build.sh"
fi

mkdir -p "$TARGET_DIR"
rm -rf "$TARGET_APP"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$SOURCE_APP" "$TARGET_APP"
xattr -cr "$TARGET_APP" || true

echo "Installed $TARGET_APP"
