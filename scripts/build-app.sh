#!/bin/bash
# Builds "Magic Touch.app" into ./build. Pass --install to copy it to /Applications and launch it.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product MagicTouch
BIN="$(swift build -c release --show-bin-path)/MagicTouch"

APP="build/Magic Touch.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/MagicTouch"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# A stable signing identity keeps the Accessibility permission across rebuilds.
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning \
  | awk -F'"' '/Developer ID Application|Apple Development/ {print $2; exit}')}"
codesign --force --options runtime --timestamp=none --sign "${IDENTITY:--}" "$APP"
echo "Built $APP (signed: ${IDENTITY:-ad-hoc})"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x MagicTouch 2>/dev/null || true
  rm -rf "/Applications/Magic Touch.app"
  ditto "$APP" "/Applications/Magic Touch.app"
  open "/Applications/Magic Touch.app"
  echo "Installed and launched /Applications/Magic Touch.app"
fi
