# Part 18: The operator window

The operator window is the one window the person running the show works in: a bar across
the top, the libraries and playlists at the left, the slides of the open presentation in
the middle, the media bin under those two, and down the whole right edge a preview of one
screen with the clears, the transport and the show controls. The audience never sees it.
This page is a MAP of that window and the rules it keeps, not a pixel specification: the
maintainer asked for "best native UI frameworks for best performance first (and look-alike
UI second)". What each pane does inside is in its own part (lists: Part 01; grid: Part 03;
clears and looks: Part 04; show-control tabs: Part 05; media bin and transport: Part 07;
audio: Part 08; preview: Part 10; editors: Part 13).

## 1. What it does: the rules

### The map

```
+--------------------------------------------------------------------------------------+
| TOOLBAR (48 high; it IS the title bar: drag moves the window, double click maximises) |
| [workspace v] Search Text Themes Show Edit Reflow Bible Calendar    <title>           |
|                 Simple View | Media | <look name> | Live | [Output|Stage] | Settings ? | - [] X |
+----------------+---------------------------------------------+-----------------------+
| SIDEBAR        | (Bible bar, only in Bible mode)             | RIGHT PANE            |
| Libraries      | line over the slides: name, arrangement     |  preview of ONE       |
| Playlists      | (timeline, only when opened)                |  screen (16:9),  | C | |
|  (tree)        | SLIDE GRID                                  |  meters at its   | L | |
| ---drag line-- |   thumbnails, group colours, labels         |  edges           | E | |
| presentations  |   (Grid, Easy or Table view)                |  [screen picker] | A | |
| of what is     |                                             |  ---- drag line ---- R |
| browsed        |                                             |  transport tabs (3)  S |
| [narrow box]   | footer: transition | view | - +             |  transport            |
+----------------+---------------------------------------------+  ---- line ----       |
| MEDIA BIN: playlists tree | drag line | thumbnails           |  show-control tabs:   |
|                           footer: media transition | - +     |  Timers Props Stage   |
|                                                              |  Macros Audio Messages|
+--------------------------------------------------------------+-----------------------+
```

- R1 [Own] One window. Frameless: the toolbar carries the window buttons and drags the
  window (`flags: Qt.Window | Qt.FramelessWindowHint`, `Toolbar.qml` DragHandler ->
  `startSystemMove()`, double tap -> maximise). Default 1400 x 880, least 900 x 500.
  `ResizeGrips` over the edges resize it. A port uses the platform's own title bar
  treatment instead (see 6 and 7); what matters is ONE bar, never two (R30).
- R2 [Pro, from the maintainer's screenshot of ProPresenter 7, 2026-10-21] The right pane
  runs from the toolbar to the BOTTOM of the window; the media bin stops at it and takes
  nothing from it. Sidebar and grid sit over the media bin.
- R3 [Own] Pane sizes are the operator's: sidebar width (least 160), right pane width
  (least 250), media bin height (least 120), media bin's list width (least 140), the
  preview area's height, the split between the sidebar's two lists. Each is clamped on
  use so the grid always keeps at least 260 px, and saved in the app's own settings.
  Every meeting of two panes is a line that can be dragged (`Divider.qml`: 7 px hit area,
  3 px line, brighter under the pointer; reports deltas, the window owns the sizes).
- R4 [Own] Regions, left to right in the toolbar (`Toolbar.qml`):
  workspace picker (a drop-down of the workspaces; picking one reloads the app from it;
  disabled while editing); **Search**, **Text**, **Themes**, **Show**, **Edit**,
  **Reflow**, **Bible**, **Calendar**; the title ("Simple Presenter <version>" then what
  is open; centred where there is room, left out below 90 px of room); then at the right
  **Simple View**, **Media** (media bin shown or not), the **look** (caption is the live
  look's NAME; click gives the saved looks and the way to the Looks window), **Live**
  (capture; caption becomes the running time, coloured green, yellow or red), **Output |
  Stage** (two halves of one control with a line between; each switches its windows on
  and off), **Settings**, a small **?** (the guide), and the window's three buttons.
  Text, Themes, the look, Live, Output/Stage and the Search/Show/Edit order follow
  ProPresenter's toolbar [Pro]; Simple View, Media, Reflow and ? are the app's [Own].
- R5 [Own] What works the show is NOT in the toolbar but beside what it works: the slide
  transition in the footer under the slides, the media transition in the footer under the
  media thumbnails, the clears beside the preview, the transport under it. (The
  maintainer, 2026-10-07: a crowded bar is cured by moving a control next to what it
  works, not by a second bar.)
- R6 [Pro layout; details Own] Right pane, top to bottom (`PreviewPanel.qml`): one
  preview of whichever screen is picked, audio meters up its edges while anything sounds;
  under it the picker ("Audience Screens" / "Stage Screens" headings, the current one
  ticked); at the preview's right two slim columns of clear buttons against the window's
  edge, pictures only: first the workspace's clear groups (30 wide, sharing the column's
  height; one tall Clear All when there is only that), then the layers in ProPresenter's
  order: audio, messages, props, announcements, slide, media, video input (40 wide). A
  draggable line under the picker sets the preview area's height (double click: back to
  16:9). Then a thin strip of three transport tabs (media, announcements, audio: the
  clear pictures without the crossed circle), the transport, a line, and the show
  controls: six tabs as a full-width row of pictures (Timers, Props, Stage, Macros,
  Audio, Messages), the picked one blue, and a small + at the right under them that adds
  to what the tab holds. A clear button with nothing to clear is dim; with something, red.
