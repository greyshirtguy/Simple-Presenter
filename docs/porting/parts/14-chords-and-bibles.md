# Part 14: Chords and Bibles

Two things that put words on slides from somewhere other than typing. **Chords**: a song
can carry chords over its words (ProPresenter gets them with songs imported from
Multitracks and shows them on a stage screen); this app reads and shows them the same way
and adds two editors of its own, a chord sheet worked with the mouse and keys and a
ChordPro text editor. **Bibles**: a passage is found by typing a reference, and its verses
are flowed onto slides made from a theme, from Bibles the app comes with, ones the person
imports, or api.bible.

> **Read this first, Apple session (and Windows).** The maintainer's repository
> **github.com/greyshirtguy/Pro7ChordEditor** (MIT) is a written specification of this
> very chord editor, made from this app at version 0.82 and kept in step since: `spec/00`
> to `spec/12` (the file format, the chord rules, the chord sheet as numbered rules, the
> ChordPro editor, saving, and designs for a library window, kept copies and mending
> damaged files), `testdata/` (vector files made by running this app's own code, plus
> public-domain ChordPro songs and clean and damaged `.pro` files), `tools/` (the
> reference rules in Python: `signs.py`, `standins.py`, `keyfit.py`, and how to make the
> vectors again), `reference/simple-presenter/` (this app's chord source as it then was),
> and `mac/`, **a native Mac app in SwiftUI already begun from those pages**, with its own
> `mac/NOTES.md`. `windows/` holds the maintainer's older hand-written WPF editor. Clone
> it and read it before building chords; with the maintainer's agreement, take its Swift
> (rules, RTF stand-in writer, sheet layout) rather than writing them a third time. Where
> that repository and this page differ, this app's current source is the newer, and the
> difference is worth telling the maintainer about. Three of its vector files are already
> in this repository as `tests/unit/data/{signs,stand-ins-in-rtf,rtf-text}.json`.

## 1. What it does: the rules

### Chords: what one is (`src/chords.h`, `src/chords.cpp`; all plain functions)

- **C-R1 [Own]** A chord name is: a root note (letter A to G, then sharps `#` or else flats
  `b`; the signs U+266F and U+266D are read as the same), then a "quality" carried
  verbatim, then optionally `/` and a bass note. `parts()`: the bass is what follows the
  LAST slash, and only if all of it is a note ("C6/9" has quality "6/9" and no bass). A
  name not starting with a note is not a chord (`valid == false`). Unknown qualities are
  carried ("G1" transposes to "A1").
- **C-R2 [Own]** `couldBecome(typed)`: empty, or a note followed only by chord characters:
  letters, digits and any of `#/+-()` degree sign, slashed o, `^.,`, the two signs, and
  capital delta. No space. This is what a typing box lets through.
- **C-R3 [Own]** `tidied(typed)`: trimmed; root letter capitalised with `#`/`b`; bass note
  the same; everything between untouched ("f#M7/a" stays "F#M7/A", "bb" is "Bb").
- **C-R4 [Pro]** The key: the file numbers 21 key names in this order (enum
  `MusicKeyScale.MusicKey`): `Ab A A# Bb B B# Cb C C# Db D D# Eb E E# Fb F F# Gb G G#`
  (0 to 20) plus a scale, major or minor. The app writes a key as "E", "Bb", "F#m"
  (`keyName`, `keyNumber`, `keyIsMinor`: a name longer than one character ending in "m").
  Known from the proto and from Multitracks files.
- **C-R5 [Own]** Keys a picker offers: major `C Db D Eb E F F# Gb G Ab A Bb B`; minor
  `Cm C#m Dm D#m Ebm Em Fm F#m Gm G#m Am Bbm Bm`. A key the file has that is not in the
  list is put first in the picker.
- **C-R6 [Pro]** In the file a chord is written in the song's ORIGINAL key, whatever key it
  is shown in. Checked against Multitracks songs that ProPresenter then showed in other
  keys (a song in E shown in C sharp still holds E, A, B). So a chord is moved on its way
  to being drawn (`shown()`), and the file is never rewritten to change key.
- **C-R7 [Own, matched to what ProPresenter shows for the files to hand]** `transposed
  (chord, fromKey, toKey)`: each note moves by as many LETTERS and as many SEMITONES as
  the keys' own notes are apart, so it is spelt as the target key spells it (C#m in E is
  Bbm in Db, not A#m). The accidental is taken the nearest way round (within +-6). If the
  result would need a double sharp or flat, the plain name of that pitch is used instead,
  from the sharp table if the target key is written with sharps (its own accidental is
  sharp, or it is natural and one of G D A E B) and from the flat table otherwise.
  Unreadable chord, a key that is no key, or equal keys: the chord comes back unchanged.
  The exact code is `moved()` in `chords.cpp`; copy it.
- **C-R8 [Pro names, GUESS forms]** Four notations, numbered as the file numbers them
  (`Graphics.Text.ChordPro.Notation`): 0 Letters ("C#m7/E"), 1 Numbers ("6m7/1" in E),
  2 Numerals ("vi7/I"), 3 Do Re Mi ("Do#m7/Mi", fixed Do = C: `Do Re Mi Fa Sol La Si`).
  Numbers and Numerals count the note's place in the key's major scale, with `#`/`b`
  before the number for a note off the scale ("b7"); a MINOR key counts from its relative
  major (Am's places are C's). Numerals: a minor chord is a small numeral and loses its
  "m" (or "min"), a "dim" chord is small with a degree sign; the bass numeral is always
  capital. The forms of 1 to 3 are the app's GUESS at what ProPresenter writes
  (unconfirmed; no file shows it).
- **C-R9 [Own]** `shown(chord, originalKey, key, notation)`: transposed if both keys are
  given and differ, then notated in the key it is now in.
- **C-R10 [Own]** `diatonic(key)`: the seven chords of the key's scale, kinds
  `"", m, m, "", "", m, dim`; for a minor key the same seven rotated to start on its own
  note (Am: `Am Bdim C Dm Em F G`). These are what keys 1 to 7 give.
- **C-R11 [Own]** `completions(typed, key, used)`: offered in this order, each only if it
  starts with the tidied text, is not equal to it and is not already offered: the song's
  own chords most used first (stable), then the key's seven; then, if something is typed:
  after a slash (no bass yet, or a bass being typed) the chord's third (minor third for a
  minor quality) and fifth as bass, named from the flat table if the root is flat or F and
  the sharp table otherwise, then each of the key's notes except the chord's own root;
  otherwise the root plus each of
  `"", m, 7, m7, maj7, sus4, sus2, 2, add9, 6, 9, 5, dim, aug, m7b5, 11, 13`.
