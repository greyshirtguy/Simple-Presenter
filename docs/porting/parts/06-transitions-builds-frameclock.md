# Part 06: Transitions, builds and the frame clock

How one thing on a screen gives way to another. A layer of an audience screen (the slide
layer, the media layer) changes by a cut or by a transition, which is a fragment shader
mixing a picture of what is going with a picture of what is coming. An element of a slide
can come on or go by a transition of its own after the slide is up (ProPresenter's Build In
and Build Out). And everything that moves on a screen (a transition, a build, scrolling
words, a fade) is stepped by that screen's own frames, never by a toolkit timer, so that
it moves by the same amount at each refresh and never takes the turn of a frame of a video
playing under it. This part is small in code and large in lessons: most of what follows in
section 4 was found by measurement and cannot be read off the source.

## 1. What it does: the rules

### The catalogue

- **R1 [Pro]** A transition is named in a file by `Effect.render_id`, an upper-case UUID.
  ProPresenter has 43: Cut, 36 that change one picture for another, and 6 that are for
  text alone (category `TextAnimation`). Known from the descriptions that ship with
  ProPresenter (one `.rvtx` each), transcribed in `src/transitionkinds.cpp` with each
  one's name, description, category, usual length (0.6 s for all) and variables (name,
  description, kind, least, most, initial value, allowed directions). A lookup by
  render id is case-insensitive.
- **R2 [Own]** The app draws 54 transitions besides a cut: the 36 of ProPresenter's under
  ProPresenter's names and categories, and 18 more that ProPresenter does not have
  (category "More"). Menu order of categories: Dissolves, Wipes, Movements, Objects,
  Color, Blurs, More; Cut is first, in no category. The table is
  `qml/TransitionCatalogue.qml`: `{ name, category, shader, pro, options }`.
