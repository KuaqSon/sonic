#!/usr/bin/env bash
# Builds build/Sonic.app (release, arm64) and signs it; with --dmg also builds build/Sonic-<version>.dmg.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--dmg" ) ]]; then
    echo "usage: scripts/bundle.sh [--dmg]" >&2
    exit 64
fi

version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)
swift build -c release --arch arm64
bin=$(swift build -c release --arch arm64 --show-bin-path)

app=build/Sonic.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
cp AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp "$bin/Sonic" "$app/Contents/MacOS/Sonic"
codesign --force --sign "${SONIC_SIGN_IDENTITY:--}" "$app"
echo "Built $app"

if [[ "${1:-}" == "--dmg" ]]; then
    dmg="build/Sonic-$version.dmg"
    stage=$(mktemp -d)
    trap 'rm -rf "$stage"' EXIT
    cp -R "$app" "$stage/"
    ln -s /Applications "$stage/Applications"
    hdiutil create -quiet -ov -volname Sonic -srcfolder "$stage" -format UDZO "$dmg"
    shasum -a 256 "$dmg"
fi
