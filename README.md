# Teach

![Teach whiteboard and floating toolbar preview](preview.png)

A minimal teaching toolkit plugin (`service` + `bar-widget`) for Omarchy 4.5 / 4.6+ that runs entirely inside `omarchy-shell`: draw on your screen with a smooth pen or highlighter, guide attention with a fading laser pointer, zoom via Hyprland's native cursor zoom, and switch to a Miro-style infinite persistent whiteboard with full shapes, connectors, frames, lossless native images, saved boards, and vector SVG / 2× PNG export.

## Features

- **Minimal bar widget**: Compact bar button supporting horizontal and vertical bars, `fixedEdge`, `underFullscreen` (`acceptsUnderFullscreen: true`), all Omarchy themes, and transparent bars. On horizontal bars, shows the active zoom factor beside the icon when zoomed in.
- **Screen annotation overlay**: Fullscreen layer-shell canvas with smooth quadratic midpoint curves, Shift straight-line snapping, vivid fluorescent translucent highlighter layered beneath pen strokes, eraser with single-gesture undo, and cursor pass-through mode.
- **Fading laser pointer**: Glowing comet trail that fades smoothly over 750ms plus a crisp live laser dot (zero CPU timer usage when idle).
- **Miro-style infinite persistent whiteboard**: Unbounded 4-quadrant canvas with adaptive dot grid, smooth continuous zoom from `20%` to `800%` (true lossless vector rendering), viewport culling, **Sticky notes** (`N`), **Vector text** (`T`), **Select/move/resize** (`V`) with **marquee multi-select**, `Shift+Click` group selection, **4-corner anchor resizing**, **smart alignment snap guides**, **magnetic connector snapping** (hold `Alt` to bypass), a floating **contextual object quick-bar**, an interactive **mini-map** (`M`), duplicate (`Ctrl+D`), z-ordering (`Ctrl+]`/`Ctrl+[`), arrow-key nudge, live recoloring & text sizing of selected objects, bottom-right zoom & fit HUD (`F`), lightweight delta undo/redo, and RDP stroke simplification.
- **Full Miro shapes, connectors & frames** (`R`, click once for default size or drag to size):
  - **12 basic & flowchart shapes**: rectangle, rounded rectangle, pill/stadium, ellipse, diamond, triangle, parallelogram, trapezoid, hexagon, star, block arrow, and chevron.
  - **12 diagram, architecture & math shapes**: titled section frame, callout/speech bubble, cloud, cylinder/database, document, person/actor, server rack, app window, 3D cube, table grid, XY coordinate axes, and curly brace.
  - **6 connectors & lines**: straight arrow, double arrow, orthogonal elbow arrow, curved arrow, dashed arrow, and plain line — with draggable start/end handles and `Shift` 45° snapping.
  - 3 fill modes: outline, translucent tint, and solid pastel fill.
  - Double-click any closed shape/frame (or press `Enter` while selected) to edit centered text or its frame title inline.
- **Lossless native GPU images** (`I` / `Ctrl+V`):
  - Paste screenshots/images directly from the clipboard (`Ctrl+V` via `wl-paste`) or pick multiple files (`I` via `omarchy-file-select` with `zenity` fallback).
  - Assets are copied losslessly (zero recompression, SHA-256 deduplicated) into `~/.local/state/omarchy-teach/assets/`.
  - Rendered as native GPU-composited Qt Quick `Image` textures (`smooth: true`, `mipmap: true`) via a diff-synced `ListModel` — never downsampled onto a Canvas bitmap and never reloaded while panning, zooming, dragging, or resizing. Aspect-locked by default (hold `Shift` for free stretch).