- **C-R12 [Own; the maintainer's, 2026-10-14]** Sharps and flats DRAWN as signs
  (`withSigns`): only for a name that is a chord with a capital root letter and nothing
  but chord characters; then every `#`/`b` of the root, those of the bass if its letter is
  a capital, and between them only a `#` or `b` that has a digit straight after it
  ("C7b9", "Dm7(b5)"; "Bm7b" half typed keeps its b). One UTF-16 unit for one, so places
  do not move. Never written to a file, the clipboard or ChordPro text. A setting turns it
  off. Held to `tests/unit/data/signs.json` (50+ cases), the same file the Mac and Windows
  editors are held to.

### Chords: in the file

- **C-R13 [Pro]** A chord is one entry of `Graphics.Text.attributes.custom_attributes`
  (the list that also holds capitalisation, original font, font scale, gradient/cut-out/
  media fills, background effect): a `range { start, end }` and `chord` (the name, a
  string, in the original key). Places are counted in UTF-16 units along the element's
  plain text, **a line break or paragraph break counting as one**. Worked out from
  Multitracks songs imported by ProPresenter.
- **C-R14 [Own, forced by damaged files]** Reading takes only `range.start` and the name,
  sorted by start (`proconvert::readChords`). The end is ignored because files saved by
  the maintainer's old Windows editor have ends that run past their line (see section 4).
- **C-R15 [Pro as Multitracks writes; counted]** Writing (`chords::ranges`): after
  `tidy()`, each chord's range is
  - on a line of words: from the chord to the next chord on the line or the end of its
    line (not including the line break), whichever is first, and never empty (at least one
    long);
  - on a line of chords alone (`isPlaceholders(line)`): its own stand-in only,
    `[at, at+1)`. Three chords are 0-1, 2-3, 4-5.
  Counted in 22 Multitracks songs: all 290 chords on chord-only lines are written the
  second way and 949 of 1,009 on lines of words the first (the other 60 are in two songs
  another program had saved). Until 0.82 the first form was written for every line.
- **C-R16 [Own]** `tidy(text, chords)`: names trimmed, empty names dropped; `at` clamped
  to `0 ... length-1`; a chord on a line break moves to the character before it unless
  that is also a line break; two at one place: the LATER given stands; sorted by place.
  Empty text has no chords.
- **C-R17 [Own]** `writeChords`: every non-chord custom attribute is kept, in its order;
  the chord ranges go after them, in theirs. The RTF and everything else in the element
  are not touched.
- **C-R18 [Own]** When words are edited (the Slides editor, reflow, Quick Edit), chords are
  carried: `carried(before, after, chords)`. The common prefix and common suffix of the
  two texts are "the same words": a chord in the prefix stays, one in the suffix moves by
  the change in length, one in the changed middle goes to the start of what replaced it;
  of two that end in one place the FIRST stands; then `tidy`.
- **C-R19 [Pro]** A line of chords with no words (intro, turnaround) is written by
  Multitracks as one stand-in character per chord with U+2001 (em quad) between them,
  each chord on its stand-in (places 0, 2, 4, ...). The stand-in is U+200B (zero-width
  space) in some songs and a plain space in others; a single chord on a slide of its own
  hangs on one space. `placeholders(count, standIn = U+200B)`;
  `isPlaceholders(line)`: non-empty and nothing but U+200B and whitespace. (A line of
  plain spaces therefore counts; whether it is one is told by whether it has chords.)
- **C-R20 [Pro]** The two keys: `Presentation.music.original` (the key the chords are
  written in) and `Presentation.music.user` (the key ProPresenter shows them in), each a
  `MusicKeyScale { music_key, music_scale }`. A presentation with no `music` names no key.
  **[GUESS]** a file with `original` and no `user` is taken as shown in its own key (no
  file seen is like that).
- **C-R21 [Own]** `setKey(key)`: sets `original`; sets `user` too only if the song named
  no key or its two keys were the same (someone who chose another shown key keeps it). It
  changes no chord. `setShownKey(key)`: sets `user` alone; refused for a song with no
  `music` ("Set its key first": a file with only `user` would read as a song in A flat,
  number 0). Each is one undo step holding the whole `music` message before and after
  (and whether it was there at all).
- **C-R22 [Pro, not done]** `Presentation.chord_chart` (a chord chart as a picture) and
  the data links `chord_chart` / `chord_pro_chart` are named in the UI ("Chord chart") but
  not shown.

### Chords: on the stage

- **C-R23 [Pro]** A text element has `Graphics.Text.chord_pro { enabled, notation,
  color }`. It matters on a stage layout's box that shows the current or next slide's
  text: the editor's Text tab has Chords: Show, a colour, and "As" (Chords, Numbers,
  Numerals, Do Re Mi). Setting any of them when no colour is stored writes white as the
  colour.
- **C-R24 [Own]** `Show.chordLines(next, source, name, transform, notation)` gives
  `[{ text, chords: [{ at, name }] }]`, one per line: the same visible elements, in the
  same order, as the slide's words are made of; each element's own chords, split by line
  (`at` now along the line), names already through `shown(name, originalKey, chordKey,
  notation)`. Notes have no chords. Text that is transformed on the way (one line, a word
  a line) has its lines and no chords. An element showing other words than its own has no
  chords. An element with no words is skipped unless it has chords (an intro). Empty lines
  before and after are trimmed.
- **C-R25 [Own]** The key shown is per presentation and per sitting: the picker over the
  slide grid (only for a presentation that has chords) starts at the file's `user` key,
  else "C"; picking writes nothing to the file and lasts while the app is open
  (`Main.qml` `chordKeys`, by presentation path). `Show.originalKey` is the live
  presentation's `original` key, or "C" if it names none.
- **C-R26 [Own]** Drawing (`ChordedText.qml`), deliberately unlike ordinary text:
  - one row per line, never wrapped: text too wide is made smaller until the longest line
    with its chords fits (factor = min(roomWidth / naturalWidth, roomHeight /
    naturalHeight), capped at 1 unless the element's scale behaviour is 3 or 4, which may
    also grow);
  - words in the element's family, size, bold, italic, colour, capitals, alignment; no
    stroke, no gradient; the element's shadow still applies;
  - chord font: same family, bold, 0.72 of the words' size; chord colour from the element;
  - if ANY line has a chord every line gets a chord row; if none has, no rows at all;
  - a chord row sits closer to its words by
    `0.5 * (chords.descent + words.ascent - height of capital H)` (never negative);
  - the whole line, chords and all, is aligned left / centre / right as the element's
    text; vertical alignment and insets as the element.
- **C-R27 [Own] The layout arithmetic (`qml/chordlayout.js`), used by the stage and the
  chord sheet alike; copy it exactly:**
  ```
  place(text, chords, words, chordsFont, gap):
    right = -infinity
    for each chord in order:
      width = chordsFont.advance(chord.name)
      x = max(words.advance(text[0 ..< chord.at]), right + gap)
      xs.push(x); widths.push(width); right = x + width
    wordsWidth = words.advance(text)
    return { xs, widths, width: max(wordsWidth, right), wordsWidth }

  characterAt(text, x, words): the largest i with words.advance(text[0 ..< i]) <= x
    (binary search), then min(i, max(0, text.length - 1))
  ```
  `gap` is 0.25 of the words' pixel size on the stage and `4 * zoom` on the sheet. The
  names measured are the names as drawn (with signs, on the sheet).

