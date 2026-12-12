#!/bin/bash
# Regenerates apps/macos/AppIcon.icns from the design source in assets/icon/source.png.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

swift "$root/tools/make-icon.swift" "$root/assets/icon/source.png" "$work/1024.png"
set="$work/AppIcon.iconset"
mkdir "$set"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$work/1024.png" --out "$set/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size * 2))" "$((size * 2))" "$work/1024.png" --out "$set/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$set" -o "$root/apps/macos/AppIcon.icns"
echo "Wrote apps/macos/AppIcon.icns"
