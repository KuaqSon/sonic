<div align="center">

<img src=".github/assets/icon.png" width="128" alt="Sonic app icon">

# Sonic

**Type. Enter. Done.**

A tiny macOS launcher for ⌘Space. Type a few letters, press Enter, and you're there.<br>
It opens apps, files and folders, and that's all it does.

[![Download](https://img.shields.io/github/v/release/KuaqSon/sonic?label=Download&style=for-the-badge&color=3478f6)](https://github.com/KuaqSon/sonic/releases/latest)
&nbsp;
![macOS 26+](https://img.shields.io/badge/macOS-26%2B-111?style=for-the-badge&logo=apple)
&nbsp;
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-only-6e40c9?style=for-the-badge)
&nbsp;
![MIT](https://img.shields.io/badge/license-MIT-555?style=for-the-badge)

[Install](#install) · [Features](#what-it-does) · [FAQ](#faq) · [Privacy](#privacy) · [Build from source](#build-from-source)

<br>

<img src=".github/assets/hero.jpg" alt="The Sonic launcher showing results for the query “fi”: Finder, Firefox and Figma, then matching files and folders" width="880">

</div>

---

## Install

> [!IMPORTANT]
> Requires **macOS 26 or later** on **Apple Silicon**.

1. Download **[Sonic-0.1.0.dmg](https://github.com/KuaqSon/sonic/releases/download/v0.1.0/Sonic-0.1.0.dmg)**. Newer versions, when there are any, are on **[GitHub Releases](https://github.com/KuaqSon/sonic/releases/latest)**.
2. Open the DMG and drag **Sonic** into **Applications**.
3. Open Sonic. macOS blocks it the first time, because Sonic is not notarized yet.
4. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**, then enter your password.

Prefer the Terminal? After step 2, this does the same as steps 3 and 4. It clears the download flag on Sonic alone, then opens it:

```sh
xattr -dr com.apple.quarantine /Applications/Sonic.app && open /Applications/Sonic.app
```

> [!WARNING]
> That allows Sonic and nothing else. Never turn off Gatekeeper system-wide to run an app.

<details>
<summary><b>Verify the download (optional)</b></summary>

```sh
shasum -a 256 ~/Downloads/Sonic-<version>.dmg
```

Compare the output with the SHA-256 listed on the release page.

</details>

## Why Sonic?

A launcher should get out of your way. Sonic does one job, opening things by name, so it can do it fast:

- ⚡️ **Shows up the instant you press the shortcut.** The window is created at launch, then only shown and hidden.
- 🎯 **Results in the same frame as your keystroke.** Search runs on every key press with no debounce and no network.
- 🧘 **The list never reorders on its own.** It changes only when you type.
- 🪶 **Costs nothing while idle.** No timers, no polling, no Dock icon.
- 🔒 **No telemetry or accounts.** It doesn't send data anywhere except an update check, which you can turn off.

## What it does

<table>
<tr>
<td width="50%" valign="top">

### 🔍 Finds apps, files and folders

Apps in the standard application folders, plus the files and folders sitting directly inside `~/Desktop`, `~/Documents` and `~/Downloads`. Both lists refresh by themselves when something changes on disk.

### 🧠 Matches the way you think

| You type | It finds | Match type |
|---|---|---|
| `vis` | **Vis**ual Studio Code | start of name |
| `stu` | Visual **Stu**dio Code | start of word |
| `vsc` | **V**isual **S**tudio **C**ode | initials |
| `code vis` | Visual Studio Code | words in any order |

Better matches come first. Things you open often or recently get a boost.

</td>
<td width="50%" valign="top">

### 🇻🇳 Accent-insensitive

`tai lieu` finds `Tài liệu`, and `d` matches `đ`. Typing with Telex or VNI works fine: results update while you're still composing a word.

<img src=".github/assets/vietnamese.jpg" alt="Sonic finding “Tài liệu học tập” and other Vietnamese file names for the query “tai lieu”">

</td>
</tr>
</table>

### ⌨️ Keyboard first

| Key | Action |
|---|---|
| <kbd>⌘</kbd> <kbd>Space</kbd> | Show or hide Sonic (you can change this) |
| <kbd>↑</kbd> <kbd>↓</kbd> | Move the selection |
| <kbd>Enter</kbd> | Open |
| <kbd>⌘</kbd> <kbd>Enter</kbd> | Show in Finder |
| <kbd>⌘</kbd> <kbd>C</kbd> | Copy the path |
| <kbd>⌘</kbd> <kbd>,</kbd> | Settings |
| <kbd>Esc</kbd> | Close |

When the search box is empty, Sonic lists what you opened recently, so reopening something is just <kbd>⌘</kbd> <kbd>Space</kbd> <kbd>Enter</kbd>.

## First run

A short two-step guide walks you through setup. You can skip either step.

1. **Free up ⌘Space.** Sonic can't disable Spotlight's shortcut for you. The guide opens the right settings page: go to **Keyboard → Keyboard Shortcuts → Spotlight** and turn off *Show Spotlight search*. If you'd rather keep Spotlight, pick a different shortcut in Sonic's settings.
2. **Grant folder access.** Click **Grant Access** and macOS will ask for permission to read Desktop, Documents and Downloads. Until you do, Sonic searches apps only.

Sonic launches at login by default. You can turn that off in settings, along with the shortcut, the update check and the launcher position.

## Updates

Sonic checks GitHub for a new release when it launches and links you to the download. It never downloads or installs anything by itself. You can turn the check off in settings, or run it whenever you like with **Check Now**.

## Privacy

Sonic makes one network request: when it launches, it asks `api.github.com` for the latest release of this repo. Turn the update check off and Sonic never connects to the network.

Sonic only reads file and folder names, never their contents. Your open history, used for ranking, stays in Sonic's local preferences on your Mac.

## FAQ

<details>
<summary><b>⌘Space still opens Spotlight</b></summary>

Spotlight still owns the shortcut. Turn it off in **System Settings → Keyboard → Keyboard Shortcuts → Spotlight**, or pick another shortcut in Sonic's settings (<kbd>⌘</kbd> <kbd>,</kbd>). When the shortcut can't be used, Sonic opens its settings by itself and explains why.

</details>

<details>
<summary><b>My files don't show up</b></summary>

Sonic searches only the items sitting directly inside `~/Desktop`, `~/Documents` and `~/Downloads`. It doesn't look in subfolders or show hidden files. If nothing from those folders appears, open Sonic's settings. **Folder access** shows the status of each folder and links to **Privacy & Security → Files & Folders** if access was denied.

</details>

<details>
<summary><b>macOS asked for folder access again after an update</b></summary>

That's expected for now. Sonic isn't signed with an Apple Developer ID yet, so macOS can treat each new version as a different app. Allow access again and you're set.

</details>

<details>
<summary><b>How do I open Sonic's settings?</b></summary>

Press <kbd>⌘</kbd> <kbd>,</kbd> while the launcher is open, click the gear in its bottom-right corner, or open Sonic.app again from Applications.

</details>

<details>
<summary><b>How do I uninstall Sonic?</b></summary>

Click **Quit Sonic** in settings, move Sonic.app from Applications to the Trash, and optionally remove its preferences:

```sh
defaults delete dev.qson.sonic
```

</details>

## What it won't do, on purpose

Searching inside subfolders or file contents · plugins · clipboard history · snippets · calculator · web search · AI · sync · telemetry.

Sonic keeps a narrow scope on purpose, so it stays fast and light.

## Performance targets

| Metric | Target |
|---|---|
| Shortcut to window visible | < 50 ms |
| Keystroke to results | < 16 ms (one frame) |
| Resident memory | < 80 MB |
| CPU while idle | 0% |

Search speed is covered by a test that searches 50,000 items. The other targets haven't been measured yet. See [how to measure them](apps/macos/README.md#measuring-performance).

## Build from source

Sonic is written in pure Swift with no third-party dependencies. It uses AppKit for the launcher and SwiftUI for settings.

```sh
git clone https://github.com/KuaqSon/sonic.git
cd sonic/apps/macos
swift test               # unit tests
scripts/bundle.sh        # builds build/Sonic.app
scripts/bundle.sh --dmg  # also builds the DMG
```

More details are in [apps/macos/README.md](apps/macos/README.md). Project docs: [brief](docs/base/project-brief.md) · [features](docs/base/features.md).

## Contributing

Bug reports and ideas are welcome in [Issues](https://github.com/KuaqSon/sonic/issues). Sonic keeps a narrow scope on purpose, so please open an issue to discuss a new feature before you send a pull request. See [CONTRIBUTING.md](CONTRIBUTING.md) for setup and guidelines.

## License

[MIT](LICENSE) © 2026 Quang Son Nguyen
