# Part 09: Screens and outputs: ProPresenter's screens, windows on displays, combined screens, NDI and DeckLink

A workspace has **screens**: places the show is drawn for. An audience screen gets the
slides, the media and the props; a stage screen gets a stage layout. The operator sets
them up under Settings > Screens: a line for each, with its name and a menu of where it
goes on this computer (a small floating window, one of the displays filled, the network
as an NDI source, an output of a Blackmagic DeckLink card, or nothing). The audience sees
whatever each audience screen is sent out through. This part is everything between "a
screen's scene exists and is told what to show" (Parts 04, 06, 07, 10) and "pixels leave
the computer": the list of screens in ProPresenter's file, what each is sent out through,
the windows, the drawing out of sight and the reading back for NDI and for a card, and
the timing rules that keep several card outputs, and the two halves of a combined screen,
in step.

Tags: [Pro] ProPresenter's own behaviour or format; [Own] this app's design; [GUESS] a
guess, with whose it is.

## 1. What it does: the rules

### 1a. What a screen is, and where each fact is kept

- **R1 [Pro, seen in files]** A screen has an id (a UUID, upper case, no braces), a name
  and a kind (audience or stage). They are in `Configuration/Workspace` of the workspace
  folder (section 2). Things that name a screen (a look's per-screen settings, a stage
  action, a stage layout mapping, a Screen Preview fill) go by the id, and failing that
  by the name.
- **R2 [Own]** Two facts, two places. *What a screen is* (id, name, kind, its
  arrangement and size) is the workspace's and is read from and written to ProPresenter's
  file. *What it is sent out through* is this computer's and is kept in the app's own
  settings under the screen's id. What ProPresenter's file says a screen is connected to
  (`output_display`: a display, a card, NDI) is never gone by and is written back exactly
  as found. Reason: the same workspace on another computer has the same screens and
  other things plugged in. The video delay, the DeckLink keying settings and the Clock
  Source are this computer's too, although ProPresenter keeps a video delay and keying
  with each output in the file; those fields are left as found.
- **R3 [Own]** At most 16 screens, of both kinds together (`screenfile::limit`). Whether
  ProPresenter has the same limit is not known.
- **R4 [Own]** A workspace whose file lists no screens (or has no file) has two, which
  are in no file until the list is first changed: `Audience`, id
  `5D1A0001-51DE-4A0D-8000-A0D1E9CE0001`, and `Stage`, id
  `5D1A0002-51DE-4A0D-8000-57A9E0000002`. The ids are the same in every such workspace,
  so that what was set for them on this computer still applies. Reading never makes a
  file. The first change (add, remove, rename, arrange) writes these two as well, with
  those ids.
- **R5 [Pro as far as seen; details GUESS]** A new screen is written as ProPresenter
  writes one connected to nothing (it calls that a placeholder). `screenfile::fill` and
  `fillPart`: `name`, `screen_type`, `uuid`, `background_color.alpha = 1`,
  `rendering_enabled = true`, and `arrangement_single` with one `Screen` record: new
  uuid, the screen's name, `color` 0.6667 grey alpha 1, `bounds` origin present and size
  1920x1080, `subscreen_unit_rect` 0,0,1,1, `corner_values` with four empty points,
  `output_display { name, deviceName = name, type = TYPE_CUSTOM, mode { name, width,
  height }, render_id = "placeholder:" + new uuid, hdr_max_nits_offset = 1000 }`,
  `color_enabled = true`, an empty `color_adjustment`, `alpha_settings.mode =
  MODE_DISABLED`. The mode's name is `<height>p<rate>` for a 16:9 size (`1080p0`), else
  `<width>x<height>p<rate>`; both forms were seen in files; a 16:9 size other than
  1920x1080 named that way is a GUESS (this session's). That a screen added here opens
  correctly in ProPresenter has not been tried.
- **R6 [Own]** A screen added in the settings is named `Audience N` or `Stage N`, N the
  first number from 2 that makes a name no screen has.
- **R7 [Own]** Removing a screen: the last audience screen cannot be removed ("there
  would be nothing to show on"). A removed screen takes with it its entry in
  `stage_layout_mappings` and every `screen_looks` entry naming it in `audience_looks`
  and in `live_audience_look`; and on this computer everything kept under
  `screens/<id>` in the settings, its parts included.
- **R8 [Own]** A screen needs a name: a rename to blank (after trimming) is refused. The
  name is written trimmed.
- **R9 [Pro, seen]** A screen's size is the `bounds.size` of the first record of
  whichever arrangement it has (single, combined or edge blend), times its columns and
  rows; 1920x1080 where the record has no size.
- **R10 [Pro, seen]** `stage_layout_mappings` gives each stage screen a stage layout (ids
  of both, in `screen.parameter_uuid` and `layout.parameter_uuid`). It is read as "what a
  stage screen starts with where nothing else is remembered for it" (Part 10 has the
  rest).
- **R11 [Own]** A file that will not parse is left alone: reading answers with the two
  default screens and an error for the operator; every change is refused with the same
  error; nothing is written.
- **R12 [Own]** A screen exists whether or not it is drawn. One sent to "nothing" is
  still there for a look, a stage action or a Screen Preview to name; a Screen Preview of
  it draws what it would show (Part 10).

### 1b. What a screen is sent out through

- **R13 [Own]** `output` is one of `window`, `display`, `ndi`, `decklink`, `none`. A
  screen nothing has been set for is a `window` if it is the first of its kind in the
  workspace's order, and otherwise `none`. So a screen ProPresenter made is not drawn
  until it is given somewhere here.
- **R14 [Own]** What is kept for a screen, with defaults and limits
  (`Screens::outputOf`): `display` (a display's name), `ndiName` (default: the screen's
  name), `ndiWidth` 16..7680 and `ndiHeight` 16..4320 (default: the screen's size),
  `ndiRate` one of `24 25 29.97 30 50 59.94 60` as text (default `30`),
  `decklinkOutput` (the card output's id), `decklinkName` (the name it had),
  `decklinkFormat` (default `1080p29.97`), `decklinkAlpha` `none|premultiplied|straight`
  (default `none`), `decklinkKey` `internal|external` (anything but `internal` is
  `external`), `decklinkBlend` 0..100 (default 100), `videoDelay` 0..15 frames (default
  0). Unknown values fall back to the default. A rate as a fraction (`Screens::rateOf`):
  `29.97`, `59.94` and `23.976` are whole*1000 over 1001; the rest are whole over 1.
- **R15 [Own]** The computer's displays are offered by name (on Linux the connector's
  name, such as `HDMI-A-1`), labelled `name (maker model, W x H)` with W and H in
  physical pixels, and each has its refresh rate. The list follows displays being
  plugged in and pulled out while the app runs.
- **R16 [Own]** A screen set to a display fills it. While a display of that name is not
  plugged in, the screen's window is not shown at all, and the settings say "(not
  plugged in)"; plugged in again, it is back without anything being done. The choice is
  kept by the display's name.
- **R17 [Own]** A screen in a window (`qml/AuxWindow.qml`): a frameless window that
  floats over the operator window (always on top, and transient for it), 300x189 to
  begin with, no smaller than 160x110, with a 20 px title bar of its own (title,
  minimise, a box button). It is moved by dragging any part of it, resized by its
  edges. A double click on the title bar, or the box button, has it fill the display it
  is on; Escape leaves. While it fills a display, moving the mouse over it shows the
  pointer and an "Exit full screen" control at the top right for 2.5 s after the last
  movement (longer while the pointer is on the control); otherwise the pointer over it
  is hidden. A screen set to a display has no such control: it leaves the display only
  by the settings. Size, position and whether it filled the display are kept per window
  (by name: `output`, `stage`, `output-<key>`, `stage-<id>`) and put back at the next
  start; only the floating size and position are kept, never the full-screen ones.
- **R18 [Own]** With nothing set, the first audience screen's window starts filling a
  display that is not the main one, if there is one (`--screen <index or name>` says
  which; `--list-screens` lists them).
- **R19 [Own]** The output and stage windows are not windows to switch to: they are kept
  out of Alt+Tab, the overview and the dock where the app can see to it (section 5 says
  where it cannot).
- **R20 [Own]** While the audience screens or the stage screens are switched on, the
  computer's displays are kept from sleeping; with both off, or the app closed, the
  desktop's own settings apply again. No setting for it. A desktop that cannot be asked
  is noted in the log once.
- **R21 [Own]** The two toolbar buttons (Ctrl+1, Ctrl+2) switch all the screens of a kind
  on and off together: windows are hidden, NDI sources leave the network, card outputs
  are stopped (the card output is disabled). The scenes stay made and are still told
  what to show, so a screen switched on again has it at once.
- **R22 [Own]** Every screen (and every part of a combined screen) that is sent out
  through something has a scene of its own, drawn by itself at its own size; a screen
  sent to nothing has none. All audience scenes are told the same things; the first
  drawn audience scene in the workspace's order "leads": it plays the media, and the
  others are handed its frames (Part 07). A scene is known by a key: the screen's id,
  or for parts after the first, `<id>/part<n>`.
- **R23 [Own]** How long a frame of a screen is (for its video delay, which is counted in
  its frames, and for its statistics): over NDI, a frame of the rate set; through a
  card, a frame of the format; on a display, a refresh of that display; in a window, a
  refresh of the display the window is on; 1/60 s where none is known.
- **R24 [Pro name, Own content]** "Show Performance Statistics On Screen" is this
  computer's (`screens/showStatistics`; the key is removed when off), as ProPresenter
  keeps it in its preferences. What the statistics say is Part 04's.
- **R25 [Own]** A self-test, a scripted test and the benchmark neither read nor write
  what the screens are sent out through, the window geometry, or the Clock Source
  (`remember` off): they must not depend on what was last set up on the computer.
- **R26 [Own]** The log says, at opening a workspace, how many screens there are, whether
  from the file, and for each (a part at a time) what it is sent to, including "which is
  not plugged in"; and each add, remove and arrangement.

### 1c. Combined screens

- **R27 [Pro, seen in a file ProPresenter 7 wrote]** `ProPresenterScreen` has one of
  three arrangements: `arrangement_single { screens }`, `arrangement_combined { screens,
  rows, columns }`, `arrangement_edge_blend { screen_count, screens, edge_blends }`. In
  a combined arrangement the outputs' records are in order by rows from the top left;
  each record's `bounds` is its size and its place in the whole in pixels (the second of
  two 1920x1080 outputs has origin x 1920), and its `subscreen_unit_rect` stays 0,0,1,1.
  Seen for one row of two placeholders only.