- **Saved boards & lossless export** (`Ctrl+S`):
  - Multiple named boards stored under `~/.local/state/omarchy-teach/` (`index.json` + `boards/<id>.json`, automatically migrating any legacy `board.json`).
  - Auto-saves after edits (600ms debounce + flush on close/exit), plus explicit `Ctrl+S` / Save button with instant checkmark feedback, rename, create (`+ New board`), switch, and delete.
  - **Export SVG**: 100% lossless standalone vector SVG (with embedded base64 images) saved to `~/Pictures/Teach/`.
  - **Export PNG 2×**: Crisp high-DPI PNG rasterized from the vector SVG via `rsvg-convert` (with `magick` fallback) saved to `~/Pictures/Teach/`.
- **Crisp desktop annotation & zoom**: Step across `1.0×`–`5.0×` via Hyprland `eval` (`hl.config({ cursor = { zoom_factor = ..., zoom_disable_aa = ... } })`) with crisp nearest-neighbor scaling at integer levels (`2×`–`5×`), automatically suspending compositor zoom while on the whiteboard and falling back to `hyprctl keyword cursor:zoom_factor` on older Hyprland / Omarchy 4.5.
- **Minimal icon-only floating dock & popovers**: Sleek capsule dock with circular icons only (no size button clutter, drag anywhere on the pill to move, double-click to re-center). Click the active color dot (or click the active Pen/Highlighter again, right-click it, or press `P`) for 12 presets, custom HSV/hex picker, and a per-tool thickness slider.
- **Mouse spotlight**: Hold `Ctrl` (or press `S` to lock on/off) to dim the screen outside a crisp circle around your cursor, and scroll the mouse wheel to resize it live.

## Dependencies

