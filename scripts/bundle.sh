#!/bin/bash
# Builds the .app from the SwiftPM binary and signs it ad hoc.
#   scripts/bundle.sh          -> build/RemOut.app (VERSION=x.y.z stamps the version into Info.plist)
#   scripts/bundle.sh uitest   -> build/RemOut-UITest.app (test fakes, own bundle ID and scratch path)
# AppIcon.icns must be added before codesign so that it is part of the seal.
set -euo pipefail

cd "$(dirname "$0")/.."

MODE="${1:-release}"
SWIFT_FLAGS=(-c release --arch arm64)
BUNDLE_ID="io.github.pestospertnyj.RemOut"

case "$MODE" in
  release)
    APP="build/RemOut.app"
    ;;
  uitest)
    APP="build/RemOut-UITest.app"
    BUNDLE_ID="io.github.pestospertnyj.RemOut.UITest"
    SWIFT_FLAGS+=(--scratch-path .build-uitest -Xswiftc -DUI_TESTING)
    ;;
  *)
    echo "Неизвестный режим: $MODE (ожидается release или uitest)" >&2
    exit 2
    ;;
esac

swift build "${SWIFT_FLAGS[@]}"
BIN="$(swift build "${SWIFT_FLAGS[@]}" --show-bin-path)/RemOut"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/RemOut"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# -X: extended attributes on the copies would make codesign reject the bundle.
cp -RX Resources/Localization/*.lproj "$APP/Contents/Resources/"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$APP/Contents/Info.plist"
if [[ -n "${VERSION:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" \
    -c "Set :CFBundleVersion $VERSION" "$APP/Contents/Info.plist"
fi

ICONSET="build/AppIcon-$MODE.iconset"
rm -rf "$ICONSET"
"$APP/Contents/MacOS/RemOut" --export-iconset "$ICONSET"
iconutil -c icns -o "$APP/Contents/Resources/AppIcon.icns" "$ICONSET"
rm -rf "$ICONSET"

codesign --force --sign - --timestamp=none "$APP"

echo "Готово: $APP"
