# Part 13: Editing: the slide editor, Quick Edit, reflow, arrangements, groups, themes and disabled slides

Everything that changes a presentation (and the other files of a workspace that are made of
slides: props, stage layouts, themes, masks, the copyright template) on the operator's word.
The operator sees an editor laid over the window (slides at the left, the slide in the
middle, properties at the right), a small Quick Edit box over one thumbnail for a typo, a
reflow table for moving words between slides, an arrangement bar over the slide grid, and
rows in a slide's right-click menu (Group, Label, Theme, Disable Slide, Disable On...). The
audience sees none of it: an edit never shows a slide, and a slide that is live stays as it
is on the screens until it is next shown.

Text formatting is Part 02, the chord editors Part 14, builds and transitions Part 06, the
Media Inspector Part 07, the file reader and `ProDocument` Part 01. This page names where
it hands over.

## 1. What it does: the rules

### 1.1 How an edit reaches the file (the heart of the part)

- **R1 [Own]** The file is held parsed and otherwise untouched (`PresentationEditor`,
  `src/presentationeditor.h`). A change is a function that alters fields of the parsed
  message in place; the whole message is then serialised and written. Nothing is ever
  rebuilt from the app's own model. Every field the app does not know rides along in the
  parsed message's unknown fields.
- **R2 [Own]** A change is saved to the file at once. There is no Save button and no dirty
  document. The write replaces the file in one step (a temporary file renamed over it:
  `proconvert::writePresentation`, Part 01), so a failure part way leaves the original.
- **R3 [Own]** The order of a change, exactly (`PresentationEditor::change` then
  `commit`):
  1. if a preview is under way (R8), commit it first as its own step;
  2. serialise the **unit** the slide is in (R5) as `before`;
  3. apply the change to the slide; if it reports an error, parse `before` back into the
     unit and return the error (nothing changed);
  4. serialise the unit as `after`; if `after == before`, refresh the row and return with
     no write and no undo step;
  5. keep a copy of the file if this is the sitting's first change (R10);
  6. write the file; on failure parse `before` back and return the error;
  7. push `{row, before, after, joined}` on the undo list (limit **200** steps, the oldest
     dropped), clear the redo list, clear any take-back of a revert (R12);
  8. describe the row's slide afresh for whatever draws it, and signal.
- **R4 [Own]** Undo and redo (`restore`) put the unit back as its serialised bytes
  (`before` going back, `after` going forwards), write the file, and move the step to the
  other list. If the write fails the unit is put back and the step stays. A step marked
  `joined` is undone and redone together with the step before it (a chord dragged from one
  slide to another is two changes and one undo).
- **R5 [Own]** What a "unit" is, by what is open (`unitAt`, `slideIn`):

  | Open on | File | Row is | Unit kept for undo | Where the slide is |
  |---|---|---|---|---|
  | presentation | a `.pro` | each cue that shows a slide | the `Cue` | first enabled action with `slide.presentation`, its `base_slide` |
  | props | the props file | each prop cue | the `Cue` | action with `slide.prop`, its `base_slide` |
  | stage | the stage layouts file | each layout | the `Stage.Layout` | `layout.slide` |
  | theme | `Themes/<place>/Theme` | each theme slide | the `Template.Slide` | `base_slide` |
  | masks | the workspace's set-up file | each mask | the `ProMask` | `base_slide` |
  | copyright | `Configuration/CCLI` | one row | the template | `template.base_slide` |

  Three more kinds of step: `kKeys` (-1), the presentation's two keys (Part 14); `kWhole`
  (-2), the **whole presentation** before and after, for a change to which slides there
  are (reflow split and join, Apply This Text Style to All); and the ordinary per-row one.
- **R6 [Own]** Rows of a presentation are in **Master** order: group by group as
  `cue_groups` lists them, each group's `cue_identifiers` in turn, then any cue no group
  has; a cue is listed once (`placeRows`). A disabled cue IS listed (marked `disabled`).
  Arrangements never change this list; they only reorder and repeat it for showing.
- **R7 [Own]** Masks and the copyright template are parts of files other code writes
  while the editor is up. So a save **reads the file as it then is**, puts only the masks
  (or the template) into it, and writes it back (`PresentationEditor::write`). The editor
  never writes its stale copy of the rest of that file.
- **R8 [Own]** Dragging (an element, a slider, a colour) uses a **preview**:
  `previewProperties` / `previewFormat` change the parsed slide and redraw, without
  writing or leaving an undo step; any number may follow; `commitPreview` then does R3
  steps 4 to 8 against the unit as it was before the first preview, and `cancelPreview`
  parses that back. A preview on another row, or any real change, commits the one under
  way first. While a preview runs the editor publishes `previewElements` (ids of the
  elements it has touched) so the canvas can hand every OTHER element out as the object
  it already was (see section 4).
- **R9 [Own]** A change of mind leaves the file byte for byte as it was. Three places hold
  to this, each by remembering, in memory and only while the file is open here, what it
  made:
  - notes typed on a slide that had none and emptied again: the notes message is cleared
    (`setNotes`, `m_notesMade`); notes set to what they already are write nothing;
  - chords put on a blank slide and taken off again: the stand-in text, or the text box
    that was added for it, is unmade (`setChordsAlone`, `m_madeForChords`, Part 14);
  - step 4 of R3: a change that leaves the unit's bytes equal writes nothing.
  The maintainer's rule (2026-10-10): add to a file only when it is needed, unmake it if
  the user changes their mind in the same sitting, and do not track it past the sitting.
- **R10 [Own]** Before a sitting's first change the file is copied to the app's data
  folder: `<app data>/Edit Backups/<workspace folder name>/<path of the file's folder from
  the workspace>/<base name> yyyy-MM-dd HH.mm.ss<.ext>`. The **20** newest per file are
  kept (names sort by time). Changes made outside the editor that are "for good" (a theme
  applied, Paste Text Style while showing, the Text button, Quick Edit through the same
  editor) keep a copy the same way first (`workspace::keepCopy`, named `... before
  <what>`). A copy that cannot be made stops nothing.
- **R11 [Own]** The file's bytes as first read in the sitting are kept (`m_asOpened`),
  with the same file as the app would write it (`m_asOpenedWritten`). `canRevert` is
  "the presentation serialised now differs from `m_asOpenedWritten`". Reopening the same
  path while it is open (how a slide added by the window comes to be shown) is the same
  sitting and keeps both.
- **R12 [Own]** Revert (`revertToOpened`, a presentation only): the file as it is now is
  kept twice (in memory, and as a dated copy in Edit Backups), then the **original bytes
  are written back exactly** (not a re-serialisation), and the presentation is read
  afresh with nothing to undo. `takeBackRevert` writes the kept bytes back, until the
  next change or the close.
