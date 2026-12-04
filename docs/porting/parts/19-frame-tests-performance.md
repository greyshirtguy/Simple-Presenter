# Part 19: The app's frame: start-up and shut-down, the log, settings, the self-test, the benchmark, the tests, and the performance lessons

This part is nothing the audience sees. It is what holds the rest up: how the program
starts and ends, the log each run keeps, where settings go, the two checks built into the
app itself (the self-test and the benchmark), the two kinds of test beside it, and the
habits by which every change and every release has been made. A port that copies the
features and not this part will be slower, and will not know it. Each port should have its
own log, self-test, benchmark and test hook from its first week.

## 1. What it does: the rules

### Start-up and shut-down

- **R1 [Own]** One program, four roles, settled before anything else from the command
  line (`src/main.cpp`, `main`): the app; the worker that draws pictures of slides for the
  API (`--slide-picture-worker`, Part 03); the MCP server on standard input and output
  (`--mcp`, Part 16); the try-out of a graphics card's video encoder (Part 11). The three
  helpers open no window and no log, and return from `main` in the ordinary way.
- **R2 [Own]** The order of the app's start (`runApp`), which a port keeps in spirit:
  1. the window system is chosen (Linux only: X11 in place of Wayland if the setting says);
  2. **the log is opened, before anything that can fail**, with the command line and the
     version, so that "no window could be made" is in it;
  3. who decodes video is settled (setting, command line, the guard), before any player
     exists, and said in the log;
  4. the application object; then the log is told the screens and what draws the windows;
  5. the command line is read (`--list-screens`, `--workspace`, `--screen`, `--selftest
     <dir>`, `--benchmark <file>`, `--software-decoding`, `--hardware-decoding`, `--mcp`,
     `--mcp-api`; with the test hook, `--script` and `--frames`);
  6. the workspace is chosen: the one asked for, else the one used last if its folder is
     still there, else the first folder in `Documents/SimplePresenter/WorkSpaces` by name,
     else a new one called `Default`; the log says which and why;
  7. the workspace is opened (the Catalog), the windows are made with it handed to them;
  8. the stall watch is started, and the event loop runs.
- **R3 [Own]** The self-test and the benchmark must not depend on the person's saved
  session: in those runs the window reads and writes no settings (`remember` false), the
  self-test ignores "the workspace used last", and the self-test holds the clocks still
  (`clocksHeld`) so its pictures do not depend on the time of day.
- **R4 [Own]** What is not needed at once is not made at start. Dialogs, the settings
  screen, the editor, rarely used panels and text in fonts not yet used are made when
  first wanted (section 4 has what each cost). Thumbnails are made on worker threads as
  rows come into view; the slide-picture worker process is started when the first
  picture is asked for.
- **R5 [Own]** Shut-down, in order: as the app begins to quit (`aboutToQuit`) the sound
  device is let go of at once and the thread pools that make thumbnails and paint text
  are waited for; the windows close; the log writes its last line, **"Closed normally"**
  (`SessionLog::finish`); everything of the app's is destroyed, the application object
  last (they are all locals of `runApp`); then `main` flushes standard output and ends
  the process with `_exit`, so that no exit handler and no static destructor of any
  library runs. Section 4 says why.
- **R6 [Own]** Nothing is saved at quit that was not already saved. Settings are written
  as they change; a file of ProPresenter's is written when the change is made (show mode)
  or when the editor's Save is used. A run that is killed loses nothing but the log's
  last line, and the next run's log says so (R10).

### The log

- **R7 [Own]** Each run writes one text file in `Documents/SimplePresenter/Logs`, named
  for when the run started; the twenty most recent are kept. A run that only answers a
  question (`--help`, `--version`, `--list-screens`) keeps none. The self-test's log goes
  beside its pictures instead.
- **R8 [Own]** A line is: the time of day `HH:MM:SS.mmm` (12 characters), two spaces, the
  kind of thing in at most ten letters padded to ten, two spaces, the text. Kinds in
  lower case are things done (`workspace`, `open`, `live`, `media`, `transition`, `video`,
  `network`, `devices`, `timecode`, `timeline`, `capture`, `looks`, `health`, ...). Kinds
  in CAPITALS are things that went wrong: `WARNING` and `ERROR` (the toolkit or a library
  complaining), `PROBLEM` (something the app could not do, including every error it
  showed the person), `STALLED` and then `recovered`, `CRASH`.
- **R9 [Own]** The log begins with what the app is running on: its version and the
  toolkit's, the system, the processor and memory, the screens, and what draws the
  windows (graphics chip and driver). These lines are kept (up to 24 KB) so that each
  further part of a long log can begin with them: a log that passes 2 MB goes on in a new
  file and keeps only the one before.
- **R10 [Own]** The next run's log begins by saying if the run before it crashed, was
  killed, or is still running.
- **R11 [Own]** What goes in: a line for each thing done or that happened (a workspace or
  presentation opened, a slide gone live with what it brought, media started and what the
  video turned out to be and how it is decoded, a transition **before** its shader is
  used and again when done with the frames it managed, clears, props, timers, a file
  saved, a window shown, hidden or moved, a screen come or gone, fonts a presentation
  names that the computer has not, every network request that operated the show).
  Whatever the toolkit says goes in too, bounded: a message that repeats is counted and
  not written again, and of a flood one a second gets through.
- **R12 [Own]** What never goes in: the words of a slide, a verse, a note; a password, a
  pass phrase, a stream key (a stream's address is logged without its key), an API key.
  Names of files, presentations and playlists, and their paths, do go in.
- **R13 [Own]** It costs nothing that can be noticed. A line is written when something
  happens, never for a frame. It is put together and handed to the system with one write
  call (about four millionths of a second), from whichever thread has it to say; nothing
  waits for the disk, and because it is not held back the last line before a crash is in
  the file. Frames are counted by adding one to a number as each is shown, so that a
  transition can say how many it drew.
- **R14 [Own]** Two things run by the clock on a thread of the log's own: once a second
  the app's main thread is asked whether it is still answering (one event handled; this
  is the whole of what the app does while a still slide is up), and every five minutes a
  `health` line says how much of a processor and how much memory the app has used. A
  `STALLED` line is written when the main thread has not answered for 2 seconds (and
  again at 10, 30 and 120), and `recovered` with how long when it answers.