- R7 [Own] Anything a show-control tab lists, and any clear button, can be dragged onto a
  slide or a macro to give it the action. Drags start only after 12 px AND 150 ms held
  (`src/dragstart.h`, Part 13) so a click made with a moving hand stays a click.
- R8 [Own] Modes of the middle: **Show** (the map above); **Edit** and **Reflow** (the
  editor takes everything under the toolbar: `Editor`, `visible: win.editing`); **Bible
  mode** (a bar over the slides, the grid shows Bible slides). Show/Edit/Reflow/Bible
  buttons light for the mode the window is in.
- R9 [Own] Panels laid over the window, all starting below the toolbar so the toolbar
  stays reachable: Settings, Search, Looks, Clear Groups, Arrangements, New Presentation,
  the three importers, Export to PowerPoint, Quick Edit, slide label, Go To Next timer,
  disable date, Media Inspector, the action dialog, the decoding notice. Popovers under
  their buttons: Text format, Themes, a view's format. A click outside a popover closes
  it. Windows of their own: output and stage windows, Calendar, Guide, Timecode, Capture.
- R10 [Own] ONE pop-up menu serves every right-click menu and every + button
  (`PopupMenu.qml`): rows are plain data (`header`, `note`, `divider`, `label`+`run`,
  marks `current` / `danger` / `disabled`, a `glyph` or `swatch`, `items` for a submenu
  that opens beside its row on hover-rest or click, as deep as wanted). "Are you sure?"
  is a second menu shown from a row's `run`. There is no menu bar on Linux.
- R11 [Own] Controls never take keyboard focus (`focusPolicy: Qt.NoFocus` on every
  `App*` control): the arrow keys always drive the show. One invisible item (`keys` in
  `Main.qml`) has the keyboard; anything that borrows it (a rename in place, a menu, a
  text box) hands it back through `win.takeFocus()` when done.
- R12 [Own] A notice line reports the result of an action ("... pasted into ..."), in
  red if it is an error; every action also writes a line to the session log.

### What is made at start and what only when wanted