### The chord sheet (`qml/ChordSheet.qml`; the rules are the functions at its top)

The whole song is one sheet; the file is still per slide (a chord is written to its own
slide's text box). The rule numbers of Pro7ChordEditor's `spec/03-chord-sheet.md` (53a to
53h and so on) are cited in this app's comments; that page is the fuller statement.

- **S-R1** `PresentationEditor.song()` hands over, per slide in stored order, every text
  element that has words of its own (not linked text) as `{ row, slideId, group,
  groupColor, groupStart, label, element, text, chords, blank }`. A box with no words is
  left out unless it has chords. A slide with nothing (a BLANK slide) is handed over as
  one block with `blank: true`: its first text box not linked to anything, or, if it has
  none, `element: ""` (nothing is made until a chord is put there).
- **S-R2** Rows: each block's text split on line breaks, minus the empty lines its text
  ENDS with (an empty trailing line that a chord stands on is kept, with any before it); a
  box always has one line. A line is `alone` if `isPlaceholders(text)` or the block is
  blank. Usable for the spot: a line with text, or a blank slide's line; an empty line
  among words is not.
- **S-R3** Stops on a line: starts of words (`/\S+/g`); on a line of chords alone, places
  `0, 2, ..., 2 * chords.length` (each chord and one more for a new one).
- **S-R4 The spot.** One place (row, character) where the next chord goes, drawn as a
  bubble in outline. It follows the pointer to ANY character (with Shift: starts of words
  only); arrow keys go the other way about: Left/Right by stops (with Shift by character,
  skipping spaces and the second half of a surrogate pair), running off a line's end onto
  the next usable line; Up/Down to the line above or below ON THE SCREEN (within the
  slide, else the slide in the same column of the next grid row, or that row's last), to
  the stop nearest in x. The spot follows the pointer only when the pointer itself moves
  (a row laid out again under a still pointer does not take it). No chord goes on the
  second half of a surrogate pair. Over the gap between two words, the word AFTER is
  meant.
- **S-R5 Putting a chord** (`put`): a newly typed name has trailing slashes removed and
  must be a chord; a name the song already has (moved, copied, pasted) is put whatever it
  is ("N.C."). On a line of words: replaces any chord at that place. On a line alone:
  slot = min(count, round(at / 2)); the names list with that slot set is written by
  `setChordsAlone`.
- **S-R6 Keys at the sheet**: 1 to 7 put `diatonic(key)[n-1]` on the spot (key "C" if the
  song names none); a letter A to G opens the typing bubble seeded with it (capitalised);
  Enter or F2 opens it on the chord there with all selected; Delete or Backspace takes the
  chord at the spot; Ctrl+C copies the spot line's chords, Ctrl+Shift+C its whole group's;
  Ctrl+V pastes; Ctrl+Z / Ctrl+Shift+Z / Ctrl+Y undo and redo; Ctrl with minus, plus or
  equals, 0 zoom. While a chord from the strip is carried only Esc does anything.
- **S-R7 Typing**: the bubble takes only `couldBecome` text and offers `completions`; Up/
  Down pick, Right puts the picked one in the box to go on from, Enter keeps, Tab keeps
  and moves the spot to the next word from the place typed at, Esc throws away. While
  typing, the spot goes on following the pointer; a click on another place keeps what was
  typed and opens the bubble there; a click anywhere else on the sheet keeps it too
  (`settle`). **A box kept EMPTY (Enter or a click) takes off the chord that was there**
  (the maintainer's rule, 2026-10-13; rule 35a of the spec). Only Esc leaves it.
- **S-R8 Dragging a chord of the sheet**: moves it to any place on any slide; with Ctrl a
  copy. Along its own line of words: one change. Along a line alone: it changes places in
  the list. To another line: put there, then taken from here, joined as ONE undo step. Off
  the cards its bubble stays at the last place it was over and it lands there.
- **S-R9 A chord carried from the strip** (the key's seven, as buttons over the sheet;
  a click puts the chord on the spot): picking one up first keeps whatever was being
  typed. It lands ONLY where the lit bubble shows (over a usable line); let go over the
  strip, bare sheet, a frame or its foot: nothing. Shift: starts of words. Ctrl does
  nothing here. Near the bottom (44 pt) or top edge the sheet scrolls, up to 500 pt/s,
  proportional to nearness with a floor of 0.12; not upwards until the chord has once been
  clear of the top edge (it always enters over it). Esc gives it up.
- **S-R10 Copy** keeps, per usable line: for a line of words `[{ word, offset, name }]`
  (which numbered word, how far into it), for a line alone `{ alone: [names] }`. It is the
  sheet's own, NOT put on the system clipboard; the system clipboard's text at that moment
  is remembered so "nothing copied anywhere since" can be told.
- **S-R11 Paste** from the spot's line on, one copied line to each usable line: a line
  alone goes only onto a line alone (replacing its names), words only onto words (the
  target's chords are REPLACED by: same numbered word, `min(start + offset, max(start,
  wordEnd - 1))`, dropped if the word does not exist or the place is taken). Lines of the
  other kind are passed over. All changes of one paste are one undo step (each MADE change
  after the first joined to the one before). It says what happened in a sentence
  (`pasteSaid`): chords put on N lines, how many had no word, how many lines passed over
  and why. `pasteWouldReplace()` feeds the hint.
- **S-R12** A click on a line then Ctrl+V with NOTHING typed in the opened bubble, and
  nothing copied elsewhere since, closes the bubble unchanged and pastes there; Ctrl+C /
  Ctrl+Shift+C with the bubble empty copy the line or group.
- **S-R13 The highlighted line**: the line being typed on; else the spot's line while a
  chord is carried to it or the person is "at the sheet" (`attending`: pointer over a
  place, or keys moved or acted on the spot since); else none. Its words are drawn in the
  line colour (orange by default, a setting); a line alone has its rule lit, twice as
  thick.
- **S-R14 The line of hints** (`src/sheethints.*`, drawn by `HintLine.qml`): what is said
  for each situation, and how it is fitted, are plain functions with tests. The texts are
  in `sheethints.cpp` (the maintainer's words; copy them, with the platform's key names:
  Ctrl here, Command on the Mac). Situations: Nothing, Typing (two variants), Carrying
  (from strip / with Ctrl / plain), over the strip, with Ctrl held (copy and paste, both
  `needed`), OnChord, OnPlace. Fitting: as many hints from the first as fit side by side
  at size 1 (never fewer than the needed ones); if the needed do not fit, the needed
  stacked one under another at the first of sizes 1.0, 0.9, 0.8 at which each fits; the
  line's height is 30 or what the stack needs. Constants: word size 13, key size 12,
  between hints 18, within a hint 5, between stacked lines 4, sides 12, over and under 5,
  key height 20, least key width 22, key pad 6. Widths are measured once per string and
  kept; nothing asks the window to lay out as the pointer crosses chords.
- **S-R15 Layout**: every card of a song is one width (the widest slide's need: its widest
  line with chords plus card padding and frame, or its foot label) and the shape of a
  screen (`cardWidth * 9 / 16`) but never taller for that than four lines need; a grid row
  is taller only where one of its slides has more lines. Cards go across in song order, as
  many per row as fit. Unzoomed sizes: words 21 px, chords 14 px, bubble pad 7, card pad
  10; not zoomed: frame edge 4, foot 22, clear space around 6, side margin 6, top margin
  30. A line alone needs `44 * zoom` more width for the place past its last chord. Zoom
  steps `0.5 0.6 0.7 0.8 0.9 1 1.1 1.25 1.5`, usual 0.8 (Ctrl+0), kept between starts
  (app setting, not a file). Two steps so neither is redone needlessly: `measure()` (song
  or zoom changed) then `arrange()` (width changed too); a resize keeps the slide at the
  top of the view there.
- **S-R16** Each change is saved at once to the song's file and is one undo step. The
  words are never changed by the chord editors, with one exception: S-R17.
- **S-R17 Lines of chords alone and blank slides** (`PresentationEditor::setChordsAlone
  (row, element, line, names, joined)`), in this order:
  1. names are tidied; empty ones dropped.
  2. `element == ""` (a blank slide with no text box): with no names, nothing is done;
     otherwise a text box is ADDED: a copy of the nearest text box with words (slides
     before, nearest first, then after) with a new UUID, a unique name, its builds and
     data links cleared and its chords removed; if the song has no text box anywhere, one
     as the Slides editor's T makes.
  3. A box with no words and no chords (blank, or just added): with no names, left exactly
     as it is. Otherwise its whole text becomes one paragraph of zero-width-space
     stand-ins in the format the box keeps for typed text (its first run's font, size,
     colour), then chords at 0, 2, 4... The box's `Text` message as the file had it is
     remembered first (see 6).
  4. Otherwise the line must be `isPlaceholders` ("That is not a line of chords with no
     words." if not; a line with words or an empty line is refused whatever asks). New
     stand-ins: one per name, in the character the line hangs chords on now (plain space
     only if it has no U+200B and has a space, else U+200B); with NO names, ONE zero-width
     space whatever it had. Chords before the line keep their places; chords after it move
     by the change in length; the line's own (and one on its closing line break) are
     replaced.
  5. If the stand-ins differ from the old line, the RTF is changed WHERE IT STANDS
     (`rtfstandins::withLine`, Part 02; the rule's seven steps are in `src/rtfstandins.h`
     and its reference is `tools/standins.py` in Pro7ChordEditor): only the bytes of that
     line's own characters, read back and checked. Non-chord custom attributes that have a
     range get start and end moved by `rtfstandins::placeAfter` (a place before the line's
     end stays or comes back to the new end; a place at or past the old end moves by the
     difference) [GUESS that ProPresenter does the same]. If it cannot be done cleanly,
     the text box's words are written again whole by the app's RTF writer and the log says
     so (the Mac and Windows editors refuse instead, having no RTF writer).
  6. **A change of mind leaves the file byte for byte as it was**: if this presentation
     session made the stand-ins (remembered by slide id + element id, since duplicated
     slides share element ids) and the last chord is taken off and the box holds nothing
     else, an added box is removed from the slide, and a box that was there gets its
     `Text` message back exactly as the file had it (only if its look, apart from words
     and chords, is unchanged since). Forgotten when the presentation is closed, reverted
     or put back.
  7. If the line already is those stand-ins (chords renamed or reordered), no byte of the
     words is written, only the chords.

### The ChordPro editor (`qml/ChordProEditor.qml`)

- **P-R1** The text is composed from `song()`: an empty line between slides, `{c: Group}`
  over a group's first slide, then each line through `toChordPro` (chords in square
  brackets before the character they stand at; a line alone is `[C] [G] [Am]`; a blank
  slide is an empty line).
- **P-R2** Only chords can change. Every edit is checked (`check`): same number of lines;
  group and gap lines unchanged; with chords removed (`\[[^\[\]\n]*\]`) a line of words
  equals its words exactly, a line alone is blank; whatever is in brackets `couldBecome`
  a chord or is exactly a name the song already had. An edit that fails is put back at
  once. That one rule covers typing, paste, cut and drop.
- **P-R3** A song whose words contain `[` or `]`, or one whose own text does not pass
  `check`, is shown and cannot be changed here (a sentence says why).
- **P-R4** `[` types `[]` with the caret between; `]` at a `]` steps over; Backspace or
  Delete on a bracket takes the whole chord.
- **P-R5** Saving: a moment after typing stops, on leaving the editor, and when the app
  is left for another program. Only text boxes whose lines no longer say what they said
  WHEN THE TEXT WAS MADE FROM THE SONG are written (not "differ from the file": an untidy
  name or a chord past its words differs before anything is typed). Lines alone first
  (each through `setChordsAlone`, re-reading the song after each), then boxes of words
  through `setChords`; all of one saving is one undo step. Empty and half-typed brackets
  are left out of what is saved and left in the text. A chord typed after a line's last
  word hangs on its last character. A refused save makes the text again from the song.
- **P-R6** Its text size is a zoom of its own (same steps, usual 1), kept apart from the
  sheet's. Chords are coloured (default `#ffb45e`, a setting), group lines greyed.

### Common to both editors

- **E-R1** Reached by the switch in the editor's toolbar: Slides, Chords, ChordPro. The
  toolbar shows the song's two keys: **Key** (the written key; "None" if the file names
  none) and **Shown in**.
