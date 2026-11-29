#!/bin/bash
# Собирает .app из SwiftPM-бинарника и подписывает его ad-hoc.
#   scripts/bundle.sh           -> build/RemOut.app           (боевой)
#   scripts/bundle.sh uitest    -> build/RemOut-UITest.app    (с подменами для UI-тестов,
#                                  другой bundle ID и отдельный каталог сборки)
# AppIcon.icns рисуется самим бинарником (--export-iconset) и кладётся в бандл ДО подписи,
# поэтому входит в печать и подпись остаётся валидной.
set -euo pipefail

cd "$(dirname "$0")/.."

MODE="${1:-release}"
SWIFT_FLAGS=(-c release --arch arm64)
BUNDLE_ID="com.local.RemOut"

case "$MODE" in
  release)
    APP="build/RemOut.app"
    ;;
  uitest)
    APP="build/RemOut-UITest.app"
    BUNDLE_ID="com.local.RemOut.UITest"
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
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$APP/Contents/Info.plist"

# Иконка: бинарник рисует набор PNG, iconutil собирает .icns.
ICONSET="build/AppIcon-$MODE.iconset"
rm -rf "$ICONSET"
"$APP/Contents/MacOS/RemOut" --export-iconset "$ICONSET"
iconutil -c icns -o "$APP/Contents/Resources/AppIcon.icns" "$ICONSET"
rm -rf "$ICONSET"

codesign --force --sign - --timestamp=none "$APP"

echo "Готово: $APP"