- R13 [Own, measured] Made with the window: toolbar, sidebar, grid, right pane, media
  bin, editor shell, Looks panel, Settings shell, Search, Themes, New Presentation, the
  importers, action dialog, the one menu. Made only when first wanted (a `Loader` that
  starts inactive) and then usually kept: Bible bar, typed-number panel, decoding notice,
  Clear Groups window, Arrangements window, disable date, Go To Next, Media Inspector,
  Quick Edit, slide label, Export to PowerPoint, Text popover and view-format popover
  (these two only while open), the marker colour dialog, the Guide, Calendar, Capture and Timecode windows, the HTTP API's
  control object (only while the API listens); inside Settings the Audio, Chords,
  Copyright, Bibles, Network, Devices and Inputs sections (made when turned to); inside
  the show controls the Audio and Messages tabs.
  Why: start-up time is on the benchmark. Measured: a colour dialog declared with the
  window cost about 10 ms of every start (0.107, 5 of 6 runs) and nothing behind a
  loader; a text item in a font family not otherwise in use cost about 45 ms at start.
  The rule for a port: anything a session may never open is not built at launch, and a
  test asserts it is absent until asked for (`guide` does: "nothing of the guide is made
  until it is wanted").

### Keys

- R14 All keys while showing (`Main.qml`, `keys` item `Keys.onPressed`, plus `Shortcut`s
  that work from any of the app's windows). [Pro] marks ProPresenter's own key; the rest
  are the app's.

| Key | What it does | Whose |
|---|---|---|
| Right, Space / Left | Next / previous slide; after a clear, the one after / before the slide cleared | Pro |
| Down / Up | Next / previous presentation of what is browsed | Own |
| F1 | Clear the first clear group (Clear All to begin with) | Pro |
| F2 / F3 / F4 / F5 / F6 | Clear slide / media / props / audio / messages | Pro |
| F12 | Clear to Logo | Pro |
| ~ (the key left of 1; also by scan code 49) held, default 560 ms | Simple View on/off | Own |
| a letter or digit | A group's hotkey: its first slide | Pro (from the workspace's Groups file) |
| digits then Enter | The slide with that number (Esc gives up, Backspace mends, 1 s idle drops it, any other key drops it then acts) | asked for; details GUESS, unconfirmed |
| Ctrl+E / Ctrl+S / Ctrl+R | Editor / back to the show / reflow editor | Own (Ctrl+E, Ctrl+S after Pro: to check) |
| Ctrl+Alt+B | Bible mode (Pro's Windows key; on the Mac Pro uses Ctrl+B, per the code's comment) | Pro |
| Ctrl+Alt+C | Calendar (Pro's Windows key; Control+Option+C on the Mac) | Pro |
| Ctrl+F | Search (not while editing) | Own |
| Ctrl+, | Settings, from the editor as well | Own |
| Ctrl+V | Media bin shown/hidden, unless playlist rows are being pasted | Own |
| Ctrl+C / Ctrl+V | Copy / paste selected playlist rows, while rows are what was last clicked | Own |
| Delete | Take the selected rows out of the playlist (nothing else is deleted by a key) | Own |
| Ctrl+1 / Ctrl+2 | Audience screens / stage screens on or off | Own (to check against Pro) |
| Ctrl+= , Ctrl++ / Ctrl+- | Thumbnails larger / smaller: the media bin's if the pointer is over it, else the slides' | Own (2026-11-08) |
| Esc | In order: close a menu or popover; let go of selected slides; leave the playlist rows; in Settings, close it | Own |
| Ctrl / Shift + click | Add to / extend a selection of slides or of playlist rows | Own |
| Shift while dragging a duration slider | A tenth of the movement | Own, deliberately not discoverable |

  Order of tests inside the key handler matters and is the rule: Settings open (only Esc)
  -> the Simple View key -> Ctrl combinations -> Esc cases -> a number being typed ->
  a digit starting a number UNLESS it is a group's hotkey -> group hotkeys (no modifiers,
  no auto-repeat) -> arrows and function keys -> Delete. Auto-repeat of a held key never
  types a second digit nor toggles Simple View twice.
- R15 [Own] While the editor is up, F1-F6 and F12 still clear (the editor passes them
  on). The editor's own keys are in `docs/features/keys.md` (arrows nudge by 1, Shift 10;
  Enter edits text; Tab cycles elements; Ctrl+D duplicates; Ctrl+B/I/U; Ctrl+Z, Ctrl+
  Shift+Z, Ctrl+Y; Shift constrains, Ctrl turns snapping off) and Part 13.
- R16 [Pro] Group hotkeys live in the workspace (`Configuration/Groups`, read and
  written, only the one field changed; `Configuration/KeyMappings` read only):
  `src/groupkeys.h`. A workspace with no Groups file goes by C, V ("Verse 1" where
  numbered) and B until one is changed, which makes the file.

### Simple View

- R17 [Own] Simple View takes away everything round the slides (toolbar, sidebar, media
  bin, right pane) and gives the grid the whole window. Nothing about the show changes.
  A line over the slides still names the presentation.
