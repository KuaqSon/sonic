# Sonic

A fast, lightweight macOS launcher that replaces Spotlight on ⌘Space. It opens apps, files and folders by name, and nothing else.

> [!NOTE]
> Status: design settled, implementation not started. No release yet.

## Why

- Spotlight blends many sources, so it is slow and its result order keeps shifting.
- Raycast is capable but heavy.
- Sonic trades features for speed: the window appears the moment you press the key, results land in the same frame as the keystroke, and the app costs nothing while idle.

## What it does

| | |
|---|---|
| **Apps** | Fuzzy search over installed apps, by localized name |
| **Files and folders** | Top level only of `~/Desktop`, `~/Documents`, `~/Downloads` |
| **Actions** | Enter opens, ⌘Enter reveals in Finder, ⌘C copies the path |
| **Vietnamese** | Accent-insensitive (`tai lieu` finds `Tài liệu`), works with Telex and VNI |
| **Ranking** | Match quality plus how often and how recently you open things; the list never reorders by itself |

Not included, on purpose: recursive or content search, plugins, clipboard history, snippets, calculator, AI, web search, sync, telemetry.

## Performance targets

| Metric | Target |
|---|---|
| Shortcut to window visible | < 50 ms |
| Keystroke to results | < 16 ms (one frame) |
| Resident memory | < 80 MB |
| CPU while idle | 0%, no timers, no polling |

Targets only; none measured yet.

## Requirements

- macOS 26 or later, Apple Silicon only.
- Distributed as a DMG from GitHub releases. Not notarized: allow Sonic once via **System Settings → Privacy & Security → Open Anyway**. Never disable Gatekeeper system-wide.

## Stack

Pure Swift, no third-party dependencies: AppKit for the launcher, SwiftUI for settings, a SwiftPM package under `apps/macos/`. See [decision 0001](docs/decisions/0001-pure-swift-no-rust-core.md).

## Docs

- [Project brief](docs/base/project-brief.md)
- [PRD](docs/base/prd.md)
- [Features](docs/base/features.md)
- [Decision records](docs/decisions/)
- [Agent rules](AGENTS.md)

## License

[MIT](LICENSE)