- **R13 [Own]** Adding, pasting and deleting a **slide** is not the editor's: the operator
  window does it through `ProDocument` (`insertBlankCue`, `pasteCue`, `removeCue`), which
  writes the file, and the editor opens the file again. None of the three can be undone
  with Undo, and each empties the undo list. Deleting asks first. (Reflow's split and
  join, R40 on, are the exception: they are undoable `kWhole` steps.)
- **R14 [Own]** What is live is not touched by an edit. The output draws from the show's
  own copy of the slide as it was triggered; the window reads the presentation again when
  the editor or Quick Edit closes (`reloadEdited` in `Main.qml`), and a slide shows as
  edited the next time it is shown. If the presentation is live, the show stays on the
  slide it is on.

### 1.2 The slide editor

- **R15 [Pro]** Layout as ProPresenter has it: slides down the left with the picked
  slide's elements listed under them (front one first), the slide in the middle, the
  picked element's properties at the right in tabs **Shape**, **Text**, **Build** (a
  presentation's and a theme's slides; with nothing picked the slide's own transition),
  and for a presentation **Copyright**. Entered by Edit (the pencil), Ctrl+E, or Edit in
  a presentation's or slide's menu; left by Show, Ctrl+S or Edit again.
- **R16 [Pro, from the file]** A text box, a shape and a media element are one kind of
  thing (`Slide.Element`), differing only in what they start with. Any can be given words
  (double click) and any fill.
- **R17 [Own]** Adding (`addText`, `addShape`, `addMedia`), each appended (so in front):
  a text box in the middle of the slide with a name no other element has, its text in the
  format of the element named as `like`, or failing that of the slide's first element
  with text; a shape `rectangle`, `roundedRectangle`, `ellipse` or `arrow` filled with a
  plain colour (**black on a mask**: a GUESS at ProPresenter); a picture or video element
  the shape of the picture (a file is referred to where it is, never copied).
- **R18 [Own]** Duplicate: a copy with a new uuid, a unique name, moved **30 units right
  and 30 down**, with its `build_in`, `build_out` and `childBuilds` cleared (builds belong
  to the element they were made for). Remove: the element is deleted and its id taken out
  of `element_build_order`.
- **R19 [Pro for the idea, Own for the look]** Order. The file has elements back first
  (later drawn over earlier); the list shows front first. A row dragged in the list lands
  in a gap ("landing": the list row it goes before, or `count` for under the last). The
  one rule (`src/elementorder.cpp`):

  ```
  placed(count, from, landing):           // from = index in file order, 0 the back
      if count < 1 or from out of range or landing < 0 or landing > count: return -1
      row    = count - 1 - from           // its row in the list now
      target = landing > row ? landing - 1 : landing
      if target == row: return -1         // nothing to do, no undo step
      return count - 1 - target           // new index in file order
  ```

  The move itself is neighbour swaps in the repeated field. Bring to Front / Forward /
  Send Backward / to Back in the menu use the same `move`. Let go off to one side of the
  list (pointer outside its width) moves nothing. Held within 24 units of the list's top
  or bottom the list scrolls, up to 420 units a second.
- **R20 [Own, after ProPresenter]** Picking, moving, resizing: click an element on the
  slide or in the list; drag to move, drag a handle to resize; both snap to the slide's
  edges and middle and to the other elements' edges and middles and show the line
  snapped to. The eye and the padlock in the list set `hidden` and `locked`; a double
  click there renames (renaming an element also renames it wherever another element of
  the slide refers to it by name).
- **R21 [Pro with the Command key; Ctrl here]** Rotation: about the element's middle,
  degrees clockwise, by the Rotation field or by dragging a corner handle with Ctrl held
  from the start of the drag. Dragged, it settles on upright and the quarter turns when
  near one; with Shift it goes by 15 degrees. The frame and handles turn with the
  element, and a turned element is resized along its own sides. Ctrl pressed once a
  corner drag is under way means "resize without snapping" instead.
- **R22 [Own]** A rounded rectangle has one more handle, round, on its top edge, dragged
  to change `roundness` (corner radius as a share of the shorter side).
- **R23 [Own]** Text is edited where it stands (double click), drawn as it will be shown.
  A format applies to the selection, or to all the text when nothing is selected. Paste
  is always paste-and-match-style (Ctrl+V and Ctrl+Shift+V alike): only the words come
  in, in the format where they go, each new line a paragraph like the caret's.
- **R24 [Own]** Every property the inspector can set goes through one function,
  `proconvert::applyChanges(slide, elementId, changes)`, whose keys are the element map's
  keys (Part 01/03 for the map). The full list of what can be changed:
  - geometry and state: `x, y, width, height, rotation, opacity, name, locked, hidden`;
  - fill: `fillOn, fillColor` (also makes the fill a plain colour), `fillLinesOnly` and
    the line-mask offsets, `fillKind` (`color, gradient, screen, slideImage, blur,
    invert`), `fillBlurAmount` (shared by every blur on the slide, as ProPresenter shares
    it), `fillBlurSaturation, fillGradientFrom, fillGradientTo, fillGradientAngle,
    fillMediaPath, fillMediaScale, fillMediaSettings, fillScreenId, fillScreenName,
    fillSlideNext`. Making a fill a Screen Preview or a slide's picture ADDS a link on
    the element and leaves the file's own fill as the stand-in ProPresenter has; making
    it anything else takes the link away;
  - shape: `roundness, featherOn, featherRadius`;
  - stroke: `strokeOn, strokeColor, strokeWidth`;
  - shadow and text shadow: `...Enabled, ...Color, ...Angle, ...Offset, ...Radius,
    ...SolidColor, ...Opacity`;
  - text box: `verticalAlignment, textScale, marginLeft/Top/Right/Bottom`;
  - chords on a linked box: `chordsOn, chordNotation, chordColor`;
  - linked text: `linkKind` (`none, element, timer, slideText, clock, videoCountdown,
    stageMessage`, and the later kinds the feature page lists: timecode, playback marker,
    copyright) and each kind's own keys;
  - visibility: `visibilityRules, visibilityCriterion` (0 all, 1 any, 2 none),
    `visibilityConditions` (conditions of kinds the app does not track are kept, by
    index).
- **R25 [Own]** The slide's label (a presentation only) is typed under the slide in the
  left list or by Rename: the words change, the label's colour is kept, no words takes
  the words away; an undoable step (`setLabel`, through `labelfile`). Props, layouts,
  theme slides and masks are renamed by whatever keeps them, and the editor reopens.
- **R26 [Pro for where they are kept; GUESS for the keys]** Notes (a presentation only):
  a pane under the slide; plain rich text; Ctrl+B/I/U; a right click gives font, size,
  colour; saved a moment after typing stops and when the pane is left; start as Helvetica
  Neue 24 pt white. Kept in `PresentationSlide.notes` as RTF plus attributes.
