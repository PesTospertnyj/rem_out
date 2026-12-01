#!/bin/bash
# Builds the .app from the SwiftPM binary and signs it ad hoc.
#   scripts/bundle.sh          -> build/RemOut.app (VERSION=x.y.z stamps the version into Info.plist)
#   scripts/bundle.sh uitest   -> build/RemOut-UITest.app (test fakes, own bundle ID and scratch path)
# FEED_URL=<url> overrides the Sparkle appcast URL, for testing an update locally.
# The compiled icon must be added before codesign so that it is part of the seal.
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
# ditto, not cp: the framework is full of symlinks that must stay symlinks.
mkdir -p "$APP/Contents/Frameworks"
ditto --norsrc --noextattr "$(dirname "$BIN")/Sparkle.framework" "$APP/Contents/Frameworks/Sparkle.framework"
# The XPC services are only for sandboxed apps; without them there is less to sign and ship.
rm -rf "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/XPCServices"
# -X: extended attributes on the copies would make codesign reject the bundle.
cp -RX Resources/Localization/*.lproj "$APP/Contents/Resources/"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$APP/Contents/Info.plist"
if [[ -n "${VERSION:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" \
    -c "Set :CFBundleVersion $VERSION" "$APP/Contents/Info.plist"
fi

if [[ -n "${FEED_URL:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :SUFeedURL $FEED_URL" "$APP/Contents/Info.plist"
fi

# actool compiles the Icon Composer document into Assets.car (light and dark artwork) plus an AppIcon.icns fallback.
xcrun actool Resources/AppIcon.icon --compile "$APP/Contents/Resources" \
  --platform macosx --minimum-deployment-target 26.0 --app-icon AppIcon \
  --output-partial-info-plist "build/AppIcon-$MODE.plist" > /dev/null
rm -f "build/AppIcon-$MODE.plist"

# Inside out: a seal covers only what was already signed when it was made.
SPARKLE="$APP/Contents/Frameworks/Sparkle.framework/Versions/B"
for item in "$SPARKLE/Autoupdate" "$SPARKLE/Updater.app" "$APP/Contents/Frameworks/Sparkle.framework" "$APP"; do
  codesign --force --sign - --timestamp=none "$item"
done

echo "Готово: $APP"
