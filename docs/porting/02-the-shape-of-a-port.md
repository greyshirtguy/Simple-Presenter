[Porting](README.md)

# The shape of a port

What every one of the three new apps has in common, whatever it is written in. The
platform pages ([20-apple.md](20-apple.md), [21-ipad.md](21-ipad.md),
[22-windows.md](22-windows.md)) fill this shape in; the part pages (`parts/`) say what
goes in each piece of it.

## The Linux app in one page

Simple Presenter runs a show from a ProPresenter 7 workspace as it is, reading and
writing ProPresenter's own files. It is about 87,000 lines of C++ (`src/`), 58,000 of QML
(`qml/`), 95 fragment shaders (`shaders/`), 23,000 lines of unit tests (`tests/unit/`)
and 37,000 of scripted tests that work the whole app (`tests/ui/`). It was written over
some two months, 145 versions, entirely by describing it to AI models, by one person
whose hobby it is, who also maintains a widely used client of ProPresenter's network API
and so knows ProPresenter's behaviour first-hand. Read `AGENTS.md` (the brief for any AI
model working on this code) and `docs/how-it-is-made.md` (how it works and why it is
quick) before anything else in the repository.

```
  a workspace on disk                    plain code                         the windows
  -------------------          ---------------------------       --------------------------
  Libraries/*/*.pro    --->    files read into plain data  --->   the operator window: what
  Playlists/...                (protobuf, then flattened          is open, what a click or a
  Configuration/...            into lists and maps)               key asks for
  Themes/... Media/...                                                   |
        ^                                                                v
        |                      THE SHOW: what is live, and  <---   asks for a change
        +--- changes are       the rules it changes by      --->   is told what to show
             written back      (no windows in it, unit                   |
             into the files    tested)                                   v
                                                                  each screen: layers of
                               pictures of words and shapes --->  pictures, video and
                               painted once, off the thread       transitions, drawn when
                               that draws                         something changes
```

## The rules that hold on every platform

These are `AGENTS.md`'s, restated for a port. A change that breaks one of them is wrong
however well it works.

1. **ProPresenter's files stay ProPresenter's.** A workspace must open in ProPresenter
   after this app has worked on it. Every write parses the whole file, changes only the
   fields the change is about, and writes the whole thing back, so that everything the
   app does not understand goes back exactly as it came. Never build a message from the
   parts you know. Never drop a field, an entry or a file. What ProPresenter has a file
   for is kept in that file; only what is the app's alone, or this computer's alone,
   goes in the app's own settings. A change of mind leaves the file byte for byte as it
   was. [Part 01](parts/01-workspace-library-playlists.md) has how.
2. **Do as ProPresenter does.** Where ProPresenter has a feature, its behaviour, names
   and controls are the specification, awkward corners included. Where it is not known,
   the Linux app's behaviour is the specification. A guess is said to be a guess, in the
   code and to the maintainer. Every part page tags each rule `[Pro]`, `[Own]` or
   `[GUESS]` for this reason.
3. **Quick on modest hardware.** Nothing is drawn twice; nothing is drawn while nothing
   changes; no file is read on the thread that draws or the thread the windows run on;
   a slide's words are painted into a picture once. A feature that costs every slide
   change a few milliseconds is a regression. Each port has its own benchmark from its
   first weeks ([Part 19](parts/19-frame-tests-performance.md)).
4. **One keeper of what is live.** What the audience sees is decided in one place of
   plain rules with unit tests, and changed only through it. Not in a view, not in a
   window's code. [Part 04](parts/04-show-state-and-output.md) is that place.
5. **The person's files are not yours to risk.** Work on copies of workspaces, with
   settings of the app's own kept apart. Songs are other people's copyright and Bibles
   a person has imported are too: none of their words go into the repository, an
   issue, a log or anywhere off the computer. Before deleting anything, look at what it
   is; never delete by a path built from a variable that could be empty.
6. **Words the person reads** say plainly what a thing does. They never promise help,
   never call the app a product, never suggest it is fit to be relied on. It is shared
   as an example of what vibe coding can do in the hands of a hobby programmer.
