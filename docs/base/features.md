# Sonic — App Features

Last updated: 2026-12-13 · Status: implemented, pending hands-on test

This document describes how each feature behaves. Goals, performance targets, and architecture are in the [PRD](prd.md).

## Summary

| # | Feature | In one line |
|---|---|---|
| F1 | Launcher window | A global shortcut shows and hides a search panel without stealing focus |
| F2 | App search | Fuzzy search over installed apps |
| F3 | File and folder search | Fuzzy search over the top level of Desktop, Documents, Downloads |
| F4 | Result actions | Open, reveal in Finder, copy path, from the keyboard, the mouse or the action bar |
| F5 | Vietnamese support | Accent-insensitive matching and correct input-method handling |
| F6 | Ranking | Match quality plus frequency and recency of use |
| F7 | First run | Guides the user through the Spotlight shortcut and folder access; can be postponed |
| F8 | Settings | Shortcut, launch at login, update check, folder access, about, quit |

## F1. Launcher window

- A global shortcut toggles the panel. The default is ⌘Space and it can be changed in settings.
- The panel closes on the shortcut, on Esc, or on a click outside it.
- It appears on every Space and above fullscreen apps, on the screen that holds the pointer.
- It can be dragged by any empty part of the panel. After a drag it reopens at that position every time, until the position is reset in settings or that screen is disconnected; then it goes back to the default place on the pointer's screen.
- It does not activate Sonic or take focus from the current app. Closing it returns the user to exactly where they were typing.
- The panel has a fixed size and does not resize with the results.
- Every time it opens, the input is empty and the list shows recently used items (see F6), or a hint when there is no history yet.
- It appears immediately and fades in using only opacity and scale, in under 150 ms. It hides instantly.
- Sonic has no Dock icon while only the launcher is in use. The icon appears only while the settings or first-run window is open, and goes away when the last of them closes.

## F2. App search

- Sources: `/Applications`, `/System/Applications`, `~/Applications`, `/System/Library/CoreServices/Applications`, one level of subfolders inside each (for example `Utilities`), and Finder.
- Apps are listed by their localized display name.
- The list updates by itself when an app is installed or removed.

## F3. File and folder search

- Sources: the direct children of `~/Desktop`, `~/Documents`, and `~/Downloads`. Both files and folders are included.
- Sonic never descends into subfolders, and the three folders are fixed.
- Hidden items are skipped.
- The list updates by itself when one of the three folders changes.
- Each result shows its kind on the right (`Application`, `Folder`, or the file extension in capitals, `File` when there is none) and, for files and folders, the folder it lives in.
- A folder Sonic is not allowed to read is skipped silently; the rest keeps working.

## F4. Result actions

The list is split into titled groups (apps, then files and folders). Group titles cannot be selected and ↑ / ↓ skip them. The first result is selected as soon as the list changes. In the name of each result, the part that matches the query is emphasized (when the query matches a contiguous stretch of the name).

An action bar at the bottom shows the three actions with their keys and a settings button. The actions apply to the selected result and are shown only while a result is selected. With a query that matches nothing, the list shows "no results" with the query and a note that Sonic only searches apps and the items directly inside Desktop, Documents and Downloads.

| Key | Action |
|---|---|
| ↑ / ↓ | Move the selection |
| Enter | Open the selected item and close the panel |
| ⌘Enter | Reveal the item in Finder and close the panel |
| ⌘C | Copy the item's path |
| ⌘, | Open settings |
| Esc | Close the panel |

With the mouse, a click selects a result and a double-click opens it. The action bar buttons (Open, Show in Finder, Copy Path) do the same as Enter, ⌘Enter and ⌘C, and the gear button opens settings.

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
- An empty query shows recently used items: up to 5 apps and 3 files and folders, most recently used first, under "recent" group titles. Items that no longer exist are not shown. Before anything has been opened, the list shows a hint to start typing instead.
- The list on screen never reorders by itself. It changes only when the user types. Changes on disk while the panel is open take effect on the next keystroke. Order may differ between sessions as usage accumulates.

## F7. First run

A short guide with two steps, each of which can be skipped. Two buttons close it:

- **Done** marks the guide as done; it does not show again.
- **Later** closes it without marking it done; it shows again at the next launch.

Either way, settings opens afterwards if the shortcut cannot be used (see F8).


1. **Free ⌘Space.** Sonic cannot disable Spotlight's shortcut itself. It opens the right System Settings page, and shows whether Spotlight still holds the shortcut.
2. **Folder access.** Sonic explains why it reads the three folders. The **Grant Access** button reads them so that macOS shows its own permission prompts, then each folder shows whether it could be read. Until the user presses it, only apps are searched and no folder is read. Skipping the step leaves it that way until **Grant Access** is pressed in settings.

## F8. Settings

The settings window and the first-run guide open in the middle of the screen.

Sections, top to bottom:

- **General.**
  - Global shortcut, shown as keys, with **Change…**. While recording it shows "Press a new shortcut…" and the button becomes **Cancel** (Esc also cancels). A shortcut needs ⌘, ⌥ or ⌃. If the new shortcut cannot be registered, the old one stays and a warning says so. A warning also appears if the current shortcut is not registered or Spotlight still holds ⌘Space.
  - **Reset to Center**, which forgets a dragged launcher position so the panel opens at its default place again.
  - Launch at login, as a switch. It is on by default: Sonic registers itself the first time it runs, and turning the switch off sticks. A warning appears if macOS needs the user to approve it or registering fails.
- **Updates.**
  - A switch for checking for a newer version at launch. It is on by default; when off, Sonic sends no request at launch.
  - The current version and **Check Now**, which checks now (disabled while a check runs). The result, from either a launch check or this button, is one of: up to date; a newer version is available, with **Download** opening its GitHub release page; or the check failed.
  - Sonic never downloads or installs by itself and runs no background updater.
- **Folder access.** One row per folder (Desktop, Documents, Downloads) showing allowed, denied (with a button to the Privacy settings page), or not yet granted. While file search is off, a **Grant Access** button turns it on and triggers the macOS prompts. A denied folder is skipped and Sonic keeps working.
- **About.** The app icon, name, version, a one-line description, and a link to the GitHub repository.
- **Quit Sonic.** Quits Sonic.

Settings opens by itself at launch when the shortcut cannot be used (not registered, or Spotlight holds ⌘Space), since the launcher cannot be reached otherwise. It also opens when Sonic.app is opened again while running (before the first-run guide is finished with Done, the guide shows instead), or ⌘, in the launcher, or the gear button. Closing it returns focus to the app that was in front before.

## Not features

Recursive search, extra search folders, exclusion patterns, hidden files, file content search, extensions, clipboard history, snippets, window management, calculator, AI, web search, accounts, sync, telemetry.
