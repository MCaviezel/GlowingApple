#!/bin/bash
# Builds "Glowing Apple.app" into ./build.
# ./build.sh install   → also copies it to /Applications
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Glowing Apple.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# App icon: render once (or when Resources/AppIcon.icns is missing)
if [[ ! -f Resources/AppIcon.icns ]]; then
  swift scripts/make-icon.swift Resources/AppIcon-1024.png
  ICONSET="$(mktemp -d)/AppIcon.iconset"
  mkdir -p "$ICONSET"
  for s in 16 32 128 256 512; do
    sips -z $s $s Resources/AppIcon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
    sips -z $((s*2)) $((s*2)) Resources/AppIcon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o Resources/AppIcon.icns
fi
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

swiftc -O -swift-version 5 \
  -target "$(uname -m)-apple-macos15" \
  Sources/*.swift \
  -o "$APP/Contents/MacOS/GlowingApple"

codesign --force --sign - "$APP"
echo "Gebaut: $APP"

if [[ "${1:-}" == "install" ]]; then
  osascript -e 'quit app "Glowing Apple"' 2>/dev/null || true
  rm -rf "/Applications/Glowing Apple.app"
  cp -R "$APP" /Applications/
  echo "Installiert: /Applications/Glowing Apple.app"
  open "/Applications/Glowing Apple.app"
fi
