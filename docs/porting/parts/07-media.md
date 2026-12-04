# Part 07: Media: video and pictures on the media layer, the media bin, playback and effects

The media layer is the picture or video behind the slide's words on an audience screen. It
is put there by a slide whose cue has a media action, by a click on a thumbnail in the media
bin (the strip along the bottom of the operator window: media playlists at the left, the
files of the picked playlist as thumbnails at the right), by an action (a macro, a marker, a
timeline cue) or by Next Cue when a bin video ends. The operator sees a badge on each
thumbnail saying how the media behaves, a transport under the preview that works the playing
video, and a Media Inspector that sets how one piece of media is fitted, trimmed and drawn.
The audience sees the media come in by the media transition, play (looping or once), and
stay or go by ProPresenter's background and foreground rules. Audio is Part 08 (this page
says only what a video hands to the mixer); transitions, the frame clock and the pacing of a
change over a video are Part 06; the show state that decides what is live is Part 04; the
thumbnail provider's pool and cache are Part 03; video inputs are Part 11; a timeline
sending a video somewhere (MediaChase) is Part 12.

## 1. What it does: the rules

### Background and foreground

- **R1 [Pro]** Every media action has a layer: background or foreground
  (`Action.media.layer_type`). A background stays from slide to slide; a foreground is for
  the moment. Known from the maintainer's files and ProPresenter's own behaviour as the
  maintainer described it. `workspace::mediaBehaviour` in `src/workspacefiles.cpp` is the
  one place that reads how media plays; what plays it asks nothing else.
- **R2 [Pro]** How a video plays on from its end is a separate field, on the media element
  and not on the action: `element.video.transport.playback_behavior` = STOP 0, LOOP 1,
  LOOP_FOR_COUNT 2 (`times_to_loop`), LOOP_FOR_TIME 3 (`loop_time`, seconds). `loops` is
  "any but STOP". A still neither loops nor ends.
- **R3 [Own, after Pro]** A slide goes live (`State::goLive`, `src/showstate.cpp`):
  - the slide brings no media: a foreground on the layer is cleared, a background plays on;
  - it brings media that `playsOn` (R4): the slide is shown over it, the media untouched;
  - otherwise its media replaces what is there, and slide and media come in together.
  With Alt held on the click (`withoutMedia`) the slide and its actions go and the media
  does not [Pro, maintainer]. The slide menu's Media caption plays the slide's media alone,
  leaving the slide layer [Own].
- **R4 [Own, after Pro]** "Already playing", the exact rule (`playsOn`):

  ```
  not playing-on if: nothing on the layer, OR what is playing is a foreground,
     OR what is asked is a foreground, OR asked.retriggers,
     OR asked.path != playing.path, OR lookOf(asked.settings) != lookOf(playing.settings)
  a still: then it plays on.
  a video: plays on only if playing.loops AND asked.playback == playing.playback
     AND (playback != 2 OR loopCount equal) AND (playback != 3 OR loopSeconds equal)
  ```

  `lookOf` compares only what changes the look or the play: scale, blurred, rotation, flips,
  inPoint, outPoint (only when trimmed), the four crop edges (only when cropOn), and for
  each effect that is on its renderId, numbers and colours. Comparing the raw settings map
  restarted the same video from the bin (a real regression, fixed with a unit test).
  `retriggers` = `Action.media.always_retrigger` OR transport `retrigger ==
  RETRIGGER_SETTING_ALWAYS`.
- **R5 [Own]** Media from the bin (`State::showMedia`) takes the layer whatever is there,
  unless it plays on by R4. It remembers the playlist it came from (`mediaPlaylistId`); a
  slide's media clears that. Any media drops the logo (Clear to Logo, Part 04).