- R18 [Own] Three ways in and out: the toolbar button; a small button floating over the
  slides at the SAME place on screen as the toolbar's button; the ~ key HELD (not
  pressed) for `simpleViewHold` ms (default 560, range 0..2000; at 0 a press switches;
  nothing is shown of a hold for its first 150 ms; after that a line grows along the
  button's foot; it switches when full without waiting for release). Losing keyboard
  focus ends a hold.
- R19 [Own] On entry the floating button is large, orange, and says in words how to go
  back, for 5 s; then it shrinks to a faint (50%) small button that comes up fully under
  the pointer. Reason: a view that hides its own exit must not be one to get lost in.
- R20 [Own, measured choice] Only the panes move (180 ms, sliding off their own edges,
  `chromeAway = (1-chrome)^2`); the grid is laid out ONCE, after they have gone or before
  they return. Re-laying the grid per frame cost more than everything else.
- R21 [Own] Simple View is suspended while the editor or Settings is up (they need the
  toolbar) and returns after. A setting keeps the right pane in Simple View; it then has
  the full window height.

### Settings

- R22 [Own] Settings is a sheet over the window (at most 760 x 600): a list of sections
  at the left, the picked section at the right, a Done button; Esc closes. Edits apply
  as made; the screen stores nothing itself. Sections, in order, and where each is kept:

| Section | What | Kept in |
|---|---|---|
| Groups | Names and colours the grid frames slides in; each group's hotkey | Names/colours: app settings, same for every workspace. Hotkeys: the workspace's `Configuration/Groups` |
| Labels | Labels kept ready for slides | The workspace's own list (ProPresenter's file) |
| Slides | Icon opacity (5-100%, default 80%); grid follows the live slide Early / Just in Time; how long (0.1-1.5 s, default 0.4); ease in and out | App settings |
| Chords | Colours in the two chord editors; show sharps and flats as signs | App settings |
| Bibles | Included and imported Bibles; the person's api.bible key | Imported Bibles in the app's data folder; key in app settings |
| Copyright | The copyright display and its template | The workspace's `Configuration/CCLI`, ProPresenter's own file (Part 05) |
| Simple View | Hold ~ for; keep the right pane | App settings |
| Screens | The workspace's screens and what each is sent through here; the logo for Clear to Logo | Screens: ProPresenter's file; senders and logo: app settings (Part 09) |
| Video | Who decodes: automatically / processor only / graphics chip regardless | App settings, acted on at start (Part 07) |
| Audio | Output device; number of channels and routing; meters (2..16) and their opacity | Device and meters: app settings (Part 08 for the rest) |
| Network | Enable Network, name, port; ProPresenter Remote and passwords; extended API and MCP | App settings (Parts 16, 17) |
| Devices | Communication devices and the MIDI map | The workspace (Part 17) |
| Inputs | Video inputs and this computer's devices for them | Workspace file plus app settings (Part 11) |
| Windows (Linux only) | Preview transitions; moving Screen Previews; run through X11 to remember window positions; the Alt+Tab note | App settings |
| About | What the app is ("not a product for use"), version, MIT, Show the Logs Folder, the NDI and Swagger UI notices | - |

  The Windows section is offered only where `Qt.platform.os === "linux"`; its two preview
  switches are general and need a home in a port (put them under Screens or Video).
- R23 [Own] The looks have a window of their own reached from the toolbar's look button,
  as in ProPresenter, not a settings section.

### The guide, and words

- R24 [Own] The ? opens "Simple Presenter, in short" in a window of its own (720 x 760,
  place and size remembered, Esc closes, links open in the browser). Its text IS
  `docs/guide.md`, carried in the app as a resource and read on first use from its first
  heading (`src/guide.h`), links in the app's orange. Rule (AGENTS.md): a feature that
  is the app's own, or a new key, goes into `docs/guide.md` as well as its feature page.
  F1 is NOT help: it is ProPresenter's clear.
