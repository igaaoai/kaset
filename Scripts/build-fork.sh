#!/usr/bin/env bash

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

export KASET_SIGNING=adhoc
export KASET_BUNDLE_ID=${KASET_BUNDLE_ID:-com.igaaoai.Kaset}
export KASET_EXTRA_SWIFT_FLAGS="-Xswiftc -DKASET_LOCAL_COOKIE_STORAGE"
export KASET_SPARKLE_FEED_URL=${KASET_SPARKLE_FEED_URL:-https://raw.githubusercontent.com/igaaoai/kaset/main/fork-appcast.xml}
export KASET_SPARKLE_AUTOMATIC_UPDATES=false
export KASET_MARKETING_VERSION=${KASET_MARKETING_VERSION:-0.15.1}
export KASET_BUILD_NUMBER=${KASET_BUILD_NUMBER:-$(git -C "$ROOT" rev-list --count HEAD)}

"$ROOT/Scripts/build-app.sh" release

APP="$ROOT/.build/app/Kaset.app"
codesign --verify --deep --strict "$APP"
echo "Built $(defaults read "$APP/Contents/Info.plist" CFBundleIdentifier) $(defaults read "$APP/Contents/Info.plist" CFBundleShortVersionString)"

if [[ "${1:-}" == "install" ]]; then
  DEST=/Applications/Kaset.app
  if pgrep -x Kaset >/dev/null; then
    osascript -e 'tell application "Kaset" to quit' || true
    for _ in $(seq 1 20); do pgrep -x Kaset >/dev/null || break; sleep 0.5; done
  fi
  if [[ -d "$DEST" ]]; then
    current_id=$(defaults read "$DEST/Contents/Info.plist" CFBundleIdentifier 2>/dev/null || true)
    if [[ "$current_id" != "$KASET_BUNDLE_ID" ]]; then
      backup="$HOME/Applications/Kaset (upstream $(defaults read "$DEST/Contents/Info.plist" CFBundleShortVersionString)).app"
      mkdir -p "$HOME/Applications"
      echo "Moving upstream app to: $backup"
      mv "$DEST" "$backup"
    else
      rm -rf "$DEST"
    fi
  fi
  ditto "$APP" "$DEST"
  echo "Installed $DEST"
fi
