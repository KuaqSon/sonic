# Sonic — App Features

Last updated: 2026-12-11 · Status: specified, not yet implemented

This document describes how each feature behaves. Goals, performance targets, and architecture are in the [PRD](prd.md).

## Summary

| # | Feature | In one line |
|---|---|---|
| F1 | Launcher window | A global shortcut shows and hides a search panel without stealing focus |
| F2 | App search | Fuzzy search over installed apps |
| F3 | File and folder search | Fuzzy search over the top level of Desktop, Documents, Downloads |
| F4 | Result actions | Open, reveal in Finder, copy path, all from the keyboard |
| F5 | Vietnamese support | Accent-insensitive matching and correct input-method handling |
| F6 | Ranking | Match quality plus frequency and recency of use |
| F7 | First run | Guides the user through the Spotlight shortcut and folder access |
| F8 | Settings | Shortcut, launch at login, update check, folder access status |

## F1. Launcher window

- A global shortcut toggles the panel. The default is ⌘Space and it can be changed in settings.
- The panel closes on the shortcut, on Esc, or on a click outside it.
- It appears on every Space and above fullscreen apps, on the screen that holds the pointer.
- It does not activate Sonic or take focus from the current app. Closing it returns the user to exactly where they were typing.
- Every time it opens, the input is empty and the list is empty.
- It appears immediately and fades in using only opacity and scale, in under 150 ms. It hides instantly.
- Sonic has no Dock icon.

## F2. App search

- Sources: `/Applications`, `/System/Applications`, `~/Applications`, `/System/Library/CoreServices/Applications`, one level of subfolders inside each (for example `Utilities`), and Finder.
- Apps are listed by their localized display name.
- The list updates by itself when an app is installed or removed.

## F3. File and folder search

- Sources: the direct children of `~/Desktop`, `~/Documents`, and `~/Downloads`. Both files and folders are included.
- Sonic never descends into subfolders, and the three folders are fixed.
- Hidden items are skipped.
- The list updates by itself when one of the three folders changes.
- Each result shows whether it is a file or a folder, and the folder it lives in.
- A folder Sonic is not allowed to read is skipped silently; the rest keeps working.

## F4. Result actions

| Key | Action |
|---|---|
| ↑ / ↓ | Move the selection |
| Enter | Open the selected item and close the panel |
| ⌘Enter | Reveal the item in Finder and close the panel |
| ⌘C | Copy the item's path |
| ⌘, | Open settings |
| Esc | Close the panel |

If an item no longer exists when the user opens it, the panel closes and the lists are refreshed.

## F5. Vietnamese support

- Matching ignores case and diacritics, and treats `đ` as `d`. Typing `tai lieu` finds `Tài liệu`.
- Names stored in decomposed Unicode form match the same way as composed ones.
- The input field works with Telex and VNI. Results update while a word is still being composed, and Enter does not open a result until the input method has committed the text.

## F6. Matching and ranking

A query matches a name when its characters appear in the name in order. Better kinds of match rank higher:

| Rank | Kind of match | Example for `Visual Studio Code` |
|---|---|---|
| 1 | Start of the name | `vis` |
| 2 | Start of a word | `stu` |
| 3 | Initials of consecutive words | `vsc` |
| 4 | Contiguous inside a word | `sual` |
| 5 | Scattered, in order | `vlcd` |

- Within the same kind, shorter names rank higher.
- Items the user opens often or opened recently get a bonus.
- Apps are listed first, then files and folders. Each group is capped (6 apps, 12 files and folders).
- An empty query shows nothing.
- The list on screen never reorders by itself. It changes only when the user types. Changes on disk while the panel is open take effect on the next keystroke. Order may differ between sessions as usage accumulates.

## F7. First run

A short guide with two steps, each of which can be skipped:

1. **Free ⌘Space.** Sonic cannot disable Spotlight's shortcut itself. It opens the right System Settings page, and shows whether Spotlight still holds the shortcut.
2. **Folder access.** Sonic explains why it reads the three folders, then reads them so that macOS shows its own permission prompts.

## F8. Settings

- Change the global shortcut. A warning appears if the shortcut cannot be registered or Spotlight still holds ⌘Space.
- Launch at login.
- Access status for each of the three folders, with a button to the Privacy settings page.
- Update check: one request at launch to the latest GitHub release. If a newer version exists, settings shows a download link. Sonic never downloads or installs by itself and runs no background updater.

## Not features

Recursive search, extra search folders, exclusion patterns, hidden files, file content search, extensions, clipboard history, snippets, window management, calculator, AI, web search, accounts, sync, telemetry.
