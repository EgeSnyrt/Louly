#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build
bin="$(swift build --show-bin-path)"
app="$PWD/dist/iPet.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/iPet" "$app/Contents/MacOS/"
cp -R "$bin/iPet_iPet.bundle" "$app/Contents/Resources/"
cp Scripts/Info.plist "$app/Contents/"
codesign --force --sign - "$app"
printf '%s\n' "$app"