- Omarchy `4.5` / `4.6+` (`omarchy-shell`, `omarchy-file-select`, `omarchy-notification-send`)
- Hyprland with `hyprctl` (used for `cursor:zoom_factor` zoom control)
- `python3` (stdlib only — used by `teach_io.py` for lossless image import/paste, base64 SVG embedding, and PNG export)
- Optional CLI helpers for clipboard/export/fallback picker: `wl-paste` (clipboard images), `rsvg-convert` or `magick` (2× PNG export), `zenity` (fallback file picker)
- Nerd Font monospace icons (included with Omarchy's default `JetBrainsMono Nerd Font`)

No external daemons, no second Quickshell process, and no privileged helpers. `rsvg-convert`/`magick` policy governs remote refs in imported untrusted SVGs; Teach itself performs no network requests and rejects DTD/entity declarations and external `href` references during SVG export/rasterization.

## Installation

### From a Git repository (Omarchy Plugin Manager)

```bash
omarchy plugin add https://github.com/Omar-Ayman-Ali/omarchy-teach.git --enable
```

### Local install

1. Place this directory at `~/.config/omarchy/plugins/io.github.omar-ayman-ali.teach/` (with no symlinks inside the plugin folder).
2. Validate, rescan, and enable:

```bash
omarchy plugin validate ~/.config/omarchy/plugins/io.github.omar-ayman-ali.teach
omarchy-shell shell rescanPlugins
omarchy plugin enable io.github.omar-ayman-ali.teach --section right
```

## Usage

### Bar widget

- **Left-click**: Toggle the teaching overlay.
- **Middle-click**: Toggle the whiteboard directly.
- **Right-click**: Open the compact quick-control popup.

### Keyboard shortcuts (while overlay is active)

| Key | Action |
| --- | --- |
| `1` | Pen (hold `Shift` while dragging for a straight line) |
| `2` | Highlighter |
| `3` | Laser pointer |
| `4` | Eraser |
| `5` or `V` | Cursor pass-through (Screen) / Select & move (Whiteboard) |
| `N` | Sticky note (Whiteboard) |
| `R` | Shape & connector tool (Whiteboard; press again to open picker) |
| `T` | Vector text (Whiteboard) |
| `I` | Insert image from file picker (Whiteboard) |
| `Ctrl+V` | Paste image from clipboard (opens Whiteboard if needed) |
| `Enter` | Edit text of selected sticky note, text, shape, or frame title |
| `F` | Fit board to all content (Whiteboard) |
| `M` | Toggle interactive mini-map (Whiteboard) |
| `Ctrl+A` | Select all items (Whiteboard) |
| `Shift + Click` / Drag empty | Add to selection / Marquee box select (Whiteboard, `V` mode) |
| `Arrow keys` (`+ Shift`) | Nudge selected items by `4px` (`16px`) |
| `Alt` (while dragging/connecting) | Bypass alignment & connector snapping |
| `Ctrl+S` | Save active board immediately (Whiteboard) |
| `Ctrl+D` | Duplicate selected item(s) (Whiteboard) |
| `Ctrl+]` / `Ctrl+[` | Bring selected item(s) to front / send to back (Whiteboard) |
| `Delete` / `Backspace` | Delete selected item(s) (Whiteboard) |
| `[` / `]` | Resize pen/highlighter width, or resize selected text/sticky/shape font |
| `P` | Toggle expanded color & size picker |
| `Hold Ctrl` | Dim screen with mouse spotlight (scroll wheel resizes circle) |
| `S` | Toggle locked spotlight on/off |
| `W` | Toggle whiteboard |
| `B` | Toggle light / dark whiteboard (while whiteboard is active) |
| `G` | Toggle whiteboard dot grid (while whiteboard is active) |
| `+` / `=` | Zoom in (cursor-anchored lossless vector on whiteboard) |
| `-` / `_` | Zoom out |
| `0` | Reset zoom to `1.0×` |
| `Scroll` / `Shift + Scroll` | Smooth zoom around cursor / Horizontal pan (Whiteboard) |
| `Right-drag` / `Middle-drag` / `Space-drag` | Pan infinite whiteboard |
| `Alt + Scroll` | Smooth zoom on Screen mode |
| `Ctrl+Z` | Undo |
| `Ctrl+Shift+Z` / `Ctrl+Y` | Redo |
| `C` | Clear current layer (undoable) |
| `Tab` / `Shift+Tab` | Move through the toolbar, popovers and zoom HUD |
| `Enter` / `Space` | Press the focused button (`Shift+Enter` for its right-click action) |
| `Arrow keys` in a popover | Move between colors, shapes or boards; change the size on the size slider |
| `Esc` | Close active popover, deselect, or close overlay |

Drag anywhere on the floating pill's background to reposition it; double-click the pill to re-center at the bottom. Right-click the Image icon to paste from clipboard, right-click the Save/Boards icon to save immediately, right-click the Undo button to redo, and right-click zoom icons to reset to `1.0×`.

### IPC commands

```bash
omarchy-shell io.github.omar-ayman-ali.teach toggle
omarchy-shell io.github.omar-ayman-ali.teach open
omarchy-shell io.github.omar-ayman-ali.teach close
omarchy-shell io.github.omar-ayman-ali.teach whiteboard
omarchy-shell io.github.omar-ayman-ali.teach tool shape
omarchy-shell io.github.omar-ayman-ali.teach shape diamond
omarchy-shell io.github.omar-ayman-ali.teach fill solid
omarchy-shell io.github.omar-ayman-ali.teach color "#FF55AA"
omarchy-shell io.github.omar-ayman-ali.teach size 12
omarchy-shell io.github.omar-ayman-ali.teach addImage /path/to/diagram.png
omarchy-shell io.github.omar-ayman-ali.teach pasteImage
omarchy-shell io.github.omar-ayman-ali.teach save
omarchy-shell io.github.omar-ayman-ali.teach boards
omarchy-shell io.github.omar-ayman-ali.teach newBoard "Lecture 5"
omarchy-shell io.github.omar-ayman-ali.teach switchBoard default
omarchy-shell io.github.omar-ayman-ali.teach deleteBoard old-board
omarchy-shell io.github.omar-ayman-ali.teach exportSvg
omarchy-shell io.github.omar-ayman-ali.teach exportPng
omarchy-shell io.github.omar-ayman-ali.teach spotlight
omarchy-shell io.github.omar-ayman-ali.teach fit
omarchy-shell io.github.omar-ayman-ali.teach zoomIn
omarchy-shell io.github.omar-ayman-ali.teach zoomOut
omarchy-shell io.github.omar-ayman-ali.teach zoomReset
omarchy-shell io.github.omar-ayman-ali.teach clear
omarchy-shell io.github.omar-ayman-ali.teach status
```

### Example Hyprland Keybindings (`~/.config/hypr/bindings.lua`)

```lua
o.bind("SUPER + D", "Teach overlay", "omarchy-shell io.github.omar-ayman-ali.teach toggle")
o.bind("SUPER + B", "Teach whiteboard", "omarchy-shell io.github.omar-ayman-ali.teach whiteboard")
o.bind("SUPER + ALT + T", "Toggle Teach overlay", "omarchy-shell io.github.omar-ayman-ali.teach toggle")
o.bind("SUPER + ALT + W", "Teach whiteboard", "omarchy-shell io.github.omar-ayman-ali.teach whiteboard")
o.bind("SUPER + ALT + P", "Teach spotlight", "omarchy-shell io.github.omar-ayman-ali.teach spotlight")
o.bind("SUPER + Z", "Zoom in (Teach)", "omarchy-shell io.github.omar-ayman-ali.teach zoomIn")
o.bind("SUPER + SHIFT + Z", "Zoom out (Teach)", "omarchy-shell io.github.omar-ayman-ali.teach zoomOut")
o.bind("SUPER + ALT + Z", "Reset zoom (Teach)", "omarchy-shell io.github.omar-ayman-ali.teach zoomReset")
o.bind("SUPER + CTRL + mouse_up", "Zoom in (Teach)", "omarchy-shell io.github.omar-ayman-ali.teach zoomIn")
o.bind("SUPER + CTRL + mouse_down", "Zoom out (Teach)", "omarchy-shell io.github.omar-ayman-ali.teach zoomOut")
```

## Configuration

Configurable inline under the widget entry in `~/.config/omarchy/shell.json` (or in Omarchy's bar settings):

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `defaultBoardTheme` | `"light"` \| `"dark"` | `"light"` | Initial whiteboard polarity |
| `showBoardGrid` | boolean | `true` | Show subtle alignment dot grid on whiteboard |
| `showZoomOnBar` | boolean | `true` | Display zoom factor beside the bar icon when zoomed |
| `resetZoomOnClose` | boolean | `true` | Reset zoom to `1.0×` when closing the overlay |
| `crispIntegerZoom` | boolean | `true` | Disable bilinear blur at integer desktop zoom steps (`2×`–`5×`) |
| `spotlightRadius` | integer (`45`–`450`) | `135` | Default spotlight circle radius in pixels |
| `spotlightDimPercent` | integer (`30`–`96`) | `82` | Darkness outside the spotlight circle (%) |

## Data & Exports

- Saved boards & index: `~/.local/state/omarchy-teach/index.json` and `~/.local/state/omarchy-teach/boards/*.json` (up to 100 boards; unreadable or invalid existing files are preserved read-only instead of overwritten)
- Lossless copied images: `~/.local/state/omarchy-teach/assets/` (up to 20 MB per image, up to 32 files per import batch, non-symlink regular files only)
- Exported SVG / 2× PNG files: `~/Pictures/Teach/` (up to 20 MB raw SVG / 64 MB embedded SVG, max 4 active + pending exports / 24 MB total)

## Removal

```bash
omarchy plugin disable io.github.omar-ayman-ali.teach
rm -rf ~/.config/omarchy/plugins/io.github.omar-ayman-ali.teach
omarchy-shell shell rescanPlugins
```

## License

MIT — see [LICENSE](LICENSE).
