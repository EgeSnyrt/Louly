#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build
bin="$(swift build --show-bin-path)"
app="$PWD/dist/iPet.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"
cp "$bin/iPet" "$app/Contents/MacOS/"
cp -R "$bin/iPet_iPet.bundle" "$app/Contents/Resources/"
sparkle_framework="$PWD/.build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
if [[ -d "$sparkle_framework" ]]; then
    cp -R "$sparkle_framework" "$app/Contents/Frameworks/"
else
    echo "Sparkle.framework not found at $sparkle_framework" >&2
    exit 1
fi
cp Scripts/Info.plist "$app/Contents/"
if [[ -n "${APP_VERSION:-}" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $APP_VERSION" "$app/Contents/Info.plist"
fi
if [[ -n "${APP_BUILD:-}" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $APP_BUILD" "$app/Contents/Info.plist"
fi
codesign --force --deep --sign "${CODE_SIGN_IDENTITY:--}" "$app"
printf '%s\n' "$app"