- **R6 [Own]** Volume: a foreground video is heard at `element.video.audio.volume` (1 if
  the file says nothing), bounded to 0..1. A background is silent whatever its file has,
  unless its slide has its sound turned on (the app's own file, Part 08). Volume 0 means the
  player is given nowhere to send sound and does not decode it.
- **R7 [Pro]** The badge on a thumbnail: two layers, the front one top-left, the back one
  bottom-right; the back solid for a background, the front solid for a foreground
  (maintainer corrected the order 2026-11-08). Amber when the file is missing. A slide with
  a video has a second icon (square = stop, round arrow = loop, with count or time) and, for
  a background video, a speaker (struck through while muted). Each icon has its own
  right-click menu [Own: ProPresenter sets these in its inspector].
- **R8 [Own]** The slide menu's Background/Foreground changes the layer only
  (`setMediaLayer`). The bin row's changes the layer AND the playback, background = LOOP,
  foreground = STOP (`setMediaForeground`). Scripted test `media` holds both.
- **R9 [Own, maintainer's choice]** Media dropped ON a slide: a slide with none gets it as
  a background (video LOOP); a slide with media has the file replaced and plays as the old
  did (layer kept, `mediasettings::carryOver` R20). The slide's label becomes the file's
  name. Dropped BETWEEN slides: a new empty slide that triggers it as a foreground [Pro for
  "between makes a slide", GUESS for the rest]. Files are referred to where they are, never
  copied or moved. A drag with nothing showable is refused and the log says what was in it.

### The media bin

- **R10 [Pro]** The bin is ProPresenter's media playlists file (section 2): folders and
  playlists; a row is a cue with one media action. If there is no file, one is seeded that
  mirrors the folders under `<workspace>/Media` (`PlaylistFile::seedMediaFromFolders`) [Own].
- **R11 [Pro]** First in the list is Video Inputs (Part 11), not a playlist of the file.
- **R12 [Own]** A row as the UI gets it: `{ id, name, path, source, video, missing,
  foreground, loops, retriggers, volume, playback, loopCount, loopSeconds, cueId, next,
  nextCue }` plus `settings` only when `mediasettings::isSet`, `sound` only when not default,
  `markers` when it has any. A click plays it (only if the press is let go on it; a press
  becomes a drag after 12 px and 150 ms, `src/dragstart.h`). Rows drag to reorder, onto a
  slide, between slides, onto a macro, onto the timeline. Files dropped from the file
  manager are added at the drop place or onto a playlist in the list.
- **R13 [Own, maintainer 2026-11-14]** The live ring is on a row only while the layer has
  what THAT row played: `liveMediaPlaylistId` equals the browsed playlist and
  `liveMedia.id === row.id`. The same file brought by a slide, macro or timeline is other
  media (its own inspector may make it look different) and is not ringed.
- **R14 [Pro, with GUESSES]** Next Cue (`src/mediacue.*`): a row's CUE has
  `completion_target_type` NONE/NEXT/RANDOM/FIRST/CUE and `completion_target_uuid` for CUE.
  Setting anything but NONE also sets the row's video to STOP (a looping video never ends).
  It is followed only when the row was played from its playlist. When the playing ends
  (`State::mediaFinished`, `followingMedia`): Next = first later row with a playable file,
  none at the end (GUESS: does not wrap); First = first playable row; Cue = the row whose
  cue id matches, only if playable (GUESS: named by the CUE's uuid, not the item's); Random
  = any other playable row, itself only if it is the only one (GUESS). Videos only.
- **R15 [Own]** The bin's foot (34 px, as tall as the slides' footer) has the media
  transition's controls at its left and the thumbnail size buttons at its right. All media
  comes in by the media transition, except that media a slide brings comes in with the
  slide's transition (GUESS at ProPresenter). Part 06.

### Thumbnails

- **R16 [Own]** A video's thumbnail (`src/videoframe.cpp`, `grabVideoFrame`): from 5 s in,
  or half way for one under 10 s (`wanted = min(5, length/2)`). First look for a KEYFRAME
  at that moment or up to 10 s after, not past 0.7 of the length, and decode that one frame
  (about 40 ms for 4K on the reference laptop). A picture with mean brightness under 0.1
  (average of a few hundred points, 0 black, 1 white) is passed over for a later keyframe,
  each at least 1 s on, at most 6 tried, the brightest kept. No keyframe in the stretch:
  seek to the keyframe before and decode forward, with a budget of 2.5 s, keeping what it
  had reached. BT.709 for HD, BT.601 for SD when the file does not say. Display rotation
  metadata is honoured. A chosen moment (`thumbnail_position > 0`) is taken exactly, dark
  or not.
- **R17 [Own]** A thumbnail shows the media as set: the provider crops, turns and flips
  (`&t= &c= &r= &f=` in the request, built by `qml/medialook.js`), and fitting, blur and
  effects are drawn over it where shown, animated effects held at `time = 1.25`.

### Settings of one piece of media (the Media Inspector)

- **R18 [Pro]** The fields (`src/mediasettings.h`; all on the Media element, so the same for
  a slide's media, a bin row and an element's media fill):
  - `drawing.scale_behavior` FIT 0 / FILL 1 / STRETCH 2 / CUSTOM 3 (drawn as FIT);
    `drawing.is_blurred` (GUESS: Scale + Blur is FIT with this set);
  - `drawing.native_rotation` 0/90/180/270 clockwise; `flipped_horizontally/vertically`;
  - `drawing.crop_enable`, `drawing.crop_insets` in pixels of the media at its own size;
    switching cropping off keeps the insets;
  - `transport.in_point`, `out_point`, `end_point` (seconds; ProPresenter writes out and
    end both at the length when untrimmed; the app's own new media has neither);
  - `video.thumbnail_position` (seconds; -1 for none, 3 seen often);
  - `drawing.effects[]` (R23).
- **R19 [Own]** Derived values a port must match (`describe`):

  ```
  trimmedOut = outPoint > 0 && outPoint > inPoint && (endPoint <= 0 || outPoint < endPoint - 0.0005)
  drawn      = cropped || rotation != 0 || flipH || flipV || blurred || any effect on AND drawn here
  cropped    = crop_enable && any inset > 0
  ```

  `isSet` (whether to hand the UI any settings at all) is the cheap test on the raw fields:
  FILL or STRETCH (unless the caller fits by its own key), blurred, rotated, flipped,
  crop_enable, any effect, in_point > 0, trimmedOut, thumbnail_position > 0.
- **R20 [Own]** `apply` validates everything before changing anything, changes only the
  keys named, and returns an error string or "". Limits: scale 0..2; rotation in
  {0,90,180,270}; crops and times finite and >= 0; trim, playback and thumbnail only for a
  video; ramps 0..600 s; channel index 0..63; volume -120..24 dB. An effect is matched by
  its uuid and keeps everything of the file's but `enabled` and variable values (matched by
  name, clamped to the file's own min and max); a new one is made from the catalogue.
  `carryOver` (another file chosen): scale (CUSTOM becomes FIT), blur, rotation, flips and
  effects carry; for video to video also playback, count, time, retrigger and the audio
  block. Crop, trim, thumbnail and size do not.
- **R21 [GUESS, in the code]** A crop is in the file's pixels before turning or flipping;
  flips are of the media as shown once turned; an effect with no `enabled: true` is off
  (the maintainer's files have such effects beside ones that say on); pixel-sized effect
  parameters are of a 1080-line screen.
- **R22 [Own]** Geometry (`qml/MediaLook.qml`). With `s` the settings and `sw, sh` the
  source size as decoded:

  ```
  cropScale = sourceSize / naturalSize (per axis; 1 if natural size unknown)
  crop edges as shown = [l,t,r,b] scaled; turned 90: [b,l,t,r]; 180: [r,b,l,t]; 270: [t,r,b,l];
     then flipH swaps l,r; flipV swaps t,b
  turned size = (sh, sw) for 90/270 else (sw, sh); kept = turned minus crop edges
  fit: k = min(W/keptW, H/keptH); fill: k = max(...); stretch: kx = W/keptW, ky = H/keptH
  placed rect = kept * k, centred in the box (on a whole pixel for a still on the layer)
  ```

  Fill is clipped by the box. Scale + Blur (only with FIT): behind the media, a copy taken
  at a quarter size, scaled to cover the box, fully blurred (Qt MultiEffect blur 1, blurMax
  32). Media set to nothing but fitting is "plain" and is drawn by the plain fit path,
  pixel for pixel as before settings existed. A still larger than max(3840 x 2160, the
  output) is scaled down as it is read.
- **R23 [Pro names and ids, Own drawing]** Effects (`src/mediaeffects.cpp`): 40 in the
  catalogue, keyed by `render_id` (compared case-insensitively), 38 drawn (37 shaders plus
  Blur), Background Blur and Background Invert known but not drawn (they work on what is
  behind the media). Names, variables (name, kind, min, max, default) and ids are
  ProPresenter's; copy the table from `mediaeffects.cpp` exactly, since files name effects
  by id and variables by name. Animated (redrawn every frame while shown): Color Blobs,
  Kaleidoscope 1 and 2, Old Film, Picasso, Plasma, Radial Blur, Ripple Center, Ripple Side,
  Shake, Stars, Strobe. Effects chain in file order, each drawn from the one before. What a
  shader gets: `source` (premultiplied, and must output premultiplied), `time` (seconds
  since the effects began), `size` (pixels), `values` (numbers 1-4), `more` (5-6),
  `color1`, `color2` (straight alpha), in the catalogue's order of numbers and of colours
  (`slot`); a variable missing from the file takes the catalogue default. Blur: Intensity
  0..1 mapped onto Qt MultiEffect `blur` with `blurMax 64`.
- **R24 [Own]** The inspector saves each change to the file as made (a slider on release).
  What is on the screens is NOT changed; the media shows as now set the next time it is
  shown (GUESS that ProPresenter does likewise). Its own preview player is silent.

### Playing a video

- **R25 [Own]** `qml/MediaContent.qml` is told `{ source, video, loops, volume, playback,
  loopCount, loopSeconds, settings, sound, markers, playId, startAt }` and does as told:
  - untrimmed: player loops 1 (STOP), `loopCount` times (count), or forever;
  - trimmed (`inPoint > 0` or `trimmedOut`): the player never loops; the app seeks to the
    in point once the file is open, watches position, and at the out point either seeks back
    to the in point (decrementing the count) or pauses and reports ended;
  - loop for time: a timer of `loopSeconds` runs while playing; when up, pause where it is
    and report ended;
  - STOP: stays on its last frame (never blank) until cleared or replaced.
  `ended(playId)` is what drives Next Cue; it carries the playing's number so that a stale
  playing is not mistaken for the current one.
- **R26 [Own]** Every playing gets a number (`playId`, counted up in the operator window).
  A video is decoded ONCE however many screens show it: the scene of the first audience
  screen "leads" (owns the player and the sound); every other scene, and the operator's
  preview, are fed its frames. A scene made later is told what is live.
- **R27 [Own, measured]** All views fed from one video must show the same frame within one
  pass of drawing. See section 4 (the tear between the halves of a combined screen).
- **R28 [Own]** Readiness: content is "ready" when a still has been read (or failed), or a
  video's first frame has arrived (or failed; a fed view gives up after 3 s). The transition
  layer keeps showing what it had until then, waits at most 1 s, then brings it in. Without
  this a cut to a video was a cut to black for about 0.1 s. A slide that brings media waits
  with it so both layers change in the same frame.
- **R29 [Own]** The layer has no content when cleared: the player and decoder are destroyed
  the moment the transition away finishes.
- **R30 [Own]** Sound follows the picture: gain = volume x `level`, where the transition
  layer sets `level` 0..1 for each of its two holders at every step. A dissolve fades the
  sound; a cut starts or stops it at once.
- **R31 [Own, GUESS at Pro]** Playback markers (`src/playbackmarkers.*`): kept on the media
  ACTION (`Action.media.markers`: uuid, time, color, name, actions), so each place has its
  own. Kept in time order. Only for video and audio actions. Firing (`passMarkers` in
  MediaContent, checked only for media that has markers, at the player's position updates):

  ```
  from = now < was ? (now < 1 ? -1 : now)      // jump back: only to the first second re-runs
       : now - was > 1 ? now                   // jump forward over 1 s: passed unsaid
       : was
  fire every marker with from < time <= now
  ```

  A marker picked from the transport's Marker menu seeks there and runs once; the same
  marker reached within 1.5 s after is not run again. New marker colour: one of red,
  orange, yellow, green, blue, purple, pink not yet used by that media (white excluded),
  by a random roll; a marker with no colour shows blue. `pick()` serves stage links: 0
  first, 1 previous (at or before position), 2 next, 3 last, 4 by name.
- **R32 [Own]** The transport (`qml/Transport.qml`): elapsed, slider, remaining (whole
  seconds so the two add up), restart (seek 0 and play), -15 s, play/pause, +15 s, a Marker
  menu. It works the leading player directly. The slider seeks on RELEASE only. Three tabs
  over it pick the media layer's video, the announcements layer's video or the music; a tab
  never switches by itself (GUESS). Marker flags sit on the bar, drag to move (the live
  media is not moved), right-click for the menu.
- **R33 [Pro field, Own rules]** Video delay per audience screen, 0..15 frames
  (`kMostFrames`, a GUESS at any limit): everything the screen shows is shown that many of
  the screen's frames late. `src/delayline.cpp` is the whole rule:

  ```
  shown(drawnAt[], now, delay, frame) = newest index with drawnAt[i] <= now - delay + frame/2,
                                        else 0 (oldest), -1 if none held
  nextDue = drawnAt[shown+1] + delay - frame/2
  most    = ceil(delay/frame) + 2
  ```

  Kept in the app's settings per screen (the app's choice; ProPresenter's
  `OutputDisplay.video_delay` in its screens file is left alone).

### Decoding

- **R34 [Own]** Hardware decoding by default, software fallback automatic. A setting with
  three values (`videoDecoding` = auto / processor / hardware) and two flags
  (`--software-decoding`, `--hardware-decoding`); order of say: command line, setting, the
  environment variable as found, then the guard. Made once at start; a change is for the
  next start. The log's first lines say what was decided, and each video's first-frame line
  says size, pixel format, codec, frame rate, length, whether frames came as textures or in
  memory, and whether its sound is played. Keep that log line in a port: it is what there
  is to go on when a video stutters or is silent.
- **R35 [Own, Linux only]** The guard (`src/decodingguard.*`): on an NVIDIA chip run by
  nouveau with a decoder (chip numbers 0x84..0x108) and without its firmware, hardware
  decoding is not tried, and a one-time notice says so with a button to the setting.

## 2. ProPresenter's files it reads and writes

- `<workspace>/Playlists/Media`: a `rv.data.PlaylistDocument`. Root node, folders
  (`playlists`) and playlists (`items`). Each `PlaylistItem` holds a `Cue` with one media
  `Action`. Read by `PlaylistFile::loadMedia`; every change reads the file, changes one
  thing, writes it whole, so the disk is always the truth (Part 01 has the write rule).
- A slide's media: in the presentation (`.pro`), the cue's action of media type.
- A media `Action` (`action.proto`, `Action.MediaType`): `layer_type`, `always_retrigger`,
  `markers[]`, `element` (a `rv.data.Media`). The app does NOT read or write
  `Action.media.video.playback_behavior`, `end_behavior`, `soft_loop`, `transition`,
  `transition_duration` or `selected_effect_preset_uuid`: they go back as they came. It
  reads playback from the element's transport (R2).
- `rv.data.Media` (`graphicsData.proto`): `uuid`, `url`, `metadata.format`, and one of
  `video { drawing, audio, transport, video { thumbnail_position }, file.local_url }`,
  `image { drawing, file.local_url }`, `live_video`, `audio`.
- A new element as the app writes it (`workspace::mediaElement`): new uuid; url recorded
  absolute and relative to the workspace (Part 01); `metadata.format` = upper-case suffix;
  video: `drawing.alpha_type = STRAIGHT`, `audio.volume = 1`, `transport.play_rate = 1`,
  `playback_behavior = LOOP`; image: `drawing.natural_size` from the file's header,
  `alpha_type = STRAIGHT`. No `out_point`/`end_point`.
- A new effect as written: uuid, `enabled`, `name`, `render_id`, `behavior_description`,
  variables each with `name`, `description` and an int / float / color holding value,
  default, min, max.
- Writes change only the named fields. Traps: audio channel entries that ProPresenter wrote
  saying nothing are left; an entry the app made that ends up saying nothing is removed, so
  a change undone leaves the file byte for byte as it was (`soundChange`). A ramp removed
  clears the duration and leaves the `should_fade_*` switch (ProPresenter writes both
  switches on with no length for every media).
- The app's own, beside the presentations: `SimplePresenter/Background Sound.json` (Part
  08). In the app's settings: `videoDecoding`, `decodingNoticeSeen`, `mediaTransition`,
  `mediaTransitionOptions`, `mediaTransitionDuration`, per-screen `videoDelay`.
- File kinds taken as media by suffix: video mp4, mov, m4v, mkv, webm, avi; image jpg,
  jpeg, png, webp, bmp, gif.

## 3. How the Linux app does it

Rules in plain C++ (unit tested, nothing of the windows):

| File | Holds |
|---|---|
| `src/mediacue.*` | Next Cue read, described, set on a cue |
| `src/mediasettings.*` | describe / sound / soundChange / apply / isSet / newEffect / carryOver |
| `src/mediaeffects.*` | the catalogue of 40 effects |
| `src/playbackmarkers.*` | markers: add, change, remove, duplicate, actions, palette, pick |
| `src/delayline.*` | the video delay's three functions |
| `src/decodingchoice.*`, `src/decodingguard.*` | who decodes; the nouveau guard |
| `src/workspacefiles.*` (Part 01) | `MediaBehaviour`, `mediaElement`, `setMediaLayer/Foreground/Playback` |
| `src/showstate.*` (Part 04) | `playsOn`, `showMedia`, `mediaFinished`, `followingMedia`, `runMarker` |

Qt-bound C++:

| File | Holds |
|---|---|
| `src/videoframe.*` | `grabVideoFrame`: one picture from a video, FFmpeg directly, CPU, any thread |
| `src/framerelay.*` | `FrameRelay` (sink to sink, optional minimum interval), `FrameSource` (one hand-over per sink per frame, on the app's thread), `MediaFeeds` (playId to sink) |
| `src/framedelay.*` | `FrameDelay`: the delayed copies, an OpenGL render node |
| `src/videodecoding.*` | the decoding choice as QML reads it |
| `src/firstframe.*` (Part 06) | says when a sink has its first frame, and describes it |

QML:

| File | Holds |
|---|---|
| `qml/MediaContent.qml` | one holder's content: still, leading video (player), or fed video |
| `qml/MediaLook.qml` | geometry of R22, Scale + Blur, the effects loader |
| `qml/MediaPicture.qml` | a still: plain Image, fitted Image, or Image inside MediaLook, made only as needed |
| `qml/MediaEffects.qml` | the chain of effect passes, the time for animated ones |
| `qml/MediaBin.qml` | the bin: list, grid, drops, foot |
| `qml/MediaInspector.qml` | the inspector panel (1,741 lines), its own silent player |
| `qml/MediaBadge.qml`, `MarkerFlag.qml` | the layer badge; a marker's flag |
| `qml/Transport.qml`, `TransportTabs.qml` | the transport and its three tabs |
| `qml/DecodingNotice.qml` | the guard's one-time notice |
| `qml/medialook.js` | the thumbnail request's look part |
| `shaders/effects/*.frag` | 37 effect shaders, each headed by which uniform is which setting |

Flow of a click on a bin row: `Main.showMedia` -> `Show.showMedia` -> `State::showMedia`
(effects list) -> each scene's `OutputScene.showMedia(playing(media))` -> the media
`TransitionLayer` loads a `MediaContent` in its back holder, waits for `ready`, runs the
media transition, sets the old holder's content to null. In the leading scene MediaContent
makes a `MediaPlayer` + `VideoOutput` inside a `MediaLook`, offers its sink to `MediaFeeds`
under the playId, and (if volume > 0) an `AudioFeed` that hands decoded sound to the mixer.
Other scenes make a `VideoOutput` and a `FrameRelay` from `MediaFeeds.sink(playId)`. The
operator's preview borrows frames through a relay with `interval: 100` (about 10 a second);
a Screen Preview on a stage takes every frame.

Threads: Qt's FFmpeg player decodes on its own threads and hands each frame to the sink on
the player's thread. Each on-screen window is drawn by its own render thread at its
display's refresh. Screens that go out through NDI or a DeckLink card are drawn by the app's
(GUI) thread. Stills are decoded on Qt's image threads; thumbnails on a pool of half the
processor's threads. Nothing here reads a file on a thread that draws.

What crosses to QML: plain maps (the row of R12, the settings of `describe`). Media with no
settings is handed with none: describing settings for every slide's media cost the
benchmark's slides of shapes 7 ms a click.

## 4. Why it is the way it is

- **Thumbnails from one keyframe, off the UI thread (2026-10-06).** Before: a player per
  file on the UI thread, 0.2 s for a 4K file. After: 112 videos in 2.5 s instead of 22 s on
  the reference laptop. Hardware decoding was tried for thumbnails and dropped: 4 ms to
  decode a 4K keyframe against 40, but 25 ms to copy it back; 31 against 45 ms overall and
  no gain at 1080p. Do not repeat on Linux; on other platforms measure before assuming.
- **Five seconds in, not the first frame (2026-10-07).** A great many videos fade in from
  black. Of about a hundred videos tried, every one had a keyframe in the window.
- **Bring media in when it has a picture (2026-10-06).** Stills were decoded on the UI
  thread (0.05 s ordinary, 0.3 s large); a cut to a video was a cut to black first. Also:
  "ready" for a still must mean Ready or Error, not "not loading": there is a moment before
  loading starts, and a transition begun then had the picture decoded half way through.
- **The transport must not redraw the window 20 times a second (2026-10-07).** Drawn from
  the player's position it cost 10.8% of a core against 6.7% for playing a 4K video alone.
  It now looks at the player when the preview is about to be redrawn for a video frame
  anyway (the relay's `relayed` signal) and no more often than every 250 to 500 ms, with a
  1 s fallback. Seeking along a drag was dropped: every move makes the player find its
  place again.
- **A MediaLook for every picture was too dear.** Made for each element of each slide it
  cost the Shapes benchmark a tenth more to open and a millisecond or more per slide
  change. Hence MediaPicture's three cases and the "plain" path.
- **Cropping is a scissor.** The media is turned inside the clip, so the clip stays square
  to the screen, which is the cheapest kind.
- **The stutter of a playing video at slide changes** (three rounds: 2026-10-24,
  2026-10-31, 2026-11-06; Part 06 has the mechanisms). A 30 fps video uses every other
  refresh of a 60 Hz screen; any extra output frame in the refresh before a video frame
  pushes that frame a refresh late, which is the visible stutter. Causes found and fixed:
  the slide layer's blend textures bound always made a cut draw twice; Qt stepping
  animations by a 16 ms timer with two windows; the hidden stage window laying out words at
  every click; words painted in the output's sync (6 to 7 ms at 1080p); shadows' effect
  layers asking extra frames; a dissolve's textures asking two frames at its start.
  Numbers, held video frames per 10 cuts / 8 dissolves, three runs: 1080p cuts 6/5/6 to
  1/0/1, dissolves 7/5/4 to 1/1/1; 4K with shadows 6/7/7 to 1/1/1. Output sync at a change
  9 to 12 ms down to 1.5 to 3 ms. Click to screen about 18 to 28 ms median. The floor with
  nothing done: 0 to 4 held frames per 8 s. Tried and dropped: holding a change one more
  frame when the app's thread came to the video frame late; swap interval 0; drawing every
  refresh during video.
- **Benchmark targets** (`benchmark/baseline.txt`, 1080p30 video, reference laptop): video
  frames held too long 0; not shown 0; output frames for anything but the video 0; longest
  a video frame waited for the app's thread 0.4 ms; longest from a frame arriving to being
  on the screen 1.6 ms; output 30.0 fps; processor 8.5% of a core (10.9% with a Screen
  Preview on the stage); longest the app was too busy to answer 1.3 ms.
- **One frame on every view in one pass (2026-11-30).** Qt's VideoOutput takes each frame
  on the PLAYER's thread the moment it is decoded; relays were told by queued calls, one per
  relay. The two outputs of a combined screen, drawn together by the app's thread, could be
  a frame apart: with a test video whose every frame was another grey, one pass in a
  thousand by the app's clock and one in seventy with a card's frames as clock. Fix:
  `FrameSource` takes the sink's frame once on the app's thread and tells every relay in
  the same turn; in such a scene (`together`) even the leader shows frames through a relay,
  from a hidden output the player is given. Between ordinary windows it does not matter.
- **Sound device made once per playing (2026-11-08).** A player handed a second audio
  buffer output while the first was being let go crashed when the video was taken off. The
  feed is made when first needed and kept for the rest of the playing. A feed made mid-play
  needs a seek to the current position for Qt to start sending sound.
- **Live volume kept by playId, not read from the show's live media.** During a transition
  the show already has the new media; the outgoing video was given the new one's volume and
  lost its sound half way through (the sound test found it).
- **The nouveau hang (2026-10-11, released 0.87).** A GTX 670 on nouveau without decoder
  firmware: first video decoded by the processor after all, the next showed nothing, then
  the whole graphics chip stopped answering. The guard was tested only on a made-up system;
  that it holds on the real machine is unconfirmed.
- **Video delay (2026-10-26).** Asked for to put picture level with late sound (the mixer
  is heard at least about 79 ms late) or with another screen. Costs nothing when 0. With a
  delay: a copy of the screen per change and one more frame per change; 8 MB per held 1080p
  picture. An odd delay on a 30 fps video on a 60 Hz screen draws at every refresh.
- **Effects are equivalents.** Written for this app from the names and parameters, never
  copied from ProPresenter's shaders; they will not match pixel for pixel. A slider drag
  once rebuilt the sliders' list at each step: bind by index.
- **Thumbnails show effects too (maintainer, 2026-10-19).** A thumbnail did not change when
  an effect was added; it is now a MediaPicture (fit, blur, effects) over the provider's
  cropped, turned and flipped picture.

## 5. What is Qt's or Linux's and does not carry over

- **Qt Multimedia's player** (FFmpeg backend): opening, decoding (VA-API on Linux),
  `loops`, position reports about 20 a second, `KeepLastFrame`. Out points and markers are
  therefore noticed up to about 50 ms late; a native port can be exact.
- **QVideoSink / VideoOutput / FrameRelay / FrameSource / MediaFeeds / leads / together**:
  all of it exists because a Qt player pushes frames into one item on its own thread. A
  port with its own renderer keeps one texture per playing and has every view sample it;
  the rule to keep is R27, not the classes.
- **`QT_FFMPEG_DECODING_HW_DEVICE_TYPES`**, the nouveau guard, `/sys`, `/lib/firmware`,
  the chip-number ioctl: Linux only.
- **`FrameDelay`** needs OpenGL (`glBlitFramebuffer` in a scene-graph render node, a Qt
  layer moved out of the window). A port has its own render targets and no such limit.
- **MultiEffect** blur (Blur, Scale + Blur) is Qt's; a port needs its own Gaussian and
  should measure it against the reference's pictures.
- **ShaderEffectSource chains, `.qsb` shaders, the std140 uniform block** with Qt's
  `qt_Matrix` and `qt_Opacity` first: a port defines its own constant block.
- **Image `asynchronous` and `sourceSize`**: Qt's off-thread, downscaling image decode.
- **FFmpeg linked directly** for thumbnails (`libavformat`, `libavcodec`, `libswscale`).
- **Show in Folder** goes through D-Bus (`org.freedesktop.FileManager1`).
- **QtQuick.Dialogs** file and colour pickers; `image://thumbnail/` provider URLs.

## 6. Building it again: Apple

Shape (recommended): a `VideoPlayback` object per playing, owned by the render core and not
by any view, holding the player and the latest frame; every output and the preview sample
that one frame. This removes "leads", "fed" and the relays.

- **Player**: `AVPlayer` (or `AVQueuePlayer`) with an `AVPlayerItem` of an `AVURLAsset`.
  Known. Set `automaticallyWaitsToMinimizeStalling = false` for local files, and
  `allowsExternalPlayback = false` (and on iOS
  `usesExternalPlaybackWhileExternalScreenIsActive = false`), or AirPlay takes the video to
  the Apple TV as full-screen video instead of the app's own picture. Known.
- **Frames into Metal**: `AVPlayerItemVideoOutput` with
  `kCVPixelBufferMetalCompatibilityKey` and a biplanar 4:2:0 format (8-bit, and 10-bit for
  HEVC Main 10); in the render tick `itemTime(forHostTime:)`,
  `hasNewPixelBuffer(forItemTime:)`, `copyPixelBuffer(forItemTime:itemTimeForDisplay:)`,
  then `CVMetalTextureCacheCreateTextureFromImage` for luma and chroma, converted to RGB in
  the shader with the buffer's own matrix attachment. Zero copy. Known; plane formats and
  10-bit to check on the machine.
- **R27**: pull the frame once per pass of everything drawn together (the two halves of a
  combined screen, an NDI or DeckLink output set) and use that texture for all. Independent
  displays each have their own display link (`NSView.displayLink` / `CADisplayLink`,
  `CAMetalDisplayLink` on macOS 14 / iOS 17 and later; to check which suits) and may differ
  by a frame, as on Linux.
- **Do not present while nothing changes**: draw a screen only when there is a new video
  frame, a dirty layer, or an animated effect; pause the display link when idle.
- **Cheaper path, optional**: `AVPlayerLayer` or `AVSampleBufferDisplayLayer` under a
  transparent slide layer when nothing must be drawn over, mixed with or sent on from the
  pixels. But dissolves between two media, effects, masks, video delay, NDI, capture and
  DeckLink all need the pixels, so build the Metal path first and treat this as a later
  battery saving on iPad only. To check.
- **Looping and trimming, natively exact**: `AVPlayerLooper(player:templateItem:timeRange:)`
  loops gaplessly between in and out points; `loopCount` is observable and
  `disableLooping()` finishes the current round (loop for count). STOP: `actionAtItemEnd =
  .pause`, `AVPlayerItem.forwardPlaybackEndTime` = out point, and
  `AVPlayerItem.didPlayToEndTimeNotification` for `ended`. Start: `seek(to:
  toleranceBefore: .zero, toleranceAfter: .zero)` to the in point (plus `startAt`) before
  `play()`. Loop for time: a timer, then pause. Known APIs; the looper with a time range and
  a count to check.
- **First frame (R28)**: item `status == .readyToPlay` and the first
  `hasNewPixelBuffer`; `requestNotificationOfMediaDataChange` on the video output tells of
  it. `preroll(atRate:)` helps. Keep the 1 s limit and the log line of R34
  (`CMFormatDescription` gives codec and size; `nominalFrameRate`; whether the buffer is
  IOSurface-backed).
- **Markers**: port `passMarkers` as a pure function and feed it the item time from the
  render tick or a periodic time observer, so behaviour matches the reference and the same
  vectors apply. `addBoundaryTimeObserver` is tempting but has its own rules on seeks; to
  check before using.
- **Transport**: `addPeriodicTimeObserver` at about 4 a second for the UI, or update it in
  the pass that redraws the preview. Seek on slider release.
- **Decoding**: VideoToolbox, chosen by AVFoundation; no setting, no guard. H.264 and HEVC
  in mp4/mov/m4v, ProRes; hardware AV1 only on recent chips. **AVFoundation will not open
  WebM or MKV, and VP9 in them does not play; AVI in practice neither.** FFmpeg cannot be
  linked into an App Store build without licence trouble, so: test with
  `AVURLAsset.load(.isPlayable)` off the main thread when a file is added or a workspace
  opened; show such a row with a mark of its own (as a missing file is amber) and the plain
  words "This kind of video cannot be played on this Mac/iPad"; leave unplayable files out
  of a drag as R9 does and say so in the log. Do not offer conversion.
- **Thumbnails**: `AVAssetImageGenerator` with `appliesPreferredTrackTransform = true`,
  `maximumSize`, `requestedTimeToleranceBefore = .zero` and `requestedTimeToleranceAfter` =
  10 s, which lets it take a nearby sync frame cheaply (to check that it does); zero
  tolerances for a chosen moment. Port the darkness rule of R16. Stills:
  `CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceThumbnailMaxPixelSize` and
  `kCGImageSourceCreateThumbnailWithTransform`. A limited-concurrency queue at utility
  priority, cancellable, with the disk cache keyed as the reference's (path, modification
  time, look).
- **Stills on the layer**: decode and downscale with ImageIO off the main thread, upload
  with `MTKTextureLoader` or a blit; "ready" before the transition.
- **Effects**: port the 37 shaders to Metal Shading Language by hand (they are short and
  each says its inputs at its top), with one constant struct { time, size, values, more,
  color1, color2 }. Blur and Scale + Blur: `MPSImageGaussianBlur` or an own separable
  Gaussian; prefer the same own shader on both platforms so they match each other. Do not
  substitute Core Image filters: they would not match the reference or Windows.
- **Video delay**: a ring of `MTLTexture`s per output (`delayline::most`), the rules of
  R33 unchanged.
- **Sound**: Part 08. In short: an `MTAudioProcessingTap` in the item's `AVAudioMix` feeds
  the app's mixer for routing and ramps (to check on both systems); for a silent video
  disable its audio tracks so nothing is decoded.
- **Inspector, bin, transport UI**: AppKit `NSCollectionView` (or a Metal-drawn grid) for
  the bin; SwiftUI for the inspector's tabs; `NSOpenPanel`, `NSColorPanel`;
  `NSWorkspace.activateFileViewerSelecting` for Show in Folder.
- **Sandbox**: media is "referred to where it is, never copied". A sandboxed app can read
  a dropped file now but not at the next launch without a security-scoped bookmark, and
  ProPresenter's file has nowhere for one. Media inside the workspace folder is covered by
  the workspace's own bookmark; for media elsewhere either keep bookmarks in the app's own
  store keyed by path, or copy into the workspace's Media folder on adding. That is the
  maintainer's decision (section 9).

**On the iPad.** Keep: the bin's list and grid by touch, tap to play, the badges, the live
ring, Next Cue being followed, the transport with its markers drawn and its Marker menu,
markers firing, every setting in the files honoured (fit, crop, turns, flips, trims,
effects, loops, video delay). Leave out of the first form: the Media Inspector, marker
editing, changing layer or playback from menus, drags onto slides and macros (the first
form edits only words). One hardware decoder session budget is smaller: prefer one playing
video at a time plus the outgoing one during a transition. Cap the thumbnail cache in
memory. When the app is not frontmost the external screen stops being drawn; say so in the
guide. No decoding setting.

## 7. Building it again: Windows

- **Player, first choice from C#**: WinRT `Windows.Media.Playback.MediaPlayer` with
  `IsVideoFrameServerEnabled = true`; on `VideoFrameAvailable` note that a frame is ready,
  and in the render pass call `CopyFrameToVideoSurface` into a Direct3D 11 texture on the
  renderer's device (through `IDirect3DSurface`). `IsLoopingEnabled`,
  `PlaybackSession.Position`, `NaturalDuration`, `MediaEnded`. Decoding is DXVA through
  Media Foundation. To check: which thread may call the copy, the texture format it wants
  (BGRA), and its cost at 4K on the Iris floor machine.
- **Or lower**: `IMFMediaEngine` in frame-server mode (`OnVideoStreamTick`,
  `TransferVideoFrame` to an `ID3D11Texture2D`) with a DXGI device manager. Same engine,
  more control, COM from C#. Known pattern; to check from .NET.
- **What Media Foundation plays**: H.264 in mp4/mov/m4v always; HEVC and AV1 only with the
  Store's codec extensions installed; VP9/WebM with its extension (usually present on
  Windows 11); MKV container yes; ProRes no. Detect failure at open and tell the operator
  plainly which extension is missing where that can be told.
- **FFmpeg** (LGPL build, linked dynamically, D3D11VA hardware decode into NV12 textures)
  is the way to play everything Linux plays and to have exact seeks, but it brings its own
  clock and audio path and is a new dependency: **the maintainer has to agree first.** Put
  playback behind an interface (open, play, pause, seek, position, duration, latest frame
  and its time, ended, an audio tap) so it can be added for what Media Foundation refuses.
- **Loop, trim, count, time**: MediaPlayer loops only the whole file. For a trimmed video
  do as the reference does (watch the position, seek to the in point), but watch from the
  render tick, not a 20 Hz report. Seeking: `PlaybackSession.Position` set; exactness to
  check.
- **R27**: copy the frame once per pass of everything drawn together; all outputs sample
  that texture. One D3D11 device shared by the renderer and the player, with multithread
  protection on.
- **Outputs**: flip-model swap chains; `Present` only when something changed.
- **Thumbnails**: `IMFSourceReader` with video processing to RGB32; set the position to the
  wanted moment (it lands on the keyframe at or before), then read forward to the next
  sample marked `MFSampleExtension_CleanPoint` within the window, per R16. Do not use the
  shell's thumbnail: no control over the moment. Stills: WIC with a scaled decode, off the
  UI thread. Same disk cache.
- **Effects**: the 37 shaders to HLSL by hand (or generated at build time with glslang and
  SPIRV-Cross, which are build tools and not linked). One constant buffer; mind HLSL
  packing. Blur: an own separable Gaussian, shared in design with the Apple port.
- **Video delay**: a ring of textures and `CopyResource`; rules of R33 unchanged.
- **Decoding setting**: no guard. Keep the first-frame log line (hardware or software).
  Add a "processor only" setting only if a real machine needs one.
- **UI**: WinUI 3 `ItemsView`/`GridView` with virtualisation for the bin, thumbnails as
  bitmaps decoded off-thread; drag and drop with `StorageItems` for files from Explorer;
  `FileOpenPicker` (needs the window handle), `ColorPicker`; Show in Folder by
  `explorer.exe /select,` or `SHOpenFolderAndSelectItems`.
- **Sound**: Part 08 (`AudioGraph` with a media source input node, or the engine's own
  output; to decide there).

## 8. Tests that hold it

Unit tests (port these first; they are the specification):

- `tst_mediacue` (5): ProPresenter's own row is followed by nothing; each kind read as the
  cue says; anything to follow stops the video and leaves the rest alone; a cue to go to is
  named and taken away again; nothing changed that is already as asked or not a thing.
- `tst_mediasettings` (12): reads what ProPresenter wrote; plain media is plain; `isSet`;
  changes only what it names; refuses what cannot be; trims; effects kept, added, taken
  off; new effects and what the shader is given (slots, numbers, colours); the catalogue;
  sound; sound changes (byte-for-byte undo); carries over.
- `tst_playbackmarkers` (7): takes; added in time order with the rest left alone; a new
  marker's colour; rename, recolour, move; a marker's actions; a link finds its marker
  (`pick`); a duplicate has ids of its own.
- `tst_delayline` (4): none held; exactly so many frames late; now and then; how many to
  hold.
- `tst_decodingchoice` (17) and `tst_decodingguard` (17): Linux only; port the choice's
  order of say only if a port keeps the setting.
- `tst_showstate` (Part 04) holds R3, R4, R5 and R14's `followingMedia`.

Scripted tests (`tests/ui/t/`; they need the maintainer's fixtures):

- `media` (36): backgrounds carry on and are not restarted, foregrounds play once and give
  way; the bin's and the slide's menus (R8); the badges; media put on a slide.
- `mediainspector` (64): on a four-colour picture and a short video: flip, turn, crop,
  stretch and an effect each seen in the preview by colour at known points and each in the
  file at once while the output keeps what it had; another file keeps fit and effects but
  not crop; in point, out point and thumbnail set from the player; plays in to out.
- `mediatransition` (30): the bin's own transition, kept apart; the foot's layout.
- `markers` (68): add, rename, colour, actions, duplicate, delete, move; firing over a live
  slide; the transport's marks and Marker menu; the stage link; audio's markers.
- `transport` (22): follows the video; pause, play, +15, -15, restart, the slider seeking
  on release; a video that played once; and what it costs.
- `transports` (38): Next Cue's menu and a run red, green, blue, first again, then random;
  the three tabs each working their own player.
- `softdecode` (17), `decodeguard` (22), `decodeguard2` (11): the decoding setting and the
  guard on a made-up system.
- `videodelay` (17): a window and a pretend card output, twelve frames late, right way up.
- Also touching media: `drop`, `backgroundsound`, `mediaaudio`, `sound`, `macromedia`,
  `frames`, `paced`, `combinedsync`.

Fixtures made for the tests (`tests/ui/fixtures/made/`, git-ignored): a 20 s video with one
keyframe, a 4 s one, a 4K one-keyframe one, dark throughout, dark until 9 s, dark until 7 s
with one keyframe, VP9 in WebM, HEVC in MKV, one with sound, a PNG, a JPEG, a QuickTime
`.mov`. The scripts read here name only the 4 s, the with-sound, the QuickTime and the
picture; which script, if any, uses the others was not found.

Benchmark lines: the "video, ..." block (section 4), "show Pictures", and the dissolve
through Pictures.

What a port should test first: R4 with the unit vectors; `describe`/`apply` round trips on a
file ProPresenter wrote, comparing every other byte; R22's geometry as a pure function
(good shared vectors: settings + source size + box in, placed rect and crop out);
`passMarkers`; `delayline`; `followingMedia`; R16's choice of moment and the darkness rule
on the made videos; then a frame-identity test for R27 (a video whose every frame is
another grey, two views compared in each pass).

## 9. Open questions and guesses

- Every GUESS tagged above: Scale + Blur's field; crop before turn; flips after turn;
  effects without `enabled` are off; 1080-line pixel sizes; marker time in seconds, their
  colours and order; Next Cue's target id, no wrap, no repeat, unplayable rows skipped;
  a slide's media coming in by the slide's transition; the transport's tab never switching;
  the 15-frame limit of the delay; the inspector not changing what is live. None has been
  checked against a real ProPresenter.
- Whether ProPresenter reads a video's playback from the element's transport or from
  `Action.media.video`, or keeps both in step, has not been established. The app reads and
  writes only the element's.
- Not built in the reference: per-media volume in the inspector, alignment, delay, play
  rate, retrigger setting, a media's own transition, effect presets, end behaviours (stop
  on black, fade), soft loop, Background Blur and Invert, several media at once, marker
  cut/copy/paste. All are kept in files untouched.
- The transport's restart seeks to 0 of the file, not to a trimmed video's in point. Read
  in `qml/Transport.qml`; whether intended is not recorded.
- Apple sandbox: where a bookmark for media outside the workspace is kept, or whether such
  media is copied in. The maintainer's decision.
- Apple: what to do about WebM/MKV/AVI rows in an existing workspace beyond saying so.
- Windows: whether FFmpeg is agreed as a dependency; without it HEVC, AV1 and VP9 depend
  on Store extensions and ProRes does not play.
- The nouveau guard has never been confirmed on the machine it was written for.
- Whether hardware-decoded thumbnails are worth it on Apple silicon and on the Windows
  floor machine is unmeasured; the Linux answer was no.
