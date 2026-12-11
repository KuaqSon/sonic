# Sonic — Project Brief

Last updated: 2026-12-11

## What it is

Sonic is a macOS launcher that replaces Spotlight on ⌘Space. It does three things: open apps, open files, and open folders, all by name. Its scope is deliberately narrow so that it can be faster and lighter than the alternatives.

## Why

- Spotlight merges many result sources, so it is slow and its result order keeps shifting.
- Raycast is capable but carries many features and several hundred MB of memory.
- Sonic trades features for speed: the window appears the moment the key is pressed, results appear in the same frame as the keystroke, and the app costs nothing while idle.

## Who it is for

The project owner first, then technically comfortable users who accept the "Open Anyway" step for an app that is not notarized. Users type Vietnamese (Telex, VNI) as well as English.

## Scope

| In scope | Out of scope |
|---|---|
| Apps in the standard application folders | Recursive or home-wide file search |
| Files and folders directly inside `~/Desktop`, `~/Documents`, `~/Downloads` (one level) | Hidden files, user-configurable search folders |
| Open, reveal in Finder, copy path | File content search |
| Accent-insensitive Vietnamese matching | Extensions, plugins, scripts |
| Ranking by frequency and recency of use | Clipboard history, snippets, window management, calculator, AI, web search |
| | Cloud sync, accounts, telemetry |

## Constraints

| | |
|---|---|
| Platform | macOS 26 or later, Apple Silicon (arm64) only |
| Stack | Pure Swift: AppKit for the launcher, SwiftUI for settings, no third-party dependencies |
| Distribution | Direct-download DMG; not on the Mac App Store or Homebrew |
| Signing | No Developer ID and no notarization at first; users allow Sonic alone and never disable Gatekeeper system-wide |
| Priority | Performance comes first in every trade-off |

## What success looks like

- The owner disables Spotlight and uses Sonic daily without going back.
- The performance budget in the [PRD](prd.md) is met when measured with Instruments on real hardware.
- Updating Sonic does not force users to grant folder access again (an open hypothesis, tested first).

## Related documents

- [PRD](prd.md): goals, non-functional targets, architecture, risks, release, roadmap.
- [Features](features.md): the behavior of each feature.
- [Decision records](../decisions/): architectural choices and their reasons.
