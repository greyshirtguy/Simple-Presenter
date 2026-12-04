[Simple Presenter](../../README.md)

# Porting: the Mac, iPad and Windows apps

Pages for AI coding sessions that build Simple Presenter again, natively, for macOS,
iPadOS and Windows, with this repository cloned and the Linux app as the reference. They
were written on 2026-12-04, at version 0.145, by the Linux session, from all of the
code, its tests, its commit messages and that session's notes of the maintainer's
decisions. Nothing of either new app existed when they were written.

The maintainer decided, that day: native apps on all three (Swift with AppKit, UIKit,
SwiftUI and Metal on Apple; C# with WinUI 3 and Direct3D 11 on Windows), no Qt; "best
native UI frameworks for best performance first (and look-alike UI second)"; the Mac
and Windows apps handed out by download, the iPad app kept fit for the App Store; the
newest systems only (macOS 26, the current iPadOS but one, Windows 11); the app's own
copies of workspaces, never ProPresenter's live folder, with ProPresenter 22's new
workspaces to be read in place later; and an iPad app that runs a show itself, with a
simpler interface and only Quick Edit for editing.

Like the app itself, these pages and the apps made from them are an example of what
vibe coding can do in the hands of a hobby programmer, not a product for use.

## Read first

1. `AGENTS.md`, at the top of the repository: the brief for any AI model working here.
2. `docs/how-it-is-made.md`: how the Linux app works and why it is quick.
3. [02-the-shape-of-a-port.md](02-the-shape-of-a-port.md): the rules and the pieces every
   port has.
4. Your platform's page: [20-apple.md](20-apple.md) (the Mac, and the core it shares with
   the iPad), [21-ipad.md](21-ipad.md), [22-windows.md](22-windows.md); and
   [23-pro22-workspaces.md](23-pro22-workspaces.md), which shapes how a workspace is read
   on the Mac and Windows from the start.
5. [30-plan.md](30-plan.md): the order to build in, and a first message to start a session
   with.
6. [33-working-with-the-maintainer.md](33-working-with-the-maintainer.md): how the
   maintainer works and what they want, their taste, the decisions they made and why,
   what they turned down, and the mistakes the Linux session learned from. It comes from
   that session's own notes, which are not in the repository.

Then the part pages as the plan reaches them.

## The part pages

Each has the same nine sections: the rules, each tagged `[Pro]` (ProPresenter's own),
`[Own]` (this app's design) or `[GUESS]`; ProPresenter's files; how the Linux app does
it; why (dates, measurements, dead ends); what is Qt's or Linux's; building it on Apple
and on the iPad; building it on Windows; the tests that hold it; open questions.

| | Part | |
|---|---|---|
| 01 | [The workspace, its files, the library and playlists](parts/01-workspace-library-playlists.md) | the first rule: ProPresenter's files stay ProPresenter's |
| 02 | [Text](parts/02-text.md) | RTF, fonts, layout, stroke, shadow, fills, scrolling text |
| 03 | [Drawing a slide, the slide grid and slide pictures](parts/03-slide-and-grid.md) | |
| 04 | [What is live](parts/04-show-state-and-output.md) | show state, layers, clears, looks, masks, the output scene |
| 05 | [Actions and the layers over the slides](parts/05-actions-and-layers.md) | macros, props, messages, timers, the calendar, copyright, colour triggers |
| 06 | [Transitions, builds and the frame clock](parts/06-transitions-builds-frameclock.md) | |
| 07 | [Media](parts/07-media.md) | video and pictures, the media bin, playback, effects |
| 08 | [Audio](parts/08-audio.md) | the audio bin, the mixer, routing, meters |
| 09 | [Screens and outputs](parts/09-screens-and-outputs.md) | displays, combined screens, NDI, DeckLink |
| 10 | [Stage layouts and previews](parts/10-stage-and-previews.md) | |
| 11 | [Video inputs and capture](parts/11-video-inputs-and-capture.md) | cameras, streaming, recording |
| 12 | [The timeline and timecode](parts/12-timeline-and-timecode.md) | |
| 13 | [Editing](parts/13-editing.md) | the editor, Quick Edit, reflow, arrangements, groups, themes |
| 14 | [Chords and Bibles](parts/14-chords-and-bibles.md) | |
| 15 | [Imports and exports](parts/15-imports-and-exports.md) | songs, SongSelect, ChordPro, PowerPoint in and out |
| 16 | [The API](parts/16-api.md) | ProPresenter's HTTP API, the app's own, MCP |
| 17 | [The Remote app and devices](parts/17-remote-and-devices.md) | announcing, MIDI, RossTalk, HTTP requests |
| 18 | [The operator window](parts/18-operator-window.md) | its map, keys, Simple View, settings, the maintainer's taste |
| 19 | [The app's frame, tests and performance](parts/19-frame-tests-performance.md) | start-up, the log, the self-test, the benchmark, the lessons |

## And

- [31-test-data.md](31-test-data.md): what to test against, and how to copy the
  maintainer's private test workspaces to another machine.
- [32-open-questions.md](32-open-questions.md): what only the maintainer, real
  ProPresenter or the machine can answer.
- [shaders/](shaders/README.md): every shader of the app in Metal Shading Language and in
  HLSL, made by Qt's own tool, as a starting point.

## Keeping these pages true

**Decisions made after the part pages were written** (2026-12-04, the same evening), which
win over what a part page says:

- The Mac app is handed out by download and is **not sandboxed**; only the iPad app is
  kept fit for the App Store. Where a part page's Apple section speaks of the sandbox,
  the App Store, security-scoped bookmarks or keeping FFmpeg out, it now holds for the
  iPad alone. The Mac may use FFmpeg as a fall-back player, DeckLink, NDI inside the
  app, ProPresenter's own button pictures, a second process, and paths as on Linux.
- **NDI's library may go inside every port's package**, under NDI's licence.
- **The iPad app's button pictures are drawn for it**, recognisable but not
  ProPresenter's own.
- **Where the Linux app has made a choice, follow it.** Where a part page recommends
  doing otherwise (Part 03's pictures in place of live thumbnails, for one), the Linux
  app's behaviour is what the operator should see; how it is drawn is the port's own.
- Dependencies that make sense are agreed to; each session chooses and records them.
- The Windows app goes out unsigned for now.
- macOS 26 and the current iPadOS but one are the oldest systems.
- [32-open-questions.md](32-open-questions.md) has the whole of it.

The Linux app goes on changing. A page here describes it as it was at 0.145. Where the
code and a page disagree, the code is right about what the Linux app does, and the page
is right about why, unless a later commit says otherwise: `git log -- <file>` tells.
A port's session that finds a page wrong writes it in its `NOTES.md`; the Linux session
puts the page right.
