# 0001. Pure Swift app, no Rust search core

- Date: 2026-12-11
- Status: Accepted

## Context

Sonic is a macOS launcher (macOS 26+, arm64) that opens apps, files, and folders by name. The original brief called for a Swift + AppKit shell around a Rust core with a parallel scanner and an on-disk mmap index, sized for 500k+ paths under the home directory.

The owner then narrowed file search to the direct children (files and folders, one level, no recursion) of `~/Desktop`, `~/Documents`, and `~/Downloads`. The whole catalog, apps included, is now a few thousand entries.

## Decision

Build Sonic entirely in Swift, as a SwiftPM package under `apps/macos/` with no third-party dependencies. Apps and files share one in-memory catalog and one synchronous fuzzy matcher that runs on pre-normalized byte keys. This supersedes the earlier "Rust index/search core" decision.

## Alternatives considered

- **Rust for the fuzzy matcher only.** Rejected: a second toolchain, a static library, and an FFI boundary for work that takes well under 1 ms in either language.
- **Rust core with an mmap index.** Rejected: only pays off at hundreds of thousands of paths, which the narrowed scope no longer has.
- **Spotlight queries (`NSMetadataQuery`).** Rejected: little control over ranking, and asynchronous results make visible reordering likely.

## Consequences

- One language, one build step, no FFI; the matcher is unit-testable with `swift test`.
- File results are computed synchronously in the same frame as app results, so results never arrive late or reorder.
- If file search later expands to recursive or home-wide scope, a real index will have to be designed then; that would be the moment to revisit Rust.
- The matcher must not operate on Swift `String`/`Character` in the hot path; it works on normalized UTF-8 bytes.
