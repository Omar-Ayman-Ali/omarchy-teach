# omarchy-whiteboard

**Draw on your screen, point with a laser, and switch to an infinite whiteboard, all from the Omarchy bar.**

![Code is highlighted, circled and spotlit on screen, then a diagram is drawn on the whiteboard and traced with the laser pointer](demo.gif)

<sub>The real interface over a sample desktop.</sub>

omarchy-whiteboard is an [Omarchy](https://omarchy.org) plugin for lessons, talks and screen shares. It runs inside `omarchy-shell`, with no background daemon and no network requests.

It used to be called Teach. The plugin ID (`io.github.omar-ayman-ali.teach`) and the folder your boards are saved in keep the old name, so existing installs, shortcuts and boards carry on working.

[Install](#install) · [Features](#features) · [Shortcuts](#shortcuts) · [Commands](#commands) · [Settings](#settings) · [Your files](#your-files)

## Install

Needs Omarchy 4.5 or newer.

```bash
omarchy plugin add https://github.com/Omar-Ayman-Ali/omarchy-whiteboard.git --enable
```

Then use the omarchy-whiteboard icon in the bar:

- **Left-click** opens the screen overlay.
- **Middle-click** opens the whiteboard.
- **Right-click** opens the quick controls.

<details>
<summary>Install from a local copy</summary>

Put this folder at `~/.config/omarchy/plugins/io.github.omar-ayman-ali.teach/`, with no symlinks inside it, then run:

```bash
omarchy plugin validate ~/.config/omarchy/plugins/io.github.omar-ayman-ali.teach
omarchy-shell shell rescanPlugins
omarchy plugin enable io.github.omar-ayman-ali.teach --section right
```

</details>

<details>
<summary>Dependencies</summary>

omarchy-whiteboard uses `hyprctl`, `python3` (standard library only) and the Nerd Font icons that come with Omarchy. These are optional:

| Tool | Used for |
| --- | --- |
| `wl-paste` | Pasting images from the clipboard |
| `rsvg-convert` or `magick` | PNG export |
| `zenity` | Fallback file picker |

</details>

## Features

### On your screen

- **Pen and highlighter:** smooth strokes over any app. Hold `Shift` for a straight line.
- **Laser pointer:** a glowing trail that fades by itself.
- **Spotlight:** hold `Ctrl` to dim everything except a circle around the cursor, and scroll to resize it.
- **Zoom:** magnify the desktop from 1× to 5×.
- **Click through:** switch to the cursor tool to use the apps underneath without closing omarchy-whiteboard.

### On the whiteboard

- **Infinite canvas:** pan in any direction and zoom from 20% to 800%, with a mini-map to find your way.
- **24 shapes and 6 connectors:** flowcharts, databases, servers, app windows, axes, frames and more. Connectors snap to shapes.
- **Sticky notes, text and images:** paste a screenshot or pick files. Images are copied without recompression.
- **Editing tools:** multi-select, alignment guides, duplicate, layer order, and undo and redo.
- **Saved boards:** keep up to 100 named boards. Changes save automatically.
- **Export:** SVG, or PNG at 2×.

## Shortcuts

These work while omarchy-whiteboard is open.

| Tools | |
| --- | --- |
| `1` `2` `3` `4` | Pen, highlighter, laser, eraser |
| `5` or `V` | Click through (screen), or select and move (whiteboard) |
| `P` | Colors and size |
| `[` / `]` | Smaller / larger stroke or text |
| Hold `Ctrl` | Spotlight |
| `S` | Lock the spotlight on or off |
| `W` | Switch between screen and whiteboard |
| `+` / `-` / `0` | Zoom in / out / reset |
| `Ctrl+Z` / `Ctrl+Shift+Z` | Undo / redo |
| `C` | Clear the current layer (you can undo this) |
| `Esc` | Close the popover, deselect, or close omarchy-whiteboard |

| Whiteboard | |
| --- | --- |
| `N` / `T` | Sticky note / text |
| `R` | Shapes and connectors (press again for the picker) |
| `I` / `Ctrl+V` | Insert / paste an image |
| `Scroll` | Zoom around the cursor |
| `Right-drag`, `Middle-drag` or `Space-drag` | Pan |
| `F` / `M` | Fit everything / mini-map |
| `Ctrl+S` | Save now |

<details>
<summary>More shortcuts</summary>

| Key | Action |
| --- | --- |
| `Enter` or double-click | Edit the text of the selected note, shape or frame |
| `Shift+Click` or drag on empty space | Add to the selection / select an area |
| `Ctrl+A` | Select everything |
| `Arrow keys` | Nudge the selection by 4 px, or 16 px with `Shift` |
| `Alt` while dragging | Turn off snapping |
| `Shift` while resizing an image | Stretch freely |
| `Ctrl+D` | Duplicate |
| `Ctrl+]` / `Ctrl+[` | Bring to front / send to back |
| `Delete` or `Backspace` | Delete the selection |
| `B` / `G` | Light or dark board / dot grid |
| `Shift+Scroll` | Pan sideways |
| `Alt+Scroll` | Zoom smoothly on the screen |
| `Ctrl+Y` | Redo |
| `Tab` / `Shift+Tab` | Move through the toolbar and popovers |
| `Enter` or `Space` on a button | Press it (`Shift+Enter` for its right-click action) |
| `Arrow keys` in a popover | Move between colors, shapes or boards, or change the size |

Drag the toolbar's background to move it, and double-click it to center it again. Right-click a toolbar button for its second action: Image pastes, Save saves now, Undo redoes and Zoom resets.

</details>

## Commands

Control omarchy-whiteboard from a script or a Hyprland shortcut:

```bash
omarchy-shell io.github.omar-ayman-ali.teach toggle
```

| Command | What it does |
| --- | --- |
| `toggle`, `open`, `close` | Show or hide omarchy-whiteboard |
| `whiteboard`, `spotlight` | Switch the whiteboard or spotlight |
| `tool shape`, `shape diamond`, `fill solid` | Pick a tool, shape or fill |
| `color "#FF55AA"`, `size 12` | Set the color or size |
| `addImage /path/to/image.png`, `pasteImage` | Add an image |
| `save`, `boards` | Save the current board, or print the list of boards and their IDs |
| `newBoard "Lecture 5"`, `switchBoard <id>`, `deleteBoard <id>` | Manage boards |
| `exportSvg`, `exportPng` | Export the board |
| `zoomIn`, `zoomOut`, `zoomReset`, `fit` | Zoom, or fit the board |
| `clear`, `status` | Clear the current layer, or print the current state |

<details>
<summary>Example Hyprland shortcuts</summary>

Add the ones you want to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + T", "Toggle omarchy-whiteboard", "omarchy-shell io.github.omar-ayman-ali.teach toggle")
o.bind("SUPER + ALT + W", "Open the whiteboard", "omarchy-shell io.github.omar-ayman-ali.teach whiteboard")
o.bind("SUPER + ALT + P", "Spotlight", "omarchy-shell io.github.omar-ayman-ali.teach spotlight")
o.bind("SUPER + Z", "Zoom in (omarchy-whiteboard)", "omarchy-shell io.github.omar-ayman-ali.teach zoomIn")
o.bind("SUPER + SHIFT + Z", "Zoom out (omarchy-whiteboard)", "omarchy-shell io.github.omar-ayman-ali.teach zoomOut")
o.bind("SUPER + ALT + Z", "Reset zoom (omarchy-whiteboard)", "omarchy-shell io.github.omar-ayman-ali.teach zoomReset")
```

</details>

## Settings

Change these in Omarchy's bar settings, or under the widget entry in `~/.config/omarchy/shell.json`.

| Setting | Default | What it does |
| --- | --- | --- |
| `defaultBoardTheme` | `"light"` | Opens the whiteboard in `"light"` or `"dark"` |
| `showBoardGrid` | `true` | Shows the dot grid |
| `showZoomOnBar` | `true` | Shows the zoom level beside the bar icon |
| `resetZoomOnClose` | `true` | Returns to 1× when omarchy-whiteboard closes |
| `crispIntegerZoom` | `true` | Keeps text sharp at 2×, 3×, 4× and 5× |
| `spotlightRadius` | `135` | Spotlight size in pixels, 45 to 450 |
| `spotlightDimPercent` | `82` | Darkness around the spotlight, 30 to 96 |

## Your files

| What | Where |
| --- | --- |
| Boards | `~/.local/state/omarchy-teach/boards/` |
| Images on boards | `~/.local/state/omarchy-teach/assets/` (up to 20 MB each) |
| Exports | `~/Pictures/omarchy-whiteboard/` (`~/Pictures/Teach/` before the rename) |

## Remove

```bash
omarchy plugin disable io.github.omar-ayman-ali.teach
rm -rf ~/.config/omarchy/plugins/io.github.omar-ayman-ali.teach
omarchy-shell shell rescanPlugins
```

Your boards and exports stay where they are.

## Feedback

Found a bug or missing something? [Open an issue](https://github.com/Omar-Ayman-Ali/omarchy-whiteboard/issues).

## License

[MIT](LICENSE)
