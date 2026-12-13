# Sonic (macOS)

Sonic is a macOS launcher. Press a global shortcut, type, and open apps and the files and folders directly inside Desktop, Documents and Downloads. It requires macOS 26+ on Apple Silicon.

## What it does and does not do

- Searches apps and the files and folders directly inside `~/Desktop`, `~/Documents` and `~/Downloads`. One level only; hidden items are skipped.
- Matching ignores case and Vietnamese diacritics, so `tai lieu` finds `Tài liệu`.
- Keys: Enter opens, ⌘Enter reveals in Finder, ⌘C copies the path, ⌘, opens settings, Esc closes. With the mouse, click selects and double-click opens; the bar at the bottom has the same actions.
- An empty search shows recently used items.
- Does not do: recursive search, file content search, extensions, clipboard history, calculator, web search, or telemetry.

## Install

Sonic is not notarized by Apple and is not signed with a Developer ID, because the project is not in the Apple Developer Program yet. macOS will therefore block it the first time you open it. These steps allow Sonic alone; do not disable Gatekeeper system-wide.

1. Open the DMG and drag Sonic to Applications.
2. Open Sonic. macOS blocks it.
3. Go to System Settings → Privacy & Security → Security and click Open Anyway.
4. Enter the Mac's password.

## Verify the download

```sh
shasum -a 256 Sonic-<version>.dmg
```

Compare the output with the SHA-256 published for that release.

## First run

- Free ⌘Space: System Settings → Keyboard → Keyboard Shortcuts → Spotlight, then turn off "Show Spotlight search". Or pick another shortcut in Sonic's settings.
- Grant access to Desktop, Documents and Downloads with the "Grant Access" button; macOS then asks. "Later" closes the guide and shows it again at the next launch.
- Settings: press ⌘, or click the gear in the launcher, or open Sonic.app again (until the guide is finished with "Done", this shows the guide instead). It also opens by itself when the shortcut cannot be used. A Dock icon shows only while settings or this guide is open.
- Quit: use the quit button ("Quit Sonic") in settings.

## Updating

Sonic checks GitHub for a newer release at launch (switch it off in settings, or press "Kiểm tra ngay") and links to the download. Sonic does not install updates itself. Whether folder access survives an update has not been verified. Because releases are signed ad hoc, expect macOS to ask for folder access again after updating.

## Build and run

```sh
swift build                  # debug build
swift test                   # unit tests
swift test -c release        # also runs the release-only performance test
scripts/bundle.sh            # builds build/Sonic.app (release, arm64) and signs it
scripts/bundle.sh --dmg      # also builds build/Sonic-<version>.dmg
```

`scripts/bundle.sh` signs with the identity in the `SONIC_SIGN_IDENTITY` environment variable, and ad hoc (`-`) when it is unset:

```sh
SONIC_SIGN_IDENTITY="Developer ID Application: Name (TEAMID)" scripts/bundle.sh
```

## Measuring performance

Sonic emits two signpost intervals (subsystem `dev.qson.sonic`, category `launcher`):

- `show`: from the shortcut handler showing the panel until the panel has been ordered front and committed, which is before the 0.1 s fade-in finishes.
- `query`: from a keystroke in the search field until the results table is reloaded and laid out. The signpost message carries the result count.

To record them, build with `scripts/bundle.sh` and run `build/Sonic.app`. In Instruments, start a new trace and add the os_signpost instrument (for example in the Logging template, or added to a blank trace), choose the running Sonic process, record while opening the panel and typing, then filter the intervals by subsystem `dev.qson.sonic`.

| Metric | Target | Measured |
|---|---|---|
| Shortcut press to window visible | under 50 ms | not yet measured |
| Keystroke to results | under 16 ms | not yet measured |
| Resident memory | under 80 MB (Activity Monitor or the VM Tracker instrument) | not yet measured |
| CPU while idle | 0% | not yet measured |
| Animation | opacity and transform only, under 150 ms | not yet measured |

## License

MIT. See [LICENSE](../../LICENSE).