7. **Comments explain.** Every new file opens by saying what it is, how it works and
   why; a guess, a choice made for speed, and anything deliberately left alone are said
   where they happen. A comment that has become untrue is a bug.
8. **Test what is drawn.** A test that a thing is shown looks at the picture, not only
   at the property that is meant to bring it about.
9. **What moves, moves by the screen's own frames**, not by the UI kit's animations
   ([Part 06](parts/06-transitions-builds-frameclock.md)).
10. **Dependencies:** the maintainer agreed (2026-12-04) to those that make sense,
    leaving the choice to each session, which writes each one, its licence and why in
    its `NOTES.md`. NDI's SDK and Blackmagic's are never added to the repository; only
    the headers their licences allow. NDI's library may go inside a port's package,
    under NDI's licence. No api.bible key is ever in the repository.
11. **Where the Linux app has made a choice, follow it.** The maintainer: "I trust
    choices landed in linux version - we used it a lot". A setting ProPresenter has a
    place for is kept there, so ProPresenter reads it too; what the Linux app keeps in
    its own settings by choice stays in the app's own settings.

## The pieces every port has

Named the same in all three, so that a fault found in one can be looked for in the
others.

| Piece | What it holds | Imports a UI kit? | Parts |
|---|---|---|---|
| ProProto | code generated from `third_party/ProPresenter7-Proto/autogen-proto` | no | 01 |
| ProFiles | a workspace read into plain data and changed in place, through one interface with two kinds of workspace behind it: a folder of files, and later ProPresenter 22's database, read only ([23-pro22-workspaces.md](23-pro22-workspaces.md)) | no | 01, 05, 09, 10, 13, 14, 15 |
| ShowRules | what is live and how it changes; every other plain rule (chords, Bibles, timers, timeline, routing arithmetic, selection, slide numbers) | no | 04, 05, 08, 12, 14 and the rule files of every part |
| SlideText | RTF in and out, styled text, layout, painting words | the system's text engine only | 02 |
| SlideRender | the one drawing of a slide: pictures painted once, composition on the GPU, transitions, effects | the system's graphics only | 03, 06, 10 |
| MediaPlay | video into textures, the sound mixer and its device | the system's media | 07, 08, 11, 12 |
| Outputs | a screen on a display, its frame clock, NDI, DeckLink | windows, no views | 09 |
| Services | the API, the Remote, MCP, MIDI and devices, the log | no | 16, 17, 19 |
| App | the operator window and its panels | yes | 18, and the UI of every part |

The first three are where the Linux unit tests go, translated case for case, and they
run in seconds with no window. **Translate the tests before the code**: each file of
`tests/unit/` is the specification of its rules (`tst_showstate.cpp` above all), and a
port that passes them has those rules right by construction.

## How a port starts

1. Read `AGENTS.md`, `docs/how-it-is-made.md`, this page, your platform's page, and
   [30-plan.md](30-plan.md).
2. Read the part pages in the order the plan takes them. Each says what the part does,
   ProPresenter's files it touches, how the Linux app does it, why, what does not carry
   over, how to build it on your platform, its tests, and what is still open.
3. Keep a `NOTES.md` in your app's folder: what you found, decided, measured, and what
   you need of the Linux session or the maintainer. That is how the sessions talk: the
   maintainer tells the Linux session to read it, and the Linux session answers in the
   repository.
4. Build the Linux app too if you can't answer a question from its code: `docs/installing.md`
   (Building from source). It builds on Linux only; on a Mac or a Windows machine, read it.

## What the sessions can and cannot share

- **Code.** None directly: Swift and C# share no code. What they share is the
  specification (these pages and the Linux unit tests), the shaders (translated, in
  `shaders/`), the generated file formats (from the same `.proto` files), the table of
  API operations (Part 16), and the test data ([31-test-data.md](31-test-data.md)).
- **Pictures.** The Linux self-test's pictures of a fixed run are the reference for
  what a slide should look like. A port's renderer is compared with them, allowing for
  the text engine's small differences.
- **Measurements.** Never compare figures across machines. Do compare which lines got
  worse after a change on the same machine.
