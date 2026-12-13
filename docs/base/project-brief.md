# Sonic — Project Brief

Last updated: 2026-12-13

Sonic is a macOS launcher that replaces Spotlight on ⌘Space. It opens apps, files and folders by name, and nothing else. The scope is narrow on purpose, so that Sonic is faster and lighter than the alternatives.

## Why

- Spotlight merges many sources, so it is slow and its result order keeps shifting.
- Raycast is capable but heavy.
- Sonic trades features for speed: the window appears the moment the key is pressed, results land in the same frame as the keystroke, and the app costs nothing while idle.

## Scope

| In scope | Out of scope |
|---|---|
| Apps in the standard application folders | Recursive or home-wide search, hidden files, configurable folders |
| Files and folders directly inside `~/Desktop`, `~/Documents`, `~/Downloads` | File content search |
| Open, reveal in Finder, copy path | Extensions, clipboard history, snippets, window management, calculator, AI, web search |
| Accent-insensitive Vietnamese matching | Accounts, sync, telemetry |
| Ranking by match quality and usage | |

## Constraints

| | |
|---|---|
| Platform | macOS 26 or later, Apple Silicon only |
| Stack | Pure Swift, no third-party dependencies |
| Distribution | DMG on GitHub Releases; not on the App Store or Homebrew |
| Signing | Not notarized; users allow Sonic alone and never disable Gatekeeper system-wide |
| Priority | Performance comes first in every trade-off |

## Goals

- The user presses ⌘Space, types a few characters, presses Enter, and lands on the right app, file or folder without perceiving a delay at any step.
- Sonic runs all day without showing up among the processes that use CPU or memory.

## Performance targets

| Metric | Target |
|---|---|
| Shortcut press to window visible | under 50 ms |
| Keystroke to results | under 16 ms (one frame) |
| Resident memory | under 80 MB |
| CPU while idle | 0%, no timers, no polling |
| Animation | opacity and transform only, under 150 ms |

The list on screen never reorders by itself.

Only the search time is covered by a test (`swift test -c release`, 50,000 items). The other targets have not been measured.

## Architecture

A SwiftPM package under `apps/macos/` with two targets: `SonicCore` (scanning, matching, ranking; unit-tested) and `Sonic` (the app).

| Part | Choice | Reason |
|---|---|---|
| App shell | Agent app, no Dock icon | Low background memory |
| Window | Non-activating `NSPanel`, created at launch, only shown and hidden | Visible within one frame, never steals focus |
| Input and list | AppKit | Fast updates, correct Vietnamese input-method behavior |
| Settings and first run | SwiftUI | Off the hot path |
| Shortcut | Carbon `RegisterEventHotKey` | Needs no permission, costs nothing while idle |
| Catalog | One in-memory array of apps, files and folders | A few thousand entries need no on-disk index |
| Matching | One fuzzy matcher over normalized UTF-8 bytes, run synchronously on each keystroke | Results land in the same frame and never arrive late |
| Catalog updates | FSEvents; only the changed folder is re-read, off the main thread | No periodic scanning |
| Usage history | Open count and last-used time in `UserDefaults`, pruned after 180 days | No database needed |
| Update check | One request to GitHub Releases at launch | No background updater |

The matcher must not use Swift `String` or `Character` values in the hot path.

Deeper file search (recursive or home-wide) would need a real index and is a new design, not an extension of this one.

## Release

- `scripts/bundle.sh --dmg` builds an arm64 DMG and prints its SHA-256. Builds are ad-hoc signed unless `SONIC_SIGN_IDENTITY` is set.
- Sonic is not notarized. Users open it once through System Settings → Privacy & Security → Open Anyway. Never instruct users to disable Gatekeeper system-wide.
- Bundle ID `dev.qson.sonic`, MIT license, repository `KuaqSon/sonic`. The bundle ID must not change after the first release, because users would lose their settings and permissions.

## Open points

- Whether folder access survives an update has not been tested. An ad-hoc signature changes with every build, so macOS may ask again.
- Developer ID signing and notarization are postponed until Sonic has users other than the owner.

## Related documents

- [Features](features.md)