- R25 [Own, the maintainer's, 2026-10-14] Words the user reads say plainly what a thing
  does. They never promise help ("support", "contact", "report a problem"), never call
  the app a product, never say or suggest it is fit to be relied on. The About section
  carries the line "not a product for use" (the `log` test checks for it). The same line
  stands in the README, the package description and release notes: keep every place in
  step.
- R26 [Own] An empty pane says why it is empty and what to do (`EmptyNote`).

### Taste: the maintainer's rules, with dates

- R27 (2026-10-07) Mirror ProPresenter: a feature ProPresenter has gets ProPresenter's
  controls, names and options, one control per field of its file format, not a
  simplified invention. If its layout is not known, ask, or say the arrangement is a
  guess.
- R28 (2026-10-07) Buttons are pictures, not words ("Use icons not names"), drawn thin
  with room round them. A thing ProPresenter has a picture for uses ProPresenter's
  picture; only what the pack lacks is drawn new.
- R29 (2026-10-07) A row of peers fills the width "like tabs". No titles over what is
  self-evident. A hairline between groups of controls. Secondary controls small and at
  the right.
- R30 (2026-10-07) One top bar; do not spend height on a second strip. Height above the
  slides is precious: a control over the slides gets the least room it can do with.
- R31 (2026-10-07) A control laid over content is faint at rest (about 30%) and fully
  solid under the pointer; the maintainer singled this out as liked. But (2026-11-11) a
  control that has a footer to live in goes IN the footer, not floating over thumbnails:
  both footers are 34 px with the transition at the left and - + at the right.
- R32 (2026-10-07) Where two panes meet there is a line that can be dragged.
- R33 (2026-10-21) The right pane keeps its full height; one preview with a picker, not
  one per kind of screen.
- R34 (2026-11-08) Transition controls: a faint orange ground behind the slides', a faint
  purple one behind the media's (the two browsing areas' colours at 16%).
- R35 (2026-11-09) Menu rows for actions say the name and show the picture, no verb
  phrase ("MacroName", not "run the macro MacroName").
- R36 (2026-11-14) Thumbnail chin 22 px, caption 13 px. Unconfirmed whether that is the
  amount wanted.
- R37 (2026-10-14) The hint line under the chord sheet is blue and glows for 1-2 s when
  its text changes; respect the system's reduce-motion setting where there is one.
- R38 Dark throughout, as ProPresenter is. One accent, orange `#ff8a1f`, for "on",
  selection and focus rings; green `#5ab53b` only for "screens are being sent"; red
  `#c62828` only for what takes something off air. Palette in use: bar `#15161a`, sheet
  `#1e1f22`, control `#3a3c42` (hover `#45484e`, pressed `#50535a`, disabled `#2b2d31`),
  text `#e6e6e6`, quiet text `#9a9da3`, disabled text `#6c6f75`, field ground `#15161a`
  with border `#45484e`.

## 2. ProPresenter's files it reads and writes