- **R15 [Own]** A crash writes its own last lines from the signal handler (SIGSEGV,
  SIGBUS, SIGILL, SIGFPE, SIGABRT): what stopped the app and a list of where it was,
  using only what is safe in a handler. Places in the app itself are numbers; a file of
  names made with each release (`simplepresenter_<version>_symbols.txt.xz`) turns them
  back into names.
- **R16 [Own]** The log is written to be handed to an AI model with the question. There
  is no support, and the words of the app never suggest there is. The settings' About
  section names this run's file and has a button that opens the folder.

### Settings

- **R17 [Own, decided by the maintainer]** What ProPresenter has a file for is kept in
  that file of the workspace. Only what is this app's alone, or this computer's alone,
  goes in the app's own settings: which workspace was open, window places and sizes,
  which display or card an output goes to on this computer, the video decoding choice,
  the network switches and ports, Simple View, the hold time of a key, and so on.
- **R18 [Own]** On Linux the settings are one file, `~/.config/SimplePresenter/
  SimplePresenter.conf`; data that is the app's own (copies of files as they were before
  an edit, imported Bibles, NDI's library if it was fetched) is under
  `~/.local/share/SimplePresenter/SimplePresenter/`; what can be thrown away (thumbnails,
  slide pictures) under `~/.cache/SimplePresenter/SimplePresenter/`.
- **R19 [Own]** Nobody tries anything on the real settings or a real workspace. A run for
  trying something is given temporary folders for settings, data and cache, a temporary
  Documents folder, and a copy of a workspace by `--workspace`. Every test, the self-test
  in the release method and the benchmark do this. A port must offer the same door (an
  environment variable or an argument that moves all three places), or its tests will
  one day write into somebody's set-up.

### The self-test

- **R20 [Own]** `--selftest <dir>` drives the real windows through a fixed run by timers
  and saves PNGs read back from the windows into `<dir>`, then quits. It changes nothing
  in the workspace and reads no settings. The run (`src/selftest.cpp`), with times in
  milliseconds from the start:
  - 1000: the first media file is shown and slide 1 goes live;
  - 2500: `operator-1`, `output-1-resting`; the transition is set to Ripple Wave over
    1.4 s and the show steps to the next slide;
  - 3300: `output-2-mid-transition`;
  - 4800: `output-3-settled`, `operator-2`, `stage`; the settings screen is opened;
  - 5050: `operator-3-settings`; settings closed, transition back to Cut, the slide layer
    cleared;
  - 5300: `output-4-slide-cleared`; the media layer cleared;
  - 5800: `output-5-all-cleared`;
  - 7000 onward, on precise timers: a trackpad swipe over the slide grid (a begin, ten
    steps of 20 pixels 16 ms apart, an end), with the grid's position printed before, at
    the lift, 160 ms after and 1 s after (momentum is still moving it after the lift);
    then the grid put at a fixed place and the side panel at its narrowest:
    `operator-4-narrow-panel`; the busiest playlist opened: `operator-5-playlist`; the
    editor up: `operator-6-editor`; an element picked: `operator-7-editor-picked`; its
    text being edited: `operator-8-editor-text`; editor down; Simple View on:
    `operator-9-simple-view`; quit.
- **R21 [Own]** How it is used: run before and after any change to what draws, on the
  same workspace copy, each with a fresh home (settings, data, cache), and compare the
  pictures. In a release the new build's pictures are compared with the last released
  package's, and the only difference allowed is the one the change was meant to make
  (often only the version number in the settings picture). With software drawing into
  memory (`QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software`) every run gives the same
  pictures, at the price of leaving out shadows, transitions and video; so that mode
  checks layout and text. Anything its log says that names a UI source file is a script
  error, and there must be none.

### The benchmark

