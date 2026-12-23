#!/bin/zsh
# Rebuild Voice Clone.app (builds in ~/Library/Caches to avoid iCloud xattrs breaking codesign)
set -e
SRC="$(cd "$(dirname "$0")" && pwd)"; B=~/Library/Caches/voice-clone-build; A="$B/Voice Clone.app"
mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
xcrun swiftc -O -swift-version 5 -parse-as-library -target arm64-apple-macosx14.0 "$SRC/src/VoiceClone.swift" -o "$A/Contents/MacOS/VoiceClone"
cp "$SRC/Info.plist" "$A/Contents/"
if [[ -f "$SRC/AppIcon.icns" ]]; then
  cp "$SRC/AppIcon.icns" "$A/Contents/Resources/"
else
  # Build AppIcon.icns from assets/icon.png
  ICONSET="$B/AppIcon.iconset"; rm -rf "$ICONSET"; mkdir -p "$ICONSET"
  for sz in 16 32 128 256 512; do
    sips -z $sz $sz "$SRC/../assets/icon.png" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null
    sips -z $((sz*2)) $((sz*2)) "$SRC/../assets/icon.png" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$A/Contents/Resources/AppIcon.icns"
fi
xattr -cr "$A"
codesign --force --deep --options runtime -s - "$A"
if [[ "${1:-}" == "--install" ]]; then
  ditto "$A" "/Applications/Voice Clone.app" && echo "Installed /Applications/Voice Clone.app"
else
  echo "Built $A  (run ./build.sh --install to put it in /Applications)"
fi
