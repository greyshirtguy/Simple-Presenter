# Part 03: Drawing a slide, the slide grid and slide pictures

This part is the one component that draws a slide (on a screen, in a thumbnail, in the
editor, on a stage layout), the middle of the operator window where the slides of the
presentation being viewed are laid out as a grid of thumbnails to be clicked, and the three
kinds of small picture the app makes: thumbnails of media files, pictures of slides for
ProPresenter's API (which ProPresenter Remote shows), and the Current Slide / Next Slide
picture of a stage layout. The audience sees a slide exactly as its thumbnail showed it; the
operator sees every slide small, in its group's colour, with a ring round the live one, and
takes one live with a click, a hotkey or its number.

Hand-overs: how words are laid out and painted is Part 02; media playback and the Media
Inspector's look (crop, turn, flip, effects) are Part 07; transitions and builds are Part 06;
what "going live" does to the show is Part 04; the files a slide is read from and written to
are Part 01; Screen Previews and stage layouts are Part 10; the editor is Part 13.

## 1. What it does: the rules

### A. One slide, drawn

R1 [Own]. **One renderer.** The same drawing code draws a slide on the output, in a grid
thumbnail, in the previews, in the editor and in an API picture. There is no simplified
renderer for small ones, so a thumbnail cannot differ from what is shown (`qml/Slide.qml`
header). A port may draw into a bitmap instead of live items, but it must be the same code.

R2 [Pro]. **Slide space.** A slide has a size in its file (`Slide.size`); none, or zero, is
1920 x 1080. Everything in it is in slide units. Drawn into a box of w x h pixels:

```
u = min(w / slideWidth, h / slideHeight)
the slide is a rectangle slideWidth*u by slideHeight*u, centred in the box, clipped to itself
every length (positions, sizes, stroke widths, shadow offsets and radii, font sizes) is * u
```

Text is rasterised at the size it is shown at, never scaled up from a fixed texture.

R3 [Pro]. **Background.** The slide's `background_color` is drawn only when
`draws_background_color` is set. Otherwise the slide is transparent wherever it has no
content (what is behind it shows: the media layer on a screen, black in a grid thumbnail, a
checkerboard in an API picture).

R4 [Pro]. **Elements.** Drawn in the file's order, later over earlier. Each element has a box
(`bounds`), `rotation` (degrees, handed to the drawing as a clockwise turn about the box's
centre), `opacity` (multiplies the whole element: shape, words, shadows), and is one kind of
thing whether it is "a text box", "a shape" or "a picture": a shape with a fill, a stroke,
a shadow, feathered edges, and words over it with their own shadow.

R5 [Pro, part GUESS]. **Whether an element shows.** Settled once when the slide is read
(`proconvert::toSlideMap`), except rules that depend on something that changes while the
slide is on show:
- `hidden` in the file: not drawn.
- A visibility link (`DataLink.visibility_link`) has a criterion (0 all, 1 any, 2 none) and
  conditions. "Another element has text / has no text" is judged on the text that element
  actually shows (after linking and transforms), trimmed. With "any" and no conditions at
  all, it shows.
- A condition about something the app does not track counts as met [Own].
- A condition about a timer is asked while drawn (`Timers.meets(id, name, criterion)`), each
  second.
- A condition that another element has text, where that element shows the stage message, is
  asked while drawn (`(stageMessage != "") == hasText`). An element with such a rule is NOT
  hidden by `hidden` in the file [GUESS: two of three such boxes in ProPresenter's own stage
  layouts were hidden in the file with this rule; the file's `hidden` is taken to be how the
  rule last came out].
The code, `Slide.qml` `showsNow` and `toSlideMap`:

```
case ANY:  visible = conditions.isEmpty() || met > 0
case NONE: visible = met == 0
default:   visible = met == conditions.size()
```

R6 [Pro]. **What words an element shows** (`displayText`), worked out once:
- its own text; or, linked to another element of the slide (found by id, failing that by
  name), that element's plain text put through the link's transform, in the look of this
  element's first run (never superscript) and its first paragraph's alignment;
- then the element's own text transform (single line; line returns replaced by a delimiter;
  one word a line; one letter a line);
- linked to something live (R14), a stand-in of the same shape: a timer at nothing, the
  clock at noon on 2000-01-01, otherwise no words;
- linked to something the app does not follow (`linkKind` "other"): nothing [Own: its own
  text is only a sample, which shown would pass for the real thing]. The editor alone draws
  the sample.
The slide's `plainText` (used by Easy View, Table View, search and stage boxes) is the
trimmed text of the elements that show, each once: not an element that repeats another's,
not a live-linked one; joined by line breaks.

