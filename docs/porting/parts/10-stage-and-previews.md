# Part 10: Stage layouts, the stage screen, and the previews in the operator window

A stage screen is for the people on stage: it shows the words of the slide that is live
and of the one after it, clocks, timers, the stage message, chords over the words, still
pictures of the slides and live pictures of other screens. What it shows is a **stage
layout**, which in ProPresenter's file is nothing more than a slide whose boxes are
linked to what is going on; with no layout it shows the app's own plain view. The
operator sees any one screen, audience or stage, in the single preview at the top right
of the operator window, and can build a "screen of screens" from a stage layout of
shapes filled with Screen Previews. This part is the layouts' file, the links, the stage
message, which layout a screen has, and how a preview is fed without the scene being
paid for twice.

Neighbouring parts: the slide and its elements are drawn by Part 03; text by Part 02;
timers, the stage action and the messages layer are Part 05; screens, windows, NDI and
DeckLink are Part 09; chord rules are Part 14; the editor is Part 13; the API's stage
routes are Part 16.

## 1. What it does: the rules

### The layouts and their file

- **R1 [Pro, seen in files]** All of a workspace's stage layouts are in one file,
  `Configuration/Stage`, a `rv.data.Stage.Document`: `layouts[]`, each
  `{ uuid, name, slide }`, where `slide` is an ordinary `rv.data.Slide`. A workspace with
  no such file has no layouts, which is not an error. A file that cannot be read is left
  alone and there are then no layouts (`src/stagelayouts.cpp`, `reload`).