- **E-R2** "Autosave on" stands where a Save button would be; **Revert...** makes the
  song what it was when opened in the editor (asks first; the state just before is kept
  as a copy and Undo is offered for a few seconds).
- **E-R3** Settings, section Chords: chord colour in each editor, the sheet's lit-line
  colour, signs on or off. App settings only; no file says them.

### Importing a ChordPro file (`chords::parseSong`, then `src/songimport.*`, Part 15)

- **I-R1** Read: `{title}`/`{t}`, `{artist}`/`{subtitle}`/`{st}` (first wins), `{key}`
  (tidied), `{copyright}`, `{ccli}`; sections from `{start_of_verse}`/`{sov}`,
  `{start_of_chorus}`/`{soc}`, `{start_of_bridge}`/`{sob}` with a label if given (else
  verses numbered as they come, "Chorus"/"Bridge" plain the first time and numbered
  after); any other `{start_of_...}`, `{sot}`, `{sog}` is skipped to its end;
  `{comment}`/`{c}`/`{ci}`/`{comment_italic}` whose value is a heading, and a bare line
  that is only a heading ("Verse 2:", "[Bridge]", "PRE-CHORUS 2"), start a section (the
  list of heading words is the regular expression in `headingOf`; "VERSE 1" becomes
  "Verse 1"). An empty line ends an unnamed section, and is only a gap in a marked one.
  Lines starting `#` are dropped. Line endings of all three kinds.