R7 [Pro]. **Fill.** `fill.enable` and one of: a colour; a gradient; media; a background
effect (blur or invert of what is behind the box: Part 02's text fills). A fill "shows" when
it is on and is a colour, a gradient, a video input, a picture whose file is found, or a
background effect. A VIDEO as a shape's fill is not drawn [Own, a gap]. Three kinds are kept
by ProPresenter as a link beside a fill that only stands in for them: a Screen Preview
(`data_links.output_screen`, kind "screen"), a picture of the live or next slide
(`data_links.slide_image`, kind "slideImage"), and (as media) a video input (kind "input").
Whether those are drawn at all is the fill's own switch.

R8 [Pro]. **Shape.** `path.points` with fewer than two points is a plain rectangle. Otherwise
`path.shape.type`: rectangle, rounded rectangle, ellipse, right arrow, anything else
("other": drawn from its outline, never made here). Each point is on the unit square with
two bending points: `[x, y, q0.x, q0.y, q1.x, q1.y]` (q0 bends the outline on its way into
the point, q1 on its way out). The outline is a closed run of cubic curves:

```
move to p[0]
for i in 1..n:  cubic to p[i mod n], control1 = p[i-1].q1, control2 = p[i mod n].q0
close            (all scaled by the element's width and height)
```

A rounded rectangle is NOT drawn from its points but from `rounded_rectangle.roundness`
(clamped 0..0.5): corner radius = roundness * min(width, height), circular arcs, so the
corners stay round in the element's own proportions whatever the stored points say
(`SlideElement.qml` `outlinePath`). What the app writes for the shapes it makes is in
`proconvert.cpp` `setShapePath` (ellipse: four points with bend 0.5522847498; arrow: shaft
half the height, head over the last two fifths of the width).

R9 [Pro, simplified]. **Gradient.** Linear only, from the FIRST stop's colour to the LAST
stop's, along `angle` (degrees anticlockwise from pointing right):

```
along = angle * pi / 180
reach = |w/2 * cos(along)| + |h/2 * sin(along)|
start = (w/2 - cos(along)*reach, h/2 + sin(along)*reach)
end   = (w/2 + cos(along)*reach, h/2 - sin(along)*reach)
```

Middle stops, `blend_point`, `length`, and the radial and angle types are not drawn (R17).

R10 [Pro]. **A picture as a fill.** Fitted by the media's scale behaviour (0 fit inside, 1
fill and cut off at the box, 2 stretch), then cropped, turned, flipped and given effects as
its Media Inspector sets it (Part 07). Clipped to the box; in a shape that is not a rectangle,
cut to the shape by a mask of the outline. It is decoded no larger than it is shown
(`readSize` = the item's size in device pixels), off the drawing thread.

R11 [Pro]. **Stroke.** `stroke.enable` and width > 0: colour and width (slide units). A
plain rectangle's stroke is drawn inside the box (Qt's `Rectangle` border); any other
shape's is centred on the outline with mitre joins. Which ProPresenter does for a rectangle
has not been compared [GUESS by default of the toolkit]. Dashes are not drawn (R17).

R12 [Pro, approximated]. **Feather.** `feather.enable` and radius > 0: the fill (not the
stroke, not the words) fades from nothing at the edge to all there `feather.radius *
min(width, height)` pixels in. Only for a rectangle, a rounded rectangle and an ellipse (the
shapes whose edge has a formula); an arrow or "other" is not feathered. The whole rule is
`shaders/feather.frag`:

```
place = (uv - 0.5) * extent;  half = extent / 2
ellipse:   inside = (1 - length(place / half)) * min(half.x, half.y)
otherwise: r = rounded ? corner : 0;  beyond = abs(place) - half + r
           inside = r - length(max(beyond, 0)) - min(max(beyond.x, beyond.y), 0)
colour = premultiplied fill * smoothstep(0, feather, inside)
```

Starting amount in the editor is ProPresenter's own. `feather.style` is not read.

R13 [Pro, blur a GUESS]. **Shadows.** Two: the shape's (`element.shadow`) and the words'
(`text.shadow`). Colour alpha = colour's alpha * `opacity` (clamped). The angle is
anticlockwise with y up:

```
offsetX =  offset * cos(angle);  offsetY = -offset * sin(angle)     (slide units, then * u)
```

The blur: Qt's MultiEffect with `blurMax 64`, `shadowBlur = min(1, radius * u / 32)`, so its
"blur radius" is 2 * radius * u pixels, capped at 64. Measured (2026-10-29), that radius
gives a Gaussian sigma of: 3.2 -> 0.75, 6.4 -> 1.25, 9.6 -> 1.75, 12.8 -> 2.25, 16 -> 2.75,
19.2 -> 3.25, 25.6 -> 4.75, 32 -> 6.75, 38.4 -> 8.75, 51.2 -> 13.5, 64 -> 18.75 (not
linear). What ProPresenter's radius means as a Gaussian has not been measured; a port should
match this table to look like the Linux app, and say it is a guess at ProPresenter.

R14 [Pro]. **Words that change while shown.** An element linked to one of these asks for its
words as it is drawn, in its own style, and is redrawn only when the words change: a timer
(once a second; with hundredths shown, 30 times a second where `effects` is on and 5 times a
second in a small picture); the clock (by the second); a video's countdown; a playback
marker; the live or next slide's text or notes (a stage layout); the copyright; the stage
message; timecode (30 a second) and its status; a message of the messages layer. Colour
Triggers recolour a timer's or a countdown's words with the same tick. This holds in a grid
thumbnail too: a thumbnail of a slide with a timer box ticks. The sources are other parts
(Timers, Clocks, Show, Messages, Timecode); `SlideElement.qml` `liveLinkText` is the switch.

R15 [Pro]. **Stage message flash.** A plain box (rectangle, plain fill) linked to the stage
message with `should_flash` has its flash colour for a fill, on and off, for two seconds
after the stage is told something. With no colour in the file it is RGB 255,45,33 [seen in
ProPresenter's own layouts]. A box that is not plain does not flash [Own].

R16 [Own]. **What is drawn where** (the `effects`, `pictures`, `standIns` switches):

| Where | Shadows, feather | Screen Preview fill | Slide Image fill | Video input fill | Scrolling text |
|---|---|---|---|---|---|
| A screen | yes | drawn | drawn | live, every frame | scrolls |
| Operator's preview of a screen (Part 10 has its rules) | for a stage screen; elsewhere see Part 10 | drawn | drawn | live, a frame per 100 ms (every frame for a stage) | scrolls |
| Grid thumbnail, API picture | no | nothing | nothing | the input's still thumbnail | still |
| Editor canvas | yes | the file's stand-in fill | stand-in | live, per 100 ms | still |
| Inside a picture of a screen | where the element is >= 270 slide units high | at most two deep, never a screen already above it | drawn | live | scrolls |

A grid of thumbnails each drawing a screen and borrowing a video's frames would cost more
than the show itself: that is why a thumbnail draws none of them.

R17 [Own]. **In the file and NOT drawn** (kept untouched on a write): an element's
`flipMode`; `aspect_ratio_locked`; stroke `style` and `pattern` (dashes); gradient `type`
(radial, angle), `length`, middle stops and blend points; feather `style`; shadow `style`; a
video as a shape's fill; a fill of an unknown kind; text scale behaviour 1 (the box's height
suiting the text); links of kinds the app does not follow (ticker, RSS and file feeds,
Planning Center Live, group name and colour, slide count, auto-advance time, capture
status, audio countdown, key-value and so on: listed in `proconvert.cpp` `otherLinkLabel`),
which show nothing; `guidelines`.

