#!/bin/bash
# Собирает build/RemOut.app из SwiftPM-бинарника и подписывает его ad-hoc.
set -euo pipefail

cd "$(dirname "$0")/.."

APP="build/RemOut.app"

swift build -c release --arch arm64
BIN="$(swift build -c release --arch arm64 --show-bin-path)/RemOut"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/RemOut"
cp Resources/Info.plist "$APP/Contents/Info.plist"

codesign --force --sign - --timestamp=none "$APP"

echo "Готово: $APP"
