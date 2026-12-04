# Part 12: The timeline and timecode

A presentation can carry ProPresenter's timeline: a run of cues (slides, media, audio,
actions) each at a time in seconds, which Play runs by a clock so that a song played to a
track changes its own slides. The operator sees it as a strip under the line over the
slides: a ruler, four tracks, a playhead, and Rewind / Play / Record / Loop. A timeline
can also follow timecode: linear timecode (LTC) arriving as sound on one channel of an
input says where the playhead is, and a video on the timeline is sent to wherever the
timecode goes. Nearly all of this part is plain arithmetic with unit tests; only the
sound input, the timers and the video player are bound to a platform.

## 1. What it does: the rules

### The timeline in the file

- **R1 [Pro]** (seen in one file written by ProPresenter 22 on a Mac, given by the
  maintainer 2026-11-14; and the proto). `Presentation.timeline` holds `duration`
  (seconds, double; 300 where nobody changed it), `loop`, `timecode_enable`,
  `timecode_offset` (double), and two lists of cues: `cues` (field 1) and `cues_v2`
  (field 11). A cue has `trigger_time` (seconds from the start; **left out when 0**), a
  `name`, and either `cue_id` (a slide, by the UUID of its `Cue`) or `action` (an
  `rv.data.Action`).
- **R2 [Pro, by the maintainer's reading]** The seen file had its cues in `cues_v2` and
  none in `cues`. Reading: old versions write `cues`, new ones `cues_v2` and still read
  `cues`. So read `cues_v2` wherever it has anything, else `cues`:
  `cuesOf = (cues_v2.size > 0 || cues.size == 0) ? cues_v2 : cues`
  (`src/timeline.cpp`, `cuesOf`).
- **R3 [GUESS, the app's, unconfirmed]** Every change is made in `cues_v2`. A timeline
  with only the old list has it copied into `cues_v2` at its first change here and the
  old list is left as it was (`changedCues`). One exception: when the last cue is taken
  off, `cues` is cleared too, or the old list would be read again (`remove`).
- **R4 [Pro, seen]** A slide cue is named `"Cue N"`, N from 1, counted through
  `cue_groups` in stored order and each group's `cue_identifiers` in order (Master
  order, whichever arrangement is shown). A slide listed twice counts once, at its
  first place. **[Own]** Slides in no group follow, in the order of `presentation.cues`
  (`slidesOf`).
- **R5 [Pro, seen for audio]** A piece of audio is an action cue (`ACTION_TYPE_MEDIA`
  with an audio element), named by its file name with its extension, its length in
  `action.duration`. **[Own]** Media (picture, video) and macros go on the same way: the
  action that plays or runs them. Length of a cue = `action.duration` if > 0, else the
  media element's `transport.end_point` (audio or video), else 0. When the app adds an
  action with no duration and the media says an end point, it sets `duration` to it
  (`addAction`). **[GUESS]** how media and actions are named.
- **R6 [Pro, seen]** Cues are stored in the order they were put on, not by time. New
  cues are appended.
- **R7 [Own]** A cue has no id: it is addressed by its place in the list it was read
  from (`place`), so every change is "the cue at place n".
- **R8 [Own]** The track of a cue: an action whose described kind is `audio` or `media`
  goes on that track, any other action on `action`; a cue with no action is a `slide`
  cue, even when its slide is not there (then it triggers nothing and is still drawn).
- **R9 [Own]** Changes (`src/timeline.cpp`), each touching only the timeline:
  `move` clamps to >= 0, clears `trigger_time` at 0, and is no change when the time is
  equal; `setDuration` is at least 1 second (the field in the panel allows 1 to
  36,000); `setTimecode` clamps the start to 0..86,400; a presentation with no timeline
  message gets one with `duration = 300` when first changed, but is not given one by
  being told the defaults (`setLoop(false)`, `setTimecode(false, 0)`). New
  presentations made by the app are written with `timeline.duration = 300`, as
  ProPresenter gives every presentation.

### What plays when (plain rules, `src/timeline.*`)

- **R10 [Own]** `passed(cues, from, to)`: the cues with `from < time <= to`, by time,
  ties in file order (stable sort). **[GUESS]** that ties run in the order put on.
- **R11 [GUESS, listed in docs/features/timeline.md]** `entering(cues, at)`: what
  starting at `at` does. The slide cue in force (the last with `time <= at`; of two at
  one time the later in the file) with offset 0; every audio or media cue with
  `time == at`, or `time < at < time + length`, with offset `at - time`; every action
  cue with `time == at`. Actions before the playhead are not run. Order as R10.
- **R12 [Own]** `nextTime(cues, after)`: the least time strictly greater than `after`,
  or -1.
- **R13 [GUESS]** `slidePlace(ids, slideId, after)`: with the arrangement's slide ids
  in shown order and the show at place `after` (-1 for none), the first place after
  `after` holding that slide, else the first anywhere, else -1. This takes a song's
  repeated chorus in order.

### The player (`src/timelineplayer.*`)

- **R14 [Pro: two timelines; its API and clear groups name both]** There are two
  players: one for the presentation on the slide and media layers, one for the
  presentation the announcements show. A presentation's player is chosen by its
  destination. Each holds one presentation's timeline at a time, identified by file
  path + playlist row key + playlist id.
- **R15 [Own]** Time is `base + steady clock since start`, capped at the duration.
  Nothing runs between cues: one single-shot precise timer is set for the next cue time
  after `doneTo`, or for the end if there is none before it:
  `ms = ceil((at - position) * 1000)`, at least 0.
- **R16 [Own]** When the timer fires: `to = min(now, end)`; the cues
  `passed(doneTo, to)` are told due in turn, then `doneTo = to`. Audio or media told
  late gets `offset = now - time`, but an offset under 0.05 s is given as 0. If a
  handler of `cueDue` stops, seeks or reloads the player (a run counter changes),
  telling stops there.
- **R17 [GUESS]** Play: nothing if already playing or nothing is loaded; from the end
  it starts from 0; then `enter(base)` (R11, each told with `entered = true`), then
  the timer.
- **R18 [Own]** At the end: with `loop` on and not following timecode, `base = 0` and
  `enter(0)` again; otherwise it stops at the end.
- **R19 [GUESS: that Pause stops the music]** Pause: stop following, halt, emit
  `paused`. The window then stops the music the timeline started, by the ids of its
  audio cues, only if that is still the music playing (`Show.stopMusicOf`); a video
  plays on. `stop()` (from a clear group or another presentation taking the layer)
  halts without `paused`: nothing it started is stopped.
- **R20 [Own]** Seek while stopped moves `base`. Seek while playing = halt, `paused`,
  `base = at`, `play()`: so what is in force at the new place is entered. Rewind is
  seek(0).
- **R21 [Own]** `load` of the same presentation (read again after a write) keeps
  playing where it is: `doneTo = min(doneTo, position)`, timer set again; a cue moved
  to a time already passed is not done. `load` of another stops, goes to 0, turns
  Record off and drops what was recorded (the window writes it first, R24).
- **R22 [GUESS]** `wentLive(key, playlistId)`: a slide of another presentation taken
  live on this player's layer by anything but the player stops it. Opening or viewing
  another presentation does not.
- **R23 [Own]** The playhead is told to the UI 10 times a second, and only while
  playing and `watched` (the panel is open on this timeline); at once on a move by hand.
- **R24 [Pro: Record puts what is clicked at the playhead, playing or not]**
  **[Own: the buffering]** While Record is on, a slide clicked, a media or audio bin
  row played by hand, or a macro run is recorded at `round(position * 1000) / 1000`.
  Recorded cues are kept in the player, shown paler (`recorded: true`, `place: -1`,
  not movable, not played), and written all at once when Record goes off, or before
  the player is given another presentation. A slide is recorded only on the timeline
  of its own presentation; anything else on whichever player is recording.

### What a cue does (`qml/Main.qml`, "The timeline"; `show::State::runTimelineAction`)

- **R25 [Own]** The player only says when. A slide cue goes live exactly as a click
  would, at `slidePlace` in the arrangement shown; if `entered` and that slide is the
  one live already and the layer is not cleared, nothing is done. A slide the
  arrangement has not triggers nothing and is logged.
- **R26 [Own]** An action cue is run as a macro's actions are. With `offset > 0` the
  audio or media is started `startAt = offset` seconds in. With `entered` and the
  action a video that is already the one on the media layer (same path, same look
  settings), it is not started again: the effect `MediaSeek(offset)` sends the playing
  video there (R44). A picture or another video starts as ever.
- **R27 [Pro: Stop Timeline in clear groups; Own: the rest]** What stops a timeline
  besides Pause and its end: a clear group with Stop Timeline ticked for
  "presentation" or "announcements"; clear-all (both); opening another workspace;
  R22. ProPresenter's own Clear All group stops both.

- **R27a [Pro: the API's routes; GUESS: the two meanings noted]** From outside:
  ProPresenter's API has `.../timeline` (whether it is running and where the playhead
  is) and `.../timeline/{operation}` (play, pause, rewind) for
  `presentation/active`, `presentation/focused`, `presentation/{uuid}`,
  `playlist/focused/{index}`, `playlist/{playlist_id}/{index}`, the same under the
  playlist routes that name the active ones, and `announcement/active`
  (`src/httpapi.cpp`, Part 16); `has_timeline` is taken to mean a timeline with
  something on it. MIDI's Start, Stop and Rewind Timeline work the timeline of the
  presentation open, Stop being a pause (Part 17). The extended API's
  `PATCH presentation/{presentation}/timeline` changes length, loop, `timecode`,
  `timecode_start` and the cues. ProPresenter's own API has nothing of timecode.

### The panel and its drags (`qml/TimelinePanel.qml`, `qml/TimelineCueBlock.qml`)

- **R28 [Pro, from one screenshot]** Layout: a ruler; tracks for slides (40 px high),
  media, audio, actions (24 px each); the playhead a white line; under them Rewind,
  Play/Pause, Record (red dot), Loop at the left; Timecode box, start timecode,
  Duration and a spread slider at the right. Slides are blocks from their time to the
  next slide cue's (or the end) in the group's colour, the group's name on the first of
  a run; media purple (`#8a6bb3`, the empty track `#3a3140`), audio green (`#96cc9e`),
  actions grey with a cog. **[Own]** the time read-out, "following timecode", the
  clock button that opens the Timecode window, the spread of 4 to 80 px per second
  (starts at 18), blocks of unknown length drawn 10 s long, action blocks 90 px wide.
- **R29 [Own]** A press on the ruler or an empty place puts the playhead there and
  dragging drags it; a click on a cue puts the playhead at its time; a cue dragged
  along its track is written on release only if it ended somewhere else. The right
  button on a cue: Move Playhead Here, Delete. The right button on an empty track: add
  an action (the same menu as a slide's), a row of the media or audio bin, or a slide.
  **[GUESS]** all of these menus.
- **R30 [Pro, the maintainer: slides are dragged up onto the timeline; Own: the rest]**
  A slide is carried from the grid only while the timeline is open. Media bin rows,
  audio bin rows and macros are dragged on too. Whatever track it is let go over, a
  thing lands on its own track at that time (**[GUESS]**). While carried, its track is
  outlined; over the timeline a landing line, a pale block and the time are drawn; held
  within 40 px of either end of the view, the view scrolls at up to 800 px/s, by the
  frame clock. Other actions (clear, timer, prop) are not taken by drag.
- **R31 [Own, asked for by the maintainer 2026-11-14]** The drag guard, shared by every
  drag of the operator window but the editors' handles (`src/dragstart.h`): a press
  becomes a drag only when the pointer is **12 px** (straight line) from the press
  **and** the button has been down **150 ms**, on a steady clock. A release past both
  with no move since still counts as the drag and drops at once. A cue on the timeline
  counts only the distance along the track.
- **R32 [Own]** While playing, when the playhead passes within 30 px of the right edge
  of the view (or left of it), the view pages on so the playhead is 30 px in. It does
  not jump when the player merely re-reports the same position after a reload.

### Timecode: the arithmetic (`src/timecode.*`)

- **R33 [Pro, the proto]** Formats and their numbers: 24 = 0, 25 = 1, 29.97 = 2,
  30 = 3. `count` (labels per second): 24, 25, 30, 30. `rate` (real frames per second):
  24, 25, 30000/1001, 30. An unknown number is taken as 30.
- **R34 [Pro: written `01:02:03;04`; GUESS: the unit]** A timeline's start
  (`timecode_offset`) is kept as "face seconds": the timecode read as a clock,
  `h*3600 + m*60 + s + frames/count`. `labelAt` goes back with
  `floor(clamp(sec, 0, 86400 - 1/count) * count + 1e-6)` frames. Text is always
  `HH:MM:SS;FF`.
- **R35 [Own]** What may be typed for one (`typed`): only digits and `: ; .`; with
  marks, up to four parts of up to two digits; with colons only and fewer than four
  parts the last part is seconds (`1:00:00` is an hour, `2:30` is 150 s); with `;` or
  `.` the last part is frames (`3;12`); with no marks, pairs of digits from the right,
  at most 8 (`01000000` is an hour, `10000` a minute). Out of range (hours > 23,
  minutes or seconds > 59, frames >= count) or anything else is -1.
- **R36 [standard SMPTE drop-frame]** `frameNumber(label, format, drop)`:
  `(h*3600 + m*60 + s) * count + f`, and at 29.97 with drop,
  `minus 2 * (M - M/10)` with `M = h*60 + m`. `labelOf` is the inverse:
  `tens = n / 17982; within = n % 17982;
  n += 18*tens + (within > 1 ? 2*((within - 2) / 1798) : 0)`. The drop flag means
  nothing at other formats. `realSeconds = frameNumber / rate`.
- **R37 [Own]** `SampleClock`: when sample `index` was heard is
  `zero + index / sampleRate`, where `zero` is the least value of
  `arrivalTime - totalSamples / rate` seen in the current stretch of about one second
  and the one before (a piece is never early, so the least-late piece is nearest
  right; two windows let it follow lost sound within a couple of seconds).
- **R38 [GUESS: second-frame confirm, 3.5 frames of silence]** `Chase`, fed each
  decoded frame with the time it ended:
  - running, and the frame number is within 0.5 of
    `due = m_frame + (at - m_began)/period - 1`: it follows. The next frame begins at
    `byClock = m_began + (number + 1 - m_frame) * period`, corrected by a tenth of the
    error: `m_began = byClock + (at - byClock) * 0.1`.
  - otherwise it is out of place: believed only if the frame before it was also out
    of place, was number - 1, and ended one period earlier (within half a period).
    Then it is `Started` (was stopped) or `Jumped` (was running), and
    `m_frame = number + 1, m_began = at`. A single odd frame is kept and nothing
    happens.
  - `heard(at)`: sound has been heard up to `at`; with no believed frame for more
    than 3.5 periods it is `Stopped`, at the frame after the last read. A kept odd
    frame is forgotten after the same time.
  - where it is at `now`: `m_frame + clamp((now - m_began)/period, 0, 4.5)` frames;
    stopped, `m_frame`. A change of format resets it.
- **R39 [GUESS: 29.97 by real rate; later start wins]** `under(rows, frames, format,
  drop)`: of a playlist's rows whose timelines follow timecode, each with `start`
  (face seconds) and `duration`, the one with
  `0 <= (frames - frameNumber(labelAt(start))) / rate < duration`; of several, the one
  with the later start; `position` is that quotient, in real seconds.

### Reading LTC out of sound (`src/ltc.*`)

- **R40 [SMPTE 12M]** A frame is 80 bits of biphase mark: the level changes at the
  start of every bit and again mid-bit for a one. Polarity means nothing. Bits, least
  first: frame units 0-3, frame tens 8-9, drop flag 10, second units 16-19, second
  tens 24-26, minute units 32-35, minute tens 40-42, hour units 48-51, hour tens
  56-57; bits 64-79 are the sync word `0011 1111 1111 1101` (as a 16-bit number with
  the newest bit lowest, `0x3FFD`). A frame is known when its sync word ends; it names
  the frame that began 80 bits earlier.
- **R41 [Own]** The decoder, per sample (`Decoder::feed`):
  - two envelopes follow the sound out at once and come back at
    `apart / (rate * 0.02)` per sample; `swing = high - low`.
  - loud when `swing >= 0.04` (0.028 to stay loud). Coming up out of silence is taken
    as the start of a bit, at `sampleIndex - 0.5`.
  - a crossing is counted when the sample passes `middle -/+ swing * 0.12`
    (hysteresis), its position interpolated between the two samples.
  - a stretch between crossings shorter than `0.25 * bit` or longer than `1.6 * bit`
    resets (and past `4 * bit` the bit length goes back to its start value); shorter
    than `0.75 * bit` is half of a one; else a zero. A zero after a lone half resets.
  - the bit length starts at `rate / 2160` (between 24 fps and 30 fps bits) and is
    learnt: `bit += (2*stretch - bit) * 0.06` on a one,
    `bit += (stretch - bit) * 0.12` on a zero. So the rate need not be told and a
    source a twelfth fast or slow is read.
  - a second half of a one overdue by `0.75 * bit` with no crossing means the signal
    stopped: the one is taken as made (ending at `crossed + bit/2`), so the last frame
    of a run is read.
  - the last 80 bits are kept in a ring; when 80 good bits end in the sync word the
    digits are read. Digits that are no time (a units digit > 9, frames > 29, seconds
    or minutes > 59, hours > 23) are dropped, but where the frame ended is kept.
  - each frame says `end` (sample position, fractional) and `samples` (its length, 0
    when the frame before was not heard). Backwards timecode reads as nothing.

### Listening and following (`src/timecodeinput.*`, `qml/Main.qml` "The timecode")

- **R42 [Pro: the four settings, the three status words, a playlist chosen; GUESS:
  everything about the window's look]** Settings: input device, channel (from 0),
  format, offset (seconds added to the incoming timecode, -86,400..86,400), engaged or
  "Not Engaged", and the playlist. Status is "Not Engaged", "Stopped" or "Playing".
  It starts Not Engaged: no device is opened and devices are not even listed until
  the window asks. **[Own]** a "Made here (to try it)" source first in the device
  list: timecode generated by the computer's clock, with Play, Stop and Go to; its
  frames enter `Chase` the same way a device's do. **[Own]** a signal line: level
  (`swing / 2`) and the measured frame rate (smoothed 5% per frame; named 24, 25,
  29.97 or 30 within 0.1, 0.1, 0.012, 0.012).
- **R43 [GUESS, each]** While engaged with a playlist chosen, each of its
  presentations whose timeline has Timecode ticked is the timecode's:
  - on `started` or `jumped`: find the row the timecode is `under`; let go of any
    following player that does not hold it; load it into its player if needed (the
    file is read then); `player.follow(position)`.
  - `follow(seconds)`: not playing -> play from there (R11 applies). Playing and more
    than **0.05 s** out -> seek there. Within 0.05 s -> `base += out`, the timer set
    again, nothing done twice (a cue inside the correction forward fires at once; one
    inside a correction backward does not fire again).
  - twice a second while running (`kept`): follow again, and look at the timeline's
    video (R46).
  - `stopped`: the timeline pauses (music stops), and its video is held on its frame.
  - `left` (not engaged, or settings changed), or the timecode moves into another
    timeline or none: the timeline pauses as by hand; its video plays on.
  - a timeline stopped by hand, a clear or another presentation's slide while
    following is left alone until the timecode next starts or jumps
    (`timecodeDropped`).
  - the operator's view is never switched to the presentation the timecode is in.
  - while following, a timeline does not loop.
- **R44 [Own]** The timecode as text and the status can be shown in a text box (linked
  text kinds `timecode` and `timecodeStatus`); the text is recomputed only while
  something asks for it: 30 times a second while running, 4 while not.
- **R45 [Pro: a speaker button held to hear the signal]** The monitor plays the chosen
  channel to both sides of the default output at 0.3 gain.

### A video kept to the timeline (`src/mediachase.*`)

- **R46 [GUESS throughout: only how ProPresenter looks is known]**
  - `send(ms)`: if the video is within 1.5 frames of there, leave it (play it if
    paused). If paused and up to 400 ms ahead of there, keep it held and play when the
    timeline reaches it. Otherwise seek there and play.
  - after a seek, wait for the first frame from the new place (a frame with
    `pts >= target - 1.5 frames`, under 3 s past it, and not the frame already
    showing); give up after 4 s and log it.
  - 250 ms after that picture, measure `out = videoPlace - timelinePlace`. More than
    1.5 frames behind: seek again to where the timeline now is plus what it was behind
    by (at most twice). More than 1.5 frames ahead: pause for `out` ms. Log the wait
    and the result.
  - what it was behind by is remembered and added at the next jump
    (`ahead = clamp(ahead - out*0.7, 0, 1500)`); with Qt's player this stays 0.
  - `keep(ms)`, twice a second: if playing and between 2 frames and 1,000 ms out, seek
    there, not more often than every 5 s. More than a second out is something else (a
    loop, the operator's own transport) and is left.
  - `hold()`: pause where it is.
  - Where the video is, is measured from frames as they are delivered (pts and a
    steady-clock stamp taken on the delivering thread), never from the player's
    reported position.

## 2. ProPresenter's files it reads and writes

Only the presentation's own `.pro` file (message `rv.data.Presentation`):

| Field | Read | Written |
| --- | --- | --- |
| `timeline.duration` | yes; <= 0 read as 300 | `setDuration`, and 300 when a timeline is first made |
| `timeline.loop` | yes | `setLoop` |
| `timeline.timecode_enable`, `timeline.timecode_offset` | yes | `setTimecode` |
| `timeline.cues` (1) | only when `cues_v2` is empty | never added to; cleared only when the last cue is removed |
| `timeline.cues_v2` (11) | yes | all adds, moves, removals |
| cue `trigger_time`, `name`, `cue_id.string`, `action` | yes | on add; `trigger_time` on move (cleared at 0) |
| `cue_groups[].group.name/.color`, `cue_groups[].cue_identifiers`, `cues[].uuid` | for names and colours | no |
| `action.duration`, `action.media.element.audio/video.transport.end_point` | for lengths | `action.duration` set on add when missing |

Every write goes through `ProDocument::changeTimeline`: the whole file parsed, the
timeline changed in place, the whole written back (Part 01). The unit tests put unknown
fields in the presentation and check they survive each change. The maintainer's real
file was read and written back byte for byte with a throwaway check (not in the repo).

Not in any file: `TimecodeSettings` exists in the proto (formats, `device_identifier`,
`channel`, `offset`, `playlist_identifier`, `is_active`) but no file holding it has been
seen, and it names a device of another computer. So the app keeps these in its own
settings: `timecode/device`, `timecode/channel`, `timecode/format`, `timecode/offset`,
`timecode/engaged`, and `timecode/playlists` (a map from workspace folder to playlist
id). The Timecode window's size is under `timecodeWindow/`.

Clear groups' Stop Timeline is in the clear-groups file (Part 04).

Traps: the example bundle's zip central directory was wrong and had to be read by
walking local headers (zip64 extras); a cue is not always at its sorted place; time 0 is
absent, not 0.

## 3. How the Linux app does it

| File | Holds |
| --- | --- |
| `src/timeline.h/.cpp` | The rules R1-R13 on the protobuf message and on plain lists. No UI. |
| `src/timelineplayer.h/.cpp` | `TimelinePlayer` (R14-R24): a QObject with two timers, on the main thread. |
| `src/timecode.h/.cpp` | Formats, labels, drop-frame, `SampleClock`, `Chase`, `under` (R33-R39). No UI, no device. |
| `src/ltc.h/.cpp` | The LTC decoder (R40-R41). Plain C++, no Qt but `qint64`. |
| `src/timecodeinput.h/.cpp` | The `Timecode` singleton: device list, QAudioSource, settings, the made-here source, text by revision, level, monitor. |
| `src/mediachase.h/.cpp` | `MediaChase` (R46): one per playing video, made the first time it is needed. |
| `src/dragstart.h/.cpp` | The drag guard (R31). |
| `qml/TimelinePanel.qml` | The strip: ruler, tracks, playhead, drop area, controls. Behind a Loader until first opened. |
| `qml/TimelineCueBlock.qml` | One cue's block and its drag. |
| `qml/TimecodeWindow.qml` | The Timecode window, loaded by file name the first time it is opened. |
| `qml/Main.qml` | "The timeline" (the two players, play/pause/seek/record, `timelineCueDue`, `afterTimelineChange`), "The timecode" (`followTimecode`), the drops (`timelineCarried`, `timelineTakes`, `dropOnTimeline`), the menus. |
| `src/prodocument.cpp` | `addTimelineCues`, `moveTimelineCue`, `removeTimelineCue`, `setTimelineDuration/Loop/Timecode`, `timelineTimecode`. |
| `src/catalog.cpp` | Passes those on; `timecodeRows(playlist)` reads each presentation of a playlist for `{key, file, arrangement, name, follows, start, duration}`. |
| `src/showstate.cpp` | `runTimelineAction`, `stopMusicOf`, `Effect::NoTimeline`, `Effect::MediaSeek`. |
| `qml/MediaContent.qml`, `Output.qml`, `OutputScene.qml` | `chase/hold/keep` handed down to the scene that leads the video. |

Flow of a play: Play -> `Main.playTimelineOf` loads the player if it holds another row
and calls `play()` -> `cueDue(cue, offset, entered)` -> `Main.timelineCueDue` ->
`goLiveIn(...)` for a slide, `Show.runTimelineAction(...)` for an action -> the show
state returns effects as for any hand. Flow of timecode: sound device ->
`Timecode::read` (channel picked out, converted to float) -> `ltc::Decoder::feed` ->
`SampleClock::at(frame.end)` -> `Chase::frame` / `Chase::heard` -> `moved("started" |
"jumped" | "stopped" | "kept" | "left")` -> `Main.followTimecode` ->
`TimelinePlayer::follow` -> `cueDue` as above; a video already playing gets
`Show.mediaSought(seconds)` -> `MediaContent.chase` -> `MediaChase::send`.

Threads: everything is on the main (GUI) thread, including the decoder (a few
comparisons per sample; tens of microseconds per piece of sound). The one exception is
MediaChase's note of each video frame, taken on the thread that delivers frames with
atomics only. The file is read on the main thread at three moments, none of them
per-frame: a change written, the Timecode playlist chosen or changed (`timecodeRows`
reads every presentation of it, 400 ms after the last change), and the timecode entering
a timeline whose presentation the player has not got.

What crosses to QML: the timeline as one map (R7's shape: `duration`, `loop`,
`timecode`, `timecodeOffset`, `oldList`, `cues[]`, `slides{}`), the position as a
number, and signals.

## 4. Why it is the way it is

- **2026-11-14, 0.139.** Timeline built from ProPresenter's blog and help, one
  screenshot and one file. The same day the maintainer said slides are dragged up onto
  the timeline in ProPresenter and asked for "a light protection against accidental
  drag and drop" that is not "too hard" on a trackpad: R31. It was then put on every
  drag of the operator window at their word; the editors' handles were left out on
  purpose. Media, audio and macros dragged on were asked for the same day (macros
  released in 0.140).
- **One timer to the next cue, not a tick.** A cue fires within a millisecond or two
  however long the gap, and the app does nothing in between. The timeline's clock is
  its own; audio it starts runs by the audio clock, which a song's length does not set
  apart audibly.
- **The playhead at 10 Hz.** A line moving a few pixels a second needs no more, and the
  operator window is not redrawn 60 times a second for it. Kept as a deliberate limit.
- **Recording buffered.** The file is not read and written at every slide of a song
  being recorded over its track.
- **Fault: the view jumped back to the playhead after every write**, because a reload
  re-emits the position. Fixed by following only a real move (R32).
- **Fault: a drag offered where its item last was.** A drag made active is offered at
  once at the item's old place; a drop target that refused it there never took it
  again. Fix: move the carried item to the pointer before activating, and decide
  acceptance by the drag's source object, not by state derived from "a drag is
  active". A native drag session has its own shape of this: decide acceptance from the
  payload.
- **2026-11-19, 0.142.** Timecode. The maintainer had seen ProPresenter keep a video
  on a timeline to jumping timecode without a visible dropped frame, and asked for "a
  good go - but no need to re-wire the engine".
- **Measured on the 2017 laptop, hardware decoding, ten jumps per video**, picture
  after the asking: 1080p with a keyframe every 250 frames 13-312 ms; 1080p keyframe
  every 30 frames 9-27 ms; 4K keyframe every 250 frames 14-933 ms; a real 4K
  background at 20 Mbit/s with a keyframe every 25 frames 16-52 ms. The old picture
  stays meanwhile; never black. Qt 6.10's player counts time from the asking and
  hurries through the late frames: a plain seek to the target was in step within 3 ms,
  250 ms after the picture, in all forty jumps.
- **Dead end, do not repeat:** sending the video ahead of the target by the expected
  wait. With a player that makes its own wait up, it ended 65-160 ms ahead. The lead
  is now learnt from what was measured after settling, and is zero for Qt's player.
  **A port must measure its own player before choosing**: AVPlayer and Media
  Foundation may behave the other way.
- **Reaction to a jump in the timecode: about 0.1 s** (two frames to believe it, plus
  the sound system's 20-43 ms pieces). The timeline is put where the timecode is at
  that moment, so the tenth is not carried on.
- **Trap: a small capture buffer halved the sound.** Asking Qt's audio source for a
  20-30 ms buffer on PipeWire's PulseAudio stand-in delivered half the samples in
  pieces as large as ever; not one frame decoded. Leave the system's default buffer and
  read as soon as anything comes. General lesson: assert that samples delivered per
  second match the sample rate before debugging a decoder.
- **Trap: the test runner's noise filter** dropped any output line containing
  "timecode" or "Duration", check lines included, so failing checks were uncounted and
  unseen. The runner now always keeps check lines. A port's test harness should never
  filter by words that a feature's name can contain.
- **Trap: the player's reported position is coarse** (2-3 frames). Measure from frames.
- **Cost checked at release:** click, transition, video and scrolling lines level;
  start-up +10 ms on 1,212 in 5 of 6 rounds with overlapping ranges; memory +3 MB at
  first, +0.5 MB at the package. Loading the Timecode window by name at first opening
  measured the same as naming it, and was kept anyway.
- **The monitor sink is reset, not stopped, when let go** (0.145): Qt's sink, stopped,
  is released only after more events on its thread. Qt-specific; the general lesson is
  to release audio devices explicitly before the process ends.

## 5. What is Qt's or Linux's and does not carry over

- `QVariantMap` / `QVariantList` as the shape of a timeline and a cue: use real types.
- `QTimer` with `Qt::PreciseTimer` for the next cue; `QElapsedTimer` as the steady
  clock. Jobs to fill: a one-shot timer good to about a millisecond, and a monotonic
  clock.
- `QAudioSource` in pull mode on the main thread, `QMediaDevices` for the device list
  and its changes, `QAudioSink` for the monitor. PipeWire delivered pieces of 20-43 ms
  with no timestamp, which is the only reason `SampleClock` exists.
- `QMediaPlayer::setPosition` and `QVideoSink::videoFrameChanged` with
  `QVideoFrame::startTime`: the seek and the per-frame stamp MediaChase rests on.
- `QSettings` for the timecode settings.
- QML's `Drag` / `DropArea` and their activation quirk; `Loader.setSource` by file
  name for a window never opened; the QML singleton pattern (`Timecode`, `DragStart`).
- The test desktop's private PipeWire with a "Test source" node that `pw-cat` plays a
  wav into, linked by hand with `pw-link`.

## 6. Building it again: Apple

- **Rules**: `timeline`, `timecode`, `ltc`, `Chase`, `SampleClock`, `dragstart` and the
  player's logic are plain arithmetic: translate to Swift in the shared core with
  their tests first. Use `Double` throughout and keep the constants exactly. Give the
  player an injected clock and scheduler so its tests need no real time (the Linux
  tests use the real clock with fractions of a second).
- **Timer**: `DispatchSourceTimer` on the main queue with `leeway: .nanoseconds(0)`
  and `.strict` (known), or schedule against `ContinuousClock`. Clock:
  `ContinuousClock` or `mach_continuous_time` (known).
- **Sound input, macOS**: `AVAudioEngine.inputNode.installTap` gives float buffers with
  an `AVAudioTime` whose `hostTime` says when the first sample was captured (known).
  With that, feed `Chase` the frame's end as `hostTime + (frame.end - bufferStart) /
  rate`, and `SampleClock` is not needed (keep it for a path that has no stamps). To
  choose a device other than the system default, set
  `kAudioOutputUnitProperty_CurrentDevice` on the input node's audio unit, or use an
  AUHAL input unit directly (to check which is steadier across device changes). List
  devices and their channel counts through Core Audio's HAL
  (`kAudioHardwarePropertyDevices`, stream configuration on the input scope) and
  listen for changes with a property listener. Do the decoding on the tap's thread or
  a serial queue and hop to the main actor only for `started/jumped/stopped/kept`.
- **Sandbox / App Store**: entitlement `com.apple.security.device.audio-input` and
  `NSMicrophoneUsageDescription`; the first engage will prompt. Stay Not Engaged by
  default so nobody is prompted who never uses timecode (this matches R42).
- **Monitor**: an `AVAudioPlayerNode` or the engine's main mixer at 0.3 volume.
- **Video chase**: `AVPlayer.seek(to:toleranceBefore:.zero,toleranceAfter:.zero)` is
  frame-exact but waits for the decode (known); `AVPlayerItemVideoOutput` gives each
  frame's item time to measure with. AVPlayer can be slaved to a host-time clock with
  `setRate(_:time:atHostTime:)` after `automaticallyWaitsToMinimizeStalling = false`
  (to check on the machine): that may replace most of MediaChase, since the player
  would then make the wait up itself. Measure the same four kinds of file before
  deciding; keep the log line per jump.
- **Settings**: `UserDefaults`, device kept by its Core Audio UID.
- **Panel**: an AppKit view drawn with layers (a few dozen blocks, a ruler capped at
  1,500 small marks); the playhead a layer moved 10 times a second. Drag in from the
  grid and bins with the app's own in-window drag (as the Linux app carries a proxy),
  or `NSDraggingSource` with private pasteboard types; apply R31 before a drag session
  begins.

### On the iPad

First form: **play a timeline that is already in the file, and nothing else.** That
needs only the rules, the player, Play / Pause / Rewind, the API routes (the Remote
app and Companion use them) and Stop Timeline in clear groups. Show the playhead as a
thin read-only strip or just a time. Leave out: the editing panel, drags onto it,
Record, timecode (LTC in, the Timecode window, the video chase). A presentation's
`timecode_enable` and `timecode_offset` must still survive every write untouched,
which they do if writes follow Part 01. If timecode is wanted later: `AVAudioSession`
decides the input (a USB audio interface works; the app picks among
`availableInputs` and a channel through the input node's format), the category must
allow recording, and the same usage string applies.

## 7. Building it again: Windows

- **Rules**: the same translation to C# in a UI-free library with xUnit tests.
- **Timer**: `System.Threading.Timer` and `DispatcherQueueTimer` are only good to
  about 15 ms. Use a high-resolution waitable timer
  (`CreateWaitableTimerEx` with `CREATE_WAITABLE_TIMER_HIGH_RESOLUTION`, Windows 10
  1803 and later) on a small thread that posts to the UI dispatcher, or check for due
  cues from the output's render tick while a timeline plays (to check which is
  cheaper). Clock: `Stopwatch.GetTimestamp()`.
- **Sound input**: WASAPI shared-mode capture, event driven.
  `IAudioCaptureClient::GetBuffer` returns the QPC time of the first frame of each
  packet (`pu64QPCPosition`), so as on Apple the frame's end can be stamped from the
  device and `SampleClock` kept only as a fallback. Devices and their coming and going:
  `IMMDeviceEnumerator` and `IMMNotificationClient`. Through NAudio (`WasapiCapture`)
  or CsWin32; either is a dependency for the maintainer to agree. Ask for the device's
  mix format and pick the channel out as the Linux code does; do not ask for a small
  buffer.
- **Monitor**: a WASAPI render client on the default device at 0.3.
- **Video chase**: `IMFMediaEngine::SetCurrentTime` (or `MediaPlayer.PlaybackSession.
  Position`) and the presentation time each frame-server frame carries, to measure
  with. Whether the engine makes the decode wait up after a seek is not known: measure
  it with the four files before choosing between "seek and leave" and "seek ahead".
- **Settings**: the app's own settings store; device by its endpoint id.
- **Panel**: a Win2D or XAML canvas; drag with pointer capture inside the window and
  R31 applied first.

## 8. Tests that hold it

Unit tests (all port nearly line for line; none needs a device):

- `tests/unit/tst_timeline.cpp`: reads the new list; names slides by place in the
  groups (six slides in three groups, one group unnamed, one uncoloured); reads the old
  list where the new has nothing; a piece with no duration is as long as its media
  says; `passed` by time then place; starting part way (R11); `nextTime`; a slide taken
  at its next place (R13); adding a slide after the rest; an old list changed in the
  new; move and remove; adding an action; length and loop; whether it follows timecode.
  Changes are made on a presentation carrying fields the app does not know, and those
  are checked afterwards.
- `tests/unit/tst_timelineplayer.cpp` (real clock, short timelines): cues at their
  times and a stop at the end; going round with Loop; starting where the playhead is;
  stopping when another presentation takes the layer; following its presentation read
  again; recording at the playhead; position told only while watched; following from
  where it is told; put right without doing anything again; a cue passed by being put
  right is done; let go; no loop while following.
- `tests/unit/tst_timecode.cpp`: the formats and their numbers; face seconds both ways
  for every frame of a minute at each format (01:00:00;12 at 30 is 3600.4, at 24 is
  3600.5; 86399.99 at 25 is 23:59:59;24); what is typed (nine accepted forms, nine
  refused); frame numbers (01:00:00;12 at 30 is 108,012; drop-frame 00:00:59;29 is
  1,799 and 00:01:00;02 is 1,800; ten minutes 17,982; an hour 107,892; an hour of
  drop-frame within 0.004 s of 3,600 s, of non-drop 3,603.6 s); `SampleClock` with
  random lateness and a 0.1 s stall, and with a quarter second lost; start at the
  second frame; one odd frame passed over; a jump at its second frame; stop after 3.5
  frames (not at 3.0, yes at 3.6); six late frames at once; a source 0.1% fast never
  a quarter frame out over 3,000 frames; the drop flag kept; sound -> decoder ->
  clock -> chase end to end (Started at 108,002, Jumped at 216,002, Stopped at
  216,003); `under` with overlapping rows and at 29.97.
- `tests/unit/tst_ltc.cpp` with `tests/unit/ltcmaker.h` (makes LTC as samples, with
  transitions placed to a fraction of a sample): 40 frames read with each end within
  one sample of `1600 * (i+1)`; nine rate rows (24/25/29.97/30 at 32, 44.1, 48, 96
  kHz; 30 read at 32.5 and 24 at 22) with the measured rate within 0.05%; inverted,
  quiet (0.03), offset (0.4) and hissy (+-0.04) signals; any piece size (1, 7, 480,
  1024, 4801) equal to the whole; a jump read through; silence between runs; silence,
  noise, a tone and a mix of tones read as nothing; bad digits dropped; backwards
  reads nothing; the swing.
- `tests/unit/tst_dragstart.cpp`: the guard. Additions in `tst_showstate.cpp` cover
  `runTimelineAction`, `MediaSeek` and Stop Timeline.

Port `ltcmaker.h` first: it is the generator for every LTC vector and is forty lines.
Good shared vectors: the typed-timecode table, the frame-number table, the `under`
rows, the `entering`/`passed` cases, and a few seconds of generated LTC as a wav with
the expected frames and end positions.

Scripted tests:

- `tests/ui/t/timeline.qml` (a workspace with ProPresenter's macros and groups, plus
  prepared audio; about 90 checks): opens the panel, puts cues on by menu, drag and
  record, checks what was written by reading the presentation again, plays and checks
  slides going live in order and audio starting part way, Loop, the API's
  status, play/pause/rewind, MIDI's Start Timeline, Stop Timeline in the clear groups'
  settings, that opening another presentation leaves it playing, that a picture swept
  up in a click is not carried, and pictures of the carried slide and the landing line.
- `tests/ui/t/timecode.qml` (about 85 checks): the Timecode box and the start field
  (typed, refused, an hour as `1:00:00`); the window, its four formats and the
  playlist's rows; the made-here source started, jumped and stopped with a timeline
  following ("Playing" within a few frames, the slide in force live, a jump inside one
  slide's time not triggering it again, a jump out of every timeline pausing the one
  that followed); the video sent to the new place at a jump and still the same
  playing, with `MediaChase.last` read; real sound: the runner plays a wav of LTC into
  channel 2 of the test desktop's own input when the app's log says it is listening,
  and the script checks that the right timeline follows and follows a jump in the
  sound; the two linked text kinds; that the log has no problem.

Neither can run outside the maintainer's machine (the workspaces are not public). The
self-test pictures and the benchmark do not open the timeline; the benchmark's start-up
and memory lines are what its code could cost.

Test first in a port: the rules and the decoder against the tables above; then the
player with an injected clock; then one real-sound test per platform, feeding a
generated wav through a loopback or a file-backed input.

## 9. Open questions and guesses

Unconfirmed by the maintainer or by watching ProPresenter (all also listed in
`docs/features/timeline.md` and `docs/features/timecode.md`):

- What ProPresenter does with the old `cues` list when it changes such a timeline (R3).
- Everything a timeline does when played from part way (R11), which place of a
  repeated slide is taken (R13), Play at the end starting from 0, Pause stopping the
  music, another presentation's slide stopping a timeline, tie order.
- How media and actions are named on a timeline; only audio was seen.
- That a drop on any track lands on the thing's own track; what a carried slide looks
  like (ProPresenter's is probably a picture of the slide).
- That the API's `has_timeline` means a timeline with something on it; that MIDI's
  Start Timeline works the presentation open, not the one live, and its Stop is a
  pause.
- The unit of `timecode_offset` (taken as face seconds) and of the settings' offset.
- The layout and words of the Timecode window: no picture of ProPresenter's was seen.
- That only the chosen playlist's presentations follow; that leaving a timeline pauses
  it; that hand actions hold until the next start or jump; that a stop holds the video.
- The second-frame confirm, the 3.5 frames of silence, the 0.05 s slip, the 1.5-frame
  and 2-frame thresholds of the chase.
- How 29.97 is handled (real frame rate, the signal's own drop flag).
- Where ProPresenter keeps `TimecodeSettings` on disk. A port on a Mac or PC with
  ProPresenter installed could look for it, read-only, and report; it must not be
  written (the device named there is ProPresenter's).

Not built anywhere: MTC or network timecode, timecode out, audio sent in place at a
jump (it restarts, with a short gap), the announcements' video chased, the timeline's
end dragged, several slides carried at once.

For the port sessions to settle on their machines: how AVPlayer and Media Foundation
behave after a seek while playing (the whole design of R46 follows from it), and
whether device timestamps make `SampleClock` unnecessary.