- **R2 [Own]** A layout is handed to the drawing code as `{ id, name, slide }`, the slide
  converted exactly as a presentation's slide is (`proconvert::toSlideMap(layout.slide(),
  name)`), so everything Part 03 draws on a slide is drawn on a stage layout, and the
  same editor edits it.
- **R3 [Own]** Add (`StageLayouts::add`): a layout named by `freeName(document, "Layout")`
  (the base name, then "Layout 2", "Layout 3"... until no layout has it), with a new
  uuid, and a slide that has a new uuid, size 1920 x 1080, `draws_background_color` true,
  background black, and two text boxes:

  ```
  name "Current Slide"  box (60, 40, 1800 x 500)   size 130  bold  colour #ffd400  centred
       link slide_text: current slide, source Text
  name "Next Slide"     box (60, 580, 1800 x 460)  size 100  bold  colour #9a9da3  centred
       link slide_text: next slide, source Text
  both: text scale behaviour SCALE_BEHAVIOR_SCALE_FONT_DOWN
        own text = the box's name (what the editor shows while there are no live words)
  ```
  That the own text is the name is how ProPresenter's own layouts have it [Pro, seen].
- **R4 [Own]** Duplicate: a copy with a new layout uuid, a new slide uuid, the name
  `freeName(document, <the original's name>)`, placed directly after the original.
  Rename: the trimmed name; an empty name changes nothing and is not an error. Remove:
  the entry is deleted. Each of these reads the file, makes the one change and writes
  the whole document back (R-write, section 2). An id that is no longer in the file
  answers "There is no longer such a layout".
- **R5 [Own]** The `+` on the Stage tab adds a layout, gives it to the **first** stage
  screen and opens the editor on it. The editor's own `+` adds one without giving it to
  any screen. Removing asks first (scripted test `stage`).

### What a box can show: the links

A box's link is a `Slide.Element.DataLink` in the element's `data_links`. What the app
reads each as (`src/proconvert.cpp`, the loop over `data_links` in the element reader)
and what it then does:

| Link (`oneof PropertyType`) | Read as | Drawn? | What is shown |
|---|---|---|---|
| `alternate_text` (2) | linkKind `element` | yes | another element's own text (found by uuid, else by name), restyled in this box's first run, after `text_transform` |
| `timer_text` (3) | `timer` | yes | a timer's time (by uuid, else name), by `timer_format` (hour, minute, second, "millisecond" = hundredths, `show_milliseconds_under_minute_only`), inside `timer_format_string` at `${timer}`; `color_triggers` colour the words |
| `clock_text` (4) | `clock` | yes | date and time of day by `format.date_type`, `format.time_format`, `military_time_enabled`, inside `clock_format_string` at `${clock}` |
| `slide_text` (10) | `slideText` | yes | text of the live or next slide: R7 to R11 |
| `stage_message` (11) | `stageMessage` | yes | the stage message; `should_flash`, `flash_color`: R16 to R19 |
| `video_countdown` (12) | `videoCountdown` | yes | time left of the video on the media layer, written as a timer; `ignore_looping_videos`; `color_triggers`. `video_countdown_source` (presentation or announcement) is NOT read: see section 9 |
| `ccli_text` (14) | `copyright` | yes | the live presentation's copyright line as the workspace's copyright display has it (`Show.copyrightText`); nothing while it is not shown |
| `playback_marker_text` (30) | `marker` | yes | a marker's name or the time to it, of one layer's media; optionally in the marker's colour |
| `timecode_text` (33), `timecode_status` (34) | `timecode`, `timecodeStatus` | yes | incoming timecode as text; "Playing", "Stopped" or "Not Engaged" |
| `output_screen` (6) | fillKind `screen` | yes | a Screen Preview: R24 to R31. Not a text link: it is what the shape is filled with |
| `slide_image` (13) | fillKind `slideImage` | yes | a still picture of the live or next slide: R20 to R23. Also a fill |
| `visibility_link` (9) | visibility rules | acted on | R12 to R15 |
| `ticker` (1), `chord_chart` (5), `pco_live` (7), `alternate_fill` (8), `group_name` (15), `group_color` (16), `presentation_notes` (17), `playlist_item` (18), `auto_advance_time_remaining` (19), `capture_status_text` (20), `capture_status_color` (21), `slide_count` (22), `audio_countdown` (23), `presentation` (24), `slide_Label_Text` (25), `slide_Label_Color` (26), `rss_feed` (27), `file_feed` (28), `chord_pro_chart` (29), `playback_marker_color` (32), `message_text` (35), `key_value_text` (36), `key_value_fill` (37), `zone` (38) | linkKind `other` with `linkLabel` | **kept, not drawn** | nothing on a screen; in the editor the box is marked with the label and shows the file's own sample text or stand-in fill |

- **R6 [Own]** A box linked to something not drawn shows **nothing** on a screen, not
  its own text. The text such a box carries in the file is only a sample of the real
  thing ("1:23 PM"), which shown would pass for it. `linkPicture` marks the kinds that
  put a picture or a colour in the box (`chord_chart`, `alternate_fill`, `group_color`,
  `capture_status_color`, `presentation`, `slide_Label_Color`, `chord_pro_chart`,
  `playback_marker_color`, `key_value_fill`): for those the file's fill is a stand-in and
  is not drawn either, except in the editor. The link itself is never removed: the layout
  still works in ProPresenter.
- **R7 [Pro, seen in files; behaviour of `Words` as the maintainer uses it]** A
  `slide_text` link has `source_slide` (current or next), `source_option`
  (`TEXT` = 0, `NOTES` = 1, `ELEMENT_MATCHING_NAME` = 2: these are `Show::Source`
  Words, Notes, ElementNamed), `name_to_match`, `preserve_notes_format`,
  `element_text_transform`. What is answered is `Show::slideText(next, source, name,
  transform)` in `src/show.cpp`:

  ```
  Words:        slide.plainText
  Notes:        slide.notesText
  ElementNamed: the trimmed plain displayText of every VISIBLE element whose name equals
                `name` case-insensitively, non-empty ones only, joined with "\n"
  then:         proconvert::linkTransformed(text, transform)
                (remove line returns -> joined with " "; one word per line; one
                 character per line; else unchanged)
  ```
- **R8 [Own, order is as the file has it]** `plainText` of a slide is made when the slide
  is read: the trimmed plain text of each element that is visible, is not a repeat of
  another element (`alternate_text` whose target exists), is not itself a live link, and
  is not empty, in the file's element order (back one first, which is the reverse of the
  editor's list), joined with "\n". No formatting survives: the stage box has its own.
- **R9 [Pro, on purpose]** A box that goes by an element's name shows **nothing at all**
  for a slide that has no visible element of that name. ProPresenter does this and
  layouts rely on it (a "lyrics" box stays empty over a title slide). Do not fall back to
  all the words.
- **R10 [GUESS, the app's, unconfirmed]** Notes with `preserve_notes_format`: the box is
  handed the notes as rich text (`Show::slideNotes(next)`), drawn in the notes' own
  fonts, sizes and colours with nothing of the box's style; the sizes are kept too, so
  24 point notes are 24 points on a 1920 x 1080 layout. Where the lines stand in the box
  is still the box's. Without the flag, the notes' plain words in the box's style.
- **R11 [Own]** "Current" is the slide on the slide layer; with the slide layer cleared
  there is none and the current words are "" (`Show::currentSlide` answers an empty map
  while `cleared`). "Next" is the slide Next would go to in the same presentation: the
  first slide after the live one that is not disabled (`Show.enabledFrom(index + 1, 1,
  count, disabled)`, see `cueAt` in `qml/Main.qml`). After the last slide there is no
  next and its words are "". The next slide is still answered while the slide layer is
  cleared (the show stays at its slide). It never looks into the next playlist item.
  What ProPresenter shows at the end of a presentation in a playlist has not been
  checked: section 9.
- **R12 [Pro, seen in files]** Visibility rules: a `visibility_link` has
  `visibility_criterion` (0 all, 1 any, 2 none) over `conditions`. A condition is
  `element_visibility` (another element, by uuid else name, HAS_TEXT or HAS_NO_TEXT),
  `timer_visibility` (HAS_TIME_REMAINING, HAS_EXPIRED, IS_RUNNING, NOT_RUNNING), or one
  of video countdown, audio countdown, capture session, video input.
- **R13 [Own]** How a rule is settled (`toSlideMap` and `Slide.qml` `showsNow`):

  ```
  per condition:
    element_visibility : (other exists and its shown text, trimmed, is non-empty) == hasText
                         but if the other element is linked to the stage message:
                         (stageMessage != "") == hasText, asked while on show
    timer_visibility   : Timers.meets(id, name, criterion), asked while on show
    anything else      : counts as met
  all:  met == count      any: count == 0 or met > 0      none: met == 0
  ```
- **R14 [GUESS, accepted by the maintainer 2026-10-13]** An element that is `hidden` in
  the file is not drawn, **except** one whose rule is about an element showing the stage
  message: there the file's `hidden` is taken to be how the rule last came out, and the
  rule decides. (ProPresenter's own layouts have their stage-message box hidden in the
  file with the rule "shows when it has text"; two of three looked at were hidden.) An
  element with any other rule that is hidden stays hidden.
- **R15 [Own]** A live link's box "has text" for the purposes of drawing, whatever its
  words are at the moment.

### The stage message

- **R16 [Own, to the maintainer's description of ProPresenter]** One string in the show
  state (`show::State::stageMessage`), "" for none. `showStageMessage(text)` sets it;
  words that are empty or only spaces are "no message". `hideStageMessage()` empties it.
  **Nothing else clears it**: it is no layer of the output, and Clear All leaves it
  (`tst_showstate`, `theStageIsToldSomethingUntilItIsToldNoMore`). The log says that a
  message was shown or hidden, never its words.
- **R17 [Own]** Every box linked to the stage message, on any layout or slide, shows
  the string. Elements with a "has text" rule about such a box follow it (R13).
- **R18 [GUESS at the beat, asked for as "about 2 secs"]** The flash (`Show::flashStage`):
  on at once when a message is shown, then toggled every 250 ms, eight toggles, ending
  off. So lit during 0 to 250, 500 to 750, 1000 to 1250 and 1500 to 1750 ms. Showing the
  same words again flashes again. Hiding stops it at once. While lit, a box with
  `should_flash` has `flash_color` as its fill colour (default `#ff2d21` when the link
  names none, the red ProPresenter's own layouts carry [Pro, seen]). Only a plain
  rectangular box flashes; one with a gradient, a picture or another shape does not
  [Own].
- **R19 [GUESS, accepted 2026-10-13]** The Stage tab's box is one line; Enter shows what
  is in it; the button says Show, or Hide while exactly those words are showing. Words
  typed while a message is showing wait: the button says Show again until they go out.
  The box's contents are kept in the app's settings from one start to the next; that a
  message is showing is not.

### Pictures of the slides

- **R20 [Pro, seen in a file]** A shape with a `slide_image { source_slide }` link is a
  still picture of the live or the next slide (ProPresenter's Current Slide and Next
  Slide). The fill the file has beside the link only stands in (blue in the one
  ProPresenter wrote). Whether it is drawn at all is the fill's `enable` switch.
- **R21 [GUESS, unconfirmed]** The picture is the slide as its presentation has it (no
  theme from a look), over the media its **own cue** brings (a picture by its thumbnail,
  a video by its thumbnail, still), fitted whole in the slide's own proportions on
  black. It is black when there is no such slide (slide layer cleared, last slide live,
  nothing live). It changes at once as the live slide changes.
- **R22 [Own]** In the editor and in thumbnails the picture is not drawn: the editor
  shows the stand-in with a yellow mark "Slide Image: Next Slide"; a thumbnail shows
  nothing.
- **R23 [Own]** Writing: choosing Slide Image adds the link, leaves the file's fill as
  the stand-in (a black one is made if there is none), and CURRENT is the proto default
  so is not written. Choosing any other fill removes the link. A change of mind leaves
  the file byte for byte as ProPresenter wrote it (test `slideimage`).

### Screen Previews

- **R24 [Pro, seen in files]** A shape with an `output_screen { screen_id, screen_name }`
  link is a live picture of one of the workspace's screens. The file's own fill (black,
  enabled, in ProPresenter's) stands in. The screen is found by id, else by name; with
  neither found the shape shows nothing.
- **R25 [GUESS, unconfirmed]** The screen is fitted in whole, in its own proportions, on
  black where it shows nothing, and the shape is empty around it. A shape that is not a
  rectangle cuts the picture to its outline.
- **R26 [Own]** Of an audience screen the picture is everything that screen shows, as the
  live look gives it to that screen: video input layer, media, slide (in the look's
  theme), copyright line, announcements, props, messages, mask. Of a stage screen, the
  layout that screen has (or the plain view).
- **R27 [Own, asked 2026-10-23]** On a screen, what moves on the source moves in the
  picture: the slide comes in by the source's transition made again at the picture's
  size, builds run from the same times, scrolling text scrolls, a video input in a shape
  is live. Media coming and going, and a look changing the theme, are cuts.
- **R28 [GUESS, unconfirmed]** Pictures inside pictures: a picture shows the Screen
  Previews its source shows, one level down, but never a picture of a screen already
  being drawn above it, and never more than two deep. So a screen with a picture of
  itself shows it once, with the other screens' pictures inside it, and stops. The rule
  (`SlideElement.qml`, `nests`):

  ```
  chain = ids of the screens this picture is being drawn inside, outermost first, plus its own
  a Screen Preview inside a picture is drawn iff  chain.length < 2  and  target not in chain
  a Slide Image is drawn at any depth (it has nothing inside it to repeat)
  ```
- **R29 [Own]** A slide inside a picture has shadows only where the shape is 270 slide
  units high or more (a quarter of 1080).
- **R30 [Own]** Thumbnails and the editor never draw a Screen Preview (a grid of
  thumbnails each drawing a screen would cost more than the show). The editor shows the
  stand-in with a yellow mark "Screen Preview: <screen name>".
- **R31 [Own]** Writing: as R23. Choosing Screen Preview links the first audience
  screen; another screen can be chosen; any other fill removes the link; a change of
  mind is byte for byte.

### Chords on the stage

- **R32 [Pro, seen in files]** Chords are not a link of their own here. A text box that
  has a `slide_text` link and `Graphics.Text.chord_pro { enabled, notation, color }` with
  `enabled` true draws the slide's words a line at a time with a row of chords over
  each. `chord_chart` and `chord_pro_chart` links are kept and not drawn (R6).
- **R33 [Own]** The lines come from `Show::chordLines(next, source, name, transform,
  notation)`: for Notes, none; with a transform, the transformed words with no chords;
  otherwise the same elements in the same order as the words are made of, each split at
  "\n", a chord at character `at` going to the line it falls in (`at - lineStart`),
  transposed from the song's original key to the key picked, in the box's notation.
  Chords belong only to an element showing its own words. Empty lines before and after
  an element's words are dropped, unless they carry chords: a slide of chords alone is
  shown as its chords.
- **R34 [Own]** A chorded line is never wrapped: text too wide for the box is made
  smaller until the longest line fits (`qml/ChordedText.qml`). Chords are 0.72 of the
  words' size. If any line has a chord every line gets a chord row. The words have the
  box's font, size, colour and alignment and its shadow, and no outline or gradient.
  Details in Part 14.

### Which layout a stage screen has

- **R35 [Own]** The show state holds `stageLayouts`: stage screen id -> layout id. A
  screen that is not in it, or has "", has the plain view. `Show.setStageLayout(screenId,
  layoutId)` is the one way to change it. It is changed by the Stage tab's drop-down
  (first entry "Words, now and next" is the plain view), by a stage action on a slide or
  macro (Part 05: an action can give each stage screen its own layout, and one made
  where the screens were others goes to the first stage screen), by the API's
  `stage/layout_map` and `stage/screen/{id}/layout/{layout_id}` (Part 16), and by R5.
- **R36 [Own]** It is remembered per workspace in the app's own settings (a JSON map
  under `stageLayouts`, and the first screen's id under the older key `stageLayout`),
  written whenever it changes. It is **not** written to ProPresenter's files.
- **R37 [Own]** On opening a workspace, for each stage screen in order:

  ```
  if a remembered map has this screen        -> that
  else if it is the first stage screen and the old single key is set -> that
  else if nothing at all is remembered       -> ProPresenter's own assignment
        (Configuration/Workspace, stage_layout_mappings: screen uuid -> layout uuid)
  else                                       -> plain view
  and in every case: a layout the workspace no longer has -> plain view
  ```
- **R38 [Own]** Removing a screen removes its `stage_layout_mappings` entry from
  `Configuration/Workspace` (`screenfile::remove`); that is the only write to those
  mappings.

### The plain view

- **R39 [Own]** With no layout: black; the live slide's `plainText` in the top half in
  `#ffd400`, the next slide's in the bottom half in `#9a9da3`, a 1 pixel `#333333` line
  between; bold, centred both ways, wrapped, as large as fits its half (searching down
  from 400 px to a floor of 4 px), with a margin of 4% of the screen's height.
- **R40 [Own, measured]** The plain view takes new words 60 ms after they change, not in
  the click. And it is handed words only while it is the view shown; a stage that is
  switched off is handed nothing at all (section 4).

### The stage screens themselves

- **R41 [Own]** A stage screen is sent out through a window, a display, NDI, a DeckLink
  output, or nothing ("not drawn"), as any screen is (Part 09). The toolbar's Stage
  button switches every stage screen on or off together (`stageEnabled`, kept in
  settings). Whatever the output, the content is the same component (`StageScene`).
- **R42 [Own]** A stage screen can be the capture source (Part 11): the same scene again.
- **R43 [Own]** The Stage tab lists every stage screen (titled "Stage" when there is one,
  by name otherwise), with "not drawn", "off" or "window off" where that is so, a
  drop-down of layouts and an Edit button (opens the screen's layout, or the first
  layout if it has the plain view; disabled with no layouts). A row can be dragged onto a
  slide or macro to make a stage action.

### The preview in the operator window

- **R44 [Pro layout, from the maintainer's screenshot, 2026-10-21]** One preview, of one
  screen. Under its left corner a picker with the screen's name opens a menu: heading
  "Audience Screens" and those, then "Stage Screens" and those (if any), the current one
  ticked. The pick is kept per workspace; a screen that is gone gives way to the first
  audience screen that is drawn.
- **R45 [Own]** The preview is 16:9 whatever the screen, the screen fitted in it. The
  line under the picker drags the preview's area taller or shorter; dragged, the preview
  fills the area and the screen is fitted in that; a double click goes back to 16:9. The
  area is never shorter than the clears beside it need (seven buttons of 22 with gaps of
  4) nor so tall that the show controls have less than 136 points. Height kept in
  settings (0 = automatic).
- **R46 [Own, asked 2026-11-08]** A **stage** screen is previewed exactly as the stage
  draws it: shadows, faded edges, a timer's hundredths at the full beat, a video input
  at every frame, its Slide Images and Screen Previews. The maintainer: "for stage
  display previews - we need to see all live".
- **R47 [Own, measured]** An **audience** screen is previewed with economies: no shadows
  or faded edges, a playing video's frames 100 ms apart, a still picture from its
  thumbnail when the preview is 400 px wide or less (else the file read at the
  preview's size). It shows what the live look gives that screen.
- **R48 [Own, settings, both on by default]** "The preview's transitions": the preview
  of an audience screen makes that screen's slide transitions; off, a change is a cut.
  "Screen Previews that move": the Screen Previews inside what the preview shows (a
  stage layout's) move as on the stage; off, they cut and stand still. Costs in
  section 4.
- **R49 [Own]** The preview shows a screen as it is now, not delayed by that screen's
  video delay (Part 09).
- **R50 [Own]** A stage screen sent to nothing, with a layout of Screen Previews, is the
  supported way to look at several screens at once in the preview.

Beside the preview: the audio meters up its edges (Part 08) and the two columns of clear
buttons (Part 04). They are in `PreviewPanel.qml` but are not this part's.

## 2. ProPresenter's files it reads and writes

- `Configuration/Stage`: `rv.data.Stage.Document { application_info, layouts[] }`;
  `Stage.Layout { uuid, name, slide }`. Read whole; every change parses the whole file,
  changes one layout (or adds, copies, deletes one) and writes the whole document back
  through `workspace::writeMessage` (Part 01: a temporary file that takes the place of
  the old one). Unknown fields ride along in the parsed message. The editor writes the
  same file through `PresentationEditor` (Part 13) and `StageLayouts::reload()` is called
  afterwards.
- `Configuration/Workspace`: `rv.data.ProPresenterWorkspace.stage_layout_mappings[]`,
  each `Stage.ScreenAssignment { screen, layout }` with the ids in
  `CollectionElementType.parameter_uuid`. Read as a starting point only (R37). An entry
  is removed with its screen (R38). Otherwise untouched.
- Inside a layout's slide, per element: `data_links[]` (table above) and
  `element.text.chord_pro`. A link's fields are written only through
  `proconvert::applyChanges` with the keys of the element map (`linkKind`,
  `linkSlideNext`, `linkSlideSource`, `linkSlideName`, `linkSlidePreserve`,
  `linkTransform`, `linkFlash`, `linkFlashColor`, `fillKind`, `fillScreenId`,
  `fillScreenName`, `fillSlideNext`, `chordsOn`, `chordNotation`, `chordColor`...).
  Changing a box from one link kind to another removes the links of the old kind and
  leaves every other link (visibility rules, an `output_screen` beside a text link)
  where it was. Visibility conditions of kinds the app does not understand are kept by
  their index.
- Traps:
  - The file calls a timer's hundredths `millisecond`.
  - The clock's five styles are numbered as Apple's date formatter numbers them
    (`src/clocktext.h`), because ProPresenter on a Mac writes them with it.
  - An element can carry both a fill link (`output_screen`, `slide_image`) and a text
    link. The reader keeps them apart: the first as `fillKind`, the second as
    `linkKind`.
  - Renaming an element must also rename it inside other elements'
    `element_visibility.other_element_name` (the app does).
  - Running the show writes nothing here: showing a stage message, choosing a layout
    and a stage action all leave both files byte for byte (test `stage` hashes them).

## 3. How the Linux app does it

Files:

| File | Holds |
|---|---|
| `src/stagelayouts.h/.cpp` | `StageLayouts` singleton: the file, `layouts`, `find`, `add`, `duplicate`, `rename`, `remove`, `reload` |
| `src/proconvert.h/.cpp` | Reads an element's links into the element map, works out stand-in `displayText`, `visible`, the slide's `plainText`; writes links (`applyChanges`); `linkTransformed`; `isLive` |
| `src/show.h/.cpp` | `stageMessage`, `stageFlash`, `screenLayouts`, `setStageLayout`, `slideText`, `slideNotes`, `chordLines`, `revision` |
| `src/showstate.h/.cpp` | The rules: `stageMessage`, `stageLayouts` map, stage actions (`stageLayoutsOf`, `stageAssignments`...) |
| `src/screenfile.h/.cpp`, `src/screens.h` | Stage screens and `layouts` from ProPresenter's `stage_layout_mappings` |
| `src/clocks.h`, `src/timers.h`, `src/clocktext.h` | What a clock, video countdown, marker or timer box shows, and the ticks that say when to ask again |
| `src/strokedtext.h/.cpp` | Draws text; `replacement` for live words, partial repaint, painting ahead |
| `src/framerelay.h/.cpp` | Hands a playing video's frames to further views |
| `qml/StageScene.qml` | What a stage screen shows: the layout as a `Slide`, or `StageView` |
| `qml/StageView.qml` | The plain view |
| `qml/Stage.qml` | A stage screen in a window (`AuxWindow`); hands the scene data only while shown |
| `qml/StagePanel.qml` | The Stage tab: rows, drop-down, Edit, the stage message box |
| `qml/ScreenPicture.qml` | A picture of a screen: the operator's preview and every Screen Preview fill |
| `qml/SlidePicture.qml` | A still picture of the live or next slide |
| `qml/PreviewPanel.qml` | The right pane: preview, picker, meters, clears, divider, transport, show controls |
| `qml/SlideElement.qml` | `liveLinkText`, `liveLinkColor`, the flash, `placeScreen`, `placeSlideImage`, `nests`, the chorded branch |
| `qml/Slide.qml` | `showsNow` for timed and stage-message rules |
| `qml/ChordedText.qml`, `qml/chordlayout.js` | Words with chords over them |
| `qml/Main.qml` | `liveSlide`, `nextSlide`, `stageCurrentText`, `stageNextText`, `stageSlideOf`, `previewScreenId`, `pickPreviewScreen`, `movingPreview(s)`, `slideChange`, `pictureMade`/`eachPicture`, the stage hosts (window, NDI, DeckLink), saving and restoring layouts |

Flow:

1. Opening a workspace: `StageLayouts.open(folder)` reads the file on the app's thread
   (once, at open, not while a show runs) and publishes `layouts` as plain maps. Main
   restores each stage screen's layout (R37) through `Show.setStageLayout`.
2. For each drawn stage screen Main makes one host: a `Stage` window, or an `NdiScreen`
   or `DeckLinkScreen` with a `StageScene` in it. Each is given `layout:
   win.stageSlideOf(screenId)` (the layout's slide map or null), the two plain-view
   strings, and `pictures: win`.
3. `StageScene` shows the layout through the ordinary `Slide` component with
   `paintsAhead: true`, or `StageView` when the layout is null.
4. A linked box (`SlideElement`) computes `liveLinkText` in a binding that reads a
   revision counter and then asks the singleton: `Show.revision` + `Show.slideText(...)`,
   `Timers.tick` (+ `Timers.beat` for hundredths) + `Timers.linkedText(...)`,
   `Clocks.second` + `Clocks.clockText(...)`, `Clocks.videoRevision`, `Show.stageMessage`,
   and so on. Reading the counter is what re-runs the binding. The result goes to
   `StrokedText.replacement`, drawn in the style of the box's first run.
5. "It asked" is also how the tickers know anyone is watching: the clock ticks once a
   second from the first ask until a tick nobody asks after; the video's position is
   told to `Clocks` only while `videoWatched`; `beat` (30 a second) and `slowBeat` (5 a
   second) run only while a hundredths text is being asked for. With no clock box on any
   screen there is no clock timer at all.
6. Slide goes live: `Show` takes the slide and the one after it (`cueAt`), bumps
   `revision`; every `slideText` box re-asks. Its words are painted on one of two worker
   threads and swapped in when ready, a frame or two later. The stage is "second to the
   screens": the audience screens' change is never made to wait for it.
7. A Screen Preview fill: `SlideElement` creates a `ScreenPicture` (by file URL, only
   while the fill is one) inside the shape. `ScreenPicture` rebuilds the source screen
   from the same state the screen is told: `Slide` (or a `TransitionLayer` of slides when
   `moving`), `MediaPicture` for a still, a `VideoOutput` fed by a `FrameRelay` from the
   output's video sink, `AnnouncementLayer`, `PropsLayer` twice (props, messages), mask,
   or a `StageScene` for a stage screen. It registers with Main (`pictureMade`) to be
   told of announcements, which it cannot look up.
8. The operator's preview is one `ScreenPicture` with `inner: true`, `videoInterval:
   100`, `screenId: win.previewScreenId`.

Threads: everything above is on the app's (GUI) thread except text painting (two worker
threads, `PaintAhead`), video decoding (the player's), and each window's render thread.
Nothing here reads a file while the show runs: a still's file is read by Qt's
asynchronous image loader at the preview's size.

## 4. Why it is the way it is

- **2026-10-07, stage layouts added.** The plain view predates them and was kept as the
  default: a workspace with no `Configuration/Stage` must still give the band words.
- **2026-10-13, stage message** (maintainer's specification): a text box and a Show
  button in the stage controls; "Showing a stage message will make all textboxes
  (anywhere, but esp on stage layouts) display that text"; the flash "about 2 secs of
  flashing that fill color on/off". Found in ProPresenter's own layouts: a
  stage-message box with `should_flash` true, `flash_color` `#ff2d21`, a visibility rule
  "has text", and `hidden: true` in two of three. Hence R14.
- **2026-10-16, Screen Preview, and the standing goal.** The maintainer had held the
  feature back for fear of its cost, and set "acceptable performance on modest hardware"
  as a goal: each such feature is added one at a time with its cost measured. Measured
  on the 2017 two-core laptop, 1080p30 video under words, stage window 1280 x 720:
  - plain stage view: 10.5 to 11% of one core;
  - a full-rate Screen Preview of the output on the stage: 23 to 24%;
  - the same at 15 frames a second: 16.4%;
  - output never late (worst gap about 36 ms), longest stall of the app's thread 2 to
    3 ms.
  Every frame was chosen for a picture on a screen; a reduced rate remains the lever.
- **Why a picture is the screen drawn again, and not its pixels.** In Qt Quick each
  window has its own scene graph and render thread; one window cannot sample what
  another drew without a read-back through main memory, which cost more than drawing a
  slide again. So `ScreenPicture` re-draws from state, from cheap parts. **This reason is
  Qt's and does not hold on Metal or Direct3D 11** (sections 6 and 7): do not carry the
  design over.
- **One video decode, many views.** A second view of a playing video is never a second
  player: `FrameRelay` hands the decoder's frames on. Every relay fed from one sink gets
  each frame in the same turn of the app's thread (`FrameSource`), after two screens
  were once seen a frame apart.
- **A slide passed through a property cost 2 ms a click.** The preview's slide was once
  kept in a `property var` of the picture and read from there: the benchmark's slides of
  shapes took 2 ms longer per click in the preview alone. It is now asked for where it
  is drawn. (Qt's cost of converting a large map at each hop; the lesson that carries
  over is to hand big immutable slide values by reference, never copy or re-convert them
  per consumer.)
- **2026-10-21, one preview** instead of one of the output and one of the stage: the
  maintainer's asking, for the height it gives the show controls and so that any screen
  can be looked at. Benchmark after: slide to output 1.7 ms quicker at the median, video
  under a Screen Preview stage layout 21.6% -> 13.2% of a core, memory 5.5 MB less.
- **2026-10-23, pictures that move.** Scrolling text with the stage's Screen Preview:
  25.6% -> 33.7% of a core, the stage going from 0 to 60 frames a second, the output
  level. A transition in the picture: the output's first frame 1.9 ms later. When the
  operator's own preview also made transitions the output lost about 4 ms on slide
  changes of pictures and 1 to 5.5 ms on transitions' first frames, video worst wait
  +4.4 ms, memory +3 MB. The maintainer: "I am happy to accept extra 4-5ms of latency",
  with a switch, on by default. Hence the two settings of R48.
- **2026-10-24, "the stage is given only what it shows".** The stage window exists even
  while the stage is off, and was handed both slides' words at every click; the plain
  view fitted them by laying the words out at one size after another, 1 to 2 ms of the
  app's thread a click, whether the stage was off or the plain view was hidden behind a
  layout. Handing data only to what is visible took a click's own work over a playing
  video from 5.1 to 3.5 ms (stage off: 4.2 to 3.1). **Do not repeat: feeding hidden
  views.**
- **2026-10-31, the video hitch.** Fitting the plain view's words in the click held up
  a video frame that arrived meanwhile; the plain view now takes its words 60 ms later
  (R40). Painting a layout's large words in the stage's frame did the same; they are now
  painted on worker threads and not waited for.
- **2026-11-06, a ticking text and a video.** A timer's hundredths on a screen playing a
  video changed at moments of its own and its frames landed just before the video's,
  pushing the video's a refresh late (29 frames a second of the output's own, measured).
  On such a screen the text change waits for the video's next frame and is drawn in it
  (`StrokedText::replace` with `FrameClock::waitForVideoFrame`), at most a thirtieth of a
  second late.
- **Ticking text is repainted in part.** A hundredths timer redrawn whole, large, thirty
  times a second took over a quarter of a core. The replacement is laid out glyph by
  glyph and only the glyphs that changed are cleared, drawn and uploaded: the last digit
  or two.
- **2026-11-08, stage preview "all live"** (R46): the transition's first frame in the
  operator's stage preview +0.7 ms, accepted. Same day, pictures in pictures: a stage
  screen made of three Screen Previews showed one of them, itself a stage screen with a
  picture of the output and of the next slide, with those missing; "pictures stop at
  one level" was replaced by the chain rule of R28.
- **An NDI stage screen went black after off and on** (2026-10-16): the render target
  was deleted and a new one given the same texture name, so the scene kept drawing into
  the deleted one. Fixed by resetting the target first. The lesson that carries over:
  when a render target is recreated, nothing may keep the old handle.
- **Do not repeat:** a `Loader` or equivalent standing by in every shape for the few
  that have a Screen Preview (every element of every thumbnail pays); a per-second timer
  running with no clock on show; drawing Screen Previews in thumbnails.

## 5. What is Qt's or Linux's and does not carry over

- **Per-window scene graphs**: the whole reason `ScreenPicture` re-draws a screen. Gone.
- **Bindings that read a counter to be re-run** (`Show.revision >= 0 ? ... : ""`): Qt
  Quick's dependency tracking. Natively: explicit subscriptions, or a per-frame "has
  this link's value changed" check on the render side.
- **"It asked, so someone is watching"**: replace with counted observers.
- **`Qt.createComponent` by URL** to dodge QML's refusal of a self-containing type; a
  property that could not be named `onScreen`; `Qt.callLater` outliving its object.
  None exist natively. The recursion itself (slide -> element -> picture of a screen ->
  slide) is real and still needs R28's guard.
- **`QVariantMap` slides** crossing from C++ to QML key by key: the cause of several
  costs here. Use typed, immutable values.
- **`QQuickPaintedItem` text** and its texture upload; the two paint-ahead threads.
  The job (rasterise text off the frame's thread, upload only what changed) remains.
- **`Text.Fit`** for the plain view: the job is "largest size that fits, searched off
  the thread that draws".
- **`QVideoSink` and `FrameRelay`**: the job is one decoder, many consumers of its
  texture.
- **QLocale** for the clock's words: on Apple the original formatter is available.
- Nothing here touches PipeWire, ALSA, Fontconfig, X11/Wayland, VA-API or D-Bus
  directly. (Keeping the display awake while the stage is on is `Awake`, Part 09.)

## 6. Building it again: Apple

**The file.** SwiftProtobuf generates `RVData_Stage.Document` and `RVData_Stage.Layout`
(the protos set `swift_prefix = "RVData_"`); unknown fields are kept in `unknownFields`
and re-serialised (known). Read, mutate the one layout, `serializedData()`, write to a
temporary file in the same folder and swap it in (`FileManager.replaceItemAt`). In the
sandbox the workspace folder is reached through a security-scoped bookmark; hold the
scope open for the session.

**Model.** A layout is `(id, name, slide)` with the slide in the same value type as any
slide (Part 03). Give the renderer one protocol for live values, in the core package:

```swift
protocol LiveValues {            // one implementation: the show
    func text(for link: Link) -> LinkText        // .plain(String) or .rich(AttributedText)
    func colour(for link: Link) -> Colour?
    func isMet(_ condition: VisibilityCondition) -> Bool
    var stageFlashOn: Bool { get }
}
```
Port `slideText`, `chordLines`, `linkTransformed`, the visibility arithmetic of R13 and
the flash timeline of R18 as pure functions with unit tests; they have no platform in
them.

**Ticks.** No polling. The show bumps a generation on slide change; a clock source fires
on the second only while at least one visible element holds a clock link (count
observers); the timers' 10 Hz look and the 30 Hz hundredths beat likewise. On a screen
that is being driven by a display link (`CADisplayLink`, or `CAMetalDisplayLink` on
macOS 14 / iOS 17 and later: to check which the output layer of Part 09 settles on), a
hundredths text is simply re-evaluated in the frames that are drawn anyway; the display
link is paused when nothing on the screen changes.

**Text that ticks.** Rasterise the box's text into its own small texture, off the render
thread, with Core Text. For a timer's digits prefer a per-style glyph atlas drawn as
quads, so a change is vertex data and no rasterising at all (to check that it is worth
it: on an M1 a full re-raster of one line 30 times a second is likely already
negligible; on an older iPad measure).

**Previews: do not port `ScreenPicture`'s method.** All screens are rendered in one
process on one `MTLDevice`, and a texture rendered for one view can be sampled in
another view's pass (known). So:

1. Each screen renders its scene **once** into an offscreen `MTLTexture` (its composite),
   then presents by blitting that to its drawable. (Part 09 needs this texture anyway for
   NDI, DeckLink and capture.)
2. A Screen Preview fill is a textured quad that samples the source screen's composite.
   Generate mipmaps on the composite (`MTLBlitCommandEncoder.generateMipmaps`) or keep a
   downscaled copy, and sample trilinear: plain bilinear from 1080p or 4K down to a
   300-point box shimmers on text.
3. The operator's preview is a small `CAMetalLayer` (an `MTKView` is fine) in the
   operator window that draws the same composite. An alternative with no pass of the
   app's at all: back the composite with an `IOSurface` and set it as the preview
   `CALayer`'s `contents`, letting the window server scale it (to check: how the layer is
   told the surface changed).
4. A screen that is **not being rendered** (output "nothing", or switched off) but is
   wanted by a preview is rendered on demand, at the preview's pixel size, by the same
   scene renderer. R50 depends on this. So the scene renderer must take any target size.
5. Draw order per frame: sources before consumers (audience screens, then stage screens
   that picture them, then the operator's preview). A screen that pictures itself reads
   its **previous** frame's composite (keep two and swap); never read and write one
   texture in a pass. That gives the mirror-in-a-mirror look, each level a frame older,
   unlike R28's "once, and stop". R28 is a guess; either settle it with the maintainer
   or cap the depth by drawing the inner self-picture as black. Say which was done.
6. A preview is redrawn only when its source's composite changed. Cap the operator
   preview's rate (the Linux choice is 10 a second for video) behind the two settings of
   R48 until measured: on an M1 the cap may be pointless, but each update still makes the
   window server composite the operator window.

**What must not be done:** a second full render of a scene at full size for the sake of
a preview; a second decoder for a video in a preview; a preview that keeps a display
link running while its source is still; text laid out or rasterised on the render
thread in the frame that first shows it; data pushed to a stage screen that is switched
off.

**Slide Image.** The thumbnail pipeline of Part 03 at the shape's pixel size, cached by
slide identity and revision; redraw only when the live or next slide changes.

**Chords.** Core Text per line; `CTLineGetOffsetForStringIndex` places a chord over its
character (known). The maintainer's standalone chord editor (`greyshirtguy/
Pro7ChordEditor`, MIT, a SwiftUI Mac app with its own spec pages) already has this in
Swift: read it before writing it again (Part 14).

**The clock.** ProPresenter's five styles are `DateFormatter.Style` (`.none`, `.short`,
`.medium`, `.long`, `.full`) for `dateStyle` and `timeStyle`: use `DateFormatter`
directly and the Linux app's own approximations are not needed. The 24 hour flag and
what joins a date to a time still follow `src/clocktext.h` and its unit test.

**Stage window (Mac).** A borderless `NSWindow` on the chosen `NSScreen`, as an audience
screen's (Part 09). In the sandbox nothing changes for this part beyond the file access
above.

### On the iPad

- Keeps: reading `Configuration/Stage`; choosing a layout per stage screen (stored in
  the app's own defaults per workspace, no file written); every drawn link; the stage
  message box and button; the plain view; Screen Previews and Slide Images (they are the
  renderer's, not a feature to add).
- Leaves out: adding, copying, renaming, removing and editing layouts (no editor beyond
  Quick Edit). So `Configuration/Stage` is never written on the iPad in the first form.
- Where the stage is seen. The one external display is the audience's. Offer two things:
  (a) the preview picker exactly as R44, so the operator can put a stage screen in the
  iPad's own preview, with a way to make that preview full screen (a singer holding the
  iPad, or a second iPad running the app as a stage monitor is a later idea, not the
  first form); (b) a stage screen's output set to **NDI**, rendered offscreen at the
  size and rate set for it into a `CVPixelBuffer`-backed texture so the sender gets its
  bytes without a read-back stall (to check with Part 09's NDI sender). A stage screen
  with no output and not in the preview is not rendered at all.
- Memory: an offscreen stage composite at 1080p is about 8 MB; do not keep composites
  for screens nothing is looking at.
- Files in iCloud or another file provider: read `Configuration/Stage` through
  `NSFileCoordinator` at workspace open, never during the show.

## 7. Building it again: Windows

**The file.** `Google.Protobuf` generates `Pro.SerializationInterop.RVProtoData.Stage`
with nested `Types.Document` and `Types.Layout` (the protos set that C# namespace).
Unknown fields are preserved on parse and written back (known for current
Google.Protobuf). Write to a temporary file beside the target and `File.Replace`.

**Model and rules.** As for Apple: an `ILiveValues` interface in the core library; the
pure functions ported with xUnit tests from the same vectors.

**Previews.** One `ID3D11Device` for every screen. Each screen renders once into an
offscreen `ID3D11Texture2D` created with both `RENDER_TARGET` and `SHADER_RESOURCE` (and
`GENERATE_MIPS` if mips are used), then copies to its swap chain's back buffer and
presents. Then:

- a Screen Preview fill samples the source's shader resource view in the consumer's
  pass;
- the operator's preview is a `SwapChainPanel` in the WinUI 3 window with a small swap
  chain made on the same device (`CreateSwapChainForComposition`, then
  `ISwapChainPanelNative.SetSwapChain` on the UI thread), into which a quad sampling the
  source is drawn and presented from the render thread. A composition surface is the
  alternative (to check what the Windows App SDK offers for binding a swap chain to a
  visual); `SwapChainPanel` is the documented road;
- render on demand, ordering, the self-picture and "redraw only when the source
  changed" are exactly as section 6, points 4 to 6. D3D11 refuses a texture bound as
  both target and input, so the two-composite swap for a self-picture is required, not
  optional.

The immediate context is single-threaded: one render thread owns it and draws every
screen and the preview. On the NUC's Iris graphics, measure the preview's extra present
before leaving its rate uncapped.

**Text.** DirectWrite layout, Direct2D drawing into a bitmap that wraps the DXGI surface
of a D3D11 texture on the same device (`D3D11_CREATE_DEVICE_BGRA_SUPPORT`): one small
texture per box, re-drawn only when its words change. For hundredths, a glyph atlas or
simply the small re-draw; measure on the NUC. Do the "largest size that fits" search for
the plain view and for scale-to-fit boxes on a worker, not on the render or UI thread.

**Ticks.** Do not use `DispatcherQueueTimer` for what is drawn (it is the UI thread's
and jitters). Evaluate live links on the render thread per frame that is drawn anyway,
and wake the screen's frame loop from a `System.Threading.Timer` only while a clock or a
running timer is on show.

**The clock.** .NET has short and long date and time patterns per culture, not five
styles. Port `clocktext`'s own mapping and hold it to `tst_clocktext`'s cases; note in
the code that Medium and Full are approximations of Apple's formatter.

**Stage tab UI.** Plain WinUI 3: an `ItemsRepeater` of rows with a `ComboBox` and a
button, a `TextBox` and a button for the message. Nothing here is hot.

**Stage window.** As an audience screen's (Part 09 decides between a WinUI window and a
bare HWND with `CreateSwapChainForHwnd`); the stage adds nothing of its own.

## 8. Tests that hold it

Unit tests (`tests/unit/`), all plain rules that port nearly line for line:

- `tst_showstate.cpp`: `theStageIsToldSomethingUntilItIsToldNoMore` (R16);
  `aStageActionGivesTheStageItsLayout`, `aStageActionGivesEachStageScreenItsOwnLayout`,
  `anActionMadeWhereTheScreensAreOthersGoesToTheFirstStageScreen`,
  `whichOfAStageActionsScreensIsThisApps`,
  `aNewStageActionNamesEveryScreenAndAChangedOneKeepsTheOthers`,
  `aStageActionCanGiveSeveralScreensLayoutsAtOnce` (R35, with Part 05).
- `tst_screenfile.cpp`: `theScreensOfAFileProPresenterWroteAreReadWithTheirSizesAndLayouts`
  (the mapping is read), `aScreenThatIsRemovedTakesItsLayoutAndItsPlaceInTheLooksWithIt`
  (R38), `aWorkspaceWithNoFileHasAnAudienceScreenAndAStageScreen`.
- `tst_clocktext.cpp`, the timers' tests and `tst_colortriggers.cpp` (Part 05) hold what
  clock and timer boxes say.
- `tst_httpapi*.cpp` hold the stage routes' shapes (Part 16).
- There is **no unit test** of `StageLayouts` itself (add, duplicate, free names), of
  `Show::slideText` / `chordLines`, of `toSlideMap`'s visibility arithmetic, or of the
  flash timeline: they are held only by the scripted tests. A port should write these
  first; they are small and pure.

Scripted tests (`tests/ui/t/`, need the private fixtures):

- `stage.qml` (64 checks in its source): ProPresenter's own layouts read, each a slide with elements;
  the stage starts on the plain view and the plain view is lit; the tab's drop-down and
  Edit; choosing a layout; a box of the live words and one of the next's, by element
  name, plain words whatever the slide does to them; a clock box shows the time and not
  its sample; a video countdown at "00:00" with no video; a timer box, and a box that
  shows only while the timer runs appearing and going; words following the show; no live
  words when cleared; both files unchanged by all of that (hashes); `+` makes a layout,
  gives it to the stage, opens the editor; yellow marks and captions on linked boxes;
  relinking a box in the inspector (next slide, a timer, back), each an undo step, and
  what is on disk; rename, duplicate, remove (asks first), the editor's own `+`.
- `screenpreview.qml` (about 46 checks in a run; the video and NDI ones only where those are there): ProPresenter's Screen Previews read as fills that are
  on, by screen id and name; the stage draws a picture per preview; black with nothing
  live; red when the output is red, on the stage and in the operator's preview (looked
  at as pixels); the live slide in the picture; a transition mixing in the picture and
  logged; scrolling moving in it; the same in the operator's preview of the stage, and
  cuts with each setting off; a video frame for frame; a screen picturing itself (once,
  others inside); the editor's Fill menu, screen choice, canvas mark, no picture drawn in
  the editor or a thumbnail, the file byte for byte after a change of mind; an ellipse
  cuts its picture; a stage screen over NDI before and after the Stage button.
- `slideimage.qml` (about 24 checks): the link read as a fill; black, not the blue stand-in,
  with nothing live; the next slide's picture following the show; the operator's stage
  preview drawn with effects; the editor's menu and mark; Current Slide chosen and
  written; byte for byte after changes of mind; the nested case of R28.
- `messages.qml` (the stage message part), `chords.qml` (chords on a stage layout),
  `notes.qml` (notes boxes), `timers.qml`, `triggers.qml`, `markers.qml`,
  `chrome.qml` (the right pane's layout and the picker), `cleargroups.qml`.

Self-test pictures: the operator window's pictures include the preview. Benchmark lines:
"stage preview" slide changes (Words, Shapes, Pictures), "stage preview: transition",
"stage preview, in this window's preview too: transition", scrolling text and video with
the plain view and with the Screen Preview (frames a second per window, decoder rate,
worst output gap, processor, longest stall of the app's thread), and
`SP_BENCHMARK_STAGE=plain|text` variants.

What a port should test first, as shared vectors (JSON in, JSON out, made from made-up
content):

1. `slideText`: a slide map with several elements -> Words, Notes, ElementNamed (name in
   another case; no such element -> ""), each transform.
2. `chordLines`: words and chords -> lines with per-line chord offsets, the trimming,
   a chords-only slide, a transform dropping chords.
3. Visibility: conditions with all, any, none; hidden with and without a stage-message
   rule; unknown conditions counting as met.
4. `freeName`, add (the two boxes' exact numbers), duplicate's place.
5. The flash: the on/off state at 0, 249, 250, 500, 1750, 2000 ms; re-show; hide.
6. Restoring layouts (R37): the four cases and the missing-layout case.
7. Nesting (R28): chains of length 0, 1, 2 and a target already in the chain.
8. Round trip: a `Configuration/Stage` with unknown fields and undrawn links, renamed and
   written, differs only in the name.

And one drawn test per platform: a stage layout with a Screen Preview of a red output is
red in the stage's composite and in the operator's preview, with the scene renderer's
draw count for the source screen unchanged by the preview being there.

## 9. Open questions and guesses

- **What "next" is at the end of a presentation** in a playlist: here nothing (R11).
  Whether ProPresenter shows the first slide of the next item is not known. Ask the
  maintainer or watch a real ProPresenter.
- **`video_countdown_source`** (presentation or announcement) is not read: the countdown
  is always of the media layer's video. A layout that asks for the announcement's video
  counts the wrong one. A gap, not a decision.
- **Which layout a screen has is not written back** to `stage_layout_mappings` (R36),
  though ProPresenter has a file for it. AGENTS.md's rule is that what ProPresenter has
  a file for is kept in that file. The current behaviour dates from when the app did not
  read that file; nobody has decided it should stay. Raise it before copying it.
- Unconfirmed guesses: R10 (notes keep their sizes), R14 (accepted), R18's beat, R19's
  one line and Enter (accepted), R21 (slide pictures: no theme, own cue's media, black
  when none), R25 (fitted on black), R27 (which changes are cuts), R28 (pictures in
  pictures; ProPresenter "may well show the picture inside itself more than once"), R29
  (the quarter-height threshold for shadows), the video countdown at nothing with no
  video, a marker's time counting up after it has passed.
- Links kept and not drawn (the last row of the table): each is a feature not built.
  `docs/todo.md` has the app's own list. `chord_chart` and `chord_pro_chart` in
  particular are not the chords this app draws (R32).
- ProPresenter's stage editor adds a Screen Preview and the slide pictures with its own
  `+`; here a shape is added and its fill chosen. A difference of controls, known to the
  maintainer.
- For the ports: whether the operator preview needs a rate cap at all on Metal and on
  the NUC's Iris graphics, and whether the two "moving" settings survive, is to be
  measured, not assumed.
- Untrue in the repository, found while reading: the comment in `src/proconvert.h` that
  lists the values of `linkKind` (twice: "none", "element", "timer", "slideText",
  "clock", "videoCountdown", "stageMessage", "other") leaves out `copyright`, `marker`,
  `timecode` and `timecodeStatus`, which the code reads and writes. And
  `otherLinkLabel` in `src/proconvert.cpp` still has cases for kinds that are handled
  before it is reached (clock, stage message, video countdown, slide image, CCLI,
  playback marker text, timecode): dead, harmless.