- **R27 [Own]** Copy Text Style / Paste Text Style / Apply This Text Style to All: the
  copied slide is taken as a theme would be, for its text boxes alone (R55,
  `themefile::dressText`). In the editor Paste is one undoable step and Apply to All one
  `kWhole` step; while showing each is for good with a copy kept first.

### 1.3 Quick Edit

The one editor the iPad's first form has. See section 6 for what a port needs for it alone.

- **R28 [Pro for the idea; GUESS for the look]** Quick Edit in a slide's right-click menu
  puts the slide up on its own over its thumbnail, about **twice the thumbnail's size**
  (ProPresenter's is the thumbnail's size; the maintainer asked for twice, 2026-10-19),
  with a 1 px border and a slim title line with a close mark. Nothing behind is dimmed.
- **R29 [Own]** The slide is drawn by the editor's canvas in a text-only mode
  (`EditorCanvas.textOnly`): the same drawing as the output, with a text box being typed
  in where it stands. The first text box is typed in to begin with. A click on a text box
  types in it at the click. Tab goes to the next text box, Shift+Tab back.
- **R30 [Own]** Nothing can be moved, sized, formatted, added or removed there; the keys
  that would do so do nothing. Words keep the formatting they had (typed characters take
  the format of where they are typed, as in the editor).
- **R31 [Own]** A text box that is locked, or linked to something else (a timer, the live
  slide, another element), cannot be typed in.
- **R32 [Own]** What is typed is saved through the same `PresentationEditor` as the
  editor's (`setText`, so R1 to R10 hold: the file's other fields untouched, the copy
  kept first, chords carried to the new words by `proconvert::writeText`). Ctrl+Z undoes
  typing. Esc, the close mark or a click outside put it away, **keeping** what was typed.
- **R33 [Own]** Nothing goes to the output (R14).

### 1.4 Reflow

- **R34 [Pro for the idea]** A presentation's words as a table, a row to a slide, in
  Master order; split a slide at the caret, join a slide to the one before. Reached by
  the Reflow toolbar button or Ctrl+R; presentations only (the maintainer: not wanted for
  props, layouts or themes).
- **R35 [Own; the maintainer said plain is wanted]** The table is in one plain readable
  face; fonts are not shown or set there (ProPresenter shows and sets them).
- **R36 [GUESS, confirmed by the maintainer]** A row stands for the slide's first text
  box with words of its own (not linked, and words that are more than a stray space), or
  failing that the first unlinked text box with nothing in it. A slide with none is a row
  that says so and takes no typing, split or join (`reflowBox`). Other text boxes of the
  slide go with the slide as they are.
- **R37 [Own]** Places are counted in characters through the whole text, a paragraph break
  one, a line break within a paragraph one (as `RichText` counts).
- **R38 [GUESS, confirmed]** Split point (`reflow::splitAt`): from the caret, the left end
  moves back over gap characters and the right start moves forward over them, so the
  spaces and line breaks the caret is among go to neither slide. A gap character is
  space, tab, `\n`, U+2028, U+2029 and nothing else (not the wide and zero-width spaces a
  line of chords alone is made of).
- **R39 [Own]** `cut(text, from, to)` keeps runs and paragraphs as set. A paragraph has a
  part in the cut if any of its characters are in the stretch or the break before or
  after it is. A cut with no words still carries one empty run set as the character at
  `from` was, so words typed later look right.
- **R40 [GUESS, confirmed; "as ProPresenter does as far as they know"]** Split
  (`reflowSplit`, Ctrl+Enter or Insert Slide Break): a new cue straight after the slide's
  cue, in the cue list and in the same group's `cue_identifiers` (once, wherever the
  group comes up). The new cue holds only a copy of the action that shows the slide,
  enabled, with its **label and notes cleared**, and none of the cue's other actions
  (media, timers, macros), hot key or completion. Every id in the copy (cue, action,
  slide, each element) is replaced by a fresh uuid **wherever it occurs in the copy's
  bytes**, so that what one element says of another points at the copy's own. The first
  slide keeps the words before the split, the second gets the words after, each with the
  chords that were over them.
- **R41 [Own]** Chords at a split: one before `leftEnd` stays (same place); one at or
  after `rightStart` moves by `-rightStart`; one that stood among the dropped gap goes to
  place 0 of the second slide, only if no chord is there already (`chordsLeft`,
  `chordsRight`).
- **R42 [GUESS, confirmed]** Join (`reflowJoin`; Backspace at the very start of a row's
  words joins it to the one before, Delete at the very end joins the next to it): the
  second's words go after the first's as new paragraphs (a new line), unless one of the
  two has no words, when the other is taken alone. Chords of the second move by
  `firstLength + (both have words ? 1 : 0)`. The second cue is deleted from the cues and
  from every group; a group left empty is kept (arrangements name their groups).
  Whatever else the joined slide had goes with it and comes back with undo.
- **R43 [GUESS, confirmed]** Typing (`reflow::retyped`): the longest common prefix and
  then the longest common suffix of old and new words keep their look; what is between is
  new paragraphs split at `\n`, each set as the character before the change was (at the
  very start, as the character it was typed before). Saved **700 ms** after typing stops
  or when the caret leaves the row; one step per save.
- **R44 [Own]** Text fills survive cut and join: a run's fill is a number into the text's
  list of fills; joining adopts the second text's fills into the first's list and
  renumbers (`adopted` in `src/reflow.cpp`).
- **R45 [Own]** Up and Down go from a row's first and last line to the neighbouring row,
  Tab to the next; a click on a slide at the right puts the caret in its row; a slider
  sets the slides' size (120 to 480 wide); Ctrl+Z / redo step through splits, joins and
  typing.

### 1.5 Groups

- **R46 [Pro, as the maintainer describes it from use]** Choosing a group in a slide's
  menu sets the group of that slide and of the slides after it in its group
  (`groupedit::setGroupFrom`): on the first slide of a group, the group itself is dressed
  as the chosen one (same uuid, same place in every arrangement); on a later slide the
  group is split there, and the slide and those after it become a new group straight
  after the old one.
- **R47 [Pro, seen in 98 groups of 98 presentations]** How a chosen group is written
  (`dress`): `name`; `color` red/green/blue from "#rrggbb" with alpha 1, or the colour
  cleared where the choice has none; `application_group_identifier` = the id in the
  workspace's list (cleared if not from the list); `application_group_name` cleared; a
  new group also gets its own uuid and an empty `hotkey` message. The group's own uuid
  and hot key are never touched by a re-dress.
- **R48 [GUESS]** A slide already in a group of the chosen name (trimmed, exact case) is
  left alone and nothing is written.
- **R49 [GUESS]** At a split, the new group's id is inserted after the old group's id at
  every place every arrangement has it, so each arrangement goes on showing the same
  slides in the same order.
