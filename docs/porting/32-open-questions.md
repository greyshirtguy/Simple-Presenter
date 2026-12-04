[Porting](README.md)

# Open questions

What a port cannot settle by itself. The first section is for the maintainer and
decides how the ports are built; ask it early, all at once. The rest is answered by
using real ProPresenter, or by measuring on the machine, and each part page's section 9
has its own in full.

## For the maintainer, before much is built

1. **NDI in an App Store app.** The library would have to be inside the app; the
   repository's rule is that it is never added to a package. Choose: no NDI in the
   store build; NDI's library taken from the developer's machine at build time and
   shipped under NDI's terms for that; or NDI in a direct-download build only. It
   matters most on the iPad, where NDI is the only way out beside the one external
   screen. ([20-apple.md](20-apple.md) section 11, [Part 09](parts/09-screens-and-outputs.md))
2. **DeckLink on the Mac** may not be possible under the sandbox. If not: in a
   direct-download build only, or not at all?
3. **ProPresenter's pictures on the buttons** (the 22 from the icon pack in `icons/`):
   MIT-licensed from the Companion module, but they reproduce ProPresenter's own
   interface pictures. Enough for an App Store listing, or do the Apple apps draw their
   own (or use SF Symbols)? ([Part 18](parts/18-operator-window.md))
4. **Dependencies on Windows**, all at once ([22-windows.md](22-windows.md) section 12):
   the Windows App SDK; `Google.Protobuf`; `CsWin32` (or `Vortice.Windows`) for Direct3D,
   Direct2D, DirectWrite, Media Foundation and WASAPI; FFmpeg as separate DLLs for what
   Media Foundation will not play, perhaps RTMP too. And on Apple, `SwiftProtobuf`.
5. **Video Apple will not play** (WebM, MKV, and in an App Store build no FFmpeg to fall
   back on): saying so plainly is the plan; is that acceptable?
6. **Media outside a workspace, under the Mac's sandbox.** ProPresenter's files have no
   place for a sandbox bookmark. Keep bookmarks in the app's own store, or have media
   copied into the workspace? ([Part 07](parts/07-media.md))
7. **Slide thumbnails as pictures.** The Linux grid draws each thumbnail as a live slide;
   the part pages recommend pictures, remade when a linked box (a timer, a clock)
   changes. Agreed? ([Part 03](parts/03-slide-and-grid.md))
8. **The iPad**: which iPad, so the oldest one to be quick on is known; the touch layout
   sketched in [21-ipad.md](21-ipad.md) section 3; whether any chord editing belongs
   there; whether changing a timer's length counts as "Quick Edit only".
9. **The stage layout a screen has** is kept in the app's own settings on Linux, not in
   ProPresenter's `stage_layout_mappings`. Should the ports write it to ProPresenter's
   file, as the rule on settings suggests? ([Part 10](parts/10-stage-and-previews.md))
10. **Windows builds** go out as an unsigned zip on the GitHub release. Acceptable, or is
    signing wanted?
11. **The deployment targets**: macOS 14 and iPadOS 17 are what the pages assume.

## Answered only by real ProPresenter

The maintainer has it on a Mac, and can run it on Windows. Small files made in it, of
public-domain or made-up words, settle most of these, and are safe to commit.

- **What ProPresenter for Windows writes**: its RTF, its font names, its file
  references (paths, roots, separators), its global transitions. Nothing of it has been
  seen. ([Part 01](parts/01-workspace-library-playlists.md), [Part 02](parts/02-text.md))
- **What ProPresenter for Mac writes** in a file reference, and where it keeps its
  workspace folder and records a moved one.
- Whether ProPresenter opens, without complaint, presentations made by this app's
  importers, its own API and its theme dressing (never tried for several).
- Text: outline width, the shadow's blur against its radius, line height per font, Title
  Case, justified text. ([Part 02](parts/02-text.md))
- The two props switches of a look's line, and which ProPresenter goes by.
  ([Part 04](parts/04-show-state-and-output.md))
- What "next" is at the end of a presentation in a playlist, on the stage.
  ([Part 10](parts/10-stage-and-previews.md))
- The Remote app against this app: never tried with the real app.
  ([Part 17](parts/17-remote-and-devices.md))
- Its keys on a Mac and on Windows, which the ports should follow where they differ
  from Linux's. ([Part 18](parts/18-operator-window.md))

## Answered by measuring on the machine

Marked **to check** throughout the platform pages. The ones that decide a design:

- Apple: `CADisplayLink` against `CAMetalDisplayLink` for steady frames per screen;
  getting a video's sound into the app's own mixer (an audio tap on the player, or the
  track played through the engine); the window level that covers the menu bar of every
  display; App Nap during a show.
- Windows: Media Foundation's frame server against the media engine for steady frames;
  a video's sound out of Media Foundation into the mixer; that a borderless output
  window gets a direct path to the screen; timer precision for the timeline
  ([Part 12](parts/12-timeline-and-timecode.md)); whether C# keeps the render loop and
  the audio thread free of garbage collection pauses on the NUC.
- iPad: what Stage Manager's extended display looks like to the app; whether the
  external screen keeps being drawn when the app is not in front.
- Both: whether the system's text engine breaks lines where the Linux app does, on the
  same slides.

## Found untrue in the Linux app while these pages were written

Comments and pages of the Linux app that the part pages found no longer true. They are
listed for the Linux session to put right. A port should go by the code, and by the part
page, which says which is right.

- `src/lookfile.h` says a look's video-input switch is never changed; it is.
- `src/showstate.h` (`clearGroup`) and a "TO COME" note in `src/showstate.cpp` say
  nothing is done for video inputs; the code clears them.
- `qml/OutputScene.qml`'s header speaks of looks per screen in the future tense.
- `src/audiomix.h` calls a video's 1024-frame stretches "a twentieth of a second" (they
  are about a fiftieth), and gives a cause for 2048-frame reads that commit 88cb728 puts
  down to Qt's own buffered read.
- `src/slidenumber.h` and `docs/features/keys.md` call the number-typing details a guess;
  the maintainer confirmed them on 2026-10-12.
- `src/proconvert.h` lists the `linkKind` values without `copyright`, `marker`,
  `timecode` and `timecodeStatus`.
- `src/textlayout.h` says drawing and editing agree on where every character is; for
  justified text they do not.
- `qml/Main.qml`, above `mediaTransitionIndex`, still says a slide's media comes in by the
  slide's transition (changed in 0.129).
- `src/transitionkinds.h` says five text animations; its table has six. The two tables of
  direction defaults disagree (`transitionkinds.cpp` against `TransitionCatalogue.qml`),
  perhaps a fault.
- `docs/guide.md` lists importing PowerPoint under what the app does not do.
- `docs/features/media.md` says thirty-eight effects; the catalogue has forty.
- `docs/features/workspaces.md` and the playbook's table of files leave out
  `Playlists/Audio`, several `Configuration` files and the `SimplePresenter` folder.
- `AGENTS.md` says no file is read on the thread that draws; presentations and playlists
  are parsed on the window thread at the click. (Small files, and measured as quick; but
  the rule as written is stricter than the code.)
