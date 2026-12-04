# Part 15: Imports and exports: songs, SongSelect lyrics, ChordPro, PowerPoint in and out

What the operator sees: the `+` beside Libraries offers to make a new presentation from a
ChordPro file, from a SongSelect lyrics file (or the same words on the clipboard), or from
a PowerPoint file (`.pptx`), and to bring in a playlist ProPresenter exported; a `.pptx`
can also be dropped on a library or a playlist. A right click on a presentation offers
Export to PowerPoint, which writes a `.pptx` whose words are editable text, not pictures.
The audience sees nothing of this part: all of it is reading and writing files off the
thread that draws, and what it makes is an ordinary presentation that the rest of the app
then shows.

Nothing here is bound to a platform except three things: finding a font's names
(Fontconfig), laying text out to measure it (Qt), and reading pictures and a video's
still (Qt, FFmpeg). The rest is a translation.

## 1. What it does: the rules

### A. A song from a text file (ChordPro, SongSelect)

- **R1 [Own]** Two text formats are taken: ChordPro (a file) and SongSelect's lyrics
  download (a file, or the same text from the clipboard). Plain text with no markings
  comes in through the ChordPro reader (blank lines part the verses, R6). No other song
  format is read (no OpenLyrics, no CCLI `.usr`, no Word).
