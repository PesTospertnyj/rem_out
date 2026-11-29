#!/bin/bash
# Packs build/RemOut.app into build/RemOut-<version>.dmg (app + a link to /Applications).
# Run `make app` first (or `make dmg`, which does it); the version comes from the app's Info.plist.
set -euo pipefail

cd "$(dirname "$0")/.."

APP="build/RemOut.app"
VERSION="$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")"
DMG="build/RemOut-$VERSION.dmg"
STAGE="build/dmg"

rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
# ditto keeps the bundle byte-exact (including the signature) without copying extended attributes.
ditto --norsrc --noextattr "$APP" "$STAGE/RemOut.app"
ln -s /Applications "$STAGE/Applications"

hdiutil create -volname RemOut -srcfolder "$STAGE" -format UDZO -ov "$DMG" >/dev/null
rm -rf "$STAGE"

echo "Готово: $DMG"