- **I-R2** A line: `fromChordPro`. Brackets holding what could not be a chord (an
  annotation) are dropped. Chords with no words become `placeholders(n)` with chords at
  0, 2, 4... A chord after the last word hangs on the last character. Leading and
  trailing spaces go and chords move with the words.
- **I-R3** Slides: a group per section, `slidesOf(section, linesPerSlide)` (default 2
  lines per slide), key written to both `original` and `user`.

### Bibles

Bible mode is ProPresenter's Bible view under ProPresenter's names (toolbar button, or
Ctrl+Alt+B, ProPresenter's key). What ProPresenter's help does not show (how the bar is
laid out) is the app's guess; see section 9.

- **B-R1 [Own, a rule of the repository]** No Bible's words are in the app except the
  three public-domain ones in `bibles/`: King James Version (1769, no Apocrypha), Young's
  Literal Translation (1898), Bible in Basic English (1949/1964), made by `bibles/make.py`
  from eBible.org's VPL downloads into Zefania XML (KJV paragraph marks removed; 16 BBE
  verses with no words left out; spaces tidied; 31,102 verses in the usual numbering).
  `bibles/README.md` has each one's copyright standing as eBible.org states it (KJV:
  public domain except the UK; BBE: public domain in the United States, perhaps not
  elsewhere): shipping them is the maintainer's decision, already made for Linux. No
  other Bible goes into the repository or an app bundle.
- **B-R2 [Own]** Three sources in one list, in this order: Included (cannot be removed),
  imported XML files, api.bible's. The one chosen until another is: the first imported,
  else api.bible's NIV, NKJV or KJV, else the included KJV, else api.bible's first in
  English [GUESS, unconfirmed].
- **B-R3 [Own]** Import reads four XML kinds, told apart by their first elements
  (`biblexml::detect`): **Zefania** (`XMLBIBLE / BIBLEBOOK bnumber bname / CHAPTER
  cnumber / VERS vnumber`), **OSIS** (`osis / osisText / div type="book" osisID /
  chapter / verse osisID`, and verses as milestones `verse sID ... eID`), **Beblia**
  (`bible translation / testament / book number / chapter number / verse number`),
  **OpenSong** (`bible / b n / c n / v n`). Of a verse its words are kept with runs of
  white space made one space; notes, cross references, headings and Strong's tags (their
  words kept) are dropped; red letters kept where the file says (OSIS `q who="Jesus"`,
  Zefania `STYLE` in red). A file that is none of the four, or has no verses, is refused
  with a sentence. (The four are the kinds FreeShow imports; none of FreeShow's code is
  used: it is GPL.)
- **B-R4 [Own]** An imported file is COPIED as it came into the app's own data folder
  (`Bibles/`, beside `Bibles/index.json`: each file's name, the Bible's name and short
  name), never into a workspace. Only the lists (`included.json`, `index.json`) are read
  at start; a Bible is parsed when first looked in, off the UI thread, and kept in memory
  while the app runs. Settings list the imported ones and can remove one.
- **B-R5 [Own]** Books: the 66 of the Protestant canon, numbered 1 to 66, each with its
  English name, USFM id ("JHN", what api.bible uses) and OSIS id ("John"). Books outside
  them in a file are kept by their own names, numbered from 67. `bookNumber(name, own)`:
  a Bible's own names first, then ids, English names and usual short forms ("Matt", "Mt",
  "1 Cor", "I John", "Ps"), case, spaces and full stops not counting; a name may be cut
  short while it is still only one book's. Single-chapter books: "Jude 3" is verse 3.
  `chapterCount` is the English numbering, for the Book menu of an api.bible Bible.
- **B-R6 [Pro for the forms ProPresenter accepts, Own for the rest]** `bible::parse
  (typed)`: "John 3:16", "John 3.16", "John 3 16" (a verse); "John 3:16-18", "John 3 16
  18", en dash too (a stretch); "Matt 1 2 3" is Matthew 1:2-3 (as ProPresenter reads it);
  "Psalm 23" (whole chapter: verse 0 means first at a start and last at an end);
  "Gen 1:1-2:3"; "Ruth 1-2"; "John 3:16, 18, 20-21" (several stretches); "Jude 3". What
  cannot be read has no book. `written(reference)` writes "John 3:16-18" with an EN DASH,
  "Psalm 23", "Genesis 1:1-2:3", "John 3:16, 18".