- **R2 [Own]** A text file is read as UTF-8, with or without a byte-order mark; if it is
  not valid UTF-8 it is read as Latin-1. A file over 2 MiB is refused ("is too large to
  be a song"). `songimport::readTextFile`.
- **R3 [Own]** The presentation is always BUILT NEW, from `proconvert::newPresentation`,
  `proconvert::addBlankCue` and `proconvert::makeTextElement`: the same functions the
  editor adds slides and text boxes with, so every field ProPresenter writes for an empty
  slide is there. It is never made by copying and editing a template file. (Why: see 4.)
- **R4 [GUESS, the session's, told to the maintainer, not contradicted]** One group per
  part of the song, in the file's order, with the part's name, a new UUID, an empty
  hotkey message, and NO colour (the colour of a group of that name is the workspace's,
  see Part 13). A part with no name becomes a group with an empty name, which the grid
  shows as plain slides; it is not called "Verse". This is how the Multitracks imports to
  hand have their groups [Pro, seen in files].
- **R5 [Own]** A part's lines are dealt into slides of N lines each, the last slide of a
  part taking what is left (`chords::slidesOf`: `for i in 0, N, 2N...: lines[i ..< i+N]`,
  N at least 1). N is 2 unless asked otherwise; the SongSelect panel always opens at 2
  (the maintainer's words, 2026-11-07), it is not remembered.
- **R6 [Own]** Each slide is 1920 x 1080 and has ONE text element named `Lyrics` (the
  name ProPresenter gives a song's words, which stage layouts and themes look for
  [Pro, seen in files]), with bounds origin (96, 54) and size (1920-192, 1080-108). Its
  text is the slide's lines joined by a line feed, in the format a new text box has
  (`proconvert::readText(...).firstRun()`), with the size set to 84, centred
  horizontally. Chords are written beside it (`proconvert::writeChords`, Part 14), each
  at `offset of its line in the joined text + its place in the line`, where a line's
  offset advances by `line length + 1`.
- **R7 [Pro for the field names, GUESS for which are filled]** The song's details go in
  `Presentation.ccli`: `song_title` always (when any detail is known), and each of
  `artist_credits`, `author`, `publisher`, `copyright_year`, `song_number` only where the
  file gave it (`song_number` only if it parses as an unsigned number). `display` is set
  true only when asked (R13); it is never written as false. The block Multitracks writes
  to say a song is theirs is never written.
- **R8 [Pro, checked against files Multitracks made]** A ChordPro `{key}` goes in
  `Presentation.music.original` and `.user` alike (`music_key` from `chords::keyNumber`,
  `music_scale` major or minor). SongSelect lyrics have no key and write no music block.
- **R9 [Own]** The file is written into the chosen library folder under the song's title
  (ChordPro: `{title}`, else the file's base name; SongSelect: the first line, else
  "Song"), made safe for a file name and given a number after it if a presentation of
  that name is there already (`proconvert::presentationFileFor`, Part 01). The
  presentation's own name is that unique name. `last_modified_date` is set to now.

ChordPro, as read (`chords::parseSong`; the chord syntax itself is Part 14):

- **R10 [Own]** Line endings of any kind. A line starting `#` is dropped. A directive is
  a whole line matching `^\{\s*([^:}\s]+)\s*(?::\s*(.*?))?\s*\}$`, its name lower-cased:
  - `title`/`t`; `artist`/`subtitle`/`st` (first one wins); `key`; `copyright`; `ccli`.
  - `start_of_verse`/`sov`, `start_of_chorus`/`soc`, `start_of_bridge`/`sob` open a part,
    named by the directive's label if it has one; else verses are numbered as they come
    ("Verse 1", "Verse 2") and a chorus or bridge is unnumbered the first time and
    numbered from the second ("Chorus", "Chorus 2").
  - any other `start_of_...`, `sot`, `sog` (tablature, grids): skipped up to its end.
  - `end_of_...` or any three-letter `eo?`: closes the part.
  - `comment`/`c`/`ci`/`comment_italic`: if its text is a heading (below) it opens a part
    of that name; otherwise ignored.
  - every other directive is ignored.
- **R11 [Own]** A line that only names a part also opens one: after trimming, an
  optional `[...]` around it and an optional trailing `:` are removed, and what is left
  must match, case-insensitively,
  `^(verse|chorus|pre[- ]?chorus|bridge|intro|outro|ending|tag|interlude|instrumental|refrain|turnaround|vamp|coda|hook|post[- ]?chorus)( ?\d+[a-z]?)?$`.
  The name is then written lower-case with each word's first letter capital ("VERSE 1"
  becomes "Verse 1"; a letter after a space or a hyphen starts a word).
- **R12 [Own]** An empty line closes a part that has no name or that was not opened by a
  directive, so a file with no markings at all comes in as its verses; inside a part a
  directive opened and named, an empty line is only a gap. A line is kept if it has words
  or chords; spaces at its ends are trimmed and its chords moved by the leading spaces
  removed, clamped into the line (a line that is only chord stand-ins is left as it is).
  A part with no lines is dropped. The ChordPro credits map as: title, artist (to
  `artist_credits`), copyright (to `publisher`, whole), ccli (to `song_number`).

SongSelect lyrics, as read (`songselect::parse`):

- **R13 [GUESS: read from one file the maintainer downloaded on 2026-11-07; ProPresenter's
  own SongSelect import was not watched]** The text is cut into blocks at blank lines
  (a line of only spaces is blank; every line is trimmed; a leading U+FEFF is dropped;
  CRLF and CR are line feeds). Then:
  1. The title is the first line of the first block; anything else in that block stays
     as a block of its own.
  2. The footer starts at the LAST block that has a line matching
     `^CCLI Song\s*#\s*(\d+)` (case-insensitive); with none, at the last block if its
     first line is a footer line. A footer line is one that matches the song-number
     pattern, or the rights pattern `^(?:<copyright sign>|\(c\)|Copyright)\s*(\d{4})?\s*(.*)$`,
     or starts "CCLI Licen" or "For use solely" (all case-insensitive). The footer block
     and every block after it are details, not words.
  3. From the footer's lines: the song number (digits as written); from the rights line
     the year and the publishers (split on `;`, trimmed, empties dropped, joined ONE A
     LINE with line feeds); the authors are the lines before the number and the rights
     line that are nothing else, joined with ", ". The church's own "CCLI License #" is
     the workspace's, not the song's, and is left out.
  4. Each remaining block is a part. If its first line is a label it names the part and
     the rest are its lines; else the part has no name. A label with nothing under it is
     dropped. A label is, case-insensitively,
     `^(?:verse|chorus|pre-chorus|pre chorus|prechorus|post-chorus|post chorus|bridge|interlude|intro|outro|ending|end|tag|vamp|refrain|instrumental|misc|hook|coda|turnaround|channel|rap|spoken|break|reprise|exhortation|part)(?:\s*\d+[a-z]?|\s+[a-z])?$`.
     The label is kept as written (not re-cased, unlike R11).
  5. Credits: title, author, publisher, year, song number. `display` is true exactly when
     any of author, publisher, year or number was found (ProPresenter's own files from
     SongSelect have it on [Pro, seen in files]); words pasted with no footer get only
     the title and no `display`.
  6. The year goes in `copyright_year` ONLY, not also at the start of `publisher`. Some
     of ProPresenter's own files from SongSelect have the year at the start of the
     publisher and some do not [Pro, seen]; leaving it out is a GUESS, made so the
     copyright display does not show the year twice.
- **R14 [Own, the maintainer's ask of 2026-11-07]** The SongSelect panel asks: lines per
  slide (opens at 2), a theme (None, or a theme slide: the one last imported with), the
  library, and an optional playlist to add the song to (both as last chosen). With a
  theme, the theme document is read FIRST and the import fails with nothing written if
  the theme or its slide has gone; then every slide is dressed in the theme slide
  (`themefile::dress`, Part 13) BEFORE the file is first written, so there is no earlier
  version and no backup copy is made. After the write: the song is added to the playlist
  if one was chosen, the library is browsed to, the song is opened, and the log gets an
  "import" line.
- **R15 [Own]** What is remembered, in the app's own settings (this computer's, not
  ProPresenter's): `workspaces/<workspace>/import/themePlace` and `.../themeSlide`; the
  library (its path relative to the workspace) and the playlist (its UUID) through the
  app's saved selections under the names `importLibrary` and `importPlaylist`. The
  PowerPoint import uses the same library and playlist memory.
- **R16 [Own]** Errors are sentences shown to the person, and nothing is written when one
  is given: "Cannot read NAME: reason", "NAME is too large to be a song", "NAME has no
  words in it", "There are no words to make a song of", "There is no library to put it
  in", "The theme "X" no longer has that slide".

### B. A playlist ProPresenter exported (`.proplaylist`)

Part 01 has the playlist file itself. What is this part's:

- **R17 [Pro for the format, Own for the behaviour]** A `.proplaylist` is a zip holding
  the playlist document, the presentations it uses, and their media if they were
  included. Presentations are copied into the chosen library; media under
  `<workspace>/Media`. Before anything is copied the archive's list is read
  (`PlaylistImport::presentationsHere`) and, if the library already has presentations of
  the same file names, the person is asked whether to replace them (the maintainer,
  2026-11-08). One that is replaced is first copied among the editor's backups. Media
  already there by name is ALWAYS left as it is (taken to be the same file, and maybe in
  use elsewhere). The playlist document is added to the playlists only after the files
  are in place. `PlaylistImport::summary()` is one sentence saying what was done.
- **R18 [Pro, found the hard way]** ProPresenter's bundles can be ZIP64 with a quirk in
  the end record (a 98-byte one seen); the app's own reader (`zipreader`, Part 01) reads
  local headers rather than trusting it. A port must test its zip reader on a real
  `.proplaylist` and `.probundle`, not only on zips it made itself.

### C. Export to PowerPoint (the app's own feature; a port of the maintainer's ProToPPTX)

The middle of both directions is a plain value model, `pptx::Deck` (`src/pptxdeck.h`):
slides of items (Shape, Picture, Video) back to front, with a background colour, optional
background media, optional gradient, notes, a hidden flag; sections; a size. Every length
and font size is in ProPresenter slide units (pixels of the slide, 1080 high). Colours are
sRGB with alpha, angles degrees clockwise. A port keeps this model and its two halves.

- **R19 [Pro]** Play order (`playOrder`): cues are found by UUID (compared upper-cased);
  groups are listed in order and each lists its cues; with "follow the arrangement" on
  and the row's arrangement NAME found among `Presentation.arrangements`, the groups are
  those the arrangement lists (a group as often as it is listed), otherwise every group
  once. A cue no group lists is not shown and is left out. The arrangement is looked up
  by name because that is what a library or playlist row carries.
- **R20 [Own]** Disabled cues are left out when "leave out slides turned off" is on; when
  off they go over and a note says so. The deck's size is the first cue's slide size that
  says one, else 1920 x 1080. The deck's title is the presentation's name, else the
  file's.
- **R21 [Pro where marked KNOWN in `MediaLayers`, else ProToPPTX's GUESS]** Each slide,
  back to front:
  1. the colour under everything: black, or the presentation's background colour if
     `background.is_enabled` and it has a colour;
  2. background media: the cue's own enabled media action whose layer is not Foreground,
     or, with "keep background media on following slides" on, the one left up by an
     earlier slide (a Clear action targeting All or Background takes it off; Fill and
     Input layers count as Background [GUESS]; audio is noted, not shown; live video and
     web content are skipped);
  3. the slide's own background colour, if `draws_background_color`: it becomes the
     slide's colour when there is no background media, otherwise a full-slide shape named
     "Slide colour" over the media (the slide layer is above the media layer);
  4. foreground media of the slide's own cue, over the whole slide, with this slide only
     [GUESS];
  5. the slide's elements from the LAST listed to the first (ProPresenter lists elements
     front to back [Pro, measured against exported slide pictures 2026-10-18]).
  A macro action cannot be followed (macros live in the workspace): its name is listed in
  a note with the slides to check.
- **R22 [Pro/GUESS as marked in `ElementMapper`]** An element becomes:
  - nothing, if `hidden`, or if it has no words, no enabled fill and no enabled stroke
    (the maintainer's files have a blue fill and a white stroke, NOT enabled, under every
    text box: `enable` false means not drawn);
  - a Picture or Video, if its enabled fill is media and it has no words (scale mode,
    crop, flips XORed with the element's flip, opacity; a video loops if its transport
    says loop, is muted if its audio volume is 0);
  - otherwise a Shape: frame = bounds; rotation as written (taken as clockwise, GUESS);
    geometry rectangle, ellipse, rounded rectangle (`cornerFraction = roundness * 0.5`,
    GUESS that roundness 1 is fully round) or a polygon of the path's points (curves not
    followed); fill (colour with alpha above 0, gradient, picture); line (width, colour,
    dashes: square dash {1,1}, short {3,1}, long {8,3}, else the stroke's own pattern);
    shadow; feather as a soft edge of `radius * min(width, height)`; opacity clamped
    0..1; its words if it has any.
- **R23 [Pro, ProToPPTX]** Media crop insets are in pixels of the picture's natural size
  and become fractions [GUESS]. A shadow's and a gradient's angle are counted
  anticlockwise from the right in ProPresenter and clockwise in PowerPoint:
  `powerpoint = (360 - pro) mod 360`. A shadow's colour alpha is multiplied by its
  opacity; its distance is `offset`, blur `radius`. Gradient stops whose positions are
  all equal (all 0, as ProPresenter saves an untouched gradient) are spread evenly; a
  stop's blend point more than 0.01 from 0.5 (and inside 0.01..0.99) adds a stop of the
  half-way colour at that point.
- **R24 [Pro, ProToPPTX, by counting control words in the maintainer's files]** The words
  come from the RTF by a SECOND RTF reader (`pptxrtf`), not the one the slides are drawn
  from, because PowerPoint can show more than the app draws. It reads: `\f \fs \fsmilli`,
  `\b \i`, colours with alpha (`\cf` with `\cssrgb`, `\csgray`, `\csgenericrgb` in
  `\expandedcolortbl`), underline (and its own colour) and strike, `\expnd \expndtw`,
  `\super \up`, alignment, indents (`\li \fi \ri`), `\sl \slmult \slleading \sa \sb`,
  tab stops, and lists (`\ls`, the marker in `{\listtext}`). Unknown control words are
  ignored, unknown `\*` groups skipped whole; text that is not RTF comes back as plain
  paragraphs. Twips / 20 = slide units; `\fs` is half points = half slide units. The text
  is counted in UTF-16 units with a paragraph break as one and a list marker as part of
  the text, so that the ranges ProPresenter keeps beside the RTF can be laid on it. A
  list marker (`\t1.\t`, tab-bullet-tab) becomes a bullet PowerPoint draws itself.
- **R25 [Pro]** Laid on the runs from `Graphics.Text.attributes`: capitalization (whole
  text and by range); `stroke_width` as an outline of `abs(stroke_width) / 100 * font
  size` in `stroke_color` (macOS counts it in percent of the size, negative for filled
  and outlined); the text's shadow; a gradient fill (whole, or by range: where there are
  ranges, the ranges are what is read, since ProPresenter writes a whole-text fill both
  ways); `custom_attributes` ranges are split into runs at their ends.
- **R26 [Own]** Title case and start case, which PowerPoint has no setting for, are put
  into the words (each word's first letter upper-cased; a word starts after white space)
  and the setting cleared. All caps and small caps become PowerPoint's own.
- **R27 [Pro, measured by ProToPPTX against ProPresenter's exported slides]** The text
  area starts 5 slide units inside each margin: insets = margins + 5 on all four sides.
  Vertical alignment maps top/middle/bottom. `scale_behavior` scale-down (and up-down)
  becomes PowerPoint's "shrink text on overflow" with the factor the words need to fit
  (`pptx::shrinkFactor`, by laying them out); adjust-container-height becomes "resize
  shape to fit"; scale-up is noted and shown at its own size. A text `transform` other
  than none on text of more than one paragraph is noted and shown as written. Chords are
  noted and left out.
- **R28 [Pro, measured by ProToPPTX 2026-10-18 with PowerPoint 16 for Mac; true to
  within 4 px of a 1080 px slide]** Where lines fall (`TextFit` in `pptxwriter.cpp`;
  must be matched exactly):
  - ProPresenter: line pitch = the font's own line height (about 1.2 x size for
    Helvetica, 1.22 CMG Sans, 1.14 Georgia) x the paragraph's multiple, extra space BELOW
    each line; first baseline at the font's own ascent.
  - PowerPoint, given a percentage: pitch = 1.2 x size x percentage for ANY font; first
    baseline 0.9 x size x percentage down; a centred or bottom block's height is the sum
    of its lines' pitches less `0.4 x size x max(0, percentage - 1)` of the last line.
  - So for each paragraph, with `size` the largest run size, `natural =
    lineHeightRatio(font) * size`, and `pitch` = multiple x natural | exact value |
    max(at-least value, natural), plus extra leading:
    `percentage = pitch / (1.2 * size)`, always written (never left to PowerPoint's
    default, which differs from macOS by a few pixels).
  - `shift = pro_first_baseline - powerpoint_first_baseline`, each computed for the
    box's vertical alignment over `available = height - top inset - bottom inset`, the
    PowerPoint height also adding `spaceBefore` of all but the first paragraph and
    `spaceAfter` of all but the last. The top inset grows by `shift` and the bottom
    shrinks by it (an inset may go below zero; PowerPoint keeps it).
- **R29 [Pro, a fault ProToPPTX met 2026-10-19]** PowerPoint offers to "repair" a deck
  with any value out of the standard's range. RTF's `\li-100` (seen in the maintainer's
  files) must not be written as a negative `marL`: the box's left inset moves left by the
  furthest any line reaches (`hang`), and every paragraph's margin and tab stops move
  right by the same. Clamps written: font size 1..4000 pt; `spcPct` 0..13,200,000;
  `spcBef/spcAft` up to 158,400; `spc` -400,000..400,000; line width 0..20,116,800 EMU;
  list start 1..32,767; shadow blur and distance never negative (a negative distance
  turns the direction by 180). `pptx::outOfRange(xml)` is a lint for exactly these, used
  by the tests.
- **R30 [Own]** Units (`Units`): the PowerPoint slide is always 6,858,000 EMU (7.5 in)
  tall and as wide as the deck's shape; `emuPerUnit = 6858000 / deck height`; points =
  units x emuPerUnit / 12700 (so size 72 on a 1080 slide is 36 pt); font sizes in
  hundredths of a point; angles in 60000ths of a degree mod 21,600,000; fractions in
  thousandths of a percent. Superscript is `baseline="30000"`, subscript `-25000`, any
  other baseline offset `offset / size`.
- **R31 [Own]** Nothing on a slide uses the theme: every run carries `lang`, `sz`, `b`,
  `i`, fill, `a:latin` and `a:cs` typeface. A line break inside a paragraph (U+2028, or
  U+000B which slides ProPresenter itself made from a PowerPoint may hold) is an `a:br`.
  Text taken from a presentation is XML-escaped and the characters XML 1.0 cannot hold
  are dropped. A shape with words and no fill and no line is written `txBox="1"`.
- **R32 [Own, beyond ProToPPTX; measured 2026-10-28 on a demo the maintainer made]**
  Fills PowerPoint has no equal for become a PICTURE filling the letters
  (`a:blipFill` inside `a:rPr`) or the shape:
  - background blur: what is behind the element (colour under everything, background
    media or a video's still, the slide colour, shapes and pictures behind it; NOT other
    boxes' words), blurred. ProPresenter's `blur_amount` of 0.2648 measured as a Gaussian
    of standard deviation 6.9 slide units (6.8..7.1); the constant is 26 units per whole
    of the amount, taken as linear [GUESS beyond the one point]. `saturation` unset means
    1; a written one multiplies the colours' own [GUESS, none seen]. The blur is three
    box blurs of radius `round((sqrt(4*sigma^2 + 1) - 1) / 2)`, taken from a margin of
    `ceil(3*sigma)` round the box so edges blur with their neighbours; a picture blurred
    with sigma of 2 or more is stored at half size.
  - background invert: the same picture with colours inverted.
  - cut-out: the box keeps its own fill and the letters are filled with a picture of what
    is behind the box.
  - media fill (PowerPoint has this): the picture fitted to the whole box as the media's
    scale says, at no more than 1920 on the longer side; a video's still for a video.
  Each is noted in the report with its slides. That PowerPoint stretches a letters'
  picture over the text's box is a GUESS; LibreOffice draws such letters plain.
- **R33 [Pro, ProToPPTX]** Fonts. ProPresenter names a face by PostScript name;
  PowerPoint by a family (name-table ID 1, the "legacy" family of at most four faces)
  plus bold and italic switches. For an installed face the name table is read for IDs 1
  and 2 (Windows English names first, else Mac). If ID 2 is one of Regular, Bold, Italic,
  Bold Italic the face is written as family + switches; otherwise by its FULL name with
  both switches off ("Helvetica Neue Condensed Black", which PowerPoint for Mac lists as
  a font of its own). RTF's `\b` / `\i` mean "the bold (italic) face of this font's
  family, same width" and are resolved to that face first; a face already heavy (Black,
  Heavy) is not made bolder (ProPresenter writes `\b` with HelveticaNeue-CondensedBlack).
- **R34 [GUESS, the session's]** A face NOT installed is still named: family from the
  presentation's own font descriptions (`attributes.font` and `original_font` give name
  and family), else the PostScript name before its first hyphen; if the style part is one
  of (none, regular, roman, normal, plain, book, bold, italic, oblique, bolditalic,
  boldoblique), or `\b` is on and the style is not heavy (contains bold, black, heavy or
  fat), it is family + switches; otherwise family + the style spelt out with a space
  before each capital that follows a non-capital ("CondensedBlack" to "Condensed Black"),
  switches off. A MissingFont note names it once with every slide it is on.
- **R35 [Own]** Media (`MediaRegistry`): each medium goes into `ppt/media/` once, however
  many slides use it (`imageN.ext`, `mediaN.ext`). Pictures that are not PNG, JPEG, GIF,
  BMP or TIFF are converted to PNG; a picture's orientation tag is honoured. Videos and
  sound are copied in pieces at write time, stored not deflated. A video needs a still
  (PowerPoint will not open a deck whose video has none) and its length (to start by
  itself): both are made before the deck is written; a video with no still is noted and
  left out. Options: embed the video, a still only, or leave out.
- **R36 [Own]** A background picture goes in as the slide's own background (`p:bg`) when
  the option says so AND its shape is within 1 percent of the slide's (or it is set to
  Fill, when the overspill is cut by `a:srcRect` equally from both sides, or Stretch);
  set to Fit with another shape, and always for a video, it is a full-slide picture at
  the back named "Background" or "Background (carried over)". A background video loops.
  Videos start by themselves through the timing tree PowerPoint itself writes (node ids
  numbered in the order written, the first `afterEffect`, the rest `withEffect`,
  `repeatCount="indefinite"` for a loop, `mute="1"` when muted).
- **R37 [Own]** Notes: a slide's notes RTF is read to plain text (U+2028 to a line feed,
  trimmed) into speaker notes when the option is on; the notes master and its theme are
  written only if some slide has notes. Sections: one per group occurrence in play order
  (an unnamed group is "Untitled"), written only if at least one group has a name other
  than "Group" (any case); as the PowerPoint 2010 section extension.
- **R38 [Own]** The fixed parts are the smallest PowerPoint opens without repairing: one
  master with no placeholders, one blank layout, the Office colour scheme with Helvetica
  Neue as both theme fonts, presProps, viewProps, tableStyles, core and app properties
  (creator and application "Simple Presenter"), `[Content_Types].xml` with a Default for
  each media extension used.
- **R39 [Own]** The file is written beside its destination and moved over it when whole.
  Zip entries: XML deflated, media stored, sizes and CRC in the local header (no data
  descriptors), dates left at zero so the same deck written twice is the same bytes; no
  ZIP64, an entry or archive of 4 GB or more is refused with a plain error.
- **R40 [Own]** The seven options are ProToPPTX's, kept in the app's settings (`pptx/*`)
  with the folder last exported into: carryBackgroundForward (on), skipDisabledSlides
  (on), includeNotes (on), groupsAsSections (on), followArrangement (on),
  backgroundPlacement (slideBackground | pictureAtBack), videos (embed | stillOnly |
  leaveOut). The file offered is the presentation's name with characters a file name
  cannot have replaced by "-", plus `.pptx`, in the folder last used or Documents.
- **R41 [Own]** One export at a time, on its own thread; progress 0..1 over slides and
  media; Stop ends it with no file written; at the end a report: slides written, path,
  and the notes merged by message ("slide 3", "slides 2, 5 and 9"). The log gets an
  "export" line. Not carried and not said: transitions, builds, Media Inspector settings
  beyond scale and crop, live video, web content, timers.

### D. Import PowerPoint (`.pptx` to an editable presentation)

- **R42 [Own; ProPresenter has File > Import > PowerPoint as Presentation since 21, with
  or without backgrounds since 22, but what it makes of each thing was NOT looked at]**
  Only `.pptx` (by name, any case). `.ppt` is not a zip and is refused as not a
  PowerPoint file. Importing "as images" was asked for and then dropped by the maintainer
  ("Skip importing as images", 2026-11-09): do not build it.
- **R43 [Pro = ECMA-376]** Reading (`pptxread`): `ppt/presentation.xml` gives the slide
  list (in order, by relationship), the slide size and the sections (p14 extension).
  Lengths: EMU scaled so the slide is 1080 units high (a 4:3 deck is 1440 wide; a point
  is 2 units on a 7.5 in slide). A shape's look is settled from the most particular to
  the most general: the shape, the layout's placeholder it stands in (matched by `idx`
  first, then by type; a placeholder with no type is a body one), the master's, the
  master's text styles (title/body/other by level), the presentation's default text
  style. Theme colours go through the colour map with lumMod/lumOff/tint/shade/alpha
  applied. Font size is 18 pt where nothing says.
- **R44 [GUESS, marked in code]** Tint and shade are a straight blend towards white or
  black (the standard does not say it in plain words). The shape style's font colour
  (`p:style` fontRef) is taken AFTER the shape's and placeholders' list styles and BEFORE
  the master's, because PowerPoint draws a new rectangle's words in the theme's light
  colour though the master says dark.
- **R45 [Own]** What is read: shapes (rect, roundRect with `adj` of the shorter side,
  default 16667; ellipse; polygons for triangle, diamond, parallelogram, trapezoid,
  pentagon, hexagon, octagon, homePlate, chevron, arrows, stars; `custGeom` by its
  corners, curves straightened and noted; any other preset as a rectangle, noted); fills
  (solid, gradient, picture; pattern as its colour; none); lines (a line with no width
  is 9525 EMU; preset dashes); `outerShdw`; `softEdge`; pictures (`srcRect` crop in
  thousandths of a percent, `alphaModFix`, flips, rotation); videos; groups (their
  transform, rotation included, applied to children); backgrounds (`bgPr` or `bgRef`:
  colour, gradient, picture); notes; hidden slides; text bodies (insets, anchor, wrap,
  `normAutofit` with `fontScale` applied to the sizes and `lnSpcReduction`, `spAutoFit`),
  paragraphs (alignment, `lnSpc` as percent or points, bullets by character or autonumber
  inherited through the chain, levels), runs (font, size, b, i, u, strike, colour, `spc`,
  baseline, caps, outline, highlight, gradient fill).
- **R46 [Own]** A placeholder with nothing typed into it shows nothing in a slide show
  and is left out. Left out and NOTED with the slides: tables, charts, SmartArt, embedded
  objects (`graphicFrame`), connectors and lines, sound, transitions, animations (every
  object is shown as it is after its animations), vertical text (shown horizontal), a
  picture cut to a shape (shown whole), a tiled picture (stretched).
- **R47 [Pro, the same measurements as R28]** Line spacing given as a percentage becomes
  ProPresenter's multiple `1.2 * percentage / lineHeightRatio(font)`; text PowerPoint
  shrank is given at the size it drew.
- **R48 [Own]** Media is extracted from the zip into a temporary folder that lives as
  long as the read result, then copied by the maker.
- **R49 [Own; GUESSES marked]** Making (`pptxmake`), slide by slide into a NEW
  presentation (R3's functions; `proconvert::applyChanges` with the same property names
  the editor uses, so "a presentation made here is one the editor could have made"):
  - Every slide is 1920 x 1080. A deck of another shape is fitted whole at one scale and
    centred (`scale = min(1920/w, 1080/h)`, offset to centre): a 4:3 deck has 240 clear
    each side. Every frame, stroke width, shadow offset and radius, font size and letter
    spacing is multiplied by that scale.
  - Background colour to `draws_background_color` + `background_color`; a gradient to a
    full-slide rectangle element at the back named "Background" (first and last stop
    only, angle converted, radial as angle 0); a picture or video to a MEDIA ACTION on
    the cue, layer Background (the maintainer's choice, 2026-11-09; it mirrors the
    export's default), scale Stretch when the deck is the slide's shape within 1 percent,
    else Fit. With "leave out the slides' backgrounds" none of the three is kept [GUESS
    that ProPresenter 22's switch leaves colours out as well as pictures].
  - The deck's items are back to front and are added in REVERSE, since ProPresenter lists
    elements front to back.
  - A shape with words, no fill, no line and rectangle geometry is a text element
    (`makeTextElement`); anything else is a shape element (rectangle, ellipse,
    roundedRectangle), with words if it has them [GUESS that this is where ProPresenter
    draws the line; in its files the two are one kind of thing]. A polygon is written as
    a closed custom path on the unit square, each point with both control points equal to
    itself. Names are made unique on the slide ("Name 2"). Rotation normalised to 0..360.
  - Fill colour or two-stop gradient or picture (scale Stretch); stroke; shadow (angle
    `(360 - direction) mod 360`); soft edge to feather radius `softEdge / min(w, h)`
    clamped 0..0.5; roundness = corner fraction clamped 0..0.5; opacity.
  - Text: margins = insets - 5 (never below 0 left and right); top and bottom moved
    together by `firstLineShift` (the reverse of R28: `powerpoint - pro`), ONLY when the
    first paragraph was given a line spacing; if a top or bottom margin would go below 0
    the frame grows that way instead and the margin is 0. Vertical alignment; shrink to
    fit becomes scale-font-down. Words not set to wrap are noted (they may wrap).
  - Paragraphs: alignment; line spacing as a multiple (`round(value * 240)`, RTF's
    `\slmult`), exact (negative twips) or at-least (twips). A bulleted or numbered
    paragraph gets its marker written into its words as a first run in the first run's
    style: the bullet character (U+2022 if none), or the number in the scheme (arabic,
    alpha upper or lower, roman upper or lower up to 99; ending `.`, `)`, `(n)` or plain)
    plus a space; numbering continues across consecutive numbered paragraphs, else starts
    at `startAt`. Space before and after paragraphs is dropped and noted.
  - Runs: font name and family, size (at least 1), bold, italic, underline, strike,
    letter spacing, superscript, capitals, fill colour (a gradient becomes its first
    colour, a picture fill white, both noted), outline. Highlights are noted and left
    out. A run's SHADOW is silently not carried (see section 9).
  - A picture is a rectangle shape element filled with the file, scale Stretch, flips,
    crop converted to pixels of the file's natural size; a video the same with its scale
    and loop, and a note if PowerPoint played it on a click (here it plays when the slide
    comes up).
  - Sections become groups by name (new UUID, empty hotkey, no colour); slides before the
    first section, and a deck with no sections, are a group with an empty name. A hidden
    slide is a cue with `isenabled` false [GUESS at ProPresenter's]. Notes become slide
    notes in the notes format, left aligned.
- **R50 [GUESS for the folder, Own for the rest]** Media is copied into
  `<workspace>/Media/Imported/<presentation's unique name>/` under the names it has in
  the file (`image1.png`), `-2`, `-3` appended on a clash, each medium once. That
  ProPresenter keeps imported media under `Media/Imported` is a guess from an empty
  folder of that name in a workspace ProPresenter made. The media element written is
  `workspace::mediaElement(file, workspace)` (Part 01: the path forms ProPresenter
  writes).
- **R51 [Own]** If the import is stopped or fails, nothing is left: the media folder made
  for it is removed, and ONLY if its path contains `/Media/Imported/` (a guard against
  deleting by a wrong path: keep an equal guard in a port).
- **R52 [Own]** The panel: before importing it shows what the file holds from the slide
  list alone (`glanceAt`: name, slide count, shape), the one switch (leave out
  backgrounds, kept in settings as `pptxImport/leaveOutBackgrounds`), the library and
  the optional playlist (R15), Import, then progress and Stop, then what was made and
  the notes by slide. The presentation is opened in its library and the log says what
  came in. One import at a time; a second start while busy is refused.
- **R53 [GUESS, the session's, about what ProPresenter does on a drop]** A `.pptx`
  dragged from the file manager onto a library imports AT ONCE into that library with
  nothing asked; onto a playlist, into the library of the last import (saved, else the
  open one, else the first) and added to that playlist; the backgrounds switch as last
  set. Several files come in one after another (the panel shows "(n of N)" and a line of
  outcome for each, notes prefixed with the file's name); files that are not `.pptx` are
  counted as left out; a file that cannot be read is a failed line; Stop clears the
  queue; a drop while busy is refused with a notice. `PowerPointImport.filesAmong(urls)`
  answers by name and by the file being there, and is asked as the pointer moves, so it
  is cached per set of files.

## 2. ProPresenter's files it reads and writes

Written (always as a new file in a library folder, never an edit of an existing one):

- `Libraries/<library>/<name>.pro`: `rv.data.Presentation` (presentation.proto) with
  `name`, `uuid`, `application_info`, `last_modified_date`, `ccli` (song_title,
  artist_credits, author, publisher, copyright_year, song_number, display), `music`
  (original and user `MusicKeyScale`), `cue_groups` (group uuid, name, hotkey;
  cue_identifiers), `cues` (uuid, isenabled, actions: the slide action with
  `PresentationSlide.base_slide` (size, draws_background_color, background_color,
  elements) and `notes`; a media action for an imported background with `layer_type`
  LAYER_TYPE_BACKGROUND, an empty `audio`, and the media `element`).
- Elements: `Slide.Element.element` (`Graphics.Element`): uuid, name, bounds, rotation,
  opacity, path (shape type, rounded_rectangle.roundness, points with q0/q1, closed),
  fill (enable; color | gradient | media), stroke, shadow, feather, text (rtf_data,
  attributes, margins, vertical_alignment, scale_behavior). All through `proconvert` so
  the defaults ProPresenter writes are present.
- `Media/Imported/<name>/<files>`: copies of a deck's pictures and videos.
- `Media/...` and `Libraries/<library>/*.pro` from a `.proplaylist`, and the playlist
  document merged into the playlists file by `PlaylistFile::importPlaylists` (Part 01).

Read: the presentation being exported (the fields of R19 to R27, plus
`Media.url` or, where that is empty, `image|video|audio.file.local_url`: a presentation
from a database workspace has no URL on the media itself [Pro, ProToPPTX]); the theme
document for dressing (Part 13); nothing else.

Traps:

- A media item with no type properties at all exists in the maintainer's files; its kind
  is then taken from the file's ending (lists in `kindOf`). Live video and web content
  are not files and are skipped.
- Elements ProPresenter made from a PowerPoint slide say opacity 100 for opaque; its own
  say 1 [Pro, ProToPPTX]. The exporter clamps to 0..1.
- protoc's text form prints `isEnabled` for a cue's flag, and omits a media action's
  `layer_type` when it is the default 0: tests that decode the file must expect that.
- Nothing here ever edits an existing `.pro`, so the "keep every unknown field" rule is
  met trivially; but the export READS with the generated classes, and must not write the
  presentation back.

## 3. How the Linux app does it

Files:

| File | What it holds |
| --- | --- |
| `src/songimport.h/.cpp` | Text file reading; `Credits`; `build()` (sections to a presentation); `importFile` (ChordPro); `importLyrics` (SongSelect, with theme dressing) |
| `src/songselect.h/.cpp` | `parse()` and `isLabel()`: SongSelect's lyrics text to title, credits and sections. Plain, no file access |
| `src/chords.h/.cpp` | `parseSong()` (ChordPro) and `slidesOf()`; the rest is Part 14 |
| `src/playlistimport.h/.cpp` | `PlaylistImport::unpack`, `presentationsHere`, `summary` for `.proplaylist` |
| `src/pptxdeck.h/.cpp` | The Deck model, `Options`, `Note`, `NoteCollector`, `placing()` |
| `src/pptximport.h/.cpp` | Presentation to Deck for the EXPORT (the name is ProToPPTX's "ProImporter"): PlayOrder, MediaLayers, Backdrop, ElementMapper, `backgroundEffect` |
| `src/pptxrtf.h/.cpp` | The export's fuller RTF reader, and `bulletFromMarker` |
| `src/pptxfonts.h/.cpp` | A face by PostScript name through Fontconfig; name-table IDs 1 and 2 read from the font file; Office's family and switches |
| `src/pptxtext.h/.cpp` | Text laid out with Qt to measure it: `layoutLines`, `lineHeightRatio`, `shrinkFactor`, `fontOf` |
| `src/pptxwriter.h/.cpp` | Deck to `.pptx`: Units, MediaRegistry, TextFit, FixedParts, SlideXml, `writeDeck`, `outOfRange` |
| `src/pptxzip.h/.cpp` | `PptxZipWriter` over zlib |
| `src/pptxexport.h/.cpp` | `PptxExport`, the QML singleton: options, suggested file, start/stop, progress, the finished report |
| `src/pptxxml.h/.cpp` | `XmlNode`, a small tree over `QXmlStreamReader`, names without prefixes |
| `src/pptxread.h/.cpp` | `.pptx` to Deck for the IMPORT: package and relationships, colours, placeholders and style chain, preset outlines, shapes, text, pictures, notes; `glanceAt`, `isPowerPointFile` |
| `src/pptxmake.h/.cpp` | Deck to presentation and media files: `buildPresentation`, `makePresentation` |
| `src/powerpointimport.h/.cpp` | `PowerPointImport`, the QML singleton: describe, filesAmong, start/stop, progress, report, the one setting |
| `qml/ImportSong.qml` | The ChordPro import panel (file, lines per slide, library) |
| `qml/ImportLyrics.qml` | The SongSelect panel: lines field, theme button, library and playlist boxes; Return imports, Esc closes |
| `qml/ImportPowerPoint.qml` | The PowerPoint import panel with its queue for dropped files |
| `qml/ExportPowerPoint.qml` | The export panel: options, Export, progress, report, Show in Folder; behind a Loader |
| `qml/NewPresentation.qml`, `qml/Main.qml` | The `+` menu rows, the file dialogs, `importLyrics(...)`, `importedPowerPoint()`, `dropPowerPoint(...)`, `powerPointAmong(urls)` |

Flow, songs: QML calls `Catalog.describeLyrics(text)` / `describeLyricsFile(path)` to
show what was found, then `Catalog.importLyrics(...)` (or the ChordPro equal), which runs
`songimport` and returns the new path or an error sentence; Main.qml then adds to the
playlist, browses and opens. A song is a few kilobytes, so this runs where it is called.

Flow, export: `PptxExport.start(file, workspace, arrangement, destination)` puts one job
on its OWN thread pool of one thread. The job reads the `.pro`, runs
`pptx::importPresentation` with an `ImportContext` of two functions (find a media file
from a URL as the app finds media; a video's still and length through the app's video
frame reader), then `pptx::writeDeck` with a progress function that also carries Stop
(a shared atomic flag). Results cross back to the GUI thread as one map
`{ok, error, path, name, slides, notes:[{message, slides}]}`.

Flow, import: `PowerPointImport.start(file, workspace, library)` the same way:
`pptx::readDeck` (progress per slide), then `pptx::makePresentation` (progress per
medium copied), then the same shape of result map.

Nothing of this part runs on the thread that draws except the panels themselves and the
small synchronous song import. The export's font lookups are cached behind a mutex
because they run on the worker.

## 4. Why it is the way it is

- **A new file is built from a known-good start, never from a copied template**
  (2026-10, the chord editor round, carried into every importer). Every importer starts
  from `proconvert::newPresentation` and adds cues and elements with the editor's own
  functions, which ProPresenter has opened the output of. It is still a GUESS, said in
  three headers, that ProPresenter opens a presentation made by the song importers or
  the PowerPoint importer: none had been opened in ProPresenter when this was written.
- **SongSelect import** (asked 2026-11-07, released in 0.125): title first line, group
  names before blocks, lines per slide default 2, a theme defaulting to the last used, a
  library and optional playlist defaulting to the last selected: all the maintainer's
  words. Built from ONE example file. Guesses told to the maintainer and not answered:
  the label list; empty-label blocks dropped; the year not repeated in the publisher.
  Clipboard trap in tests: on the nested test desktop a clipboard set with no input event
  is gone by the next turn of the event loop, so it is read in the same step.
- **Export to PowerPoint** (asked 2026-10-28, released as 0.118 on 2026-10-29) is a C++
  port of the maintainer's own Mac app ProToPPTX (MIT), part names kept so the two read
  side by side. What ProToPPTX measured is the valuable part and is in the rules above:
  the 5-unit pad, the element order, the line pitch and first-baseline model of
  PowerPoint, the Office naming of fonts, the `marL` repair. Measured here in addition:
  the blur (0.2648 = sigma 6.9; the capture needed a colour fit, gain about 0.955 and
  offset about 2, before the comparison held), saturation unset = 1, cut-out = letters
  show what is behind the box, media fill = picture over the whole box, a gradient at
  angle 245 red to cyan reading as ProToPPTX reads it.
- The maintainer on the blur: "don't die on a hill getting blur to match perfectly - just
  in the same ballpark as pro is fine". Do not tune it further.
- Checked at the time: all 100 presentations of a real workspace (1,947 slides) exported
  with the lint clean; LibreOffice opens the decks. The benchmark was level (nothing of
  the export runs in a click).
- A finding left alone on purpose: ProToPPTX's +5 padding means the app's own drawing of
  text is 5 units off ProPresenter's. Not changed; the maintainer's call. A port's text
  drawing (Part 02) should settle this on purpose rather than inherit it by accident.
- **Import PowerPoint** (asked 2026-11-09, released as 0.132 on 2026-11-10; the drop in
  0.134 on 2026-11-11). The maintainer's two choices: backgrounds become the cue's
  background media; files go under `Media/Imported/<presentation name>/`. "As images" was
  dropped by them after hearing what a renderer would need (LibreOffice plus pdftocairo
  worked here: 10 s a deck, 0.13 s a slide). Fidelity was checked by importing a deck
  this app had exported (25 slides) and comparing with LibreOffice's drawing of it.
- **No XML or zip library**: the app links Qt Core's stream reader and zlib already, and
  the maintainer's rule is no new dependency without agreement. A tree of sixty lines
  over the stream reader replaced Qt's Xml module; the writer writes XML as text because
  each part's shape is fixed by the standard and a string can be asserted in a test as it
  will be in the file.
- **Dead ends, do not repeat**: writing PowerPoint's default line spacing (always write a
  percentage); writing a negative `marL`; trusting a video without a still; a second
  helper of the same name in the test runner (it broke 75 tests); looking up a long
  menu's row once (it moves after the menu scrolls: look twice).
- Test trap worth keeping: the import writes under `Media`, and the test fixtures'
  `Media` is a LINK to real media, so the test's preparation replaces the link by a real
  folder (unlinking the link only) before the app runs.

## 5. What is Qt's or Linux's and does not carry over

- **Fontconfig** (`pptxfonts`): finding the font FILE for a PostScript name, so that its
  `name` table can be read for IDs 1 and 2, and finding the family's bold or italic face
  of the same width. The parsing of the name table (`legacyNames`, `nameTable`, incl.
  `.ttc` collections) is plain bytes and carries over.
- **Qt text layout** (`pptxtext`): `QTextLayout` with the faces the app draws slides in
  (`fontFor`, Part 02) gives each line's baseline and the height, for `shrinkFactor` and
  `TextFit`. A port uses ITS OWN slide text layout here, so that a box measures as the
  port draws it.
- **QImage/QImageReader/QPainter**: picture sizes and orientation, conversion to PNG,
  drawing the Backdrop (colour, pictures, shapes; no text) and the box blur.
- **FFmpeg through the app's video frame reader**: a video's still and its length.
- **QColorSpace**: `\csgenericrgb` colours to sRGB in the RTF reader.
- **QXmlStreamReader**, **zlib**, **QSaveFile-like write-beside-and-rename**,
  **QTemporaryDir**, **QThreadPool** of one thread, **QSettings**.
- Nothing of PipeWire, ALSA, X11, Wayland, VA-API or D-Bus is used by this part.

## 6. Building it again: Apple

Everything in section 1 is logic over bytes and strings; write it in the shared Swift
core, with no UI imports, and port the unit tests first.

- Text files: `String(data:encoding:.utf8)` then `.isoLatin1` on failure. Regular
  expressions: `NSRegularExpression` or Swift `Regex`, case-insensitive (known).
- XML reading: `XMLParser` (Foundation, both platforms; known) building the same small
  tree, with `shouldProcessNamespaces = true` so local names and namespace URIs arrive
  separately. `XMLDocument` is macOS only: do not use it in the core.
- XML writing: strings, as here.
- Zip: Foundation has no public zip API (to check for the current SDK; none known). Two
  roads: (a) the app's own small reader and writer (the local-header reader of Part 01
  and this part's stored/deflated writer) over the Compression framework's raw deflate
  (`COMPRESSION_ZLIB` is raw DEFLATE, which is what a zip entry holds; known) or over
  the system `libz` (`import zlib`, on both platforms and allowed in the App Store;
  known), with CRC-32 from `zlib.crc32`; or (b) ZIPFoundation (MIT), a dependency the
  maintainer would have to agree to. Road (a) is a few hundred lines and keeps the
  ZIP64-quirk handling in the app's hands: recommended.
- Fonts: this is the native case. `CTFontCreateWithName(postScriptName)`; the legacy
  names by `CTFontCopyName(font, kCTFontFamilyNameKey / kCTFontStyleNameKey)` give the
  typographic ones, so read the `name` table itself with
  `CTFontCopyTable(font, kCTFontTableName)` and reuse the byte parser (to check that IDs
  1 and 2 come out as Office wants; ProToPPTX's FontCatalog already does this in Swift
  and is the maintainer's own, MIT: read it first). Bold/italic of the same family and
  width: `CTFontCreateCopyWithSymbolicTraits`.
- Measuring text: the port's own Core Text layout (Part 02). On a Mac this is the layout
  ProPresenter itself uses, so `TextFit` gets the measurements ProToPPTX had, which the
  Linux app could only approximate.
- RTF for the export: keep the port of `pptxrtf` (plain bytes). `NSAttributedString`
  could read Cocoa RTF natively on both platforms, and ProToPPTX may do so (to check),
  but the ranges ProPresenter keeps beside the RTF are counted in UTF-16 units with list
  markers included, which the hand reader guarantees.
- Pictures: ImageIO (`CGImageSource`) for size, orientation and conversion to PNG; Core
  Graphics for the Backdrop; a Gaussian blur by `vImage` or Core Image `CIGaussianBlur`
  (its radius parameter is the sigma: to check) in place of three box blurs. Video still
  and duration: `AVAssetImageGenerator` and `AVAsset.load(.duration)`.
- Threads: a `Task` or an actor with one export and one import at a time; cancellation
  by `Task.isCancelled` checked where the progress function is called now.
- Sandbox (App Store): the exported file's place comes from `NSSavePanel` /
  `fileExporter`, which grants the write; "the folder last exported into" must be kept
  as a security-scoped bookmark or simply not reopened silently; Show in Folder is
  `NSWorkspace.activateFileViewerSelecting` (allowed). Imported files come from
  `NSOpenPanel`, `fileImporter` or a drop, each of which grants read access to that file
  only: copy what is needed while the access is open (`startAccessingSecurityScoped
  Resource`). Writing into the workspace's `Media/Imported` needs the workspace folder's
  own bookmark (Part 01).

### On the iPad

- Keep: importing a SongSelect lyrics file or clipboard text, a ChordPro file, a `.pptx`,
  and a `.proplaylist`, all through the Files picker (`UIDocumentPickerViewController` /
  `fileImporter`) and by drop from another app in Split View. These are how a show gets
  onto an iPad that has no editor, so they matter more there than on the desktop. My
  view: the session's guess is right, and I would add the `.proplaylist` import as the
  most useful of the four.
- Simplify: one sheet per import with the same fields; no drag onto a particular library
  row needed in the first form (a drop anywhere opens the sheet with the last library).
- Leave out: Export to PowerPoint. If it is wanted later it is a share sheet
  (`UIActivityViewController`) on a file written to the temporary folder; the core is
  shared with the Mac, so the cost is the UI and the memory of embedding videos.
- Mind memory: a deck with large videos must be copied in pieces, never read whole, as
  the writer already does.

## 7. Building it again: Windows

- Text files: `File.ReadAllBytes`, then a strict `UTF8Encoding(false, true)` and
  `Encoding.Latin1` on the exception. `System.Text.RegularExpressions` with
  `RegexOptions.IgnoreCase | CultureInvariant`.
- XML reading: `System.Xml.XmlReader` building the same small tree (or `XDocument`,
  which is in the box and gives local names and namespaces directly; the tree is small
  enough that LINQ to XML is fine). Writing: strings, as here; or `XmlWriter` if
  preferred, but keep the output byte-stable for tests.
- Zip: `System.IO.Compression.ZipArchive` reads and writes, with `CompressionLevel
  .NoCompression` for media and `Optimal` for XML (known). Two cautions: it stamps
  entries with a date (set `LastWriteTime` to 1980-01-01 to keep decks byte-identical),
  and its tolerance of the ZIP64 quirk in ProPresenter's bundles is to check on a real
  `.proplaylist`; if it refuses, port the local-header reader.
- Fonts: DirectWrite. `IDWriteFontSet` filtered by
  `DWRITE_FONT_PROPERTY_ID_POSTSCRIPT_NAME` finds the face (Windows 10 and later;
  to check through the chosen binding); `IDWriteFontFace::TryGetFontTable` with the tag
  `name` gives the table for the byte parser; `DWRITE_INFORMATIONAL_STRING_WIN32_FAMILY_
  NAMES` and `..._WIN32_SUBFAMILY_NAMES` are name IDs 1 and 2 directly (to check), which
  may make the parser unnecessary on this platform. On Windows the Office fonts are
  present and most Mac fonts are not, so R34 (naming a face that is not installed) is the
  common path: test it well.
- Measuring text: the port's own DirectWrite layout (`IDWriteTextLayout::GetLineMetrics`
  gives each line's height and baseline).
- Pictures: Windows Imaging Component (`BitmapDecoder`) for size, orientation and PNG
  encoding; Win2D or Direct2D for the Backdrop, with `GaussianBlurEffect` (its
  `BlurAmount` is the standard deviation in DIPs: to check). A video's still and length:
  Media Foundation's source reader, or `MediaClip` / `MediaComposition.GetThumbnailAsync`.
- Threads: `Task.Run` with a `CancellationToken`; results to the UI by the dispatcher.
- Paths: build `Media/Imported/<name>/` with `Path.Combine`, and keep R51's guard by
  comparing normalised full paths, not by looking for a `/`-separated substring. A
  presentation name can hold characters Windows forbids in a folder name (`< > : " / \ |
  ? *`, trailing dots and spaces, reserved names): the unique-name function of Part 01
  must make both the `.pro` name and this folder name safe.
- Settings: wherever the Windows app keeps its own (not ProPresenter's files).

## 8. Tests that hold it

Unit tests (plain, port almost line for line):

- `tests/unit/tst_songselect.cpp`, 7 cases with made-up words: the layout of the file
  (title, labelled blocks, footer); labels by `isLabel` (names, numbers, letters, case);
  a block with no label; a label with nothing under it dropped; the footer's authors,
  number, year and publishers one a line; words pasted with no footer; BOM, CRLF and CR.
- `tests/unit/tst_pptx.cpp` with `pptxfixtures.*` (the fixtures are in their own file
  because the meta-object compiler chokes on multi-line raw strings with quotes: a Qt
  matter only). About 20 cases: the zip writer (entries, stored and deflated, CRC,
  readable back); `placing()` for fit, fill and stretch; the RTF reader (fonts, sizes,
  colours with alpha, indents, spacing, tabs, lists and `bulletFromMarker`); the name
  table (`legacyNames`, Windows names before Mac); Units; `TextFit`; `outOfRange` on
  good and bad parts; play order with and without an arrangement; media layers carried
  forward and cleared; `backgroundEffect` (blur and invert); a whole small presentation
  exported and its parts read back as text; then, for the import, a hand-made `.pptx`
  built with the app's own zip writer and read to a Deck (placeholders inheriting from
  layout and master, theme colours, sections, hidden slides, backgrounds), a Deck made
  into a presentation (groups, elements, margins, media action), and
  `isPowerPointFile`. With the environment variable `PPTX_PRESENTATION` set, one case
  exports that real file read-only: how the 1,947-slide check was run.
- `tst_chords.cpp` (Part 14) holds `parseSong` and `slidesOf`.

Scripted tests:

- `tests/ui/t/lyrics.qml` (on the Act workspace): the `+` menu's rows; the panel opened
  from a file and from the clipboard; lines per slide, the theme picker, library and
  playlist remembered; the import; then, outside the app, the two `.pro` files made are
  decoded and their groups, slide count, `ccli` block and theme dressing checked.
- `tests/ui/t/pptx.qml`: the menu row on a presentation, the panel, the options kept, an
  export run to the end, the zip's entries and the text of a slide part read back
  through a test hook (`zipEntries`, `zipText`), the report.
- `tests/ui/t/pptximport.qml`: a deck made by the runner (python `zipfile` and a tiny
  PNG); the panel's description; an import; the slides shown and PIXELS of the output
  checked (a background colour, a picture); the notes of what was left out; the drop on a
  library and on a playlist with several files and one that is not a `.pptx`; then the
  `.pro` decoded.
- `tests/ui/t/playlistimport.qml`: a `.proplaylist` unpacked; the ask to replace
  presentations already there; what was kept and replaced.

Self-test pictures and benchmark lines: none touch this part (nothing of it runs at a
slide change). After any change here the self-test pictures must be unchanged.

What a port should test first, in order: `songselect.parse`; `parseSong` + `slidesOf`;
`build` (decode the result and compare field by field with the Linux app's); the zip
writer and reader round trip; `Units`; `TextFit` with fixed line metrics injected; the
RTF reader; `outOfRange`; then a whole export and a whole import.

Good shared test vectors (all can be made from made-up words and drawn shapes, so they
can be public):

1. Lyrics texts and ChordPro texts with the expected sections, credits and slide split,
   as JSON.
2. The `.pro` each makes, as protoc's decoded text, with UUIDs and dates masked.
3. A Deck as JSON and the XML of each part `writeDeck` makes of it (byte-stable: dates
   are zeroed, except `docProps/core.xml` which holds the time of writing).
4. `TextFit` inputs (paragraph sizes, line-height ratios, multiples, alignment, laid
   line baselines) and the expected percentages and shift.
5. A small hand-made `.pptx` and the Deck `readDeck` gives, as JSON; then the `.pro`
   `makePresentation` gives, decoded.
6. RTF snippets and the paragraphs and runs `readRtf` gives.

## 9. Open questions and guesses

- Does ProPresenter open a presentation made by the song importers and by the PowerPoint
  importer, and keep it whole on saving? Not yet tried in a real ProPresenter. First
  thing to try on the Mac, which has one.
- SongSelect: built from one file. The label list, dropping a label with nothing under
  it, the year not repeated in the publisher, `display` off for words with no footer:
  all the session's guesses, told and unanswered. ProPresenter's own SongSelect import
  window was never watched; on the Mac it can be, and its output decoded and compared.
- ChordPro: whether ProPresenter numbers verses and leaves the first chorus unnumbered is
  the app's own choice, not ProPresenter's.
- Export: rotation taken as clockwise; Fill and Input media layers taken as Background;
  foreground media shown with its own slide only; crop insets in natural pixels; roundness
  1 as fully round; the blur linear in its amount; saturation as a multiplier; a missing
  face's full name spelt from its PostScript style; PowerPoint stretching a letters'
  picture over the text box. Where the space of an exact or at-least line height goes,
  and whether space before the first and after the last paragraph counts, are guesses in
  `pptxtext.h`.
- The export measures ProPresenter's lines with the app's own layout, not macOS's. On
  the Mac port this guess goes away; on Windows it stays, with DirectWrite's metrics.
- Import: `Media/Imported` as ProPresenter's convention; a hidden slide as a disabled
  cue; "without backgrounds" leaving colours out too; text box against shape; tint and
  shade as a straight blend; the fontRef order; a drop importing at once and a playlist
  drop going to the last import's library.
- Not built, and noted as ideas only: transitions mapped (PowerPoint's fade to
  Dissolve); tables, charts, SmartArt; `.ppt`; "as images"; a `.pptx` dropped on the
  presentations list or on the slides.
- Found while reading, for the maintainer: in `src/pptxmake.cpp` a run's shadow sets a
  flag (`m_shadowed`) that nothing reads, so a text shadow from PowerPoint is dropped
  with no note, while every other thing left out is said. Either a note or the shadow
  itself (the text element has one shadow for the whole box) is wanted.
- The app's own text is 5 units off ProPresenter's (the pad ProToPPTX measured). Left
  alone on purpose on Linux; the ports should decide it on purpose (Part 02).
- A port should confirm with the maintainer before adding any zip or XML library; the
  page assumes none.