Almost none directly; the window calls the catalog and the singletons of other parts.
Its own: `Configuration/Groups` (group hotkeys; a change rewrites the whole message with
only that group's hotkey changed) and `Configuration/KeyMappings` (read only), both
through `src/groupkeys.*`. Everything else the window remembers (pane sizes, the view,
zooms, which tab, the picked preview screen per workspace, Simple View settings) is the
computer's alone and goes in the app's own settings, never in a ProPresenter file.

## 3. How the Linux app does it

| File | What it holds |
|---|---|
| `qml/Main.qml` (8,600 lines) | The window: ALL state as properties and ALL actions as functions (`goLive`, `showMedia`, `clearSlide`, `openPlaylist`, `step`, `setSimpleView`...). Views are handed it as `win`, show what it says and call it. Also the key handler, the settings restore/save, the output and stage windows (Instantiators), the overlays |
| `qml/Toolbar.qml`, `ToolbarIcon.qml` | The bar; a button as a small picture over a caption (44 px least, caption elided at `captionWidth`), `on`, hold `progress` |
| `qml/PreviewPanel.qml`, `TransportTabs.qml`, `ShowControl.qml` | The right pane, the three transport tabs, the six show-control tabs |
| `qml/SettingsScreen.qml` | The settings sheet and its sections |
| `qml/SimpleViewToggle.qml` | The floating way out of Simple View |
| `qml/GuideWindow.qml`, `src/guide.*` | The guide window; Markdown to rich text |
| `qml/PopupMenu.qml` | The one menu |
| `qml/App{Button,Check,ComboBox,Slider,TextArea,TextField}.qml`, `IconButton.qml` | The control kit, dark, focus-free. `AppButton.alert` is the red kind. `AppCheck` does not change itself: it reports what it was asked to become. `AppSlider` has optional marks, a see-through handle, Shift for fine drag |
| `qml/Divider.qml`, `EmptyNote.qml`, `SectionTitle.qml`, `HintLine.qml` | Drag line; empty-pane note; small-caps pane title; the chord sheet's hint line |
| `qml/ProIcon.qml`, `src/iconprovider.*`, `icons/` | ProPresenter's pictures by name, tinted to a colour and made once per (name, size, colour) |
| `src/cursors.*` | The rotate pointer; whether Ctrl / Alt is held right now |
| `src/groupkeys.*` | Group hotkeys |

Flow: C++ singletons hold the workspace (`catalog`) and the show (`Show`, `Timers`,
`Props`...); they hand QML plain arrays of maps. The window binds views to its
properties. A user change is a function call on the catalog that writes the file and
answers with an error string, empty if it worked; `win.report()` shows it. Nothing in the
window parses a file. Everything here runs on the GUI thread; that is why nothing here
may read a file or do work proportional to the library.

## 4. Why it is the way it is

- State in one place, views dumb: it let the scripted tests drive the app by calling the
  window's functions, and let Simple View be "only what is in the way changes".
- Frameless with the toolbar as title bar: to give the height of a title bar to the
  slides. On Wayland an app cannot place its own windows, so remembering positions needs
  the X11 switch (found 2026-11-09). None of that carries over.
- One preview instead of two (0.104, 2026-10-21): benchmark over 12 rounds was better
  nearly everywhere (slide to output -1.7 ms median, click work about -1 ms, memory
  -5.5 MB).
- Icons through a provider that tints once and caches, not an effect over a picture:
  an ordinary small texture that batches. So an icon's colour must be one of a few fixed
  colours, never a fade (each new colour is another picture kept).
- Pointer shapes: in Qt the topmost mouse area under the pointer sets the cursor even
  during another item's drag; the fix was to put the cursor on the picture being
  carried. General lesson: during a drag the cursor belongs to the drag, not to what is
  underneath.
- Dead ends, do not repeat: binding a container's size to "visible" of its content
  (laid the editor out twice, +110 ms); a hidden item with a running animation still
  draws frames; switching a scroll bar's policy by a binding; a second toolbar strip;
  Alt+Tab hiding of output windows by a desktop extension (shelved 2026-10-07, do not
  re-offer).
- Lesson from 2026-11-11: when the maintainer says a control "floats over" something,
  look at the picture before reading the code.

## 5. What is Qt's or Linux's and does not carry over

- `focusPolicy: Qt.NoFocus` and the single `keys` item: the job is "keys always reach
  the show unless a text box is being typed in". Natively: key handling at the window /
  responder-chain level, with controls that refuse first responder.
- `Loader { active: false }`: the job is lazy construction. Natively: lazy view
  controllers / `x:Load` / views created on first presentation.
- The frameless window, `startSystemMove`, `ResizeGrips`, the drawn window buttons, the
  "Windows" settings section, the X11 switch, the Alt+Tab note: Linux only.
- `image://icon/...` provider: any tintable template image does the job.
- `QtQuick.Controls.Basic` restyled dark: a port uses native controls in dark appearance.
- QML traps recorded only because they bit here (a bare property read makes no
  dependency in compiled QML; a Loader with a set height squashes its item; a property
  named `layer` or `run` clashes): not relevant natively.
- `Settings` (QSettings INI) with booleans stored as text.

## 6. Building it again: Apple

macOS (known unless marked):
- An `NSWindow` with a full-size content view and a unified, compact `NSToolbar`
  (or a custom bar in a titlebar accessory) gives "one bar that is also the title bar"
  with the system's own traffic lights. Do not draw window buttons.
- A real menu bar: this is where the Linux app's + menus and keys gain a second home.
  Suggested: File (New Presentation, Import ChordPro / Lyrics / PowerPoint / Playlist,
  Export to PowerPoint), Edit (undo, copy/paste rows and slides), View (Simple View,
  Media Bin, thumbnail size, Grid/Easy/Table, Guide), Presentation (Edit, Reflow,
  Arrangements), Screens (Audience on/off, Stage on/off, Looks, Clear to Logo and the
  clears), Window, Help (the guide). Context menus stay as they are (`NSMenu`).
- Keys: Ctrl becomes Command for the app's own keys; where the key is ProPresenter's,
  use ProPresenter's MAC key (the code already records two that differ: Bible is Ctrl+B
  and Calendar is Control+Option+C on the Mac). The whole table is "to check" against
  ProPresenter on the Mac, which the maintainer has. Handle show keys in the window's
  `keyDown` / a local event monitor so they work wherever focus is; F-keys need
  "Use F1, F2 as standard function keys" or Fn: say so in the guide.
