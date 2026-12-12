#!/bin/bash
# Rebuilds Sonic, replaces the copy in /Applications and opens it.
# Settings and granted permissions are kept; only the app bundle is replaced.
# --reset also erases Sonic's settings (shortcut, usage history, first-run flag)
# and its folder permissions, so the next start behaves like a first install.
set -euo pipefail

id="dev.qson.sonic"
root="$(cd "$(dirname "$0")/.." && pwd)"
app="/Applications/Sonic.app"

reset=false
case "${1:-}" in
    "") ;;
    --reset) reset=true ;;
    *) echo "usage: $0 [--reset]" >&2; exit 2 ;;
esac

# Quit a running copy (ignore "not running") and wait for it to exit.
osascript -e "tell application id \"$id\" to quit" >/dev/null 2>&1 || true
for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x Sonic >/dev/null || break; sleep 0.3; done
pkill -x Sonic 2>/dev/null || true

(cd "$root/apps/macos" && scripts/bundle.sh)

if $reset; then
    defaults delete "$id" 2>/dev/null || true   # nothing stored yet is fine
    tccutil reset All "$id" >/dev/null || true
    echo "Reset settings and permissions for $id"
fi

rm -rf "$app"
ditto "$root/apps/macos/build/Sonic.app" "$app"
open "$app"
echo "Installed and opened $app"
