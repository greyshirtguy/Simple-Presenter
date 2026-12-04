# Part 08: Audio: the audio bin, the mixer, routing and meters

The operator has an audio bin (ProPresenter's: playlists of sound files, each piece music
or a sound effect) as a tab of the show controls, a Clear Audio button and F5, a transport
tab for the music, a fade length and a crossfade switch. Everything the app plays (the
audio bin's pieces and the sound of every video; not a video input's) goes through one
mixer of the app's own: each source's channels are sent to the app's channels (up to
sixteen, ProPresenter's "channels", "buses" in its file), which have Mute, Solo and a test
Tone, and those are sent to the sound device's channels by a matrix. Beside the operator's
preview is a peak meter for each of the app's channels while anything sounds. The audience
hears it; nothing of this part is drawn on an output.

## 1. What it does: the rules

### The audio bin's file and a row

- **R1 [Pro: seen in one file of ProPresenter 21.4 from a Mac, six rows]** The audio bin is
  `<workspace>/Playlists/Audio`, an `rv.data.PlaylistDocument` with `type: TYPE_AUDIO`:
  the same tree of folders and playlists as the presentation and media playlist files
  (Part 01). A row is an item whose `cue` has a media action
  (`type: ACTION_TYPE_MEDIA`) whose `media.element` is a sound file
  (`element.audio` is set). `audiocue::isAudio(action)` is
  `action.has_media() && action.media().element().has_audio()`; a row's action is the
  first such action of its cue.
