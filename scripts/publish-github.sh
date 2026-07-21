#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPO_NAME="${1:-menu-bar-cover}"
VISIBILITY="${2:-public}"
VERSION="${3:-0.1.1}"
DESCRIPTION="Tiny macOS menu bar overlay for recording cleanup, screen sharing, presentations, focus work, and optional subtitle cover."
TOPICS=(
  macos
  swift
  appkit
  menu-bar
  menubar
  menu-bar-cover
  screen-recording
  screen-sharing
  recording-overlay
  presentation
  focus
  overlay
  subtitle-cover
  caption-cover
  productivity
  privacy-friendly
)

cd "$ROOT_DIR"

if ! gh auth status >/dev/null 2>&1; then
  echo "GitHub CLI is not logged in. Run: gh auth login"
  exit 1
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Not inside a git repository."
  exit 1
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Working tree is not clean. Commit or stash changes first."
  git status --short
  exit 1
fi

OWNER="$(gh api user --jq .login)"
REMOTE="https://github.com/$OWNER/$REPO_NAME.git"

if ! gh repo view "$OWNER/$REPO_NAME" >/dev/null 2>&1; then
  gh repo create "$OWNER/$REPO_NAME" \
    "--$VISIBILITY" \
    --description "$DESCRIPTION" \
    --source . \
    --remote origin \
    --push
else
  if ! git remote get-url origin >/dev/null 2>&1; then
    git remote add origin "$REMOTE"
  fi
  git push -u origin main
fi

gh repo edit "$OWNER/$REPO_NAME" --description "$DESCRIPTION"

for topic in "${TOPICS[@]}"; do
  gh repo edit "$OWNER/$REPO_NAME" --add-topic "$topic"
done

"$ROOT_DIR/scripts/package-release.sh" "$VERSION"

if gh release view "v$VERSION" >/dev/null 2>&1; then
  gh release upload "v$VERSION" \
    "dist/Menu-Bar-Cover-v$VERSION.dmg" \
    "dist/Menu-Bar-Cover-v$VERSION.app.zip" \
    "dist/Menu-Bar-Cover-Installer-v$VERSION.pkg" \
    "dist/Menu-Bar-Cover-Installer-v$VERSION.pkg.zip" \
    "dist/SHA256SUMS-v$VERSION.txt" \
    --clobber
else
  gh release create "v$VERSION" \
    "dist/Menu-Bar-Cover-v$VERSION.dmg" \
    "dist/Menu-Bar-Cover-v$VERSION.app.zip" \
    "dist/Menu-Bar-Cover-Installer-v$VERSION.pkg" \
    "dist/Menu-Bar-Cover-Installer-v$VERSION.pkg.zip" \
    "dist/SHA256SUMS-v$VERSION.txt" \
    --title "Menu Bar Cover v$VERSION" \
    --notes-file "RELEASE_NOTES_v$VERSION.md"
fi

echo "Published: https://github.com/$OWNER/$REPO_NAME"
echo "Release:   https://github.com/$OWNER/$REPO_NAME/releases/tag/v$VERSION"
