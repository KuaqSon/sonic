# Sonic — Features

Last updated: 2026-12-13

How each feature behaves. Goals, performance targets and architecture are in the [project brief](project-brief.md).

## Launcher window

- A global shortcut toggles the panel (default ⌘Space, changeable in settings). Esc or a click outside also closes it.
- The panel never activates Sonic or takes focus from the current app.
- It appears on every Space and above fullscreen apps, on the screen that holds the pointer. Its size is fixed.
- It can be dragged, and it reopens at the dragged position until the position is reset in settings or that screen is disconnected.
- It always opens with an empty input and the recently used items.
- It fades in with opacity and scale in under 150 ms and hides instantly.
- Sonic has a Dock icon only while the settings or first-run window is open.

## Search sources

- **Apps:** `/Applications`, `/System/Applications`, `~/Applications`, `/System/Library/CoreServices/Applications`, `/System/Cryptexes/App/System/Applications` (Safari), one level of subfolders inside each, and Finder. Apps match by their localized name and by their bundle file name.
- **Files and folders:** the direct children of `~/Desktop`, `~/Documents` and `~/Downloads`. Sonic never descends into subfolders, and hidden items are skipped. A folder that Sonic may not read is skipped silently.
- Both lists update by themselves when the folders change.

## Matching and ranking

- Matching ignores case and diacritics, and treats `đ` as `d`: `tai lieu` finds `Tài liệu`. Composed and decomposed Unicode names match the same way.
- A query matches a name when its characters appear in the name in order. A query of several words also matches when every word matches, in any order; the weakest word sets the rank.
- Kinds of match, best first, for `Visual Studio Code`: start of the name (`vis`), start of a word (`stu`), initials (`vsc`), contiguous inside a word (`sual`), scattered (`vlcd`).
- Within one kind, shorter names rank higher. Items opened often or recently get a bonus.
- Apps are listed first (up to 6), then files and folders (up to 12).
- An empty query shows recently used items: up to 5 apps and 3 files and folders. Before anything has been opened, it shows a hint to start typing.
- The list changes only when the user types. Changes on disk take effect on the next keystroke.
- The input works with Telex and VNI. Results update while a word is being composed, and Enter opens nothing until the input method has committed the text.

## Results and actions

Results are split into titled groups. The first result is selected whenever the list changes, and the matching part of each name is emphasized. Each result shows its kind (`Application`, `Folder`, or the file extension) and, for files and folders, the folder it lives in. A query that matches nothing shows "no results" and a note about what Sonic searches.

| Key | Action |
|---|---|
| ↑ / ↓ | Move the selection |
| Enter | Open the item and close the panel |
| ⌘Enter | Reveal the item in Finder and close the panel |
| ⌘C | Copy the item's path |
| ⌘, | Open settings |
| Esc | Close the panel |

A click selects a result and a double-click opens it. The action bar at the bottom has buttons for the same three actions and for settings. If an item no longer exists when it is opened, the panel closes and the lists are refreshed.

## First run

A guide with two steps, each of which can be skipped. **Done** closes it for good; **Later** shows it again at the next launch.

1. **Free ⌘Space.** Sonic cannot disable Spotlight's shortcut itself. It opens the right System Settings page and shows whether Spotlight still holds the shortcut.
2. **Folder access.** **Grant Access** reads the three folders so that macOS shows its permission prompts. Until it is pressed, here or in settings, Sonic searches only apps and reads no folder.

## Settings

- **General.** Change the global shortcut (it needs ⌘, ⌥ or ⌃; if the new one cannot be registered, the old one stays). Reset the launcher position. Launch at login, on by default.
- **Updates.** Check for a newer version at launch (on by default) or with **Check Now**. A newer version links to its GitHub release page. Sonic never downloads or installs by itself.
- **Folder access.** The status of each folder: allowed, denied (with a link to the Privacy settings), or not yet granted.
- **About** and **Quit Sonic.**

Settings opens from ⌘, or the gear button, when Sonic.app is opened again while running, and by itself at launch when the shortcut cannot be used (not registered, or Spotlight still holds ⌘Space). Warnings in settings explain a shortcut or launch-at-login problem.
