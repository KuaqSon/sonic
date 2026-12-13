# Contributing to Sonic

Thanks for helping make Sonic better! Bug reports, ideas and pull requests are all welcome. This page explains how to send them so they land smoothly.

## Sonic's scope

Sonic opens apps, files and folders by name, fast. Most of what it leaves out, it leaves out on purpose:

- ✅ Speed fixes, bug fixes, better matching and ranking, accessibility, clearer wording.
- ❌ Recursive or content search, plugins, clipboard history, snippets, calculator, web search, AI, sync, telemetry.

If you're not sure where an idea fits, open an issue and ask. That's quicker for everyone than a pull request that can't be merged.

## Reporting a bug

Open an [issue](https://github.com/KuaqSon/sonic/issues) and include:

- your Sonic version (shown in settings) and your macOS version;
- the steps to reproduce it, what you expected, and what happened;
- a screenshot or screen recording if it's visual.

For a wrong or missing search result, include the query you typed and the name of the item you expected to see.

## Suggesting a feature

Open an issue before writing code. Describe the problem you're trying to solve, not only the solution. It helps to say how often you run into it.

## Development setup

You need macOS 26 or later, Apple Silicon, and Xcode 26 (or its command line tools). The app is a SwiftPM package under `apps/macos`:

```sh
cd apps/macos
swift build              # debug build
swift test               # unit tests
swift test -c release    # also runs the 50,000-item search timing test
scripts/bundle.sh        # builds build/Sonic.app (release, arm64, ad hoc signed)
```

Quit any installed copy of Sonic before you run `build/Sonic.app`, so the two don't fight over the shortcut.

### Project layout

| Path | What lives there |
|---|---|
| `apps/macos/Sources/SonicCore` | Scanning, matching, ranking. No UI, fully unit-tested. |
| `apps/macos/Sources/Sonic` | The app: launcher panel (AppKit), settings and first-run guide (SwiftUI). |
| `apps/macos/Tests/SonicCoreTests` | Tests for `SonicCore`. |
| `docs/base` | Project brief and feature reference. |
| `docs/decisions` | Architecture decision records. |

Read [`docs/base/features.md`](docs/base/features.md) before you change behavior. It is the reference for how Sonic is supposed to work.

## Guidelines

- **Performance comes first.** The launcher must appear within 50 ms and show results within one frame (16 ms) of a keystroke, and it must use no CPU while idle. No timers, no polling, and no work on the main thread that could grow with the number of files.
- **No third-party dependencies.** Sonic is pure Swift on Apple frameworks. If you think a dependency is worth it, raise it in an issue first.
- **Logic goes in `SonicCore`, with tests.** If you change matching, ranking, scanning or parsing, add or update a test in `SonicCoreTests`.
- **Use system colors and fonts** so Sonic follows Light/Dark mode, contrast settings and the accent color.
- **Keep the docs in sync.** If behavior changes, update `docs/base/features.md` and the README in the same pull request.
- **Recording an architectural choice?** Add a record to `docs/decisions/` (see the existing ones for the format).

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/) as a single subject line with no body:

```
<type>(<scope>): <description>
```

- `type`: `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `style`, `build`, `ci`, `chore` or `revert`.
- `scope`: `macos` for app changes, `docs` or `tools` for those folders.
- `description`: imperative mood, lowercase, no trailing period, about 72 characters max for the whole line.

```
fix(macos): keep selection when results refresh
perf(macos): skip folding for ascii-only names
```

## Pull requests

Before you open one:

- [ ] There's an issue for it, unless it's a small fix.
- [ ] `swift build` and `swift test` pass in `apps/macos`.
- [ ] If you touched search, `swift test -c release` passes too.
- [ ] You tried the change in the bundled app (`scripts/bundle.sh`).
- [ ] Docs are updated if behavior changed.
- [ ] UI changes include a before/after screenshot.

Keep each pull request focused on one change; small ones are reviewed faster.

## License

By contributing, you agree that your work is released under the [MIT License](LICENSE).
