# Sonic — Product Requirements

Last updated: 2026-12-11 · Status: design settled, implementation not started

For the short version see the [project brief](project-brief.md). Feature behavior is specified in [features](features.md) and is not repeated here.

## 1. Owner's needs

1. Replace Spotlight, invoked with ⌘Space.
2. Keep the feature set simple.
3. Search apps.
4. Search file names, only at the top level of Desktop, Documents, and Downloads.
5. Search folder names, in the same scope.
6. Optimize performance; be faster than Spotlight.
7. Smooth animation.
8. Lowest possible resource use.
9. No App Store release.
10. Install from an ordinary downloaded DMG.
11. Users are clearly warned and consent themselves to running the app; they allow Sonic alone and never disable Gatekeeper system-wide.

## 2. Goals

- The user presses ⌘Space, types a few characters, presses Enter, and lands on the right app, file, or folder without perceiving a delay at any step.
- Sonic runs all day without showing up among processes that use CPU or memory.

## 3. Non-goals

- Recursive search, search outside the three folders, hidden files, configurable scope.
- File content search.
- Extensions, plugins, scripts.
- Clipboard history, snippets, window management, calculator, AI, web search.
- Intel Macs and macOS older than 26.
- Cloud sync, accounts, telemetry.

## 4. Target users

At first: the project owner and technically comfortable users who accept the "Open Anyway" step for an app that is not notarized. They type Vietnamese (Telex, VNI).

## 5. Functional requirements

See [features](features.md), F1–F8.

## 6. Non-functional requirements

These numbers are targets to measure against. None has been verified yet.

| Metric | Target |
|---|---|
| Shortcut press to window visible | under 50 ms |
| Keystroke to results (apps and files) | under 16 ms (one frame) |
| Resident memory | under 80 MB |
| CPU while idle | 0%, no timers, no polling |
| Animation | opacity and transform only, under 150 ms |

Experience rule: the list on screen never reorders by itself.

## 7. Success criteria

- The owner disables Spotlight and uses Sonic daily without going back.
- The targets in section 6 are met when measured with Instruments on real hardware.
- Updating does not force users to grant folder access again (depends on the hypothesis in section 10).

## 8. Architecture

| Part | Choice | Reason |
|---|---|---|
| Language and build | Swift 6, a SwiftPM package under `apps/macos/`, no third-party dependencies | One language, one build step |
| App shell | Agent app, no Dock icon | Low background memory |
| Window | Non-activating `NSPanel`, created at launch, only shown and hidden | Visible within one frame, never steals focus |
| Input and list | Plain AppKit | Fast continuous updates, correct Vietnamese input-method behavior |
| Shortcut | Carbon `RegisterEventHotKey` | Needs no permission, costs nothing while idle |
| Catalog | One in-memory array of apps, files, and folders (a few thousand entries) | Small enough that no on-disk index is needed |
| Matching and ranking | One shared fuzzy matcher over pre-normalized byte keys, run synchronously | Well under 1 ms; results land in the same frame |
| Catalog updates | FSEvents; only the changed folder is re-read | No periodic scanning |
| Usage history | Open count and last-used time in `UserDefaults` | No database needed |
| Settings and first run | SwiftUI | Off the hot path |

Per keystroke: normalize the query, score the whole catalog, show apps above files and folders. This happens in one synchronous pass, so no result ever arrives late.

The matcher must not work on Swift `String` or `Character` values in the hot path; it works on normalized UTF-8 bytes.

## 9. Decisions

### Settled by the owner

| # | Decision | Notes |
|---|---|---|
| D1 | The app is named Sonic | |
| D2 | Scope: apps, file names, folder names | Keep it simple |
| D3 | Performance comes first | |
| D4 | Apple Silicon only, macOS 26 or later | One architecture, no compatibility code |
| D5 | No App Store | |
| D6 | No Homebrew | Direct DMG instead |
| D7 | Start unsigned by a Developer ID, ship the DMG first | Not yet in the Apple Developer Program |
| D8 | Guide users to allow Sonic alone, never to disable Gatekeeper | Does not weaken protection for other apps |
| D9 | File search covers only the top level of Desktop, Documents, Downloads; files and folders | 2026-12-11 |
| D10 | Pure Swift, no Rust core | 2026-12-11; see [decision 0001](../decisions/0001-pure-swift-no-rust-core.md) |

### Technical defaults

Proposed during design and not objected to, but not confirmed one by one.

