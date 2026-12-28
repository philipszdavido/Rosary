#!/bin/sh
# Builds "Rosary Companion" for macOS as a universal (Apple silicon + Intel) app,
# ad-hoc signed (no Apple Developer account needed), and packs it into a DMG.
#
#   ./scripts/make-dmg.sh            -> build/RosaryCompanion.dmg
#
# Without Developer ID signing + notarization, people opening the DMG see an
# "unverified developer" warning the first time (see README / instructions below).
set -eu
cd "$(dirname "$0")/.."

APP_NAME="Rosary Companion"
VERSION=$(sed -n 's/.*MARKETING_VERSION = \(.*\);/\1/p' Rosary.xcodeproj/project.pbxproj | head -1)
OUT=build/mac
DMG="build/RosaryCompanion-${VERSION}.dmg"

rm -rf "$OUT"
echo "Building universal Release app..."
xcodebuild build \
  -project Rosary.xcodeproj -scheme "Rosary for Mac" -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$OUT/dd" \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="-" DEVELOPMENT_TEAM="" \
  -quiet

BUILT="$OUT/dd/Build/Products/Release/Rosary for Mac.app"
echo "Architectures: $(lipo -archs "$BUILT/Contents/MacOS/Rosary for Mac")"

mkdir -p "$OUT/dmg"
cp -R "$BUILT" "$OUT/dmg/$APP_NAME.app"
ln -s /Applications "$OUT/dmg/Applications"
codesign --verify --deep --strict "$OUT/dmg/$APP_NAME.app"

rm -f "$DMG"
hdiutil create -volname "$APP_NAME" -srcfolder "$OUT/dmg" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$OUT"
echo "Done: $DMG ($(du -h "$DMG" | cut -f1))"
