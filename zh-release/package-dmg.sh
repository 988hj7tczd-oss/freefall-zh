#!/bin/bash
# Package the already built, signed Freefall-ZH.app into the release DMG.
# This script never installs or runs the app.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
bin="$root/.zh-build"
app="$bin/Freefall-ZH.app"
name="Freefall-ZH-v0.3.0-macOS-arm64.dmg"
dmg="$bin/$name"
test -d "$app"
codesign --verify --deep --strict "$app"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/Freefall-ZH.app"
ln -s /Applications "$stage/Applications"
cp LICENSE "$stage/LICENSE"
cp zh-release/README-dmg.md "$stage/README.md"
rm -f "$dmg"
hdiutil create -volname "Freefall ZH 0.3.0" -srcfolder "$stage" -fs APFS -format UDZO -ov "$dmg"
hdiutil verify "$dmg"
# Write only the bare asset file name so `shasum -a 256 -c SHA256SUMS`
# works from the folder holding the downloaded DMG and leaks no local path.
(cd "$bin" && shasum -a 256 "$name" > SHA256SUMS)
cat "$bin/SHA256SUMS"
echo "$dmg"
