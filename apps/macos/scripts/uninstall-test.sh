#!/usr/bin/env bash
# Removes Sonic and everything it leaves on this Mac, so the next install behaves like a first install.
# Also resets state for dev builds, which share the same bundle identifier.
set -uo pipefail

id=dev.qson.sonic

pkill -x Sonic && sleep 1

# Privacy grants (Desktop, Documents, Downloads): macOS asks again on the next run.
tccutil reset All "$id" >/dev/null

# Settings, usage history and onboarding state. `defaults` goes through cfprefsd, so no stale cache survives.
defaults delete "$id" 2>/dev/null

rm -rf \
    "/Applications/Sonic.app" \
    "$HOME/Applications/Sonic.app" \
    "$HOME/Library/Preferences/$id.plist" \
    "$HOME/Library/Caches/$id" \
    "$HOME/Library/HTTPStorages/$id" \
    "$HOME/Library/Saved Application State/$id.savedState"

# A release DMG left mounted would otherwise be reused by the next test.
[[ -d /Volumes/Sonic ]] && hdiutil detach -quiet /Volumes/Sonic

# Not removed: the login item record. macOS keeps it, still enabled, after the app is deleted, so a reinstall
# may start with launch at login already on. Remove "Sonic" by hand in System Settings > General > Login Items;
# the only command for it, `sfltool resetbtm`, resets every app's login items.
echo "Sonic removed."
