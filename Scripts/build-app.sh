#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -n "${APP_VERSION:-}" && ! "$APP_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "APP_VERSION must be a stable MAJOR.MINOR.PATCH version" >&2
    exit 1
fi
if [[ -n "${APP_BUILD:-}" && ! "$APP_BUILD" =~ ^[1-9][0-9]*$ ]]; then
    echo "APP_BUILD must be a positive integer" >&2
    exit 1
fi
if [[ -z "${APP_EXECUTABLE:-}" || -z "${APP_RESOURCE_BUNDLE:-}" ]]; then
    swift build
    bin="$(swift build --show-bin-path)"
    APP_EXECUTABLE="${APP_EXECUTABLE:-$bin/Louly}"
    if [[ -z "${APP_RESOURCE_BUNDLE:-}" ]]; then
        shopt -s nullglob
        resource_bundles=("$bin"/Louly*_iPet.bundle)
        shopt -u nullglob
        if [[ ${#resource_bundles[@]} -ne 1 || ! -d "${resource_bundles[0]}" ]]; then
            printf 'Expected exactly one Louly target resource bundle in %s; found %s.\n' "$bin" "${#resource_bundles[@]}" >&2
            exit 1
        fi
        APP_RESOURCE_BUNDLE="${resource_bundles[0]}"
    fi
fi
[[ -f "$APP_EXECUTABLE" ]] || { echo "Louly executable not found: $APP_EXECUTABLE" >&2; exit 1; }
[[ -d "$APP_RESOURCE_BUNDLE" ]] || { echo "Louly target resource bundle not found: $APP_RESOURCE_BUNDLE" >&2; exit 1; }
app="${APP_OUTPUT:-$PWD/dist/Louly.app}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"
cp "$APP_EXECUTABLE" "$app/Contents/MacOS/Louly"
cp -R "$APP_RESOURCE_BUNDLE" "$app/Contents/Resources/"
sparkle_framework="$PWD/.build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
if [[ -d "$sparkle_framework" ]]; then
    cp -R "$sparkle_framework" "$app/Contents/Frameworks/"
else
    echo "Sparkle.framework not found at $sparkle_framework" >&2
    exit 1
fi
cp Scripts/Info.plist "$app/Contents/"
cp Scripts/LoulyAppIcon.icns "$app/Contents/Resources/"
if [[ -n "${APP_VERSION:-}" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $APP_VERSION" "$app/Contents/Info.plist"
fi
if [[ -n "${APP_BUILD:-}" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $APP_BUILD" "$app/Contents/Info.plist"
fi
signing_identity="${CODE_SIGN_IDENTITY:--}"
sparkle_framework="$app/Contents/Frameworks/Sparkle.framework"
if [[ "$signing_identity" != "-" ]]; then
    for component in \
        "$sparkle_framework/Versions/B/XPCServices/Installer.xpc" \
        "$sparkle_framework/Versions/B/XPCServices/Downloader.xpc" \
        "$sparkle_framework/Versions/B/Autoupdate" \
        "$sparkle_framework/Versions/B/Updater.app"; do
        [[ -e "$component" ]] || { echo "Sparkle signing component not found: $component" >&2; exit 1; }
    done
    codesign --force --options runtime --sign "$signing_identity" \
        "$sparkle_framework/Versions/B/XPCServices/Installer.xpc"
    codesign --force --options runtime --preserve-metadata=entitlements --sign "$signing_identity" \
        "$sparkle_framework/Versions/B/XPCServices/Downloader.xpc"
    codesign --force --options runtime --sign "$signing_identity" \
        "$sparkle_framework/Versions/B/Autoupdate"
    codesign --force --options runtime --sign "$signing_identity" \
        "$sparkle_framework/Versions/B/Updater.app"
    codesign --force --options runtime --sign "$signing_identity" "$sparkle_framework"
    codesign --verify --strict --verbose=2 "$sparkle_framework"
    codesign --force --options runtime --sign "$signing_identity" "$app"
else
    codesign --force --sign - "$app"
fi
codesign --verify --strict --verbose=2 "$app"
printf '%s\n' "$app"