- **R2 [Pro: same file]** How a row plays on from its end is in three places, and is read
  in this order (`audiocue::read`):
  1. **loop** if `media.element.audio.transport.playback_behavior` is anything but
     `PLAYBACK_BEHAVIOR_STOP` (the MEDIA's). `LOOP_FOR_COUNT` gives
     `loopCount = max(1, times_to_loop)`, `LOOP_FOR_TIME` gives
     `loopSeconds = max(0, loop_time)`. A row that loops is "loop" whatever its cue says.
  2. else **next** if the CUE's `completion_target_type` is
     `COMPLETION_TARGET_TYPE_NEXT` (and there is a cue: an action on a slide or in a macro
     has none).
  3. else **stop**. A target that is neither none nor next (random, a named cue) reads as
     stop.
- **R3 [Pro: same file]** Music or sound effect is the ACTION's:
  `action.media.audio.audio_type`, `MEDIA_ACTION_AUDIO_TYPE_TUNE` (0, music, and what an
  action that says nothing is) or `MEDIA_ACTION_AUDIO_TYPE_SOUND` (1, a sound effect).
- **R4 [GUESS: this app's, unconfirmed]** The action has a second place that could say it
  loops, `action.media.audio.playback_behavior`, which that file leaves empty in every row.
  It is read (not STOP means loop) and never written, except that setting a row to stop or
  next puts it back to STOP if a file had used it.
- **R5 [Pro fields; Own reading]** Volume is `element.audio.audio.volume` held to 0..1
  when the `audio` message is there, else 1. Length is `action.duration` when above 0,
  else `transport.out_point - transport.in_point` (not below 0).
- **R6 [Own]** A row is handed to the window as a map: `{ id, name, path, source, missing,
  playback ("stop"|"loop"|"next"), effect, volume, duration, loopCount, loopSeconds }` and
  `sound` only where the media's sound is anything but plain (R43 to R46).
- **R7 [Own; fields Pro]** `audiocue::setPlayback` changes only what says so, and only
  where it differs from what is there (an untouched row is not given a transport it had
  not got): the media's `playback_behavior` (LOOP or STOP); the cue's
  `completion_target_type` (NEXT or NONE), clearing `completion_target_uuid` when it
  changes it. `completion_action_type` is left as found. With no cue, "next" is "stop".
  Anything that is not one of the three words, or not an audio action, is refused.
  `setEffect` sets `audio_type` only where it differs.
- **R8 [GUESS: from the one file, less what was plainly its user's own routing]** A new
  row (`audiocue::make`) is written as: cue `uuid`, `name`,
  `completion_target_type: NEXT`, `completion_action_type: LAST`, empty `hot_key`,
  `isEnabled: true`; one action with `uuid`, `isEnabled: true`, `duration` (only if
  known), `type: ACTION_TYPE_MEDIA`, an empty `media.audio {}`; the media element with
  `uuid`, `url`, `metadata.format` (the file's suffix), `audio.audio.volume: 1`,
  transport `play_rate: 1`, `out_point` and `end_point` (only if the length is known),
  `should_fade_in: true`, `should_fade_out: true`, `times_to_loop: 1`,
  `retrigger: RETRIGGER_SETTING_AUTOMATIC`, and `audio.file.local_url` equal to `url`.
  It writes NO `audio_channels`, no `is_custom_mapping`, no `audio_type`, no
  `playback_behavior`. **[Confirmed by the maintainer, 2026-10-26]**: a piece added to the
  bin goes by Auto (1:1), never by whatever routing other rows of the file have.
- **R9 [Own]** Files taken as sound files, by suffix: mp3, m4a, aac, wav, aif, aiff,
  flac, ogg, oga, opus (`workspacefiles.cpp`, `audioSuffixes`). Others are turned away
  and the count says so. A file is referred to where it is on disk, never copied. Its
  length is found by opening it as a player would and reading the duration, with a limit
  of two seconds; unknown is 0 and then no length is written.
- **R10 [Own]** A row whose file is not on this computer says "missing", is not played,
  and is passed over by a row that the next follows.
- **R11 [GUESS: what ProPresenter gives such an action is not known]** A piece dragged
  onto a slide or a macro gives it a copy of the row's action exactly as the file has it
  (so fields this app knows nothing of go with it), with an id of its own and the row's
  name (`PlaylistFile::audioAction`). It has no playlist: its menu has Stop or Loop and
  Music or Sound Effect only. A playlist dragged gives an
  `ACTION_TYPE_AUDIO_BIN_PLAYLIST` action (Part 05).

### The audio layer, in the show's rules

- **R12 [Own, from the maintainer's description of ProPresenter, 2026-10-12]** Music is
  one piece at a time: music started takes the place of the music playing. Sound effects
  are any number at once, over the music and over each other; the same one clicked twice
  is two. (`showstate.h`: `hasMusic`, `music`, `musicPlaylistId`, `sounds`.)
- **R13 [Own]** Every start is given a number, `play` (`++audioPlays`), put in the
  piece's map. Whatever plays it reports its end by that number. The same file played
  twice is two plays.
- **R14 [Own]** A piece that is `missing` or has no path is not started, a problem is
  logged, and nothing playing gives way to it.
- **R15 [Own; that a playlist does not wrap is a GUESS]** `audioFinished(play, rows)`: a
  sound effect by that number is removed and nothing follows it. If it is the music: the
  music is cleared, and if its `playback` is "next" and it was played from a playlist, the
  first row AFTER its own (found by `id`) in `rows` that has a file is started, in the
  same playlist. `rows` are the playlist's rows as they are NOW, not as they were. None
  after it, or its own row gone: the music has simply ended. A number that is not
  playing changes nothing.
- **R16 [GUESS: nothing follows a sound effect]** A sound effect set to Next plays once
  and nothing follows it. ProPresenter may play the next; not looked at. Put to the
  maintainer on 2026-10-12, unanswered.
- **R17 [Pro enum values; which half each clears is a GUESS]** Clearing: layer
  `CLEAR_TARGET_LAYER_AUDIO` (1) clears the music and every sound effect; layer
  `CLEAR_TARGET_LAYER_AUDIO_EFFECTS` (8) clears the sound effects alone. Clear All clears
  the audio. The Clear Audio button is red while anything plays; F5 does the same
  **[GUESS: that F5 is ProPresenter's key]**.
- **R18 [Own, the maintainer 2026-11-13]** Starting audio does not take the logo down
  (music under the logo). See Part 04 for Clear to Logo.

### How a change sounds (this app's own choices; ProPresenter's fade not looked at)

- **R19 [Own]** One player for each piece sounding (a "voice"). A voice is as loud as
  `clamp(volume * level, 0, 1)`: its row's volume times the fade it is at.
- **R20 [Own]** The two fade curves are a quarter of a circle each, so that two pieces
  crossing are together as loud all the way (equal power):

  ```
  fadeIn(along)  = sin(clamp(along, 0, 1) * pi/2)
  fadeOut(along) = cos(clamp(along, 0, 1) * pi/2)
  ```

  A fade from `from` to `to`: `shape = (to > from) ? fadeIn(along) : 1 - fadeOut(along)`,
  `level = from + (to - from) * shape`. A fade turned round part way starts from where it
  was. On Linux the level is stepped fifty times a second by a timer that runs only while
  a fade is under way, and the mixer smooths each step (R57).
- **R21 [Own; GUESS at ProPresenter]** One fade length serves crossing and clearing:
  0 to 30 s, 1 s unless changed. Crossing is a switch, off to begin with.
- **R22 [Own]** Music taking the place of music: with crossing on and a fade above 0, the
  old piece goes out over the fade while the new comes in from 0 over the same. With it
  off, the old stops and the new starts at full at once.
- **R23 [Own]** Nothing is ever cut in the middle of a wave: a "stop" is a fade out over
  at least 40 ms (`kNoClickMs`). A leaving voice is dropped when its fade is done.
- **R24 [Own]** Music that the next follows, with crossing on: when its position reaches
  `duration - fade` (and only if `duration >= 2 * fade`), it is said to be at its end
  early: it fades to 0 over what is left of it and `finished(play)` is told at once, so
  the next starts under its last moments, coming in from 0 over the fade. With crossing
  off the next starts when it has ended.
- **R25 [Own]** A sound effect starts at once, as loud as it is, whatever the switch.
- **R26 [Own]** Clearing takes the music, or the effects, out over the fade's length; a
  fade of no length is a stop (R23).
- **R27 [Own]** A looping piece loops for good, or `loopCount` times; one with
  `loopSeconds` has come to its end when that time is up, and if still sounding is taken
  out over 40 ms. Nothing in the app sets a count or a time; a file's are honoured.
- **R28 [Own]** A piece that will not play logs a problem and is treated as ended.
- **R29 [Own]** The music's position and length are told four times a second for the
  row's countdown. The music's player is what the audio tab of the transport works (back
  to start, pause, play, skip fifteen seconds, a slider): a pause or a move there is the
  player's alone; the show still has the piece as the music. Sound effects have no
  transport.
- **R30 [Own]** A piece can be started part way (`startAt` seconds, from a timeline,
  Part 12): it is sent there once its file is open and plays nothing before.

### Whether a video is heard

- **R31 [Own]** A background video is silent whatever its file has; a foreground is
  played with its sound, at the volume its file gives it (`workspace::MediaBehaviour`,
  Part 07). A video with nothing to be heard is given no feed at all and its sound is
  not decoded.
- **R32 [Own, asked 2026-11-08]** A slide's background can have its sound played: kept in
  the app's own file `<workspace>/SimplePresenter/Background Sound.json`, never in
  ProPresenter's (section 2). A click on the speaker icon of the slide's thumbnail turns
  it on or off, heard at once in what is playing, taking nothing live and clearing
  nothing.
- **R33 [Own]** A video's sound is as loud as `volume * level`, `level` being how much of
  that instance a transition has on show: a dissolve fades the sound with the picture, a
  cut starts or stops it at once.
- **R34 [Own; a to-do]** A video input's sound does not go through the app's channels: it
  goes to the device by the system's own way, first two channels to first two.

### The app's channels and where sound goes

- **R35 [Pro: its help page on audio routing, read 2026-10-25, and its files]** The app
  has channels of its own between what plays and the device: from 1 to 16
  (`audiorouting::kMostChannels`). Media's channels go to the app's by a matrix of the
  media's; the app's go to the device's by a matrix of this computer's. A matrix
  (`Routes`) is, for each input in order, the list of outputs it goes to, numbered from 0;
  an input can go to several, or none.
- **R36 [Pro file]** The channels are the workspace's:
  `Configuration/Workspace` (`rv.data.ProPresenterWorkspace`),
  `digital_audio_setup.buses[]`, each `{ name, muted, solo, test_tone, master_level }`.
  The first 16 are read; an empty name reads as "Channel N".
- **R37 [GUESS: what ProPresenter starts a workspace with]** A workspace whose file has
  no buses has two, "Channel 1" and "Channel 2", which are NOT written until the list is
  first changed.
- **R38 [Own write rule]** Every change reads the whole file, puts the two defaults in if
  it had none, makes the one change to `buses`, sets `audio_channel_count` to the number
  of buses only if the file already had it non-zero **[GUESS at what that field is]**,
  and writes the whole back atomically. A file that will not parse is left alone and an
  error returned. `test_tone` and `master_level` are never written. Count: the last
  taken off, or new ones added after with default names. A name must not be empty.
- **R39 [GUESS: how Mute and Solo combine, as on a mixing desk]** A channel is heard if
  `!muted && (!anySoloed || soloed)`. Muted and soloed is muted.
- **R40 [GUESS: pitch and level]** A channel's test tone is a 1 kHz sine at 0.1 of full
  (20 dB down), added after Mute and Solo, so a tone on a muted channel is heard and
  metered. It is for now only: never written, so a workspace never opens with a tone on.
- **R41 [Pro: Auto is 1:1]** The device matrix is Auto until changed: app channel n to
  device channel n, as far as both go; the rest nowhere. Once a cell is clicked it is
  this computer's own. Clear is "own, none anywhere". Auto again forgets the own one.
- **R42 [Own]** The device matrix is kept in the app's settings, one for each device:
  key `audio/routes/<the device's id, base64url, no padding>`, value the channels in order
  separated by `;`, each the device channels it goes to separated by `,`: `0;1;5,6;` is
  four channels, the last going nowhere. A matrix kept for four channels, when the count
  becomes six, sends the new ones nowhere (`fitted`).
- **R43 [Pro: its files]** Media's own sound is in ProPresenter's fields of the media
  (`Media.AudioProperties` in `element.video.audio` or `element.audio.audio`):
  `volume`, `is_custom_mapping`, and `audio_channels[]` each
  `{ index, muted, volume, compress_limit, outputs[] { channel_index } }`. Where
  `is_custom_mapping` is not set the media goes by Auto WHATEVER entries it has:
  media channel c to app channel `c % appChannels` (a file of sixteen channels written by
  ProPresenter for a workspace of two has them 0,1,0,1...). **[GUESS]** sound of one
  channel goes to the app's first two.
- **R44 [GUESS: that channel volumes are decibels; every one seen is 0]** A media
  channel's gain is `0` if muted or not a finite number, else
  `10^(clamp(dB, -120, 24) / 20)`.
- **R45 [Pro fields; GUESS at what a ramp is]** Ramps are the transport's
  `should_fade_in` with `fade_in_duration > 0`, and the same for out. The sound alone
  comes in from where the media began to play and goes out before where it stops (its out
  point or the end of its file); one that loops has no ramp out:

  ```
  gain = 1
  if rampIn  > 0 and sinceStart < rampIn:                gain *= fadeIn(max(0, sinceStart) / rampIn)
  if rampOut > 0 and untilEnd >= 0 and untilEnd < rampOut: gain *= fadeOut(1 - untilEnd / rampOut)
  ```

  Gone back to before where it began (a loop, or sent there) the ramp in is done with for
  good.
- **R46 [Own]** What a player is handed of a media's sound (`audiorouting::soundOf`) is a
  map that is EMPTY for plain media (Auto, every channel 0 dB and unmuted, no ramps),
  which is nearly all: `{ outputs (only if custom), gains (only if any is not 1), rampIn,
  rampOut (only where there is one) }`.
- **R47 [Own; fields Pro]** The Media Inspector's Audio tab (there only for media whose
  file has sound) shows the media's channels against the app's, Mapping (Auto, Clear), a
  volume in dB and M for each channel, Ramp In and Ramp Out. A change taken back leaves
  the file byte for byte as it was, ProPresenter's own entries and all: a channel wanted
  as it was when the inspector opened has its entry put back exactly, or taken out if it
  had none; entries beyond the media's channels are left. A change is heard the next
  time the media is played.
- **R48 [Own]** Everything else ProPresenter keeps of sound in the workspace's file (its
  `main_output_device`, that device's routing, `sdi_ndi_device`, `monitor_on_mains`) is
  of the computer it was written on and is left exactly as found.

### The mixer

- **R49 [Own, the maintainer's choice 2026-10-25]** ALL the app's sound goes through its
  own mixer, not only what needs routing, at the cost of some delay. Sources ("feeds"):
  each voice of the audio bin, and each video that is to be heard, in the scene that
  plays it. One tap can take the app's channels as well, for the capture (Part 11). The
  timecode monitor is separate (Part 12).
- **R50 [Own]** It mixes 32-bit float at the device's own preferred rate (48000 where the
  device says none), to as many channels as the device has, up to 32
  (`kMostDeviceChannels`); a file's channels beyond 32 are dropped. Only at the device's
  edge, and only if the device will not take float, is it made 16-bit.
- **R51 [Own]** Each feed has a ring of frames: one writer (the thread that decodes), one
  reader (the device's thread), two counters, no lock. It holds half a second at the
  device's rate. What does not fit is let go of and counted.
- **R52 [Own]** A feed's sound is brought to the device's rate as it is pushed, channel
  for channel with no layout (nothing is mixed into anything else: where each channel
  goes is the mixer's to say), and resampled even where the rates are equal, so that the
  small corrections of R55 can be made from the first stretch.
- **R53 [Own; measured 2026-10-25/26]** A feed is not heard until its ring holds

  ```
  target = max(rate * 0.040, largestPush + largestRead + rate / 200)
  ```

  frames: the largest stretch its player has sent, the largest the device has asked for,
  5 ms more, and at least 40 ms (`kLeast`). When first heard, anything over `target` is
  skipped, so it is no later than it must be. A feed whose sound has ended (it said so,
  or it has sent nothing for `2 * target` frames of mixing) is heard with what it has.
  The device's first read after it starts is not counted in `largestRead`.
- **R54 [Own]** A feed that runs dry while heard is not heard again until it has its
  `target` again. If its player sends again within a quarter of a second, that was a gap
  and is counted (logged); if not, the player had stopped, which is no gap. A ring more
  than 150 ms over `target` (the device was held up) has the excess skipped and counted.
- **R55 [Own]** Keeping in step with the device's clock: while a feed is being mixed, at
  each push `average += (fill - average) * 0.02`; after 100 pushes the average is taken
  as where it settled; from then `over = average - settled`, and if
  `|over| > rate * 0.002` the resampler is asked for `delta = round(-over / 4)` samples a
  second, held to `+/- rate / 200` (half a percent). Forgotten when the feed stops being
  mixed.
- **R56 [Own]** Mixed in parts of 1024 frames. In each part, in this order: every feed's
  frames are added into the app's channels by its pairs (media channel, app channel,
  channel gain); app channels not heard (R39) are emptied; tones are added; each
  channel's peak is taken; the channels are handed to the tap; they are added into the
  device's channels by the device matrix; the device's samples are held to -1..1.
- **R57 [Own]** A feed's loudness is one number set from the operator window's thread; a
  change is made evenly across the next part, never at once. A feed first heard is heard
  at its loudness from its first frame. A feed that has left fades to 0 over one part
  and is let go of.
- **R58 [Own]** Changes from the operator window (the channels, the matrices, the list of
  feeds, a feed's settings) are made under a lock that the device's thread only TRIES; if
  it is held at that moment the mixer goes on with what it had and takes the change a
  part later. The device's thread never waits.
- **R59 [Own]** A ramp is told the mixer with where the player is each time the player
  says (corrected by what the ring has waiting: that much before); between, the mixer
  moves the ramp on by what it has mixed. When told again and the two are near (same
  lengths, within 0.25 s) the mixer runs its ramp at most a tenth faster or slower until
  they agree, and does not jump; otherwise it takes what it is told.
- **R60 [Own]** The log says, once for each feed, how far behind its player it is heard
  as far as the app can see (what the mixer kept, and what the output buffer holds), and
  says when a feed's sound broke off and came back, and when sound was let go of. The
  same number is on the screens' performance statistics.

### The device

- **R61 [Own]** The device is the one chosen in the settings, or the system's own where
  none is, followed if the system's changes. A chosen device that is not there now is
  said to be gone in the settings and sound goes to the system's own until it is back.
  Which device is this computer's, kept in the app's settings and never written to
  ProPresenter's file.
- **R62 [Own]** The system is not asked after its devices as the app starts. The device
  is opened when the first feed is made (as its file is being opened) or a tone is put on,
  and closed 30 s after the last feed has gone with no tone on (looked at every half
  second). Nothing runs while nothing plays.
- **R63 [Own; tried on PipeWire 2026-10-25]** It is opened by its number of channels
  alone, with no layout, so that channel n sent is the device's channel n. Told that
  six channels are a surround layout, the sound service moved them about.
- **R64 [Own]** The output buffer is 30 ms (`kDeviceMs`). The device runs on a thread of
  its own that does nothing else.
- **R65 [Own]** A device chosen while something plays takes over at once. A device that
  is another now (unplugged, the system's choice changed) is closed and the new one
  opened, said in the log. No device at all is a logged problem.
- **R66 [Own; found 2026-11-30]** As the app begins to quit the device is let go of
  there and then, and never opened again. See section 4.

### Levels and meters

- **R67 [Own; the scale a GUESS at ProPresenter's]** What is measured is the PEAK (the
  largest absolute sample), not RMS: of each of the app's channels, after Mute and Solo
  and with its tone, before the device's matrix (a channel that goes nowhere on the device
  is metered all the same) and before the samples are held to full (so clipping shows).
  The mixer keeps the most since it was last asked.
- **R68 [Own]** How far up a bar a peak comes: `clamp(1 + 20*log10(min(1, peak)) / 60,
  0, 1)`: the top is 0 dB, the foot 60 dB down, each tenth 6 dB.
- **R69 [Own]** A bar goes up to a new peak at once and falls its whole height in 0.45 s
  (`kFall`): `shown = clamp(max(level, shown - seconds / 0.45), 0, 1)`.
- **R70 [Own]** The meter asks ten times a second, only while something sounds or a bar is
  still falling. Each level is rounded to a sixtieth (1 dB) and a change is told only if
  some bar moved by that. Nothing playing and every bar at 0: the clock stops and the
  meters are unmade.
- **R71 [Layout: the maintainer's description of ProPresenter's, 2026-11-07. GUESSES: an
  odd count fills the left first; which channel is where above eight; the colours; that
  ProPresenter's meters are of its channels and not the device's]** Bars up the preview's
  edges: 2 bars, both on the left; 3 or 4, two on each edge; 5 to 8, four on each;
  above 8, eight on each, two to a column at half height (the first four along the top,
  the next four under them). The left fills before the right gets any. Green to 0.8 of
  the height, yellow from 0.8 to 0.95 (the top 12 dB), red above (the top 3 dB).
- **R72 [Own settings]** How many channels have a bar: 2 to 16, 2 unless changed. How
  solid the bars are: 0.05 to 1, 0.5 unless changed. Both this computer's.

### What is kept in the app's own settings

`audioFade` (0..30, 1), `audioCrossfade` (false), `audioDevice` ("" for the system's),
`audioSplit` (the height of the playlists over the pieces, at least 36), `audioMeters`,
`audioMeterOpacity`, and `audio/routes/<device>`.

## 2. ProPresenter's files it reads and writes

| File | Message | Read | Written |
|---|---|---|---|
| `Playlists/Audio` | `rv.data.PlaylistDocument`, `type: TYPE_AUDIO` | the tree, each row's cue and media action | rows added, removed, moved; playlists and folders made, renamed, removed; of a row: `transport.playback_behavior`, the cue's `completion_target_type` (and `completion_target_uuid` cleared), `action.media.audio.audio_type`, the media's `AudioProperties` and transport fades (Audio tab), playback markers (Part 07) |
| `Configuration/Workspace` | `rv.data.ProPresenterWorkspace` | `digital_audio_setup.buses[]`: `name`, `muted`, `solo` | the same three, the number of buses, and `audio_channel_count` only where it was already non-zero |
| a presentation, the media bin, a macro | the media `Action` | the media's `AudioProperties` and transport, for `sound` | the copied audio action (R11); the Audio tab's changes |
| `<workspace>/SimplePresenter/Background Sound.json` | the app's own, JSON | `played[]` | entries added and removed |

Fields and traps:

- `Media.AudioProperties { volume = 1; repeated Media.Audio.Channel audio_channels = 2;
  is_custom_mapping = 3 }`; `Media.Audio.Channel { index = 1; muted = 2; volume = 3;
  compress_limit = 4; repeated Output outputs = 5 { channel_index = 2 } }`. Channels are
  numbered from 0. ProPresenter writes entries for each of the media's channels, or for
  sixteen, or none at all; entries mean nothing unless `is_custom_mapping` is set.
  `compress_limit` is kept and not acted on.
- `Media.TransportProperties`: `fade_in_duration = 7`, `fade_out_duration = 8`,
  `should_fade_in = 9`, `should_fade_out = 10`, `playback_behavior = 12`,
  `loop_time = 13`, `times_to_loop = 14`. ProPresenter writes `should_fade_*: true` on
  every media with no length; a ramp exists only where the switch is on AND the length is
  above 0. Media the app made for videos has the switches false. So the Audio tab's
  change keeps both fields of each ramp as they were when it opened (`fadeIn`, `fadeOut`
  as `{ on, seconds }`), to be able to put them back exactly; setting a length puts the
  switch on; setting none clears the length and leaves the switch.
- `DigitalAudio.Bus { name = 1; muted = 2; solo = 3; test_tone = 4; master_level = 5 }`.
- A real file the fixture is modelled on has every piece custom-mapped to app channels 2
  and 3 (the third and fourth): played on a stereo device with Auto device routing such a
  bin is silent, exactly as it would be in ProPresenter. That is the workspace owner's
  routing doing its job, not a fault; do not warn about it.
- The URL of a sound file is as Part 01 has URLs (`absolute_string`, `platform`,
  `local { root, path }`); a new row's `audio.file.local_url` is a second copy of it.
- `Background Sound.json`: `{ "about": "...", "played": [ { "presentation": "<uuid>",
  "path": "Libraries/x/y.pro", "name": "y", "slide": "<cue uuid>" } ] }`. A slide is in it
  only while its background's sound is played. Every other key of the file and of an
  entry is kept on writing; an entry that says too little, and the same slide twice, are
  left out on reading. Nothing is written when it is already as asked (the file is not
  made for a background muted that was never played).

## 3. How the Linux app does it

Rules, plain C++ with unit tests:

- `src/audiocue.h/.cpp`: R1 to R8 on the proto messages themselves.
- `src/audiolevel.h/.cpp`: `metered`, `settled`, `fadeIn`, `fadeOut`; and `peaks` of a
  raw stretch of samples (used by the tests only since 0.125: the meter now takes its
  peaks from the mixer).
- `src/audiorouting.h/.cpp`: `autoMedia`, `autoDevice`, `fitted`, `toggled`, `same`,
  `heard`, `gainOf`, `rampGain`, `soundOf`.
- `src/audiosetupfile.h/.cpp`: the buses in `Configuration/Workspace`.
- `src/backgroundsoundfile.h/.cpp`: the JSON's rules (`read`, `write`, `with`,
  `without`, `has`).
- `src/audiomix.h/.cpp`: `Ring`, `Feed`, `Config`, `Mixer`: the whole mixer with no
  device and no player in it.
- `src/showstate.*` (Part 04): `startAudio`, `playAudio`, `audioFinished`, `clearAudio`,
  `clearAudioEffects`, `playPlaylist`.
- `src/playlistfile.*` (Part 01): `loadAudio`, `addAudio`, `setAudioPlayback`,
  `setAudioEffect`, `audioAction`, `setMediaSettings(..., Audio)`.
- `src/mediasettings.*` (Part 07): `sound`, `soundChange`, `apply` for the Audio tab.

What touches the system:

- `src/audiolayer.h/.cpp`: `AudioLayer` (a QML singleton): the voices, their fades, the
  crossing, the device choice and the list of devices.
- `src/audiomixer.h/.cpp`: `AudioMixer` (a QML singleton): the channels, the device and
  its thread, the per-device routes in the settings, the half-second watch; `MixOutput`
  and `MixDevice` (the output and what it pulls from); `AudioFeed` (a QML type: what a
  player is given in place of an output of its own).
- `src/audiometer.h/.cpp`: `AudioMeter` (a QML singleton): the 100 ms clock and the 16
  levels.
- `src/audioprobe.h/.cpp`: a file's length. `src/mediachannels.h/.cpp`: a file's channel
  count and names, read on a pool thread.
- `src/backgroundsound.h/.cpp`: `BackgroundSound` (a QML singleton) and
  `backgroundsound::played`, safe from any thread behind a lock, for whatever reads a
  presentation.

QML:

- `qml/AudioPanel.qml`: the bin: playlists on the lighter ground over pieces on the
  darker, a draggable line between, the count and + over the pieces, the crossing switch,
  the filter box and the fade's slider and number along the bottom, the row menu, drags.
  Nothing of it is made until its tab is first come to.
- `qml/AudioRouting.qml`: the Channel Routing window. `qml/RoutingMatrix.qml`: one matrix,
  used there and in the Audio tab; made only where shown, one click area a row.
- `qml/AudioGlyph.qml`: the app's own drawings (music, sound, next).
  `qml/SpeakerGlyph.qml`: the speaker on a slide's thumbnail.
- In other files: the meters in `qml/PreviewPanel.qml` (component `Meters`); the Audio
  section of `qml/SettingsScreen.qml`; the Audio tab of `qml/MediaInspector.qml`; the
  `AudioFeed` inside `qml/MediaContent.qml`; the wiring in `qml/Main.qml`.

The flow of a click on a piece: `AudioPanel` -> `Show.playAudio(row, playlistId)` ->
`show::State::startAudio` (the rules) -> effect `Audio` -> signal `audioStarted(map)` ->
`AudioLayer.start(map)`: makes an `AudioFeed` (which opens the device if it is not open),
gives it the media's `sound`, makes a player with no output of its own and hands the feed
its sound. At the end the player says so -> `AudioLayer.finished(play)` ->
`Show.audioFinished(play, the playlist's rows now)` -> perhaps another `audioStarted`.
Clears go `musicCleared` -> `AudioLayer.stopMusic()`, `soundsCleared` ->
`AudioLayer.stopSounds()`.

Threads:

- **The operator window's thread**: the show's rules, `AudioLayer` (players are started
  and stopped here; a 20 ms timer only during a fade; a 250 ms timer only while music
  plays), `AudioMixer` (configuration, the 500 ms watch only while the device is open),
  `AudioMeter` (100 ms only while sounding). It never touches samples.
- **Each player's own decoding thread**: hands each stretch of decoded sound straight to
  `Feed::push` (resample, ring write). The operator window, however busy, is never in its
  way.
- **The "Sound" thread**: the output pulls from `Mixer::mix`. Nothing else runs on it.
- **A pool thread**: `mediachannels::read`.
- **The thread that draws**: nothing of this part. The meters reach it as a list of 16
  numbers at most ten times a second, and only the small bars change.

What crosses to QML: rows as maps (R6); `AudioMixer.channels` as
`[{ name, muted, solo, tone }]`; `deviceRoutes` and `mediaRoutes(...)` as lists of lists
of numbers; `AudioMeter.levels` as 16 numbers; `AudioLayer.devices` as
`[{ id, name, usual }]`; `AudioMixer.heardAfter` as `{ total, mixer, qt }` in ms.

`audioprobe::seconds` runs where it is asked (the operator window's thread, when files are
added), spinning a nested event loop that keeps input for afterwards. It is the one place
here that waits on a file from that thread; a port should make it asynchronous.

## 4. Why it is the way it is

- **2026-10-12, the audio bin** (commits `04d1061`, `cc6f6dd`, `21d5a62`, `845369e`).
  Built from the maintainer's description of ProPresenter's bin and one file of its own.
  Then each piece had a system player with its own output, and the meter was fed taps of
  what each decoded. A first build was 15 to 20 ms slower to start because opening the
  audio playlist re-read every list: opening it must only set the list of pieces, and
  nothing of the bin is made until its tab is come to.
- **2026-10-13** (`e2ae7b8`): a right click on a piece far down the list sent the list
  back to its top. The list is given its rows by hand and keeps its scroll position while
  the playlist and the filter are the same. Any list that is read again whole after a
  change needs this.
- **2026-10-25/26, routing** (`00baba4`). The maintainer chose that the app mixes ALL its
  sound, and agreed to the resampling library. Facts found on the way:
  - a player with only a buffer tap and no output hands its sound out in real time, about
    15 ms after the media time of the picture, in stretches of 21 to 23 ms for a video
    (1024 frames) but 93 ms for a WAV file (4096 frames), in the file's own rate and
    channels, as float;
  - the output asked for 2048 frames at once (43 ms). So the fixed 40 ms first tried ran
    dry: the fill became adaptive (R53). (`audiomix.h` still puts those 2048 frames down
    to the tests' sound device. The next day's fix says otherwise: they were the
    framework's own buffered read, 16 KB being 2048 frames of stereo float, and since
    then that device takes 1024 at a time. The adaptive rule is right either way.)
  - the players go by the computer's clock and the device by its own, some hundredths of
    a percent apart: left alone a ring fills or empties over an hour (R55);
  - CPU while a video with sound plays was level, about 9% of a core either way
    (8.9% against 9.2 to 9.4%).
- **2026-10-26, "Sound is heard sooner"** (`88cb728`). The maintainer's sync tests found
  sound about 63 ms later than it need be (two frames at thirty a second). Two causes:
  the framework read from the app 16 KB at a time (43 ms of stereo) into a buffer of its
  own besides the device's, fixed by opening the app's side unbuffered; and the mixer
  took the device's first fill of its whole buffer for the most it takes at a time, and
  began each sound with more in hand than it needs. After: at least 79 ms on the tests'
  device, 49 kept by the mixer and up to 30 in the output buffer; before it was about
  100 ms for a video and 170 ms for a WAV. What the sound service and the card hold
  beyond that the app cannot see. A screen's video delay (Part 09) can hold the picture
  back to meet it; doing that by itself is a to-do.
- **2026-10-26, the maintainer's correction**: I had written a warning that their bin's
  routing to channels 3 and 4 was a pitfall. It is deliberate ("a great example of
  achieving a goal with custom routing"). A new piece goes 1:1. Do not repeat.
- **2026-11-07, a bar a channel** (`413d1ff`). Until then two bars showed what the DEVICE
  was sent (odd channels on one, even on the other), so a workspace of four channels
  showed two. With the default of two bars a bin routed to channels 3 and 4 shows nothing
  until the setting is raised: said to the maintainer, left so.
- **2026-11-08, background sound** (`b95b8c9`): after a service in which a video dropped
  on a slide had no sound and nothing said so. Kept in a file of the app's own because
  ProPresenter has no field for it and drops what it does not know.
- **2026-11-30/12-01, the crash at the program's ending** (`5acba63`, 0.145). Qt 6.10's
  PipeWire code crashed now and then after the app had closed, because a stopped output
  was let go of only after an event on a thread the app had already ended, so the stream
  was still being called when the library took it apart. The fix was Qt-specific (reset,
  not stop; let go at `aboutToQuit`; end the process without the exit handlers) and none
  of it carries over. **The general lesson does**: stop the output, wait until its
  callback can no longer run, and release it, while the app is still fully alive, before
  anything else is taken down; and have a test that the system no longer has a stream of
  the app's once it has begun to quit.
- **A small capture buffer halves the sound** (Part 12 found it): an input opened with a
  20 to 30 ms buffer on the tests' sound service delivered half the samples. The lesson
  for a port: do not assume a requested buffer size is honoured or harmless; measure what
  arrives.
- **Do not repeat**: opening the device with a named channel layout for discrete routing
  (R63); a buffered pull source between mixer and device; counting the device's first
  fill; softening the first frames of a sound; jumping a ramp to what the player says
  (heard as steps); stepping a fade only on the operator window's thread without
  smoothing in the mixer; taking a lock on the device's thread.
- **Never heard through real hardware of more than two channels.** The maintainer was to
  borrow an interface. Everything multichannel was checked on virtual devices by
  recording.
- The benchmark plays no sound and never opens the mixer; nothing here is on the path of
  a slide change. The `audio` scripted test checks that while a piece plays the window is
  drawn no more often than the meter moves.

## 5. What is Qt's or Linux's and does not carry over

- **Qt Multimedia's player** decodes and clocks every piece; the app only takes its
  decoded sound from a buffer tap, which is why there are two clocks to reconcile (R55)
  and a priming delay (R53). A port that decodes sound files itself, pulled by the
  device's clock, needs neither for those files.
- **Qt's pull-mode output** on its own thread is the device callback. **PipeWire** is the
  system mixer behind it: it takes any channel count and rate. The crash at exit, the
  `reset()` and the exit without handlers are all of that pair.
- **libswresample** resamples and makes the small rate corrections. **libavformat** reads
  a file's channel count and names (FFmpeg's short names: FL, FR, FC, LFE, ...).
- **Device ids** are opaque bytes, kept as base64. **QSettings** keeps the app's own
  settings.
- **QML habits**: singletons reached by name; a `Loader` so that meters and feeds do not
  exist while unused; maps and lists handed over as plain data.
- The tests' private sound service (`tests/ui/audio/pipewire`: null sinks of 2, 6 and 8
  channels and a virtual source), `pw-record`, `pw-dump`, `pw-cat` and `pw-link`.

## 6. Building it again: Apple

**Port `audiomix`, `audiorouting`, `audiolevel`, `audiocue`, `audiosetupfile` and
`backgroundsoundfile` as they are** into the shared core: they are plain rules with unit
tests, and nothing in them is the platform's. The mixer's render path must stay free of
allocation, locks, Objective-C messages and Swift reference counting: fixed buffers
through unsafe pointers, and atomics from the `Synchronization` module (`Atomic`, to
check which OS it needs) or a few lines of C with `stdatomic.h` in the package. The
alternative, building the graph out of `AVAudioMixerNode` and the matrix mixer audio unit
(`kAudioUnitSubType_MatrixMixer`), is native and has its own metering, but the rules
would then live in the system's units where the shared tests cannot reach them: not
advised.

**The device (macOS).**

- Output through `AVAudioEngine`: an `AVAudioSourceNode` whose render block calls the
  mixer, connected straight to `engine.outputNode` (known). Its format: float32, the
  device's rate, the device's channel count, with a DISCRETE layout
  (`kAudioChannelLayoutTag_DiscreteInOrder | channels`) so that nothing is remapped
  (R63; to check on a device of more than two channels). The block's buffers are one a
  channel, not interleaved: write the device matrix's sums a channel at a time.
- Choosing the device needs Core Audio's HAL (known): `kAudioHardwarePropertyDevices` for
  the list, `kAudioHardwarePropertyDefaultOutputDevice` with a property listener for the
  system's own, `kAudioDevicePropertyDeviceUID` for an id that lasts (a string: the
  settings key needs no base64), `kAudioDevicePropertyStreamConfiguration` on the output
  scope for the channel count, `kAudioDevicePropertyNominalSampleRate`. The engine is
  pointed at it with `kAudioOutputUnitProperty_CurrentDevice` on
  `engine.outputNode.audioUnit` (known; `auAudioUnit.setDeviceID` is the newer spelling,
  to check).
- A device going away or changing format arrives as
  `AVAudioEngineConfigurationChange`: the engine has stopped; resolve the device again,
  reconnect, restart (R65).
- Keep R62: start the engine at the first feed or tone, stop it 30 s after the last. A
  running engine keeps the device awake and a render thread turning.
- Buffer: the HAL's `kAudioDevicePropertyBufferFrameSize` (512 frames is about 11 ms at
  48 kHz). With a pull model the 30 ms of R64 is not needed.
- At quit: `engine.stop()` in `applicationWillTerminate`, before anything else goes
  (section 4's lesson). No crash of this kind is known on Apple.

**The audio bin's pieces.** Decode them yourself: `AVAudioFile` read on a feeder thread
into the feed's ring, converted to the device's rate by `AVAudioConverter`, kept topped up
to a watermark. The device's callback is then the only clock: no drift correction (R55),
and `target` (R53) is just the watermark. Loops, `loopCount`, `startAt`, the early
hand-over of R24, playback markers and the transport's seek and pause all become
arithmetic on frames played, which is exact where the Linux app goes by a player's word
every so often. `AVAudioPlayerNode` with scheduled files is the simpler road, and is fine
for a first milestone, but it sums to its own output format and cannot send a file's third
channel to the app's fifth without the mixer above.

- Formats: Core Audio reads mp3, m4a/aac, wav, aif/aiff, caf and flac (known). It does
  NOT read Ogg containers (ogg, oga, opus): see section 9.
- A file's length: `AVAudioFile.length / processingFormat.sampleRate`, or
  `AVURLAsset.load(.duration)`, off the main thread (R9; the Linux app blocks for it).
- A file's channels and their names: `AVAudioFile.fileFormat.channelCount` and its
  `channelLayout`; for a video, the audio track's format description
  (`CMAudioFormatDescriptionGetChannelLayout`). Map Core Audio's channel labels to the
  short names the Linux app shows (FL, FR, FC, LFE, BL, BR ...) so the Audio tab reads
  the same.

**A video's sound.** `AVPlayer` plays its own sound to a device and cannot route
channels. Three roads, in the order I would try them:

1. An `MTAudioProcessingTap` on the player item's audio mix (known for local files; it
   does not work for streamed media): its process callback hands over the decoded sound,
   which is pushed to a feed exactly as on Linux, and the callback then silences the
   buffer so the player itself is not heard. This is the Linux design and R53 to R55
   apply as they stand. To check: that the tap's samples are in time with the picture
   when the player's own output is another device than the mixer's; if they are two
   devices there are two clocks and R55's correction is needed (a varispeed unit, or the
   converter's rate nudged). Point the player at the mixer's device
   (`AVPlayer.audioOutputDeviceUniqueID`, macOS) so there is one clock.
2. Play the video with its sound tracks switched off, and decode its sound yourself
   (`AVAssetReader` on the audio track) into a feed, started together with the player by
   host time (`AVPlayer.setRate(_:time:atHostTime:)`). Sample-exact, no added delay, and
   the app's delay behind the picture goes away; but every seek, pause, loop and rate
   change has to be mirrored.
3. `AVSampleBufferAudioRenderer` with a render synchronizer, if Part 07 ends up driving
   video by sample buffers itself.

I do not know of a public `AVPlayerItemAudioOutput`: to check before planning on one.

**Fades.** The Linux app steps a fade on the operator window's thread and lets the mixer
smooth it. Better here: give the feed the fade itself (from, to, start frame, length, the
curve of R20) and let the render path compute it, so a busy main thread cannot be heard.
The `audio` test's expectations (a meter part way down part way through a fade) hold
either way.

**The meter.** A 10 Hz timer on the main queue only while sounding, reading the mixer's
atomics; draw the bars as plain layers with implicit animations off, or a small `Canvas`.
Do not publish 16 levels through an observable object the whole operator window watches:
only the bars may be invalidated (R70).

**The sandbox and the App Store.** Playing sound needs no entitlement. Sound files are
"referred to where they are on disk", which a sandboxed app cannot open by path alone: a
file outside the workspace folder needs a security-scoped bookmark of the app's own
(kept in the app's storage, never in ProPresenter's file), made when the file is added or
when the user grants its folder (Part 01). No FFmpeg is needed for this part except for
Ogg (section 9).

### On the iPad

- `AVAudioSession`, category `.playback`, made active at the first feed and inactive
  after the linger of R62 (to check that this does not fight an external screen's own
  sound route). The app does not choose the device: the system's route is it, and the
  user changes it with the system's route picker (`AVRoutePickerView`). So the first
  form has NO device list in the settings, and R61 becomes "the route as it is,
  followed when it changes" (`routeChangeNotification`). Handle
  `interruptionNotification` (a call): what was playing resumes or is said in the log to
  have stopped.
- More than two channels is possible (HDMI, a class-compliant USB interface):
  `maximumOutputNumberOfChannels`, `setPreferredOutputNumberOfChannels` (to check). The
  first form keeps the app's channels (they are the workspace's, and media's routing
  names them, so they must be read and honoured), Mute, Solo and Tone for each as a
  plain list, and Auto to the route's channels. It drops the Channel Routing matrix and
  the per-device memory of it. A channel beyond the route's goes nowhere, as on Linux.
- Kept: the bin (playlists, pieces, click to play, the row's menu), music and effects,
  fades and crossing, Clear Audio, the meters, whether a background is heard. Left out of
  the first form: the Media Inspector's Audio tab (the routing, volumes and ramps a file
  already has are still honoured when it plays), adding files by drag from other apps
  (use the document picker), dragging a piece to a slide or a macro.
- Whether sound should go on when the app is in the background (the `audio` background
  mode) is the maintainer's to say; the first form does not ask for it.

## 7. Building it again: Windows

**Port the same six plain files** to C#, with their tests. On the render path: no
allocation (preallocated arrays, `Span<float>`), `Interlocked` and `Volatile` for the
ring's counters and the peaks, `Monitor.TryEnter` for R58. A blocking garbage collection
can still stall a managed render thread: keep the 30 ms of R64 in the endpoint's buffer,
and keep R60's log of gaps so that it is seen if it happens (to measure on the NUC).

**The device.** WASAPI in shared mode, event driven (known): `IMMDeviceEnumerator` for
the endpoints and the default, `IAudioClient` (or `IAudioClient3` for a shorter period)
initialised with `AUDCLNT_STREAMFLAGS_EVENTCALLBACK`, `IAudioRenderClient`, a dedicated
thread that waits on the event, registered with MMCSS ("Pro Audio"). Through NAudio
(`WasapiOut`, `MMDeviceEnumerator`; MIT) or interop generated by CsWin32 with no run-time
library: either is a dependency for the maintainer to agree.

- In shared mode the format is the engine's (`GetMixFormat`): float32, the endpoint's
  rate and channel count as Windows is set up for it. Feeds are resampled to that rate
  (R52). Its `WAVEFORMATEXTENSIBLE` carries a channel mask: match it, and send channel n
  as the endpoint's channel n (R63).
- The endpoint id string lasts and is the settings key as it is.
  `IMMNotificationClient` tells of a new default and of a device coming or going (R61,
  R65); `AUDCLNT_E_DEVICE_INVALIDATED` on the render thread means reopen.
- **A trap to check on real hardware**: many interfaces show Windows only stereo pairs
  as separate endpoints, and their full channel count only through ASIO. The matrix can
  then reach only what the chosen endpoint has. ASIO support (NAudio has `AsioOut`; the
  SDK has its own licence) is a decision for the maintainer, not for the first form.
- At exit: stop the client and join the render thread before the process ends, releasing
  the COM objects on the thread that made them.

**Simpler roads and what they cannot do.**

- `AudioGraph` (`Windows.Media.Audio`): file and frame input nodes, submixes, a device
  output node, a gain on each connection. It cannot send one channel of a source to a
  chosen channel of the device: connections are whole nodes and channel counts are
  converted for you. So no media matrix, no device matrix, no per-channel meter. Not
  enough for this part.
- XAudio2 (part of Windows; through Vortice or CsWin32): a source voice a feed, a submix
  voice with as many channels as the app has, a mastering voice on the device, and
  `SetOutputMatrix` on each send IS a routing matrix, with a volume meter effect for
  peaks. It could carry the whole design natively, at the cost of the rules living in
  its graph and not in the shared tests. A fair second choice.

**The audio bin's pieces.** Decode them yourself on a feeder thread into the feed's ring
(as section 6): `IMFSourceReader` asked for `MFAudioFormat_Float`, with the resampler
MFT, or NAudio's `MediaFoundationReader` and a resampler. Media Foundation reads mp3,
aac/m4a, wav and flac (known); AIFF and the Ogg family are to check (section 9).

**A video's sound.** Whatever Part 07 plays video with must be able to hand over its
decoded sound in time with its picture, or be played without sound while the app decodes
the sound itself and keeps the two together. `MediaPlayer` and `IMFMediaEngine` render
their own sound to an endpoint and offer no tap (to check): with them the first milestone
would be "a video's sound goes to the chosen endpoint by Auto, unrouted and unmetered",
which drops R35 to R47 for video and must be said plainly. A media session with a sample
grabber sink on the audio stream, or a source reader for the audio beside the video
path, or FFmpeg for both, each give the samples.

**The meter.** A `DispatcherQueueTimer` at 100 ms only while sounding; bars as
Composition sprite visuals or one small Win2D canvas. Not sixteen bound properties
through XAML layout.

**Settings.** The per-device routes in the app's own settings store under the same key
and the same `0;1;5,6;` text, so a test can read it the same way.

## 8. Tests that hold it

Unit tests (`tests/unit/`), each a specification that ports almost line for line:

- `tst_audiocue` (21 cases): a row told by its media being a sound file; next from the
  cue; loop from the media whatever the cue says; neither is stop, and a random target is
  stop; an action with no cue cannot be next; a count or a time told with loop; the
  action's own word believed; music or effect from the action; volume and length;
  the row's map; each setter changes its one field and nothing else, and changes nothing
  where it is already so; from loop to next stops the loop; a named target given up;
  what is not audio refused; unknown fields kept; a new row field for field (R8), and
  one of unknown length.
- `tst_audiolevel` (10): peaks of a stretch in every sample format; `metered` at 1, 0.5
  (0.9), 0.1 (2/3), 0.01 (1/3), 0.001 (0); `settled` up at once, down by half in half of
  `kFall`, never below the level, never out of 0..1; the fades' ends and that they only
  go one way; `fadeIn^2 + fadeOut^2 == 1` at every point.
- `tst_audiorouting` (7): `autoMedia` (2x2, 2x4, 16x2 round again, 6x4, 1x2 to both, 1x1,
  none, no app channels); `autoDevice`; `fitted` and `toggled` and `same`; `heard`
  including muted-and-soloed; `gainOf` at 0, muted, -6.0206, +6.0206, not a number;
  `rampGain` at the ends, the middles, with no end known, and both at once; `soundOf` on
  media as ProPresenter writes it (empty), custom, a channel down and one muted, ramps
  only where switched on, audio the same, a picture nothing.
- `tst_audiosetupfile` (6): no file (two defaults, nothing written); ProPresenter's four
  read; the count up and down with everything else in the file kept;
  `audio_channel_count` kept in step only where the file has one; names, mutes, solos;
  a file that will not parse left alone.
- `tst_audiomix` (17): stereo as it is with its peaks; the tap to a second mixer; routed
  to chosen device channels; Auto round the app's channels; one channel to both; mute,
  solo and the tone (0.1, 40 crossings in a fiftieth of a second); channel gains and a
  loudness change made evenly over a part; 440 Hz at 44.1 kHz heard as 440 Hz at 48 kHz;
  not heard until it has its fill, and heard at once when ended; a WAV's stretches
  against a device asking 2048 frames, ten simulated seconds with no silence, and held
  exactly `4459 + 2048 + 240` frames when first heard; the device's first fill not
  counted (`1024 + 1024 + 240`); meters of the app's channels (routed nowhere but
  metered; muted is 0; only as many as asked are taken); gaps counted and stops not;
  leaving fades out over a part; never past full; ramps with no step bigger than 0.0005 a
  frame; kept in step over forty simulated seconds with a device a tenth of a percent
  fast.
- `tst_backgroundsoundfile` (3), `tst_mediachannels` (2: WAV files of two and six
  channels with and without a layout, and read off the thread).
- Also `tst_showstate` (the audio layer's cases), `tst_clearfile`,
  `tst_playlistactions`, `tst_mediasettings` (sound and its change undone).

Scripted tests (`tests/ui/t/`), which play into the private sound service:

- `audio` (about 130 checks, with `prepare_audio` and `after_audio` in `run.py`): the bin
  read from a file made as ProPresenter writes one; rows drawn; click to play; music in
  place of music; effects over it and over each other; the next past a missing file;
  a loop still playing after its length; Clear Audio, F5 and the first clear group;
  fades by the meter part way down; crossing; the filter; the split; files added and
  others turned away; the list keeping its place; a playlist made; a piece dragged to a
  slide, to a macro by way of the tab, and to the strip; the device chosen; settings
  kept. Afterwards the bin's file is compared with what it was given: untouched rows to
  the letter, the changed row with one line different, the added row laid out as R8.
- `sound`: a background silent and a foreground heard; its sound rising and falling with
  a dissolve; the log; and that the sound service has one stream of the app's while the
  device is open and none once the app has begun to quit.
- `mediaaudio`: the Audio tab for a piece and for a video, clicks, Auto, a ramp heard on
  the meter, and every change taken back leaving both files as they were to the byte.
- `routing`: the count, the routing window worked by clicks, the meters' count, layout
  and opacity by what is drawn; and `run.py` records the eight-channel device all through
  and finds sound on its fifth channel (the 1 kHz tone) and eighth (the piece's 440 Hz)
  and on no other (`after_routing`).
- `backgroundsound`: the speaker, heard at once, the app's own file, ProPresenter's file
  untouched.

The self-test's operator pictures show the audio tab and the Clear Audio button. No
benchmark line touches sound.

What a port should test first: `audiocue`, `audiorouting`, `audiolevel` and the mixer,
from the unit tests above. Good shared vectors: the row template and the bin in
`tests/ui/run.py` (`AUDIO_ROW`, `AUDIO_BIN`: made-up names, laid out field for field as
ProPresenter's) with the row maps the Linux app reads from them; `autoMedia`/`fitted`/
`toggled` tables; `metered`, `settled`, `gainOf`, `rampGain` at fixed inputs; a short
rendered mix (inputs, a configuration, the expected first thousand frames) for the mixer.
For hearing: a virtual multichannel device recorded back (BlackHole or a loopback driver
on the Mac, a virtual cable on Windows: tools on the test machine, not dependencies of
the app; to choose with the maintainer).

## 9. Open questions and guesses

Only a real ProPresenter, or the maintainer, can settle:

- Whether the next plays after a sound effect set to Next (R16). Asked 2026-10-12,
  unanswered.
- Whether a playlist stops at its last piece or begins again (R15).
- What ProPresenter's fade applies to, how long its crossfade is, and whether new music
  cuts in with crossing off (R21, R22).
- That Clear Audio clears the effects too and "audio effects" is the effects alone
  (R17); that F5 is its key.
- What a slide's or macro's audio action holds in ProPresenter (R11).
- The second place for a loop on the action (R4); what `audio_channel_count` is (R38);
  what a workspace starts with and what its channels are called (R37).
- Mute with Solo (R39); the tone's pitch and level (R40); mono to both (R43); that a
  channel's volume is decibels (R44); what a ramp is and that a loop has none out (R45);
  what `compress_limit` and a bus's `master_level` do (both kept, neither acted on).
- The meters: the colours' places, the fall, an odd count, which channel is where above
  eight, and that they are of the channels and not the device (R71). Whether ProPresenter
  has a count setting of its own.

For the ports:

- **Ogg, Oga and Opus files** are taken on Linux (R9) and are not read by Apple's
  frameworks; on Windows it depends on what is installed. Either a small decoder is added
  (libogg, libvorbis and libopus are BSD-licensed and App Store safe: a dependency to
  agree) or such a row says plainly that this kind of file is not played on this
  computer. It must not be silent about it.
- **How a video's sound is taken** (sections 6 and 7) depends on Part 07's choice of
  player, and decides whether video keeps routing and meters in the first milestone.
- **The delay**: the Linux app is heard at least 79 ms after its picture and leaves the
  correction to a setting. A port that pulls its own decoding can be exact. Whether the
  ports should then differ from Linux here, or Linux be brought to match, is the
  maintainer's.
- **Multichannel hardware is untried everywhere.** On Windows, whether ASIO is wanted.
- **A video input's sound** (R34) is outside the mixer on Linux and a to-do there; the
  ports may as well put it through the mixer from the start if Part 11's capture path
  gives samples.
- **On the iPad**: sound in the background or not; whether Mute and Solo set there are
  written to the workspace's file (they are the workspace's) when the workspace may be a
  copy shared with another computer.
- Not done on Linux either (`docs/todo.md`): shuffling a playlist; a hot key for a piece;
  setting a piece's in and out points and loop count; sound out through a DeckLink card
  and over NDI; the level, delay and tone of each device channel, which ProPresenter's
  matrix has.
