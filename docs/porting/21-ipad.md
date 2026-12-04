[Porting](README.md)

# The iPad app

The iPad app shares its core with the Mac app ([20-apple.md](20-apple.md): read that
first). This page says what is different on the iPad: what the first form of the app
is, what it leaves out, and how it is put together for touch and for one external
screen.

Where a line says **to check**, it is something recalled and not tried. Write what you
find in `apple/NOTES.md`.

## 1. What the first form is

Decided by the maintainer (2026-12-04): the iPad app **runs a show itself**. It is not a
remote for another computer. In their words it is "okay to simplify the UI and features
on iPadOS - esp in the editor abilities". It is kept fit for the App Store
([20-apple.md](20-apple.md), section 11), needs the current iPadOS but one, and is to
be quick on an iPad Air with the M2 and on the iPad (10th generation, A14), the oldest
the maintainer would use. The maintainer has no iPad yet: for now it is built and run
in Xcode's simulator, so frame timing and external screens wait for a real one. Its
first form:

- opens a workspace: a folder in the app's own storage, or one picked through the Files
  app (iCloud Drive, a USB drive, a file server), and can import ProPresenter's folder
  by copying it;
- has the library and playlists, the slide grid by touch, media, clears, timers,
  messages, the API;
- sends the audience screen to **the one external screen** the iPad has (HDMI over
  USB-C, or AirPlay), and by **NDI**;
- edits only as **Quick Edit** of a slide's words (Part 13 has Quick Edit; give it the
  most care, since it is the iPad's only editor).

Leave out of the first form, and say so in its guide:

- the slide editor and every other editor (the reflow editor, arrangements, themes,
  the chord editors, the stage layout editor, the Media Inspector's settings beyond
  what plays);
- DeckLink (there is no driver for an iPad);
- capture: streaming and recording (Part 11 says why it is a later piece of work);
- timecode, and editing a timeline (playing a timeline already in a file may come
  later: Part 12);
- the MCP stdio form (an iPad app cannot be started by another program); the HTTP
  form is fine;
- export to PowerPoint.

Recommended to keep, though it is the session's call with the maintainer: importing
words and a .pptx from the Files app (Part 15); Bible mode (Part 14); showing chords on
the stage (Part 14); the ProPresenter Remote app's protocol, so a phone can run the
iPad's show (Part 17); MIDI in through CoreMIDI, which costs little.

## 2. The external screen, and the stage

An iPad has one external display at most, and the app sees HDMI and AirPlay the same
way. An iPad with an M-series chip (the M2 Air) can also extend its desktop to that
display under Stage Manager; the iPad (10th generation) cannot, and gives the app the
external display as a screen of its own. The app must work both ways (to check how each
looks to the app).

- **The audience screen goes to the external display** as a scene of its own: a
  `UIWindowScene` of the non-interactive external display role
  (`UIWindowSceneSessionRoleExternalDisplayNonInteractive`), with a window holding a
  `CAMetalLayer`, and a `CADisplayLink` from that screen (`UIScreen.displayLink`), so
  that it is driven by the external display's own refreshes and not the iPad's
  (ProMotion's 120 Hz on the iPad's own screen is not the projector's 60).
- **Ask the display for the mode that matches** the workspace's audience screen
  (`UIScreen.availableModes`, `preferredMode`), and set
  `overscanCompensation` so the picture is not shrunk (to check what each value does on
  HDMI and on AirPlay).
- **AirPlay** has its own latency, around a fraction of a second, and drops frames
  under load. Say so in the guide; it is fine for words and poor for video.
- **NDI** is the second road out, and the only way to a stage screen apart from the
  iPad itself. NDI's library goes inside the app, under NDI's licence
  ([20-apple.md](20-apple.md), section 11).
- **The stage screen** therefore goes, in this order of preference: over NDI; or as a
  view in the operator's own screen (the stage layout drawn small, beside the grid);
  or nowhere. Part 10 has the layouts.
- **Nothing connected.** With no external display and no NDI, the audience screen is a
  preview on the iPad only. Say plainly that nothing is going out.
- **The display going away** mid-show (a cable pulled) must not stop the show: the
  scene is disconnected, the show runs on, and the scene comes back on the same
  slide when the display returns.

Ports of the Mac's screens file: the workspace's audience and stage screens are
ProPresenter's (Part 09). On the iPad, which of them goes to the external display and
which to NDI is this iPad's alone, kept in the app's own settings, never in
ProPresenter's file.

## 3. The operator's screen, for touch

A suggestion, to be shown to the maintainer before it is built:

```
+---------------------------------------------------------------------------+
| [=] Library v   Sunday 10am v          [Audience: HDMI 1080p]  [?] [...] |
+----------------+----------------------------------------------------------+
| PLAYLIST       |  SLIDE GRID (presentation picked)                        |
|  Welcome       |  +--------+ +--------+ +--------+ +--------+             |
|  Song 1   <    |  | Verse 1| | Verse 2| | Chorus | | Bridge |             |
|  Song 2        |  |        | |  LIVE  | |        | |        |             |
|  Reading       |  +--------+ +--------+ +--------+ +--------+             |
|  Media         |  ...                                                     |
|  (sidebar      |                                                          |
|   slides away  |                                                          |
|   when narrow) |                                                          |
+----------------+-------------------------+--------------------------------+
| PREVIEW of the audience  | Media | Audio | Timers | Messages | Props      |
| [what is on HDMI]        |  (show controls, one tab at a time)            |
+--------------------------+------------------------------------------------+
| [Clear All] [Slide] [Media] [Audio] [Props] [Messages] [Logo]   [<] [>]   |
+---------------------------------------------------------------------------+
```

- **The bar of clears** sits at the foot, always in reach of a thumb, with
  pictures drawn for the iPad app that someone who knows ProPresenter recognises, not
  ProPresenter's own ([20-apple.md](20-apple.md), section 11). Previous and next as
  large buttons.
- **The grid** is a `UICollectionView` with a compositional layout, cells that are
  pictures made off the main thread (Part 03), drag to reorder only where Quick Edit is
  open. Tap shows a slide; long press opens its menu (Quick Edit, disable, label);
  there is no hover and no right click.
- **The sidebar** is a `UISplitViewController` column that hides when the iPad is
  upright or the app is in a narrow window under Stage Manager.
- **A hardware keyboard** gets ProPresenter's keys (Part 18's table) through
  `UIKeyCommand`; the keys show in the list the iPad gives when Command is held.