- **R22 [Own]** `--benchmark <file>` makes a workspace of its own in a temporary folder,
  works through it as an operator would by the same functions a click calls
  (`qml/Benchmark.qml`), writes one line per measurement (`name<TAB>value<TAB>unit`) and
  quits. `benchmark/run.py` runs that five times, each in a home of its own, makes the
  video the video lines need with ffmpeg (1920x1080, 30 frames a second, H.264, 10 s of
  ffmpeg's moving test picture), and prints the median of each line beside the baseline.
- **R23 [Own]** The workspace it makes: presentations of fixed content called Words
  (large text, as most slides are), Shapes (one of each kind of shape the app draws, a
  gradient, pictures cut to shapes, feathered edges: the dearest slide to draw), Pictures
  (words over a picture the slide brings as its background), words with a scrolling
  ticker, and words over the video; and a stage layout whose one shape is a Screen
  Preview of the output.
- **R24 [Own]** What is timed is what an operator waits for, each on one clock that
  starts when the process starts. Section 8 lists all 141 lines. The headline ones: a
  click to the frame the slide is on the output in; the work done inside the click
  itself; frames a second through a transition and the longest wait for one; standing by
  (processor used and frames drawn with nothing happening: the second must be 0); and
  for a playing video, what became of every frame of it on its way to the screen.
- **R25 [Own]** A line is marked worse than the baseline only when it is worse by more
  than a fifth, by more than the runs differ among themselves, and by at least 2 units.
  More frames a second is better; of everything else, less is. A baseline means
  something only on the machine and screens it was recorded on.

### The tests

- **R26 [Own]** Rules are plain code with nothing of the windows in it, and have unit
  tests: 75 executables in `tests/unit`, each built from the part's sources alone, run by
  `ctest` in about a second. A part is unit-testable when it takes what it needs as
  values and returns what is to happen as values (the model is `src/showstate.h`: the
  rules change a small struct and return a list of what is then to be done outside).
- **R27 [Own]** A change to what a file holds has a test that reads a file ProPresenter
  might have written (with fields the app knows nothing of), makes the change, and looks
  at what else is still there, to the byte.
- **R28 [Own]** The scripted tests (101 scripts, some 4,500 checks, about half an hour)
  work the whole real app through a door that exists only in a test build. Section 3 has
  how. A test fails if any check fails, if the script threw, if the UI layer reported a
  script error, if the app had not quit by the test's time limit, **if the app's process
  did not end with status 0**, or if the program's own ending was run (R5).
- **R29 [Own, from a fault]** A test that a thing is shown looks at what is drawn (a
  pixel, a share of a region in a colour, a picture), and at what the operator sees of it
  in the operator window, not only at the property meant to bring it about. The story: a
  layer that a look had taken off a screen was still drawn in the operator's preview, and
  every test passed, because each looked at the property.
- **R30 [Own]** The source sweep (`tst_sourcesweep`): a unit test reads the UI files of
  everything drawn on an audience or stage screen, comments aside, and fails on any use
  of the toolkit's own animations. A rule that matters is held by a test that reads the
  source.
- **R31 [Own]** Nothing of a test run touches the real desktop, settings, workspaces,
  sound card or network beyond this computer.

## 2. ProPresenter's files it reads and writes

None of its own. The benchmark writes a workspace of ProPresenter's shape into a temporary
folder (`Benchmark::makeWorkspace`), and the test runner makes and checks files with
`protoc --encode` and `--decode` against `third_party/ProPresenter7-Proto/autogen-proto`
(text form in the runner, binary in the workspace copy). The table of which message
decodes which file is in `docs/agent-playbook.md`.

## 3. How the Linux app does it

**Files.**

- `src/main.cpp`: opens with a tour of the whole code (read it first); the roles; start-up
  order; the end of `main`.
- `src/sessionlog.{h,cpp}`: the log; the crash handler; the stall watch and health line;
  frame counting per window; reachable from the UI layer as `Log` (`note`, `problem`,
  `watch(window, name)`, `frames(window)`, `showFolder`).
- `src/selftest.{h,cpp}`: the fixed run of R20.
- `src/benchmark.{h,cpp}`: the benchmark's workspace, the clock (`sinceStart`), processor
  time and memory read from the system, the report; `VideoTiming` (what became of each
  video frame) and `MotionTiming` (how evenly something moves).
- `qml/Benchmark.qml`: the run itself, loaded into the operator window's own scope.
- `benchmark/run.py`, `benchmark/README.md`, `benchmark/baseline.txt`: the runner, what
  is timed, the kept figures.
- `src/testhook.{h,cpp}`: the door. Compiled in only with `-DSIMPLEPRESENTER_TEST_HOOK=ON`.
- `tests/ui/run.py`: the runner (4,800 lines: most of it is `prepare_<test>` and
  `after_<test>` functions that make files for a test and check files after it).
- `tests/ui/t/<name>.qml`: the scripts; `common.txt` (helpers pasted into each script
  where it says `//COMMON`); `lib.js` (finding an item in a tree).
- `tests/ui/audio/`: the private sound service's set-up (sinks of 2, 6 and 8 channels
  that play to nowhere).
- `tests/unit/`: the unit tests, `CMakeLists.txt` (one executable per test, naming
  exactly the sources it needs), `sessionlogstub.cpp` (a log that does nothing, so a rule
  that logs can be tested without the log), `data/` (three JSON files of cases shared
  with the maintainer's chord editors).
- `CMakeLists.txt`: one executable; ProPresenter's `.proto` files compiled into a static
  library (`proproto`); the UI files compiled ahead of time into the program as one
  module; shaders compiled at build time; the version from the project line, handed to
  the code as `APP_VERSION`; the test hook option.
- `packaging/`: the desktop file, AppStream metainfo (one release entry per version),
  icon, and a GNOME Shell extension; the `.deb` is made by CPack from a clean export of
  the commit.
- `docs/agent-playbook.md`, `docs/ai-help.md`, `docs/features/log.md`, `AGENTS.md`: how an
  AI model helps someone who uses the app, starting from the log.

**How a scripted test works.**

1. `run.py` copies the fixture workspace the test names into a folder made for the run,
   lets the test's `prepare` function add or rewrite files there, and writes fresh
   settings, data, cache and Documents folders.
2. Most tests need the windows really drawn by the graphics chip, with a pointer and a
   keyboard that behave as real ones do. They get a desktop of their own: a GNOME Shell
   with no screen (`gnome-shell --headless --virtual-monitor 1920x1080`), on a session
   bus of its own, with a private PipeWire, started for the run and stopped after. A few
   tests that can do without are drawn into memory.
3. The app is started with `--script <file> --frames <dir>`. After start-up the hook
   loads the script **inside the operator window's own scope**, so it calls the window's
   functions and reads its properties by name, and gives it one object, `testInput`.
4. A script is a list of steps; each does something and says how many milliseconds to
   wait before the next (300 if it does not say), so the app can draw in between.
   `check(what, ok, detail)` prints `  ok      ...` or `  FAILED  ...`. At the end it
   prints `ALL n CHECKS PASSED` or `m OF n CHECKS FAILED` and asks the app to quit.
5. `run.py` reads the app's output, drops lines that are known noise, counts the checks,
   looks for script errors, runs the test's `after` function (which decodes the files of
   the workspace copy and checks what was written and what was left alone), and looks at
   how the process ended.

**What `testInput` gives a script** (`TestInput` in `src/testhook.cpp`), by kind:

- input sent as real events: `mouse`, `mouseIn(window, ...)`, `wheel`, `key`, `keyDown`,
  `keyUp`, `shortcut`, `type`, `fileDrag` (files dragged in from outside), `setClipboard`,
  `hold(ms)` (blocks, as a hand holds a button before it drags), `focus`;
- looking at what is drawn: `windowPixel`, `pixel(ofStage, x, y)`, `pixelIn(window, ...)`,
  `greysIn`, `windowShare`/`outputShare` (the share of a region within a tolerance of a
  colour), `windowLighter`, `windowRed`, `red`, `lit`, `grab`, `grabIn`, `grabOutput`,
  `grabStage`, `snapshot`, `pointerShape`;