- **R3 [Own]** The shaders are not ProPresenter's. 28 were written for this app to give
  the same kind of change; 26 are ported from gl-transitions (MIT; `shaders/gl-transitions/LICENSE`,
  and each file keeps its author's credit). They are equivalents: they will not match
  ProPresenter frame for frame, and a port should carry the same shaders over, not try
  to get nearer.
- **R4 [Own]** The six text animations (Blur Reveal, Blur Reveal Random, Fade Reveal,
  Mask Reveal, Zoom, Zoom Blur) are not drawn and not offered. A file that has one keeps
  it untouched.
- **R5 [GUESS, the app's, unconfirmed]** A render id the app has no shader for is drawn
  as a Dissolve of the file's duration (`TransitionCatalogue.drawn`: `byPro(id) ??
  transitions[1]`).
- **R6 [Own]** An option of a transition has a kind, which decides how the shader gets it
  (`TransitionCatalogue.uniforms`):
  - `number`: the numbers of a transition go into `options` (a vec4) in the order the
    catalogue lists them; unused parts are 0.
  - `color`: goes into `tint` as red, green, blue, opacity, each 0..1, NOT premultiplied.
  - `direction`: one of nine, numbered 0..8 across and down a 3 by 3 grid by where what is
    coming comes FROM (0 top left, 1 top, 3 left, 4 centre, 8 bottom right). It goes to
    the shader as the way things TRAVEL: `direction = (1 - d % 3, 1 - floor(d / 3))`, each
    part -1, 0 or 1, x to the right and y down. So "from the left" (3) is (1, 0).
- **R7 [Pro]** In a file a direction is a bit: `1 << d` (1 top left, 2 top, 4 top right,
  8 left, 16 centre, 32 right, 64 bottom left, 128 bottom, 256 bottom right), and
  `available_directions` is a mask of the ones that can be chosen: 511 any, 495 any but
  the centre, 170 the four straight sides. Seen in the maintainer's files (a Wipe with
  `available_directions` 495).
- **R8 [Own]** A file's variables are matched to the catalogue's options by the option's
  LABEL, which is ProPresenter's variable name ("Direction", "Burn Color", "Scale",
  "Size", "Radius", "Angle", "Zoom", "Color Separation"). A direction the file has as
  none (index -1) keeps the catalogue's default.

ProPresenter's 37 that the app knows a shader (or a cut) for:

| Name | render_id | Shader (`shaders/`) | Options: label, range, start; uniform |
|---|---|---|---|
| Cut | AB29D07B-E9E2-4E0A-93BD-AD3EA58120FA | none | |
| Dissolve | EC52A828-AD85-4602-B70C-1DEE7C904DB6 | dissolve | |
| Fade | 99BDD1C3-EE98-4E80-A8DE-3699CE9F338E | fade | |
| Fade Black | 01E95287-E84D-4638-9E28-18C8735ABE47 | fadeBlack | |
| Fade Bright | 802181F9-E290-4FA9-A9ED-06CAA2306A12 | fadeBright | |
| Fade Dark | E4D84DA7-E8E3-43B5-820E-8D883416D355 | fadeDark | |
| Fade Gray | C30699D4-3249-4B51-A809-191662294ED0 | fadeGray | |
| Fade White | C2123A39-357E-4626-9257-783AF40918FC | fadeWhite | |
| Warp Fade | 72091328-AA13-4312-86FD-D54A5FC10A9C | gl-transitions/crosswarp | |
| Wave Dissolve | 0540598C-5CED-4F80-AB0E-3566FEA85BCF | gl-transitions/Dreamy | |
| Amoeba | B5E9AD29-DCEC-4AD2-A78D-3C49A101E1D2 | amoeba | Scale 10..100, 40; options.x |
| Reveal | 3EA3BC78-9A06-480D-8E6E-3A51A47BD0D6 | reveal | Direction, mask 495 |
| Square Wipe | DF000B14-0F80-4A8B-86A5-903564032437 | gl-transitions/squareswire | Direction, mask 495 |
| Wipe | 7084A71F-C12C-4EEA-8D90-A2D30FB0B256 | wipe | Direction, mask 495 |
| Flip | 82DE5438-1851-4011-929C-D59A292D9C79 | flip | |
| Fly In | ADF02083-C3B8-4A47-BC9A-BA57A887C404 | flyIn | Direction, mask 511 |
| Iris | F694B97E-2C1C-4888-B6AE-0619617A16CF | iris | |
| Mosaic | 9BE0AB3A-9239-4976-BA34-417EADB27995 | mosaic | (uses `resolution`) |
| Move In | 31B698F6-500B-4097-B209-C6F811A99A7C | moveIn | Direction, mask 495 |
| Push | B400F82E-CF9D-4700-89FD-F3889DAA06C5 | push | Direction, mask 170 |
| Ripple | 47A0842A-E064-4282-854A-27224E48D7B0 | ripple | |
| Swap | 6E087942-135D-4239-9093-98AD4BA86274 | swap | |
| Zoom In | 928B442C-4912-42F6-B526-60921E0F0D40 | zoomIn | Direction, mask 511 |
| Cross Hatch | 5584E51F-5C92-47B5-9B65-3C2540C1F20C | gl-transitions/crosshatch | |
| Cube | CD545FC3-70FA-4120-8A48-29EFE903BD10 | cube | |
| Door | DAA798F1-359A-46C3-AEC6-5C3DFE93635A | door | |
| Door Wipe | 645A6350-128C-48B9-AA9D-D7D85ABEF81E | doorWipe | |
| Kaleidoscope Wipe | 5717B340-8ED9-457C-A6EE-74A8D2679E43 | gl-transitions/kaleidoscope | |
| Random Pixels | DF2C1B6C-5B62-49A1-B72E-C80CB3C0CA75 | randomPixels | |
| Random Squares | 39030834-E94F-417E-A8B4-4870C9C7D413 | gl-transitions/randomsquares | Size 1..10, 2.5; options.x |
| Random Squares Flicker | E4650E1F-B42E-4492-9824-BE4D8E27E833 | randomSquaresFlicker | |
| Color Burn | 2B855B65-6ABC-4F65-8198-A19A5EF97821 | colorBurn | Burn Color, (0.5, 0.5, 0.5, 1); tint |
| Color Push | E958E7B0-E5C2-4C10-9B22-D1FE4FEA1E49 | colorPush | |
| Color Warp | 1EC1B05C-4E79-460C-9429-4129D9094E73 | gl-transitions/flyeye | Zoom 10.01..40.1, 20.05; Size 0.01..1.1, 0.05; Color Separation 0.01..4.1, 0.85; options.xyz |
| Film Burn | 2CB0361E-5E77-4E7F-AEDB-EA6673F743EF | gl-transitions/FilmBurn | |
| Dispersion Blur | F1475C78-329A-4897-B5C0-266C6433CCCC | dispersionBlur | Radius 0..2, 0.5; Angle 0..4, 2.3; options.xy |
| Noisy Zoom | F6AF1CC0-F049-40DC-926E-8CA350C2909D | noisyZoom | |

The text animations' ids (kept, not drawn): Blur Reveal 8448FC67-6E70-4B7F-AC7A-A423952E69FC,
Blur Reveal Random E33DBC2C-502B-4D1E-8C97-95B51D1E9E60, Fade Reveal
D455B154-7036-4F88-8242-0D6B9B4F9418, Mask Reveal 1F5074C8-6F81-45F6-ABC9-BF6EDBEDF1A2,
Zoom 4CD58DE3-5427-477E-A549-F88B09C025B8, Zoom Blur FD363A7E-3204-46BD-B2DB-43F8BD842091.
Their variables (Grouping, Direction, Motion, Blur Bias, Ease In Out, Motion Ramp, Motion
Speed) are in `src/transitionkinds.cpp`.

"More" (the app's own additions, no render id, all from gl-transitions, so they can be the
global transition but can never be written into a file): Circle Open (circleopen), Cross
Zoom (CrossZoom), Directional Warp (directionalwarp), Heart (heart), Linear Blur
(LinearBlur), Pinwheel (pinwheel), Pixelize (pixelize), Radial (Radial), Ripple Wave
(ripple; Amplitude 20..200, 100 and Speed 10..100, 50 in options.xy), Simple Zoom
(SimpleZoom), Swirl (Swirl), Water Drop (WaterDrop), Wind (wind), Window Slice
(windowslice), Wipe Down, Wipe Left, Wipe Right, Wipe Up.

### Where a transition comes from, and which wins

- **R9 [Pro, the maintainer's description; the fields seen in files]** For the slide
  layer: the slide's own transition (`PresentationSlide.transition`) if it has one; failing
  that its presentation's (`Presentation.transition`, counted only if it names an effect);
  failing that the one chosen for all slides. `Main.qml slideTransitionOf`. The log says
  whose it was ("the slide's own," / "the presentation's own,").
- **R10 [Own]** The one chosen for all slides is the app's setting, not a file of the
  workspace: keys `transition` (the transition's NAME), `transitionOptions` (JSON:
  `{ "<transition name>": { "<option name>": value } }`, so each transition remembers its
  own adjustments), `transitionDuration` (seconds; default 0.6; the default transition is
  Dissolve). Two old names are still found when read: "Cross Warp" is Warp Fade and
  "Dreamy" is Wave Dissolve. Reset removes a transition's entry from the options map.
- **R11 [Pro: ProPresenter keeps a media transition apart; Own in the detail]** The media
  layer has a transition of its own, the "media transition", chosen with the same controls
  at the foot of the media bin: settings keys `mediaTransition`, `mediaTransitionOptions`,
  `mediaTransitionDuration`. ALL media comes in by it: played from the bin, by an action,
  or brought by a slide's cue (the maintainer, 2026-11-08, shipped in 0.129; before that a
  slide's media came in by the slide's transition, which had been a guess).
- **R12 [Own]** A slide and the media its cue brings begin their changes in the same
  frame, each by its own transition. Media needs a moment to have a picture; while the
  media layer waits, the slide is held (`OutputScene.heldSlide`) and given when the media
  layer stops waiting.
- **R13 [Own]** A duration of 0, or the Cut, cuts. The duration control is a slider 0..3 s
  in steps of 0.05 with marks at 1 and 2 (a tenth of the pointer's travel with Shift
  held), and a box that takes any number of seconds.
- **R14 [Own]** Other things that come and go, for the record (other parts own them): the
  announcements layer's slide and media both use the slides' transition; props and
  messages fade linearly over the duration of the Props document's `transition` (0.5 s if
  it has none), its kind ignored; a look's layers fade over the look's
  `transition_duration`. Those fades are R60.
- **R15 [Own]** A change of the chosen transition or its options applies to the NEXT
  change, never to one that is running: the shader and its uniforms are latched as a
  transition begins.

### How a layer changes

`qml/TransitionLayer.qml`. A layer has two instances of its content type, A and B. One is
the front (on show); the other is empty.

- **R16 [Own]** `show(content, given, instead)`: (1) if a transition is running, it is
  ended at once at its end state (the incoming becomes the front; the log says "cut short
  at N% by the next change"), and the new change starts from there. (2) Any wait is given
  up. (3) `given` sets extra properties on the incoming instance (a slide's build times).
  (4) `instead` is a transition to use for this one change in place of the layer's own.
  (5) The incoming instance is given the content.
- **R17 [Own]** Content may not be showable at once (a still is read on another thread; a
  video has no picture until its first frame is decoded, about a tenth of a second). The
  instance says so with `ready === false`; the layer goes on showing what it showed, the
  incoming out of sight, and begins when `ready` turns true. After 1000 ms it stops
  waiting and makes the change anyway, to nothing at first, and logs that it did. A show is
  not held up by one slow file.
- **R18 [Own]** Beginning: if the chosen shader is empty or the duration is 0, the swap is
  made at once (a cut). Otherwise `blending` is set, `startedAt` is the frame clock's time
  now, and `progress` is stepped at each frame:
  `t = clamp((now - startedAt) / length, 0, 1)`;
  `progress = t < 0.5 ? 2*t*t : 1 - (2 - 2*t)*(2 - 2*t)/2` (ease in and out, quadratic).
  At `t >= 1` the swap is made. [GUESS that ProPresenter eases; unconfirmed.]
- **R19 [Own]** The swap (`commit`): the incoming is the front; the outgoing instance's
  content is set to nothing, so an outgoing video stops decoding; progress is 0.
- **R20 [Own, the central speed rule]** While no transition runs, the front instance is
  drawn directly and the shader, and the two textures, are not in the picture at all.
  Only while one runs is each instance drawn into a texture and the shader the only thing
  drawn. On integrated graphics, going through textures at rest cost two more full-screen
  passes per frame of a playing video.
- **R21 [Own]** The two texture slots given to the shader are fixed (from, to); what is
  rendered into them changes. They are attached to the instances only while blending.
- **R22 [Own]** Sound follows the picture: each instance has a `level` 0..1, set together
  at each step: the outgoing `1 - progress`, the incoming `progress` (the eased value), and
  1/0 at rest. A video's volume is multiplied by it.
- **R23 [Own]** A backstop timer of `duration + 1000 ms` ends a transition on a screen that
  makes no frames (switched off; drawn for NDI with nothing taking it).
- **R24 [Own]** `paced` (the slide layer and the announcements' slide layer of an audience
  screen): where a video is playing on the screen, the content is given to the incoming
  instance as a frame of the video arrives, and the change is begun as the NEXT frame of
  the video arrives (or the same one if it was ready at once), so the change is drawn in
  the same frame of the window as a video frame and takes no frame of its own. A wait is
  at most 1.5 video-frame intervals + 1 ms. With no video playing nothing waits. A second
  `show` while the first waits puts the first aside before it is ever given.
- **R25 [Own]** `veil()`: for a layer a look has taken off the screen, what it holds is
  made invisible for good, so the next change comes from nothing (see the part on looks).
  `landed` is signalled when a change has been brought in (the cut made or the transition
  begun).
- **R26 [Own]** The log: before a shader is used, one line `<layer>: <name>[, the slide's
  own,] over 0.60 s, shaders/<file>; options a, b, c, d; colour r, g, b, a; direction x, y`
  (only the non-zero parts); and when it ends `<layer>: <name> done: N frames in S s, R a
  second`. The first says what was being tried if the graphics driver takes the app down;
  the second how well the hardware keeps up. Builds log the same way. Keep these lines:
  the log is how a user's problem is diagnosed.
- **R27 [Own]** The operator's Screen Previews make the screens' transitions again for
  themselves from `Main.qml slideChange` (a serial number and the transition asked); they
  are second class and are never waited for.

### The shader contract

`shaders/dissolve.frag` is the pattern and says all of this in its header.

- **R28 [Own]** Inputs: `fromTex` (what is going), `toTex` (what is coming), `progress`
  (0..1, already eased), and, only where a shader declares them: `float ratio` (width over
  height of the area drawn, to keep circles round), `vec2 resolution` (the area in device
  pixels), `vec4 options`, `vec4 tint`, `vec2 direction` (R6). Texture coordinates run
  from (0, 0) at the top left to (1, 1) at the bottom right, y DOWN. The gl-transitions
  ports flip y on the way in and out, because their originals measure y upwards.
- **R29 [Own]** At progress 0 the output must be exactly `fromTex` and at 1 exactly
  `toTex`: the layer draws those directly before and after, and any difference is a
  visible jump. (Radial once began a little way in, and jumped: fixed 2026-10-06.)
- **R30 [Own]** Both textures are transparent wherever their layer has nothing, colours
  PREMULTIPLIED by alpha, and the output must be premultiplied too, so the media layer
  shows through a slide while the slide's transition runs. A transition that moves a
  picture must give nothing beyond the picture's edges (it must test the coordinate, not
  rely on the sampler). The output is multiplied by the item's opacity (`qt_Opacity`).
- **R31 [Own]** Which uniforms each uses: `direction`: wipe, reveal, push, moveIn, flyIn,
  zoomIn, gl/squareswire. `tint`: colorBurn. `options`: amoeba (x), dispersionBlur (x, y),
  gl/randomsquares (x), gl/flyeye (x, y, z), gl/ripple (x, y). `resolution`: mosaic.
  `ratio`: amoeba, ripple, randomSquaresFlicker, and 20 of the gl-transitions ports. The
  rest take only the two textures and progress.
- **R32 [Own]** Three ports were lightened for integrated graphics and must stay so on the
  floor machines: Cross Zoom takes 14 samples (the original 40), Linear Blur 16 (36), Film
  Burn 8 (50) and drops its second light-leak sum. Other gl-transitions parameters are
  fixed at their defaults except where the table gives options.
- **R33** `shaders/feather.frag` and `shaders/scroll.frag` sit beside these but are not
  transitions (an element's feathered edge; scrolling text): see the parts on the slide and
  on text.

### Builds

Rules in `src/builds.h` / `.cpp` (plain, unit tested), run by `qml/BuildRun.qml`.

- **R34 [Pro, seen in the maintainer's files written by ProPresenter 21.4]** An element
  has an optional `build_in` and `build_out`, each a `Build`: its own `uuid`, the element's
  `elementUUID`, `start` (ON_CLICK = 0 and so absent from the bytes, WITH_PREVIOUS,
  AFTER_PREVIOUS, WITH_SLIDE), `delayTime` in seconds, and a `transition` (duration and
  effect). The slide's `element_build_order` lists the builds' own ids, ins and outs
  mixed, in the order they run.
- **R35 [GUESS, the app's]** A build the order does not name runs after those it names,
  element by element, Build In before Build Out (`ordered()`).
- **R36 [Pro, the maintainer's description]** The slide comes in first, by its transition,
  bringing every element that has no Build In. An element with a Build In is not there
  until it builds in; one with only a Build Out is there from the start.
- **R37 [Pro for the meanings; GUESS in the corners]** The plan (`builds::plan`), walking
  the builds in order and keeping `step`, `clicks`, `previousSetOff`, `previousEnd`:

  ```
  delay = max(0, delayTime); duration = max(0, transition.duration) or 0 with none
  WITH_SLIDE:      step = 0;        setOff = 0;            at = delay
  WITH_PREVIOUS:   step = previous; at = previousSetOff + delay; setOff = at
  AFTER_PREVIOUS:  step = previous; setOff = previousEnd;  at = setOff + delay
  ON_CLICK:        step = ++clicks; setOff = 0;            at = delay
  then: previousSetOff = setOff; previousEnd = at + duration
  ```

  `at` is seconds from the start of the build's step; step 0 is the slide's own, and each
  On Click build starts a step of its own. Points to hold on to:
  - With Previous is timed from when the build before it was SET GOING, before that one's
    delay, plus its own delay. The maintainer's correction of 2026-10-19: a name wiped out
    After Previous with 5 s and its underline With Previous with 5.2 s go 0.2 s apart.
  - After a build that is itself With Previous, "set going" is when that one began
    (`setOff = at`). [GUESS; the only reading under which ProPresenter's own lower third
    keeps its role line up. Asked of the maintainer, not answered.]
  - A With Slide build listed after an On Click one is still in step 0, and the next On
    Click is a new step, not step 1 again (a fault found in review and tested).
  - With Previous or After Previous with nothing before them are timed from the start of
    their step. [GUESS]
- **R38 [GUESS]** Step 0 begins as the slide's transition ENDS, not as it starts:
  `time[0] = now + (transition length if it is not a cut, else 0)`.
- **R39 [Pro, the maintainer's answer]** Next on the live slide runs its next On Click
  build (and those timed from it) instead of going to the next slide, until none is left.
  `show::State::stepBuild`: only when looking at the live presentation, not cleared, the
  slide is the live one, and `buildStep < buildSteps`. A click on the live slide does the
  same [GUESS: rather than starting the slide again]. The log: `build 1 of 2 of slide 3 of
  "<presentation>"`. Each step's time is `max(now, time of the step before)`.
- **R40 [Pro, the maintainer's answer]** When the next slide is shown, builds that have not
  run are skipped: the slide's transition takes everything away. A slide shown again
  starts its builds from nothing.
- **R41 [Own]** What an element shows at a moment is a function of the time alone
  (`BuildRun.update`). For its in and out events (`start = stepTime + at`, `end = start +
  duration`; a step not yet begun is at infinity): the event that has started most
  recently decides (on a tie, the Build Out) [GUESS: overlapping builds show the one that
  began last]. None started: shown only if it has no Build In. Started and not ended:
  drawn through the transition's shader, `progress = (now - start) / (end - start)` eased
  as R18. Ended: shown if it was the in, gone if it was the out. A build of no length is
  an appearance or disappearance at its moment.
- **R42 [GUESS]** A build's transition is drawn over the element's own box (and as far
  round it as its shadows reach: `ceil(max(radius + |offset|))` in slide units), not over
  the screen: a wipe starts at the element's edge. Building in is the shader from a
  transparent picture to the element's; building out the other way. `ratio` and
  `resolution` are the box's. The result is drawn where the element is, just above it in
  the slide's order, with the element's rotation and opacity.
- **R43 [Own]** Every screen and the operator's preview compute the phases from the same
  step times, so they agree whenever each draws. While nothing is building nothing is
  drawn: a timer sleeps to the next start or end; the frame clock runs only while an
  element is in a build.
- **R44 [Own]** Builds run on audience screens' slide layer and in the operator's preview.
  Thumbnails, the editor, Quick Edit, the announcements' slides and the stage's pictures of
  slides show the slide whole.
- **R45 [GUESS at ProPresenter, built for the maintainer's use]** A look's theme brings its
  builds (`builds::takeThemeBuilds`, in memory only, never written): a slide element that
  took a theme text box's look takes that box's builds in place of its own (or none, from a
  box with none); an element the theme brought whole keeps the theme's; the slide's own
  other elements keep theirs; the order is the theme's, then the slide's, of the builds
  still there. If the look gives a screen such a theme while the slide is already up, the
  builds start afresh on that screen from then (`Main.qml buildStarts`, `buildTimesFor`:
  that screen's step 0 is its own moment, and later steps are no earlier than it). Next
  steps only the slide's own On Click builds, never a theme's.

### Changing builds and transitions in a file

- **R46 [Own, matching ProPresenter's Build tab as the maintainer showed it]** Add Build
  gives an element a build starting On Click, no delay, a Dissolve of ProPresenter's usual
  length, appended to the order. One Build In and one Build Out per element at most.
  Change (another transition) keeps the build's duration and takes the new transition's
  variables at ProPresenter's starting values. Reset to Default Parameters puts values and
  duration back as ProPresenter starts them. Removing a build removes it and its entry in
  the order. Dragging in the Build Order rewrites the order as the full running order
  (builds it did not name are named where they ran; ids of builds that no longer exist are
  dropped). Each change is saved at once and is one step to undo; a slider commits on
  release, not per step.
- **R47 [Own]** With no element picked, the Build tab's Build In is the slide's own
  transition (`PresentationSlide.transition`); taking it off clears the field. A theme's
  slide has no transition of its own. ProPresenter has no Build Out for a whole slide.
- **R48 [Own]** Only a transition ProPresenter has (one with a render id) can be written
  to a file. A refused change (unknown render id, negative or non-finite duration or
  delay, a value of the wrong kind, a build or element that is gone) changes nothing and
  returns a message for the operator.

### The frame clock

`src/frameclock.h` / `.cpp`, rules in `src/framepacing.h` / `.cpp`.

- **R49 [Own, a rule of the repository]** Nothing that moves on a screen is moved by the
  toolkit's own animation system. It is moved by a clock that ticks once per frame of that
  screen, and at each tick computes where it should be at that time from when it started.
  A unit test reads the screens' source for animation types and fails on one.
- **R50 [Own]** Nothing is drawn while nothing moves: frames are requested only while at
  least one clock in the window is running (or something else changed).
- **R51 [Own]** The time a tick carries is steady (monotonic), in milliseconds, and is the
  SAME for everything that asks during one turn of the app's main thread (and for 2 ms
  after): all screens a change is shown on start it at the same moment, and two outputs
  drawn in one pass (a DeckLink card's fill and key) show the same frame of a dissolve.
  Each screen reading the time for itself made two card outputs differ by a shade.
- **R52 [Own]** The tick is made when the next frame is REQUESTED (right after the
  previous one has been handed to the screen), not while a frame is being rendered: the
  values are then already in place when the frame is made, and the change asks for nothing
  more.
- **R53 [Own]** A screen sent over NDI or to a card is drawn by the app at the rate set for
  it; its clocks tick at that rate (the card's own, where the card sets it).
- **R54 [Own]** Where a video is playing on the screen (the video on an audience screen's
  media layer is registered as the window's pace, `FramePace`), the video's frames are the
  clock: what else moves is drawn in the frame each video frame is drawn in, and at
  `framepacing::framesBetween(videoInterval, refresh)` after it:

  ```
  for k = 1; k * refresh <= videoInterval - refresh + 1.0 and k < 16: moment k * refresh
  ```

  that is one refresh after each video frame, two, and so on, for as long as a whole
  refresh (less 1 ms of tolerance) is left before the next video frame. 30 fps on 60 Hz:
  one. 24 or 25 on 60: one. 15: three. 60 on 60, or 50 on 60: none. Never in the last
  refresh before the next video frame. A between-frame is skipped if any other frame of
  the window has already begun since the video frame.
- **R55 [Own]** `videoInterval` is the median gap of the last 9 arrivals (one late frame
  does not count); 0 with fewer than two. The video counts as stopped when no frame has
  come for more than 1.5 intervals (`videoStopped`), and the screen goes back to its own
  refreshes. A pace applies only to a visible window, not to a screen drawn for NDI or a
  card.
- **R56 [Own]** `waitForVideoFrame()`: asks to be told as the next video frame arrives
  (before it is drawn), so that a change made then is drawn in that frame. Returns false
  with nothing to follow where no video is playing. Gives up after 1.5 intervals + 1 ms and
  says the frame came. Used by R24 and by a timer's or clock's text over a video (its text
  is replaced with the video's frames, a thirtieth of a second late at most).
- **R57 [Own]** The screen's refresh is its reported rate, 60 Hz if it reports none.

### Fades, first frames, frame counts

- **R58 [Own]** `FrameFade` (`qml/FrameFade.qml`): a value 0..1 going from where it is to
  `to` over `duration` ms, LINEAR, stepped by a frame clock; no duration is a jump; a
  change of `to` part way goes on from the current value; `flash(start)` sets the value and
  fades to `to`; a backstop of `duration + 1000 ms`. Used for a look's layers, props,
  messages, and a row lit up in the operator window.
- **R59 [Own]** `FirstFrame` (`src/firstframe.h`): says when a video sink has its first
  valid picture (empty frames, which arrive as a video starts and stops, do not count),
  then stops listening. It also describes the frame for the log: size, pixel format, and
  whether it came as a texture (hardware decoded) or in memory.
- **R60 [Own]** `FramesDrawn` (`src/framesdrawn.h`): frames in the last whole second and
  the longest gap between two, counted on the drawing thread into atomics and read once a
  second, only while a screen's performance statistics are shown.

## 2. ProPresenter's files it reads and writes

All in a presentation file (`.pro`, message `rv.data.Presentation`) and in a theme's
slides; proto files `effects.proto`, `slide.proto`, `presentationSlide.proto`,
`presentation.proto`.

- `rv.data.Transition`: `duration` (double, seconds), `favorite_uuid` (never touched),
  `effect` (`rv.data.Effect`).
- `rv.data.Effect`: `uuid`, `enabled`, `name`, `render_id`, `behavior_description`,
  `category`, `variables[]`. An `EffectVariable` has `name`, `description` and one of
  `int`, `float`, `double` (each `value`, `default_value`, `min`, `max`), `color`
  (`color`, `default_color`), `direction` (`direction`, `default_direction`,
  `available_directions`).
- `Presentation.transition` (field 18): read only. Never written by the app.
- `PresentationSlide.transition` (field 5; the slide is inside its cue's action): read;
  set or cleared by the Build tab.
- `Slide.Element.build_in` (2), `build_out` (3), `Slide.element_build_order` (2): read and
  written. `Slide.Element.childBuilds`, `reveal_type`, `reveal_from_index` (the Build
  tab's Delivery, text a part at a time): kept as they are, never read.

Writing (`builds::writeTransition`): if the transition has the same render id and no reset
was asked, the existing `Effect` is kept whole and only the named variables' `value`s are
changed; otherwise a new `Effect` is made as ProPresenter makes one from the table (new
uuid, name, render_id, behavior_description, category, and each variable with `value` and
`default_value` at the starting value, `min`, `max`, or for a direction
`default_direction` and `available_directions`). The duration is set only if it differs.
A new id is an upper-case UUID without braces. Every other field of the slide, element,
build and transition, known or unknown, goes back as it came: the unit test plants unknown
fields in a slide and in a build and compares bytes.

Traps:

- A colour is four floats in the file. Carry it as floats. Passing it through a 16-bit
  colour type wrote 0.5 back as 0.5000076 (found 2026-10-19).
- `START_ON_CLICK` is the enum's zero and is not in the bytes; do not "set" it in a way
  that forces a zero field to be written if the library allows that.
- The global transitions are NOT in any file the app has found; `proCore.proto` has
  `global_foreground_transition` and `global_background_transition` among network
  messages, which is why the app believes ProPresenter keeps the two apart. Where
  ProPresenter itself stores its choice is not known.
- Grouping and Motion variables of the text animations are written as `int` if the app
  ever has to make one [GUESS; no file seen has one].

## 3. How the Linux app does it

Files:

- `src/transitionkinds.h/.cpp`: ProPresenter's 43 as a constant table; `all()`, `find()`.
- `qml/TransitionCatalogue.qml`: the app's 55 entries; `uniforms`, `travel`, `byPro`,
  `chosenFrom`, `drawn` (file form to drawn form), `described` (the other way).
- `qml/TransitionLayer.qml`: one layer; the two holders, the wait for `ready`, pacing,
  the stepping, levels, log, backstop.
- `qml/TransitionControls.qml`, `TransitionOptions.qml`, `TransitionOptionRows.qml`: the
  chooser (menu by category, the current one ticked), the options panel (a slider and box
  per number, a swatch per colour, a pad of nine for a direction with only the allowed
  places active), shared by the Build tab.
- `src/builds.h/.cpp`: reading, planning and changing builds; `takeThemeBuilds`;
  `setSlideTransition`.
- `qml/BuildRun.qml`: runs a slide's builds by the clock. `qml/EditorBuilds.qml`: the
  editor's Build tab.
- `src/frameclock.h/.cpp`: `FrameClock` (per user), `FramePace` (names the pacing video),
  `WindowFrames` (one per window, shared by its clocks). `src/framepacing.h/.cpp`: the
  three plain rules. `qml/FrameFade.qml`.
- `src/firstframe.h/.cpp`, `src/framesdrawn.h/.cpp`.
- `shaders/*.frag`, `shaders/gl-transitions/*.frag`: GLSL 4.40 in the form Qt's shader
  tool takes, compiled at build time (`qt_add_shaders` in `CMakeLists.txt`) for every
  graphics backend and loaded as `qrc:/shaders/<name>.frag.qsb`.

Flow of a slide change. `Show` (C++, the one keeper of what is live) emits `slideShown`.
`Main.qml` works out the slide's transition (R9), dresses the slide for each screen's look,
sets `liveBuildTimes` (R38) only if the slide or a dressing has builds, and calls each
audience scene's `showSlide` / `showSlideWithMedia` / `showSlideOverMedia`. `OutputScene`
first has the slide's words painted off the main thread (the part on text; at most 250 ms
is waited), then calls `slideLayer.show(slide, { buildTimes }, transition)`. The scene's
properties `shader`, `options`, `tint`, `direction`, `duration` (the slides' choice) and
the `media...` set are plain bindings to the operator window's choice, evaluated when the
choice changes, not at each slide. What crosses to the layer is a plain map: `{ name,
shader, options, tint, direction, duration (ms), from }`.

Slide maps (from `ProConvert`, plain data): `builds` (by element id: `inStep`, `inAt`,
`inDuration`, `inTransition`, and the `out...` four) and `buildSteps`, both present only
on a slide that has builds; `transition` on a slide that has its own; the document map's
`transition` for the presentation's. A slide without builds carries nothing and makes no
`BuildRun`.

Threads. Everything here runs on the app's main thread except: the toolkit's render
thread, which renders; `FramesDrawn`'s counting and `FrameClock::silence`'s disconnect,
which run on the render thread; and video frames, which the decoder hands over on its own
thread and which are queued to the main thread. No file is read here at all. The
per-frame work on the main thread while a transition runs is one multiply and a property
set per layer.

Build times use the wall clock (`Date.now()`); transitions and fades use the steady frame
clock. That split is an accident of history, not a rule: a port should use one steady
clock for both.

## 4. Why it is the way it is

All measurements are on the reference laptop (2017, two cores, Intel HD 620, a 60 Hz
output at 1080p, Qt 6.10, Wayland), and "held" means a video frame that stayed on the
screen a refresh too long (three refreshes, then one, for a 30 fps video: a visible
stutter).

**Transitions as shaders, drawn only while running (2026-10-06).** Always going through
the shader cost two extra full-screen passes per frame; with a 4K video under lyrics at
1080p the graphics chip went from two thirds busy to one third when layers were drawn
directly at rest. At rest the pixels are identical. Cross Zoom and Linear Blur ran at 31
and 36 fps with a slide and its media changing at once; cut to 14 and 16 samples they run
at 57 and 60. Every transition keeps 60 fps in that case but Cross Zoom.

**The stutter of a video under slide changes** was the long hunt (0.112 on 2026-10-24,
0.121 on 2026-11-01, 0.124 on 2026-11-06). The mechanism, which is platform neutral: a
30 fps video on a 60 Hz screen uses every other refresh. If the app presents any other
frame in the refresh in which the next video frame should go out, that video frame goes
out a refresh late. So every frame the app draws for its own reasons while a video plays
is a risk, and the cure is to draw fewer frames and to put the necessary ones where they
do no harm. What was found, in order:

1. A cut was drawn twice. The two transition textures were attached to the layer's
   instances all the time, and a live offscreen source asks for another frame whenever
   its content changes. About one cut in three over a video held a frame. Fix: attach
   them only while blending (R21). Test `frames`.
2. The toolkit stepped animations by a 16 ms timer whenever two windows were showing
   (measured 16.009 ms between steps: 62.5 steps a second against 60 refreshes). Every
   0.4 s one refresh had two steps: scrolling words jumped, and the extra frame took a
   video frame's turn. Fix: the frame clock. Held frames at cuts over 1080p video went
   from 7-11 in 30 to 1-4; at dissolves from 14-21 in 15 to 8-9; scrolling words moved
   unevenly in 0-2 frames per 8 s where it had been 18-22. Cost: scrolling text took 27%
   of a core where it took 24%, and a dissolve over a large picture drew 59 fps where it
   had drawn 60.5 (a frame is requested only after the last went out).
3. The slide's words were painted in the frame that showed them (6-7 ms at 1080p, longer
   than the slack), and shadows drawn through the toolkit's offscreen layers asked for
   two more frames per change. Fix: words and their shadow painted ahead on worker
   threads into a picture, the next likely slides painted before they are asked for (the
   part on text). The output's work in the frame of a change fell from 9-12 ms to 1.5-3.
4. The click's own frame: an empty incoming holder being hidden at every click made a
   frame for nothing. Fix: holders are visible by a rule that does not flip at a click.
5. A dissolve's two textures asked for two frames of their own as it began, and one
   texture was thrown away and remade at every transition because the two shader inputs
   were swapped. Fix: fixed slots (R21), and the sources' own frame requests cut off for
   as long as a clock runs (`FrameClock::silence`).
6. Changes not aligned with the video. Fix: `paced` (R24). Tried by itself a week
   earlier it did nothing, because of 3; with 3 done it works.
7. A timer's text over a video redrew the output at its own moments: 29 frames a second
   of the output's own for a timer showing hundredths. Fix: R56. Now none in ninety.
8. Fades of looks, props and messages were still toolkit animations. Fix: `FrameFade`,
   and the source-sweep unit test so that it stays fixed.

After all of it: per 10 cuts or 8 dissolves over a 1080p or 4K video, with or without
shadows, with the stage screen on, 0 to 2 held frames, which is what the test desktop
holds with nothing being done. From the click to the slide on the screen: a median of 18
to 28 ms, as before the work.

**Dead ends: do not repeat.**

- Stepping the transition on the render thread (the toolkit's uniform animator): worse, 52
  held frames in 15 dissolves against 15, because the main thread's hand-over of each
  video frame then waited up to a refresh for the busy render thread.
- Drawing at every refresh while a video plays: a phase problem. Video frames arriving
  just before the per-refresh hand-over jitter between refreshes; one run was fine and
  the next held 40. Hence "at each video frame and one refresh after".
- Ticking inside the frame being made: a change made there asks for another frame at
  once, the toolkit makes it whether or not anything is new, and every later frame is a
  refresh late (a "deep" pipeline), the first of them a video frame held three refreshes.
- Holding a change one more video frame when the main thread reached the video frame 3 ms
  or more late: it moved as many held frames to the late frame as it saved (20 either
  way). The frame was late because of what else the app was doing.
- Swap interval 0; offscreen sources set not to follow their item; delaying the operator
  previews' change by 25 ms (the output got its slide 10 ms sooner but dissolves got
  worse); handing the look-ahead its slides at the moment a change begins (work in the
  critical turn).
- A separate trap: other windows' work runs before the video frame's turn. Right after a
  click, the operator and stage windows' own updates (1-2 ms each, several for the stage)
  ran first and the video frame's turn came 3-10 ms late. Hence previews and the stage
  are second class: they take a new slide's words up to 60 ms late and are never waited
  for.

**Left undone.** The announcements' slides have no look-ahead. Very soft shadows painted
ahead are about 10% lighter than the toolkit drew them. Card and NDI screens are rendered
and read back on the main thread (7-10 ms a frame for one 1080p screen, 26 ms for two):
the biggest known cost, and the reason a port should render outputs off the main thread
from the start. Interrupting a transition snaps to its end (R16) rather than blending
from where it was. The maintainer has said they will probably ask for a card's output to
be the timing source for drawing, as ProPresenter does: the place for it is whatever
drives the clock's ticks.

**Builds (0.101, 2026-10-19/20).** The maintainer's answers: Next steps a slide's builds
before the slide; builds not yet run are skipped when the next slide comes. Their bug
report the same night fixed With Previous (R37). The maintainer's own use decides R45: a
theme with an animated lower third given to the stream screen alone by a look, so a name
is wiped in on the stream and stands plain in the room. The things drawn for a running
build are created by hand per element and removed when it ends; generating them from a
list re-created them mid-build whenever the list changed. Measured against 0.100: no cost
to a slide without builds.

**The media transition (0.126, 2026-11-08; corrected 0.129).** The maintainer asked for a
second transition for the media layer with the same controls. It added nothing to the
slide-change path. First built with a slide's media coming in by the slide's transition
(a guess); the maintainer corrected it the next day (R11).

## 5. What is Qt's or Linux's and does not carry over

- `ShaderEffect` / `ShaderEffectSource` and the `.qsb` shader bundles: a quad drawn with a
  fragment shader, and an item rendered to a texture on demand. The uniform block layout
  (`mat4 qt_Matrix; float qt_Opacity;` then the shader's own in std140) is Qt's.
- The idle layer keeps a dissolve shader assigned only because a `ShaderEffect` with no
  shader complains. Not a rule.
- The 16 ms animation timer with two windows, the extra frames asked by live offscreen
  sources and layers, a frame made by a visibility flip, repainting of new hidden items,
  `silence()` (which cuts a private signal connection by name): all Qt Quick behaviours.
  The LESSONS carry over (count the frames you present; one clock per screen; nothing
  asks for a frame behind your back); the mechanisms do not.
- `QQuickWindow`'s `afterFrameEnd`, `beforeSynchronizing`, `afterSynchronizing`,
  `update()`: the hooks the clock hangs on. On Wayland a frame request made after a commit
  is delivered at the compositor's next frame callback, which is what makes "ask when the
  last has gone" land on the refresh.
- Qt Multimedia pushes video frames from the decoder's thread (`QVideoSink`), so the app
  cannot choose when a video frame arrives, only how to stay out of its way. The whole of
  `framesBetween` exists because of that push model.
- `QQuickRenderControl` drives the screens drawn for NDI and DeckLink at their own rate.
- Duck-typed delegate properties (`ready`, `level`, `content`), `Loader`, `Binding`,
  `Qt.callLater`: QML idiom. In a port these are a small protocol or interface.
- A C++ `QQuickItem` given its parent in the constructor never learns which window it is
  in (found 2026-11-06: a clock made that way waited for nothing and nothing failed).

## 6. Building it again: Apple

**Shaders.** Keep `shaders/*.frag` as the single source for all three apps so that the
transitions are the same pictures everywhere. Two workable routes; pick one early:

1. Cross-compile at build time: GLSL to SPIR-V (glslang) to Metal Shading Language
   (SPIRV-Cross), then into the app's `.metallib`. These are build tools, not linked into
   the app, so they do not touch the App Store's licence rule; they are still new tools
   for the maintainer to agree to. Either read each shader's uniform offsets from
   reflection, or first rewrite each file's `buf` block to one fixed block with a script
   (every file's block has the same shape, so this is a text substitution).
2. Translate by hand once (54 small files). MSL has `mix`, `fract`, `smoothstep`,
   `clamp`; `mod(x, y)` must be written `x - y * floor(x / y)` (not `fmod`, which differs
   for negatives); `atan(y, x)` is `atan2(y, x)`; `texture(t, uv)` is `t.sample(s, uv)`.

One uniform struct for all of them is simplest: `progress, ratio, resolution, direction,
options, tint, opacity`. Texture coordinates with the origin at the top left and y down
are Metal's own convention for textures, so R28 carries over unchanged, flips in the
gl-transitions ports included. Sampler: linear, clamp to edge (to check against what Qt
used: its default for these sources is clamp and, with smoothing on, linear). Pixel format
8-bit BGRA or RGBA, premultiplied; blending `one, oneMinusSourceAlpha`.

Metal shaders are compiled into the app, so the "driver refuses a shader" failure of R26
mostly goes away, but creating a render pipeline state takes milliseconds: make all of
them at launch on a background queue (known API: `makeRenderPipelineState` has an
asynchronous form), never at the first use of a transition in a show.

**The layer.** In a compositor of the app's own, a slide at rest is already a texture
(words painted ahead) plus live parts, and a video frame is already a texture
(`AVPlayerItemVideoOutput` to `CVPixelBuffer` to `CVMetalTextureCache`: known, zero
copy). R20 then reads: at rest, draw the front content straight to the drawable; only
while blending, render each side to an offscreen texture and draw the transition quad.
Keep two long-lived offscreen textures per layer per screen (R21), sized to the output.

**The clock.** One display link per output screen:

- macOS 14 and later: `NSScreen.displayLink(target:selector:)` or `CAMetalDisplayLink` on
  the output's `CAMetalLayer` (known to exist; behaviour with several screens of
  different rates to check on the machine). `CVDisplayLink` is deprecated.
- iPadOS: a `CADisplayLink` made from the EXTERNAL screen
  (`UIScreen.displayLink(withTarget:selector:)` on the external window scene's screen),
  or `CAMetalDisplayLink` (iOS 17 and later). The built-in display (operator UI, up to
  120 Hz) has its own. To check: that an AirPlay screen gives a display link at its rate.

Pause the link when no clock runs and no video plays (R50). Use the link's
`targetTimestamp` as the frame's time: stepping to the time the frame will be SHOWN is
better than Qt could do. R51 still holds: all screens drawn for one change must start
from one captured start time, and screens composed in one pass (a card's fill and key)
must use one time value.

**Video pacing becomes simpler, and the rule changes shape.** With
`AVPlayerItemVideoOutput` the compositor PULLS: in each display-link callback ask
`itemTime(forHostTime:)` and `hasNewPixelBuffer(forItemTime:)`, and compose the video
frame, the slide and any transition in one pass. There is then one present per refresh at
most, containing everything, and `framesBetween` is not needed. What must be kept:

- Present only when something changed: with a 30 fps video on a 60 Hz screen and nothing
  else moving, skip the refreshes with no new pixel buffer (do not take a drawable).
- Apply a pending change (a new slide) at the top of the display-link callback, so it
  lands in the same frame as the video's next: that is `paced` (R24) for free.
- Never do the expensive part of a change in that callback: words painted ahead, images
  decoded and uploaded on other queues (R17).
- Do the composing off the main thread, so the operator window's work can never delay an
  output frame (the trap at the end of section 4).

If instead the video is shown by `AVPlayerLayer` under a transparent Metal layer, the
system composes and the app does nothing per video frame at rest, which may be the
cheapest on an iPad; but a transition or effect on the media layer, and NDI, need the
frames in Metal anyway, and switching paths mid-show risks a visible step. Recommended:
one Metal path for audience screens; measure before trying the hybrid.

Core Animation's own animations run in the render server in step with the display, so
the specific Qt fault does not exist on Apple. They are still the wrong tool on an output:
independent animations per screen cannot be held to one clock (R51) and cannot be paced
with anything else. Step fades (R58) as uniforms in the compositor, and disable implicit
layer actions on output layers. Ordinary SwiftUI/AppKit animation in the operator window
is fine, as Qt's is there.

**Sound** (R22): ramp the player's gain in the app's mixer by the eased progress each
frame. **First frame** (R59): the first `hasNewPixelBuffer`, or `isReadyForDisplay` on a
player layer (known). **Sandbox**: nothing in this part needs an entitlement.

### On the iPad

Keeps: both global transitions with a menu and a duration; a slide's and a presentation's
own transitions; builds RUN (they are in the files, and cost nothing when absent); Next
stepping On Click builds; the clock and pacing rules in full, since the external screen is
where they matter. Simplifies: the options panel can come later (use the stored or default
values); operator-side previews can use a plain crossfade. Leaves out: the Build tab (the
first form edits words only), so R46-R48 are not needed there, but R34 and the "keep
everything" write rule are, whenever Quick Edit saves a slide that has builds.

## 7. Building it again: Windows

**Shaders.** HLSL pixel shaders compiled at build time to bytecode (`fxc` or `dxc`, target
`ps_5_0` for Direct3D 11), from the same GLSL by SPIRV-Cross or by hand: `mix` is `lerp`,
`fract` is `frac`, `mod` as above, `atan(y, x)` is `atan2`, `vecN` is `floatN`,
`texture(t, uv)` is `t.Sample(s, uv)`. One `cbuffer` with the uniforms of section 6; two
`Texture2D` and one `SamplerState` (linear, clamp). Direct3D's texture coordinates also
start at the top left with y down, so R28 carries over unchanged. Blend state `ONE,
INV_SRC_ALPHA`. Keep the lightened sample counts (R32): the floor machine's Iris graphics
are in the same class as the laptop they were tuned on.

**The layer.** Two render-target textures per layer per output, used only while blending
(R20, R21); at rest draw the front straight to the back buffer.

**The clock.** Each output is a borderless window covering its monitor with its own
flip-model swap chain (`DXGI_SWAP_EFFECT_FLIP_DISCARD`), created with the frame-latency
waitable object and a maximum frame latency of 1 (known API on `IDXGISwapChain2`). A
render thread (one per output, or one waiting on all the handles) loops: wait on the
waitable object; if nothing moves and no video frame is new, sleep on an event instead
(R50); take the pending changes; take the time once (QPC, via `Stopwatch`); compose;
`Present(1, 0)`. That wait IS the frame clock: it wakes once per refresh of that monitor.
To check on the machine: predicting the presentation time (`GetFrameStatistics`, or DWM's
composition timing) rather than using the wake time; behaviour with monitors of different
rates; that a borderless full-monitor flip-model window gets direct scan-out.

`CompositionTarget.Rendering` is the per-frame callback of the operator window's own
compositor: right for the second-class previews inside the WinUI window (or a
`SwapChainPanel`), never for an output. XAML and Composition animations in the operator
window are fine; nothing on an output is XAML at all.

**Video pacing.** With Media Foundation's media engine in frame-server mode the app pulls
(`OnVideoStreamTick`, then `TransferVideoFrame` into a Direct3D 11 texture: known API,
behaviour to check), exactly as on Apple, and the same four points of section 6 apply.
With a player that pushes frames from its own thread (an FFmpeg decoder, or WinRT
`MediaPlayer`'s frame-available event), latch the newest frame and let the render thread
pick it up at its next wake: still one present per refresh. Do not present from the
decoder's thread.

**Sound**: the app's mixer gain by eased progress. **First frame**: the media engine's
first-frame-ready event (to check), or the first frame latched. **Device loss**
(`DXGI_ERROR_DEVICE_REMOVED`) is the Windows form of "the driver took it down": log the
transition before using it (R26) and rebuild the device.

## 8. Tests that hold it

Unit tests (plain rules; they port almost line for line):

- `tests/unit/tst_builds.cpp`, on a lower third laid out as ProPresenter wrote one, with
  unknown fields planted: reading in the file's order with start, delay, direction index;
  the plan (0, 0.2, 0.2, 5.8, 6.0, 6.0 for the six builds; all step 0; the by-element
  map); On Click steps; With Slide between clicks; unnamed builds last; add (and its three
  refusals leaving the bytes unchanged); remove (bytes equal to the expected message, and
  a second remove refused); change (start, delay, a direction; another transition made
  afresh; reset to the starting colour and length; four refusals); move (and moved back,
  byte for byte as it came); the slide's own transition set and cleared byte for byte; a
  theme's builds taken; the catalogue (43, each once, sorted by name).
- `tests/unit/tst_framepacing.cpp`: the median interval ignoring one late frame; 30 on 60
  gives one moment at one refresh, still one at 0.8 ms early or late; 60 and 50 on 60
  none; 24 and 25 one; 15 three; 25 on 50 one; every moment a whole refresh (less 1 ms)
  before the next frame; stopped at 60 ms but not 45 for a 30 fps video.
- `tests/unit/tst_sourcesweep.cpp`: reads 23 named screen files and fails on any toolkit
  animation type. A port wants the same kind of test for its own forbidden API on
  outputs.

Scripted tests (`tests/ui/t/`, need the maintainer's fixtures):

- `frames`: a cut with nothing playing is drawn once; five cuts over a video draw at most
  a frame each of their own; a timer's hundredths over a video add no frames of the
  output's own; a dissolve over a video cleared half way still ends on time; a half-second
  dissolve with nothing playing is drawn once per refresh and ends in as many frames.
- `paced`: words painted ahead are drawn on the output and in the preview; the next
  slide, the one before and a group's first are brought in within the click; over a video
  a change waits for the video's next frame; two clicks at once bring in the second and
  leave nothing waiting.
- `builds`: on a made presentation of four coloured blocks, by the colour at points at
  computed moments: not there before a Build In, there after, half a wipe half there,
  gone after a Build Out; the presentation's and a slide's own transition in the log; Next
  and a click stepping On Click builds; thumbnails whole; then the whole Build tab (add,
  start, delay, change, direction, order by dragging, undo, remove, reset, the slide's own
  taken off), and the file decoded afterwards.
- `themebuilds`: a theme's builds on the screen a look dresses, the 0.2 s gap of R37 in
  the log, builds timed from the slide on the next slide, the theme editor's Build tab.
- `mediatransition`: the two chosen and saved apart; a slide's media by the media
  transition and the slide by the slides'; Cut cuts; where the controls are and their
  tints.

Self-test: one picture is taken mid-transition (Ripple Wave over 1.4 s), then Cut is
chosen. Benchmark lines: "transition (Dissolve) through Words / Shapes / Pictures: to its
first frame, frames a second, longest wait between frames"; "scrolling text: frames the
words moved unevenly in"; the video lines "video frames held on the screen too long",
"frames of the output for anything but the video", "from the click to the slide on the
screen". The last three are the ones a port must build first: without a held-frame count
none of section 4 could have been found.

Good shared vectors: the plan of a slide (ids, step, at, duration) for the unit test's
fixtures; `framesBetween` and `videoInterval` tables; the direction mapping (index, bit,
travel vector); `uniforms()` for each transition at its defaults; and for the shaders, a
pair of fixed input pictures rendered at progress 0, 0.25, 0.5, 0.75, 1 by the Linux app,
compared loosely (0 and 1 exactly).

## 9. Open questions and guesses

- R5, R18 (easing), R35, R37's corners, R38, R39 (a click on the live slide), R41 (overlap),
  R42, R45: guesses, listed in `docs/features/builds.md`; none confirmed by the
  maintainer except where the rule says so. R38 and the With Previous chain need a look at
  real ProPresenter.
- **Direction defaults disagree between the two tables.** `transitionkinds.cpp` gives
  Wipe's Direction a starting value of 1 and Push's 2, and `builds.cpp` treats that as an
  index (`1 << value`): Wipe starts from the top, which matches a file ProPresenter wrote;
  but Push then starts from the top right, which Push's mask (170) does not allow.
  `TransitionCatalogue.qml` has Wipe's default as 0 (top left) and Push's as 1 (top) for
  the global transition. One of the readings is off by one for some transitions. Check
  what a Push build made in real ProPresenter holds before copying either table.
- Whether ProPresenter's Next steps a theme's On Click builds; whether its looks' themes
  bring builds at all (R45).
- Where ProPresenter stores its global slide and media transitions, and whether a port
  should read them. The app's are its own settings by decision.
- How ProPresenter writes Grouping and Motion variables (no file seen).
- Not done and kept untouched in files: Delivery (text a part at a time) and the six text
  animations; favourite transitions; the Build tab's Show button; builds on
  announcements and on the stage's slide pictures.
- A media action's own `Transition` in `action.proto` is not read anywhere; whether
  ProPresenter uses it is not known.
- On the new platforms, to measure rather than assume: the cost of one Metal or Direct3D
  pass per video frame at rest against the system's own video layer; display-link
  behaviour on an AirPlay screen; mixed refresh rates across outputs.
