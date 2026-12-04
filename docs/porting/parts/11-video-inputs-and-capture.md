# Part 11: Video inputs and capture (streaming and recording)

Two things that both go by "capture" in the code and must not be confused. A **video
input** is live video coming INTO the computer (a webcam, a USB capture stick, a card):
the operator sets inputs up in Settings, and puts one on the screens from the media bin,
from a slide's or macro's Video Input action, or as the fill of a shape; the audience sees
the camera under the media and the slide. **Capture** is ProPresenter's name for the
picture going OUT as video: one of the workspace's screens recorded as a file, sent to a
streaming service by RTMP, or both, with the app's sound; the operator has a Live button
in the toolbar and a Capture Settings window. The audience sees nothing of a capture.

## 1. What it does: the rules

### Video inputs

- **R1 [Pro, seen in the maintainer's file]** The list of inputs is the workspace's, in
  `Configuration/Workspace` (`ProPresenterWorkspace.videoInputs`). Each has an id, a name
  (`user_description`; ProPresenter calls its first "Input 1"), a tag colour, how its sound
  is chosen (`audio_type`: 0 the device's own, 1 none, 2 another source) and the device as
  the computer that wrote the file found it. The app reads the list and adds, renames and
  removes entries; everything else in the file goes back as it came.
- **R2 [Own, the maintainer's choice 2026-10-21]** Which of THIS computer's devices an
  input is, the mode it is captured in, its sound source, its volume and its thumbnail are
  this computer's and are never written into ProPresenter's file. ProPresenter's own say
  about the device (`video_input_device.name`) is only shown ("proDevice"), never changed.
  They are kept per workspace, by input id, in the app's own `VideoInputs.json` (settings
  folder), and the thumbnail as `<id>.png` in the app's data folder under `Video Inputs/`.
  Nothing is read or kept when `remember` is off (self-test, benchmark, scripted tests).
- **R3 [Pro, seen 2026-10-20 in a presentation of the maintainer's]** What names an input
  in a file is its PLACE in the list, from 0 (`live_video_index`), not its id. A file that
  says nothing names the first. So removing an input moves those after it up a place and
  what named them now names another. [GUESS, unconfirmed] that ProPresenter does the same.
  `videoinputfile::inputOf` clamps a negative index to 0.
- **R4 [Pro for the shape, GUESS for one detail]** A Video Input action is an action of
  `ACTION_TYPE_MEDIA` whose `media.element` has `live_video`, with
  `media.layer_type = LAYER_TYPE_INPUT`. `videoinputfile::buildAction` writes: a uuid if
  none, `isenabled = true`, the type, an element uuid if none, an empty `metadata`, a
  `live_video` with `drawing.alpha_type = ALPHA_TYPE_STRAIGHT` and `audio.volume = 1`
  (only when the element had no live video), the index, an empty `media.audio` if the
  media type oneof is unset, and the layer type. ProPresenter also writes sixteen channels
  of sound routed nowhere; the app leaves them out. [GUESS, unconfirmed] that ProPresenter
  reads an action without them as it would one with. An action that is one already keeps
  everything else it has.
- **R5 [GUESS from the file format, unconfirmed: none of the maintainer's files has one]**
  A shape filled with an input is a media fill whose media has `live_video` with the
  index; `setInput` keeps whatever else the media had (its drawing, so its scaling).
- **R6 [Pro]** The input goes on a layer of its own, the **video input layer**, under the
  media layer. It has its own clear button (the seventh, last in the column, in
  ProPresenter's order; clear target `LAYER_LIVE_VIDEO`, 3), is cleared by Clear All and
  by any clear group that ticks Video Input, and a look switches it per screen
  (`ProScreenLook.live_video_enabled`). Part 04 owns the layer in the show state.
- **R7 [Own; GUESS at ProPresenter]** No transition of its own: an input cuts on and off.
- **R8 [GUESS, unconfirmed]** An input that sends nothing (no device here, unplugged)
  shows nothing: the black under everything. What ProPresenter shows is not known.
- **R9 [Own, for cost]** An input is captured only while something HOLDS it: the layer on
  a screen, a shape filled with it on a slide that is drawn, the preview in Settings. It
  is captured once however many hold it, and every holder is handed the same frames. The
  last holder letting go stops it **1.5 seconds later** (a cut between two slides that
  both show it must not stop and start the camera). A new holder within that time cancels
  the stop. The computer is not asked for its devices until Settings opens an input or one
  is first shown (asking starts the multimedia stack, which the app's start must not wait
  for).
- **R10 [Own]** A holder that is not seen (a look took the layer off that screen) keeps
  holding the input but is handed no frames, because a hidden item that changes still
  causes a redraw. `VideoInputView.shown` does this.
- **R11 [Own]** Frames reach a screen every one; the operator's preview and the editor
  canvas take one every 100 ms (`interval`). In a slide THUMBNAIL a shape's input fill is
  the input's thumbnail picture on its tag colour, holding nothing ("still"). [GUESS at
  what ProPresenter's thumbnails show.]
- **R12 [Own; GUESS at ProPresenter's "Automatic"]** Mode. "Automatic" picks, among the
  device's modes: one no bigger than 1920x1080 before one that is; of those that fit the
  largest area (of those that do not, the smallest); then the faster, rates capped at 30
  for the comparison; then uncompressed over JPEG. A chosen mode is kept by its key
  `"<w>x<h>@<fps %g, 4 digits> <format>"` and falls back to Automatic if the device no
  longer has it. Exact comparator: `videoinputfile::chooseMode`.
- **R13 [Own]** Finding a device again: by its id first (on Linux `/dev/videoN`), failing
  that by its name (a device moved to another socket keeps its name). If neither is here
  the input is "missing" and says so; it shows nothing.
- **R14 [Pro help text + Own]** Sound. An input's sound plays while anything that holds it
  WANTS sound; only what shows it on an audience screen does (ProPresenter's help: the
  audio plays whenever the input is active on an audience screen). A shape's fill never
  plays sound ("its sound is the layer's"), nor does a preview. Source: "auto" (the audio
  input whose name contains the camera's name, or failing that the camera name's first
  word of more than three letters: `videoinputfile::ownAudio`, a [GUESS] at "embedded
  audio" on Linux), "none", or a named audio input. A computer that has not chosen starts
  from ProPresenter's `audio_type` (1 = none, else auto). Volume 0..1. It is played
  straight to the output device the app's audio uses, NOT through the app's mixer.
- **R15 [Own]** Adding an input with no name calls it "Input N", N the first number no
  input has. A new input is appended, tagged with the dark blue ProPresenter gave its own
  first (r 0.0471, g 0.1725, b 0.3529, a 1), `alpha_type = ALPHA_TYPE_STRAIGHT`.
- **R16 [Own]** Thumbnail: taken from the input now (captured for a moment if it is not
  already; gives up after 5 s with a log line), or a picture file, or none. Stored scaled
  to at most 480 wide. The URL handed to the UI carries the file's modification time so a
  retaken thumbnail at the same path is reloaded.
- **R17 [GUESS, unconfirmed]** Where "Video Input" sits in Add Action (after Media
  Playlist) and in the editor's Fill menu (fifth), and that the API lists each input as
  `{id: {uuid, name, index}}` like ProPresenter's other lists.
- **R18 [Pro API shape, partly guessed]** API: `GET /v1/video_inputs`,
  `GET /v1/video_inputs/{id}/trigger` (id, name or place), the layers' status says whether
  an input is on, `clear/layer/video_input` clears it. Part 16 owns the API.

### Capture

- **R20 [Pro, seen in the maintainer's file]** The settings are the workspace's, in
  `Configuration/Workspace`, `record_settings` (`Recording.SettingsDocument`): `streams`
  (the first is the capture as it is set), `presets` (id, name, streams) and
  `active_preset`. In the maintainer's file the active preset has an id, NO name and a
  copy of the stream; that is what the window shows as "No Preset". A file with no stream
  starts from ProPresenter's defaults (to Disk, H.264, 1920x1080, 60 fps = rate 7,
  10,000,000 bit/s video, 128,000 audio, MP4) and nothing is written until something is
  first changed.
- **R21 [Pro numbers]** Codec numbers 0..15: Automatic, H264, H265, ProRes422Proxy,
  ProRes422LT, ProRes422, ProRes422HQ, ProRes4444, ProRes4444XQ, Hap, HapAlpha, HapQ,
  HapQAlpha, Notch, H264Software, H265Software. Frame-rate numbers 1..7: 24, 25, 29.97
  (30000/1001), 30, 50, 59.94 (60000/1001), 60. A rate number that is none of them is 30.
  Containers: 1 MOV, 2 MP4. Destinations: disk, rtmp, resi.
- **R22 [Own]** The app makes Automatic, H264, H265, H264Software, H265Software and
  offers the last four. A file naming another codec is kept as it is, named in the list,
  and the capture refuses to start until another is chosen. Resi the same: read as what it
  is, kept until another destination is chosen, never started.
- **R23 [Own; ProPresenter's API lists H.265 for a stream too]** A stream is always
  H.264 whatever the file's codec: `codecUsed` gives H264Software if the codec is either
  Software one, else H264.
- **R24 [Pro for the first, GUESS for the rest]** A stream's "Encoding" is size, rate and
  megabits in one name: `"%1p%2 (%3 Mbps)"` = height, rate name, megabits (whole, or one
  decimal). Offered: `1080p60 (10 Mbps)` (seen), `1080p30 (6 Mbps)`, `720p60 (6 Mbps)`,
  `720p30 (4 Mbps)` (guesses in its pattern). Whatever a file holds that is none of them
  is named in the pattern, listed first and kept. Parsing a name: regex
  `^\s*(\d{2,4})p(\d{2}(?:\.\d{1,2})?)\s*\((\d{1,3}(?:\.\d)?)\s*Mbps\)\s*$`, the rate must
  be one of the seven within 0.01, width = height*16/9 through `sizeNear`, codec and sound
  bitrate left alone. The Encoding is NOT in ProPresenter's API at all.
- **R25 [Own]** Size: `sizeNear` clamps to 64..3840 by 64..2160, width down to a multiple
  of 4, height down to a multiple of 2 (the encoders and the packed read-back need it).
  Bitrate floor 100,000 bit/s; `set()` clamps video to 100k..100M and audio to 32k..512k.
- **R26 [GUESS, accepted by the maintainer 2026-11-28]** Save Local Copy is TWO entries in
  the stream's `destinations`: the rtmp one, then the disk one. Reading: first rtmp entry
  and first disk entry count; a stream with rtmp is "RTMP" and `saveLocal` = a disk entry
  is also there; with only resi it is Resi.
- **R27 [Own, the first rule of the app]** A write changes only what differs
  (`capturefile.cpp`, `apply`): the stream gets an id if it has none; `output_screen` and
  `encoder` are rewritten only if they differ; destinations that are still wanted stay
  where they stand and are altered field by field, those no longer wanted are REMOVED
  (ProPresenter would send to them), a missing one is appended (server before file); a
  disk entry's `location` URL is left exactly as ProPresenter wrote it until another
  folder is chosen; the sound routing is rewritten only if it has come to differ, each
  capture channel's `Map` altered where the file has it, so a cell clicked twice leaves
  the file byte-identical; a routing given up for Auto stays in the file with
  `isAudioCustomMapped = false`. If nothing differs, NOTHING is written. Written with a
  save-beside-then-replace (QSaveFile).
- **R28 [GUESS, accepted]** Any real change to the settings makes the active preset "No
  Preset": `active_preset` loses its name, takes a new id, and its streams become a copy
  of `streams`. The saved preset is not altered. ProPresenter might alter the preset.
- **R29 [Pro "Save As"; Remove is Own]** Presets: save under a name (an existing name is
  replaced; streams copied from the current; it becomes the active one, name and all);
  choose (streams become a copy of the preset's; `active_preset` a copy of the preset);
  remove (if it was active, active becomes No Preset). A preset is "active" for the UI
  only if `active_preset` has a NAME and its id is one of the presets'.
- **R30 [Own]** Source: the screen the file names by id if the workspace still has it,
  else the first audience screen, else the first screen. Audience or stage both allowed.
  The capture is of the whole screen at the capture's own size, whatever the screen is
  otherwise sent to (a window, NDI, a card, nothing), with that screen's look, mask and
  running transitions, and NOT delayed by the screen's Video Delay.
- **R31 [Own]** Where a file goes: `Folder{kind,path}` with kind `desktop`, `documents`,
  `videos`, `other` or empty (= Videos). Read from ProPresenter's `URL`: `local.root` of
  ROOT_USER_DESKTOP / DOCUMENTS / VIDEOS with an empty path is the named folder; any
  known root with a path is "other" at root+path; otherwise `absolute_string` if it is a
  folder that exists here; otherwise nowhere said. Written: `absolute_string` as a
  `file://` URL ending in `/`, plus `local.root` (and for "other" inside the home folder,
  ROOT_USER_HOME with the relative path).
- **R32 [GUESS, accepted]** File name `Capture yyyy-MM-dd HH.mm.ss.<mp4|mov>` (unknown
  container = mp4); never written over another: ` 2`, ` 3` ... is put before the suffix.
- **R33 [Own]** Start is refused, with these reasons (`problemOf`, then `Capture::start`):
  Resi; unknown destination; a stream with no address, not `rtmp://`/`rtmps://`, or with
  no host; a codec the app does not make (for the codec actually used); a size that is not
  its own `sizeNear`; bitrate under 100k; no screen; the folder cannot be made or written.
- **R34 [Own]** Settings cannot be changed while a capture runs (window and API both
  refuse), except where the sound goes. Opening another workspace stops a running capture.
  Changing Destination to Disk clears address, key and saveLocal in the file; the app
  keeps the last address and key in memory for the run so switching back restores them.
- **R35 [Own]** Stream URL handed to the sender: address trimmed, `/` appended if absent,
  then the trimmed key. With an empty key the address alone.
- **R36 [Own, a hard rule: a stream key is a secret]** The key is never written to the
  log. Everything logged or shown about a server goes through `serverOf(address)`, which
  yields only `scheme://host` (lower-cased scheme, no port, path, user or query: a key
  pasted into the address is dropped too), or "a server". The scripted test greps the log
  for the key. The key IS in ProPresenter's file as ProPresenter has it, shown as dots
  except while typed, and IS returned by `GET /v1/capture/settings`.
- **R37 [Own]** Encoders tried, best first (`capturesettings::candidates`):
  1. the hardware encoder holding the bitrate (unless a Software codec was asked for);
  2. the hardware encoder at a constant quality: for a FILE always (quantiser 23 for
     H.264, 25 for H.265); for a STREAM only if this computer's setting
     `capture/cardAtQuality` is on, with quantiser
     `clamp(18, round(27 - 6*log2(bitsPerPixelPerFrame / 0.1)), 40)` ([GUESS] at what
     keeps filmed pictures near the bitrate);
  3. the processor's own (x264 / x265), always last, always there.
- **R38 [Own, found the hard way]** A hardware encoder is never opened inside the app
  until it has been tried in a process of its own: the app re-run as
  `--capture-probe <encoder> <hw 0|1> <w> <h> <num> <den> <bitrate> <quality>`, which
  opens the encoder, compresses three grey frames, prints one line and exits 0 or 1. Six
  seconds' patience; an abnormal exit is "stopped by the graphics driver, or took too
  long". Results are cached by argument string until the app closes. A hardware encoder
  that passed the probe but fails to start in the app is marked failed and the next
  candidate is tried.
- **R39 [Own]** States, as the API and the Live button have them: `inactive`, `starting`,
  `active`, `caution`, `error`, `stopping`. `caution` (yellow) = any frame dropped in the
  last 5 s, or the local copy cannot be written. `error` (red) = the server is not
  reached (and retrying), or the capture stopped for a reason of its own. A FIRST
  connection still being made is `starting`, not `error`. Polled every 250 ms.
- **R40 [Own]** Dropping. The draw thread never waits: if 4 frames are already queued for
  the encoder the new one is dropped and counted. For the network: compressed packets
  queue for a sender thread; when the queue exceeds 5 s' worth
  (`(fps + 48000/1024) * 5` packets) it is emptied, its video packets counted as dropped,
  and sending resumes at the next keyframe (one is forced).
- **R41 [GUESS, accepted]** A server that cannot be reached or is lost is retried every
  3 s until stop; 10 s allowed to connect, 8 s write timeout, 2.5 s to close at stop.
  Meanwhile the local copy goes on. A new connection starts at a forced keyframe and its
  timestamps count from that frame (audio from before it is discarded).
- **R42 [Own]** Encoding parameters: keyframe every 2.0 s (`gop = round(fps*2)`), no
  B-frames, global headers, CBR-like (`bit_rate = rc_max_rate = rc_buffer_size`), BT.709
  limited range tagged, chroma location centre; AAC-LC 48 kHz stereo at the file's audio
  bitrate (128k default); FLV over RTMP with `no_duration_filesize`.
- **R43 [Own]** Software encoder: x264 preset `veryfast`, or `superfast` on a machine of
  4 hardware threads or fewer; `tune=zerolatency`; `forced-idr`; threads =
  `clamp(1, hardware threads - 1, 8)` (one left for drawing); x265 `ultrafast`. The
  encoder thread runs at nice 5 so that when the processor is short the capture waits,
  not the show.
- **R44 [Own]** Files survive a kill: written as fragmented ("hybrid fragmented": pieces
  as it goes, rewritten as an ordinary file at a proper stop; older FFmpeg falls back to
  plain fragments). A capture running when the app closes is finished properly first
  (`Capture::~Capture` stops and waits).
- **R45 [Own]** Frames: the capture has its own frame counter from the moment the encoder
  started (steady clock). Each tick: collect last frame's read-back, then draw if the
  scene changed, else tell the encoder "same as last" (`repeat`), which re-sends the last
  frame with the new timestamp and costs no draw or read-back. If the app was held up by
  more than 4 frame periods the frames between are skipped (the previous picture is held).
- **R46 [Own]** Sound: the app's own channels AFTER their Mute and Solo ([GUESS,
  accepted] that it is after), handed on by the main mixer as it mixes for the sound
  device (a "tap"), into a second two-channel 48 kHz mixer of the capture's own that
  applies the capture's routing. Auto = channel 0 to left, channel 1 to right. The file
  stores routing per CAPTURE channel (`audio_map`: `channel_index` and the app channels
  `mapped_indices` sent to it); the app holds it per APP channel. So: silence while
  nothing plays, NO sound at all on a computer with no sound device open (the tap only
  runs when the main mixer does), and a video input's sound is not in a capture (R14).
- **R47 [Own, measured]** Picture and sound are aligned by reading the sound
  `kSoundDelay = 0.03 s` late. Measured, not derived (see section 4).
- **R48 [GUESS from the file format: no file of the maintainer's has one]** Capture
  action: `ACTION_TYPE_CAPTURE` (25) with `capture.start` (optionally
  `preset_identification` = `parameter_uuid` + `parameter_name`) or `capture.stop` (which
  holds whether ProPresenter is to ask first). A start naming a preset chooses it then
  starts; a start naming none starts as set ([GUESS]); a stop stops WITHOUT asking and the
  ask flag is kept as the file has it. Labels: "Start Capture", "Start Capture: <name>",
  "Stop Capture". On slides, macros, timeline cues; a calendar event ProPresenter set to
  capture is carried out (one cannot be made here).
- **R49 [Pro, read from ProPresenter 22.0.1 on a Mac, 2026-11-28, state GETs only]** API:
  - `GET /v1/capture/encodings/rtmp` answered `["h_264","h_265","automatic"]`; `/resi`
    the same; `/disk` answered h_264, h_265, prores_422_proxy, prores_422_lt, prores_422,
    prores_422_hq, prores_4444, prores_4444_xq, hap, hap_alpha, hap_q, hap_q_alpha,
    automatic. So "encodings" are CODECS by snake names.
  - `GET /v1/capture/settings` answered
    `{"source":"<uuid>","audio_routing":[[0],[1]],"disk":{"file_location":"<folder>",
    "codec":"h_264","resolution":{"width":1920,"height":1080},"frame_rate":60.0}}`.
  - `GET /v1/capture/status` answered
    `{"status":"inactive","capture_time":"0:00:00","status_text":""}`.
  The app answers the same shapes, listing only what it makes (disk: h_264, h_265,
  h_264_software, h_265_software, automatic; rtmp: h_264, h_264_software, automatic; resi:
  empty). [GUESS] the names `notch`, `h_264_software`, `h_265_software`; that an rtmp
  block's `encoding` is the codec (no stream's settings were ever read from ProPresenter);
  that `audio_routing`'s outer list is the capture's channels. Unknown codec numbers are
  `codec_<n>` (the app's own). `start`, `stop` and `PUT settings` exist too.
- **R50 [Pro for place and picture; colours a GUESS]** The Live button is in the toolbar
  after Looks and before the Output|Stage switches (the maintainer's word, 2026-11-28),
  with ProPresenter's own Capture picture from the icon pack. Idle: caption "Live", opens
  Capture Settings. Running: picture and caption (the time, `clockText`: "0:36", hours
  only once there are some) in green / yellow / red; clicked, a menu with status,
  destination, "Drop: n% (count)", "Bitrate: x Mbps", Stop Capture, Capture Settings.
  Bitrate is measured over about the last 3 s of bytes sent (or written, with no server).
- **R51 [Own]** With no capture running there is no cost at all: no scene, no thread, no
  tap.

## 2. ProPresenter's files it reads and writes

One file for both halves: `<workspace>/Configuration/Workspace`, message
`rv.data.ProPresenterWorkspace` (the same file as screens, looks and masks; Part 09 and
Part 04). Always: parse whole, change, serialise whole, replace atomically. A file that
will not parse is left alone and the change refused. A workspace with no such file gets
one holding only what was added (tested).

- `videoInputs` (repeated `rv.data.VideoInput`, `input.proto`): `uuid`,
  `user_description`, `display_color`, `audio_type`, `alpha_type`,
  `video_input_device.name`. Written: add (append), rename (`user_description`), remove.
- `record_settings` (`rv.data.Recording.SettingsDocument`, `recording.proto`):
  `Stream{id, output_screen{screen_id, screen_name}, encoder{codec, video_width,
  video_height, is_interlaced, frameRate, video_bitrate, audio_bitrate},
  destinations[]{disk{location(URL), container} | rtmp{address, key} |
  resi{...}}, audio_map[](DigitalAudio.Device.Map: channel_index, mapped_indices),
  isAudioCustomMapped}`, `Preset{id, name, streams}`, `active_preset`.
  `is_interlaced` is never touched.
- In presentations, macros and timelines (`action.proto`): the Video Input action (R4),
  the Capture action (R48). In slide elements: a media fill with `live_video` (R5).
- In looks: `ProScreenLook.live_video_enabled`. In clear groups: the layer target.

Traps: ids are upper-case UUID strings without braces. The disk `location` is a
ProPresenter `URL` message with platform roots (Part 01 has the general account); do not
normalise one you did not change. The fixture workspace "Demo" has no
`Configuration/Workspace` at all.

## 3. How the Linux app does it

| File | Holds |
| --- | --- |
| `src/videoinputfile.*` | Rules on the files: list, add/rename/remove, action, fill, `chooseMode`, `ownAudio`. No Qt GUI. |
| `src/videoinputs.*` | `VideoInputs` singleton (list for the UI, this computer's choices, hold/letGo counting, one `QCamera` + `QMediaCaptureSession` + `QVideoSink` per input, sound through `QAudioInput`/`QAudioOutput`, the pretend device) and `VideoInputFeed` (a QML object that holds an input while it exists). |
| `qml/VideoInputView.qml` | The live picture (a `VideoOutput` fed through a `FrameRelay`, Part 07) or the still thumbnail; each behind a Loader. |
| `qml/InputsSettings.qml` | Settings > Inputs: the rows and the page of one input. |
| `src/capturesettings.*` | Capture rules as plain data: codecs, rates, encodings, sizes, problems, URLs, names, times, candidates. |
| `src/capturefile.*` | `record_settings` read and written. |
| `src/captureaction.*` | The Capture action: `isCapture`, `describe`, `build`. |
| `src/captureencoder.*` | The engine (FFmpeg libraries): encoder thread, sender thread, file and FLV/RTMP muxing, status; `probe` and the `--capture-probe` entry. |
| `src/capturescreen.*` | The source screen drawn off-screen (QQuickRenderControl into an FBO), read back through pixel buffer objects, frame pacing by a precise timer. |
| `shaders/capture.frag`, `qml/CapturePicture.qml` | RGB to NV12 on the GPU, packed four bytes to an RGBA pixel. |
| `src/capture.*` | `Capture` singleton: settings for the UI, start/stop, the candidate loop, the probe process, 250 ms poll, state, log lines, the sound tap. |
| `qml/CaptureWindow.qml` | The Capture Settings window. The Live button is a `ToolbarIcon` (kind "live") in `qml/Toolbar.qml`. |
| `qml/Main.qml` | An Instantiator makes a `CaptureScreen { CapturePicture { OutputScene } }` for the source screen while `Capture.drawing` (scene key `<screenId>/capture`, a stage screen gets its stage scene); `runCaptureAction`. |
| elsewhere | `audiomix` `Mixer::setTap` / `AudioMixer::setTap` (Part 08); `/v1/capture/*` and `/v1/video_inputs*` in `src/httpapi*` (Part 16); `main.cpp` returns `captureencoder::runProbe` early when started as a probe. |

Flow of a capture frame: GUI thread timer tick -> (PBO from last tick mapped, memcpy of
`w*h*3/2` bytes into a recycled buffer, `Engine::push(buffer, frameIndex)`) -> scene
rendered into an FBO of size `(w/4) x (h*3/2)` through the NV12 shader -> `glReadPixels`
into the other PBO (returns at once) -> next tick. Encoder thread: takes jobs, uploads to a
hardware surface or hands to x264, drains packets, writes each to the file muxer and
clones it into the sender's queue; then pulls as much sound as is due
(`(elapsed - soundDelay) * 48000` samples, in 1024-sample AAC frames) from the capture's
mixer and does the same. Sender thread: owns the RTMP connection, reconnect loop.

On the thread that draws: only the off-screen render, the non-blocking read-back request
and one memcpy of 3 MB (1080p). Off it: everything else. Buffers are recycled (up to 6
spare) so nothing is allocated per frame.

The shader contract (a port doing GPU NV12 can copy the arithmetic): BT.709, limited
range. `Y = 16/255 + dot(rgb, (0.2126, 0.7152, 0.0722)) * 219/255`. For each 2x2 block,
the mean colour `c`: `Cb = 128/255 + dot(c, (-0.114572, -0.385428, 0.5)) * 224/255`,
`Cr = 128/255 + dot(c, (0.5, -0.454153, -0.045847)) * 224/255`. Rows 0..h-1 of the packed
picture are luma, four per pixel; rows h..1.5h-1 are interleaved CbCr, two blocks per
pixel. Drawn with blending OFF (alpha is data). Rendered vertically mirrored so the first
row read back is the top row.

Video inputs flow: `VideoInputFeed` (complete, active) -> `VideoInputs::hold(id, sound)`
-> first hold starts camera with the chosen format into one `QVideoSink` -> each view's
`FrameRelay` copies frames from that sink to its own `VideoOutput` on the GUI thread
(see Part 07 for why frames are relayed on the GUI thread). Pretend device: env
`SP_TEST_VIDEOINPUT` adds "Test Pattern" (`test:pattern`), a 320x180 single-colour frame
every 33 ms whose colour the test sets.

## 4. Why it is the way it is

Video inputs (asked 2026-10-21, released 0.105 the same day, commit `7ca79d7`):
- The maintainer's three answers: set up as ProPresenter does (list in the workspace
  file, device per computer); the computer's own capture devices now, DeckLink inputs
  later; with its sound.
- `VideoInputFeed` waits for `componentComplete` before holding anything: a feed created
  inactive, or wanting sound, would otherwise hold the input for a moment with default
  properties and start a camera. Keep the equivalent (do not acquire in an initialiser).
- Checked then: benchmark level with 0.104. NOT checked: an input's sound (no test), a
  real capture card, ProPresenter itself. The laptop's webcam worked through the layer
  once by hand.

Capture (asked 2026-11-27, released 0.143 on 2026-11-29, commit `d60dec8`). Measured on
the 2017 laptop (i5-7300U, 2 cores / 4 threads, Intel HD 620), 1080p30:
- GUI thread: under 3 ms per drawn frame with shader + late PBO read-back; NDI's
  synchronous RGBA read-back is about 8 ms. Zero for a frame where nothing changed.
- Converting RGBA to NV12 on the CPU (swscale) alone was 6 to 7 ms per 1080p frame: that
  is why the conversion is a shader. Reading 3 MB back beats reading 8 MB.
- Whole app, share of ONE of four threads: still slide 0% / 2% (hardware) / 35% (x264);
  video with every pixel moving 7% / 18% / 66%; 720p30 x264 17% / 36%. No frames dropped.
- 1080p60 by x264 took more than one whole thread and dropped frames at start: too much
  for that laptop while running a show. By the hardware encoder 60 cost no more than 30.
- x264 `superfast` against `veryfast` (moving 1080p30): 47% against 64% of a thread, for
  a file one fiftieth bigger. Hence superfast on 4 threads or fewer.
- Sound sync: a video with a flash and a beep together, captured and measured in the
  file by the test: with `kSoundDelay = 0.03` the beep is within about 12 ms of its flash;
  0.15 put it 121 ms early. The delay is the sum of buffering in two mixers and is
  platform-specific: **measure it on each platform the same way; do not copy 0.03.**
- A fragmented file killed after 6.5 s read back 6.0 s.
- Benchmark with capture built in but idle: level with 0.142; memory +1.5 to +2 MB; a
  Words click +0.2 ms (5.2 -> 5.4 ms) not traced to a cause.

Traps found (do not repeat):
- **A driver can abort the process.** Ubuntu's `i965_drv_video` asserts in
  `intel_enc_hw_context_init` when asked to encode: SIGABRT, no error return. Hence R38.
- **A driver that encodes only at constant quality.** Ubuntu's free
  `intel-media-va-driver` on Kaby Lake: "supported modes: CQP". No bitrate, so by default
  a stream falls to x264; the per-computer tick allows hardware-at-quality for a stream.
  The non-free driver is said to hold a bitrate: not tried.
- x265 wants planar chroma: the engine de-interleaves NV12's CbCr for it. A hardware
  encoder and x264 take NV12 as is.
- FFmpeg's libraries print to the terminal; the engine lowers the level to warnings. This
  matters for R36 only in that the URL with the key is handed to FFmpeg and must not be
  echoed anywhere the app logs.
- A background video has no sound in the app; a test video for capture needs foreground
  and volume 1.
- Toolbar buttons cannot be clicked by a scripted test's synthetic mouse; they expose a
  `clicked` signal (a Qt matter, but the Live button needs some test hook on any port).
- A window whose min and max height both bind to its height loops (Qt).

Decisions by the maintainer: 2026-11-28 "The live button can move to left of outputs
(just after looks)... given an icon ((o)) and made to look more like the other toolbar
buttons ... other guesses are fine". The guess list in `docs/features/capture.md` ("What
is a guess") stands and is not to be asked again.

Not done on Linux (so not owed by a port's first form either): H.265 streams, a video
input's sound in a capture, Resi, ProRes/HAP/Notch, NVENC, making a calendar capture
event, more than two capture channels; for inputs: ProPresenter's audio Delay, channel
levels and routing, DeckLink and NDI inputs.

## 5. What is Qt's or Linux's and does not carry over

- **QCamera / QMediaCaptureSession / QVideoSink / Video4Linux**: device discovery, format
  list, frame delivery. Device id `/dev/videoN` is Linux's; the id-then-name rule (R13)
  is the job.
- **Name-matching a camera to its microphone** (`ownAudio`): a Linux workaround. Both
  other platforms can ask the system which audio device belongs to a camera.
- **QQuickRenderControl + OpenGL FBO + PBO + a packing shader**: all of `capturescreen`
  is an answer to "the encoder is on the CPU side of a read-back". Where the encoder
  takes GPU surfaces (VideoToolbox, Media Foundation with a DXGI device manager) there is
  no read-back, no packing, no one-frame-late collection. The JOB that remains: render
  the screen's scene once more at the capture's size and rate, only when it changed,
  without stalling the draw thread.
- **VA-API, the probe process, CQP-only, `cardAtQuality`**: Linux driver facts. See 6
  and 7 for what, if anything, survives.
- **FFmpeg (libavcodec/libavformat)** for encoding, MP4/MOV muxing, FLV and RTMP. On
  Linux it came with Qt Multimedia; elsewhere it is a new dependency with a licence.
- **`setpriority` nice 5** for the encoder thread: use the platform's QoS / thread
  priority.
- **QStandardPaths** for Desktop / Documents / Movies; **QSettings**
  `capture/cardAtQuality`; **QProcess**; **QSaveFile**.

## 6. Building it again: Apple

**Video inputs (macOS).**
- Discovery: `AVCaptureDevice.DiscoverySession` with `.builtInWideAngleCamera` and
  `.external` (macOS 14+; `.externalUnknown` before), plus Continuity Camera and desk
  view types as wanted. Find again by `uniqueID`, then `localizedName` (R13). Arrival and
  removal: `AVCaptureDevice.wasConnectedNotification` / `wasDisconnectedNotification`.
  Known.
- Capture: one `AVCaptureSession` per held input, an `AVCaptureVideoDataOutput` on its own
  queue delivering IOSurface-backed `CVPixelBuffer`s (ask for
  `420YpCbCr8BiPlanarVideoRange` or BGRA), wrapped as Metal textures through
  `CVMetalTextureCache` with no copy. Hand the newest texture to every holder at its own
  display-link tick (Part 06); do not draw from the capture queue. Modes:
  `device.formats`, `activeFormat`, `activeVideoMinFrameDuration` under
  `lockForConfiguration`; R12's comparator ports as is (the "JPEG" tie-break becomes "a
  compressed media subtype").
- Hold counting, the 1.5 s linger and "no device query until needed" (R9) are plain
  logic: put them in the shared Swift core with the same tests.
- Sound: the camera's own audio device is `AVCaptureDevice.linkedDevices` (macOS; to
  check that UVC cameras report it), which replaces `ownAudio`. Simplest playback:
  `AVCaptureAudioPreviewOutput` (macOS only; has `volume` and `outputDeviceUniqueID`).
  Better: `AVCaptureAudioDataOutput` into the app's own mixer (Part 08), which would also
  put an input's sound in a capture, something Linux does not do. Say which was built.
- Blackmagic's Desktop Video is said to present DeckLink inputs to AVFoundation as
  capture devices: to check on the machine; if true, DeckLink INPUTS come free.
- Sandbox / App Store: entitlements `com.apple.security.device.camera` and
  `com.apple.security.device.audio-input`, with `NSCameraUsageDescription` and
  `NSMicrophoneUsageDescription`. The first use prompts; an input must show "nothing"
  (R8) and say why if permission is refused.
- `VideoInputs.json` becomes a file in Application Support (or UserDefaults); thumbnails
  in Application Support.

**Capture (macOS).**
- Source frames: render the screen's scene into an off-screen `MTLTexture` at the capture
  size, only when the scene changed (R45). Get it to the encoder with no CPU read-back:
  allocate `CVPixelBuffer`s from a `CVPixelBufferPool` (IOSurface + Metal compatible),
  wrap as Metal textures through `CVMetalTextureCache` and render or blit into them.
  Either a BGRA buffer handed to VideoToolbox as is (it converts; cost to measure), or an
  NV12 buffer whose two planes are written by a small compute/fragment pass using the
  shader arithmetic in section 3 (planes as `.r8Unorm` and `.rg8Unorm`: known pattern).
  The packed-RGBA trick and the PBOs are not needed.
- Encoder: `VTCompressionSession`, H.264 or HEVC. Set `RealTime` true,
  `AllowFrameReordering` false (R42: no B-frames), `MaxKeyFrameIntervalDuration` 2,
  `AverageBitRate` plus `DataRateLimits`, `ExpectedFrameRate`, the three BT.709 colour
  keys; force a keyframe with `kVTEncodeFrameOptionKey_ForceKeyFrame` after a reconnect or
  a flushed queue (R40, R41). "Same as last frame" (R45): re-submit the previous pixel
  buffer with the new timestamp. Known API; values to tune.
- No probe process. VideoToolbox's hardware encoder runs outside the app's process and
  holds a bitrate on Apple silicon; R38 and `cardAtQuality` have no reason to exist here.
  Keep the candidate ORDER as data (hardware, then software) and fall back on an error.
  The file's `H264Software` / `H265Software` codecs map to a session created with
  hardware acceleration disabled (macOS only; to check that it still exists on Apple
  silicon). ProRes 422/4444 can be made by VideoToolbox on the Mac, so a Mac port could
  honour more of ProPresenter's codec list than Linux does: an option, not a first-form
  item; HAP and Notch stay "kept, not made".
- Audio: AAC-LC 48 kHz stereo through `AVAudioConverter` / AudioToolbox. Encode ONCE and
  give the same packets to the file and the stream, as Linux does.
- File: `AVAssetWriter` with pass-through inputs (nil output settings) fed the already
  compressed `CMSampleBuffer`s. Crash safety (R44): `movieFragmentInterval` gives a
  QuickTime movie readable after a kill; whether the same holds for `.mp4` output is to
  check (if not, write fragments for MP4 through the segment delegate, or say plainly in
  the page that an MP4 killed mid-capture is lost).
- RTMP: no system framework speaks it. Two roads:
  (a) a small client of the app's own over `Network.framework` (`NWConnection`, TLS for
  `rtmps://`): handshake C0/C1/C2, chunking with a set chunk size, AMF0 `connect`,
  `releaseStream`, `FCPublish`, `createStream`, `publish`, window-ack and ping replies,
  then FLV tags (AVC sequence header from the format description's SPS/PPS, AAC
  sequence header, length-prefixed NAL units, millisecond timestamps counted from the
  first keyframe). Roughly 600 to 900 lines, shared by Mac and iPad, App Store clean.
  This is my recommendation.
  (b) HaishinKit (BSD 3-Clause): a dependency the maintainer must agree to; it brings its
  own capture pipeline, of which only the connection would be used. Nothing LGPL (FFmpeg,
  librtmp) may be linked into an App Store app.
  Keep the queue, the 5 s flush, the 3 s retry and the keyframe-on-reconnect (R40, R41)
  in the core, independent of the socket.
- Threads: a serial queue at `.utility` QoS for muxing and sending; the encoder is
  hardware. Nothing but the off-screen render on the display-link thread.
- Sound source: a tap of the app's mixer after mute/solo (Part 08). Re-measure R47.
- Sandbox / App Store: `com.apple.security.network.client`; saving to Desktop, Documents
  or Movies needs either the matching entitlement (Movies has one:
  `com.apple.security.assets.movies.read-write`) or a folder the person picked, kept as a
  security-scoped bookmark. ProPresenter's `URL` roots (R31) map to `FileManager` URLs,
  but in the sandbox those resolve inside the app's container unless entitled: to check,
  and the "Save To" row may need to become "choose a folder" always.
- The stream key stays in ProPresenter's file as ProPresenter has it (do not move it to
  the Keychain: the file is the workspace's and ProPresenter must still find it). Use
  `os_log` privacy or simply never format it; port `serverOf` and its test first.

**On the iPad.** My advice matches the brief's guess: the first form leaves out all of
capture AND video inputs as features. What it must still do:
- read and KEEP everything (R1, R20, R27): `videoInputs`, `record_settings`, Video Input
  and Capture actions, input fills; show the actions with their icons and labels; do
  nothing when they fire (log one line);
- treat the video input layer as always empty (its clear button can be left out; looks
  and clear groups keep their fields);
- answer the API honestly: list the inputs from the file; `capture/status` "inactive";
  `capture/start` refused with a reason.
Where I would revisit after the first form: an iPad's own cameras and USB-C UVC cameras
(`.external`, iPadOS 17+, to check) are cheap to add with the same Swift code as the Mac
and are a natural thing for a one-screen iPad show; VideoToolbox and the RTMP client work
there too. Limits to know then: capture stops when the app leaves the foreground, a
second simultaneous camera needs `AVCaptureMultiCamSession` on supported hardware,
and heat. ReplayKit is not the road for capture: it records the device's own screen, not
an output.

## 7. Building it again: Windows

**Video inputs.**
- Discovery: `DeviceInformation.FindAllAsync(DeviceClass.VideoCapture)` and a
  `DeviceWatcher`; find again by `Id`, then `Name` (R13). The camera's own microphone:
  match `System.Devices.ContainerId` between the video and audio-capture device
  interfaces (to check), replacing `ownAudio`.
- Capture: WinRT `MediaCapture` with a `MediaFrameReader` (frames as Direct3D surfaces in
  the app's D3D11 device via `MediaCaptureInitializationSettings`... to check which
  setting shares the device), or Media Foundation `IMFSourceReader` with
  `MF_SOURCE_READER_D3D_MANAGER` so MJPEG is decoded on the GPU into NV12 textures. One
  reader per held input; the newest texture drawn by each holder at its swap chain's
  tick. Modes from `MediaFrameSource.SupportedFormats` / native media types; R12 ports as
  is.
- Sound: WASAPI capture of the matched endpoint into the app's mixer (Part 08).
- Packaged (MSIX) apps declare `webcam` and `microphone`; unpackaged apps are still
  subject to the Windows privacy switches. Show "nothing" and say why when refused.
- `VideoInputs.json` and thumbnails under the app's local app-data folder.

**Capture.**
- Source frames: render the scene into an off-screen `ID3D11Texture2D` at the capture
  size, only when changed. Convert BGRA to NV12 on the GPU with `ID3D11VideoProcessor`
  (`VideoProcessorBlt`), or a pixel shader into the planes of an NV12 texture, and hand
  the texture to the encoder through an `IMFDXGIDeviceManager`
  (`MFCreateDXGISurfaceBuffer`): no read-back. If a software encoder needs system memory,
  THEN the Linux design applies as written (staging texture mapped a frame late; the
  packing shader is optional because D3D can read back NV12 directly: to check).
- Encoder: Media Foundation hardware encoder MFTs found with
  `MFTEnumEx(MFT_CATEGORY_VIDEO_ENCODER, MFT_ENUM_FLAG_HARDWARE | SORTANDFILTER)`: Intel
  Quick Sync on the floor machine's Iris graphics and on the Arc laptop, NVENC and AMF
  elsewhere. They are asynchronous MFTs (event driven). Through `ICodecAPI`: rate control
  CBR, mean bitrate, GOP = 2 s, B-frames 0, low-latency mode, force keyframe on demand.
  Fallback: Microsoft's in-box software H.264 encoder MFT (no licence problem). HEVC
  software encode in-box: to check; if absent, "H.265 (Software)" is "kept, not made" on
  Windows unless FFmpeg is agreed.
- Is the probe process (R38) needed? The Quick Sync MFT holds a bitrate, so the CQP
  problem is not expected. A bad driver can still take a process down, and Windows allows
  child processes, so the cheap, safe course is to KEEP the try-out in a child process
  the first time each encoder configuration is used in a run, as on Linux; drop it only
  after measuring that it buys nothing. Keep `candidates()` as data with platform encoder
  names; the "at a quality" candidates and `cardAtQuality` probably go.
- File: `IMFSinkWriter` given already-compressed H.264 and AAC samples (input type equal
  to output type), container fragmented MP4 (`MFTranscodeContainerType_FMPEG4`) for R44.
  Media Foundation writes no MOV: a workspace set to MOV either gets MP4 with a note, or
  needs FFmpeg (a decision; do not silently rewrite the file's container field).
- AAC: the in-box AAC encoder MFT, 48 kHz stereo.
- RTMP: a small client of the app's own in C# over `Socket` + `SslStream`, the same
  protocol notes as in section 6 (my recommendation: it removes the only hard need for
  FFmpeg in this part); or FFmpeg, dynamically linked LGPL build via P/Invoke
  (FFmpeg.AutoGen), which would let the Linux engine be ported almost line for line
  (`h264_qsv`, `h264_mf`, `libx264` only in a GPL build: beware) and brings MOV. A
  dependency the maintainer has to agree to either way.
- Threads: encoder draining and muxing on a thread at `ThreadPriority.BelowNormal`; the
  sender on its own thread. Nothing but the off-screen render on the render thread.
- Folders: `Environment.SpecialFolder.Desktop / MyDocuments / MyVideos` for R31's roots.
- Stream key: same rule as everywhere (R36).

## 8. Tests that hold it

Unit tests (all port nearly line for line; they need no window):
- `tst_videoinputfile.cpp`: the list read as ProPresenter writes it (fixture built in
  code: a screen, a look, "Input 1" with no device and no sound, and an unknown field 900
  that must survive); add appends with all else kept; rename and remove change nothing
  else; a workspace with no file gets one with the input alone; ProPresenter's action
  read for the first input; an action made as ProPresenter writes one; an existing action
  given another input keeps the rest; a fill is an input by its place; Automatic mode
  (`chooseMode` cases); a device's own sound found by name (`ownAudio` cases).
- `tst_capturesettings.cpp`: codec names and which are made; the API names (the twelve
  read from ProPresenter in order from H264, plus the guessed three, `codec_99`, and the
  lists per destination); the seven rates and `rateNear`; Encoding names both ways
  (including `720p25 (2.5 Mbps)`, `1080p29.97 (6 Mbps)`, `2160p30 (30 Mbps)`) and nine
  strings that are refused; `sizeNear` (1366x768 -> 1364x768, 10x10 -> 64x64,
  9000x9000 -> 3840x2160); every start-refusal; `streamUrl` and `serverOf` (a key in the
  address, a user:password, a port, upper-case scheme); file names and `freeName`;
  folders; `timeText` / `clockText`; sound routes; the candidate lists and
  `streamQuality` (6 Mbps 1080p30 gives 26..28, halving the bitrate adds 6, clamps 18 and
  40). **These tables are ideal shared test vectors.**
- `tst_capturefile.cpp`: a file that says nothing; ProPresenter's shape read; a change
  changes only what it is about (everything else byte-equal); destinations kept, removed,
  added; where a file is saved; routing changed and changed back leaves the file as it
  was; presets saved, chosen, replaced, removed; no file; Resi kept until another is
  chosen; an unreadable file left alone.
- `tst_captureaction.cpp`: start (with preset) and stop (asking first) read; another
  action kind is not one; new ones built; one changed into the other; a stop's content
  kept.
- `tst_captureencoder.cpp`: a real file made from pushed frames and mixer sound then
  reopened (size, rate, audio, a frame's colours within tolerance); silence with no
  mixer; H.265 keeps colours; what cannot start says why; an encoder held up 
  (`holdUpMs`) counts drops; a local RTMP listener receives the stream; a server that is
  not there is reported while the file goes on; `probe` says whether an encoder works.
  These are engine-specific: a port writes the same eight cases against its own engine.
- A tap test in `tst_audiomix.cpp` (Part 08).

Scripted tests:
- `tests/ui/t/videoinputs.qml` (Act workspace, pretend device, about 70 checks; what is
  looked at is what is DRAWN): ProPresenter's input read; Settings > Inputs add/rename;
  device chosen, preview red, thumbnail taken; let go when Settings closes; the bin's
  Video Inputs row first; click puts it on the layer, on the output and the operator's
  preview, ringed; colour change follows; a look takes it off one screen and the hidden
  view gets no frames while still held; clear button; the API; let go when nothing shows
  it; Add Action > Video Input, drag from the bin, change input from the action's menu;
  the Fill menu, the file after each step with the rest of the element as it was, undo
  three times back to byte-identical; live in the shape on the output, a tenth of a
  second apart in the preview, still in thumbnails; sound is not the shape's.
  `after_videoinputs` in `run.py` decodes the files with protoc.
- `tests/ui/t/capture.qml` (about 80 checks) with `prepare_capture` / `after_capture` in
  `run.py`, which start FFmpeg RTMP listeners on localhost and afterwards inspect every
  file with ffprobe: defaults; the Live button's place and picture; the window's rows for
  file and stream; key as dots; presets; a four-colour picture captured the right way up
  with each colour in its quarter; unchanged frames repeated not redrawn; green with the
  time; settings locked while running but routing not; the menu; stop; the log; a
  hardware encoder was probed in its own process; the flash-and-beep video (sync
  measured from the file); a held-up encoder -> caution, yellow; the API for all of it;
  server going away and back (red, then green; copy keeps saving; log names the server by
  host only); software encoder on request; Capture actions on slides; a stage screen as
  source; **the key is nowhere in the log**; a capture running at quit leaves a whole
  file.

Self-test and benchmark: the self-test pictures include the toolbar (the Live button's
box) and Settings > Inputs; no benchmark line exercises capture or inputs; both must stay
free when idle (R51, R9).

What a port should test first: (1) the `capturesettings` and `videoinputfile` rule tests,
translated; (2) `capturefile` and `videoinputfile` round-trips on a file with an unknown
field, byte comparison of everything not changed; (3) `serverOf` and a log grep for the
key; (4) the four-colour frame through the real encoder and back; (5) the flash/beep
sync measurement; (6) idle cost is zero.

## 9. Open questions and guesses

- Every item under "What is a guess" in `docs/features/capture.md` (accepted by the
  maintainer 2026-11-28 as they stand, still not known to be ProPresenter's): the Encoding
  list beyond the first; the running look of the Live button; Save Local Copy as two
  destinations; a change making No Preset; file name and default folder; 3 s retry;
  `audio_routing`'s direction and an rtmp block's `encoding` in the API; the three guessed
  API codec names; which codec ProPresenter writes for a stream; how a Capture action is
  written and what a start with no preset means; sound after Mute/Solo.
- For inputs (unconfirmed): what ProPresenter shows for an input that sends nothing; what
  its thumbnails show for an input fill; where Video Input sits in the two menus; the
  API's shape for an input; whether ProPresenter accepts an action without the sixteen
  routed-nowhere channels; whether it renumbers on removal as assumed; the fill's format.
- Never tried: a real streaming service; a capture compared with one of ProPresenter's; a
  real capture card as an input; an input's sound under test.
- For the Mac and Windows sessions to settle on the machine: whether VideoToolbox takes
  BGRA cheaply enough to skip the NV12 pass; MP4 crash safety with `AVAssetWriter`;
  whether a software encoder is still selectable on Apple silicon; sandboxed access to
  Desktop/Documents/Movies for "Save To"; `linkedDevices` for UVC cameras; DeckLink inputs
  through AVFoundation; on Windows the in-box HEVC software encoder, MOV, the shared D3D
  device for camera frames, ContainerId pairing, and whether the probe process is worth
  keeping.
- For the maintainer: RTMP by a client of the app's own (my recommendation on both
  platforms) or by a library (HaishinKit on Apple, FFmpeg on Windows), each a dependency
  to agree; whether a port may put an input's sound through the app's mixer (and so into a
  capture), which differs from Linux; whether the Mac port should offer ProRes; whether
  the iPad's first form really omits inputs (I agree it should, with the files kept).
- The two macros in this part that a port must re-derive, not copy: `kSoundDelay` (R47)
  and the "superfast on 4 threads or fewer" threshold (R43).
