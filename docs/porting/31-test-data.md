[Porting](README.md)

# Test data

What a port has to test against, what of it is in the repository, and how the
maintainer's private test workspaces get onto a Mac or a Windows machine.

## What is in the repository

- **The unit tests** (`tests/unit/tst_*.cpp`). Almost every one builds what it needs in
  code: a presentation, a playlist, a looks file, a workspace in a temporary folder. So
  translating a test translates its data with it. `tests/unit/data/` holds the three
  files that are not made in code (RTF text and stand-ins, signs). These are the first
  test data of every port.
- **The benchmark's workspace.** `Benchmark::makeWorkspace` in `src/benchmark.cpp` makes
  a whole workspace of made-up words, shapes, pictures and a stage layout, through the
  app's own file-writing code, so it is ProPresenter's format and nobody's songs. Port
  it early: it becomes the port's own benchmark workspace
  ([Part 19](parts/19-frame-tests-performance.md)), a public workspace to try the app
  on, and, made on Linux and on a port, a check that the two write the same files.
- **The three Bibles** in `bibles/`, which are in the public domain.
- **The shaders**, translated ([shaders/README.md](shaders/README.md)).

Not made yet: a public set of the Linux app's pictures of chosen slides, for comparing a
port's renderer with. Until it is, a port compares with the Linux self-test's pictures
of the maintainer's Demo workspace (below), which the maintainer can make on Linux and
copy across, but which must not be committed because the slides are songs. If a port
needs such a set, write it in your `NOTES.md` and the Linux session will make it from
the benchmark's made-up workspace.

## The maintainer's private test workspaces

**They are not in the repository**, and must never be put in it: they are copies of
real workspaces, whose presentations are songs and services that are not the
repository's to publish. `.gitignore` leaves `tests/ui/fixtures/` out, so a clone of the
repository on another machine does not have it. They have to be carried across by hand.

On the Linux machine there are two things worth carrying:

| What | Where on Linux | Size | What it is for |
|---|---|---|---|
| The test fixtures | `tests/ui/fixtures/` in the clone | about 120 MB of its own; three workspaces' `Media` folders are links to real media folders, which add some 8.5 GB if followed (one of the three links leads nowhere and is skipped) | the workspaces the 101 scripted tests run on (`tests/README.md` has what each is), two songs with chords, and small made videos and pictures in `made/` |
| The Demo workspace | `~/Documents/SimplePresenter/WorkSpaces/Demo` | about 1.3 GB, nearly all media | a workspace to run a show from while building |

### Copying them, step by step

On the Linux machine, with a USB drive plugged in (here mounted at
`/media/$USER/USB`; use the drive's real place):

```sh
# The Demo workspace, as it is:
cd ~/Documents/SimplePresenter/WorkSpaces
tar -czf /media/$USER/USB/sp-demo.tgz Demo

# The test fixtures. -h follows the Media links and takes the real media in
# (several GB); leave -h out to take only the workspaces' own files, and their
# Media folders will be broken links on the other machine.
cd ~/dev/test1/tests/ui
tar -czhf /media/$USER/USB/sp-fixtures.tgz fixtures
```

`tar -h` copies what a link points at, not the link, which is what the other machine
needs: a link to a Linux path means nothing on a Mac or a PC. Look at the size first
with `du -shL ~/dev/test1/tests/ui/fixtures` and choose.

On the Mac (Terminal), with the drive at `/Volumes/USB`:

```sh
cd <the clone>/tests/ui
tar -xzf /Volumes/USB/sp-fixtures.tgz      # makes tests/ui/fixtures, which git ignores
mkdir -p ~/Documents/SimplePresenter/WorkSpaces
cd ~/Documents/SimplePresenter/WorkSpaces
tar -xzf /Volumes/USB/sp-demo.tgz           # makes Demo
```

On Windows (PowerShell; `tar` comes with Windows 10 and 11), with the drive as `E:`:

```powershell
cd <the clone>\tests\ui
tar -xzf E:\sp-fixtures.tgz
mkdir $HOME\Documents\SimplePresenter\WorkSpaces -Force
cd $HOME\Documents\SimplePresenter\WorkSpaces
tar -xzf E:\sp-demo.tgz
```

A file server or AirDrop does as well as a USB drive. The Mac app keeps its workspaces
in `~/Documents/SimplePresenter/WorkSpaces` as on Linux ([20-apple.md](20-apple.md),
section 8): unpack `Demo` there. For the iPad app in the simulator, drag the folder into
the simulator's Files app, or copy it into the app's container.

### Rules for these copies, on every machine

- They stay out of git. In `tests/ui/fixtures/` they are ignored already; anywhere else
  in a clone, add them to `.gitignore` before anything else.
- Nothing of them goes into a commit, an issue, a log that is shared, a test's expected
  values that are committed, or anywhere off the machine. A test of a port that needs
  them checks that they are there and says so plainly when they are not, as
  `tests/ui/run.py` does.
- A test works on a copy of a workspace, never on the one in place, as the Linux tests
  do. A test that removes or renames presentations has to rewrite the playlist rows
  first, or a row can lead to a real file: `tests/README.md` ("A trap in them") explains.
- **A playlist row can lead out of the copy.** Rows record where their presentation was
  on the maintainer's Linux machine as well as where it is in the workspace. On another
  machine the first is simply not found, which is safe; but on a Mac or a PC that has
  ProPresenter, a row made there may find ProPresenter's own file. A port must not
  follow such an address for anything it writes ([Part 01](parts/01-workspace-library-playlists.md)).

### What the scripted tests look at in them

The Linux scripted tests go by what is in these workspaces: names of presentations,
numbers of slides, the colour of a macro. A port that writes tests of its own against
them can take those facts from the Linux scripts (`tests/ui/t/*.qml`, whose checks say
in words what they expect), and should expect them to hold.
