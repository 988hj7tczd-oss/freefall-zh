#!/bin/bash
# Build Freefall-ZH.app locally from this source tree and the pinned official
# v0.6.0 backend. No network access is needed when FREEFALL_OFFICIAL_DMG points
# at an already downloaded official DMG. This script never installs or runs the
# app.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
[ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ]
bin="$root/.zh-build"
mkdir -p "$bin"
if [ -n "${FREEFALL_OFFICIAL_DMG:-}" ]; then
  dm="$FREEFALL_OFFICIAL_DMG"
else
  dm="$bin/Freefall-upstream-v0.6.0.dmg"
  if [ ! -f "$dm" ]; then
    curl -fL --retry 2 https://github.com/walidboulanouar/freefall/releases/download/v0.6.0/Freefall-macOS.dmg -o "$dm.part"
    mv "$dm.part" "$dm"
  fi
fi
test -f "$dm"
printf '%s  %s\n' 6a56507a56c367b880d32a321398bc8c7170d790fec1181beb65dc5134b5f605 "$dm" | shasum -a 256 -c -
out="$bin/Freefall-ZH.app"
test ! -e "$out"
mount="$(mktemp -d)"
trap 'hdiutil detach "$mount" -quiet 2>/dev/null || true; rmdir "$mount" 2>/dev/null || true' EXIT
hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$mount" "$dm" >/dev/null
test -d "$mount/Freefall.app/Contents/Resources/brain"
codesign --verify --deep --strict "$mount/Freefall.app"
printf '%s  %s\n' 2987b1e4675310f695fc53ce60c212cc4b00a67b5430b195a31d59f1b19df9a8 "$mount/Freefall.app/Contents/Resources/brain/manifest.json" | shasum -a 256 -c -
mkdir -p "$out/Contents/MacOS" "$out/Contents/Resources"
ditto "$mount/Freefall.app/Contents/Resources/brain" "$out/Contents/Resources/brain"
hdiutil detach "$mount" -quiet
for t in FreefallCore FreefallClient FreefallApp; do
  find "app/Sources/$t" -name '*.swift' -print | LC_ALL=C sort > "$bin/$t.rsp"
done
sdk=$(xcrun --sdk macosx --show-sdk-path)
cc=$(xcrun --find swiftc)
compile() { "$cc" -sdk "$sdk" -target arm64-apple-macosx14.0 -swift-version 5 -module-cache-path "$bin/module-cache" -j 4 "$@"; }
compile -emit-module -emit-library -static -parse-as-library -module-name FreefallCore -emit-module-path "$bin/FreefallCore.swiftmodule" -o "$bin/libFreefallCore.a" @"$bin/FreefallCore.rsp"
compile -emit-module -emit-library -static -parse-as-library -module-name FreefallClient -I "$bin" -emit-module-path "$bin/FreefallClient.swiftmodule" -o "$bin/libFreefallClient.a" @"$bin/FreefallClient.rsp"
compile -module-name FreefallApp -I "$bin" -L "$bin" -lFreefallClient -lFreefallCore -framework ScreenCaptureKit -framework AVFoundation -framework ApplicationServices -framework AppKit -framework Carbon -framework CoreAudio -framework AudioToolbox -framework ServiceManagement -framework Security -o "$out/Contents/MacOS/Freefall" @"$bin/FreefallApp.rsp"
strip -S "$out/Contents/MacOS/Freefall"
cp app/Resources/Freefall-Info.plist "$out/Contents/Info.plist"
cp app/Resources/AppIcon.icns LICENSE "$out/Contents/Resources/"
cp src/freefall/model_picks.json "$out/Contents/Resources/model_picks.json"
# Release identity, matching the old v0.1.0 Chinese release: keep the upstream
# source plist and code version 0.6.0, override only the bundle identity here.
plutil -replace CFBundleIdentifier -string ai.freefall.app.zh "$out/Contents/Info.plist"
plutil -replace CFBundleDisplayName -string 'Freefall 中文版' "$out/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string 0.3.0 "$out/Contents/Info.plist"
plutil -lint "$out/Contents/Info.plist"
printf 'APPL????' > "$out/Contents/PkgInfo"
python3 app/scripts/localize.py "$out/Contents/Resources"
# Sign only the outer app, last, preserving nested signed content. Never use --deep here.
codesign --force --options runtime --entitlements app/Resources/Freefall.entitlements --sign - "$out"
codesign --verify --deep --strict "$out"
python3 scripts/dmg_brain.py leaks --app "$out"
echo "$out"
