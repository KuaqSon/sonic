# Sonic (macOS)

Sonic is a macOS launcher. Press a global shortcut, type, and open apps and the files and folders directly inside Desktop, Documents and Downloads. It requires macOS 26+ on Apple Silicon.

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