- Layout: `NSSplitView` (nested: [sidebar | grid] over [media bin], beside the right
  pane) with autosaved divider positions. Heavy lists in AppKit (`NSCollectionView`,
  `NSOutlineView`); inspectors, settings and the show-control tabs in SwiftUI hosted
  views. Settings as a native Settings window (`Settings` scene or `NSTabViewController`)
  rather than a sheet over the show; Command+, comes free.
- Simple View: `NSSplitViewItem.animator().isCollapsed` plus hiding the toolbar; keep the
  rule that the grid is laid out once, not per frame (collapse with the grid's layout
  suspended, or cut and cross-fade). `NSEvent` key-down / key-up timing gives the hold.
- Icons: template images in an asset catalogue (`isTemplate`), tinted by
  `contentTintColor`. Guide: render `docs/guide.md` with `AttributedString(markdown:)`
  (tables are not rendered by it: to check; a small table renderer or `WKWebView` with
  local HTML if needed).
- Reduce motion: `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` for the
  hint line's glow and Simple View's slide.
- Sandbox: nothing here needs an entitlement; "Show the Logs Folder" must use
  `NSWorkspace.activateFileViewerSelecting` on a URL inside the container or a
  bookmarked folder.

### On the iPad

A design of its own for touch; a SUGGESTION, to be shown to the maintainer before it is
built:

```
+----------------------------------------------------------------+
| [=] Workspace / Playlist name      Search   Looks   Out  (...) |   navigation bar
+----------------------------------------------------------------+
|            SLIDE GRID (UICollectionView)         |  preview    |
|   tap = go live; long press = menu               |  [screen v] |
|   pinch = thumbnail size                         |  clears as  |
|                                                  |  big buttons|
|                                                  |  transport  |
|                                                  |  Timers |   |
|                                                  |  Messages   |
+--------------------------------------------------+-------------+
| media strip (collapsible): thumbnails, tap to play            |
+----------------------------------------------------------------+
```

- `UISplitViewController` (sidebar that slides over: libraries, playlists, the rows of
  what is browsed), the grid as the secondary column, the right pane as an inspector
  column in landscape and a sheet in portrait.
- Clears must be at least 44 pt targets and always on screen; Clear All largest.
- No hover, no right click: long press gives the menu (`UIContextMenuInteraction`);
  pointer and trackpad get hover where attached. No drag guard of 150 ms is needed for
  taps, but drags use the system's lift delay.
- Hardware keyboard: `UIKeyCommand`s for the whole show table (arrows, Space, F1-F6,
  F12, letters for group hotkeys with `wantsPriorityOverSystemBehavior`), discoverable
  in the Command-hold overlay.
- First form leaves out: Edit and Reflow modes (Quick Edit only), Themes, Calendar,
  Timeline, the extended settings (Devices, Inputs), window management of any kind.
  Simple View becomes "hide the side columns", one tap.
- Settings in-app (a sheet), not in the Settings app, so they can be changed mid-show.

## 7. Building it again: Windows

- WinUI 3. NOT `NavigationView`: this is a dense tool, not a settings app. The shape is
  a root `Grid` with rows [title/tool bar | content] and columns
  [sidebar | splitter | grid | splitter | right pane], the media bin spanning the first
  three columns in a bottom row. WinUI 3 has no built-in GridSplitter; use the Windows
  Community Toolkit's `GridSplitter` / `Sizer` (a dependency to agree) or a 7 px
  `Border` with pointer capture, which is all `Divider.qml` is.
- Title bar: `AppWindow.TitleBar.ExtendsContentIntoTitleBar = true` with
  `SetTitleBar(dragRegion)` and the system's caption buttons kept (tall title bar,
  48 px): the toolbar is the title bar with nothing drawn by hand. Interactive controls
  inside it need `InputNonClientPointerSource` passthrough regions (to check).
- Toolbar buttons: a custom lightweight `Button` template (picture over caption) or
  `AppBarButton` with `LabelPosition`; a `MenuBar` is optional on Windows (ProPresenter
  for Windows has one: to check, and mirror it if so). Context menus: `MenuFlyout` with
  `MenuFlyoutSubItem`, built from the same plain row lists as `PopupMenu`.
- Lists: `ItemsRepeater` / `ItemsView` with virtualising layouts; settings sections as a
  `ListView` + content frame inside a `ContentDialog`-like overlay or a second window.