- looking at what was sent elsewhere: `ndiRed`, `deckLinkPixel`, `deckLinkHandedAt`,
  `deckLinkPass`, `deckLinkTrail`, `deckLinkShares`, `capturePixel`, `soundStreams`;
- timing: `now`, `sinceStart`, `cpu`, `watchMotion`/`motionSoFar`,
  `watchVideo`/`videoSoFar` (the benchmark's own instruments, so a test can assert "no
  video frame was held too long");
- files: `exists`, `readText`, `fileHash`, `zipEntries`, `zipText`;
- text rules reached directly: `fitScale`, `laidOutHeight`, `plain`, `runsOf`,
  `alignmentsOf`;
- being a network client: `httpSend`, `httpReceived`, `httpOpen`, `httpWrite`,
  `httpClose`, `remoteFrame`, `remoteMessages`, `pictureIn`;
- `say`, `quit`, `endSound`.

The hook also registers an exit handler that prints a FAILED line if the program's own
ending is ever run (R5), so every test guards that.

**Threads.** The log is written from any thread. The stall watch is a thread of its own.
The benchmark's video timing takes times on three threads (the player's, the app's, the
drawing thread's) under a lock: a few numbers a frame.

## 4. Why it is the way it is

**The log first.** The case the log exists for is the app stopping dead with nothing else
left behind, which a transition's shader can do on a graphics driver that does not agree
with it. Hence the line before the thing is tried, the line handed to the system at once,
and the crash handler. It has paid for itself: a computer that hung on a video change
(an old NVIDIA card on the nouveau driver, decoder firmware missing) was understood from
its log, and the decoding guard came of it.

**Ending the process without the program's own ending (found 2026-11-30, released
0.145).** A crash report appeared just after the app was closed on another computer; the
app's log ended "Closed normally". Qt Multimedia 6.10's PipeWire code crashes now and then
in the exit handlers: a stream still playing is taken apart under the realtime thread, and
a notice from the sound service is handled with statics already destroyed. First tried:
let go of the sound device at once as the app begins to quit. Not enough: one scripted
test's app in some three hundred still ended by SIGABRT a third of a second after closing.
So the exit handlers are not run at all. In a small program made to bring the fault about,
with the sound service kept busy: 2 of some 460 runs crashed when ended the ordinary way,
none of 3,100 ended by `_exit`. The scripted tests had never looked at how the app ended;
the system's crash list showed two tests' apps ending by a crash in runs that had passed.
Hence R28's rule on exit status. **The lesson that carries over is not PipeWire.** It is:
(a) make your own shut-down explicit and complete (let go of devices, wait for your
threads, close the log) so that nothing of yours depends on static destructors or exit
handlers; (b) have the tests look at how the process ended.

**Tests that passed while the thing was broken.** Three times:

- the look and the operator's preview (R29);
- the exit status (above);
- the runner's noise filter. `run.py` drops lines of the app's output that match a list
  of words libraries print. One of the words was "timecode" (FFmpeg prints it). When the
  timecode feature came, every check line with that word in it was dropped as noise, and
  failures with them. A filter over test output must never be able to match a check
  line: anchor it, or filter before the checks are mixed in.

**The fixtures can lead out of the test.** A playlist row says where its presentation is
twice: by path from the workspace and by the whole address on the computer it was made on.
A test that deletes or renames its copy sends the row to the real file. `prepare_library`
in `run.py` rewrites every address first. A port's tests must do the same with any
workspace copied from a real one.

**A drag made in one step is a click.** A press becomes a drag only after 12 pixels and
150 ms held (`src/dragstart.h`). Scripts must hold after the press (`testInput.hold(200)`).

**The benchmark's method grew stricter than `run.py`.** For every release the practice has
been: build the old release and the new one, run them **in turn** (old, new, old, new...)
for six rounds, and for each line look at the two medians, the two ranges, and in how many
rounds the new was slower. A line counts as moved when the ranges are apart or it leans
the same way in five or six rounds of six, **and does so again in a second set**. With 141
lines, about two will lean five of six in both of two sets by chance alone; so a lean is
compared with how many lines lean the other way, and with whether anything in the change
runs in that path. Other rules learned the hard way: never run the benchmark beside a
build or the tests; a self-test run beside processor load gives pictures that differ in
small boxes; figures are never compared across machines, or across a desktop with a real
screen and one without (a desktop with no screen has no refresh grid, so frame-quantised
lines differ).

**Frame-quantised lines.** "editor: ... a change to the screen" reads 16.5 to 16.6 ms on
a 60 Hz screen whatever the work costs, until the work passes a frame; then it reads 33.
A regression inside the frame is invisible there. Time the work itself before calling
such a line fine or broken. (An editor list whose rows were rebuilt at every step of a
drag cost 15 ms a step, found only that way; made 7.)

**Start-up costs found by the benchmark.**

- A colour dialog declared in the main window cost about 10 ms at every start though
  never shown. Dialogs are made when first opened.
- One text item in a font family not used elsewhere, present at start, cost 45 ms (the
  toolkit loading the face). Fonts for a font menu are behind a loader.
- Start-up to the windows being made is about 0.95 to 1.0 s on the reference laptop, and
  to the operator window standing still about 1.45 to 1.55 s.

**The test hook is the app's own, on purpose.** Driving the app from outside (an
accessibility tree, a UI automation driver) was never tried, because a script inside the
window's scope can call what a click calls, read what the window knows, and look at
pixels, with no layer between that can lag or lie. The cost is one compile option and the
discipline that the released build has none of it.

**Comments are part of the method.** Every file opens by saying what it is, how it works
and why; a guess about ProPresenter is said to be one where it is made; a comment that
has become untrue is a bug. This is why a fresh session can be handed the repository at
all. A port keeps it.

## 5. What is Qt's or Linux's and does not carry over

- The choice of X11 over Wayland; `QT_QPA_PLATFORM`, `QT_QUICK_BACKEND`.
- The crash handler's means (`sigaction`, `backtrace_symbols_fd`), the system's crash
  list (apport), cores.