### B. The grid

R18 [Pro]. The slides of the presentation being viewed, in the order of the arrangement it
is viewed in, numbered from 1. A slide that comes up twice in an arrangement is two cells
with one id.

R19 [Own]. **Geometry** (`qml/SlideGrid.qml`, the GridView `grid`):

```
columns    = max(1, floor(gridWidth / thumbnailWidth))        (Table View: 1)
cellWidth  = floor((gridWidth - 12) / columns)
frame      = the cell inset 6; radius 4; filled with the group's colour
thumbnail  = the frame inset 4 at left, right and top; height = width * 9/16; black
chin       = 22 px under the thumbnail, words 13 px
cellHeight = ((cellWidth - 12) - 8) * 9/16 + 4 + 22 + 12
```

`thumbnailWidth` is the least a column may be (default 250, 180..400); columns stretch to
fill the row. The thumbnail box is always 16:9; a slide of another shape is fitted inside it
(R2). One row beyond what is in view is kept made, and no more.

R20 [Pro, the mapping Own]. **Group colour.** The frame is the colour of the slide's group:
the group of the same name set up on the settings screen (case and outer spaces ignored),
else that name without a trailing number ("Verse 1" -> "Verse"), else the colour the
presentation gives the group, else the window's surface colour (`Main.qml` `groupColor`).
The chin's words are black on a light frame and white on a dark one:
`0.299 r + 0.587 g + 0.114 b > 0.6` is light.

R21 [Pro; the tag a GUESS]. **The chin.** `<number>`, then two spaces and the group's name
on the first slide of each run of a group, then two spaces and the slide's label where it has
one that is not the group's name. A label that has a colour is drawn instead as a tag of
that colour at the right end of the chin (18 high, radius 3, at most 60% of the frame, words
12 px, black or white by the same lightness rule). How ProPresenter shows a label's colour
has not been looked at.

