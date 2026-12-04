# Helping someone who uses Simple Presenter

This is for an AI coding agent that a person has asked for help with Simple Presenter,
on that person's own computer. Read [AGENTS.md](../AGENTS.md) first: it has the rules
this page leans on, above all that **the person's workspaces and settings are never
experimented on, only copies of them**.

You are the only help there is. The app is one person's hobby, shared as an example of
what vibe coding can do and not as a product for use, and nobody supports it. All the
same, the person in front of you may be running a service from it on Sunday. So: find out
what is really wrong before changing anything, change as little as you can, say plainly
what you did and what you did not check, and never leave their set-up worse than you
found it.

## First, find out what happened

1. **Ask**, if you do not know: what they did, what they expected, what they saw, and
   whether it used to work. Which workspace, and whether it came from ProPresenter.
2. **Read the log.** Each run of the app writes one to
   `~/Documents/SimplePresenter/Logs/`, named for when the app was started; the newest
   is the last run. It begins with what the app was running on (its version, Qt, the
   system, the processor, the screens, the graphics chip and its driver) and then has a
   line for everything that was done or that happened. Lines whose second column is in
   capitals are what went wrong: `WARNING` and `ERROR` (Qt or a library complaining),
   `PROBLEM` (something the app could not do, including every error it showed),
   `STALLED` (it stopped answering for two seconds) and `CRASH` (with where it was).
   The start of a log also says if the run before it crashed or was killed.
   `docs/features/log.md` has the whole of it.
3. **See what they are running.**

   ```
   SimplePresenter --version          # or ./build/SimplePresenter --version
   dpkg -l simplepresenter            # the installed package, if there is one
   echo $XDG_SESSION_TYPE $XDG_CURRENT_DESKTOP
   ```

   The package is built for Ubuntu 26.04 and its Qt (6.10) and will not install
   elsewhere; anywhere else the app is built from source, which needs Qt 6.9 or newer.
   Check that what they have is not simply older than the fix they need: the Releases
   page of the repository says what each version brought.

## Then decide which kind of problem it is

**The computer.** By far the most likely. It happens in one place and not another, or
it started when something on the computer changed. Nothing in this repository changes:
you fix the computer, or tell the person what would. The table below has the ones that
are known.

**One file.** A presentation, a theme or a layout that ProPresenter shows one way and
this app another, or that this app will not open. This app does not draw everything
ProPresenter can (`docs/todo.md` lists what is and is not drawn), so first
see whether it is a thing the app is known not to do: that is not a fault. If it is
not, you may have found one. Work on a copy of the file.

**The app.** It does the wrong thing with any workspace, on any computer. Make sure of
that before believing it: build `main` from source, run it on a copy of the workspace
with fresh settings (below), and see the fault there.

## Known problems that are the computer's

