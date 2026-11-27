# QuickNotes

A small macOS menu bar app for taking notes from a keyboard shortcut.

| Shortcut | Action |
| --- | --- |
| ⌥⌘N | Open the quick note box (from any app) |
| ⌘↩ | Save the note |
| Esc | Close the box (your draft is kept) |
| ⇧⌥⌘N | Open the notes browser |

In the notes browser, notes are grouped by month and then by day. You can search, copy, edit and delete them.

Notes are saved to `~/Library/Application Support/QuickNotes/notes.json`.

## Build

```sh
./build.sh           # builds build/QuickNotes.app
./build.sh install   # also copies it to /Applications and starts it
```

Needs macOS 14 or later and the Xcode command line tools.