- **Apple Pencil and a mouse or trackpad** work as touch does; the pointer gets a hover
  effect on cells where one is attached.
- **Simple View** (Part 18) may be the iPad's natural normal view: consider making the
  grid full screen the default when the iPad is upright.
- **The app must not sleep or lock during a show:** `isIdleTimerDisabled` while an
  external display or NDI is out, and back on when it is not.

## 4. What else changes on the iPad

- **Files.** The app's own Documents folder can be shown in the Files app
  (`UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace`), so a person can
  copy a workspace in from a computer. A folder picked elsewhere is opened through
  `UIDocumentPickerViewController` for folders and remembered by a bookmark; a file on
  iCloud Drive may not be downloaded yet, so ask for it (`NSFileCoordinator`) off the
  main thread and show that it is coming.
- **Media paths.** A presentation made on a Mac names its media by the Mac's paths
  (Part 01). On the iPad none of them exist: the media has to be inside the workspace,
  found by the rules Part 01 has for a workspace moved between computers. Say clearly
  which media are missing before the show, not during it.
- **Video.** AVFoundation as on the Mac, with the same limits (no WebM or MKV). A
  4K HEVC video is fine on an M2 iPad Air; on the iPad (10th generation, A14), the
  oldest the maintainer means to use, to check.
- **Sound.** `AVAudioSession` decides the device: the iPad's speaker, headphones, a USB
  interface, or the HDMI or AirPlay display's sound. The app does not pick a device
  freely, and many-channel routing (Part 08) is only possible on a USB interface that
  offers its channels (to check). The first form sends everything to the session's
  output as stereo, keeps the mixer and meters, and says which device that is. Set the
  session's category to `.playback` so sound keeps going with the silent switch on and
  the screen locked.
- **In the background.** An iPad app that is not in front is suspended within seconds
  unless it is playing sound, and suspension stops the API's server, NDI and the
  external screen's drawing. During a show the app is in front; say in the guide that
  switching away can stop the show going out, and keep the audio session active while
  a show is running (to check whether that keeps the external scene drawing).
- **The API's server.** Works while the app is in front. The local-network permission
  is asked for the first time the app listens or browses; the reason string and the
  Bonjour service types go in `Info.plist` (Part 17).
- **Memory.** An iPad has less to spare than a Mac and the system ends an app that
  takes too much. Keep the pictures painted ahead to a budget (Part 03), lower on the
  iPad than on the Mac, and let go of them when the system warns.
- **Fonts.** Only the fonts that come with iPadOS, those the app carries, and those a
  person installs through a font app are there. Many fonts of a church's slides will
  be missing. The Linux app's plain word about a missing font matters more here.
  Carrying a font inside the app needs its licence to allow that.

## 5. What to build first on the iPad

After the Mac app's first steps work in the shared core ([30-plan.md](30-plan.md)):
open a workspace copied in through the Files app; the grid; a tap putting a slide on an
external display through an HDMI adaptor, drawn by the same renderer as the Mac's
output; the clears; then media, timers and messages; then NDI once its question is
answered; then Quick Edit.

The iPad's simulator can show an external display (I/O, External Displays, to check),
which is enough for layout but not for frame timing. Frame timing is measured on the
iPad with a real display.