- **R50 [Pro]** The workspace's groups are `Configuration/Groups` (name, colour, hot key);
  a hot key is a plain key, nothing held. `Configuration/KeyMappings` is only read, for
  plain keys mapped to groups. Setting hot keys (`GroupKeys::setKeys`) reads the list,
  sets those groups' keys, adds a group that has a key and is not in the list, leaves the
  rest, and writes it back; a workspace with no list gets one made of all the groups
  given. Pressed while showing, a hot key goes to the first slide of its group (Part 18).
- **R51 [Own]** A group's colour as drawn is the app's `groupColor()`: the configured
  colour for a group of that name first, then the file's. Never the file's alone (a
  lesson of the arrangement bar's first version).

### 1.6 Arrangements

- **R52 [Pro, from the file]** An arrangement is a uuid, a name and a list of group uuids,
  in which a group may come up several times or not at all. `selected_arrangement` names
  one or is absent (Master). Master is not an arrangement in the file and is not edited
  here: it is the order of `cue_groups`.
- **R53 [Own, to the maintainer's words of 2026-10-13]** The bar over the slides: top row
  Master's groups as coloured pills; under it the picker (Master, the arrangements, New
  Arrangement, Edit Arrangements...) and the viewed arrangement's pills. A pill dragged
  from the top row is inserted at the landing; a pill of the arrangement is dragged along
  it; the pointer over a pill of the arrangement shows a mark that removes that one
  occurrence. Every change is written at once (not undoable). The held pill stays under
  the pointer, carried by the point it was pressed at.
- **R54 [GUESS unless said]** The rules (`src/arrangementedit.cpp`):
  - new: every group once in Master's order, named "New Arrangement" made free; it is
    viewed at once (the maintainer's "starts as a copy of the master list");
  - free name: the wanted name, else `"<name> 2"`, `"<name> 3"`, ... the first not taken;
  - duplicate: a copy of the whole message (so unknown fields come too) straight after
    the original, new uuid, name made free from the original's;
  - rename: trimmed; empty is refused (`NoName`); another arrangement's name is refused
    (`NameTaken`); the same name is `Unchanged` and nothing is written;
  - remove: if it was `selected_arrangement`, that field is cleared;
  - insert at a landing in `0..count`; the group must be the presentation's;
  - move: `to = landing > from ? landing - 1 : landing`; `to == from` is `Unchanged`;
  - remove a place: that one occurrence only.
  A playlist's row names its arrangement by id as well as by name (id first), so a rename
  does not lose it.

### 1.7 Themes

- **R55 [Pro for the files; the dressing is the app's reading]** A theme is
  `Themes/<place>/Theme` (a `Template.Document`: slides, each a name and a `base_slide`)
  with an `Assets` folder beside it; a folder with no `Theme` file is a folder of themes;
  the place is the path under `Themes`.
- **R56 [Own]** Dressing a slide in a theme slide (`themefile::dress`), in order:
  1. sort the slide's elements into **worded** (text with words after trimming), **from an
     earlier theme** (uuid is the uuid of an element of any theme of the workspace: these
     are dropped), and **own** (the rest);
  2. the theme's text boxes are its elements with words, plus those with a text and no
     words whose name (trimmed, lower case) is the name of one of the slide's worded
     boxes (GUESS, from a lower-third theme with empty "Name" and "Role" boxes);
  3. match (`thememath::match`, R57);
  4. scale factors `across = slide width / theme width`, `down` likewise;
  5. the new element list is: the slide's **own** elements first (underneath); then the
     theme's elements in the theme's order, a matched one being the slide's own box
     restyled (R58), an unmatched text box of the theme emptied, everything else as the
     theme has it, all fitted by the scale factors; then the slide's worded boxes that
     found no match, as they were (on top). **Words are never thrown away.**
  6. with `withBuilds` (only for a screen a look dresses, never for a file), the theme's
     builds come too (`builds::takeThemeBuilds`, Part 06);
  7. the slide's `draws_background_color` and `background_color` become the theme's.
  The cue's media and other actions are not touched.
- **R57 [Own]** Matching, exactly: (1) by name, trimmed, case-insensitive, first free
  slide box of that name; (2) what is left on each side sorted largest area first with a
  stable sort in which two boxes within a tenth of the larger one's area count as equal,
  then paired in that order; boxes left over on either side match nothing.
- **R58 [Own]** Restyle: the slide's box takes the theme element's whole graphics message
  (name, bounds fitted, fill, stroke, shadow, text attributes), then its own words are
  written back in the ONE format the theme's text has (its first run, first paragraph's
  alignment and line height), then its chords are written back, then its own uuid is put
  back. What is kept beside the element and not in it (its builds, what it is linked to)
  stays its own.
- **R59 [Own]** A theme is used three ways: on every slide of a presentation (a click on a
  theme slide), on chosen slides (a slide's menu), each for good with a copy kept first;
  and on a screen for as long as a look says, nothing written (`Themes::dressed`, cached
  by both files' modification times, up to 400 entries).
- **R60 [Own]** Making themes: a new theme has one slide (1920 x 1080, no background, one
  text box "Text" at 110,190 size 1700 x 700, 90 pt bold white centred, scaled down to
  fit); slides are named "Theme Slide", "Theme Slide 2", ...; a theme's last slide cannot
  be removed; a name with a slash or one already there is refused.
- **Not done [the maintainer's standing note, 2026-10-08]** Every "new slide" (the `+`,
  New Slide, media dropped between slides, New Presentation) should offer a theme's slide
  as well as a blank one. It still makes a blank one.

### 1.8 Disabled slides and the date

- **R61 [Pro]** Disable Slide / Enable Slide set the cue's `isEnabled`
  (`ProDocument::setCueEnabled`). A disabled slide stays in place, faded (opacity 0.38),
  in the grid and the editor's list.
- **R62 [Own; the maintainer's answer]** Everything that steps passes a disabled slide
  over (Next, Previous, a Go To Next timer, the Slide Show, announcements, the operator's
  and the stage's "next slide"); it shows only when asked for by itself (a click, its
  number typed). The stepping rules are in show state (Part 04).
- **R63 [Own]** Disable On...: a slide is set to be disabled at a date and time. Kept in
  `<workspace>/SimplePresenter/Disable Dates.json`, by the presentation's uuid and the
  cue's, with the path from the workspace, the name, and the time as ISO 8601 with the
  UTC offset of the clock it was set on. Every other key of the file and of each date is
  kept when it is written again; each change reads the file as it is now first.
- **R64 [Own]** When the date comes the slide is disabled in its file as R61, after the
  file at the kept path has been read and found to have that uuid still; the date is then
  removed. A date that came while the app was not running is carried out when the
  workspace is next opened (unlike a Calendar event, which is missed). One typed as
  already past is carried out at once. One whose presentation is not where it was is
  kept, said once in the log, and tried again at the next opening.
- **R65 [Own]** Nothing looks at the clock while nothing is due: one timer is set for the
  next date, and for no more than an hour ahead (a corrected clock, a sleep).

### 1.9 The drag guard

- **R66 [Own, the maintainer's request of 2026-11-14]** A press becomes a drag only when
  BOTH hold (`src/dragstart.h`):

  ```
  begins(pressedAt, at, heldFor) =
      distance(pressedAt, at) >= 12 window pixels (straight line)  and  heldFor >= 150 ms
  ```

  measured on a steady clock, not the wall clock. A drag starts at the first move after
  the 150 ms wherever the pointer has got to; one let go past both without a move since
  is dragged there and dropped at once. Used by every drag and drop of the operator
  window (rows, bins, show-control buttons, arrangement pills, timeline). **Not** by the
  editors' own handles (an element on the canvas, the elements list, a chord in the chord
  editor), which keep the few pixels they had.

## 2. ProPresenter's files it reads and writes

Names as in `third_party/ProPresenter7-Proto/autogen-proto`.

- **A presentation** (`rv.data.Presentation`): `cues` (`Cue`: `uuid`, `isEnabled`,
  `actions`, hot key, completion); the action that shows the slide (`Action.slide.
  presentation` = `PresentationSlide`: `base_slide`, `notes`, `transition`) and its
  `label`; `cue_groups` (`CueGroup`: `group` = `rv.data.Group` with `uuid, name, color,
  hotkey, application_group_identifier, application_group_name`; `cue_identifiers`);
  `arrangements` (`uuid, name, group_identifiers`); `selected_arrangement`.
  On a write only the unit of the change differs (R5); a split or join changes `cues` and
  one group's `cue_identifiers`.
- **A slide** (`rv.data.Slide`): `elements` (`Slide.Element`: `element` =
  `Graphics.Element` with `uuid, name, bounds, rotation, opacity, locked, hidden, fill,
  stroke, shadow, feather, path, text`; `build_in, build_out, childBuilds`; links;
  visibility), `element_build_order`, `size`, `background_color`,
  `draws_background_color`.
- **Props** (`rv.data.PropDocument`: `cues`, `prop_collections`), **stage layouts**
  (`rv.data.Stage.Document.layouts`: `uuid, name, slide`), **themes**
  (`rv.data.Template.Document.slides`: `name, base_slide`), **masks**
  (`rv.data.ProPresenterWorkspace.masks`, each a `ProMask`: `name, base_slide`), **the
  copyright template** (`rv.data.CCLIDocument.template`).
- **`Configuration/Groups`** (written for hot keys only) and
  **`Configuration/KeyMappings`** (read only).
- **Not ProPresenter's:** `<workspace>/SimplePresenter/Disable Dates.json` (R63) and the
  Edit Backups folder in the app's own data.

Traps:
- ProPresenter itself drops fields it does not know when it saves (the maintainer's test,
  2026-10-23: a field in six places of a presentation, opened, edited and saved in
  ProPresenter 7 on a Mac, came back with none, every uuid kept). So the app can keep
  ProPresenter's unknown fields but cannot hide its own data in a ProPresenter file. That
  is why disable dates are a file of the app's own keyed by uuid.
- A group's colour with no red, green or blue is written as its alpha alone (proto3
  leaves out zeroes); a reader must not take "no red field" for "no colour".
- A file read and written unchanged has come out byte for byte the same in every file
  looked at, "but not by any promise". Revert therefore writes the kept bytes, never a
  re-serialisation, and `canRevert` compares serialisations, not files.
- The first slide action of a cue is found differently for a presentation (the first
  **enabled** action with `slide.presentation`) and a prop (the first with `slide.prop`).
- An element's id is one box's only on its own slide: a slide made by duplicating
  another in ProPresenter keeps its boxes' ids. Key anything by slide and element.

## 3. How the Linux app does it

Source (`src/`):

| File | Holds |
|---|---|
| `presentationeditor.*` | The editor's model: the parsed file, every change, undo, previews, backups, revert, notes, reflow split/join, the chord editors' calls. A list model of slides for QML. |
| `presentationedit.*` | The same kinds of change as plain functions for the extended API (slides added, moved, removed; groups; arrangements; a presentation built). |
| `slideedit.*` | Element-level changes as plain functions for the extended API, made the way the editor makes them. |
| `groupedit.*` | The Group menu's rule (R46 to R49). |
| `groupkeys.*` | The workspace's groups and their hot keys (singleton for QML). |
| `arrangementedit.*` | The arrangement rules (R54). |
| `elementorder.*` | Landing to place in the order drawn (R19). |
| `reflow.*` | Split, cut, join, retype, and the chords through each (R37 to R44). |
| `themes.*` | The themes listed for QML; apply, dressed-for-a-screen, text style copy/paste, the Text button's session; making and removing themes. |
| `themefile.*` | Theme files; `dress`, `dressText`, a new theme slide. |
| `thememath.*` | Which box goes into which (R57). |
| `dragstart.*` | The drag guard (R66). |
| `disabledatefile.*` | The JSON file's rules (read, write keeping other keys, due, next). |
| `disabledates.*` | Reads, sets, clears and carries out the dates; the timer. |

QML (`qml/`):

| File | Holds |
|---|---|
| `Editor.qml` | The editor: lists at the left, menus, keys, hosting the canvas, inspector, chord and reflow editors; the elements-list drag. |
| `EditorCanvas.qml` | The slide drawn by the output's own `SlideElement`, plus handles, snap lines and a text editor laid over the box being typed in. `textOnly` is Quick Edit's mode. |
| `EditorInspector.qml` | The tabs and their controls. Reports what was set; changes nothing itself. |
| `EditorModes.qml` | The Slides / Chords / ChordPro switch. |
| `EditorTool.qml` | A toolbar glyph button with a hint said along the bottom. |
| `ResizeGrips.qml` | The handles. |
| `QuickEdit.qml` | The small box over a thumbnail hosting a text-only canvas. |
| `ReflowEditor.qml` | The table (a list model kept in step in place so the row being typed in stays the same row) and the slides at the right. |
| `ArrangementBar.qml` | The two rows over the slide grid, behind a Loader. |
| `ArrangementsPanel.qml` | The list window (New, Duplicate, Delete, rename). |
| `ThemesPanel.qml` | Browsing themes; applying; making and removing. |
| `DisableDatePanel.qml` | The day and time typed as the Calendar's. |
| `ColorButton.qml`, `NumberField.qml`, `TypedNumber.qml` | The inspector's colour well and number boxes. |

Flow. All of it runs on the main (drawing) thread: a change is a parse-free mutation of a
message already in memory, one serialisation, and one small file write. That write is the
one file operation the app does on the drawing thread on purpose, at the operator's own
click, never during a show's slide change. A drag does not write (R8). Reading a
presentation to open it in the editor is also on the main thread (a few milliseconds).

`EditorInspector` reports -> `Editor.qml` hands it to `EditorCanvas` -> the canvas calls
`PresentationEditor` (`previewProperties` while dragging, `setProperties` /
`commitPreview` on release) -> the editor changes the message, writes, describes the row
as a slide map (`proconvert::toSlideMap`) -> `slideChanged(row)` -> the canvas redraws
that slide from the map.

Outside the editor (the grid's menus, the arrangement bar, themes, disable): `Main.qml`
calls `Catalog` / `ProDocument` static functions, each of which **reads the file, makes
the one change through the rule functions above, and writes it back** (`changeCue` is
the shape), then the window reads the presentation again.

## 4. Why it is the way it is

- **Save at once, undo by bytes (first days, 2026-10).** There is no document model to
  diff: the truth is the parsed file. Undo keeps the serialised unit before and after.
  It is cheap (a cue is a few kilobytes), exact (unknown fields included), and cannot
  drift from what was written.
- **One function per kind of change, shared.** The extended API (0.141, 2026-11-17) was
  given `slideedit` and `presentationedit` so that a text box added through the API is
  the text box the Text button adds. Do not grow a second way to make the same change.
- **The elements list cost drags 2 ms a step (found by the benchmark before 0.91,
  2026-10-13).** Its rows were all made again at every step of a property dragged in the
  inspector, so an opacity binding and a bound height added to each row for the drag to
  reorder slowed two of the three "editor: ... a change to the screen" benchmark lines
  from about 19.2 to 21.2 ms on a slide of seven elements. State for a held row lives on
  the editor, and what is shown for it is made only while a row is held.
- **The drag step itself (2026-10-23).** Found with a profiler: the canvas's elements
  were live references into the slide map, tying every binding to the whole slide; each
  read of the map cost about 0.25 ms. Fixed by copying the elements into plain objects,
  handing unchanged elements out as the same object during a preview (`previewElements`,
  R8), and making the list's model a count. Main-thread time per drag step went from
  15.2 to about 7 ms. The lesson that carries over: **during a drag, only the dragged
  element may be recomputed or redrawn**; identity of the others must be stable.
- **A false regression (0.109).** Those benchmark lines are frame-quantised: about 15 ms
  of work against a 16.7 ms frame, so scheduling noise moves the average by whole
  milliseconds. Before calling an editor line slower, time the work itself (thread CPU
  per step), both builds made alike.
- **The editor laid out twice on opening (before 0.93).** A width bound to an item's
  `visible`, which in Qt is effective visibility (false while any ancestor is hidden),
  made the pane 0 wide until the editor was shown and then 260: "editor: opening" went
  from about 167 to 278 ms with every test passing. General lesson: bind layout to the
  condition, not to derived visibility, and measure opening.
- **Chords lost to a theme (2026-10).** Restyling a text box by taking the theme's text
  once took the theme's (absent) chords too; chords are kept beside the format in the
  same message. `restyle` now reads the chords first and writes them back.
- **Quick Edit's size (2026-10-19).** First built large; the maintainer asked for "a lot
  smaller ... borders and window chrome really thin", about twice the thumbnail.
- **Reflow's six guesses were put to the maintainer and confirmed (2026-10-13).**
- **Arrangement pills (2026-10-13).** First drawn in the file's colours (wrong for most
  groups) and offset from the pointer; corrected to R51 and "as if you literally picked
  it up". The narrow marks in the list window (13 wide, colour and first letter) are on
  trial.
- **Disable dates (2026-10-22/23).** Two rounds of a test file in ProPresenter 7 on the
  maintainer's Mac. Round one was inconclusive (dragging the file into a library
  imported it, with new uuids). Round two, the file copied into the library folder with
  ProPresenter closed, kept all 74 uuids and none of the six unknown fields. So: the
  workspace's own JSON, keyed by uuid (the maintainer chose the workspace over the app's
  settings so the dates go where the workspace goes).
- **Do not repeat:** a separate Loader per grid cell for the date badge (opening a
  presentation cost about 8 ms more; it shares the Go To Next badge's Loader); a slider
  that assigns its own `value` (it kills the owner's binding: the value goes out by a
  signal); hairlines under 1 px after scaling (the software renderer dropped one).
- **Mirror ProPresenter's controls (2026-10-07).** Where ProPresenter has a control, the
  file format's enums and fields are the list of what the control must offer, one control
  a field. A friendlier grouping of the app's own was replaced once already (the timer
  format's four drop-downs, each with five choices).

## 5. What is Qt's or Linux's and does not carry over

- `QAbstractListModel` with one role, `QVariantMap` slides, `Q_INVOKABLE` returning error
  strings: the bridge to QML. A port keeps the shape (a model object that owns the parsed
  file and is the only thing that changes it) with native observation.
- `QSaveFile`: write to a temporary file, then rename over. Fill with the platform's
  atomic replace.
- `QStandardPaths::AppLocalDataLocation` for Edit Backups.
- `QTextEdit`-like `TextEdit` item laid over the box being typed in, with the app's own
  `RichText` going in and out (Part 02).
- Qt Quick `Loader`, bindings and delegate rebuilding: the cost lessons in section 4 are
  Qt's in detail and general in principle.
- `QTimer` for the disable dates; `QElapsedTimer` (monotonic) for the drag guard;
  `QTimeZone` and `QDateTime` ISO parsing.
- Ctrl is the modifier everywhere ProPresenter on a Mac uses Command.
- Nothing of PipeWire, ALSA, Fontconfig, X11/Wayland, VA-API or D-Bus is in this part.

## 6. Building it again: Apple

- **The model.** One `PresentationEditor` class (Swift, `@Observable` or `ObservableObject`
  on the main actor) owning the SwiftProtobuf message. `serializedData()` and
  `init(serializedBytes:)` (known) give `before` / `after`; SwiftProtobuf keeps unknown
  fields through a parse and a serialise (known; unknown enum values and byte-identical
  output for an untouched file: to check on real files, as Linux did). Keep R3 literally.
- **Undo: keep the app's own, do not use `NSUndoManager` / SwiftUI's `UndoManager` as the
  store.** Reasons: a step must be the unit's bytes, written to the file as it is
  undone, with a failed write leaving the step where it was; steps join; a `kWhole` step
  relists rows; slide add/delete empties the list; Revert is a separate thing. The
  system manager registers closures and assumes an in-memory document. It is fine, and
  expected, to **drive** the app's undo from the system's menu items and shortcuts
  (Edit > Undo, Cmd+Z, shake or three-finger swipe on iPad), by registering one opaque
  action per step whose handler calls the app's `undo()`/`redo()`, or by handling the
  `undo:` / `redo:` responder actions directly (simpler, known).
- **Atomic write.** `Data.write(to:options: .atomic)` or
  `FileManager.replaceItemAt(_:withItemAt:)` (known). In the sandbox the workspace is
  reached through a security-scoped bookmark; a temporary file made beside the target is
  allowed inside a folder the user granted (to check: `.atomic` writes with a
  security-scoped folder URL on iPadOS and on a network or cloud provider). Use
  `NSFileCoordinator` for the write if the workspace may sit in iCloud Drive (to check).
- **Edit Backups.** `FileManager.url(for: .applicationSupportDirectory, ...)` inside the
  container. On iPad say in the UI where they are, or show them in the app, since the
  container is not browsable unless the app opts in to file sharing.
- **The canvas.** Draw the slide with the same renderer as the output (Part 03) into a
  Metal or layer-backed view, and lay handles and snap lines over it as plain views or
  layers. During a drag redraw only the dragged element's layer (section 4). Typing in
  place: an `NSTextView` (Mac) / `UITextView` (iPad) placed over the box with the box's
  transform, reading and writing the app's own rich text model, not the system's RTF
  writer (Part 02 says why: a system RTF writer rewrites the whole RTF in its own words).
- **The inspector** is ordinary SwiftUI forms; it is not performance-critical provided a
  drag does not rebuild the form (keep the dragged value in local state and publish it
  through the preview call).
- **Lists.** The slides list and the elements list are `NSTableView`/`List` with stable
  identity by uuid; drag to reorder with the system's reordering, but compute the place
  with `elementorder.placed` so the tests carry over.
- **Drag guard (R66)** applies to the operator window's drags. On the Mac implement it
  where a drag is started (`mouseDragged`, or a `DragGesture(minimumDistance: 12)` plus
  the 150 ms test). On iPad a drag by touch already needs a long press, which is a
  stronger guard: use the system's and keep R66 for pointer (trackpad, mouse) input
  (a judgement; the maintainer has not been asked).
- **Colour well and number boxes**: `ColorPicker` / `NSColorWell`; a text field with a
  formatter and arrow-key stepping.
- **Disable dates**: a `Timer` or `Task.sleep` for the next date, capped at an hour;
  `ISO8601DateFormatter` with the offset; `Date` comparisons in UTC seconds. On iPad the
  app is not running in the background: R64's "carried out when the workspace is next
  opened" already covers it, and also run the check when the app returns to the
  foreground (to add).
- **App Store sandbox.** Nothing here needs an entitlement beyond user-selected
  read-write file access. Theme removal deletes a folder inside the workspace: only ever
  the theme's own folder, checked as on Linux (place not empty, no "..", a `Theme` file
  present).

### On the iPad

The first form keeps **Quick Edit only**, plus what is not really editing and is cheap and
safe: Disable Slide / Enable Slide, and viewing in an arrangement (picking one, which
writes `selected_arrangement` or the playlist row). It leaves out the slide editor,
reflow, the arrangement bar's dragging, the Group and Label menus, themes (applying and
making), Disable On..., and the props, stage, mask and theme editors. A theme given to a
screen by a look is still **drawn** (that is Part 04/06 with `themefile.dress`, read
only), so `dress`, `thememath.match` and `restyle` are needed in the shared core even
though nothing applies a theme for good.

What Quick Edit alone needs, in the order to build it:

1. The shared core's reader, the slide map and the renderer (Parts 01 to 03).
2. `PresentationEditor` cut down to: `open`, `slideAt`, `setText(row, element, richText)`,
   `undo`, `redo`, `close`, with R3, R4, R9 (the equal-bytes check), R10 (the copy first)
   and the atomic write. Nothing else of the class is needed.
3. `writeText` from Part 02, with `chords::carried`, so that a corrected word keeps the
   song's chords. This is the part most likely to be cut short and must not be.
4. The rule for which boxes can be typed in (R31): has a text, not locked, `linkKind`
   none.
5. A sheet or popover showing the slide at about twice a thumbnail's size, drawn by the
   renderer, with a `UITextView` over the active box. A tap on another box moves to it;
   on a hardware keyboard Tab and Shift+Tab move between boxes and Cmd+Z undoes; with
   the on-screen keyboard give two small buttons for previous and next box (a guess;
   ask). Moving the sheet up when the keyboard covers it.
6. Dismissal keeps what was typed (a tap outside, Done, Esc on a keyboard). There is no
   Cancel; Undo is the way back, and the Edit Backups copy is the way back after that.
7. On close, tell the grid to read the presentation again. Nothing goes to the output.
8. Pencil: Scribble works in a `UITextView` for free (known); nothing more is wanted.

Typed characters must take the format at the caret from the app's rich text model. Do not
let the text view apply its own typing attributes, smart quotes, auto-capitalisation or
autocorrect silently: lyrics are full of deliberate line breaks and capitals. Turn smart
punctuation off; leave spell-check suggestions on but never auto-apply (a judgement).

## 7. Building it again: Windows

- **The model.** One `PresentationEditor` class (C#) owning the Google.Protobuf message.
  `ToByteArray()` / `Parser.ParseFrom` for `before` / `after`; C# Google.Protobuf keeps
  unknown fields in generated messages (known for proto3 since 3.5; to check the same two
  things as on Apple). `MergeFrom` is NOT a replace: to restore a unit, assign a freshly
  parsed message into its place in the repeated field (the C++ `ParseFromString` clears
  first; `MergeFrom` on a non-empty message appends repeated fields).
- **Undo**: the app's own, as on Apple. Wire Ctrl+Z / Ctrl+Y (and Ctrl+Shift+Z) as
  keyboard accelerators to it. A WinUI `TextBox` has an undo stack of its own: while a
  box is being typed in, Ctrl+Z is the text box's (as it is the `TextEdit`'s on Linux),
  and the app's when it is not.
- **Atomic write.** Write a temporary file in the same folder, then `File.Replace(temp,
  target, null)` or `File.Move(temp, target, overwrite: true)` (known). Antivirus and
  sync clients can hold the target open for a moment: retry briefly (to check on the
  NUC).
- **Edit Backups.** `Environment.SpecialFolder.LocalApplicationData` (unpackaged) or
  `ApplicationData.Current.LocalFolder` (packaged). Windows forbids `:` and some other
  characters in names: the time is already written with dots, keep that.
- **The canvas.** The slide drawn by the Direct3D renderer into a `SwapChainPanel` (or a
  Win2D `CanvasControl` if the editor may run at editor rates rather than output rates),
  with handles and snap lines as XAML shapes over it. Typing in place: a `RichEditBox`
  or a plain `TextBox` laid over the box with a `RenderTransform`, feeding the app's
  rich text model; do not use `RichEditBox`'s RTF output as the file's RTF (Part 02).
  DirectWrite hit testing (`IDWriteTextLayout::HitTestPoint`, known) gives the caret
  from a click when the app draws the text itself.
- **Pointer capture and modifiers.** `PointerPressed`/`Moved`/`Released` with
  `CapturePointer`; Ctrl and Shift from `KeyModifiers` on the pointer event. The drag
  guard (R66) is a `Stopwatch` and a distance test at the start of each drag source;
  WinUI's own `CanDrag` starts at the system's threshold with no hold, so start drags by
  hand (`StartDragAsync`) after the guard passes.
- **Lists.** `ListView` with `CanReorderItems` gives a system reorder with no control of
  the landing line; for the elements list and the arrangement pills, a hand-made drag
  over an `ItemsRepeater` matches the app (a line in the gap, the item under the
  pointer). Compute places with the ported `placed` functions.
- **Inspector**: `NumberBox`, `ColorPicker` in a flyout, `ComboBox`, `ToggleSwitch`. Keep
  a dragged slider's value local and send it through the preview call.
- **Disable dates**: `DispatcherQueueTimer` or `PeriodicTimer`, capped at an hour;
  `DateTimeOffset.Parse` / `ToString("yyyy-MM-ddTHH:mm:sszzz")` for the ISO form;
  `System.Text.Json.Nodes` to keep the file's other keys.

## 8. Tests that hold it

Unit tests (`tests/unit/`), each plain rules with no window and portable almost line for
line:

- `tst_elementorder.cpp`: every landing for every place among several counts; the two
  landings that leave it where it is give -1; out of range gives -1.
- `tst_arrangementedit.cpp`: free names and numbering; a new one has every group once in
  Master's order; duplicate goes straight after, with a freed name; rename refusals
  (empty, taken, unchanged); remove clears the selection only when it was the one
  selected; insert, move and remove at each landing; a group not the presentation's is
  refused; other arrangements and the groups are untouched.
- `tst_groupedit.cpp`: first slide of a group re-dresses the whole group and keeps its id
  and its places in arrangements; a later slide splits, the new group straight after and
  after the old one in every arrangement; a slide already in a group of that name is
  unchanged; how a chosen group is written (colour, list id, name cleared beside it).
- `tst_reflow.cpp` (17 cases): `splitAt` among spaces and line breaks and at the ends;
  `cut` keeping runs, paragraphs and an empty run's look; `joined` with either side
  empty; `retyped` keeping the look of prefix and suffix and giving typed words the look
  before them; chords left, right, the one in the gap, and joined with and without the
  break.
- `tst_thememath.cpp`: by name whatever the capitals; then by size; boxes within a tenth
  in order; leftovers on either side.
- `tst_dragstart.cpp`: neither distance alone nor time alone begins a drag; both do; the
  distance is straight-line.
- `tst_disabledatefile.cpp`: read of a missing, empty and broken file; write keeping
  unknown keys of the file and of each date; one date per slide; due in order; next.
- `tst_presentationedit.cpp`: the extended API's changes on a presentation built in the
  test: cue order and group cues; add, change, move and remove of slides at each kind of
  place; groups added, renamed (taking the list's colour and id), moved and removed (out
  of every arrangement); arrangements set and selected; a presentation built whole; and
  that an error leaves the presentation as it was.

Scripted tests (`tests/ui/t/`):

- `edit.qml`: opens the editor on a presentation; picks, moves, resizes, formats, adds
  and removes elements; undo and redo; checks the file after with `protoc`.
- `order.qml` (39 checks): three overlapping coloured rectangles; drags rows of the
  elements list and checks the pixel where they overlap, the list, and the file's order.
- `refine.qml`: later refinements of the editor (rotation, rounded corners, feather and
  the like); read it for the exact checks.
- `quickedit.qml` (28 checks): the menu row; the box's size and place over the cell;
  typing in the first box, Tab to the next, a click into one; locked and linked boxes
  not typed in; Esc keeping the words; the file changed only in the text; nothing on
  the output.
- `reflow.qml` (47 checks): on a presentation the test makes of its own words: typing,
  split at the caret, join by Backspace and Delete, the row keys, undo and redo, and the
  file after.
- `arrange.qml` (77 checks): the bar's two rows, the picker, new, drag in, drag along,
  remove one occurrence, the list window's New / Duplicate / Delete / rename, and the
  file after.
- `themes.qml`: browse, apply to a presentation and to a slide, words kept, a second
  theme leaving nothing of the first, making and removing a theme.
- `disabled.qml`: disable and enable from the menu, the faded look, Next passing it over.
- `disabledates.qml`: the panel, a date kept and shown on the cell, a date already past
  carried out at once, and an overdue date the runner writes beforehand carried out at
  opening.

Benchmark lines that touch the part: "editor: opening", "editor: closing", and three
"editor: ... a change to the screen" lines (opacity, corners made rounder, width), each
the mean time between frames over forty one-a-frame changes.

What a port should test first: (1) open a real presentation, make no change, serialise:
equal bytes; (2) one `setText`, then undo: the file equal to the original, byte for byte;
(3) the unit tests above; (4) notes typed and emptied, file equal; (5) split then join
then compare words and chords.

Good shared vectors (JSON, made once by the Linux code): `elementorder.placed` and
`arrangementedit.placed` over all inputs for counts 1 to 6; `reflow.splitAt` for a set of
strings and carets; `thememath.match` cases; `dragstart.begins` cases; the disable-date
file before and after a write.

## 9. Open questions and guesses

Unconfirmed, for the maintainer or a real ProPresenter to settle:

- What ProPresenter does when a slide is given the group it is already in (R48), and what
  becomes of arrangements when a group is split (R49).
- A moved slide joins the group of the slide it is put beside; a removed group is taken
  out of every arrangement; a renamed group keeps its id (the extended API's guesses,
  `presentationedit.h`).
- How ProPresenter decides which text box of a slide goes into which of a theme's, and
  whether its Apply Theme brings a theme's builds (here: not into a file). What a theme
  put on a slide by ProPresenter itself is not recognised as "from a theme" and stays.
- That a theme's empty box named as one of the slide's boxes takes that box's words.
- What "text style" covers in ProPresenter's Copy/Paste Text Style (here: the text boxes'
  whole look).
- New arrangement and copy names; two arrangements of one name refused; removing the
  viewed one leaves Master; the list window's look; the narrow marks (on trial).
- Quick Edit's look in ProPresenter beyond its size; Tab between boxes; that a click
  outside keeps what was typed.
- Notes' keys and panel; that notes start the same on Windows.
- A shape on a mask starts black.
- That ProPresenter leaves `<workspace>/SimplePresenter/` alone.
- That ProPresenter opens a presentation that was made here (`newPresentation`): "None
  has been opened in it yet" when that comment was written.
- Not built: a theme for a new slide; undo of arrangement changes; reordering the
  arrangements in the list window; folders of themes made here; a theme's pictures found
  from its own Assets folder; a way to choose which text box a reflow row stands for.
- For the ports: the on-screen-keyboard way between boxes in Quick Edit on the iPad, and
  whether the drag guard applies to touch, are this page's suggestions and nobody's
  decision yet.
