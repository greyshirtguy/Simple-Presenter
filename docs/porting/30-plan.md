[Porting](README.md)

# The plan

The order to build in, the same on every platform, with what shows each step is done.
Each step names the part pages to read for it. Do one step at a time, and commit each
when it is built and tested, as this project does ("one feature a commit, built and
tested": [Part 19](parts/19-frame-tests-performance.md)).

## The first message to a fresh session

The maintainer can start a session on the Mac or on Windows with this, changing the
platform's name:

> Read `AGENTS.md`, then `docs/porting/README.md` and the pages it says to read first
> for the Mac and iPad apps [or: the Windows app], `33-working-with-the-maintainer.md`
> among them. You are building that app natively,
> in this repository, under `apple/` [or `windows/`]. Keep `apple/NOTES.md` [or
> `windows/NOTES.md`] as you go. Start at step 0 of `docs/porting/30-plan.md`, and ask
> me the questions of `docs/porting/32-open-questions.md` that block the step you are
> on before you build past them.

## Steps

**0. The ground.** The project folder, the build, the test target, `NOTES.md`; the code
generated from `third_party/ProPresenter7-Proto/autogen-proto` (initialise the
submodule: `git submodule update --init`). Copy the test data across
([31-test-data.md](31-test-data.md)). Ask the maintainer the questions in
[32-open-questions.md](32-open-questions.md) that the first steps depend on (the
dependencies above all).
*Done when* an empty app starts, and a test reads a `.pro` file of the copied fixtures
and writes it back byte for byte the same.

**1. The files.** [Part 01](parts/01-workspace-library-playlists.md). A workspace
opened: libraries, playlists, presentations read into the plain data the rest of the app
works on; a write that changes one field and keeps every other byte; the copies kept of
files as they were. Port `Benchmark::makeWorkspace` here, as the first public test
workspace.
*Done when* the translated unit tests of the file parts pass, and every presentation of
the copied fixtures reads without error and writes back unchanged.

**2. The rules of the show.** [Part 04](parts/04-show-state-and-output.md), with the
rule parts of [Part 05](parts/05-actions-and-layers.md). Translate
`tests/unit/tst_showstate.cpp` case by case first, then write the code until it passes.
No window yet.
*Done when* every case of `tst_showstate` passes in the port's test runner.

**3. One slide, drawn.** [Part 02](parts/02-text.md), [Part 03](parts/03-slide-and-grid.md).
The renderer: words laid out in slide coordinates and painted once into a picture, shapes,
fills, a slide composed on the GPU in a window. Compare with the Linux self-test's
pictures of the same slides.
*Done when* a dozen varied slides of the fixtures look as the Linux app draws them, line
breaks included, and a still slide on screen costs no processor time.

**4. A show that can be run.** [Part 18](parts/18-operator-window.md) for the window,
[Part 09](parts/09-screens-and-outputs.md) for the output, [Part 06](parts/06-transitions-builds-frameclock.md)
for the frame clock and a dissolve. The library, a playlist, the slide grid, a click
that puts a slide on an output on another display, the clears, Previous and Next and
their keys, the frame clock.
*Done when* a whole service of the Demo workspace can be run from the keyboard, and the
benchmark's first lines (start-up, a click to the output) are measured
([Part 19](parts/19-frame-tests-performance.md)). From here on the benchmark is run
before every commit that could change them.

**5. Video and pictures.** [Part 07](parts/07-media.md), with transitions of media from
[Part 06](parts/06-transitions-builds-frameclock.md). The media layer, the media bin,
the transport, one video to several screens as one frame, slide changes over video with
no held frame.
*Done when* a 4K video plays under changing slides with every frame shown, measured, and
the formats the platform cannot play are said so plainly.

**6. Sound.** [Part 08](parts/08-audio.md). The mixer, the audio bin, a video's sound
through the mixer, routing, meters.

**7. The rest of what is live.** [Part 05](parts/05-actions-and-layers.md) (props,
messages, timers, macros, the calendar), [Part 10](parts/10-stage-and-previews.md)
(stage screens and layouts, the previews), looks and masks from
[Part 04](parts/04-show-state-and-output.md), [Part 14](parts/14-chords-and-bibles.md)'s
Bible mode and chords on the stage.

**8. Talking to other things.** [Part 16](parts/16-api.md) (ProPresenter's API, the
app's own, MCP), [Part 17](parts/17-remote-and-devices.md) (the Remote app, MIDI,
RossTalk, HTTP requests), NDI from [Part 09](parts/09-screens-and-outputs.md) once its
question is answered.

**9. Editing.** [Part 13](parts/13-editing.md) (Quick Edit first, since the iPad has it
alone; then the editor, reflow, arrangements, themes), [Part 02](parts/02-text.md)'s
Text panel, [Part 14](parts/14-chords-and-bibles.md)'s chord editors (read the
maintainer's `Pro7ChordEditor` repository first), [Part 15](parts/15-imports-and-exports.md).

**ProPresenter 22's workspaces** ([23-pro22-workspaces.md](23-pro22-workspaces.md)) are
not a step yet: build steps 1 to 4 so that a second, read-only kind of workspace can be
added behind the same interface, and explore it only when the maintainer says to.

**10. The remainder.** [Part 11](parts/11-video-inputs-and-capture.md) (cameras, streaming,
recording), [Part 12](parts/12-timeline-and-timecode.md) (the timeline, timecode),
DeckLink from [Part 09](parts/09-screens-and-outputs.md), export to PowerPoint.

**The iPad** follows the Mac through steps 0 to 5 in the shared core, then takes its
own path: [21-ipad.md](21-ipad.md) section 5.

## Throughout

- Each part's unit tests are translated before its code is written.
- Each part page's section 9 says what is a guess. Ask the maintainer, all at once, when
  a step is about to build on one; record the answer in `NOTES.md` and in a comment
  where it is used.
- Anything found to be wrong or missing in the Linux app goes in `NOTES.md` for the
  Linux session, not into a fix of the Linux code from a Mac or a PC.
- The project's words hold in every app: plain, no promise of help, not a product.