- **R28 [Own reading]** `columns` is the file's, or the number of records where the file
  says 0; `rows` the file's, or 1; each held to 1..4 (`screenfile::mostParts`). A
  combined arrangement with one record is a screen of one output.
- **R29 [Own]** `screenfile::arrange(workspace, id, columns, rows)`, in order:
  1. hold columns and rows to 1..4; a screen already single with one record, asked to be
     single, is left as it is;
  2. take the records of whatever arrangement it has, in order;
  3. each output's size is the first record's (1920x1080 if it has none);
  4. drop records beyond columns*rows; add placeholders up to that number (R30);
  5. set each record's `bounds.origin` to `(i % columns) * width, (i / columns) *
     height`, except that a record at 0,0 that has no origin is not given one;
  6. one record -> `arrangement_single`; more -> `arrangement_combined` with `columns`
     and `rows` set;
  7. if the screen's bytes are what they were, write nothing.
  So going to two outputs and back leaves the first output's record, as ProPresenter
  connected it, byte for byte.
- **R30 [Pro seen; two details GUESS]** An output added is written as ProPresenter 7
  wrote the second of two it had added side by side: as R5's record but with no
  `deviceName`, mode `1080p60` with `refresh_rate = 60`, named `Placeholder - N`. That N
  is its place in the screen, and that a second row's origin is at y = height, are
  GUESSES (this session's; only one row has been seen).
- **R31 [GUESS at the names]** The settings offer an audience screen's Arrangement as
  "Single" or "Combined: two outputs side by side". A screen ProPresenter made of more
  shows as "Combined: N across, M down", cannot be made so here, and is drawn as it is,
  each output its share. The maintainer asked for one row of two only (2026-10-28).
- **R32 [Own]** Each part is sent out through something of its own, any of the five
  kinds, with its own settings under `screens/<id>/part<n>/...` (n from 1; part 0's are
  the screen's own keys). A part's defaults: NDI name `<screen name> <n+1>`, NDI size its
  share of the screen; a part after the first is `none` until set. Made single again,
  what was kept for parts it no longer has is removed.
- **R33 [Pro: the maintainer said so, 2026-10-28; Own mechanism]** What is drawn is one
  picture of the whole. Each part's scene lays out the whole screen (its own size times
  columns by rows) and shifts it by `(-column * width, -row * height)` so that its share
  is what it draws. Media is fitted to the whole; a slide of another shape than the
  screen is fitted to its height and centred on the whole, as ProPresenter centres it (a
  1920x1080 slide takes the middle of a 3840x1080 screen, half through each output).
  Previews of the screen show the whole in its own proportions.
- **R34 [Own, accepted by the maintainer]** Parts on displays, in windows or over NDI are
  each drawn by themselves, as two screens are; two displays refresh each in its own
  time, so while something moves across the join the halves can be a frame apart. Parts
  going out through a card are held closer: R52 to R56.
- **R35 [Own]** Not drawn as such: an edge-blended arrangement and a mirrored one (the
  first output's picture only), a stage screen of several outputs (its first output),
  corner pinning, rotation, per-output colour adjustment, gamma and black level, blend
  compensation, the screen's background colour. All are in the file and all go back as
  they came.

### 1d. NDI

- **R36 [Own]** NDI's library is never part of the app or its package. It is looked for
  at `$NDI_RUNTIME_DIR_V6/<library name>`, then in the app's own data folder
  (`<AppData>/ndi/<library name>`), then by bare name on the system's library path
  (`find()` in `src/ndi.cpp`). It is loaded through its one entry point
  (`NDIlib_v6_load`), and `initialize()` is asked; false means "found, but cannot run on
  this processor". Without it every NDI screen stands still and says why, and everything
  else works.
- **R37 [Own; the maintainer asked for it to be easy, 2026-10-09]** The app can fetch the
  library for whoever asks, and only so: `Ndi::fetch()` downloads NDI's own installer for
  Linux from NDI's site; the licence in it is shown; only on "I Agree" is the library
  taken out and put in the app's folder, with the licence and the third-party licences
  beside it. Nothing of the installer is run. States: `"" -> downloading -> licence ->
  installing -> done`, or `failed` with why. The person using the app accepts NDI's
  licence themselves: the fetch is never silent, and the licence is never accepted for
  anyone. Found, the library is used without a restart: every screen waiting for it goes
  on the network (`NdiNotifier::found`). "Look Again" does the same after the file was
  put in place by hand.
- **R38 [Own]** A screen over NDI is a source called by its name (NDI puts the
  computer's name first), at a size and a rate of its own, whatever the screen's size in
  the workspace. A change of name or size stops the source and starts it again; a change
  of rate does not (the rate goes with each frame).
- **R39 [Own]** The sender keeps time itself (NDI's own clocking is off). At each tick of
  its rate (`NdiScreen::tick`):
  - once a second it asks how many are taking the source (`send_get_no_connections`,
    no wait), and logs a change;
  - a picture is wanted if anyone is taking it, or if a second has passed since the
    last: with nothing taking it, one picture a second, enough to be found and
    previewed;
  - if wanted and the scene has changed since the last picture (or there is none), the
    scene is drawn and read back; otherwise the picture is sent again as it was;
  - the next tick is due one period after this one was *due*, not after it was done;
    unless that has been missed by more than four periods, when counting starts again
    from now.
- **R40 [Own]** Frames are progressive, 4 bytes a pixel with no opacity sent (`RGBX`),
  timecode left to NDI to make up, handed over with the asynchronous send, for which two
  buffers take turns (NDI holds the one it was last given until it is given the next;
  stopping hands it a null frame first to let go). No sound, no key, nothing received,
  and plain NDI only (not HX).
- **R41 [Own]** Why a source is not on the network is said in the settings line and as a
  `PROBLEM` line in the log: no library, the name taken, no graphics context, a picture
  too large for the graphics card, drawing in software.

### 1e. DeckLink

- **R42 [Pro, the maintainer said]** The card's outputs are what Blackmagic's Desktop
  Video Setup has made of its connectors, by the names it gives them. The app changes
  nothing of that arrangement (nor does ProPresenter). A pair linked there for fill and
  key is one output that can key; the connector taken for the key is not offered (where
  ProPresenter shows it as "none").
- **R43 [Own]** Blackmagic's library comes with Desktop Video, never with the app. It is
  looked for only when the Screens settings open a screen's menu or a screen is set to a
  card; never at start otherwise. Desktop Video older than 14.3 is refused with a reason.
- **R44 [Own]** A device is an output if it supports playback and is not marked inactive
  (duplex); each left out is named in the log with why. Its id is `p<hex>` of its
  persistent id, else `t<hex>` of its topological id, else its name. A screen finds its
  output by id, and failing that by the name it had (the ids change when Desktop Video
  Setup rearranges connectors). An output that is not there says so.
- **R45 [Pro list, cut down by the maintainer]** Formats offered, in this order, each
  only if the output says it can send it as 8-bit BGRA (`decklinkformats::formats()`):

  | name | size | rate | SDK code |
  | --- | --- | --- | --- |
  | 1080p24 | 1920x1080 | 24/1 | `24ps` |
  | 1080p25 | 1920x1080 | 25/1 | `Hp25` |
  | 1080p29.97 | 1920x1080 | 30000/1001 | `Hp29` |
  | 1080p30 | 1920x1080 | 30/1 | `Hp30` |
  | 1080p50 | 1920x1080 | 50/1 | `Hp50` |
  | 1080p59.94 | 1920x1080 | 60000/1001 | `Hp59` |
  | 1080p60 | 1920x1080 | 60/1 | `Hp60` |
  | 720p50 | 1280x720 | 50/1 | `hp50` |
  | 720p59.94 | 1280x720 | 60000/1001 | `hp59` |
  | 720p60 | 1280x720 | 60/1 | `hp60` |

  (720p25 and 720p30 were asked for; the SDK has no such modes.) In the menu each
  output is a submenu of its formats, and choosing a format is choosing the output. The
  name is what is kept in the settings. A screen through a card is drawn at the
  format's size, whatever the screen's size in the workspace.
- **R46 [Pro settings; SDK order a GUESS]** Keying, for an output that can: alpha `none`
  (the screen on black), `premultiplied` (on nothing, colours as drawn), `straight` (on
  nothing, colours divided by opacity); key `internal` (the card lays it over its input)
  or `external` (fill and key out of two connectors); blend 0..100. Opening
  (`RealCard::open`): check the mode (with the keying flag when keyed), enable video
  output, then enable the keyer (external or internal) and set its level to
  `blend * 255 / 100`, then make three 8-bit BGRA frames at the row length the card
  asks for. Keyer after output, and the blend as a share of 255, are GUESSES from the
  SDK's guide; keying has not been seen to work on a card. An output that cannot key has
  alpha `none` and its settings shut.
- **R47 [Own]** Straight alpha, per pixel of blue, green, red, opacity
  (`decklinkformats::unpremultiplied`): opacity 255 or 0 is left; else each colour is
  `min(255, (c * 255 + a / 2) / a)`.
- **R48 [Own]** A card screen is started only when all of output, format, alpha, key and
  blend are in (changes of one moment are settled once, a turn later), and started again
  when any of them changes. Started and restarted for each in turn, the card blinked and
  was opened by a name it no longer had.
- **R49 [Own]** A frame is handed to the card only when the screen has changed: the card
  goes on showing its last frame, so a still slide costs nothing, not even a timer. Of
  the card's three frames, the one shown last is kept out of the turns until the next is
  shown (the card may hold it). The hand-over is `DisplayVideoFrameSync` on a thread per
  output, never the app's thread. Frames are not scheduled ahead.
- **R50 [Own]** All card screens are drawn in the same *passes*, on one clock and one
  timer. A pass: draw every screen it takes (and flush each to the graphics chip), then
  read each back into a free frame of its card, then hand all over. Rules, times in ns
  (`src/decklinkformats.cpp`):
  ```
  period(format)     = 1e9 * rateDenominator / rateNumerator
  Waiting            = { next, period, ready (a frame of its card is free), onCard }
  passDue(waiting)   : soonest = least `next` among the ready; none ready -> no pass.
                       due = soonest; for each one NOT ready and not onCard whose
                       next - soonest <= period/2: due = max(due, soonest + period/2)
  drawnInPass(s,now) = s.ready && s.next - now <= (s.onCard ? 1 ms : s.period / 2)
  nextAfter(s, now)  = s.onCard ? now + s.period / 2
                     : (now - s.next < s.period ? s.next + s.period : now + s.period)
  ```
  So: at most once a frame of its format, on the beat of the frames before; a pass takes
  with it every other screen due within half a frame; it waits, half a frame at most,
  for a screen whose card has not given a frame back; and a screen with no frame free
  never makes a pass due by itself (it would spin). Screens of one format share a beat
  from their first pass together.
- **R51 [Pro has one; name and mechanism Own]** The Clock Source: Automatic (the app's
  own clock, as R50), or one of the card's outputs (`decklink/clockSource` and
  `decklink/clockSourceName` in the settings; found by id, then by name). While that
  output is sending, every card screen of its rate is drawn by its frames, read from the
  card (`GetHardwareReferenceClock`: how far into a frame, how long a frame) on the
  hand-over thread at each hand-over, and again if the reading is a second old:
  ```
  CardClock          = { at (passes' clock, mid-asking), inFrame, period }
  onCard(s,card,lead,now): first = card.at - card.inFrame - lead
                           from  = max(s.next, now - kLate)          kLate = 3 ms
                           s.next = first + ceil((from - first) / card.period) * card.period
                           s.onCard = true
  passLength(last 32 passes) = sorted[(n - 1) * 7 / 8]
  leadFor(pass)      = max(0, pass) + 8 ms
  ```
  One pass in each of the card's frames, never two. A screen of another rate keeps the
  app's beat; a display is always drawn by its own refreshes. The 8 ms (what a card needs
  to take a frame in) is a GUESS. What ProPresenter calls the setting is not known; the
  name is the field's in its preferences.
- **R52 [Own]** The outputs of one combined screen that go out through a card (`group`)
  are always kept to the frames of one of themselves, whatever the Clock Source is:
  ```
  together(outputs, current): for each i, apart_i = the latest of
        ((begin_other - begin_i) mod period) over the others, begin = at - inFrame.
        Kept to the i with the least apart_i; but they stay with `current` while its
        frames begin within 1 ms of that one's. None if any output has not been read.
  leadTogether(pass, period, apart) = max(0, pass) + min(kBeforeFrame + stretch / 2, 12 ms)
        stretch = max(0, period - kBeforeFrame - kAfterFrame - apart)
        kBeforeFrame = 6 ms (GUESS), kAfterFrame = 1 ms
  heldFor(first, apart, now): opens = apart + kAfterFrame; closes = period - kBeforeFrame
        if closes - opens < 1 ms: 0
        into = (now - (first.at - first.inFrame)) mod period
        into < opens -> opens - into;  into >= closes -> period - into + opens;  else 0
  readyTogether: if any output of a group has no frame free, none of the group is ready
  ```
  That is: handed over in the middle of the stretch in which no frame of any of them
  begins; if a slow pass has them ready at the edge of it, all are held to just after
  (one moment worked out once for all, waited out on the hand-over threads), and go out
  a frame later together; one is never drawn without the other.
- **R53 [Own]** While the Clock Source is Automatic, any other card screen at the rate of
  such a group is drawn by the group's frames too, so that there is still one pass a
  frame for all of them (`Passes::keptOf`).
- **R54 [Own]** In every pass, what moves is at the same moment in every card scene: a
  transition at the same point, a video at the same frame (the `together` flag on the
  scene; Part 07 has FrameSource).
- **R55 [Own]** For each such group the log says once which outputs, whose frames they
  are drawn by, how far apart their frames begin by the card's clocks, and what the card
  says of its reference signal (`GetReferenceStatus`: locked, not, cannot say); again at
  once when the reference answer changes, and after a minute if `apart` has moved 2 ms.
  The settings say the same beside each output. A stopped card screen's log line says
  how many frames, and the average and longest pass.
- **R56 [Own, deliberately not done]** Scheduled playback and Blackmagic's playback
  groups (which start outputs on the same frame): a few frames of delay and a wake at
  every frame even for a still slide, and on a DeckLink Duo 2 only with a reference
  signal. Also not done: sound through the card.

## 2. ProPresenter's files it reads and writes

One file: `Configuration/Workspace`, a `rv.data.ProPresenterWorkspace` (protos:
`proworkspace.proto`, `proscreen.proto`, `screens.proto`, `stage.proto`).

Read: `pro_screens[]` (`ProPresenterScreen`: `name`, `screen_type`, `uuid.string`, the
`Arrangement` oneof; of each `Screen` record only `bounds.size` and, for a combined
arrangement, the count, `rows` and `columns`); `stage_layout_mappings[]`
(`Stage.ScreenAssignment`: `screen.parameter_uuid`, `layout.parameter_uuid`).

Written, each by parsing the whole file, changing only this, and writing the whole back
to a temporary file that then takes its place:

| change | fields touched |
| --- | --- |
| add | a new `pro_screens` entry at the end (R5); the two defaults first if the file had none |
| rename | that entry's `name` |
| remove | the entry; its `stage_layout_mappings`; `screen_looks` naming it in `audience_looks[]` and `live_audience_look` |
| arrange | the entry's arrangement oneof: records kept, dropped or added, `bounds.origin`, `rows`, `columns` (R29, R30) |

Never read for behaviour, always kept: every `Screen.output_display` (name, model,
serial, deviceName, vendor, modeIndex, bounds, type `SCREEN|CARD|NDI|SYPHON|CUSTOM`,
mode, render_id, `video_delay`, render_format, hdr offset, `blackmagic { enabled,
key_mode, blend_value }`), `Screen.alpha_settings`, corner pinning and `corner_values`,
`rotation`, `gamma`, `black_level`, `blended_edges`, `color_adjustment`,
`blend_compensation`, `edge_blends`, `background_color(_enabled)`, `rendering_enabled`,
`cloud_output_screens`, and everything else in the file (looks, masks, audio,
recording: other parts).

Traps:
- The file has two messages with a `pro_screens` field in the proto (the workspace and
  another beside it); the one read is `ProPresenterWorkspace`, field 1.
- A part's place is its `bounds.origin` in pixels. The first guess here, that it was a
  share in `subscreen_unit_rect`, was wrong and was corrected against a real file.
- Ids are compared as text, as written (upper case). Write new ones upper case, no
  braces.
- `rendering_enabled` is a proto3 optional (a oneof of one): set it, do not assume the
  default.
- ProPresenter's files from a Mac describe Mac displays in `output_display`. A port on a
  Mac must still not go by them without the maintainer deciding so (R2): the same
  records would be wrong on the next Mac.

## 3. How the Linux app does it

| file | what it holds |
| --- | --- |
| `src/screenfile.h/.cpp` | Plain functions on a workspace folder: `read`, `defaults`, `add`, `remove`, `rename`, `arrange`. No Qt windows. Unit tested. |
| `src/screens.h/.cpp` | The `Screens` singleton QML reads: the list as plain maps (`screens`, `audience`, `stage`, `parts`), `layouts`, `displays`, the per-computer output settings, `rateOf`, `frameIntervalOf`, `refreshIntervalOf`, `showStatistics`, `remember`. |
| `qml/ScreensSettings.qml` | Settings > Screens: a line a screen (and a line for each further part), the "where it goes" menu (asked of the operator window, whose menus nest), NDI name/size/rate, card alpha/key/blend (behind a Loader: section 4), Arrangement, Video Delay, the Clock Source, statistics, the logo file (Part 04). |
| `qml/AuxWindow.qml` | Base of the output and stage windows: floating or full screen, geometry kept, pointer hidden, put back on its display. |
| `qml/Output.qml`, `qml/Stage.qml` | An `AuxWindow` with an `OutputScene` or a `StageScene` in it, properties passed through. |
| `qml/Main.qml` (its part) | `followScreens()` keeps two list models of keys (audience parts, stage screens) in line with `Screens`; an Instantiator per key makes one of `Output`/`Stage` (window or display), `NdiScreen` or `DeckLinkScreen`, each holding the scene; `screenOfKey`, `partOfKey`; `Awake.wanted`. |
| `qml/OutputScene.qml` (its part) | `columns`, `rows`, `column`, `row` and the shifted whole-screen `view` (R33); `together`; `frameInterval`, `drawnBy` for the statistics. |
| `src/ndi.h/.cpp` | `Ndi` (the library: found, fetched), `NdiScreen` (a scene drawn out of sight and sent), `NdiNotifier`. |
| `src/ndisetup.h/.cpp` | Reading NDI's installer script: where its licence text and its archive are, and which `lib` folder suits the processor. Unit tested. |
| `qml/NdiSetup.qml` | The panel: fetch (progress, the licence, I Agree), or the steps by hand, Look Again, open the folder. |
| `src/decklink.h/.cpp` | `DeckLink` (outputs found, the Clock Source), `DeckLinkScreen` (a scene drawn out of sight and handed to a card), `decklink::Card` with `RealCard` and the tests' `PretendCard`, `decklink::Passes`. |
| `src/decklinkformats.h/.cpp` | The formats, straight alpha, and every timing rule of R50 to R52 as plain functions. Unit tested; builds without the SDK. |
| `src/windowlists.h/.cpp` | Marks a window "not in the taskbar, not in the pager" through X11. |
| `src/awake.h/.cpp` | Asks the desktop not to count the session as idle. |
| `src/cursors.h/.cpp` | Not about the screens: the editor's pointer for turning a shape, and whether Ctrl or Alt is held (Part 13). The pointer over an output is hidden by `AuxWindow.qml`. |
| `src/main.cpp` (its part) | `chooseWindowSystem` (X11 on a Wayland desktop if the setting says), `--screen`, `--list-screens`. |
| `third_party/ndi/include` | NDI's headers, MIT by the notice at the top of each. Nothing else of the SDK is in the repository; a downloaded SDK lives git-ignored in `third_party/ndi-sdk/`. |
| `third_party/decklink/include`, `README.md` | The `Linux/include` folder of DeckLink SDK 16.0 as it comes (headers and `DeckLinkAPIDispatch.cpp`, which finds `libDeckLinkAPI.so` at run time), under the licence at the top of each; the README says Blackmagic's EULA exempts that folder. No samples, no documentation. |
| `packaging/gnome-shell-extension/` | A small GNOME Shell extension that leaves the first output and stage windows out of Alt+Tab on Wayland; installed off. |

Flow. `Screens.open(workspace)` reads the file and the settings and publishes plain maps.
`Main.qml` makes, for each drawn key, a host object with three Instantiators of which one
has a model of 1. A window's scene is drawn by Qt in that window, at that display's
refreshes. An `NdiScreen` or `DeckLinkScreen` owns a `QQuickWindow` that is never shown,
driven by a `QQuickRenderControl` with an OpenGL context that shares with the app's; the
scene is parented into it from the start (sending or not, so it is told what to show like
any other), rendered into a framebuffer object mirrored vertically so that rows read back
the right way up, and read with `glReadPixels`.

Threads. Everything above runs on the app's (GUI) thread: the polish, sync and render of
an out-of-sight scene, and the read back, which stalls that thread until the graphics
chip has finished. Off it: NDI's own compressing and sending (its library's threads,
after the asynchronous send), one thread per card output for `DisplayVideoFrameSync` and
for reading the card's clock and reference status (a card may hold its caller for up to
a frame), the installer download (asynchronous) and `tar` (a child process).
`Configuration/Workspace` is read and written on the app's thread, but only when a
workspace is opened and when the list is changed in the settings: never at a click of a
show. Looking for Blackmagic's library is on the app's thread too, which is why it is
put off until a card is asked about.

Drawn only when changed: the render control's `renderRequested` and `sceneChanged` set a
flag; NDI draws at its next tick only if the flag is set; a card screen asks for a pass.

## 4. Why it is the way it is

- **2026-10-07.** Alt+Tab: asked for; done for X11; on GNOME Wayland only an extension
  can, and the maintainer chose not to install it ("happy to skip the GNOME extension").
  It ships switched off. Qt's "tool" window type was rejected: some desktops hide an
  application's tool windows when the application is not in front. Do not re-offer the
  extension.
- **2026-10-09 (0.6).** Screens, from one output and one stage display. The split of R2
  was the design from the start. NDI output the same day; the maintainer asked that
  getting the library be "super easy", hence the fetch, with the licence shown to the
  person. This session unpacked the SDK once for development, which accepted NDI's
  licence on the maintainer's behalf, and told them; the licence has conditions on
  distributing a product that uses the SDK, which are the maintainer's to read.
- **2026-10-16.** An NDI screen switched off and on went out black or as garbage: the new
  framebuffer got the old one's GL name, and the hidden window took it for the same.
  Fix: clear the window's render target before deleting the old one. Tests since look at
  the picture NDI is handed, not only the count.
- **2026-10-16/17 (0.98).** DeckLink, built with no card and tried by installing a
  package on another computer. First try: "Desktop Video 15.0.0", no outputs. SDK 16.0
  had given several interfaces new ids, and a 15.0 driver answers only the old ones. Fix:
  ask for the `_v15_3_1` interfaces, which drivers from 14.3 on answer. Reproduced with a
  stand-in library acting as Desktop Video 15.0. Lesson: check any newer SDK for
  versioned interface files against the drivers people have. Then, on an old PC, three
  outputs were seen to change one after another (each drawn, read back and handed over
  in turn): hence the passes of R50. A stand-in slow to give frames back made screens
  fall into alternate passes: hence the half-frame wait. The alpha controls in the
  settings cost 30 to 40 ms at start (the settings are built at start) until they went
  behind a Loader.
- **2026-10-23.** GNOME on Wayland put a display's window, first shown full screen, on
  the laptop's own screen; shown again it went where asked. Hence "put back, twice at
  most".
- **2026-10-26 (0.114).** The Clock Source (the app's clock and a card's crystal drift: a
  frame shown twice or skipped now and then), the video delay, the statistics.
- **2026-10-28 (0.117).** Combined screens. Asked as "two in sync 1080p signals
  represented in the app as a single double-wide output"; one row of two only; edge
  blend and mirror not wanted. Each part hosted exactly as a screen is, which is why
  card parts fell into the existing passes for nothing. The slide's place was first
  documented wrongly (top left) from reading the code; the maintainer said ProPresenter
  centres it, the code already did, and a test now looks at the picture.
- **2026-11-09.** Window positions: on GNOME Wayland an application cannot place a
  top-level window; size comes back, position only through X11 (the existing setting).
  Session management protocols that would fix it were not yet usable. Left.
- **2026-11-30 (0.144).** The maintainer saw ProPresenter itself put the two SDI halves
  of an LED wall out of step and asked that this app's path be checked. Found: (1) the
  leading scene took each video frame on the player's thread and the others by a queued
  call, so a pass between the two drew halves a video frame apart: 1 pass in 1,199 by
  the app's clock, 16 in 1,174 with a card as the clock; fixed by taking each frame once
  on the app's thread for all. (2) Frames were handed over without regard to where the
  card's frames begin; a cap of the lead at three quarters of a frame put a 10 ms pass
  at 60 frames a second right on the boundary. Hence R52. Without the hold, about 2% of
  passes were handed over across a boundary of the pretend outputs; with it none.
  Research then: a frame handed over synchronously goes out "at the next clock
  interval"; outputs begin frames together only with a common reference signal. NOT
  established: whether the synchronous hand-over blocks until the frame is out, and
  whether a free-running card's outputs share frame beginnings.
- **Costs measured on the 2017 two-core laptop.** A 1080p BGRA frame is 8 MB; three
  outputs at 30 frames a second are about 720 MB a second read back and copied. A pass
  for two 1080p59.94 card outputs takes 8.8 ms on average and up to about 30 ms. NDI is
  handed RGBX, which its library converts on the processor. Straight alpha is a loop
  over every pixel on the app's thread.
- **Ideas noted, not built (2026-10-17):** convert to 4:2:2 in a shader and read back
  half the bytes for unkeyed outputs and NDI; straight alpha in a shader; asynchronous
  read back; draw once when two outputs show the same screen; card and NDI drawing on a
  thread of their own ("the largest job"; in Qt the scene's items live on the GUI
  thread). A native port can simply start there.
- **Do not repeat:** asking a new SDK's interface ids of an old driver; restarting a
  card at each property change; letting a screen with no free frame make a pass due;
  timing passes by the longest recent pass (one slow pass moved the next thirty); a
  silent NDI download.

## 5. What is Qt's or Linux's and does not carry over

- **One scene per window.** A Qt Quick item belongs to one window, so every screen and
  every part is a separate tree of items told the same things, and a video's frames are
  passed between them. That is why "leads", FrameRelay, FrameSource and `together`
  exist. The job to fill: one decoded frame, one moment of a transition, shown in every
  target of the same pass.
- **QQuickRenderControl, a hidden QQuickWindow, a shared OpenGL context, an FBO,
  glReadPixels.** The job: draw a scene into a texture at a chosen size and get its
  bytes. The hidden window is itself the GL surface because a Wayland desktop would not
  always draw for a surfaceless one. Drawing in software (the self-test) cannot do it.
- **OpenGL row order and byte order.** The mirrored render target, `GL_BGRA`,
  `GL_PACK_ROW_LENGTH` for the card's row length.
- **QScreen and its name** as a display's identity (the connector's name): the same
  projector on another port is another display, and another monitor on the same port is
  the same one. Choose the identity on purpose in a port.
- **X11 against Wayland.** `chooseWindowSystem`, the "Remember window positions (run
  through X11)" setting and its cost on fractionally scaled displays, the XCB window
  states, the GNOME extension, "the desktop put the window elsewhere" and putting it
  back, always-on-top by being transient: all answers to Linux desktops. None is needed
  where an application may place its own windows.
- **D-Bus** (`org.freedesktop.ScreenSaver`, then `org.gnome.SessionManager`): "do not
  count this session as idle".
- **QSettings** (`~/.config/SimplePresenter/SimplePresenter.conf`): the keys of R14, R17,
  R24, R51.
- **dlopen by way of QLibrary and the SDK's dispatch file; `tar` as a child process; the
  shell-script installer** that `ndisetup` reads: Linux's way of getting two libraries
  that cannot be shipped. NDI gives other platforms an ordinary installer.
- **A millisecond QTimer** for passes and NDI ticks (hence `kLate` and the 1 ms slack in
  `drawnInPass`).

## 6. Building it again: Apple

**The list and the file** carry over as they are: `screenfile` is rules on a protobuf
message. With SwiftProtobuf unknown fields are kept (known). Port `tst_screenfile` first.

**What a screen is sent out through** (macOS): a window, a display, NDI, DeckLink, none.
Keep the two-places split; `UserDefaults` for the settings (inside the container when
sandboxed).

**Displays** (known unless marked): `NSScreen.screens`; the `CGDirectDisplayID` from
`deviceDescription["NSScreenNumber"]`; a stable identity from
`CGDisplayCreateUUIDFromDisplayID` (keep the name as well and find by id, then name, as
the card outputs are found); `NSScreen.localizedName` for the label; `frame` times
`backingScaleFactor` for pixels; `maximumFramesPerSecond` for the refresh. Changes:
`NSApplication.didChangeScreenParametersNotification`, or
`CGDisplayRegisterReconfigurationCallback`.

**A display filled:** a borderless `NSWindow` made with `screen:` and that screen's
`frame`, at a level above the menu bar, `collectionBehavior` with `.canJoinAllSpaces`,
`.stationary`, `.ignoresCycle`, `.fullScreenAuxiliary`, and
`isExcludedFromWindowsMenu = true` (that is R19 done). Not `toggleFullScreen`, which makes
a Space and animates (to check that the plain way covers the menu bar and Dock on every
display with "Displays have separate Spaces" on and off). The content view is backed by
a `CAMetalLayer`; its frames come from that screen's own display link
(`NSScreen.displayLink(target:selector:)` or `CAMetalDisplayLink`, macOS 14; to check
which paces better), paused while nothing changes. A display unplugged: order the window
out and keep the choice; bring it back on the notification. macOS lets an application
place its windows, so R17's geometry simply works.

**Pointer:** `NSCursor.setHiddenUntilMouseMoves(true)`, or a tracking area and a timer for
the 2.5 s rule. **Awake:** `ProcessInfo.beginActivity(options: [.idleDisplaySleepDisabled,
...])` or an `IOPMAssertion` of the prevent-display-sleep type; both are allowed in the
sandbox (to check the first is enough for display sleep).

**Drawing out of sight and reading back:** render the scene into an `MTLTexture` and
blit it to a shared buffer, or render into an IOSurface-backed `CVPixelBuffer` from a
pool (through a `CVMetalTextureCache`) and lock it: on Apple silicon the memory is
shared, so there is no copy across a bus. Do it in the command buffer's completion
handler on a queue of its own: there is then no stall of the main thread, which is the
"asynchronous read back" and the "thread of its own" of section 4 at once. Metal's
native order is BGRA: hand NDI `BGRX`/`BGRA` and the card 8-bit BGRA with no swizzle.
One Metal device can draw the same scene into several targets: build the renderer so
that one pass draws every target from one latched state (one video frame, one transition
moment), and R54 needs no machinery.

**NDI:** the SDK for Apple has the same C calls (to check the library's form for each
platform). Wrap in a small C or Objective-C module for Swift. Keep R39 and R40 as they
are; they are the specification.

**The App Store and NDI: a decision for the maintainer.** An App Store app cannot fetch
code at run time, and a sandboxed app cannot load a library from elsewhere on the disk
(to check precisely, but assume not). So on the App Store NDI's library would have to be
INSIDE the app. The repository's rule today is that NDI's library and SDK are never added
to the repository or to a package, and that the person accepts NDI's licence themselves.
Those cannot both hold. The choices: (a) no NDI in the App Store builds; (b) the
maintainer accepts NDI's SDK licence as a distributor, meets its terms (they are in the
SDK's licence text: read them; they include terms the app's own licence must carry and
trademark rules), links the library into the app at build time from an SDK kept out of
git, and changes the rule in AGENTS.md; (c) NDI only in a build that is not from the App
Store. Do not pick for them. Until they do, build NDI behind a build setting that is off
when the SDK is not on the build machine.

**DeckLink (macOS only):** Desktop Video installs `DeckLinkAPI.framework`; the SDK's Mac
headers and dispatch file load it. The interfaces are C++ with `CFStringRef` strings and
`CFUUIDBytes` ids, so wrap them in Objective-C++ behind a plain Swift-facing class shaped
like `decklink::Card` (open, frames, beginWriting, display, readClock, reference, close),
with a pretend card beside it for tests. Ask for the versioned (`_v15_3_1`) interfaces,
as on Linux. To check, and flag before building on it: whether a sandboxed App Store app
may load that framework at all (it is another vendor's code outside the bundle, and it
talks to a driver); it may need a build outside the App Store. Also to check: whether
Blackmagic's EULA exempts the Mac `include` folder as the repository's README says it
exempts `Linux/Include`; until that is read, keep the Mac headers out of git as the NDI
SDK is. `decklinkformats` carries over line for line; port its unit tests first.

**ProPresenter on a Mac also offers Syphon** (`TYPE_SYPHON` in the file). Not built on
Linux, not asked for.

### On the iPad

- **Exactly one external screen.** Declare a scene configuration for the external
  display role (`UIWindowSceneSessionRoleExternalDisplayNonInteractive`, iPadOS 16; to
  check the exact key) and give that `UIWindowScene` a window with a Metal view. HDMI
  through USB-C and AirPlay to an Apple TV arrive the same way. Its frames come from a
  `CADisplayLink` made for that scene's `screen`. Connecting and disconnecting are the
  scene's session coming and going: R16 as it stands. Until the app gives the screen a
  scene, iPadOS mirrors the iPad. To check on a device: sizes and rates offered, overscan
  compensation, and Stage Manager's extended display on M-series iPads, where the
  external display becomes a desktop and the non-interactive scene may not be offered
  (then either tell the person to turn that off, or offer an ordinary second window to
  be dragged there).
- **Kinds of output** shrink to: the external display, NDI, nothing. No floating window,
  no DeckLink. Only one screen can have the external display; the settings line says
  which.
- **Stage screens:** with the one external screen given to the audience, a stage screen
  can only go to NDI, or be shown on the iPad's own display (a full-screen view of the
  stage layout the operator can switch to). GUESS at what is wanted (this session's).
- **Combined screens:** leave out of the first form. Read them, keep them in the file,
  and draw such a screen whole, fitted to its one output. A decision to confirm.
- **NDI on the iPad** is the second road out, and needs the library inside the app (the
  decision above), `NSLocalNetworkUsageDescription` and the Bonjour service type NDI
  announces by in `NSBonjourServices` (to check its name). Sending stops when the app is
  not in front. Start at 1920x1080, 30 frames a second.
- **Awake:** `UIApplication.shared.isIdleTimerDisabled = true` while any screen is on.
- **No command line**, so R18 is "the external display, when there is one, is the first
  audience screen's unless set otherwise".

## 7. Building it again: Windows

**The list and the file:** `Google.Protobuf` keeps unknown fields (known). Port
`screenfile` and its tests as they are. Settings: the app's own file under
`%APPDATA%`, same keys.

**Displays:** `Microsoft.UI.Windowing.DisplayArea.FindAll()` gives bounds; for an
identity that survives a reconnect and a friendly name use `QueryDisplayConfig` and
`DisplayConfigGetDeviceInfo` (the target's `monitorDevicePath` and
`monitorFriendlyDeviceName`) through CsWin32. `\\.\DISPLAYn` is not stable. Find by path,
then by name. Refresh rate from the same query or the DXGI output. Changes:
`WM_DISPLAYCHANGE` on any top-level window, and `IDXGIFactory1::IsCurrent()` going false
(then enumerate again). Declare per-monitor-v2 DPI awareness and size swap chains in
physical pixels.

**A display filled:** do not use a XAML window for an output. A plain Win32 `WS_POPUP`
window with `WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE` (out of Alt+Tab and the taskbar, never
takes the keyboard from the operator window: R19), placed on the monitor's rectangle,
with a flip-model swap chain (`CreateSwapChainForHwnd`, `DXGI_SWAP_EFFECT_FLIP_DISCARD`,
two buffers, BGRA 8-bit). A borderless window covering a monitor with a flip-model swap
chain is presented without the compositor's extra frame on Windows 10 and 11 (to check
on the NUC); do not use exclusive full screen (mode switches, minimise on focus loss).
Pace by the display: the swap chain's frame latency waitable object with a latency of 1,
or `Present(1, 0)` from a thread per output. Do not present while nothing has changed.
One D3D11 device serves every output on its adapter; a monitor on another adapter (a
laptop with two graphics chips) is to check.

**Device lost:** `Present` or a draw returns `DXGI_ERROR_DEVICE_REMOVED` or
`DEVICE_RESET` (a driver update, a remote desktop session, a dock unplugged). Rebuild the
device, the swap chains and every texture, show the same thing again, and write a
`PROBLEM` line. A show has to live through it; test it (`dxcap -forcetdr`, to check).

**A window of its own (R17):** this one can be a WinUI 3 window with a `SwapChainPanel`,
or the same Win32 window at a small size with the app's own title strip; always on top
with `HWND_TOPMOST`. Windows lets an application place its windows.

**Pointer:** answer `WM_SETCURSOR` with no cursor after 2.5 s of stillness.
**Awake:** `PowerCreateRequest` and `PowerSetRequest(PowerRequestDisplayRequired)` (it
shows a reason in `powercfg /requests`), or `SetThreadExecutionState(ES_CONTINUOUS |
ES_DISPLAY_REQUIRED)`; clear it when both kinds are off.

**Drawing out of sight and reading back:** render to a texture, `CopyResource` to a
`D3D11_USAGE_STAGING` texture, `Map` for reading. `Map` waits for the graphics chip:
that is the same stall as `glReadPixels`. Do the whole of it on a render thread that is
not the UI thread (an immediate context is used from one thread at a time; give the
outputs' renderer its own thread and keep XAML out of it), or map with
`D3D11_MAP_FLAG_DO_NOT_WAIT` and take the frame a moment later. Mind `RowPitch` (it need
not be width * 4: copy by rows, as the card's row length is honoured on Linux). BGRA is
native: no swizzle for NDI (`BGRX`/`BGRA`) or the card. On the Iris graphics of the floor
machine the read back is the cost to watch: measure a pass for two 1080p outputs early,
and consider the 4:2:2 shader of section 4 for unkeyed outputs.

**NDI:** NDI for Windows is a DLL found through `NDI_RUNTIME_DIR_V6`, which NDI's own
runtime installer sets; NDI's header names the library and a page to send people to for
the runtime. So Windows needs none of the fetching and installer reading: look in that
folder, then the app's own folder, and if it is not there say where to get NDI's
runtime, with Look Again. P/Invoke through `NativeLibrary.Load` and function pointers
(the library hands back a table of functions from its one load call), or `DllImport`
with a resolver. Not shipped in the app's installer, as on Linux, unless the maintainer
decides otherwise.

**DeckLink:** Desktop Video for Windows registers COM classes; the SDK's Windows folder
has the interface definitions as IDL. From C#: generate the interop from that IDL (or
declare the few interfaces used by hand with `[ComImport]`, or with
`[GeneratedComInterface]` if the app is to be trimmed or AOT-compiled: to check), make
the iterator with its class id, and keep to the versioned (`_v15_3_1`) interfaces. The
hand-over stays on a thread per output; make the COM objects on threads that are not the
UI's apartment (to check Blackmagic's threading notes). Reference status, the hardware
clock, the keyer: the same calls. Whether the EULA lets the Windows IDL into the
repository is to be read first; until then build against an SDK kept out of git. Keep
the `Card` shape and a pretend card; port `decklinkformats` and its tests first.

**Passes and ticks:** a waitable timer of high resolution
(`CREATE_WAITABLE_TIMER_HIGH_RESOLUTION`) or a dedicated thread, not a UI timer of 15 ms
steps; the rules of R50 to R52 assume a wake within about a millisecond (`kLate` is
3 ms).

## 8. Tests that hold it

**Unit tests** (plain rules; port these almost line for line):

- `tests/unit/tst_screenfile.cpp`: a workspace with no file has the two screens and
  reading makes no file; the first change writes the two with their ids; a new screen is
  written as a placeholder (every field of R5, the mode name with no rate); two outputs
  side by side are one screen twice as wide, the first record untouched and the second
  as ProPresenter wrote it, nothing else in the file changed, nothing written when asked
  again, and back to one output byte for byte; a combined screen as ProPresenter 7 wrote
  it is read as one and written as it was (ids aside); rows and columns are read, and
  made two side by side the second row goes; sizes and stage layouts are read from a
  file ProPresenter might have left; a change leaves the rest of that file (other
  settings, what the screens are connected to) as it was; a removed screen takes its
  layout and its place in the looks; the last audience screen stays; room for sixteen;
  a screen needs a name; a file that cannot be read is left alone.
- `tests/unit/tst_decklinkformats.cpp`: the formats, sizes, rates and SDK codes;
  straight from premultiplied on five pixels; a frame's length; when a pass is due;
  waiting half a frame for a frame to come back and no pass for one with none free;
  taking those within half a frame; the next on the beat or a frame from now; screens of
  one format drawn together from the first; one out of step rejoining; on the card's
  frames (never twice in one, a late wake still counts, a card that cannot be read
  changes nothing); a card half a percent slow followed for a second with none skipped;
  not waiting for a frame when kept to a card; the lead; the outputs of one screen handed
  over mid-stretch; frames ready as a frame begins are held; a pass is taken to take
  what most of the last took; kept to the one whose frames begin first, and not changed
  for a hair; ready together or not at all; two rates each at most their own.
- `tests/unit/tst_ndisetup.cpp`: the licence and the archive found in an installer laid
  out as NDI's; the licence read as written; other layouts and a web page not
  understood; the library folder by processor.

**Scripted tests** (`tests/ui/t/`; they need the maintainer's fixtures):

- `screens` (37 checks): the two screens, more added in the settings, each sent to a
  window, a display, NDI, nothing; a video played once for every audience screen; a
  layout for each stage screen; the list as written to the file; over NDI the picture
  itself is looked at (red while a red picture is on) before the screen is switched off
  and after it is on again; a display's window put back where the desktop moved it.
- `combined` (19): a second screen made Combined with the two pretend card outputs: a
  four-colour picture split between them, each at its format's size, both in the same
  pass; the preview twice as wide; a 1920x1080 slide centred on the whole; the second
  output given a window shows the right half; Single again removes the second's
  settings.
- `combinedsync` (19): pretend outputs whose frames begin 3 ms apart; through twenty
  seconds of a video every frame of which is another grey, the colours either side of
  the join are never apart in any pass, and both are handed over between the same two
  frames of both cards, each way round; the same through dissolves and cuts of pictures
  and slides; by Automatic another card screen of their rate joins their passes.
- `cardclock` (10): the pretend card's frames are 2% longer than the format's; by
  Automatic the hand-overs drift through its frames and sometimes two land in one; with
  the output as Clock Source exactly one in each; the settings say what each is drawn
  by.
- `decklink` (26): the menu of outputs and formats; what is handed over is looked at
  (red; not again while still; black and opaque with nothing on; see-through when keyed,
  premultiplied and straight); off and on; another format restarts at that size; an
  output that cannot key; an output that is not there; the log; two screens on two
  outputs in the same passes through a dissolve.
- `ndisetup` (21): the panel, the steps by hand, the fetch from a copy of NDI's
  installer kept on the computer, the licence shown, nothing placed unless agreed, the
  screen on the network afterwards without a restart.

`SP_TEST_DECKLINK` pretends two outputs (`pretend-1` that keys, `pretend-3` that does not
and has the first seven formats), keeps what was handed over, and gives the pretend
frames a clock of their own. The test hooks read a pixel of what NDI or a card was
handed, the pass that drew it, where in the card's frame it was handed over, and a trail
of passes.

**Self-test and benchmark:** both run with `remember` off, so with the two default
screens in windows drawn into memory. No benchmark line measures NDI or a card output
(a case with three pretend card outputs through a dissolve was proposed on 2026-10-17
and not built).

**What a port should test first:** `screenfile` against the unit test's files; the
`decklinkformats` rules; then a pretend card and a pretend NDI sender that keep what
they were handed, so that "what goes out" is looked at as a picture from the first day.
Good shared vectors: the bytes of a `Configuration/Workspace` before and after each of
add, rename, remove, arrange (decoded with `protoc --decode`); the table of R45; inputs
and outputs of every function in R50 to R52; the five pixels of the straight-alpha test.

## 9. Open questions and guesses

- Not tried on a card: keying in any form, the Clock Source, the outputs of one screen
  in step. What to ask of a computer with a card: the log's "the outputs of one screen"
  line (apart, reference) and a stopped screen's pass times.
- GUESSES in the timing: 8 ms and 6 ms as what a card needs to take a frame in; that the
  card's clock read for each output says where that output's own frames begin; whether
  the synchronous hand-over blocks. If halves are still out of step with a reference
  locked and frames 0 ms apart, the next step is scheduled playback in a playback group.
- GUESSES in the file: the numbering of an added output's name; a second row's origin;
  the mode name of 16:9 sizes other than 1080; that a screen added here opens in
  ProPresenter (not tried). Whether ProPresenter limits screens to 16.
- GUESSES in the words: "Single", "Combined: two outputs side by side", "Clock Source".
- ProPresenter's own Screens settings on a Mac and on Windows are the specification for
  a port's settings page (the maintainer's rule: a feature ProPresenter has gets its
  controls). The Linux page was built from the maintainer's descriptions; a port on a
  machine with ProPresenter should look at the real one, and ask.
- For the maintainer: NDI inside an App Store app, or not (section 6). DeckLink in a
  sandboxed Mac app, or a second build. Whether the Mac and Windows DeckLink headers may
  be in the repository. Whether a Mac port should ever offer to take a screen's display
  from ProPresenter's own `output_display` records (today: never). What the iPad does
  with stage screens and with combined screens. Whether Syphon is wanted on the Mac.
- Identity of a display: Linux goes by the connector's name. A port must choose (a
  display's own id, then its name) and say what happens to a kept choice when it finds
  neither.
- Not built anywhere yet: sound over NDI or a card; receiving NDI; corner pin, edge
  blend, colour adjustment; a stage screen of several outputs.