- Reading processor time and memory from the system for `health` lines and the benchmark.
- The private desktop for tests (headless GNOME Shell, a private session bus, a private
  PipeWire). The **job** carries over: tests need real drawing, real input and a sound
  device that goes nowhere, with nothing of the person's touched.
- `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_CACHE_HOME` and `user-dirs.dirs` as the way to
  give a run a home of its own. The job carries over (R19).
- QML compiled ahead of time, and its traps (section 8 of the lessons below).
- The `.deb`, CPack, AppStream metainfo, the GNOME extension.
- `_exit` after the app has closed: the fault is Qt's. See section 4 for what does carry.

## 6. Building it again: Apple

**Start-up.** Open the log first, in `main.swift` or at the top of the app delegate's
`applicationWillFinishLaunching`, before any window or player. Keep `--workspace`,
`--selftest`, `--benchmark` and the test hook's arguments as launch arguments
(`ProcessInfo.processInfo.arguments`; an iPad app gets them from Xcode's scheme or
`xcrun devicectl ... launch` with arguments: to check). Helper roles: the MCP stdio role
is a command-line tool target on the Mac (it only talks HTTP to the running app); the
slide-picture worker and the encoder try-out become threads or an XPC service (no child
process on iPadOS; under the Mac sandbox a child inherits the sandbox, and XPC is the
supported road: to check whether either is needed at all, since VideoToolbox does not
abort a process the way a Linux driver did).

**The log.** A file of the app's own, written with `write(2)` on a file descriptor opened
with `O_APPEND` (one call a line, as here: known). Do not put it in the unified log only
(`os_log`): the person must be able to find one file and hand it over. Sandboxed, the file
is in the app's container; give the settings a button that reveals it in Finder
(`NSWorkspace.activateFileViewerSelecting`) and, on the iPad, expose the Logs folder in
the Files app (`UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace`) and offer a
share sheet. What it runs on: `ProcessInfo` (system version, memory, processor count),
`sysctlbyname("machdep.cpu.brand_string")` or `hw.model`, `NSScreen.screens` /
`UIScreen`, `MTLCreateSystemDefaultDevice().name`.
- Crash lines: a `sigaction` handler writing with `write` works on macOS and iOS (known);
  `backtrace_symbols_fd` exists on both. Uncaught Objective-C exceptions need
  `NSSetUncaughtExceptionHandler` too. Swift runtime traps arrive as SIGTRAP or SIGILL:
  add SIGTRAP. MetricKit (`MXCrashDiagnostic`) delivers a symbolicated-able report on the
  next launch: use it for the "the run before this crashed" line as well as a marker file.
  Keep the dSYM of each release in place of the symbols file.
- Stall watch: a background thread that posts a block to the main queue once a second and
  times the answer. Hangs are also reported by MetricKit (`MXHangDiagnostic`), later.
- Health line: `task_info` (`TASK_VM_INFO`, `phys_footprint`) for memory,
  `task_threads`/`thread_info` or `getrusage` for processor time (known).

**Settings.** `UserDefaults` for the app's own; Application Support for data; Caches for
what can be thrown away; all inside the container when sandboxed. The door of R19: a
launch argument naming a suite (`UserDefaults(suiteName:)`) and a root folder for data,
cache and workspaces, honoured everywhere those places are asked for. Write the one
function that answers "where is X" first, and let nothing else build such a path.
Workspace folders outside the container need security-scoped bookmarks (Part 01).

**Self-test.** A launch argument that drives the real scene and saves PNGs. Read frames
back from the Metal textures the screens are drawn into (`MTLTexture.getBytes` after a
blit, or render the same scene into an off-screen texture: known). There is no software
renderer that is byte-stable across machines as Qt's is; so compare with a tolerance, or
compare only between runs on the same machine before and after a change, which is what
the method needs. Hold the clocks still, exactly as here.

**Benchmark.** The same named lines, one clock from process start
(`ProcessInfo.systemUptime` against the process start time from `sysctl` `KERN_PROC`, or
simply a timestamp taken first thing in `main`: say which in the report). Click to the
frame on the output: take the time in the click's handler, and the presented time of the
first drawable that carries the change (`MTLDrawable.addPresentedHandler`, whose
`presentedTime` is the real time on the glass: known on iOS and macOS 10.15.4 and later).
That is better than anything the Linux app has, which can only see the swap. Frames
through a transition: count presented drawables. Standing by: `MTKView`/`CAMetalLayer`
must present nothing; count presents and assert 0. Use `os_signpost` intervals with the
same names as the report's lines, so that Instruments shows the same things the benchmark
prints. `XCTMetric`/`measure` blocks are for micro-timings of rules, not for this.

**Tests.** Swift Testing (or XCTest) for the rules: translate `tests/unit` test by test;
they are the specification. For the scripted kind, choose a hook of the app's own over
XCUITest: a test-only target or compile flag (`#if SP_TEST_HOOK`) that opens a local
socket or reads a script of steps, sends real `NSEvent`/`UIEvent`-level input where it
can (to check on the iPad, where synthesising touches from inside the app is private API;
there the hook calls the same functions a touch calls, and XCUITest covers a thin layer of
real touches), and answers questions about pixels from the screens' textures. XCUITest
alone cannot see the output's pixels, is slow, and sees only what accessibility exposes.
The sound device that goes nowhere: on the Mac an aggregate or a loopback driver is a
dependency; simpler is to let the mixer render off-line into a buffer in test builds
(`AVAudioEngine.enableManualRenderingMode`: known) and assert on that.

**On the iPad.** No command line for a person, so the self-test and the benchmark are
started from a hidden debug menu or a URL scheme in test builds, and write into the
Documents folder shown in Files. The system may end the app at any time in the
background: R6 already holds (nothing is saved only at quit). The log must be flushed
line by line as here; there is no "Closed normally" when the system kills the app, so the
next run's first line must tell "ended by the system in the background" (expected) from a
crash (use `MXAppExitMetric` or a marker written on `didEnterBackground`).

