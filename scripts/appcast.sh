#!/bin/bash
# Writes build/appcast.xml for the DMG that `make dmg` produced, signed with the EdDSA private key
# from $SPARKLE_ED_PRIVATE_KEY (the file `generate_keys -x` exports).
#   SPARKLE_ED_PRIVATE_KEY=... scripts/appcast.sh v1.2.0
set -euo pipefail

cd "$(dirname "$0")/.."

TAG="${1:?usage: scripts/appcast.sh <tag>}"
: "${SPARKLE_ED_PRIVATE_KEY:?SPARKLE_ED_PRIVATE_KEY is not set}"
REPO="PesTospertnyj/rem_out"
DIR="build/appcast"

rm -rf "$DIR"
mkdir -p "$DIR"
cp "build/RemOut-${TAG#v}.dmg" "$DIR/"

# generate_appcast reads the version and minimum macOS from the app inside the DMG.
printf '%s' "$SPARKLE_ED_PRIVATE_KEY" | .build/artifacts/sparkle/Sparkle/bin/generate_appcast \
  --ed-key-file - \
  --download-url-prefix "https://github.com/$REPO/releases/download/$TAG/" \
  --full-release-notes-url "https://github.com/$REPO/releases/tag/$TAG" \
  "$DIR"

cp "$DIR/appcast.xml" build/appcast.xml
echo "Готово: build/appcast.xml"