R22 [Own, colours the maintainer's]. **Rings.** Only the live slide has a ring, and only it
has one made: round the cell inset 1 (so 5 px outside the frame), radius 8, 3 px, with a soft
glow of the same colour and a gap of the background colour (#1e1f22) between ring and frame.
Orange #ff8a1f for the slide live on the slide layer, green #3ddc68 for one live on the
announcements layer (orange wins if both). A selected slide that is not live has a plain blue
ring (#3d8bff) in the same place [GUESS at ProPresenter's selection colour]. In Table View
the ring goes round the whole row. Under the pointer, a slide that is not live has a 1 px
white (75%) edge on its frame.

R23 [GUESS]. A disabled slide's frame, thumbnail and words are at 38% opacity.

R24 [Own]. **Badges**, top left of the thumbnail, in a row that wraps, each at the opacity
set in Settings > Slides (0.05..1, default 0.8): the group's hotkey on the slide the key goes
to (orange); the media badge (background or foreground, amber when the file is missing) and
under it, for a video, how it plays on (stop, loop, with count or seconds) and, for a
background video, a speaker (struck through while muted); a Go To Next timer (arrow or loop
and the seconds); a disable date; then one icon for each other action of the cue (fainter for
an action kept but not carried out). Rare badges share one lazy holder (section 4).

R25 [Own]. **Under the slide in a thumbnail** is the thumbnail of the media its cue brings
(fitted whole), drawn as its Media Inspector sets it where that is set. It is hidden while
Alt is held (when a click would show the slide without it).

R26 [Pro, modifiers the maintainer's]. **A click** (`cellMouse.onClicked`):
1. the keyboard returns to the show;
2. plain click on a badge that acts by itself (only the speaker): that, and nothing else;
3. Ctrl held: the slide is selected or let go; Shift held: selected from the last selected
   (R33..R35); neither takes anything live;
4. otherwise the slide goes live, with Alt held without the media it brings. A plain click
   first clears the selection. If the slide is the one on show and has an On Click build
   still to run, the click runs that build instead (Part 06).
A right click on a badge opens that badge's menu; anywhere else, the slide's menu (Edit,
Quick Edit, Add / Edit / Remove Action, Go To Next Timer, Theme, Label, Group, Media
Background / Foreground / Remove / Inspector, Copy, Paste, the text-style rows, Enable /
Disable Slide, Disable On, Delete Slide: `Main.qml` `showSlideMenu`).

R27 [Own]. **Drops.** Media from the bin or files from another application, dropped on the
middle of a slide, become the media that slide triggers; within an edge strip (`max(16,
min(30, width * 0.14))` px from the left or right; in Table View `max(10, min(24, height *
0.2))` from the top or bottom) they become a slide of their own before or after, shown by a
3 px white line; past the last slide, after it. An action dragged from the show controls
(timer, prop, macro, stage layout, playlist, message) dropped anywhere on a slide gives the
slide that action. A drag from another application is only ever a copy. ONE drop target per
cell handles both.

R28 [Pro]. A slide can be dragged out of the grid only while the timeline is open over it,
and only once the press has become a drag by the app's one rule: 12 px moved AND the button
down 150 ms (`src/dragstart.h`).

R29 [Own]. **Following the live slide** (`revealLive`, `containing`, `scroller`). When a
slide of the viewed presentation goes live, however (click, key, number, API, timeline):
- "Early" (default): bring the row under it into view, then the slide itself; "Just in
  Time": the slide only, and only if it is out of view. The target is the least move that
  contains the cell, computed from row arithmetic, never by laying anything out:

```
top = originY + floor(index / columns) * cellHeight
if top + cellHeight > y + viewHeight: y = top + cellHeight - viewHeight
if top < y: y = top;   clamp y to the content
```

- The move starts in the next frame, takes the time set (default 0.4 s), eased in and out
  (`t<0.5 ? 4t^3 : 1-(-2t+2)^3/2`) or linear, by the settings.
- A jump (more than one slide from the last live one, and not already in view) takes 0.1 s
  whatever is set. More than three view heights away: placed at once, no move.
- A new target while moving goes on from where the grid IS and at the speed it is going (a
  cubic from that speed to rest: `(t^3-2t^2+t)*span*speed + (3t^2-2t^3)*d`), in no longer
  than 1.5 x the time since the last target (at least 50 ms) and no longer than
  `3 * distance / speed` (so it never overshoots). From rest, no longer than 1.5 x the time a
  row of slides takes to come at the pace of the last two steps. This is what keeps the grid
  up with Next held down (a slide every 30 ms).
- A scroll by hand (drag, flick, wheel) stops it where it is.

R30 [GUESS]. **Opening a presentation** puts the grid at its beginning; coming back to the
presentation the show is at (cleared or not) puts its live slide in view by the same rule,
at once and not scrolled (`showOpened`).

R31 [Pro; details GUESSES]. **Three views**, by three buttons at the right of the bar under
the slides, the one in use lit (#4da3ff) and kept in the app's settings:
- Grid.
- Easy View: the same cells, each thumbnail showing the slide's `plainText` alone in the
  view's format over a plain colour; the slide itself is not drawn or made. Font size is
  `max(6, size * thumbnailWidthNow / 250)`, shrunk to fit, least 6 px; black outline when
  shown over the slide's media (Show Media).
- Table View: one column; each row has the grid's cell at the left (width 160, 112..352,
  steps of 24) and beside it the slide's words in the view's format (62% of the width when
  the slide has notes) and its notes in grey at the right. Truncate (start, middle, end):

```
lines = words split by line; fits = floor(boxHeight / lineSpacing)
end, or fits < 2, or lines <= fits: unchanged (the text's own eliding cuts the end)
start:  ["..."] + last (fits-1) lines
middle: first ceil((fits-1)/2) lines + ["..."] + last (fits-1-that) lines
```

Formats start as: Easy 24 px, white, bold, centred, on black; Table 14 px, #e6e6e6, left, on
#232428, cut at the end. A button of three dots opens the format panel; it is always there,
dimmed and dead in the grid (the maintainer, 2026-11-12: do not have it come and go).
Everything a slide does (click, rings, menu, drops, following) is the same in all three.
ProPresenter's Slides by Group and its ~ key for Easy View are left out on purpose.

R32 [Own]. **Size buttons** (- and +, and Ctrl+- / Ctrl+= for the pane under the pointer):
the width steps by 10 again and again until the number of columns changes or a bound is
reached (`steppedThumbnail`), so each press is one column more or fewer. + is dead at one
column.

### C. Selection (`src/slideselection.h`; the maintainer's rules, 2026-10-27)

R33. Ctrl+click toggles a slide. With nothing selected, the live slide counts as selected,
so the first Ctrl+click yields {live, clicked}.
R34. Shift+click selects every slide from the anchor to the clicked one, added to what is
selected. The anchor is the last slide a click selected, else the live one, else the first.
R35. What a change goes to: the selected slides, or with none all of them. Selection is kept
by slide id for one presentation; another presentation shown clears it; the same one read
again keeps it. Esc lets go. Its users are the Text button's formats and "Add Action to N
Slides". How ProPresenter's own selection goes was not looked at.

### D. A slide by its number (`src/slidenumber.h`; asked for 2026-10-12, details confirmed that day)

R36. A digit typed while showing takes nothing live: it puts the number up in a panel over
the middle of the slides (75% solid, large digits). More digits add to it (four at most; a
leading 0 is replaced by the next digit). Enter takes the slide with that number live as a
click would; a number no slide has does nothing. One second without a key, Esc, or the
keyboard going elsewhere gives it up; Backspace takes a digit off; any other key gives it up
and then does its own thing. The panel comes at once and fades out over 150 ms.
R37. A digit that is a group's hotkey stays that hotkey and begins no number; once a number
has been begun, every digit is a digit of it.

### E. Thumbnails of media files (`src/thumbnailprovider.h`, `src/videoframe.h`)

R38 [Own]. A small picture (at most 480 px wide) of an image file, or of one frame of a
video: from about five seconds in (half way through one shorter than ten seconds), taken
from a keyframe at or after that moment where there is one, a nearly black picture passed
over for a later one up to fifteen seconds in; or from the exact moment its Media Inspector
chooses. Cropped, turned and flipped as the Inspector sets it (fitting, blur and effects are
drawn over it where it is shown). Made off the drawing thread by a pool of
`clamp(processor threads / 2, 1, 4)` workers at ordinary priority; a request whose view has
gone is dropped unstarted; kept on disk as JPEG quality 85 (PNG if it has transparency) under
a name made from the file's path, its time of last change, the width and the look. "Rebuild
thumbnails" discards a file's pictures and bumps a counter in the address so views ask again.

### F. Pictures of slides for the API (`src/slidepictures.h`)

R39 [Pro: seen of a ProPresenter 22 on 2026-11-13]. `GET .../thumbnail/{index}` for a
presentation (by UUID) or a playlist's item: `quality` is the longer side in pixels (400
unless asked; this app keeps it to 16..1920); `thumbnail_type` png or jpeg, else the Accept
header (PNG only if image/png is named and before image/jpeg), else JPEG; the cue counted in
the arrangement the presentation is shown with (a playlist's item brings its own); the slide
as drawn, its media behind it; where it is transparent a checkerboard of #222222 and #0a0a0a
in squares of `max(2, round(width / 50))` px (8 at 400); a cue that is not there (-1, past
the last) is 404. No badges, number, group or label in it.

```
sizeFor(W, H, q): W >= H ? (q, max(1, round(q*H/W))) : (max(1, round(q*W/H)), q);  none: (q, round(q*9/16))
```

R40 [Own]. They are never made on the thread that runs the show, and making them waits for
the show: whenever anything goes live (slide, announcement, media, prop, video input,
message) the maker is held still for `min(3000, 1000 * max(slide transition, media
transition) + 500)` ms. The same picture asked twice while being made is made once. A request
unanswered for 30 s fails (500) and the maker is started afresh. Pictures are cached on disk
under a name made of everything they are drawn from (file, arrangement, index, quality, type,
the file's and the media's times of last change, the app's version), pruned to 150 MB when
past 200 MB. The maker is shut after five idle minutes.

### G. Current Slide and Next Slide (`qml/SlidePicture.qml`)

R41 [Pro format; behaviour GUESSES]. A shape whose fill is a picture of the live slide or of
the one Next would go to (the next that is not disabled): the slide drawn again at that size
over its own cue's media thumbnail (a still, for a video too: the maintainer, 2026-11-08),
fitted whole in its proportions on black, changing at once with the live slide. Guesses: it
is the slide as its presentation has it (no theme a look gives a screen); the media is its
own cue's, not whatever is on the media layer; black when there is no such slide.

## 2. ProPresenter's files it reads and writes

This part writes nothing. It draws from the map Part 01 makes of:
- `presentation.proto` `Presentation.cues[].actions[]`: the slide action
  (`action.slide.presentation.base_slide`, `action.label` text and colour,
  `presentation.transition`, `presentation.notes`), the first enabled media action, the
  other actions, `cue.isEnabled`, the completion (Go To Next); `cue_groups` (name, colour,
  cue ids) and `arrangements`.
- `slide.proto` `Slide`: `elements`, `draws_background_color`, `background_color`, `size`;
  `Slide.Element`: `element` (a `Graphics.Element`), `data_links`, `text_scroller`, builds.
- `graphicsData.proto` `Graphics.Element`: `uuid`, `name`, `bounds`, `rotation`, `opacity`,
  `locked`, `hidden`, `path` (`points[].point/q0/q1`, `shape.type`,
  `shape.rounded_rectangle.roundness`), `fill` (`enable`, `color` | `gradient` | `media` |
  `backgroundEffect`), `stroke`, `shadow`, `feather`, `text` (and `text.shadow`, margins,
  vertical alignment, scale behaviour, transform), `text_line_mask`.
- `Configuration/Groups` (hotkeys) and the app's own settings (group colours on the settings
  screen, sizes, the view, the formats): none of the view's state goes in a presentation.

Traps: `Color` components are floats 0..1 and are clamped. The file calls a timer's
hundredths "millisecond". A fill that is a Screen Preview or a Slide Image has a real colour
fill in the file (black, blue in files seen) that must never be drawn in a show.

## 3. How the Linux app does it

Files:
- `qml/Slide.qml`: one slide; `u`, the background, a Repeater of SlideElements, the builds'
  runner; `showsNow` for live visibility rules.
- `qml/SlideElement.qml`: one element: the plain rectangle path, the "rich shape" path
  (outline, gradient, picture, mask, feather, stroke) made only when needed, the words
  (`StrokedText`, Part 02), and one lazy holder for chorded words, scrolling words or text
  fills; `liveLinkText`.
- `qml/MediaPicture.qml`: a still as its Media Inspector sets it, as cheaply as it can be.
- `shaders/feather.frag`: R12.
- `qml/SlideGrid.qml`: the header line (key picker, title, notice, destination, Slide Show,
  Arrangements and Timeline buttons), the GridView and its cell, the scroller, the footer
  (transition controls, view buttons, size buttons), Easy and Table words.
- `qml/LiveRing.qml`, `qml/ZoomButtons.qml`, `qml/ViewFormatPanel.qml`,
  `qml/TypedNumber.qml`, `qml/KineticWheel.qml` (trackpad momentum, section 5).
- `qml/SlideNotes.qml`: the notes pane of the editor (Part 13); notes reach this part only as
  `notesText` in Table View.
- `qml/SlidePicture.qml`: R41. `qml/SlidePictureMaker.qml`: the root of the API pictures'
  hidden window (checkerboard, media, Slide).
- `src/slideselection.*` + `slideselectionbridge.*`, `src/slidenumber.*` +
  `numbertyping.*`: plain rules, and the few lines that hand them to QML.
- `src/slidepictures.*` (rules and the line protocol), `src/slidepictureservice.*` (the
  app's side), `src/slidepictureworker.*` (the process), `src/thumbnailprovider.*`.
- `src/proconvert.*` `toSlideMap` / `toElementMap`: the model (its header lists every key).

The model. A presentation is read once (Part 01) into a list of slide maps, flat and
complete: `id` (the cue's), `width`, `height`, `drawsBackground`, `backgroundColor`, `label`,
`labelColor`, `group`, `groupColor`, `groupStart`, `mediaName`, `mediaForeground`,
`mediaVideo`, `mediaPlayback`, `mediaLoopCount`, `mediaLoopSeconds`, `actions`, `plainText`,
`elements`, and only where they apply `media` ({name, path, source, video, settings?,
markers?, behaviour}), `mediaSound`, `goToNext`, `disabled`, `builds`, `buildSteps`,
`transition`, `notes`, `notesText`. Each element map has geometry, fill, shape, stroke,
shadows, text, links and `displayText`, `hasText`, `visible`. Keys that few elements need
are left out of the rest (section 4). The views work nothing out.

Flow. The grid's model is the viewed presentation's slide list; a presentation read again
replaces the model and every cell in view is made again. Each cell holds a live `Slide`
item (`effects: false`) over an `Image` of the media's thumbnail; nothing is cached as a
picture. A click calls `Main.clickSlide` -> `goLive` -> `Show.goLive(cue)` (Part 04) and
`grid.revealLive(index)`. All of it runs on the one thread that runs the windows (QML's);
Qt's render thread then draws. Off that thread: media thumbnails (thread pool), image
decoding (`asynchronous: true`), painting words ahead (Part 02), and API pictures (a second
process).

API pictures. The app starts itself again with `--slide-picture-worker <workspace>` on the
first request. Requests go down its standard input, one line of JSON each
(`{"id","file","index","quality","png","arrangement"?}`); answers come back as one line of
JSON (`{"id","status","length","type"?,"error"?}`) followed by that many bytes. The worker
reads the presentation as the window does (kept while the next request is of the same file
unchanged), looks in the cache, else puts the slide in a window that is never shown, waits
until everything in it has loaded (at least 30 ms, at most 4 s), grabs it, encodes (JPEG 85
or PNG), stores and answers. It lowers itself to SCHED_IDLE, nice 19 and the idle I/O class
before making any thread, and the app stops it outright (SIGSTOP / SIGCONT) for R40's hold.

## 4. Why it is the way it is

- **Thumbnails without shadows** (2026-10-06): a shadow is an extra texture and a blur per
  element; in a thumbnail it is a pixel wide. `effects` also stands for "large enough to
  read hundredths in".
- **Element items are kept, not remade** (2026-10-08): the items are made again only when
  the NUMBER of elements changes; a changed slide re-points them. That is what made dragging
  in the editor keep up (it had redrawn about once a second) and slides reach the output
  sooner.
- **Anything per element is paid thousands of times.** 2026-10-18: giving every element's
  media fill a 5-item, 20-binding helper cost opening the benchmark's Shapes +33.5 ms, a
  Shapes click +6.6 ms, start-up +13 ms, memory +7 MB. Fixed by making it only where needed
  (+11 ms left), and the rest was a 20-key settings map put in every media-filled element's
  map and converted at every click (+7 ms a click): keys now go in only when set. One extra
  bound property on the element: about +10 ms on opening Shapes.
- **Anything per cell too.** 2026-10-23: one more lazy holder in each cell, idle, cost
  opening Shapes about 8 ms (18 cells, 0.45 ms each); sharing the cell's existing holder cost
  nothing measurable. 2026-11-13: the first form of the views (two holders a cell with their
  own templates) put +3.7 ms (6 of 6 runs) on click-to-screen over a video, as garbage
  collection, though idle; one holder a cell with shared templates brought it back.
- **Garbage in the click.** The line "show Words: work in the click" has two modes for one
  binary (about 9-10.5 and 12.6-12.9 ms at the time): the slow one is the script engine's
  incremental collector taking a slice inside the click. Less garbage per click is the cure;
  changing the collector's time limit was tried both ways and rejected (do not repeat).
- **The scroll is computed, not laid out.** Bringing the live slide into view by the
  toolkit's "position at index" inside the click cost +1.3 ms of click work on Shapes
  (2026-11-08). A timer that waited for the transition before scrolling (0.127 to 0.129) felt
  late and never fired under a held key; 0.130 moves at once. That costs the benchmark's
  fastest-stepping lines +3 to 4 ms to the output (a move is in flight at every change); the
  maintainer was told and kept it (2026-11-09).
- **Opening on the live slide** costs 73 ms to the frame against 45 at the top, because the
  view makes its top rows first. A negative margin to stop that was worse (101 ms): do not
  repeat.
- **Why API pictures are a process.** Making a slide's items and laying out its words
  happens on the windows' thread in QML: about 8 ms for a slide of words, 28 ms for shapes,
  a video frame missed each time, a dozen times as a phone leafs through. Even at idle
  priority the process shares cache, memory and the graphics chip: without the hold, a slide
  changed while pictures were made had twice the work in its click (2.8 -> 5.7 ms) and held
  three video frames against one. With it: 2.8 against 3.0 ms, none held. First picture about
  340 ms including the start, then about 55 ms each. Software rendering was no better.
- **Thumbnail workers at idle priority are a trap**: threads they start inherit it, and the
  toolkit keeps those for the window's own image work, which then crawls. Decoding a
  thumbnail frame on the graphics chip was tried: 31 ms against 45 for 4K, no gain at 1080p,
  not worth a driver dependency. One keyframe of a 4K clip is about 40 ms on the old laptop.
- **A video's thumbnail is not its first frame** (2026-10-07): most fade in from black.
- **Chin** 22 px with 13 px words: the maintainer's taste (2026-11-14).
- **Scale of the numbers** (baseline on the two-core 2017 laptop, headless): open Words 78
  ms, Shapes 274 ms, Pictures 78 ms to all slides drawn; a click on Words 5.1 ms of work and
  19.7 ms to the output, on Shapes 21.8 and 44.1 ms, on Pictures 4.3 and 19.4 ms.

## 5. What is Qt's or Linux's and does not carry over

- **Live items as thumbnails.** In Qt Quick the only way to draw a slide is to make its
  items on the windows' thread, so the grid holds a live slide per cell and the API pictures
  need a process. A native port can run the same drawing code into a bitmap on another
  thread; most of section 4's per-cell and per-element lore then becomes "keep the cell
  cheap and allocate nothing in the click".
- The element-map-as-dictionary, the Repeater re-pointing trick (`elementAt`, `spare`), lazy
  holders (Loaders), "a component may not be made of itself" (the reason three fills are
  created by file address), "one holder, two templates: guard each by its own case": all Qt
  Quick habits. Keep the idea (make rare things only when needed), drop the mechanics.
- `KineticWheel.qml` exists because Linux sends no scroll momentum; macOS, iPadOS and
  Windows precision touchpads do. Leave it out.
- MultiEffect (shadow blur, masks), Shape with the curve renderer, ShaderEffect and `.qsb`
  shaders: the jobs are a Gaussian shadow, a path fill and stroke, a path mask, one fragment
  shader.
- SCHED_IDLE, `ioprio_set`, SIGSTOP/SIGCONT, `QProcess`, the line protocol: the job is
  "pictures wait for the show".
- The image provider address (`image://thumbnail/<path>?<counter>&t=&c=&r=&f=`) is Qt's way
  of naming an asynchronous image; natively it is a function call with those parameters.
- FFmpeg used directly for the video frame (Part 07 decides its replacement).
- Device pixel ratio: the worker turns high-DPI scaling off so a 400 px picture is 400 px.

## 6. Building it again: Apple

Model: Swift value types made once when the presentation is read, off the main thread
(`struct SlideModel`, `ElementModel` with enums for fill, shape and link kinds), not
dictionaries. Keep "flat and complete": visibility and shown text resolved at read time.

Drawing a slide (shared by Mac and iPad, in the core package): one `SlideRenderer` that the
output compositor (Part 04/06, Metal) and the thumbnail makers both call. Known pieces:
`CGPath` (`addCurve(to:control1:control2:)` for R8; `CGPath(roundedRect:cornerWidth:
cornerHeight:transform:)` for circular corners; avoid `UIBezierPath(roundedRect:)`, whose
corners are not circular arcs: to check), `CGGradient` with R9's two points, clipping to the
path for a picture cut to a shape, `CGContext.setShadow(offset:blur:color:)` or a
`CIGaussianBlur` (its radius is a sigma: use R13's table) for shadows, a small Metal or Core
Image kernel port of `feather.frag`. Pictures: ImageIO `CGImageSourceCreateThumbnailAtIndex`
with `kCGImageSourceThumbnailMaxPixelSize` and `kCGImageSourceCreateThumbnailWithTransform`
(decode at the size shown, EXIF applied), off the main thread. Core Graphics and Core Text
contexts may be used on background queues (known).

Grid thumbnails: render each slide to a bitmap at the cell's pixel size on a background
queue, cache by (slide content revision, size, view), show it as a layer's `contents`.
Overlays that change without the slide changing are separate layers, not baked in: the ring,
selection, hover, badges, the media thumbnail under the slide (it hides while Option is
held), the 38% dimming. A slide with a live-linked box (R14) must have its bitmap remade
when the words change (few slides; once a second). Mac: `NSCollectionView` with layer-backed
items and `NSCollectionViewPrefetching` (to check that it is honoured by the layout used);
do not use its selection machinery for "live": a plain click triggers. Modifiers on the Mac:
Command where Linux has Ctrl (Ctrl+click is a right click there), Option for Alt, and
Cmd+= / Cmd+- for the sizes; what ProPresenter for Mac uses for selecting slides should be
checked on a real one and followed. The slide menu is an `NSMenu`.

Following the live slide: the system's animated scroll has its own duration and curve, so
drive the offset per frame from a display link (`NSView.displayLink(target:selector:)` on
macOS 14+, `CADisplayLink` on iPadOS) with R29's formulas, and stop when the user scrolls.

Media thumbnails: `AVAssetImageGenerator` (`image(at:)`, `maximumSize`,
`appliesPreferredTrackTransform`, wide `requestedTimeToleranceBefore/After` so it lands on a
keyframe), plus the nearly-black rule; cache in the container's Caches folder.

API pictures: no second process (none is possible on iPadOS, none is needed): a serial queue
at `.utility` or `.background` QoS drawing with the same renderer into a `CGContext`, encoded
with `CGImageDestination` (`kCGImageDestinationLossyCompressionQuality` 0.85). The hold is
`queue.isSuspended = true` for R40's time, plus a check between elements so a picture under
way yields. If Metal is used for these, give them their own command queue and measure a
video under it (to check). Cache names need not match Linux's.

Sandbox: thumbnails and pictures read media inside the workspace folder, so the folder's
security-scoped bookmark must be open while they work; caches go in the container.

### On the iPad

Keep: the grid (`UICollectionView`, compositional layout, diffable data source,
`UICollectionViewDataSourcePrefetching`), group colours, chin, badges (display only), the
live ring, following the live slide, the three views if cheap (Easy View suits a small
screen), size by pinch or the buttons, media thumbnails, API pictures. A tap takes a slide
live. Change: no hover and no right click, so the slide menu is a long press
(`contextMenuConfigurationForItemsAt`), much shorter: Quick Edit, show without media (the
Alt+click), play its media only, Enable / Disable. Badges' own menus go into that menu.
Drops: `UICollectionViewDropDelegate` proposals map onto R27 exactly
(`.insertIntoDestinationIndexPath` = onto, `.insertAtDestinationIndexPath` = between); may
be left for later. Leave out at first: Ctrl/Shift selection (its users are editing
features), dragging a slide to a timeline, the format panel beyond a few choices. Number
typing and hotkeys only with a hardware keyboard (`UIKeyCommand` / `pressesBegan`). Memory
is tight: bound the bitmap cache and drop it on a memory warning.

## 7. Building it again: Windows

Model: immutable records made once off the UI thread. Avoid allocating in the click (no LINQ
or boxing on that path); .NET's gen-0 collections are this platform's "collector slice in
the click" and should be measured the same way.

Drawing: one renderer over a Direct2D device context, used for the output (Direct3D 11
swap chains, Part 04) and for offscreen bitmaps. With Win2D (`Microsoft.Graphics.Win2D`):
`CanvasPathBuilder.AddCubicBezier` and `CanvasGeometry.CreateRoundedRectangle` /
`CreateEllipse` (R8), `CanvasLinearGradientBrush` with `StartPoint` / `EndPoint` (R9),
`CreateLayer(opacity, geometry)` to cut a picture to a shape, `ShadowEffect` /
`GaussianBlurEffect` (`BlurAmount` is a standard deviation: use R13's table),
`PixelShaderEffect` with an HLSL port of `feather.frag`. Pictures decoded to size with
`BitmapDecoder` + `BitmapTransform` and `ExifOrientationMode.RespectExifOrientation`.

Grid: `ItemsRepeater` in a `ScrollView` with `UniformGridLayout` (`MinItemWidth` =
thumbnailWidth, `ItemsStretch = Fill` is R19's "as many columns of at least this width,
stretched"), swapped for a `StackLayout` in Table View so one control does all three views.
Thumbnails: render to a `CanvasRenderTarget` on a worker (Win2D devices are free-threaded:
to check for the version used), blit in the cell's `CanvasControl.Draw`; overlays as XAML
elements made only when needed (`x:Load` / created in `ElementPrepared`). Click and
modifiers from `PointerPressed` (`KeyModifiers`), menus as `MenuFlyout.ShowAt`, drops with
`DragOver` / `Drop` and the pointer's place in the cell for R27's zones. Ctrl, Shift and Alt
are as on Linux.

Following the live slide: per frame from `CompositionTarget.Rendering`, calling
`ScrollView.ScrollTo(x, y, new ScrollingScrollOptions(ScrollingAnimationMode.Disabled))`
with R29's formulas (the `ScrollAnimationStarting` event can replace the built-in animation,
but re-aiming from the current speed is simpler by hand: to check).

Media thumbnails: `MediaClip.CreateFromFileAsync` + `MediaComposition.GetThumbnailAsync(time,
w, h, VideoFramePrecision.NearestKeyFrame)` (to check from a desktop app), or a Media
Foundation source reader, or FFmpeg if Part 07 links it. Not the shell's thumbnail: it does
not follow R38.

API pictures: a dedicated thread put in background mode (`SetThreadPriority(...,
THREAD_MODE_BACKGROUND_BEGIN)` lowers processor, disk and memory priority together), drawing
with the same renderer offscreen; the hold is a gate the thread waits on between pictures and
between elements. A process is possible but not needed. Encode with `CanvasBitmap.SaveAsync`
(JPEG 0.85) or `BitmapEncoder`. Cache under `%LOCALAPPDATA%`.

The i5-8259U NUC is close in class to the Linux laptop: section 4's numbers are a fair first
target there.

## 8. Tests that hold it

Unit tests (plain rules; port almost line for line):
- `tests/unit/tst_slideselection.cpp`: Ctrl with and without a live slide, taking out,
  order; Shift from the last selected, upward, keeping others, from the live slide, from the
  first, anchor over live; targets with none, some, stale places, none of none.
- `tests/unit/tst_slidenumber.cpp`: digits add; four at most; leading 0 replaced ("0" then
  "5" is "5", "0" then "0" is "0"); non-digits (and digits of other scripts) change nothing;
  Backspace; number to place (1 -> 0, "1000" of 1000 -> 999); no slide for 0, past the end,
  empty, "1x", "-1", five digits.
- `tests/unit/tst_slidepictures.cpp`: `qualityOf` ("" -> 400, " 640 " -> 640, "0", "-5",
  "big" -> 400, "5000" -> 1920, "8" -> 16); `sizeFor` (1920x1080@400 -> 400x225, 1080x1920 ->
  225x400, 1024x768 -> 400x300, @200 -> 200x113, 0x0 -> 400x225); `pngAsked` (eight cases of
  type and Accept); `squareFor` (400 -> 8, 800 -> 16, 200 -> 4, 16 -> 2); the request and
  answer lines round-trip and reject rubbish; the cache name changes with each input.

Scripted tests (`tests/ui/t/`, they look at what is drawn):
- `slides`: hotkey badges (orange, a little see-through, only on the slide the key goes
  to); copy and paste of slides; a turned element drawn, hit and resized along its own sides.
- `shapes`: ProPresenter's own example slide: rounded corner cut away, gradient from its
  first colour to its last along its angle, a picture cut to an ellipse and feathered,
  elements with no name going by their words; the shapes the editor makes; deleting a slide.
- `slideviews`: the three buttons and which is lit; the chin (22 px, 13 px words) in the
  frame's colour; Easy View draws words and makes no slide; the format panel and its
  settings kept; Table View rows, + growing them, Truncate three ways, a click on a row's
  words taking it live with the ring round the row; (also Clear to Logo, Part 04).
- `gridscroll`: Ctrl+- / Ctrl+= by the pane under the pointer; Early and Just in Time; the
  move starting in the frames straight after the click, through places between, never back;
  eased against linear; a step taking the time set; a jump in about 0.1 s, by a click and by
  the API; Next held down with at least a quarter of the live slide in view throughout;
  opening on the live slide at once, cleared or not.
- `slidemenu`: Group and Label rows, the tag drawn in the label's colour, files byte for
  byte after a change of mind (Part 01/13 for the writing).
- `number`: R36 and R37 in full, with the panel's opacity measured and the output compared
  with what a click on the same slide draws.
- `slidepictures`: an API picture by UUID is a 400 x 225 JPEG with the checkerboard in 8 px
  squares and the words drawn; PNG at 200 x 113; 404 for -1 and past the last; requests on
  one connection answered in turn; a playlist item's picture; media behind a slide.
- `slideimage`: R41 on the stage and in the operator's preview; black with nothing live;
  never the stand-in colour; the editor draws no picture; the file byte for byte after
  choosing and unchoosing.
- `rapid`: two slides with the same background clicked in quick succession (Part 04/07).
- `notes`: the notes pane and notes on a stage layout (Parts 13 and 10).

Self-test pictures with the grid in them: operator-1, -2, -4, -5 and -9. Benchmark lines:
"open <presentation>: to its slides all being drawn" (and "open again"), "show ...: work in
the click itself / to the output showing a slide", and the video lines "slides changed while
pictures of slides are made" and "pictures of slides being made".

First tests for a port: the three unit files; then a picture test of ProPresenter's example
shapes slide against the Linux app's drawing (corner, gradient ends, ellipse cut, feather);
then click-to-output timing. Good shared vectors: element model dumps (`toSlideMap` as JSON)
for made-up slides with links and visibility rules; outline points -> path for each shape;
gradient end points for a few angles and sizes; `containing` and the scroller's `placeAt`
for a table of inputs; `truncated`; `steppedThumbnail`.

## 9. Open questions and guesses

- Not compared with a real ProPresenter: the stroke of a plain rectangle (inside the box
  here); what a shadow's radius is as a Gaussian; feather's three styles; whether gradients
  with more than two stops or of the radial and angle types occur in real files; whether an
  element's `flipMode` is ever set by ProPresenter (it is not drawn here; the PowerPoint
  export reads it).
- GUESSES still unconfirmed by the maintainer: the selected ring's blue; a disabled slide's
  dimming; a label's colour as a tag; the stage-message box's `hidden` rule (R5); R41's three;
  that ProPresenter shows the live slide when its presentation is opened again; what counts
  as a jump and its fixed 0.1 s; that API triggers scroll the grid; the views' panel
  (control names, order, size as pixels on a 250-wide thumbnail). Confirmed 2026-11-13: Table
  View naming a group on the first slide of a run, and both views' starting looks. Confirmed
  2026-10-12: all of R36 and R37.
- Whether ProPresenter marks slides live on the announcements differently is unknown; the
  green ring is the maintainer's choice.
- The trackpad momentum (Linux only) was added on trial and its feel never confirmed.
- For the ports to decide and tell the maintainer: bitmap thumbnails in place of live items
  (recommended here); the Mac's modifier for selecting slides; the iPad's long-press menu.
- Only a real ProPresenter can settle: the bounds of `quality` (16..1920 is this app's).