**The App Store.** The test hook, the self-test and the benchmark must not be in the
build that is submitted unless reachable only by a build flag; private API in the hook
would be a rejection.

## 7. Building it again: Windows

**Start-up.** `Main` (or `App.OnLaunched` in WinUI 3) opens the log first. Arguments from
`Environment.GetCommandLineArgs()`. An unpackaged WinUI 3 app can be started from a
console with arguments and can write to the console it was started from only with
`AttachConsole`: for the self-test and benchmark write to files and let the runner read
them. Helper roles are ordinary child processes (`Process.Start` of the same exe with an
argument), with `ProcessPriorityClass.Idle` for the picture worker. Ready-to-run or
Native AOT publishing shortens start-up (to check that WinUI 3 with the chosen libraries
publishes AOT; measure both from the first week).

**The log.** `FileStream` opened with `FileShare.ReadWrite`, append, no buffering beyond
one `Write` a line (`FileOptions.WriteThrough` is not wanted: the point is to hand the
line to the system, not to wait for the disk), a lock around the write. Place:
`Documents\SimplePresenter\Logs`. What it runs on: `Environment.OSVersion`,
`RuntimeInformation`, the DXGI adapter description of the device the outputs use
(name, driver version, dedicated memory), monitors from `DisplayArea` or DXGI outputs.
- Crash lines: `AppDomain.CurrentDomain.UnhandledException`,
  `TaskScheduler.UnobservedTaskException`, `Application.UnhandledException` (WinUI), each
  writing the exception and stack and then letting the process die. A native crash in a
  driver or in Direct3D does not reach those: add `SetUnhandledExceptionFilter` through
  P/Invoke writing a minidump (`MiniDumpWriteDump`) beside the log, or register for
  Windows Error Reporting local dumps (to check which is allowed unpackaged). Keep the
  PDBs of each release.
- "Device removed" (`DXGI_ERROR_DEVICE_REMOVED`) is this platform's version of "the
  driver took the app down": log the reason code and recover (Part 09).
- Stall watch: a thread that enqueues on the `DispatcherQueue` once a second and times
  the answer. Health: `Process.GetCurrentProcess()` (`TotalProcessorTime`,
  `WorkingSet64`, `PrivateMemorySize64`).

**Settings.** A JSON or INI file of the app's own under
`%APPDATA%\SimplePresenter` (roaming is not wanted: use `%LOCALAPPDATA%` for what is this
computer's alone, which most of it is), data under `%LOCALAPPDATA%\SimplePresenter\Data`,
cache under `%LOCALAPPDATA%\SimplePresenter\Cache`. Not the registry: a file can be moved
aside, copied into a test run and read by a person. The door of R19: an environment
variable or argument giving one root for all three and for Documents.

**Self-test.** Draw the screens into Direct3D 11 textures as always, copy to a staging
texture, `Map`, write a PNG (WIC or `BitmapEncoder`). The WARP software adapter
(`D3D_DRIVER_TYPE_WARP`) gives pictures that do not depend on the graphics chip and can
run on a machine with no display, which makes it the equal of the Linux software mode,
with shadows and transitions included (known that WARP exists and is deterministic for a
given version; to check that text from DirectWrite into those textures is too).

**Benchmark.** `Stopwatch` (`Stopwatch.GetTimestamp`) from first thing in `Main`. Click to
the frame on the output: the time in the click handler, then
`IDXGISwapChain::GetFrameStatistics` (`SyncQPCTime`, `PresentCount`) after the `Present`
that carried the change gives when it reached the screen (known for flip-model swap chains
in full screen or independent flip; to check the values under the desktop compositor).
Standing by: count `Present` calls and assert 0. Emit `EventSource` events with the same
names as the lines so that PerfView and Windows Performance Analyzer show the same
things. Watch the garbage collector in every click line: record `GC.CollectionCount(0..2)`
and `GC.GetTotalPauseDuration()` before and after each click and report them; a
generation-2 collection inside a click is this platform's version of the lesson in
section 8 (L3). `GCSettings.LatencyMode = SustainedLowLatency` while a show is live is
worth measuring.

**Tests.** xUnit (or MSTest) for the rules, translated test by test from `tests/unit`.
For the scripted kind, a hook of the app's own, compiled only into a test configuration:
a named pipe or local socket over which a runner sends steps; input injected at the
level of the window (`SendInput` needs the window in front and a real desktop; UI
Automation patterns skip the pointer; the surer road is the hook raising the same
pointer and key events on the XAML root that the system would, plus a small number of
true `SendInput` tests: to check what WinUI 3 allows). WinAppDriver is unmaintained and
sees only the automation tree; it cannot see the output's pixels. Pixels come from the
textures, as in the self-test. A sound device that goes nowhere: have the mixer render
into a buffer in test builds, as on Apple.

## 8. Tests that hold it, and what each port measures

**Unit tests.** `tests/README.md` has a table of all 75 with what each asserts; it is the
best single index of the app's rules and each part page takes its own from it. Of this
part's: `tst_sourcesweep` (R30). The log, the self-test and the benchmark have no unit
tests of their own.

**Scripted tests of this part.**

- `log`: a run's log has its opening lines and a line for each thing done, in the format
  of R8, and none of a slide's words.
- `smoke`: the app starts on a workspace, a slide goes live and is on the output (by
  pixels), the clears clear, and it quits.
- `statistics`: the statistics the settings show of frames and video while something
  plays (Part 07 has their meaning).
- `sound`: beside its own subject, that the sound service has one stream of the app's
  while the device is open and none half a second after the app let go (R5).
- every test: exit status 0, and the program's own ending not run (R28).

**The benchmark's lines (141 at version 0.145).** The committed `benchmark/baseline.txt`
is of 0.123 and has 118 of them; the 23 about pictures of slides came later. In the list,
"x3" means once each for Words, Shapes and Pictures. Figures in brackets are medians on
the reference laptop (two-core Core i5-7300U, built-in graphics, 1920x1080 at 60 Hz, in a
desktop with no real screen), from the baseline and from the 0.145 release runs. They are
there to say what "quick" has meant, not to be compared with another machine.

1. Start-up (4): to the windows being made [940 to 1010 ms]; to the operator window's
   first frame [1150 to 1255]; to the output window's first frame [1155 to 1257]; to the
   operator window standing still [1446 to 1540].
2. Opening a presentation (6): open x3, and open again x3: to its slides all being drawn
   [Words 78, Shapes 274 then 250, Pictures 78 to 82 ms].
3. Showing slides, output full screen (20): for Words, Shapes, Pictures, and again for
   Shapes and Pictures: to the output showing a slide, median [Words 19.7, Shapes 44 to
   51, Pictures 19 to 23 ms] and worst [41 to 49, 66 to 75, 35]; to the output standing
   still, median [Words 19.7, Shapes 78 to 89]; work in the click itself, median [Words
   5.1 to 6.0, Shapes 21.8 to 23.9, Pictures 4.3 to 4.7].
4. A Dissolve through the slides (9): x3: to its first frame, median [Words 11.5, Shapes
   43 to 51, Pictures 7.8 ms]; frames a second, median [59.5 to 61]; longest wait between
   frames, worst [22 to 28 ms].
5. The editor (5): opening, to standing still [135 to 150 ms]; corners made rounder,
   opacity turned down, made wider: a change to the screen [16.5 to 16.6 ms each: one
   frame]; closing, to standing still [273 to 280].
6. Standing by (2): processor used, of one core [0.8 %]; frames drawn a second, both
   windows [0.0].
7. Memory (2): held at the end; most held [423 to 431 MB].
8. A Screen Preview on the stage (10): show Words: the four lines of group 3 [10.9 to
   14.0 ms to the output; 5.2 to 6.2 in the click]; transition (Dissolve) through Words:
   the three lines of group 4; and the same three again with the operator window's
   preview showing the stage too.
9. Scrolling text (16): for "the stage's plain view" and for "a Screen Preview on the
   stage", eight lines each: frames the words moved unevenly in [0 to 4]; frames the
   words stood still in [0]; output frames a second [60]; video frames decoded a second
   [0]; stage frames a second [0, or 60 with the preview]; longest wait between frames of
   the output [18 to 23 ms]; processor used, of one core [17 to 31 %, 21 to 37 % with the
   preview]; longest the app was too busy to answer [1.3 to 3 ms].
10. Video playing, nothing done (24): for the plain view and for the Screen Preview,
    twelve lines each: video frames held on the screen too long [0]; video frames not
    shown [0]; frames of the output for anything but the video [0]; longest a video frame
    waited for the app's thread [0.4 to 0.6 ms]; longest sync of the output [0.0 to 0.1];
    longest from a video frame coming to its being on the screen [1.6 to 2.6]; output
    frames a second [30]; video frames decoded a second [30]; stage frames a second [0,
    or 30]; longest wait between frames of the output [35 to 36 ms]; processor used, of
    one core [8.5 to 10.9 %, 10.9 to 14.6 % with the preview]; longest the app was too
    busy to answer [1.3 to 2].
11. Slides changed over the video by a cut (10): from the click to the slide on the
    screen, median [21 to 23.5 ms] and longest [35]; held too long [0 to 1.5]; not shown
    [0]; frames for anything but the video [0]; longest wait for the app's thread [3.3 to
    5.2]; longest sync [1.7 to 2.6]; longest from a frame coming to the screen [7.5 to
    11]; work in the click itself, median [2.8 to 3.0]; longest the app was too busy to
    answer [3.9 to 6.2].
