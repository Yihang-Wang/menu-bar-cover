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

trash_existing "$TARGET_APP"
COPYFILE_DISABLE=1 ditto --noextattr --norsrc "$SOURCE_APP" "$TARGET_APP"
xattr -cr "$TARGET_APP" || true

echo "Installed $TARGET_APP"
