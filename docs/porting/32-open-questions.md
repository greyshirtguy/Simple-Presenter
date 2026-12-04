[Porting](README.md)

# Open questions

What a port cannot settle by itself. The first section is what the maintainer has
decided about how the ports are built. The rest is answered by using real ProPresenter,
or by measuring on the machine; each part page's section 9 has its own in full, and a
question for the maintainer that comes up while building is asked all at once, when a
step is about to depend on it.

## Decided by the maintainer (2026-12-04)

The questions this page first asked, and the maintainer's answers the same evening.

1. **The App Store: for the iPad only.** "Forget app store for MAc version - so we have
   freedom there.. I would want to keep app store compatability for the ipad version".
   The Mac app is handed out by download and not sandboxed.
2. **NDI goes inside the apps**, under NDI's licence, which the maintainer reads as
   permitting it ("happy to ship NDI under their agreement"). `AGENTS.md` says so now.
3. **ProPresenter's button pictures**: fine for the Mac and Windows apps, handed out by
   download. Not for the iPad: "we would need custom made versions that are
   familiar/reconisable".
4. **Dependencies**: "Happy for dependancies that make sense"; the choice is the
   session's, recorded with its licence and reason in its `NOTES.md`.
5. **FFmpeg as a fall-back player** on the Mac and on Windows, for what the system's
   media will not play. Not on the iPad.
6. **Media outside a workspace**: no longer a question on the Mac, which is not
   sandboxed. On the iPad, media is to be inside the workspace ([21-ipad.md](21-ipad.md)).
7. **Thumbnails, and the Linux app's choices generally**: "I trust choices landed in
   linux version - we used it a lot". What the operator sees follows the Linux app.
8. **The iPad**: the maintainer has none yet and works in Xcode's simulator for now;
   the oldest to be quick on are the iPad Air with the M2 and the iPad (10th
   generation).
9. **Settings**: kept where ProPresenter keeps them, so it can read them too; but what
   the Linux app chose to keep in its own settings (which stage layout a screen shows,
   among others) stays there in the ports too.
10. **Windows builds** go out unsigned for now; signing may be looked at later.
11. **Systems**: the newest only. macOS 26 (macOS 15 only if 26 brings nothing used),
    the current iPadOS but one, Windows 11.

And one plan the maintainer added: **ProPresenter 22's workspaces**, a SQLite database
of Loro documents, to be read in place, read only, on the Mac and Windows; changes and
cloud sync later, if ever. [23-pro22-workspaces.md](23-pro22-workspaces.md) has it.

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

The part pages found comments and pages of the Linux app that were no longer true. They
were put right on 2026-12-04, straight after: the comments of `src/lookfile.h`,
`src/showstate.h` and `.cpp`, `src/show.h`, `qml/OutputScene.qml`, `src/audiomix.h`,
`src/slidenumber.h`, `src/proconvert.h`, `src/textlayout.h`, `qml/Main.qml` (the media
transition), `src/transitionkinds.h`, `tests/ui/t/cleargroups.qml` and
`tests/unit/tst_showstate.cpp`; and `docs/guide.md`, `docs/features/keys.md`,
`docs/features/workspaces.md` and the playbook's table of files. Two that were reported
turned out to be true: `docs/features/media.md`'s thirty-eight effects (the inspector
lists only the effects it draws, thirty-eight of forty), and `AGENTS.md`'s "no file is
read on the thread that draws" (Qt draws on a thread of its own, not the one the windows
run on, where presentations are parsed). Left as they were, being behaviour and not
words: the two tables of transition directions disagreeing (`transitionkinds.cpp`
against `TransitionCatalogue.qml`), which may be a fault; the transport's restart going
to the start of the file and not a trimmed video's in point; a stage box's
`video_countdown_source` not being read.