- Keys: `KeyboardAccelerator`s on the root for Ctrl combinations; plain keys (arrows,
  Space, letters, digits, F-keys) in the root's `PreviewKeyDown` / `KeyDown` with
  `IsTabStop=false` and `AllowFocusOnInteraction=false` on buttons so focus never leaves
  the show. Key-up for the ~ hold: `KeyUp` plus `KeyStatus.WasKeyDown` to ignore repeats;
  the key is `VirtualKey` 192 (OEM_3), by scan code 0x29 for other layouts.
- Theme: `RequestedTheme = Dark` at the root regardless of the system, accent overridden
  to the app's orange. Icons: PNG or path geometry tinted through `BitmapIcon`
  (`ShowAsMonochrome`) or `PathIcon`.
- Simple View: collapse the columns (set `GridLength` 0) after a 180 ms
  `TranslateTransform` storyboard on the panes (composition thread); lay the grid out
  once. Reduce motion: `UISettings.AnimationsEnabled`.
- Lazy panels: `x:Load="False"` + `FindName`, or create the page on first open.
- Guide: `MarkdownTextBlock` (Community Toolkit, a dependency) or WebView2 with local
  HTML; settings in `ApplicationData` or a JSON file beside the logs.

## 8. Tests that hold it

- `tests/ui/t/chrome.qml` (Demo): one bar that is title bar and toolbar; app and version
  in the middle; three window buttons; workspace picker and fifteen switches in their
  order; Output and Stage drawn as one control, each half switching its own window, the
  screens' picture going green; nothing of the transition in the bar; the right pane
  running to the bottom of the window with the media bin stopping at it; the clear
  columns' layout and the preview's screen picker.
- `keys.qml`, `keys2.qml`: hotkeys come from the workspace's Groups file; KeyMappings
  honoured; a change writes only that field; a key belongs to one group; hotkeys an
  earlier version kept in settings are moved into the workspace and the log says so.
- `simple.qml` (runs with settings remembered): the view on at once by click; panes on
  their way then gone; slides fill the window with more to a row; pane sizes kept; the
  going drawn not jumped; the floating button where the toolbar's was, announcing then
  shrinking; the hold (too short does nothing, progress line, switch without release);
  the hold setting, saved in the settings file; the keep-right-pane setting.
- `guide.qml`: the ? after Settings; nothing of the guide made until wanted; the window
  shows the repository's page from its first heading, links orange, the app's line in
  it; button and close both put it away.
- Benchmark: start-up to first frame is the line this part moves; the click lines pass
  through `goLive`. Self-test pictures show the whole window.
- A port tests first: (1) the key table as data (key + state -> action), including the
  ordering cases of R14; (2) "not made until wanted" for every lazy panel; (3) pane size
  clamps; (4) the hold timing of R18 with a fake clock. Good shared vectors: the key
  table; the settings-section list with where each value is kept.

## 9. Open questions and guesses

- Which of the app's Ctrl keys are ProPresenter's on each platform has not been checked
  against a running ProPresenter (Ctrl+E, Ctrl+S, Ctrl+1/2 especially). The maintainer
  has ProPresenter on the Mac.
- The details of typing a slide's number (Esc, Backspace, 1 s idle, four digits at
  most, hotkey digits win) were confirmed by the maintainer on 2026-10-12, though
  `src/slidenumber.h` and `docs/features/keys.md` still call them a guess.
- GUESS, unconfirmed: the Messages tab standing last; transport
  tabs never switching by themselves; how the Live button looks while a capture runs;
  the 2 s top of the hold; thumbnail chin sizes of 2026-11-14.
- The maintainer's taste rules were given for the operator window; whether they carry to
  the editor's inspector was never asked.
- The iPad layout above is a suggestion nobody has seen.
- **Icons and the App Store (for the maintainer to decide):** the 22 pack pictures come
  from the Bitfocus Companion module's repository under MIT (Copyright Bitfocus AS), and
  two more were made by the maintainer. `icons/README.md` gives that licence, and says
  plainly that they are "the pictures ProPresenter has". Whether an MIT grant from that
  repository covers artwork that reproduces Renewed Vision's interface icons is not
  settled by anything in this repository. For a download on GitHub that has been
  accepted; for an App Store listing (review guideline on third-party intellectual
  property, and the rule not to suggest affiliation) the maintainer should decide
  whether to ship them, redraw them, or ask.
- Windows: whether ProPresenter for Windows has a menu bar and what is in it (R27 says
  mirror it).