| # | Default | Rejected alternative |
|---|---|---|
| P1 | Swift + AppKit shell | Electron, Tauri, custom-drawn UI (heavy, or loses native behavior and risks input-method bugs) |
| P2 | Own in-memory catalog, no Spotlight queries | `NSMetadataQuery` (little control over ranking, asynchronous results) |
| P3 | Folder access through the prompts macOS shows on first read, explained beforehand | Full Disk Access (too broad for an app without a Developer ID) |
| P4 | Sign every build with one fixed certificate, chosen by the signing experiment | Ad-hoc signing only (the signature changes with every build) |
| P5 | Update check as a single request at launch | A background updater process |
| P6 | AppKit on the hot path, SwiftUI only for settings and first run | SwiftUI throughout |
| P7 | SwiftPM package, no Xcode project file | Xcode project |
| P8 | Bundle ID `dev.qson.sonic`, open source under MIT, DMG on GitHub Releases | |

## 10. Risks and hypotheses

| Risk | Level | Response |
|---|---|---|
| Folder access is lost after every update because the code signature changes | High | Test first: build two versions, grant access on the first, install the second over it. If access is still lost, the README says so and Developer ID moves earlier |
| Install friction ("Open Anyway") loses mainstream users | Medium | Illustrated instructions; move to Developer ID once there are real users |
| The name "Sonic" collides with a famous brand | Medium if released widely | Reconsider before public promotion |
| Gatekeeper and permission behavior changes between macOS versions | Medium | Test on macOS 26 and the latest release |
| Users later want search deeper than one level | Low | That needs a real index; revisit decision 0001 then |

## 11. Open questions

1. Bundle ID, license, and DMG host currently use the defaults in P8 and are not individually confirmed. The bundle ID must be final before the first release, because changing it later loses users' settings and permissions.
2. When to move to Developer ID signing. Default: when there are users other than the owner, or if the signing experiment fails.
3. The GitHub repository name used by the update check.

## 12. Release

- Build for arm64 with a minimum macOS version of 26.
- Package a DMG with a drag-to-Applications shortcut.
- Publish a SHA-256 for each release.
- The download page and README state, before the download: the app is not notarized by Apple, why, and the three steps to allow it:
  1. Open Sonic; macOS blocks it.
  2. Go to System Settings → Privacy & Security → Security and click Open Anyway.
  3. Enter the Mac's password.
- Never instruct users to disable Gatekeeper system-wide.

## 13. Roadmap

| Stage | Content | Outcome |
|---|---|---|
| M0 | Signing experiment with a minimal app | Know whether folder access survives an update |
| M1 | App shell, panel, shortcut, app catalog, fuzzy matching, opening apps | Replaces Spotlight for launching apps |
| M2 | Top-level files and folders, FSEvents, secondary actions, Vietnamese matching | Files and folders are searchable |
| M3 | Usage-based ranking, settings, first run | Feature complete |
| M4 | Measure against section 6 and optimize | Performance budget met |
| M5 | DMG packaging, README, instructions | First release |

## 14. Background

**How Raycast evolved.**
- The first version was a native Swift + AppKit app with custom UI components; it avoided SwiftUI over crash and performance concerns. File search relied on the Spotlight index.
- The new version moved the UI to React in a WebView to share it between macOS and Windows, and replaced Spotlight with its own Rust indexer. By their published numbers, memory grew from roughly 200–300 MB to 350–450 MB.
- What Sonic takes from this: the native shell of the first version, without the WebView, Node, or extension system. Their Rust indexer serves disk-wide search, which Sonic's few-thousand-entry scope does not need.

**Tinycast.** An open-source app in Swift 6, SwiftUI, and AppKit with no third-party libraries; it searches files through Spotlight, reports under 100 MB of memory, and requires macOS 26.

**Distribution on macOS.**
- Since macOS Sequoia, apps that are not notarized can no longer be opened with Control-click; users must click Open Anyway in Privacy & Security.
- Apple Silicon does not run code with no signature at all, so every build carries at least an ad-hoc signature.
- Homebrew disabled casks that fail Gatekeeper checks in September 2026 and removed the `--no-quarantine` flag. This is one reason the Homebrew route was dropped.

**References.**
- [Raycast](https://www.raycast.com/)
- [How the Raycast API and extensions work](https://raycast.com/blog/how-raycast-api-extensions-work)
- [A Technical Deep Dive Into the New Raycast](https://www.raycast.com/blog/a-technical-deep-dive-into-the-new-raycast)
- [Raycast Manual: File Search](https://manual.raycast.com/file-search)
- [Tinycast](https://github.com/abue-ammar/tinycast)
- [Apple: Updates to runtime protection in macOS Sequoia](https://developer.apple.com/news/?id=saqachfa)
- [Apple: Open a Mac app from an unknown developer](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unidentified-developer-mh40616/mac)
- [Homebrew 5.0.0](https://brew.sh/2025/11/12/homebrew-5.0.0)
- [Homebrew: Acceptable Casks](https://docs.brew.sh/Acceptable-Casks)