12. Pictures of slides being made for the API while the video plays (12): the twelve
    lines of group 10 [all video frames shown; 16 % of a core; longest wait between
    frames 40 ms].
13. Slides changed by a cut while pictures of slides are made (10): the ten lines of
    group 11 [click to screen 23 to 26.5 ms median].
14. Pictures of slides made a second (1) [8.2].
15. Slides changed over the video by a dissolve (10): the ten lines of group 11 [click
    to screen 21 to 25 ms median; frames for anything but the video 127 to 128, which is
    the dissolve's own frames].

Looking at one part: `SP_BENCHMARK_ONLY=video`, `SP_BENCHMARK_STAGE=plain|text`,
`SP_BENCHMARK_DISSOLVE=<seconds>`, `SP_BENCHMARK_SHADOWS=1`, `SP_BENCHMARK_VIDEO=<file>`,
`SP_BENCHMARK_VIDEO_TRACE=<folder>` (every time kept of every frame, with the clicks'
times, for reading one against the other), `SP_BENCHMARK_PICTURES=control`.

**What a port should build first.** In its first week: the log (R7 to R15); the "home of
its own" door (R19); a benchmark that prints group 1, the Words lines of group 3, and
group 6, with the same names; a self-test that saves one picture of the output. Then a
line is added with each thing built. A feature whose cost was never measured cannot be
said to be quick.

**Shared vectors worth having.** The benchmark's workspace itself (`makeWorkspace`):
written out once from the Linux app and committed, it gives all three apps the same Words,
Shapes and Pictures to time and the same slides to draw for the self-test. It is made of
fixed made-up content and nothing of anyone's.

## 9. The performance lessons, as principles

Each was learned by a measurement on the reference laptop. Stated so as to hold in any UI
kit; the Qt particulars are in brackets.

- **L1. Anything made per element is made thousands of times.** A slide has several
  elements; a presentation dozens of slides; each is drawn in the grid, the preview, the
  output and the stage. One more object, binding or layer in the thing that draws an
  element shows in "open ... to its slides all being drawn" and in the click. Make
  optional parts only when the element has them. [An item added to SlideElement for a
  rare feature must sit behind a Loader.] In SwiftUI: a view or a modifier in a cell body;
  in XAML: an element in a DataTemplate.
- **L2. Every extra hop of dynamic data in the click path costs.** One more pass of a
  slide's data through a loosely typed property cost 2 ms a click, twice (once in the
  preview, once for the API's list of documents). Hand the screens the data once, typed,
  and do not route it through a general-purpose observable on the way. In Swift: do not
  re-publish a large struct through several `@Published`/`@Observable` layers; in .NET:
  not through chains of `INotifyPropertyChanged` with boxing.
- **L3. The collector's slices land in clicks.** The slow mode of "show Words: work in
  the click itself" was the script engine's incremental garbage collection; raising its
  time limit was tried and rejected. What worked was allocating less per click: keep the
  maps that describe an element lean. On .NET this is generation-0 pressure and the
  occasional gen-2 pause; on Swift it is retain/release traffic and copy-on-write copies
  of big value types. Measure allocations per click.
- **L4. A thing made at start-up costs every start.** A dialog never shown: 10 ms. A text
  in a font not otherwise used: 45 ms. Make at first use.
- **L5. Something hidden that animates still draws.** A hidden item's running animation
  kept the window drawing frames; so did a scroll bar whose policy was switched by a
  binding. "standing by: frames drawn a second" must read 0, and is the line that
  catches this. On Apple a `CADisplayLink` left running or an `isPaused == false`
  `MTKView`; on Windows a `CompositionTarget.Rendering` handler left attached.
- **L6. Do not tie layout to visibility.** Binding a size to "is visible" laid the editor
  out twice and cost 110 ms on opening it. Visibility is an effect of the tree, not an
  input to it. [QML: `visible` reads the effective visibility.]
- **L7. A list is rebuilt only when what it shows changed, and a drag does not rebuild
  it.** Rows remade at each step of a drag: 15 ms a step; kept and updated: 7.
- **L8. What follows something moving is drawn with it, and seldom.** A transport drawn
  from the player's own position signal (20 a second) cost more than half as much again
  as playing a 4K video. Read the position when the preview beside it is about to draw.
- **L9. Text that changes fast is drawn a glyph at a time,** and on a screen playing a
  video in the video's frames, never in frames of its own.
- **L10. A transition costs only while it runs.** Going through the blend all the time
  kept the graphics chip twice as busy for the same picture.
- **L11. One clock per screen, that screen's refresh.** The toolkit's animations stepped
  by a timer of their own while two windows showed (62.5 steps a second against 60
  refreshes): moving words jumped double in one frame of twenty-five and a video frame
  was held a refresh too long. Part 06.
- **L12. A change over a video waits for the video's next frame, with its work done
  beforehand.** Painting a slide's words took 6 to 7 ms at 1080p in the frame that first
  showed them; they are painted ahead on other threads (the next slide, the one before,
  the first of each group; some 32 MB kept). Part 02 and Part 07.
- **L13. All views of one video take the same frame in one step on the main thread.**
  Taken on the player's thread, two halves of a combined screen showed different frames.
  Part 07 and Part 09.
- **L14. A layer that renders its subtree to a texture asks for frames of its own.** Use
  one shader on the thing itself where that will do. [One ShaderEffect, not a layer.]
- **L15. No file is read on the thread that draws,** and a picture is decoded at no more
  than the size it will be shown at. An 8000x4500 still does not hold up a transition.
- **L16. Small pictures leave out what cannot be seen.** Thumbnails have no shadows,
  which are the dear part.
- **L17. Readback is dear.** Reading frames back from the graphics chip (for NDI, a
  card, a capture) is the cost of those outputs; do it once per frame for all who need
  it. Still to do on Linux: asynchronous and YUV readback, drawing for cards off the main
  thread (the list of optimisations to revisit).
- **L18. Compiled-ahead UI code has its own traps.** [QML compiled ahead of time drops a
  bare read of a property, so a dependency made by "just mentioning" a property is lost;
  a component cannot contain itself; a Loader's height squashes its item unless bound to
  the item's implicit height; one Loader with two components needs each guarded; the
  topmost pointer area's cursor wins even during a drag.] The general form: when the UI
  kit does something silently, write the finding down where the next session will read
  it. Each port should keep its own list of these from its first day.

## 10. How a change and a release are made (for each port to adopt)

- One feature or one fix a commit, straight to the main branch, built and tested first.
  The commit message says what and why, what was measured (the numbers), what was tried
  and did not hold, and **what is not known or not tried**. Lines of the body no longer
  than 76 columns.
- Before a commit: the unit tests; the self-test's pictures against the last release's,
  differing only where meant; the scripted tests that touch the change, from a clean copy
  of what is being committed (not from the working folder, which may hold more).
- Before a release: the whole scripted suite; a package built from a clean export of the
  commit; the benchmark, new against old in turn, two sets if anything leans; the package
  downloaded back and compared with what was built.
- No version number is raised, nothing is committed, pushed or released, unless the
  maintainer asks.
- No new dependency without the maintainer agreeing first. Each port will need a list of
  its own (a protobuf library at the least): propose it, with licences, before using it.
- Words the person reads never promise help, never call the app a product, never suggest
  it is fit to be relied on. A feature of the app's own goes in the in-app guide.
- Say what was checked and what was not. "The tests pass" must not mean a part of them.

## 11. Open questions and guesses

- **GUESS (mine):** that the scripted test whose app ended by SIGABRT before 0.145 was
  the same Qt fault as the cores that were read. It was never looked at.
- 0.145's ending has not been tried on the computer the crash was seen on; nothing has
  been reported to Qt.
- The committed `benchmark/baseline.txt` is of 0.123. The release comparisons since have
  been old build against new, not against that file, and the script for it is not in the
  repository (it is a throwaway of the Linux session's): each port writes its own.
- The benchmark's workspace has not been written out as shared test data yet (section 8).
- To check on the machines: launch arguments for an iPad app outside Xcode; whether a
  test hook can raise true touch events on iPadOS without private API; the values of
  `GetFrameStatistics` under the Windows compositor; whether WinUI 3 publishes with
  Native AOT with the libraries chosen; whether WARP pictures with DirectWrite text are
  the same from run to run and machine to machine.
- Which crash reporting an unpackaged WinUI 3 app and a sandboxed Mac app may use beyond
  their own handlers is recalled, not tried.