- **B-R7 [Own]** `passage(bible, reference)`: the verses named, in order; an end past a
  chapter's or book's end means its end; none found is an error sentence.
  `referenceTo(verses)` gives the reference to exactly those verses (each slide's own).
- **B-R8 [GUESS made into the maintainer's rule 2026-10-15]** `<- Verse` and `Verse ->`
  GROW the passage by the verse before or after it, across chapters, never out of its
  book (the bar says when it is at the book's start or end; "a natural limit", the
  maintainer). Of api.bible only the added verse is asked for.
- **B-R9 [Pro options, per ProPresenter's help]** Slide options: Show Verse Numbers (the
  number as a superscript run followed by a space, before the verse's first word), Break
  on New Verse, Display Translation (its short name after the reference), Preserve Font
  Color (red letters, drawn `#ff5a4f` [GUESS at the red]); references: Verse References
  (each slide its own verses), Passage Each, Passage Last (default [GUESS]), No
  Reference. **[Own]** Flow: Even (default) or Fill.
- **B-R10 [Own]** Making slides (`Bibles::make`): each slide is a COPY of the chosen
  theme slide with everything on it. The words go in the "Verse" box: at first the box
  named Verse, Scripture, Bible, Text or Lyrics; the reference goes in the chosen
  "Reference" box, or "With Verse": a paragraph of its own after the words (run on after
  them where the box joins its lines: Single Line / Replace Line Returns). A box named
  "Copyright" gets the translation's copyright; other text boxes are left empty. The
  boxes chosen are remembered per theme slide BY ELEMENT ID, not name. "Plain (no
  theme)": white on black, one box named Verse at x 110, y 110, 1700 by 860.
  The verse box is used as the theme has it except that **its font is never scaled up or
  down** (every slide of a passage in one size; the maintainer's rule) and a transform
  that puts each word or letter on its own line is dropped; Single Line is KEPT (the
  maintainer: handy for lower thirds).
- **B-R11 [Own]** The slides are one group named for the passage, each labelled with its
  own verses, written as a presentation into a temporary folder that goes when the app
  closes, and opened in the grid like any presentation (clicked, stepped, taken live,
  ringed when live). Save as Presentation (into a library, under the passage's name),
  Save to Playlist (the same plus a row at the playlist's foot), Copy to Current
  Presentation (after the slide live in it, or at its end). A presentation clicked in
  the sidebar while in Bible mode is not shown: it becomes the target of Copy, and where
  leaving Bible mode goes. The presentation buttons over the grid are hidden in Bible
  mode. Entering Bible mode shows nothing, or the slides last made this run.
- **B-R12 [Own, the maintainer's request 2026-10-15] The flow (`src/bibleflow.*`).**
  Words are the verse texts split on white space, each knowing its verse, whether it is
  the verse's first, and whether it is red (its middle character lies in a red stretch).
  `fits(from, to)` lays the candidate slide's rich text out in the verse box's room (text
  measured only, no glyphs made) and is false if it is taller than the room or any line
  is wider (0.5 px slack).
  - **Fill** (ProPresenter's way [Pro per its help]): each slide takes as many words as
    fit. A word that does not fit alone gets a slide to itself.
  - **Break cost** after a word (`breakCost`), exactly:
    ```
    last word of the stretch                        0
    sentence end and next word starts a verse       0
    sentence end                                    1
    verse end, after a clause mark (; : dash)       2
    verse end                                       3
    clause mark (; : dash)                          4
    comma                                           6
    nothing between the two words                  20
    ```
    plus 8 if the cost is above 2 and the break leaves two words or fewer of the phrase
    on either side (counting neighbours of equal or higher cost: `fullCost`).
  - **Even**: with n = the number of slides Fill makes (never more), choose by dynamic
    programming over all breaks the least total of: each break's cost, plus for each
    slide `40 * ((size - share) / share)^2` where size is the slide's length and share
    the stretch's length / n (lengths by the `sizes` table in the code), subject to
    `fits`. With Break on New Verse each verse is a stretch flowed by itself.
  - **Kept slides**: when the passage has grown round a slide that is live, the slides up
    to it (Verse ->) or from it (<- Verse) stay exactly as they were, and the words before
    and after are each flowed by themselves.
  The weights are a first setting, tried only on made-up passages. The known failures
  (phrases longer than a slide, "St." taken for a sentence end, quotations not followed,
  poetry flowed as prose, marks differing between translations, languages without
  spaces) are listed in `bibleflow.h` and on the feature page; keep that list with the
  rule.
- **B-R13 [api.bible's terms as the code honours them]** `src/apibible.*` (no network in
  it) and `Bibles` (the asking): header `api-key`; `GET /v1/bibles` for the list (asked
  when Bible mode first opens); a passage id per stretch ("JHN.3.16-JHN.3.18") or per
  whole chapter ("PSA.23"), content as JSON without notes or headings, verse numbers in,
  with a FUMS token; at most 200 verses a request (longer passages in parts); the
  copyright from the answer shown under the bar and in a Copyright box; **nothing fetched
  is written anywhere** except into slides the person saves (the maintainer: "do the
  lookups live every time"); **FUMS**: after a passage has been shown its tokens are sent
  to fums.api.bible with a device id (a random UUID made once and kept in `Bibles/device`)
  and a session id (a random UUID per run), neither saying anything of the person.
  Timeouts 20 s. Errors are said in api.bible's own words where it gives them.
- **B-R14 [Own, a rule of the repository]** The key: none is in the repository or a
  release. A build takes one from CMake's `SIMPLEPRESENTER_API_BIBLE_KEY` or
  `packaging/api-bible-key.txt` (git-ignored); a key typed in Settings > Bibles (kept in
  the app's settings) takes its place. With neither, api.bible's Bibles are not offered
  and the panel says why. The maintainer decided (2026-10-15) to tell users to get their
  own key; the released package has none. The ESV is not on api.bible.
- **B-R15 [Own]** Which theme, boxes and options were used is remembered between starts
  (app settings).

## 2. ProPresenter's files it reads and writes

Chords (all in a presentation's `.pro` file, message `rv.data.Presentation`):

| Where | Field | Read | Written |
| --- | --- | --- | --- |
| each text element, `Graphics.Text.attributes.custom_attributes[]` | `range.start`, `range.end`, `chord` | start and name only | all chord entries replaced, others kept in order before them |
| `Graphics.Text.rtf_data` | the words | plain text, for places | only for a line of chords alone (stand-ins), in place |
| other `custom_attributes` with a range | `range` | | only moved when a stand-in line grows or shrinks |
| `Presentation.music.original`, `.user` | `music_key`, `music_scale` | both | by Key and Shown in; both by an import |
| `Graphics.Text.chord_pro` | `enabled`, `notation`, `color` | yes | by the Text tab's Chords controls |
| slide `elements[]` | a whole element | | one added for a blank slide's first chords; removed again on a change of mind |
| `Presentation.chord_chart`, data links `chord_chart` / `chord_pro_chart` | | named only | never |

Traps: element ids are NOT unique across slides (a quarter of real songs have the same id
on different slides, from duplicated slides): key anything remembered by slide id and
element id together. A box "with no words" in real files often holds one stray space.
Chord range ends in the wild are unreliable. A song imported or chorded here is not marked
as a Multitracks song (that mark is for songs licensed from them): do not set it.

## 3. How the Linux app does it

| File | Holds |
| --- | --- |
| `src/chords.h/.cpp` | All chord rules above as plain functions over strings: keys, parts, tidying, signs, transposing, notations, diatonic, completions, tidy, carried, ranges, ChordPro both ways, stand-ins, `parseSong`, `slidesOf` |
| `src/chordsbridge.h/.cpp` | `Chords` (a QML singleton handing those over as plain lists and maps; also `copiedText()` from the system clipboard and `describeFile(path)` for the import's preview), `SheetHints` (singleton: `hints()`, `fit()`, `sizes`; measures hint text widths in the UI font and caches them), `ChordHighlighter` (a syntax highlighter colouring chords and group lines in the ChordPro text) |
| `src/sheethints.h/.cpp` | The line of hints: what is said when, and how it is fitted into a width |
| `src/proconvert.*` (Part 01) | `readChords`, `writeChords`, chords in an element's map (`chords`, `chordsOn`, `chordNotation`, `chordColor`, `chordStyle`), carrying chords through `writeText` |
| `src/presentationeditor.*` (Part 13) | `song()`, `usedChords()`, `setChords()`, `setChordsAlone()`, `key`, `shownKey`, `setKey()`, `setShownKey()`, the memory of what was made for blank slides |
| `src/rtfstandins.*` (Part 02) | Stand-ins changed where they stand in the RTF; `placeAfter` |
| `src/show.*` (Part 04) | `chordLines()`, `originalKey`, `chordKey` (changing either bumps the show's revision so stage boxes redraw) |
| `qml/chordlayout.js` | `place`, `characterAt` |
| `qml/ChordedText.qml` | Words with chords on a stage box |
| `qml/ChordSheet.qml` | The chord sheet: rules as functions at the top, then layout (`measure`, `arrange`), then drawing |
| `qml/ChordProEditor.qml` | The ChordPro editor |
| `qml/HintLine.qml` (Part 18) | Draws the hints |
| `qml/Editor.qml`, `qml/SlideGrid.qml`, `qml/EditorInspector.qml`, `qml/Main.qml` | The mode switch and key pickers; the Key picker over the grid; the Text tab's Chords controls; `chordKeys` and the bindings into `Show` |

Flow: everything runs on the main (UI) thread; none of it is in a click's path except
`chordLines`, which a stage box asks for when the show's revision changes (a few string
operations per line). Every chord change goes `ChordSheet -> PresentationEditor.setChords
/ setChordsAlone -> change(row, ...)`, which edits the parsed protobuf message in memory,
keeps a copy of the file first, writes the whole file and records an undo step; the sheet
then reads `song()` again and lays out again (the row items are remade on every change:
anything pointing at a row looks it up again). The sheet's rule functions are run
headless to make the vectors the Mac and Windows editors are held to, which is why they
keep their names and touch only plain data.

## 4. Why it is the way it is

- **One sheet for the whole song** because chording thirty slides one at a time is slow.
  First built as one column with every card as tall as the tallest slide: on a library of
  400 songs a window showed about three lines and was half empty; as a grid it shows nine
  or so.
- **The spot follows the pointer while a chord is typed** so a run is click, type, click,
  type with no key to say "done". Typing is thrown away only by Esc.
- **Hints by situation, never by the clock.** One sentence that said ten things was not
  read (the maintainer, after two days with the Mac editor, "did not realise I could hover
  and press delete"). For a day the Mac's cycled ten tips every nine seconds; dropped at
  the maintainer's word. Sentence case. Fitted by arithmetic on cached widths because the
  text changes as often as the pointer crosses a chord.
- **Ranges as Multitracks writes them** (C-R15), from counting real files, since its songs
  are what ProPresenter is given chords by. Whether ProPresenter draws differently for
  either form is not known.
- **Stand-ins changed in place in the RTF** (2026-10-13) so that a text box is not
  rewritten for one invisible line: the app's writer does not carry tab stops, indents or
  lists, and resets the attributes beside the text. All three editors (Linux, Mac,
  Windows) are held to the same cases so they write the same bytes.
- **Ranges of other attributes move with a stand-in line**: of 164 text boxes with a line
  of chords alone in the libraries looked at, 96 say of all their words that they are in
  capitals; with a chord taken off, that range left alone would end past the last
  character.
- **A line alone that loses its last chord keeps one zero-width space.** Left empty it
  could take no chord again; left with the plain space it had, it would read next time as
  a stray space.
- **Nothing is added to a slide that is not needed, and a change of mind takes it out
  byte for byte** (2026-10-10, at the maintainer's word, for blank slides).
- **A chord on a line of chords alone is one character long** and **a blank slide takes
  chords**: both asked for by the Mac session and decided by the maintainer on 2026-10-10.
- **Signs as a skin only** (2026-10-14): "just a visual skin - not changing the underlying
  data". Default chord colour made orange the same day.
- **The ChordPro editor saves only boxes that were typed in**, judged against the text as
  first composed: judged against the file, typing in one box wrote every box whose chords
  were untidy. And a name the song already has is let through: before, one "N.C." made a
  whole song uneditable there with nothing saying why.
- **What the maintainer's old Windows editor did to files** (read from its code and three
  files; ports must read such files and should not write like it):
  - every chord's range ends at the NEXT chord's start even on a later line (30 of 89
    chords in one saved file cross a line break; none in Multitracks originals), which
    makes ProPresenter repeat the chord on the next line. Mechanical repair: end each
    range at its own line or the next chord on that line (which is what writing by C-R15
    does);
  - it counted positions over the lines joined WITHOUT line breaks, so a chord placed by
    hand in it on line n sits n-1 characters left in ProPresenter (deduced; not yet seen
    in a file);
  - flat or sharp keys loaded as "nothing picked" and were saved as key 0, A flat major;
  - it saved a copy named "<name> (Chords).pro" without changing the id, read and wrote
    only the first element of each slide, and took a lyric line starting "[" for a chord.
- **Dead end, do not repeat:** reading a chord's range end as where the chord "applies".
  Only the start is trustworthy.

## 5. What is Qt's or Linux's and does not carry over

- `QString` counts UTF-16 units, which is also how the file counts. Swift `String` counts
  characters: do ALL chord arithmetic on `String.utf16` offsets (or `NSString`). C#
  strings are UTF-16 already.
- `FontMetrics.advanceWidth` (Qt's text advance for a prefix) is what `place` and
  `characterAt` measure with. A port needs the same notion: the advance of the prefix
  string in that font, including kerning.
- `QSyntaxHighlighter` on a `TextEdit` document colours the ChordPro text.
- `QClipboard` for "has anything been copied since".
- The sheet is a `Flickable` with a `Repeater` of row items remade on every change; QML
  key handling (`Keys.onPressed`, `event.text`) and hover handlers.
- Nothing here is Linux's. Ctrl is the shortcut key here and on Windows; Command on the
  Mac (the hints name it).

## 6. Building it again: Apple

- **Rules**: a Swift package target with no UI (`ChordRules`): the functions of
  `chords.h` and `sheethints.h` line for line, tests translated from `tst_chords.cpp` and
  `tst_sheethints.cpp`, vectors read from the JSON files. Pro7ChordEditor's `mac/` has
  most of this in Swift already (known from the maintainer's notes; read it and ask before
  taking it).
- **Text positions**: `(text as NSString)` / `utf16` views throughout.
- **Measuring**: Core Text. `CTLineCreateWithAttributedString` of the prefix and
  `CTLineGetTypographicBounds` for its advance, or one `CTLine` for the whole line and
  `CTLineGetOffsetForStringIndex(line, utf16Index)` for every chord at once (cheaper, and
  it respects kerning and ligatures; to check that it matches prefix advances closely
  enough for the vectors). Font metrics for "closer": `CTFontGetAscent`,
  `CTFontGetDescent`, and the cap height `CTFontGetCapHeight` in place of the tight
  bounding box of "H" (to check they agree to a pixel).
- **Stage drawing**: a custom layer or Metal-backed text picture per box, drawn off the
  main thread when the live slide or key changes, never per frame; `CTLineDraw` per line
  and per chord.
- **Chord sheet (Mac only)**: AppKit view with its own drawing and hit testing (an
  `NSView` in an `NSScrollView`, layer-backed, tracking areas for hover, `keyDown`,
  `flagsChanged` for the held modifier), or SwiftUI `Canvas` as the existing Mac editor
  does it (to check which it uses). Dragging with autoscroll: `NSView.autoscroll(with:)`
  or a display-link timer. The typing bubble: an `NSTextField` child with a custom
  formatter doing `couldBecome`. Pinch: `magnify(with:)`.
- **ChordPro editor**: `NSTextView` with `textView(_:shouldChangeTextIn:replacementString:)`
  to apply P-R2 before the change, and attributes on its `NSTextStorage` for the colours.
- **RTF stand-ins**: a port of `rtfstandins` operating on the RTF bytes (`Data`), NOT
  `NSAttributedString` round-tripping, which would rewrite the whole RTF (Part 02).
- **Clipboard**: `NSPasteboard.general.changeCount` tells "copied since" better than
  comparing text (a note: this app compares text because Qt offers no count).
- **Sandbox**: nothing here needs an entitlement beyond the workspace folder access.

### On the iPad

First form: **show chords on the stage** (C-R23 to C-R27: needed for the stage layout to
be right, small, and all rules already in the shared core), keep the **Key** picker over
the slides, and carry chords through Quick Edit (C-R18, which the shared core does
anyway). **Leave out both chord editors and the ChordPro import**: they are keyboard and
hover designs (the spot follows a pointer; hints depend on hovering; Ctrl-held hints) and
would need a new touch design. If one is wanted later, the chord sheet with tap for the
spot, the strip's seven as the main input and drag for moving is the natural start;
Pencil hover or a trackpad could bring the spot back. This is this page's view; the
maintainer has not said.

## 7. Building it again: Windows

- **Rules**: a .NET class library with no UI; C# strings are UTF-16 so places carry
  over directly. xUnit tests translated from the two unit tests; vectors read with
  `System.Text.Json`. The old WPF editor in Pro7ChordEditor's `windows/` is NOT a model
  for file writing (section 4); that repository's spec pages are.
- **Measuring**: DirectWrite. One `IDWriteTextLayout` per line and
  `HitTestTextPosition(index, false)` for each chord's x (UTF-16 indices), or
  `GetMetrics().WidthIncludingTrailingWhitespace` of a prefix layout. Trailing whitespace
  must be INCLUDED in an advance (a prefix ending in a space), which plain `Width` leaves
  out. Font metrics: `IDWriteFontFace.GetMetrics` (ascent, descent, capHeight) scaled to
  the size. In C# through Win2D (`CanvasTextLayout.GetCaretPosition`,
  `LayoutBoundsIncludingTrailingWhitespace`) or Vortice/CsWin32 (a dependency to agree).
- **Stage drawing**: Direct2D into a D3D11 texture per box when its lines change.
- **Chord sheet**: a Win2D `CanvasVirtualControl` (or a `SwapChainPanel`) inside a
  `ScrollViewer`, drawing cards itself with pointer and key events (`PointerMoved`,
  `KeyDown`, `CoreWindow`/`InputKeyboardSource` key state for held Ctrl), or XAML
  `ItemsRepeater` of cards if measured to be quick enough (the sheet relays out on every
  chord change, so prefer own drawing). The typing bubble: a `TextBox` with
  `BeforeTextChanging`.
- **ChordPro editor**: a `TextBox` cannot colour ranges; `RichEditBox` can
  (`ITextDocument` character formats) and has `TextChanging`; check P-R2 against
  `RichEditBox` plain text with line endings normalised (it uses `\r`).
- **Clipboard**: `Clipboard.GetContent()` plus the `ContentChanged` event, or
  `GetClipboardSequenceNumber` by P/Invoke.

## 8. Tests that hold it

**Unit, `tests/unit/tst_chords.cpp`** (17 groups; port line for line): key numbers and
names both ways, every picker key valid; `parts` (bass, "C6/9", "G1", invalid names);
`couldBecome` and `tidied`; transposing spelt as the key spells it (the Multitracks cases
E to C#, A to Db), unchanged cases, there and back in every major key, a note outside the
key, no double sharps; **an exhaustive sweep, 42 keys by 42 keys by 21 roots = 37,044
chords, each landing on the right pitch with a name at most two characters**; the four
notations including minor keys and `shown`; `diatonic` for C, E, Bb, Am; `completions`
order; `tidy`; `carried` (word corrected, line added before or after, words removed,
nothing left); `ranges` on lines of words and on lines alone and mixed (the expected
spans are spelt out, e.g. "0-4 4-7 8-9 10-11 12-17"); ChordPro there and back; stand-ins;
`parseSong` on a file exercising every directive form; a file with no directives;
`slidesOf`; signs against `signs.json`.

**Unit, `tests/unit/tst_sheethints.cpp`**: what is said in each situation, and the fit
(side by side, needed ones never dropped, stacked sizes, heights).

**Unit, `tests/unit/tst_rtfstandins.cpp`** (Part 02) against `stand-ins-in-rtf.json` and
`rtf-text.json`: the bytes written for a stand-in line.

**Vectors already shared with the Mac and Windows chord editors** (in Pro7ChordEditor's
`testdata/vectors/`, 16 files made by this app's own code; three copied here): signs,
stand-ins in RTF, RTF text, ranges, place-after, the sheet's rules run headless. These
are ready-made shared vectors for all three ports: use them before writing new ones.

**Scripted (`tests/ui/t/`)**: `chords` (the sheet end to end: spot, 1 to 7, typing and
completions, drag, delete, undo, the stage showing chords and the key picker), `chords2`
to `chords5` (later rounds: blank slides and the byte-for-byte change of mind, lines
alone, copy and paste with its sentences, the strip drag, hints, signs, zoom, the
ChordPro editor's check and saving, Revert). They need the two songs in the git-ignored
`tests/ui/fixtures/songs/` and cannot be run elsewhere.

**Port first**: `ChordRules` with all of `tst_chords`; then `readChords`/`writeChords`
on a real Multitracks song with a byte comparison of everything but the chord entries;
then `place` against measured widths; then the stage drawing.

## 9. Open questions and guesses

- Numbers, Numerals and Do Re Mi forms are guesses at ProPresenter's (C-R8).
- A song chorded or imported here has not been opened in ProPresenter yet (as of the
  feature page). Whether ProPresenter shows a blank slide's chords made here as it shows
  a Multitracks intro's, is content with the added text box, and makes nothing of a
  stand-in line with no chords: all guesses.
- `placeAfter` for non-chord ranges is a guess at what ProPresenter's text system does.
- What RTF ProPresenter on WINDOWS writes is not known; the in-place stand-in rule was
  written against Apple's RTF. The Windows session can find out.
- `music.original` without `music.user`: taken as shown in its own key (guess).
- The trackpad pinch on the sheet has never been tried by hand on Linux.
- Whether the maintainer wants any chord editing on the iPad: not asked.
- An unexplained file: a song in the maintainer's library, not from Multitracks, with 8
  chords each exactly 4 long; nobody knows what wrote them.