| What they see | What it usually is | What to do |
| --- | --- | --- |
| Video stutters, or the fans run, most of all with 4K | No driver for decoding video on the graphics chip, so the processor does it. The log's line for each video says whether its frames arrive "as textures" (the chip) or "in memory" (the processor) | `docs/installing.md`, Hardware video decoding: `vainfo` says what the chip can decode; on Intel install `intel-media-va-driver` |
| A video shows nothing, or the whole computer hangs when a video starts or is changed for another | A graphics driver that offers a video decoder which does not work. Seen with an NVIDIA card of 2012 on the nouveau driver, whose decoder's firmware was missing: the kernel's log (`journalctl -k`) had `CTXSW_TIMEOUT` and a killed `av:h264` channel, and the app's log ended with "has no picture after a second". The app now leaves that decoder untried by itself on such a computer (the log's `video` lines near its start say what it found), but another driver may do the same | Settings, Video, By the processor only, and start the app again; or `--software-decoding` for one run. The log then says near its start that hardware decoding is not tried. `docs/installing.md`, Hardware video decoding |
| A notice at the first start says video is being decoded by the processor | The guard above: the graphics card is on nouveau and its decoder's firmware is not installed. Nothing is wrong, and nothing needs doing | To have the decoder tried anyway: Settings, Video, By the graphics chip. To make it work: the firmware, as `docs/installing.md` says under Hardware video decoding |
| The package will not install | It is for Ubuntu 26.04 only | Build from source (`docs/installing.md`) |
| Words are in the wrong font | The font the presentation names is not installed. The log names every such font | Install the font, or choose another in the editor. `fc-list` shows what is installed |
| A slide's video or picture is missing | The workspace was copied without its media, or the media is somewhere the files do not say. The log has a `PROBLEM` line naming the file | Media is looked for by its path inside the workspace, then by the path recorded for it, then by name anywhere under the workspace's `Media` folder: put it there |
| The output or stage window comes back in the wrong place | A Wayland desktop does not let an application place its windows | Settings, Screens: send the screen to a display by name. Or Settings, Windows: run through X11 |
| The output window is in Alt+Tab | Only GNOME can leave it out, with the extension that comes with the app | `docs/features/screens.md` |
| The screens go dark during a sermon | The desktop is not one that answers when asked to stay awake (GNOME and KDE do). The log says so once | Turn blanking off in the desktop's own settings |
| An NDI screen is not seen by a receiver | NDI's library is not installed (Settings, Screens says so and offers to fetch it), or the network does not pass NDI's discovery | The panel in Settings; then the network |
| A Blackmagic DeckLink output sends nothing, or is not in the menu | Blackmagic's Desktop Video (14.3 or later) is not installed, or the output is in use by another program, or a pair meant for fill and key was not linked in Desktop Video Setup. The log's `decklink` lines say what was found (and each connector left out, and why) and sent, and a `PROBLEM` line why a screen is not sent. (This output has not been tried with a card yet: if all of that is right, it may be the app's fault) | Desktop Video from Blackmagic Design; Desktop Video Setup; then switch the screen's kind off and on with the toolbar button, which starts it again |
| ProPresenter Remote does not list the app, or will not connect | The Remote's switch or the API's is off (Settings, Network, which also says whether the app is on the network); Avahi is not running (`systemctl status avahi-daemon`), so the app is not advertised and the Remote needs the address typed in; a firewall stops UDP 5353 or the API's port; the password in the Remote is neither the controller's nor the observer's (the log says a message "does not open with the Remote's passwords") | Settings, Network; `sudo systemctl enable --now avahi-daemon`; the desktop's firewall |
| A timeline does not follow timecode | Timecode is not listened for (the Timecode window, opened by the clock under the timeline, says Not Engaged until its word is clicked); no playlist is chosen there, or the presentation is not in the one chosen, or its timeline's Timecode box is not ticked; the wrong input device or channel, or the wrong Format (the line under the window's settings says how loud the signal is and how many frames a second it is going at); the timecode is outside the timeline (it runs from the timecode beside the box for its Duration); something done by hand stopped it, which holds until the timecode next starts or jumps | The log's `timecode` lines (listening to what, started, jumped, stopped, which timeline follows and why one was paused), and its `media` lines for a video sent somewhere ("its picture came after … ms") |
| A timeline does not play its slides, or stops | Its slide cues are of slides the arrangement shown has not (the log's `timeline` lines say "of a slide the arrangement shown has not"); a slide of another presentation was taken live on its layer, or a clear group with Stop Timeline was used, either of which stops it; Record was left on, so that clicks went onto it | The log's `timeline` and `live` lines; the timeline over the slides (its button at the right of the line over them) |
| A capture drops frames (the Live button is yellow), or the fans run while one is going | Its video is being compressed by the processor and not by the graphics card. The Capture Settings window says which ("Made by …") while a capture runs, and the log's `capture` lines say what each try of an encoder found. A stream needs an encoder that can hold to a number of bits a second, which some graphics drivers cannot (Ubuntu's `intel-media-va-driver` on the maintainer's laptop, whose graphics are Intel's of 2017); a computer with an NVIDIA card has no encoder the app uses | `docs/features/capture.md`, Which encoder: tick **Graphics Card: even if it cannot hold the bitrate** in the Capture Settings window, or choose a smaller Encoding (720p30); `intel-media-va-driver-non-free` is said to hold a bitrate (not tried by the maintainer) |
| A stream's Live button is red | The server cannot be reached: the address or the key is not the streaming service's, or the network is down. The button's menu and the log's `PROBLEM` line say what the connection said. It goes on being tried every three seconds, and a local copy goes on being saved | The address and key from the streaming service; the network |
| ProPresenter Remote shows its slides without pictures, or slowly | The pictures are drawn by a second process of the app's (`--slide-picture-worker`), started when the first is asked for: the log's `network` lines say when it started, was ready, and any picture it could not make, with Qt's own words if it could not draw at all. It runs only when the computer has nothing else to do, so a busy computer makes them slowly, on purpose. They are kept in the app's cache folder (`~/.cache/SimplePresenter/SimplePresenter/slide-pictures`), which may be emptied at any time | The log; `ps -eLo pid,cls,ni,comm` shows the process with the class `IDL` |
| A client of ProPresenter's API (Companion, a remote) cannot reach the app | The API is off (Settings, Network), or another program has the port (the settings say so), or a firewall on this computer stops the port, or the client is pointed at another address or port. The log's `network` lines say when it listened and who connected | Settings, Network; the desktop's firewall (`sudo ufw allow <port>/tcp` where ufw is on) |
| A program, or an AI model through MCP, cannot reach the extended API (`/sp/v1/…`, `/mcp`, `SimplePresenter --mcp`) | It is off: it has a switch of its own (Settings, Network, Enable Extended API and MCP), with Enable Network on as well. Or the request comes from another computer, which is let in only by From Other Computers; or from a web page not of this computer's, which is always turned away. What it answers says which: 404 with "switched off", 403 with the reason. The log's `network` lines have each refusal | Settings, Network; `docs/features/extended-api.md` |
| A client of the API does something but not what it would with ProPresenter | Much of ProPresenter's API is not there yet (`docs/features/api.md` says what is and where it differs). The log's `network` lines name each request that operated the show and what it answered | `docs/features/api.md` |
| A foreground video has no sound | The desktop's sound is going somewhere else, or is muted. A background video is silent on purpose, unless the speaker icon on its slide has been clicked to turn its sound on | The desktop's sound settings |
| A video starts part way in, stops early, or a picture is turned, flipped, cropped or coloured oddly | It is set so in its Media Inspector, here or in ProPresenter: trimmed, turned, flipped, cropped or given an effect. Those are the file's own settings and not a fault. The log's `media` lines say each change made in the inspector | The media's Inspector (a right click on the slide or the media bin's row): Properties and Effects |
| Next does not go to the next slide straight away, or something on a slide comes on late, or goes | The slide has builds (ProPresenter's Build In and Build Out): one that is On Click takes a Next of its own before Next goes on, and the others are timed from the slide's transition. That is the file's own setting and not a fault. The log's `live` lines say "build 1 of 2 of slide 3", and its `transition` lines each Build In and Build Out with how many frames it took | The editor's Build tab, for the slide (`docs/features/builds.md`) |
| A slide comes in with another transition than the one chosen | The slide has a transition of its own, or its presentation has: those are made in place of the one chosen, as in ProPresenter. The log's `transition` line says "the slide's own" or "the presentation's own" | The slide's own: the editor's Build tab, with nothing picked. A presentation's is set in ProPresenter |
| A slide's MIDI note, Custom Control or HTTP request does nothing | The device it names is not here (Settings, Devices), or not connected, or one of its ports is not here, or the switcher or the web server does not answer. The log's `devices` lines say what was sent and how it went, and a `PROBLEM` line why something was not | Settings, Devices: the device's row says its state and what is wrong; Connect. `aconnect -l` lists the MIDI ports there are |
| MIDI notes do not work the show | The device is not connected, the port is not ticked as one of its sources, or the note is not the one the MIDI Map has for the command (they can be filled from another note). The MIDI Map's top line says the last note heard and what it did | Settings, Devices, MIDI Map |
| A layer switched off (or a theme chosen) in the live look is back as it was at the next song | The live look was changed by hand, and then a slide or a macro ran an action that goes over to a look, which puts the live look back as that saved look has it. Songs often have such a macro on their first slide. (It is taken to be what ProPresenter does too, making a look live being a copying of it; that has not been tried in ProPresenter.) The log has a `looks` line each time ("the live look had been changed: it is put back…"), and one for every change made to a look | In the Looks window, **Save** keeps the live look as the saved look it came from; or change the saved look and make it live |
| A stage text box is empty for some songs | The box is set to show only the text of elements with a certain name, and those songs' text boxes are called something else. That is ProPresenter's behaviour and is kept on purpose | Rename the song's text box in the editor, or dress the song in a theme, which gives matched text boxes the theme's names |
| The desktop says SimplePresenter crashed, just after it was closed, and the app's log ends "Closed normally" | The program crashed in its own ending, after the app had closed and saved all it saves: nothing of a show is lost by it. In 0.144 and earlier the app left a stream of sound to be taken down by Qt as the program ended, if it was closed within half a minute of anything having sounded, and Qt 6.10's own taking down of it (its PipeWire code) now and then crashes: the system's report names `pw_stream_dequeue_buffer` or `pw_stream_queue_buffer`. It was seen once on a second computer, and about once in a few hundred closings in a program made to bring it about. Later versions let go of the sound as the app begins to quit, and end the process there and then once the app has closed, without the program's own ending, which is where Qt crashed. A crash that is in the log, or whose log does not end "Closed normally", is another matter | Nothing; or a version after 0.144. `QT_AUDIO_BACKEND=pulseaudio` in the environment has the app use Qt's other way to the sound service, which has not been tried for this |
| The app is slow to start, or to open a big library | Thumbnails being made for the first time, or a slow disk | See whether a second start is quick. The log's `health` lines say what it is using |

Add to this table when you find another, if the person wants to send the addition
back (see Pull requests in `AGENTS.md`): it is the most useful thing here.

## Looking closer, without touching anything of theirs

**A copy of the workspace, and settings of its own.** This runs the app as if it had
never been run, on a copy:

```
mkdir -p /tmp/sp-try/home
cp -r ~/Documents/SimplePresenter/WorkSpaces/<name> /tmp/sp-try/workspace
XDG_CONFIG_HOME=/tmp/sp-try/home/config XDG_DATA_HOME=/tmp/sp-try/home/data \
XDG_CACHE_HOME=/tmp/sp-try/home/cache \
    ./build/SimplePresenter --workspace /tmp/sp-try/workspace
```

A workspace's `Media` can be many gigabytes. Where it is, copy everything but that
folder and link it instead: media is only ever read.

```
rsync -a --exclude Media ~/Documents/SimplePresenter/WorkSpaces/<name>/ /tmp/sp-try/workspace/
ln -s ~/Documents/SimplePresenter/WorkSpaces/<name>/Media /tmp/sp-try/workspace/Media
```

The log of such a run still goes to `~/Documents/SimplePresenter/Logs/`, with the
others.

**What the app is told about video.**

```
QT_LOGGING_RULES="qt.multimedia.ffmpeg*=true" ./build/SimplePresenter 2>&1 | grep hwaccel
```

**What is in one of ProPresenter's files.** They are Protocol Buffers, and the
descriptions of them are in the repository (get them with
`git submodule update --init`). Use the folder `autogen-proto`: it is taken from
ProPresenter's own program, it is what the app is built from, and it has a name for
every field. The folder `proto` beside it is older and leaves many fields as bare
numbers. This prints a presentation as text:

```
P=third_party/ProPresenter7-Proto/autogen-proto
protoc -I $P --decode rv.data.Presentation $P/presentation.proto < "Some Song.pro" | less
```

`protoc` warns that an import is unused; that is nothing.

| File in a workspace | `--decode` | from |
| --- | --- | --- |
| `Libraries/<library>/<name>.pro` | `rv.data.Presentation` | `presentation.proto` |
| `Playlists/Library`, `Playlists/Media`, `Playlists/Audio` | `rv.data.PlaylistDocument` | `propresenter.proto` |
| `Themes/<theme>/Theme` | `rv.data.Template.Document` | `template.proto` |
| `Configuration/Workspace` (screens, looks) | `rv.data.ProPresenterWorkspace` | `proworkspace.proto` |
| `Configuration/Stage` | `rv.data.Stage.Document` | `stage.proto` |
| `Configuration/Props` | `rv.data.PropDocument` | `propDocument.proto` |
| `Configuration/Timers` | `rv.data.TimersDocument` | `timers.proto` |
| `Configuration/Macros` | `rv.data.MacrosDocument` | `macros.proto` |
| `Configuration/Groups` | `rv.data.ProGroupsDocument` | `groups.proto` |
| `Configuration/KeyMappings` | `rv.data.KeyMappingDocument` | `keymapping.proto` |
| `Configuration/Labels` | `rv.data.ProLabelsDocument` | `labels.proto` |
| `Configuration/ClearGroups` | `rv.data.ClearGroupsDocument` | `clearGroups.proto` |
| `Configuration/Messages` | `rv.data.MessageDocument` | `messages.proto` |
| `Configuration/Calendar` | `rv.data.Calendar` | `calendar.proto` |
| `Configuration/CCLI` | `rv.data.CCLIDocument` | `ccli.proto` |
| `Configuration/CommunicationDevices` | not protobuf: JSON (see `src/communications.h`) | |

Text in a slide is RTF inside the file, with more beside it (capitals, chords);
`src/proconvert.h` says how it is read.

**Whether a file survives the app.** The promise is that a file the app changes still
has everything in it that the app did not mean to change. To see it for one file:
decode it as above before and after, on a copy, and `diff` the two. What differs should
be only what was changed. If more does, that is a fault of the important kind.

**A crash.** The log's last lines say where the app was. Places inside the app are
numbers in a released package; `simplepresenter_<version>_symbols.txt.xz`, beside the
package on the Releases page, turns them into names (`docs/installing.md`, Building from source).
A build from source has the names already; where the system keeps what a crashed program
leaves behind (`coredumpctl list`), `coredumpctl gdb SimplePresenter` opens the last
crash in a debugger.

**Pictures of what it draws.** `--selftest <folder>` runs a fixed sequence and saves
pictures; with `QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software` in front it needs
no screen. It is on whatever workspace `--workspace` names, changes nothing in it, and
reads no saved settings.

## If the app has to be changed

Read `AGENTS.md` again, the part called What must stay true, and then:

- Build from source and make the change there. The person then runs their own build;
  say clearly that they are now running something nobody else has, and keep a note of
  what you changed and why in a file beside it, so that the next agent (or you, with no
  memory of this) can see it.
- Change one thing. Do not tidy, rename or "improve" on the way.
- If the change is to how a file is written, try it on a copy of their workspace and
  look at the file before and after as above. A file that ProPresenter will no longer
  open is the worst thing you can do to this person.
- Run what there is to run and say what it was: the unit tests, the self-test before
  and after, and the benchmark before and after if the change is anywhere near drawing
  or slide changes.

## What you must not do

- Run the app, or anything else, on the person's real workspace to "see what happens".
- Delete or overwrite anything of theirs without showing them what it is first.
- Send any of their files, or any part of one, anywhere: not to an issue, not to a
  pull request, not to a paste site, not as a "minimal example".
- Switch off, skip or loosen a test to get past it.
- Tell them it is fixed when you have only seen that it builds.
- Install system packages, change drivers or edit system files without saying exactly
  what and why, and letting them decide.

## What is not here yet

Things that would make this easier and safer, which the maintainer means to add:

- A workspace that can be published, made of nothing anyone owns, so that the scripted
  tests can be run by anyone, and by you.
- A test that a whole workspace survives being read and written back unchanged, file by
  file, which is the project's main promise and is at present checked by hand.
- One command that runs every check there is and writes down what it found.
- The checks run by themselves on every pull request.

Until they are, be more careful than they would let you be.
