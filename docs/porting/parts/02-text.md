# Part 02: Text: reading it, formatting it, laying it out and drawing it

The words on a slide. ProPresenter keeps each text box's words as Cocoa-dialect RTF with a
record of attributes beside it; this part turns that into a model of paragraphs and runs
(`RichText`), finds the fonts it names, lays it out in slide units so that a line breaks
after the same word in a thumbnail as on a 4K output, and draws it from glyph outlines so
that it can be outlined, shadowed, filled with a gradient, a picture, a blur or an invert,
scrolled, and (for a running timer) redrawn a digit at a time. It also holds the Text
button's popover, which formats the words of many slides at once, and the one case where
RTF is edited in place byte for byte (stand-ins on a line of chords alone).

Not here: the element map as a whole and shapes (Part 03), linked text and what a stage box
shows (Parts 04, 10), chords (Part 14), the editor and its Text tab's plumbing (Part 13),
PowerPoint's own text path `pptxtext`/`pptxrtf` (Part 15), FrameClock (Part 06).

## 1. What it does: the rules

Units. All text lengths are **slide units**: the slide's own coordinates (usually 1920 x
1080), which are also the points ProPresenter measures text in. `unit` = output pixels per
slide unit. Layout never happens in pixels.

### The model

- **R1 [Own]** `RichText` = paragraphs; a paragraph = `alignment`, `lineHeight`,
  `lineHeightIsMultiple`, runs; a run (`TextRun`) = `text`, `fontName` (PostScript name, as
  the file has it), `family` (as resolved here), `size`, `bold`, `italic`, `underline`,
  `strikethrough`, `kerning`, `superscript` (1, -1, 0), `capitalization` (0 none, 1 all
  caps, 2 small caps, 3 title case, 4 start case: the file's numbers), `fill`,
  `fillVisible`, `stroke`, `strokeWidth`, `fillEffect` (index into the text's
  `fillEffects`, -1 none). `src/richtext.h`.
- **R2 [Own]** A paragraph with no text still has one empty run (it carries the line's
  height and the format typed text would take). A line break inside a paragraph is U+2028
  in a run's text. `plainText()` joins paragraphs with LF and turns U+2028 into LF.
- **R3 [Pro]** Positions in the file (capitalisation ranges, fill ranges, chords) count
  **UTF-16 units through the whole text, a paragraph break counting as one, and there is
  no break after the last paragraph**. Known from files (checked on four for chords;
  `proconvert.cpp`, `textfills.h`). Every position in this part uses that count.
- **R4 [Own]** `fontName` is what is written back. A font that is not installed here
  survives being edited: only `family` is local.

### Reading the RTF (`parseRtf`, `src/rtf.cpp`)

- **R5 [Pro]** The dialect is Apple's text system's: fonts by PostScript name in the font
  table, colours in `\colortbl` plus `{\*\expandedcolortbl}`, outline as `\strokewidth`
  (a percentage of the font size times 20, negative when the glyphs are filled as well)
  with `\strokec`. Seen in every file read.
- **R6 [Own]** Reader rules, exactly:
  - `{` pushes the whole character and paragraph state, `}` pops it.
  - A control word is letters, an optional signed decimal number, and one optional space
    that belongs to the word. A backslash before a non-letter is a symbol: `\'hh` a
    Windows-1252 byte; `\~` U+00A0; `\_` U+2011; `\-` nothing; backslash + CR or LF a
    **paragraph break** (how Cocoa writes one); anything else the character itself.
  - `{\*\word ...}`: skipped, unless the word is `expandedcolortbl`.
  - Destinations skipped whole: `info stylesheet pict header footer listtable
    listoverridetable`.
  - Font table: entry `\fN ... name;` (entries may each sit in a group); the name is the
    entry's trimmed text.
  - Colour table: entries end at `;`; the first (empty) entry is "the default colour", so
    `\cf0` or no `\cf` means the default. Expanded table: entries parallel to the colour
    table; `\csgray\cN[\cN]` is grey + alpha, any other `\cs...` with three or more `\c`
    values is taken as sRGB r, g, b [, alpha]; values are parts in 100000. A valid expanded
    entry replaces the 8-bit one at the same index (it is the only place alpha is kept).
    No colour management: `csgenericrgb`, `cspthree` are read as sRGB.
  - Body words acted on: `par` (paragraph break), `line` (U+2028), `tab`, `uN` (a UTF-16
    unit; a negative N has 65536 added; then `uc` characters are passed over), `ucN`,
    `pard` (alignment left, line height off), `plain` (character format reset), `ql qc qr
    qj`, `slN`, `slmultN`, `ul uld uldb ulth ulw` (on unless the number is 0), `ulnone`,
    `strike striked`, `expndtwN` (twentieths of a point; kerning = N / 20), `super sub
    nosupersub`, `fN`, `fsN` (half points; default 24), `b`, `i`, `cfN`, `strokecN`,
    `strokewidthN`. Every other word is passed over.
  - Bytes of 0x80 and above written straight in: the run of them is UTF-8 if it decodes,
    else Windows-1252 byte by byte. CR and LF in the file are not text.
  - Text after the last paragraph break is a paragraph even when empty; an empty last
    paragraph takes the format of the last run before it.
- **R7 [Own]** A run from the reader: `strokeWidth = |N| / 20 / 100 * size`; `fillVisible
  = N < 0`; stroke colour = `\strokec`, or the fill colour if that index is not a colour;
  `bold`/`italic` = the resolved face's OR `\b`/`\i`; default text colour = the attributes'
  `text_solid_fill` if the box has one, else black.
- **R8 [Pro]** Read from beside the RTF (`proconvert::readText`): capitalisation
  (`attributes.capitalization` for the whole text, or `custom_attributes` ranges with
  `capitalization`, which win when present); fills (R40-R47); family hints for PostScript
  names (`attributes.font` and each range's `original_font`: name -> family). A box with
  empty `rtf_data` is one empty paragraph in the format of `attributes` (font, size or 60,
  `text_solid_fill` or white, underline, strikethrough, kerning, superscript, stroke as
  `stroke_width` percent of size with the same sign rule, paragraph alignment).
- **R9 [Own]** A slide's notes are read the same way (`rtf_data` + `attributes`); new notes
  are written in HelveticaNeue 24, white.

### Writing

- **R10 [Own]** `writeRtf` (`src/rtfwriter.cpp`) writes the whole text again in Cocoa's
  dialect. Byte layout to match:
  `{\rtf1\ansi\ansicpg1252\cocoartf2761` LF `\cocoatextscaling0\cocoaplatform0{\fonttbl`
  then per font `\fN\fnil\fcharset0 NAME;` then `}` LF `{\colortbl;` then per colour
  `\redR\greenG\blueB;` then `}` LF `{\*\expandedcolortbl;` then per colour
  `\cssrgb\cR\cG\cB` (+ `\cA` only when alpha < 1) `;` then `}` LF `\deftab1680` LF, body,
  `}`. Paragraphs are separated by backslash + LF. A paragraph whose format differs from
  the one before (and the first) opens with `\pard\pardeftab1680` [`\slN\slmult0|1`]
  `\pardirnatural\qX\partightenfactor0` LF LF. A run emits only the words that changed
  since the last run, in this order: `\fN`, `\b`/`\b0`, `\i`/`\i0`, `\fsN`, `\cfN`
  (indices from 1), `\ul`/`\ulnone`, `\strike`/`\strike0`, `\kerning1\expndQ\expndtwT`
  (Q quarter points, T twentieths), `\super`/`\sub`/`\nosupersub`,
  `\outl0\strokewidthN` [`\strokecN`]; then one space (only if any word was emitted);
  then the text. Escapes: backslash,
  `{`, `}` with a backslash; tab as `\tab `; 0x20-0x7F as is; 0xA0-0xFF and the
  Windows-1252 0x80-0x9F characters as `\'hh`; everything else as `\uc0` followed by
  backslash-u, the unit's decimal number, and a space.
- **R11 [Own]** What the model does not carry (tab stops, indents, lists, paragraph
  spacing) is lost when a text is written by R10. That is accepted for a text the operator
  edits; it is why R12 and R13 exist.
- **R12 [Own]** `proconvert::writeText` after R10 sets, from the text's **first run**:
  `attributes.font` (name, family, size, bold, italic; `face` cleared only if the name
  changed), `capitalization`, `text_solid_fill` (only when the fill was a colour or unset
  and the text carries no fills), underline and strikethrough style (single or none),
  `kerning`, `superscript`, `stroke_width` (+/- percent) and `stroke_color` (cleared when no
  stroke), `paragraph_style.alignment` (keeps `ALIGNMENT_NATURAL` if it was that and the
  text is left). Then `custom_attributes` are rebuilt in this order: capitalisation ranges
  (neighbours of the same kind merged; an empty paragraph's break carries its own),
  `original_font` ranges for every run whose font name is not the first's, the ranges kept
  from before, fill ranges (R45), chord ranges. Kept from before **only if the plain text
  is unchanged**: every range kind this app does not understand. Chords are carried to the
  new words (`chords::carried`, Part 14). `original_font_size` and `font_scale_factor`
  ranges are dropped on any write.
- **R13 [Pro for the bytes, GUESS for `placeAfter`]** Stand-ins (`src/rtfstandins.*`): to
  make one line of a text a given run of stand-in characters (plain space, U+200B, U+2001)
  the RTF is changed **where it stands**: only the bytes of that line's own characters go
  or come, control words between them stay. The seven steps are in the header of
  `rtfstandins.h` and must be ported verbatim; the result is read back and rejected if the
  plain text is not exactly the old text with that line changed. The same rule, with the
  same test vectors, is in the maintainer's Pro7 Chord Editor repository (reference
  `tools/standins.py`); all implementations must write the same bytes. `placeAfter(place,
  lineStart, was, now)` moves the non-chord ranges: `place >= lineStart + was ? place +
  (now - was) : min(place, lineStart + min(was, now))`. That ProPresenter moves ranges so
  is a GUESS (the maintainer agreed to it on 2026-10-13).

### Fonts

- **R14 [Pro]** A run's face is named by PostScript name in the RTF; the box's
  `attributes.font` is `rv.data.Font {name (PostScript), family, face, bold, italic,
  size}`. In the files seen, `name` and `family` are filled and `face` is empty.
- **R15 [Own; step 2 is a GUESS at ProPresenter]** Resolving a name
  (`resolvePostScriptName`): (1) the installed face with that PostScript name; (2) else
  the family (the hint from the file, or the name up to its last hyphen with a space put at
  each lower-to-upper boundary) and in it the face whose style equals the part of the name
  after its last hyphen, compared with case, spaces and hyphens removed; (3) else the
  family, bold if the style part contains Bold, Black or Heavy, italic if Italic or
  Oblique, and the system's substitute. Each miss is logged once per name. Results are
  cached per (name, hint) behind a lock: the search reads presentations on another thread.
- **R16 [Own]** Which face is drawn (`fontFor`): the named face itself when it is
  installed and as bold and italic as the run; otherwise family + bold + italic.
- **R17 [Own]** Writing a name for a font picked by family and style
  (`postScriptNameFor`, `restyledPostScriptName`): the real PostScript name of the
  installed face; if the family is not installed, the family with spaces removed plus
  `-Bold`, `-Italic` or `-BoldItalic`; restyling an uninstalled name removes `BoldItalic
  BoldOblique Bold Italic Oblique Regular` from its style part and appends `Bold` and/or
  `Italic`, so a Light stays Light.
- **R18 [Own]** The font menu lists each family once by its own name; a family the file
  names that is not installed is shown with "(missing)" in amber and stays the text's font
  until another is picked.
- **R19 [Own]** Hinting off; advances as the font's design has them, never rounded to
  pixels. Font size is rounded to a whole slide unit, minimum 1 (`setPixelSize(qRound)`).

### Layout (`layoutText`, `src/textlayout.cpp`)

- **R20 [Own]** The box the text is laid out in = element width and height less the
  box's margins (`text.margins` left, top, right, bottom). Each paragraph is laid out on
  its own at that width and the lines are stacked.
- **R21 [Own]** Lines break at word boundaries only (Unicode line-break opportunities); a
  word wider than the box is not broken and its line starts at the box's left edge
  whatever the alignment. The space a line broke at does not count in its width.
- **R22 [Own]** Horizontal: x = `max(0, (width - advance) * f)`, f = 0 left, 0.5 centre, 1
  right. **Justified text is read, kept and written, but drawn as left** (lines are not
  stretched).
- **R23 [Own, from RTF's meaning]** Line advance: `natural = ceil(ascent + descent +
  leading)` of the line. `lineHeight == 0`: natural. Multiple: `natural * lineHeight /
  240`. Otherwise `h = |lineHeight| / 20`: positive is a minimum (`max(natural, h)`),
  negative exact. **Extra height goes above the text** (the line is placed `max(0, advance
  - natural)` down from its slot), "as it does in Cocoa's layout". A paragraph with no text
  makes one line as tall as its font. No paragraph spacing.
- **R24 [Own]** Vertical: the layout's top is at `(boxHeight - layoutHeight) * v`, v = 0
  top, 0.5 middle, 1 bottom (`text.vertical_alignment`), below the top margin. Text taller
  than the box overflows (both ways when centred). Nothing is clipped to the box; the
  drawing extends 60 slide units beyond the element on every side (R33) and is cut there.
- **R25 [Pro for the setting, Own for the search]** Fit (`text.scale_behavior`: 2 smaller
  if it does not fit, 3 larger if there is room, 4 either; 0 none; 1 "adjust container
  height" is kept and not acted on). Text fits if its height <= box height + 0.5 and no
  line is wider than box width + 0.5. `fittingScale`: if it does not fit at 1 and smaller
  is allowed: 0.05 if even that does not fit, else bisect [0.05, 1] nine times and take
  the fitting end. If it fits and larger is allowed: double from 1 while the double fits,
  stopping at 64, then bisect nine times between the last fitting and the first that does
  not. Every size in the text is multiplied by the result.
- **R26 [Own]** The fit is found for the text's **shape**: every digit taken as `0`. A
  running timer keeps one size and changes only when it gains or loses a digit. The scale
  is remembered per (shape, box, kind) and not searched again.
- **R27 [Own]** Not fitted while it is being typed in the editor: each letter has to
  stand where the caret believes it is.
- **R28 [Own, Qt's behaviour]** Kerning is an absolute extra advance after every
  character. Capitalisation is applied at layout, not to the stored text: 1 upper-cases
  everything; 2 is small capitals; 3 and 4 are **both** "first letter of each word made
  upper case, the rest as typed". Superscript and subscript are the layout engine's (in
  Qt: two thirds of the size, raised by half the smaller font's height or lowered by a
  sixth; recalled, to check). Tabs go to the engine's default stops (Qt: every 80 units);
  the file's tab stops are not read.
- **R29 [Own]** Underline: a rectangle the width of the run's glyphs, `thickness =
  max(1, font line thickness)`, centred at `baseline + underlinePosition`. Strikethrough:
  the same at `baseline - xHeight / 2`. Both are added to the run's path, so they are
  outlined and filled like letters.
- **R30 [GUESS]** Text transforms of a box (`text.transform`, applied when the element map
  is made): Single Line (1) and Replace Line Returns (4) join the lines with a space or
  with `transformDelimiter`: each line trimmed, empty lines dropped, every run keeping its
  look, the separator in the look of the end of the line before, one paragraph aligned and
  spaced as the first (`joinedLines`). One Word Per Line (2) and One Character Per Line
  (3) are done on the plain text and drawn in the first run's look with superscript
  cleared. What ProPresenter does exactly is a guess.

### Drawing (`StrokedText`)

- **R31 [Own]** Text is drawn from glyph outlines as paths (winding fill, so overlapping
  glyphs do not punch holes), on the CPU, into one premultiplied picture per text box at
  the size it is shown (`painter.scale(unit)`), which becomes a texture. Order: the bars
  of a line fill (R34); **every run's stroke, then every run's fill**, so no stroke covers
  a neighbour's fill.
- **R32 [Own; "as Cocoa draws it" per the code]** The stroke is a pen of the full
  `strokeWidth`, round caps and joins, **centred on the outline**; the fill is then drawn
  over its inner half, so the outline seen outside the letter is half the width. A run
  with `fillVisible` false is outline only.
- **R33 [Own]** The picture extends `bleed` = 60 slide units beyond the element on every
  side, plus `|shadow offset| + 2 * shadow radius` where the text draws its own shadow.
- **R34 [Pro for the fields]** Line fill (`text_line_mask`, with the element's fill
  colour, when the fill is "only behind the lines of text"): a bar behind each line that
  has text. Style 0 the whole box width; 1 the line's own text width; 2 the widest line's
  width placed by the line's alignment. Then width and height grow by `width_offset` and
  `height_offset` about the centre, and the bar moves by `horizontal_offset`,
  `vertical_offset`.
- **R35 [Own]** Drawn once and left: nothing is redrawn while a slide sits on a screen.
  Redrawn when the content, the item's size, the unit, margins, fit, alignment, line fill
  or replacement colour change.
- **R36 [Own]** Live words (`replacement`): a string from a link (timer, clock, countdown,
  message, the live slide's words) is drawn in the content's **first run's** format and
  first paragraph's alignment, with the content's fills, in `replacementColor` if one is
  given (Color Triggers). A replacement that is itself a `RichText` (notes that keep their
  formatting) is drawn as it is.
- **R37 [Own]** A string replacement is laid out glyph by glyph. When it changes, only the
  rectangle holding glyphs that are not the same glyph at the same position (grown by half
  the stroke width, in pixels, plus 2) is cleared and redrawn. Not possible, so all is
  redrawn, when: a line fill is on, the height or the number of runs changed, a run has an
  underline or strikethrough, a fill or stroke is not fully opaque, or a run has a fill
  effect.
- **R38 [Own]** On a screen playing a video, a ticking replacement's change waits for the
  video's next frame and is drawn in it (at most a thirtieth of a second late).
- **R39 [Pro for the fields; the blur mapping is Qt's]** Text shadow (`text.shadow`:
  enable, color, opacity, angle, offset, radius): colour alpha = colour alpha * opacity;
  `dx = offset * cos(angle)`, `dy = -offset * sin(angle)` (angle anticlockwise, y up in
  the file, y down on the slide). Blur: a Gaussian of `sigma = S(min(64, 2 * radius *
  unit))` pixels, S read in a straight line off this table of (radius, sigma):
  `(0,0) (3.2,0.75) (6.4,1.25) (9.6,1.75) (12.8,2.25) (16,2.75) (19.2,3.25) (25.6,4.75)
  (32,6.75) (38.4,8.75) (51.2,13.5) (64,18.75)`. The table is what Qt's MultiEffect was
  measured to do (2026-10-29); it is not a measurement of ProPresenter's shadow.

### Fills of the letters (`src/textfills.*`, `qml/TextFills.qml`)

- **R40 [Pro, from a presentation the maintainer made and ProPresenter's own pictures of
  it, 2026-10-28]** A text's fill is in `attributes` beside the RTF: the `fill` oneof for
  the whole text and the same kinds over ranges in `custom_attributes`. Where ranges of
  fills exist they are what is read; otherwise the whole text's. ProPresenter writes a
  whole-text fill both as the text's own fill and as a range, and that range runs one past
  the end of the text.
- **R41 [Pro]** Gradient (`text_gradient_fill`): laid across **the bounding box of the
  letters it fills**, not the text box. Angle anticlockwise from pointing right, first
  stop at the tail: with `a` in radians, `reach = |w/2 cos a| + |h/2 sin a|`, from `(cx -
  cos a * reach, cy + sin a * reach)` to `(cx + cos a * reach, cy - sin a * reach)`. Stops
  that all sit at one position are spread evenly (as ProPresenter saves and draws an
  untouched gradient). Radial: centre of the box, radius `max(w, h) / 2`.
  `stretch_to_document_bounds` = across the text's whole box inside its margins: **GUESS**.
- **R42 [Pro]** Picture (`media_fill`): the picture fitted to the whole element box as its
  media says (scale 0 fit, 1 fill, 2 stretch), with its Media Inspector settings; each
  letter shows the part that is there. A video as a fill is not drawn.
- **R43 [Pro]** Cut-out (`cut_out_fill`): the letters are holes in the box's own fill.
  Drawn only when the box's fill is a colour; over a gradient or picture fill the letters
  are just left unfilled (not yet).
- **R44 [Pro for one point, GUESS for the line]** Background effect: a blur of what is
  behind the letters, `sigma = 26 * blur_amount` slide units (measured: 0.2648 gave about
  6.9; that it is proportional is a guess), with `saturation` (0 or unset = 1) as a
  multiple of the colours' own; or an invert. "Behind" = the layers under the slide (media
  and video input; for props, messages, announcements and masks the slide too), over
  black, with the slide's own background colour laid over; **not** the slide's own
  elements behind this one (GUESS; ProPresenter probably blurs those too). Invert of
  nothing is white, blur of nothing is nothing. Invert shader: `c = behind + (1 - a) *
  black; c = over + (1 - over.a) * c; c = invert ? 1 - c : c; grey = dot(c, (0.2126,
  0.7152, 0.0722)); c = clamp(mix(grey, c, saturation))`, shown through the letters' mask.
  The blur amount is **shared by every blur on a slide**, of words and shapes alike
  (ProPresenter's own note in its Text tab); saturation is each one's own.
- **R45 [Own; one branch a GUESS]** Writing fills (`textfills::write`), only for a text
  that carries `fillEffects`: each stretch of runs with one fill becomes a range (a
  paragraph break between two runs of the same fill is inside it). A fill read from the
  file is written as a **copy of the message it came from** with only the differing
  fields set; its range numbers are kept if it still covers the same words. The text's own
  fill: no fills -> the words' colour; all words one fill -> that fill and its range (or
  the own fill alone if that is how the file had it); some filled, some not -> the colour
  of the unfilled words (GUESS); several fills and none unfilled -> left as it was. An
  unchanged text is written byte for byte.
- **R46 [Own]** Typed letters take the fill of where they are typed, as they take the
  font. Scrolling words and words with chords draw such letters in their own colour. No
  shadow is drawn under letters filled with a picture, cut-out, blur or invert (not yet).
- **R47 [Own]** In the editor, where nothing is behind the slide, blur-filled letters are
  drawn half see-through white so they can be seen and placed.

### Painted ahead (audience screens)

- **R48 [Own]** On an audience screen's slide layer a text paints its picture on a worker
  (two workers), from a value copy of everything it is drawn from (`StrokedText::Look`),
  shadow included; the frame that shows it only copies the picture. The slide is not shown
  until all its texts' pictures are in (`picturesPending` reaches 0).
- **R49 [Own]** Pictures are cropped to their non-transparent part and kept, least
  recently wanted dropped first past 32 MB. Two looks are the same picture if every input
  is equal (floats within 1e-6 relative) and the contents are equal.
- **R50 [Own]** `PaintAhead` is handed the slides likely next, best first (the next, the
  one before, the first of each group), about 120 ms after a change, and paints their
  words up to 24 MB of uncropped pictures. A slide asked for has its words painted first
  (`paintFirst`), ahead of the speculative queue, and a speculative job that becomes
  wanted is moved up. Texts that tick (timer, clock, countdown, marker time, timecode,
  message) are never painted ahead; words linked to the live slide, the copyright, the
  stage message and the timecode status are.

### Scrolling Text (`src/textscroller.*`, `qml/ScrollingText.qml`, `shaders/scroll.frag`)

- **R51 [Pro for the fields]** `Slide.Element.text_scroller`: `should_scroll`,
  `scrolling_direction` (LEFT 0, RIGHT, UP, DOWN), `scroll_rate` 0-1, `should_repeat`,
  `repeat_distance` 0-1, `starts_off_screen`, `fade_left`, `fade_right` 0-1. Every text box
  has the message; a new box has rate 0.5, repeat on, distance 0.05. Switching scrolling
  on for a box with rate 0, distance 0 and no repeat gives it those. A change sets its one
  field and nothing else.
- **R52 [GUESS, the maintainer is to compare with ProPresenter]** Speed in slide units a
  second = `20 * 25^rate` (20 at 0, 100 at 0.5, 500 at 1). Gap = `repeat_distance * room`,
  room = the box's length along the travel. Feather = a share of the box at each end along
  the travel (`fade_left` is the top's for vertical). Words going across are one line as
  long as they are; going up or down they are as wide as the box less its margins.
  Off-screen start: the words begin at the far end of the box; otherwise where they are.
  Without repeat they go once and are gone.
- **R53 [Own]** `length = natural extent + margins along the travel + 2`; `cycle = max(1,
  length + gap)`; with travel towards the box's start, going i has its near edge at `start
  + i * cycle - travelled`; visible goings are those with `at < room` and `at + length >
  0`; the first candidate is `max(0, floor((travelled - start - length) / cycle) + 1)`.
  Right and down are the same mirrored.
- **R54 [Own]** The words are drawn once into a texture (at most 8192 pixels along the
  travel; longer is drawn smaller and stretched); one shader pass over the box maps each
  pixel back to a going and a place in the words and applies the feather
  (`smoothstep(0, fade, t) * smoothstep(0, fade, 1 - t)`). Only `travelled` changes per
  frame: `+= speed * dt`, dt from the frame clock, kept modulo `cycle` once the words have
  come in so the numbers stay exact.
- **R55 [Own]** Scrolls on screens, the stage and the operator's preview; stands still in
  thumbnails and the editor. Frames are drawn only while it goes.

### The Text button (toolbar popover) and the editor's Text tab

- **R56 [Pro layout, from a picture of ProPresenter's popover, 2026-10-27; behaviour
  guesses confirmed by the maintainer the same day: "The guesses are fine."]** Controls:
  family; style (Regular, Italic, Bold, Bold Italic only) and colour; Capitalization Aa
  (title case, 3) and AA (all caps, 1), the lit one clicked again = none; Size; four
  horizontal and three vertical alignments; Stroke On/Off, width, colour; Shadow On/Off,
  blur, opacity, colour, angle (dial and number), offset. Every number has arrows.
- **R57 [Own]** Targets: the selected slides (Ctrl-click toggles, Shift-click ranges, the
  live slide counts as selected), or every slide of the presentation when none is
  selected; on those, every text box that has words.
- **R58 [Own]** A control shows what all runs and boxes have in common and is empty where
  they differ (`textformat::Common`: a key is dropped for good at the first difference;
  runs with only whitespace in a paragraph of several runs have no say).
- **R59 [Own]** Only what differs is written (`forRun`, `forBox`): a box whose text and
  settings come out equal is not written at all, so the file is byte for byte as it was.
  Relative keys (`sizeBy`, `strokeWidthBy`, `textShadow{Radius,Opacity,Angle,Offset}By`)
  step each run's or box's own value: size never below 1; stroke width never below 0.5 and
  only for runs that have a stroke; blur and offset never below 0; opacity rounded to
  hundredths in 0-1; angle modulo 360. Stroke turned on gives each run without one a width
  of `max(1, round(size * 0.03))`. A stroke colour given to a run with no stroke turns it
  on; a shadow colour given to a box with the shadow off turns it on.
- **R60 [Own]** Each change is for good; the first of a popover session keeps a backup of
  the file and Revert restores it exactly until the popover closes. The live slide is
  redrawn on the screens. The popover closes when the editor, settings or Bible mode open
  or another presentation is shown.
- **R61 [Own]** In the editor, a format goes to the selection when text is being edited
  and something is selected, else to all of the element's text
  (`RichText::formatted(start, end, format)`); the controls show the format at the caret
  (the run of the character before it) or of the selection's first character
  (`formatAt`). A paragraph is touched by an alignment change if any of it is in range.
  Changing family clears the old PostScript name; family, bold or italic changes pick a
  new name by R17.
- **R62 [Own]** Paste into a text box is always plain text, line by line, in the format
  and paragraph of where it goes (Ctrl+V and Ctrl+Shift+V alike).

## 2. ProPresenter's files it reads and writes

All in a presentation (`.pro`), message names as in `graphicsData.proto`, `slide.proto`:

- `rv.data.Graphics.Text`: `rtf_data` (bytes), `attributes`, `shadow`,
  `vertical_alignment`, `scale_behavior`, `margins`, `transform`, `transformDelimiter`,
  `is_superscript_standardized` (set true on a new box; never read: see section 9),
  `chord_pro`, `alternate_texts` (not read).
- `Graphics.Text.Attributes`: `font`, `capitalization`, `underline_style`,
  `strikethrough_style`, `paragraph_style.alignment` (the only paragraph field written;
  `line_height_multiple` is set to 1 on a new box; tab stops, indents, spacing, lists are
  neither read nor written), `kerning`, `superscript`, `stroke_width`, `stroke_color`,
  `custom_attributes`, and the `fill` oneof (`text_solid_fill`, `text_gradient_fill`,
  `cut_out_fill`, `media_fill`, `background_effect`). Not read: `underline_color`,
  `strikethrough_color`, `background_color`, `ligature_style`.
- `Attributes.CustomAttribute`: `range` + one of `capitalization`, `original_font`,
  `chord`, the four fills; `original_font_size`, `font_scale_factor`,
  `should_preserve_foreground_color`, `character_size_mode` are not understood (kept only
  while the words are unchanged, the first two dropped on any write).
- `Graphics.Element.text_line_mask` (R34), `Graphics.Element.fill.backgroundeffect`.
- `Slide.Element.text_scroller` (R51).
- `PresentationSlide.notes` (`rtf_data`, `attributes`).

Traps: positions are UTF-16 units (R3); a range of a whole text may end one past it; the
RTF is bytes, not a string (it may hold raw UTF-8 or code-page bytes); colours in the
protobuf are floats 0-1, in the RTF 8-bit plus parts in 100000. Use `autogen-proto`,
never the older `proto` folder.

## 3. How the Linux app does it

| File | Holds |
|---|---|
| `src/richtext.*` | The model; `formatted`, `formatAt`, `fillOf`, `plain`. |
| `src/rtf.*` | `parseRtf`: the reader (R6). |
| `src/rtfwriter.*` | `writeRtf` (R10). |
| `src/rtfstandins.*` | Byte-preserving change of one line; `placeAfter` (R13). |
| `src/fontnames.*` | Rules on names only (Qt's "Family [foundry]" form, style keys). |
| `src/fontresolver.*` | Fontconfig lookups (R15-R17), cached and locked. |
| `src/textlayout.*` | `fontFor`, `layoutText`, `measureText`, `fittingScale`, `scaledText`; the editing document (`toDocument`, `fromDocument`). |
| `src/strokedtext.*` | The item that draws a box's words; `Look`; painting ahead; glyph-by-glyph redraw. |
| `src/paintahead.*` | The look-ahead of likely slides. |
| `src/textshadow.*` | The shadow drawn into a picture on the CPU. |
| `src/textfills.*` | Fills read onto runs, written back, `shareBlur`, `blurSigma`, `layered`. |
| `src/linejoin.*` | Single Line / Replace Line Returns. |
| `src/textformat.*` | Rules of the Text popover (R58, R59). |
| `src/textscroller.*`, `src/textscrolling.*` | Scrolling rules; their QML face and `naturalSize`. |
| `src/richtextbridge.*` | Lets a text editor control edit a `RichText`; plain paste; the font list. |
| `qml/SlideElement.qml` | One element: shape, words (`StrokedText`), shadow layer, and one Loader for chorded / scrolling / filled words. |
| `qml/TextFills.qml` | Letters' and box's fills drawn by the GPU through masks. |
| `qml/ScrollingText.qml` | Texture of the words + `scroll.frag` + a FrameClock. |
| `qml/TextFormatPanel.qml`, `qml/FontPicker.qml` | The popover; the font menu. |
| `shaders/behindfill.frag`, `shaders/scroll.frag` | Invert/saturation through a mask; the scroller. |

Flow. A `.pro` is parsed off the drawing thread; `proconvert` turns each element into a
plain map that holds `text` and `displayText` as `RichText` values plus `verticalAlignment`,
`textScale`, the four margins, the `textShadow*` values, `fills`/`boxFill`, `scroll`.
`SlideElement` hands those to `StrokedText`. `StrokedText::paint` runs on the window's
render thread (Qt's painted item), so `layoutText` is called from several threads: the
glyph-outline cache (by font family|style|size and glyph, cleared whole at 6000 entries)
and the layout cache (400 most recent, keyed by every run field including `fontName`,
plus width) are both locked. Where a text paints ahead, painting is on a two-thread pool,
results come back to the app's thread by a queued call, and the render thread only copies
the kept picture. Nothing in this part reads a file while drawing; a media fill's picture
is loaded by `MediaPicture` (Part 07).

In the editor a transparent text-edit control sits over the real drawing; its document is
filled so that it lays out exactly as `layoutText` does (same wrap, design metrics, zero
margin, line heights mapped), and every stretch carries its whole `TextRun` as a custom
property so typed text inherits it. Formatting is never done on the document: the text is
taken out, changed as a `RichText`, and put back.

## 4. Why it is the way it is

- **Outlines, not a glyph atlas** (2026-10-05): a glyph-texture text renderer cannot
  outline. CPU paths into a texture, once; from then on a text is one rectangle to the GPU.
- **Caches** (2026-10-06, `5b15995`): asking the font for outlines was two thirds of the
  cost of a slide's text. Keeping outlines by font and glyph, and layouts by text and
  width, took the first frame after picking a presentation from 65 ms to 27 ms.
- **Layout in slide units**: the only way line breaks cannot differ between a thumbnail
  and the output.
- **Fit by shape** (2026-10-07, `1982cbe`): a timer otherwise changes size as digits
  change, and the search would run thirty times a second. Turning fit on changed 17 of
  about 1,000 boxes in two workspaces, by 2 to 17 percent.
- **Timer by glyph**: redrawing a large timer with hundredths, whole, thirty times a
  second on a full-screen output took over a quarter of a core on the two-core laptop.
- **Fonts** (2026-10-27/28, `7063f38`): the app had drawn family + bold/italic only, so a
  Light face was drawn as Regular (heavier, and fitting differently from ProPresenter).
  Now the named face is drawn. Asking Qt for every face by style name made the editor
  close 38 ms later (a variable font), so the style name is used only for styles that bold
  and italic cannot say. The layout cache key had to gain `fontName`, or Light reused
  Regular's layout. The resolver's cache had no lock while the search thread used it.
  A font-menu pick had once written Qt's "Family [foundry]" form and a made-up PostScript
  name into a file. **A font at start costs**: three small texts in a family nothing else
  at start used cost 45 ms of every start (2026-10-12); keep new fonts out of anything
  made at launch.
- **Single Line** (2026-10-15/16, `e51d22a`): joined text used to be drawn all in the
  first run's look; a verse beginning with a raised number was drawn small and raised
  throughout. Text drawn in a first run's look is now never superscript.
- **Stand-ins in place** (2026-10-12, `98fc328`): rewriting a whole text box for one
  invisible line lost tab stops and reset the box's attributes; so that one edit is done
  on the bytes.
- **Fills** (2026-10-29/30, `ab4246f`): fill ranges used to be dropped on any change of
  words; now the runs carry them. The MultiEffect blur is not linear in its setting, hence
  the measured table; a first guess of radius = 2.5 sigma gave half the blur. Controls for
  the non-colour fills are behind a Loader: made always they cost 3.5 MB and about 12 ms
  a start.
- **Scrolling** (2026-10-23, `70d6dc0`): first tried as copies of the words under a mask
  effect: an offscreen pass per box per frame. Do not repeat. One shader per box; a real
  ProPresenter slide has thirteen scrolling boxes. Qt's own animations stepped unevenly
  with two windows (22 uneven frames in 8 s); moved by the frame clock: 0-2 (`9b3a859`).
- **Painted ahead** (2026-10-31 to 11-01, `834abfe`): painting a slide's words took 6-7
  ms at 1080p in the frame that first showed them, and a video under them lost a frame.
  Click to screen over a 1080p video: about 20 ms painting in the frame (video held), 55
  ms painting ahead only when asked, 25 ms with the look-ahead. Held video frames per 10
  cuts went from 6/5/6 to about 1. The shadow had to move into the picture: a GPU effect
  layer asked for extra frames after each change. Pictures freed on another thread were
  kept by the C library (+97 MB at the end of the benchmark), so they are memory-mapped
  and cropped (+33 MB, of which 32 is the kept pictures). A new text was painted by the
  scene graph on its first frame even while hidden: the item now does nothing until its
  picture is in. Shadow on the CPU: about 5 ms for a slide's words at 1080p (three box
  blurs at a half, quarter or eighth of the size for wide blurs), where the words took 6.
  Covers are kept in 16 bits: in 8 bits a wide shadow lost 40 percent of its strength.
- **Timer over a video** (2026-11-06, `29fac6e`): a timer's hundredths drew 29 frames a
  second of the output's own, each pushing a video frame a refresh late; hence R38.
- **Dead ends**: holding a change one more frame when the app came late to a video frame;
  giving the look-ahead its slides at the moment the transition begins (work in the
  critical turn).

## 5. What is Qt's or Linux's and does not carry over

- **Fontconfig**: finds a face by PostScript name, lists a family's faces with style,
  foundry, weight, slant; gives the substitute for a missing family. The job: a lookup by
  PostScript name that says honestly "not installed".
- **Qt's "Family [foundry]" names** and all of `fontnames::plain`, `qtFamily`,
  `plainFamilies`: a Qt quirk for a family from two makers. Do not port. Keep `styleKey`,
  `postScriptStyle` and the R15/R17 rules.
- **QTextLayout / QRawFont / QPainterPath**: shaping, line breaking, glyph positions and
  outlines. The numbers in R23 (`ceil(ascent + descent + leading)`), R28 and R29 are Qt's
  readings of the font; another engine reads the same font tables slightly differently.
- **QQuickPaintedItem**: a CPU picture uploaded as a texture, repainted in a dirty
  rectangle. **QTextDocument / TextEdit**: the editing overlay and the custom per-stretch
  property.
- **MultiEffect**: text shadow where not painted ahead, masks for fills, the blur. Its
  blur table (R39, `effectBlur`) exists only because its setting is not a sigma. For the
  fills' blur port the **sigma** (R44), not the table.
- **`mmap` for kept pictures**: a glibc allocator workaround. Not needed elsewhere; keep
  the 32 MB budget and the cropping.
- **QThreadPool of two**: sized for a two-core laptop.

## 6. Building it again: Apple

Shared core (Swift package, no UI): port `rtf`, `rtfwriter`, `rtfstandins`, `richtext`,
`linejoin`, `textformat`, `textfills`, `textscroller`, `textshadow` nearly line for line.
They are plain rules with unit tests.

- **Counting**: Swift `String` counts grapheme clusters. Every position in the file is a
  UTF-16 unit (R3): use `String.utf16` / `NSString` lengths everywhere. Known.
- **RTF**: `NSAttributedString` reads and writes this exact dialect natively (it is where
  the dialect comes from: stroke width, expanded colours, kerning). Use it as a **test
  oracle** (parse the same bytes both ways and compare runs), not as the reader: it
  substitutes a missing font and forgets the name (breaks R4), it is not byte-preserving
  (R13 needs the app's own reader), and a document written by it would re-flow every
  attribute where a change was about one (it does keep tab stops and lists, which the
  Linux writer loses: worth a deliberate decision by the maintainer, not a silent
  difference). The Pro7 Chord Editor repository has a Swift app that already implements
  the stand-ins rule against the shared vectors: look there first (to check what it has).
- **Fonts**: the names in the files are the Mac's own, so step 1 of R15 is the native
  case: `CTFontDescriptorCreateWithAttributes([kCTFontNameAttribute: name])` then
  `CTFontDescriptorCreateMatchingFontDescriptor(desc, [kCTFontNameAttribute] as CFSet)`,
  which returns nil when the face is absent (known; do not use `CTFontCreateWithName`
  alone, which silently returns a substitute). Fallback by `kCTFontFamilyNameAttribute` +
  `kCTFontStyleNameAttribute`. Names back: `CTFontCopyPostScriptName`; traits:
  `CTFontGetSymbolicTraits`. Families: `CTFontManagerCopyAvailableFontFamilyNames`.
- **Layout**: Core Text. Per paragraph: `CTTypesetterCreateWithAttributedString`,
  `CTTypesetterSuggestLineBreak`, `CTTypesetterCreateLine`,
  `CTLineGetTypographicBounds`, `CTLineGetTrailingWhitespaceWidth`; glyphs from
  `CTLineGetGlyphRuns` / `CTRunGetGlyphs` / `CTRunGetPositions` (key the outline cache on
  the run's actual font: Core Text cascades to another font for missing glyphs). Stack
  lines by R23 yourself. Kerning `kCTKernAttributeName`. Small caps, title case and
  superscript: do them by the rules of R28 in the core so all platforms agree. On the Mac
  the engine is the one ProPresenter itself most likely uses, so where Core Text's line
  metrics differ from Qt's, compare with ProPresenter's own exported picture and prefer
  ProPresenter; do not chase the Linux pixels.
- **Drawing**: `CTFontCreatePathForGlyph` -> `CGPath`; a `CGContext` bitmap (premultiplied
  BGRA) per text; `setLineJoin(.round)`, `setLineCap(.round)`, stroke all then fill all;
  gradients by clipping to the path and `drawLinearGradient`. Core Text and Core Graphics
  may be used from several threads on separate objects (known). Upload with
  `MTLTexture.replace(region:)`, including the dirty rectangle of R37; an IOSurface-backed
  bitmap would avoid the copy (to check). Workers: a queue of 2 on iPad, more on a Mac
  Studio; keep the "wanted now jumps the queue" rule (R50).
- **Shadow**: port `textshadow::cast` first (it has tests and gives the same picture as
  Linux); `vImageBoxConvolve` over the alpha plane is the obvious speed-up (to check).
- **Fills**: Metal. Masks are the letters drawn white (the same CPU path with `maskOf`).
  Blur of what is behind: `MPSImageGaussianBlur(sigma:)` on the cropped under-layer
  texture, or a separable shader; invert and saturation: `behindfill.frag` ported to
  Metal Shading Language.
- **Scrolling**: `scroll.frag` ported; `travelled` advanced from the display link's
  timestamps (Part 06).
- **Editing overlay**: `NSTextView` / `UITextView` with clear text colour over the
  renderer's picture, zero line-fragment padding, the same width and paragraph styles,
  each range carrying a custom attribute holding its whole run (typing attributes inherit
  it). Line breaks must be proved equal to the renderer's by a test; if they cannot be,
  draw the edited box with the text view's own layout manager while editing.
- **Sandbox**: none of this is affected; fonts are readable through Core Text in a
  sandboxed app.

### On the iPad

Keep all reading, layout and drawing: the audience picture is the whole point. Quick Edit
still needs the reader, the writer, `writeText`'s bookkeeping (R12) and an overlay editor,
because it rewrites a box's RTF. Leave out: the Text popover, the font menu, fills'
controls, scrolling's controls (draw them, do not edit them). Fonts are the iPad's weak
point: few are installed, so R15's steps 2 and 3 will run often and must be logged and
shown. Fonts installed by font-provider apps may need `CTFontManagerRequestFonts` before
they can be used, and an app may register font files from a folder of its own with
`CTFontManagerRegisterFontURLs(_, .process, ...)` (both to check). Memory: keep the 32 MB
budget, perhaps less; text pictures at an external 4K screen are large.

## 7. Building it again: Windows

Shared core in C#: the same nearly line-for-line ports. `string` is UTF-16, so positions
are native. RTF is `byte[]` / `ReadOnlySpan<byte>`.

- **RTF**: no system reader fits. RichEdit (`RichEditBox`, `ITextDocument`) reads RTF into
  its own model and drops what this dialect adds (`\strokewidth`, expanded colours'
  alpha, PostScript names). Port the app's reader, writer and stand-ins.
- **Fonts**: DirectWrite. `IDWriteFactory3.GetSystemFontSet` then
  `IDWriteFontSet.GetMatchingFonts` with `DWRITE_FONT_PROPERTY_ID_POSTSCRIPT_NAME` (known;
  Windows 10 and later; per-user fonts are in the set). The PostScript name is in the font
  file, so the same font installed on Windows matches the Mac's name. Fallback by
  `..._ID_WIN32_FAMILY_NAME` / `..._ID_TYPOGRAPHIC_FAMILY_NAME` + `..._ID_FACE_NAME` for
  R15 step 2. Through Win2D: `CanvasFontSet.GetMatchingFonts` with
  `CanvasFontPropertyIdentifier.PostscriptName` (to check).
- **Layout**: one `IDWriteTextLayout` per paragraph at the box width,
  `DWRITE_WORD_WRAPPING_WRAP` (breaks at word boundaries only, like R21),
  `SetCharacterSpacing` for kerning, per-range font and size; read `GetLineMetrics` for
  each line's ascent, descent and gap and stack the lines by R23 yourself (DirectWrite's
  own line spacing is per layout, not per paragraph). Glyph runs through a custom
  `IDWriteTextRenderer` (`DrawGlyphRun`), outlines by
  `IDWriteFontFace.GetGlyphRunOutline` into an `ID2D1PathGeometry`. In C# either
  Vortice.DirectWrite / Vortice.Direct2D1 or Win2D's `CanvasTextLayout`,
  `DrawToTextRenderer`, `CanvasGeometry.CreateGlyphRun` (to check which is leaner; either
  is a new dependency for the maintainer to agree).
- **Drawing**: Direct2D onto a DXGI surface of a D3D11 texture (same device as the
  outputs, no upload): `DrawGeometry` with a stroke style of round joins and caps for all
  strokes, then `FillGeometry` for all fills; `ID2D1LinearGradientBrush` /
  `RadialGradientBrush` for R41. Painting ahead: a second device context on a worker with
  a multithreaded D2D factory and the D3D device's multithread protection on (to check
  and measure on the NUC; if GPU text painting is under a millisecond the "painted ahead"
  machinery may reduce to "prepare the texture before the slide is given").
- **Shadow**: port `textshadow::cast` for parity, or `CLSID_D2D1Shadow` with
  `BlurStandardDeviation` = the sigma of R39.
- **Fills**: `CLSID_D2D1GaussianBlur` (sigma direct) or an HLSL separable blur over the
  under-layer texture; `behindfill.frag` and `scroll.frag` ported to HLSL pixel shaders.
- **Editing overlay**: the hardest piece. A `RichEditBox` does not promise DirectWrite's
  line breaks. Options, to try in this order: a transparent `TextBox`-like control with
  matching font and width, proved by a test to break lines as the renderer does; a custom
  edit surface on `IDWriteTextLayout` hit-testing (`HitTestPoint`,
  `HitTestTextPosition`, `HitTestTextRange`) with text input through
  `CoreTextEditContext` or TSF (whether `CoreTextEditContext` works in a WinUI 3 desktop
  window: to check).
- **What ProPresenter for Windows writes as RTF is NOT KNOWN** (section 9). Settle it
  before trusting any of this with a Windows-made file.

## 8. Tests that hold it

Unit tests (`tests/unit/`), each a specification that ports almost line for line:

- `tst_rtfstandins` (12 cases): the reader's plain text equals `rtf.cpp`'s on every
  sample (`data/rtf-text.json`); every case of `data/stand-ins-in-rtf.json` (the Pro7
  Chord Editor's vectors: RTF in, bytes out or "cannot be done"); one more or fewer chord
  touches only that line's bytes; lines above and below untouched; a space after an
  unterminated control word gets a terminating space first; what cannot be done cleanly
  returns nothing; `placeAfter` for ranges over all, after, and inside the line.
- `tst_linejoin` (4): a raised verse number stays only the number's; the delimiter takes
  the look before it; lines trimmed and empty ones dropped; alignment kept; empty input.
- `tst_textformat` (8): R59 in full, and `Common`.
- `tst_fontnames` (4): Qt-only naming plus `styleKey`, `saidByBoldAndItalic`,
  `postScriptStyle` (port the last three).
- `tst_textfills` (17): whole-text fill; ranges cutting runs, inside a run, over a
  paragraph break, over the whole; equal fills share a number; ranges carried to new
  words; unchanged written byte for byte; new fill over all / over part; back to a colour;
  a changed fill keeps unknown fields; media given a file; blur shared on a slide; unused
  fills not layered.
- `tst_textshadow` (5): the sigma table; a dot's shadow has all the dot's cover, sits at
  the offset, spreads by the sigma asked, at each working fraction; goes under what is
  there; none for a transparent colour.
- `tst_textscroller` (5): the two real boxes read; each change sets one field and keeps
  unknown fields; new-box defaults; `speed`; `positions` once and repeating.
- `tst_presentationedit`: reads and writes text boxes through `readText` / `writeText`.

There is **no unit test of `parseRtf` -> runs or of `writeRtf`'s bytes** beyond plain
text, and none of `layoutText` or `fittingScale` (they need real fonts). A port should add
them first: they are the vectors most worth sharing.

Scripted tests (`tests/ui/t/`): `fonts` (a made-up family from two foundries: named by its
PostScript name in the file, Light drawn lighter than Regular in editor, output and
preview, the menu lists it once and not as missing, a pick writes real names, a foreign
PostScript name is kept and drawn in the family's face of that style); `textformat`
(selection with Ctrl and Shift, every popover control, only-what-is-set, the arrows,
empty boxes, Revert byte for byte, when the popover closes, Apply This Text Style to
All); `textstyle` (Copy/Paste Text Style, chords kept, plain paste in the box's format);
`textfills` (each fill's pixels on output, preview, thumbnail and editor; each control;
the file after; the shared blur; the editor's stand-in); `scrolling` (read as
ProPresenter wrote it, one shader per box, still in a thumbnail, speed, pixels move, even
steps per frame, each control, once and gone, vertical layout). `paced` and `frames`
(Part 06) hold painting ahead and the timer-over-video rule.

Benchmark lines that are this part's: "open Words: to its slides all being drawn" (78
ms), "show Words: ... work in the click itself" (5.1 ms), "show Words: to the output
showing a slide" (19.7 ms median), and the eight "scrolling text" lines (0 uneven frames,
60 fps, 17-21 percent of a core) on the two-core laptop.

Good shared vectors to make from the Linux code with made-up or public-domain words: RTF
bytes -> runs as JSON; runs -> RTF bytes; `formatted` / `formatAt` cases; attributes ->
fill numbers and back; `fittingScale` and line-break positions for one freely licensed
font at fixed widths (expect small differences between engines: compare which word each
line starts with, not pixels); `positions`; `placeAfter`; a dot's shadow metrics.

## 9. Open questions and guesses

- **What RTF ProPresenter for Windows writes**: not known (font names by PostScript name
  or by family? numbered characters with fallback characters, which the stand-ins rule
  refuses?). Needs a presentation saved by ProPresenter on Windows.
- **Outline width against ProPresenter**: unmeasured for ordinary outlined text. One
  reading of a ProPresenter picture suggested its visible outline is about three times
  the app's (the file's 3 percent of the size is drawn as a centred stroke, half hidden by
  the fill). Waits on the maintainer.
- **Text shadow blur**: the radius-to-sigma mapping is Qt's MultiEffect, not measured
  against ProPresenter. Ports should start with the R39 table so all three agree, then
  measure on the Mac.
- **Line metrics**: line height, leading and the fit result follow Qt's reading of each
  font. Never compared line by line with ProPresenter.
- **`is_superscript_standardized`**: written true on new boxes, never read; what
  ProPresenter does differently when it is false is not known. Superscript size and rise
  are Qt's.
- **Title Case vs Start Case**: drawn alike here; ProPresenter's exact rules not checked.
  Small capitals are the engine's synthesis (Qt: capitals at 0.7 of the size, recalled).
- **Justified**: not drawn justified. Tab stops, indents, paragraph spacing, lists: not
  modelled, and lost when a text is rewritten.
- **Colour spaces** in the expanded colour table are read as sRGB.
- **Fonts**: R15 step 2 (family + style when the PostScript name is absent) is a guess at
  ProPresenter.
- **Fills**: R41 `stretch`, R44 proportionality and "what is behind", R45's mixed case,
  the saturation slider's range (0-2), a rotated element taking what is under its
  unrotated box.
- **Scrolling**: all of R52; the control names came from ProPresenter's help, not its
  window.
- **Transforms** (R30) and `placeAfter` (R13): guesses, the second agreed by the
  maintainer.
- **Popover** (R56): the guesses were confirmed by the maintainer on 2026-10-27, but
  ProPresenter's style menu probably lists each family's own faces (Light, Medium),
  which the four styles here cannot name.
- **Apple**: whether to write RTF with the app's writer (same bytes as Linux, loses tab
  stops) or the system's (keeps them, differs from Linux) is the maintainer's to decide.
