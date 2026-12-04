# Part 04: What is live: show state, layers, clears, looks, masks and the output scene

This part is the show itself: which slide the show is at, what is on each layer of an
audience screen (video input, media, slide, announcements, props, messages, mask), what
each clear takes off, what a clear group and Clear to Logo do, how a show goes on by
itself, which layers each audience screen gets (a look), and how all of that becomes
what one screen draws. The operator sees it as the orange ring on the live slide, the
red clear buttons and the Looks button; the audience sees the result. It carries the
rule "one keeper of what is live" (AGENTS.md, rule 4): a port keeps the same shape, a
plain state machine with no UI in it and the same tests, in Swift and in C#.
**Translate `tests/unit/tst_showstate.cpp` case by case before anything is drawn.**

## 1. What it does: the rules

Tags: [Pro] ProPresenter's behaviour or format; [Pro?] presented in the code as
ProPresenter's with no note of how it is known and not called a guess (likely, never
verified); [Own] this app's design; [GUESS] a guess, with whose.

### 1.1 The shape

- **R1 [Own]** One value, `show::State` (`src/showstate.h`), holds all that is live. It
  has no window, file, log, clock, timer or thread. Each operation changes it and
  returns an ordered list of `Effect`: what is then to happen outside. Slides, media
  and actions are carried as the plain maps the rest of the app passes round; the
  rules read a few keys and never make or change one.
- **R2 [Own]** One owner, `Show` (`src/show.cpp`, `Show::change`), is the only thing
  that changes it. Every change does, in this order: (1) copy the state; (2) run the
  operation, getting the effects; (3) announce what differs between the copy and the
  state now (one notification per group: slide place, announcements, advance, media,
  video input, audio, props, messages, stage message, copyright line, stage layouts,
  look id; and a revision counter that goes up when the slide or the next slide
  changed, which is what linked text boxes follow); (4) carry out the effects, in
  order, after R3. Step 3 comes before step 4 "so that whatever is told to show
  something finds it so".
- **R3 [Own]** `looksFirst(effects)`: if any effect is a `Look`, every `Look` effect is
  moved to the front (keeping their order) and the rest follow in the order they came;
  with none, the list is returned as it came. A slide's look action is produced after
  its slide (R14), but a screen must know what the look gives it before it is told of
  the slide (R70). The maintainer's rule, 2026-11-11.
- **R4 [Own]** Nothing of the state is saved. A start has nothing live. Opening a
  workspace calls `adoptLook(origin of the file's live look)`, which only records an
  id (R50). Changing workspace calls `clearAll()` then `leavePresentation()`.

Effects and what `Show` does with each (`Effect::Kind`, in the enum's order; the names
in brackets are the test helper's names, see section 8):

| Effect | Carried out as |
| --- | --- |
| Slide [slide], SlideOverMedia [slideovermedia], SlideWithMedia(media) [slidewithmedia] | signal `slideShown(Alone / OverMedia / WithMedia, media)`; the window dresses the slide per screen and tells every audience scene |
| NoSlide [noslide] | `slideCleared()`: every scene shows no slide |
| Media(media) [media], NoMedia [nomedia] | `mediaShown(media)`, `mediaCleared()` |
| Announcement, AnnouncementOverMedia, AnnouncementWithMedia(media), NoAnnouncements | `announcementShown(showing, media)`, `announcementsCleared()` |
| Advance(seconds, which) [advance], NoAdvance(which) [noadvance] | start (restart) or stop a single-shot timer; `which` is "" for the show, "announcements" for theirs |
| Audio(audio) [audio], NoMusic, NoSounds | handed to the audio layer (Part 08) |
| Timer(action) [timer] | handed to the timers (Part 05) |
| Look(id) [look] | `lookAsked(id)`: the looks' keeper copies that saved look into the live look (R51) |
| Message(id, values) [message], MessageTime(id, seconds) [messagetime] | the message is taken as it is now, with the action's words for its tokens; a per-message single-shot timer is started (seconds > 0) or stopped (0) |
| Note(topic, text) [note], Problem(text) [problem] | written to the session log; a Problem also goes to stderr and is logged under "PROBLEM" |
| Build [build] | `buildStepped(state.buildStep)` |
| Communicate(action), Capture(action) | handed to the devices (Part 17), the capture (Part 11) |
| VideoInput(index), NoVideoInput | nothing: the scenes read `liveVideoInput` |
| NoTimeline(which) [notimeline] | the timeline player of "presentation" or "announcements" stops |
| MediaSeek(seconds) [mediaseek] | the scene that plays the media sends the video there |

Props have no effect of their own: the scenes are bound to the list of props that are
on. That is deliberate (R72 relies on it).

### 1.2 The state

Every field of `State` (defaults in brackets):

| Field | Holds |
| --- | --- |
| `atSlide` (false), `key`, `playlistId`, `presentation`, `index` (-1), `count` (0), `slide`, `next`, `disabled` | The show's place: the row the presentation was opened from and that row's playlist ("" for a library), its name, the slide's place, how many slides, the slide map and the one after it, the places of disabled slides |
| `copyright` ("") | The copyright line laid over the live slide, or "" |
| `cleared` (true), `clearedByCue` (false) | Nothing is on the slide layer; and that is because the slide's own action took it off |
| `buildStep` (0) | On Click builds of the live slide run so far |
| `videoInput` (-1) | The input on the video input layer, by its place in the workspace's list |
| `hasMedia`, `media`, `mediaPlaylistId`, `mediaPlace`, `logo` | The media layer: what is on it, the media playlist it came from ("" if a slide or an action brought it), where its playback markers are kept, and whether it is the logo |
| `announcement` (a `Place`: atSlide, key, playlistId, presentation, index, count, slide, next, disabled, cleared, clearedByCue), `announcementHasMedia`, `announcementMedia`, `announcementMediaPlace` | The announcements layer: a second place in a second presentation, with media of its own under its slide |
| `hasMusic`, `music`, `musicPlaylistId`, `sounds` (list), `audioPlays` (0) | The audio layer: one piece of music, any number of sound effects in the order started; each started piece gets `play = ++audioPlays` in its map |
| `props` (list of ids) | Props that are on, in the order turned on: the last is in front |
| `messages` (list of ids) | Messages shown, the same |
| `stageMessage` ("") | What the stage is being told |
| `lookId` ("") | The saved look last made live, by id. NOT what the screens get (R50) |
| `stageLayouts` (map screen id -> layout id) | The layout each stage screen has; absent or "" is the plain view |
| `advance`, `announcementAdvance` (`Advance`: waiting, seconds, toFirst, loops) | A going on by itself that is waiting, for each place |
| private: `m_runningCue`, `m_runningAnnouncement`, `m_run`, `m_announcementRun` | While a cue's actions run; how many slides in a row have gone on with no time between |

Derived: `cueLive() = !cleared || clearedByCue` (the slide to mark with the live ring);
`at(key, playlistId) = atSlide && same key && same playlistId`; the same two for the
announcements.

### 1.3 The layers of an audience screen, back to front

**R5 [Pro?]** Black; the video input layer; the media layer; the slide layer (with the
copyright line over it, as part of it); the announcements layer (its own media, its
own slide over that); the props (first turned on at the bottom); the messages (the
same); the mask. Audio is a layer of the show with nothing drawn. The stage message is
not a layer of the output: no clear takes it off. (Order as ProPresenter's Looks window
lists it, top first: masks, messages, props, announcements, slide, media, video
input.)

### 1.4 A slide goes live: `State::goLive(cue, withoutMedia, workspace, byTimer)`

- **R10 [Own]** `cue.index` outside `0 ..< cue.count`: nothing happens, no effects.
- **R11 [Pro]** A cue whose `destination` is "announcements" goes to the announcements
  (R40). Otherwise, in this order:
  1. `brings = !withoutMedia && slide.media is not empty`.
  2. `dropLogo(mediaComes: brings)` (R36).
  3. The place becomes the cue's; `cleared = false`, `clearedByCue = false`,
     `buildStep = 0`.
  4. `copyright` = the composed line if the workspace's display is `enabled`, the
     presentation's details say `display`, and `ccli::shownOn(display, index, count)`;
     else "". (Part 05 has the composing.) [GUESS, ours: that the line belongs to the
     slide layer and that announcement slides have none.]
  5. `playing = brings && alreadyPlaying(media)` (R12).
  6. A Note under "live" (slide n of m of "name", its label, and what became of its
     media).
  7. If the slide names media (`mediaName`) that the workspace did not have (no
     `media` map) and `withoutMedia` is false: a Problem; the slide is shown anyway.
  8. Not `brings`: if a foreground is on the media layer, `clearMedia` (NoMedia)
     first; then `Slide`. `brings && playing`: `SlideOverMedia`. Otherwise the media
     layer becomes this media (`mediaPlaylistId = ""`, `mediaPlace = {kind "slide",
     path cue.file, slideId}` or empty if either is missing) and `SlideWithMedia(media)`.
  9. The slide's actions, in their order (R14), with `m_runningCue` set.
  10. `arm` the going on by itself (R44).
- **R12 [Pro?]** `alreadyPlaying(asked)`: a background that is the one already on the
  layer is left to play. Exactly (`playsOn` in `src/showstate.cpp`):

  ```
  false if: nothing on the layer, or what is playing is a foreground, or asked is a
            foreground, or asked.retriggers, or asked.path != playing.path,
            or lookOf(asked.settings) != lookOf(playing.settings)
  true  if asked is not a video
  else  playing.loops && asked.playback == playing.playback
        && (playback != 2 || asked.loopCount == playing.loopCount)
        && (playback != 3 || asked.loopSeconds == playing.loopSeconds)
  ```

  `lookOf(settings)` is only what changes how media looks or plays: `scale`,
  `blurred`, `rotation`, `flipH`, `flipV`, `inPoint`, `outPoint` (0 unless
  `trimmedOut`), the four crop edges only if `cropOn`, and for each effect that is
  `on` the triple (`renderId`, `numbers`, `colors`). Media with no settings equals
  media set to nothing. The thumbnail moment and the file's stated size and length
  are not compared.
- **R13 [Pro]** `withoutMedia` is a click with Alt held: the slide and its actions and
  not its media ("as in ProPresenter", per the code). A foreground already on the
  layer is still ended by it (step 8).
- **R14 [Pro?]** The slide is shown first and its actions are then done, in order
  (`runAction`). By `kind`:
  - `timer`: Timer effect with the whole action.
  - `clear`: if `done` is false (a layer this app does not do), only a Note
    "...: not done here". Else, if the action has `announcements: true`, the
    announcements are cleared; else by `layer` (the file's `ClearTargetLayer`): 0
    everything (slide, media, video input, announcements, props, messages, music,
    sounds; NOT the timelines, so that an action on a timeline does not stop it), 1
    music and sounds, 2 media, 3 video input, 4 props, 6 Clear to Logo (R35), 7
    messages, 8 sounds only, anything else (5) the slide.
  - `audio`: play its `audio` map from no playlist (nothing follows it).
  - `media`: its `media` map put on the media layer as a click in the bin would
    (R30), from no playlist; missing file: a Problem and nothing else.
  - `clearGroup`: found by `groupId`, failing that `groupName`; cleared (R33).
  - `stage`: each stage screen the action gives a layout gets it (R49).
  - `look`: found by `lookId`, failing that `lookName`; `lookId` set; Look effect.
  - `prop`: found by id, failing that by name; turned on, or with `clear` off; if it
    is already that way nothing changes.
  - `videoInput`: `showVideoInput(max(0, inputIndex))`.
  - `mediaPlaylist` / `audioPlaylist`: R31.
  - `message`: found by id then name; shown with the action's text-token values.
  - `capture`, `communication` (the latter only if `done`): effect with the action.
  - `macro`: found by id then name; its actions run at `depth + 1`. At `depth >= 8`
    a Problem ("gone round eight times") and it is not run. A slide's own actions
    are depth 0; a macro run by hand, a marker's and a timeline's actions start at 1.
  - any other kind: Note "...: not done here".
  Each action also leaves a Note under "action".
- **R15 [Own]** A slide whose own actions clear the slide layer (directly, by a clear
  of everything, by a clear group that has the slide, or through a macro its cue
  runs) leaves `cleared = true, clearedByCue = true`: it is still the slide the show
  is at and still the one to mark live. That is how a cue is made that shows nothing
  of its own. A macro run by hand that clears the slide does not mark it. (This is the
  0.5 fault that caused the whole part to be pulled out of the window's script.)

### 1.5 Stepping, builds, what is likely next

- **R20** `stepTarget(key, playlistId, delta, announcements, disabled, count)`:

  ```
  if the show (or the announcements) is not at this presentation:
      return enabledFrom(0, +1, count, disabled)      // its first enabled slide
  target = index + delta          // from a cleared layer too: the index is kept
  if target < 0 or (count >= 0 and target >= count): return target   // nowhere
  return enabledFrom(target, sign(delta), count, disabled)
  ```

  `enabledFrom(from, step, count, disabled)` is the first place from `from` going by
  `step` that is within range and not disabled, else -1. Next after a clear is the
  slide after the cleared one [the maintainer's ask, 2026-11-08]; Previous is the one
  before it [GUESS, ours]. Disabled slides are passed over by Next, Previous and by
  what goes on by itself; a click on one, or its number typed, shows it [the
  maintainer's choice, 2026-10-22].
- **R21** `stepBuild(key, playlistId, index, &ran)`: if the show is at this
  presentation, not cleared, `index` is -1 (Next) or the live index (a click on the
  live slide), and `buildStep < slide.buildSteps`: `buildStep += 1`, a Note, a Build
  effect, `ran = true`. Otherwise nothing, and the caller goes on to the next slide or
  triggers the clicked slide again. [Pro per the maintainer: Next steps through a
  slide's builds first. GUESS, ours: a click on the live slide runs its next build.]
  The announcements' slides are not stepped so.
- **R22 [Own]** `likelyNext(live, count, disabled, groupStarts)`, for painting words
  ahead: the slide Next would go to, the one Previous would, then each group's first
  slide, nearest to `live` first and of two as near the later; never `live`, a
  disabled slide or a repeat. With `live` -1: the first enabled slide, then the
  groups'. The maintainer's choice of slides, 2026-10-31.

### 1.6 Media, audio and what follows them (rules of this state machine; Parts 07, 08 draw and play them)

- **R30** `showMedia(media, playlist)`: `dropLogo(true)`; if `alreadyPlaying`, a Note
  and no Media effect, but `media` and `mediaPlaylistId` ARE replaced (the playlist
  it was picked from now follows) and `mediaPlace` is kept; otherwise `mediaPlace =
  {kind "mediaRow", item id}` (empty when from no playlist or with no id) and
  `Media(media)`. The slide layer is untouched.
- **R31 [GUESS, ours]** A playlist action finds its playlist by id then name through
  `Workspace.playlist(bin, id, name)` (asked only when such an action runs). If that
  playlist is "playing" (its id is `mediaPlaylistId` with media on, or
  `musicPlaylistId` with music on) and the action is not `retrigger`: left to play.
  Else it starts at the row the action names if that row is still there with a file,
  otherwise the first row with a file; with `retrigger` the media row is given
  `retriggers: true`. No playlist, or nothing playable: a Note only.
- **R32** `mediaFinished(id, rows, random)`: only if media is on, came from a playlist
  and its `id` is `id`. `followingMedia`: by the ended row's `next`: "next" the first
  playable row after it; "first" the first playable row; "cue" the row whose `cueId`
  is `nextCue`, if playable; "random" one of the other playable rows (index from
  `random(n)`), or itself if it is the only one. A following row is shown as a click
  on it would be. [GUESSES, ours: Next stops at the last row; Random never repeats
  the row just played where there is another; rows with no file are passed over.]
  `audioFinished(play, rows)`: a sound effect is removed from the list; music whose
  `playback` is "next" and that came from a playlist is followed by the first row
  after its own that has a file. [GUESS: it stops at the last row.]
- `playAudio`: a missing file is a Problem and nothing gives way; a sound effect is
  appended; music replaces the music (one Audio effect, no NoMusic: the player takes
  the old off as it brings the new on).

### 1.7 Clears

Each clear does nothing, and says nothing, when its layer is empty (one exception in
R33a).

- **R33a** `clearSlide`: unless the slide's own cue is doing it, the going on by
  itself is stopped first, even if the layer is already clear. Then, if not already
  cleared: Note, `copyright = ""`, `cleared = true`, `clearedByCue = m_runningCue`,
  NoSlide. The show stays at its slide (R20 steps on from it).
- `clearMedia`: `hasMedia = false`, `logo = false`, playlist and place emptied,
  NoMedia. `clearVideoInput`: -1, NoVideoInput. `clearProps`: the list emptied, a
  Note, no effect. `clearMessages`: a `MessageTime(id, 0)` for each, list emptied.
  `clearAudio` = music (NoMusic) then sounds (NoSounds); `clearAudioEffects` = sounds.
- `clearAnnouncements`: unless their own slide's action is doing it, their going on is
  stopped. Nothing more if `announcement.cleared && !announcementHasMedia`. Else
  `clearedByCue = running && !cleared`, `cleared = true`, media gone, NoAnnouncements.
  They stay at their slide.
- **R33 [Pro for the file; see tags]** `clearGroup(id)`: a group the workspace has not
  clears nothing. Otherwise its layers are cleared in this fixed order whatever order
  the file has: slide, media, videoInput, announcements, props, messages, music (if
  "audio"), sounds (if "audio" or "audioEffects"); then a NoTimeline for each of its
  `timelines`, whatever layers it has. [GUESS, ours: that ProPresenter's "audio"
  stops the sound effects too.] By hand a group is found by id only; by an action,
  by id then name.
- **R34** `clearAll()` (by hand, by a MIDI note, on changing workspace): Note, then
  slide, media, video input, announcements, props, messages, music, sounds, then
  NoTimeline("presentation") and NoTimeline("announcements") always. [Pro for the
  group: ProPresenter's own Clear All group names both timelines. GUESS: that the
  plain clear-everything stops them too.]
- **R35** `clearToLogo(workspace)` (F12; a clear action of layer 6) [Pro: the key, the
  action, and that the logo is a setting of the computer, not of a workspace. GUESSES,
  ours: that it clears the audio as Clear All does, and that the logo is shown as
  media is; the second the maintainer accepted as the app's choice on 2026-11-13
  ("logo on media layer is great"), though ProPresenter's own was never looked at].
  Order: Note; clearSlide; clearMedia unless the logo is already up
  (`logo && hasMedia && media.path == workspace.logo.path`); clearVideoInput;
  clearAnnouncements; clearProps; clearMessages; clearMusic; clearSounds. Already up:
  stop there. No logo set: a Note. File missing: a Problem. Otherwise the logo goes
  on the media layer (`logo = true`, no playlist, no place) with `Media(logo)`, last.
  The timelines are not stopped. `logoMedia(file, video, exists)` is: `id "logo"`,
  the file's name, `logo: true`, a background, `loops = video`, `playback = 1` for a
  video else 0, `volume 0`, `retriggers false`, `missing = !exists`; empty for no file.
- **R36 [the maintainer, 2026-11-12 and 2026-11-13]** The logo stays only while
  nothing else is on. `dropLogo(mediaComes)`: if `logo`, clear the flag, Note, and
  unless media is coming to take its place, `clearMedia`. Called by: a slide going
  live (`mediaComes = brings`), an announcement slide going live, `showMedia` (true),
  a video input put on (only when it changes), a message shown, a prop turned ON.
  NOT by audio ("Let's leave it on when starting audio!"), a prop turned off, a look
  or the stage message. Clearing the media clears it.

### 1.8 The announcements

- **R40 [Pro]** A presentation whose Destination is Announcements goes to a second
  place, `State::announcement`, on its own layer over the slides and under the
  props. The show's own place does not move. `goLiveAnnouncement` is R11 with these
  differences: `dropLogo(false)`; no copyright line and no build steps; the media is
  the layer's own (`announcementMedia`), judged by the same `playsOn` against it;
  not `brings` with a foreground under it: `AnnouncementWithMedia(empty media)`
  (the slide stays, the media goes) instead of a clear; the effects are
  `Announcement`, `AnnouncementOverMedia`, `AnnouncementWithMedia`. Its actions do
  what they say: one that clears the slide clears the SHOW's slide layer, not this
  one; one that names the announcements clears this layer and leaves it marked
  (`clearedByCue`).
- **R41** Stepping, following a reload and going on by itself each have an
  announcements flavour, counted apart from the show's. Media triggered by itself
  always goes to the media layer, never theirs.
- **R42 [GUESS, ours]** A look's theme is not put on announcement slides. Changing a
  presentation's Destination leaves what is on the output where it is.

### 1.9 Going on by itself: Go To Next Timer and Slide Show

- **R43 [Pro]** What a slide asks for as it goes live (`advanceOf`): its own
  `goToNext {seconds, loop}` wins: wait `max(0, seconds)`, to the first slide if
  `loop`, else to the next; from the last slide without `loop` there is nowhere to go
  and nothing is started. Failing that, a presentation `slideShow > 0`: wait that
  long, to the next, and from the last to the first (`loops`). Else nothing.
- **R44** `arm`: if what is wanted has `seconds <= 0`, count it (`run`); when
  `run > max(1, count)` the presentation has gone all the way round with no time
  passing: a Problem, nothing is started, `run = 0`. `run` is also reset by any slide
  that goes live by hand and by any slide that takes time. Wanted: store it, Note,
  `Advance(seconds)`. Not wanted but one was waiting: clear it, `NoAdvance`.
  [GUESS, from files: a time of 0 goes on at once in ProPresenter too.]
- **R45** When the timer fires, `takeAdvance(announcements)` clears the waiting and
  answers the place: -1 if nothing was waiting or the place has no slide; the first
  enabled slide if `toFirst`; else the next enabled slide; else, if `loops`, the
  first enabled; else -1. `Show` then asks the window to put that slide live with
  `byTimer = true` (the window has the presentation; the state has only the slide).
- **R46 [the maintainer: "You still need to trigger a slide"]** Nothing starts but by
  a slide going live. What is waiting is stopped by: a clear of that slide by anyone
  but its own action; another slide going live there (it arms or disarms anew);
  `follow()` finding that the slide, as re-read, no longer asks for one;
  `leavePresentation()`. A timer still asked for after a re-read runs out as started.

### 1.10 The presentation changing under the show

- **R47** `follow(cue)`: the presentation was read again or reordered; the place takes
  the cue's index, count, slide, next and disabled list; nothing on the output
  changes. `placeAfterReload(before ids, index, after ids)`: the slide with the same
  id, and of several uses of that id the one as far along as it was (the k-th before
  is the k-th after); -1 if gone. `renamed(from, to)`: a place in a library (no
  playlist id) whose key is `from` becomes `to`; a playlist row keeps its own id.
  `leavePresentation()`: both goings-on stopped, both places emptied; `cleared`
  flags and everything on the layers stay.

### 1.11 Props, messages, the stage (rules here; Parts 05 and 10 draw them)

- **R48** `toggleProp(id)`: on -> off (Note). Off -> on only if the workspace has it:
  the others of its collection are removed first if the collection is `single`,
  `dropLogo(false)`, appended. `setProp(id, on)` toggles only if it differs.
  `dropMissingProps`/`dropMissingMessages` when the workspace's lists change.
  `setMessage(id, true)`: a message the workspace has is moved to the front even if
  already shown, with `Message` then `MessageTime(seconds)` (so its time starts
  again); hiding gives `MessageTime(id, 0)`. `messageTimeUp(id)` hides it if still
  shown. A stage message of only white space hides; `Show` flashes for 8 beats of
  250 ms after one is shown [Own; ProPresenter's flash has not been seen].
- **R49 [Pro for the file]** A stage action lists `assignments {screenId, screenName,
  layoutId, layoutName}`. A stage screen's line is the one naming it by id, failing
  that by name. If the action names none of this workspace's stage screens, the
  first line that gives a layout goes to the FIRST stage screen only. A layout is
  found by id then name; one the workspace has not changes nothing. A workspace
  with no stage screens listed has one, id "", named "Stage". `stageAssignments`
  writes a new action naming every stage screen (as ProPresenter does) and a changed
  one keeping its other lines.

### 1.12 Looks

- **R50 [Pro: seen in a workspace of ProPresenter's own, and its API answers a look
  whose id is none of the saved ones]** `Configuration/Workspace` has the saved looks
  (`audience_looks`) and, beside them, one more look, the live look
  (`live_audience_look`), with a uuid of its own and `original_look_uuid` naming the
  saved look it was copied from. What the screens draw is the live look and nothing
  else. `State.lookId` is only "which saved look was last made live", for a tick in a
  menu and for actions.
- A look's line for a screen (by `pro_screen_uuid`): `slide`, `media`, `props`,
  `messages`, `announcements`, `videoInput` on or off; `theme` and `themeSlide`;
  `mask`. A screen the look has no line for gets everything, no theme, no mask.
- **R51** `Looks::makeLive(id)`: unknown id is an error. If the live look has an id,
  its origin is `id`, its name and transition equal the saved look's and every
  screen either names has an equal line (compared by the fields this app knows):
  nothing is done (the usual case in a
  service: every song's first slide goes over to the same look). Otherwise the live
  look in memory becomes a copy of the saved look under the live look's own id (or a
  placeholder until the file gives it one), with `origin = id`; the screens are told
  at once; the file is written 300 ms later (single shot, restarted by each call),
  because a safe write waits for the disk ("some 8 ms on the laptop this is made
  on") and a slide going out must not. The pending write is flushed before any other
  write to that file, before another workspace is opened and as the app quits. After
  a write the file is read again and is what is true. In the file, the live look
  becomes a whole copy of the saved look's message (fields this app does not know
  included), keeping the live look's uuid (a new one if it had none), with
  `original_look_uuid` set. [GUESS, ours: that ProPresenter copies over the live
  look even when it came from that same look.] If the live look had been changed by
  hand, the log says those changes go.
- **R52** `setLook(id)` on the state: a look the workspace has not does nothing; else
  `lookId = id` and a Look effect, every time it is asked (asking again is how the
  live look is put back as saved).
- **R53** A change to one line (`setScreen`) of the live look is written at once and
  the screens follow at once; of a saved look, the screens do not change. The live
  look is "changed" when its origin still exists and their lines differ. `saveLive`
  copies the live look's `screen_looks` whole into the saved look it came from,
  which keeps its own id, name and transition. `add` copies the picked look (or the
  live look) whole minus `original_look_uuid` under a new uuid, or makes a new one
  with `transition_duration = 1` and a line of everything for each screen.
- **R54** The look's `transition_duration` (seconds) is how long each layer takes to
  come or go on a screen when the look changes (R70).
- **R55 [Pro: "alternate theme"]** A screen's theme: every slide of the presentation
  layer shown on that screen is dressed in the theme slide as it is shown
  (`Themes.dressed`, Part 13), the presentation untouched. When the look changes a
  screen's theme, the live slide is shown again there at the end of the turn, and
  not at all if a slide has been shown since (R71).
- **R56 [Own, and AGENTS.md's last rule]** The operator's preview of an audience
  screen shows what the live look gives that screen: its layers, its theme, its mask.

### 1.13 Clear groups (the file)

- **R60 [Pro: one file of ProPresenter 20's own]** `Configuration/ClearGroups` is a
  list of groups: id, name, the layers, a picture (number 1 to 32, or 0 with image
  bytes of the user's own), a tint and whether it is on, hidden, the timelines it
  stops, and `clear_presentation_next_slide` (kept, not acted on). A workspace with
  no file has the one group ProPresenter starts with, "Clear All": all eight layers,
  picture 11 (All), white tint not on, both timelines, next slide cleared too. It is
  not written until something changes. [GUESS, ours: its id here is this app's own
  constant, `936CE7CA-CDF7-4D72-A663-42F427823B0E`; whether ProPresenter's has a
  fixed id is not known.]
- **R61** The eight layers, in ProPresenter's order, as (key: target layer,
  destination): audio (AUDIO), audioEffects (AUDIO_EFFECTS), messages (MESSAGES),
  props (PROP), announcements (ALL with destination ANNOUNCEMENTS), slide (SLIDE),
  media (BACKGROUND), videoInput (LIVE_VIDEO). A target that is none of these (the
  logo) is kept and not listed. A layer ticked is inserted before the first target
  that comes after it in that order; unticked and ticked again leaves the file byte
  for byte as it was. A change that changes nothing writes nothing.
- **R62 [GUESS, ours]** F1 clears the first group of the list (Clear All unless
  reordered), or everything if the list is empty. A new group has no layers, the
  first digit picture no group has, the white tint off, no timelines.

### 1.14 Masks

- **R63 [Pro for the file; the rest GUESSES, no workspace seen had a mask]** A mask is
  a slide and a name (`ProMask { base_slide, name }` in `Configuration/Workspace`),
  known by its slide's uuid, which a look's line names in `mask_uuid`. It is drawn
  over everything on the screens the live look gives it to, has no transition, comes
  and goes at once, and no clear takes it off. Removing a mask clears `mask_uuid`
  from every saved look and the live look. A new mask is an empty 1920 by 1080 slide
  with `draws_background_color = false`, named "Mask", "Mask 2", ...

### 1.15 The output scene

- **R70 [Own, the maintainer's rule 2026-11-11]** Each layer a look can keep from a
  screen (video input, media, slide, announcements, props, messages) has a gate. Its
  opacity goes between 0 and 1 over the look's time, by the screen's own frames.
  Two rules:
  - A layer the look gives back comes back with what is being put on it, not with
    what it held while away. A change that arrives while the layer is out of sight is
    made from nothing (the old content is dropped unseen: `TransitionLayer.veil`),
    and the layer is not let be seen until that change is made (`landed`), nor
    before the end of the turn in which the look gave it back, so that it does not
    matter which the screen is told first. A change never made lets the layer be
    seen after 1.5 s.
  - A layer the look takes away by a fade goes with what it had. While it fades, a
    change of the slide layer or of the announcements is kept back (the last one
    asked for) and made when the layer has gone, or when the look gives it back.
    Media is not kept back (one screen plays it for all). Props and messages change
    at once while unseen and are not kept back.
  [Pro's documented rule is another: a slide that changes the look keeps its
  transition and takes the look's length. Not built.]
- **R71** A layer a look keeps from a screen is still kept up to date out of sight.
- **R72** A slide and the media its cue brings change as one: the media is given to
  the media layer, and the slide is held until that layer has a picture to show
  (`waiting` false); both then begin in the same frame, the slide by the slide
  transition, the media by the media transition [the maintainer, 2026-11-08; until
  then media a slide brought came in by the slide's, a wrong guess]. A slide shown
  over media that is still being waited for is held the same way.
- **R73 [Own]** A slide's words are painted before it is given to its layer, so that
  it is drawn whole in its first frame; it waits for them at most 250 ms.
- **R74** The copyright line is drawn while there is one and the slide gate is open;
  it comes and goes at once [GUESS, ours]. The announcements layer and the messages
  layer are made when first used and kept. The mask is made only for a screen that
  has one.
- **R75** A scene made later (a screen added, a preview) is told what is live at
  once: the media last played, the live slide dressed for its screen, the
  announcement.
- **R76 [Own]** 120 ms after a slide is shown, the `likelyNext` slides, dressed for
  each screen, are handed to that screen to paint their words ahead.

## 2. ProPresenter's files it reads and writes

- `Configuration/Workspace` (`rv.data.ProPresenterWorkspace`, `proworkspace.proto`):
  `audience_looks` (2), `live_audience_look` (3), `masks` (4). The screens
  (`pro_screens`, Part 09) and `stage_layout_mappings` (Part 10) are in the same
  file. `ProAudienceLook { uuid, name, screen_looks, original_look_uuid,
  transition_duration }`; `ProScreenLook { pro_screen_uuid, props_enabled (2),
  live_video_enabled (3), presentation_background_enabled (4),
  template_document_file_path (5, a URL), template_slide_uuid (6),
  presentation_foreground_enabled (7), mask_uuid (8), announcements_enabled (9),
  props_layer_enabled (10), messages_layer_enabled (11) }`.
  - Read: slide = `presentation_foreground_enabled`, media =
    `presentation_background_enabled`, props = `props_layer_enabled`, messages,
    announcements, videoInput = `live_video_enabled`, mask.
  - **Trap**: there are two props switches. This app reads and writes
    `props_layer_enabled` (10); `props_enabled` (2) is set true on a line made here
    and otherwise never touched. Nothing in the code says why. See section 9.
  - A theme is named by a URL of the computer that wrote it. Only what follows the
    last "/Themes/" matters, minus a trailing "/Theme" (`lookfile::themePlace`). A
    theme that is not changed is left named as the file had it. A new one is written
    as `absolute_string` (a percent-encoded file URL of
    `<workspace>/Themes/<place>/Theme`) plus `local { root: ROOT_BOOT_VOLUME, path:
    that path without its leading slash }`, which is how a Mac writes one.
  - A live look with no uuid is still one; it gets a uuid when next written.
  - Every write parses the whole file, changes one thing, and writes the whole file
    back atomically. A file that does not parse is left alone and an error returned.
    Three source files (`lookfile`, `maskfile`, `screenfile`) each load and save this
    one file by themselves; a port may share the loader but must keep "change only
    what the change is about".
- `Configuration/ClearGroups` (`rv.data.ClearGroupsDocument`, `clearGroups.proto`):
  `groups[] { uuid, name, layer_targets[] (Action.ClearType: target_layer,
  content_destination), is_hidden_in_preview, image_data, image_type, is_icon_tinted,
  icon_tint_color, timeline_targets[] (Action.ContentDestination),
  clear_presentation_next_slide }`. Fields equal to 0 are left unwritten as the file
  leaves them. `clearfile::keep` writes the standard file before an action first
  names the standard group by id, so that ProPresenter finds it under that id.
- A clear action on a slide or in a macro: `Action.ClearType { target_layer,
  content_destination }` (`action.proto`; Part 05 has actions).
- Read by other parts and only consumed here: a slide's Go To Next (the cue's
  `completion_target_type` NEXT or FIRST, `completion_action_type` AFTER_TIME,
  `completion_time`), a presentation's `slide_show_duration` and
  `content_destination`.
- **Not ProPresenter's, kept in the app's own settings**: the logo file (ProPresenter
  keeps its own in its preferences, `Preferences.General.logo_path`, not in a
  workspace); the layout each stage screen had, per workspace; which screen the
  preview shows. Up to 0.81 the app kept "which look is live" in its settings and
  wrote nothing to the file: do not repeat.

## 3. How the Linux app does it

| File | Holds |
| --- | --- |
| `src/showstate.h/.cpp` | `State`, `Cue`, `Workspace`, `Effect`, every rule of section 1.1 to 1.11, the look-ups by id then name. Depends on QtCore and `ccli.h` only |
| `src/show.h/.cpp` | `Show`, the QML singleton: `change()`, the two advance timers (single shot, precise), a timer per timed message, the stage flash, the properties QML binds to, and what a linked text box asks for (`slideText`, `slideNotes`, `chordLines`: Parts 02, 10, 14) |
| `src/lookfile.h/.cpp` | Plain functions on the looks in `Configuration/Workspace` |
| `src/looks.h/.cpp` | `Looks` singleton: saved looks and the live look as maps, `liveOf(screenId)`, `makeLive` with the delayed write, `setScreen`, `saveLive`, `add`, `rename`, `remove` |
| `src/clearfile.h/.cpp`, `src/cleargroups.h/.cpp` | Plain functions on `Configuration/ClearGroups`; the singleton QML talks to |
| `src/maskfile.h/.cpp`, `src/masks.h/.cpp` | Plain functions on the masks; the singleton, each mask with its slide ready to draw |
| `qml/OutputScene.qml` | One audience screen's layers, gates, held slide, paint-first, video delay, statistics |
| `qml/Output.qml` | An `OutputScene` in a window; passes everything through |
| `qml/LookGate.qml` | R70 as a small item: `on`, `duration`, `value`, `unseen`, `going`, `open`, `arrives()`, `landed()`, `keep(fn)` |
| `qml/AnnouncementLayer.qml` | The announcements: a media layer and a slide layer, with the same held-slide rule |
| `qml/LooksPanel.qml`, `ClearGroupsPanel.qml`, `ClearGroupGlyph.qml`, `clearglyphs.js`, `GoToNextPanel.qml` | The Looks window, the clear groups window, the 32 pictures (two from ProPresenter's pack, digits as characters, the rest this app's own line drawings), the seconds panel |
| `qml/ShowControl.qml` | The tabs of timers, props, stage, macros, audio, messages (Part 18) |
| `qml/Main.qml` | `goLive`, `goLiveIn`, `cueAt`, `step`, `clickSlide`, the clears, `clearFirstGroup`, `slideFor`, `redressLater`, `eachAudienceScene`, `sceneMade`, the `Connections` to `Show` and the `Binding`s that hand `Show` the workspace's lists |

**The order of things at a click on a slide** (the benchmark times it: "work in the
click itself", 5.1 ms median for a slide of words on the 2017 laptop at 0.123, and
"to the output showing a slide", 19.7 ms):

1. `Main.clickSlide`: `Show.stepBuild` first (R21); else `goLiveIn`: remember the
   presentation as read (`liveDocument`), tell the timeline player, build the cue
   (`cueAt`), `Show.goLive(cue, withoutMedia)`.
2. `Show::change`: copy, `State::goLive`, notifications (the grid's live ring, the
   stage's text boxes), then effects, looks first.
3. `lookAsked` -> `Looks.makeLive` (memory only; R51) -> every scene's `slideOn`,
   `mediaOn`, ... and theme key are re-read through bindings; a theme change queues
   `redressLater`.
4. `slideShown` -> `Main.onSlideShown`: the slide's transition (its own, else its
   presentation's, else the one in use), the slide dressed for each screen
   (`slideFor`), build times, then every audience scene is told `showSlide`,
   `showSlideOverMedia` or `showSlideWithMedia`; `lookingAhead` restarts (120 ms).
5. In each scene: `keptBack`? else `giveSlide`: paint first, then
   `slideLayer.show(slide, {buildTimes}, transition)`; the transition layer makes its
   change with the screen's next frame and says `landed`.
6. Notes to the log, timer actions, the advance timer, as they come in the list.
7. The grid scrolls to the live slide.

Everything above runs on the app's main thread. Kept off it: the painting of words
(Part 02), video decoding (Part 07), and the write of the look file, which is on the
main thread but 300 ms after the click. No file is read in a click.

What crosses to QML: untyped maps and lists. The scenes are not told of looks by a
signal: each scene's switches are bindings on `Looks.liveOf(screenId)`.

## 4. Why it is the way it is

- **2026-10-09** (`af0c1ef`): what is live was loose properties of the operator
  window, changed from functions spread through 2,500 lines of script. A slide that
  cleared itself lost its live mark (0.5). It was pulled into `showstate` with unit
  tests; "anything that decides what the audience sees belongs here and not in a
  window's script". Do not repeat the old shape.
- **2026-10-10** (`109aea5`): the live look became a look of its own in
  ProPresenter's file. The no-op for an unchanged look and the delayed write were
  made then because a look action is on the path of a click and many songs' first
  slide carries one. An action undoing a hand change to the live look surprised, so
  the log says when it happens. A note in the Looks menu that the live look "has
  been changed" was taken out: on first start with a workspace ProPresenter had left
  changed it read as a warning about something nobody had done.
- **2026-10-11** (0.86): clear groups. F1 is the first group, not "everything".
- **2026-10-14** (0.94): announcements, Go To Next, Slide Show, masks, from the
  maintainer's description. Ten guesses told and not yet answered (section 9).
- **2026-10-21** (0.104, 0.105): clears as two icon-only columns beside one preview,
  as ProPresenter 7 has them; the video input layer.
- **A preview that did not go by the look**: a layer a look had taken off a screen was
  still in the operator's preview and every test passed; it "read as the look not
  having worked". Hence R56 and the rule that a test looks at what is drawn.
- **2026-11-06** (`353bc49`): the fades of a look's layers were Qt animations, stepped
  by a timer of Qt's own while two windows show, out of time with the screen; a look
  changed over a playing video took the video's turn. Now by the screen's frames.
- **2026-11-08** (0.127): after running services, Next after a clear brought the
  cleared slide back; the maintainer wanted the next slide (R20).
- **2026-11-11** (0.135, `022f123`): with a look live that kept the slides from a
  stream, a slide whose action went to a look that gave them back showed the slide
  before it on the stream, dissolving away, "and for a moment even with a cut".
  Cause: effects were carried out slide first, look after; the stream's hidden slide
  layer had begun old-to-new, or was still waiting for words to be painted, when the
  look revealed it at once. Fix: R3, R70, and `redressLater` (a screen was told of a
  new theme before it was told its slides were going, and showed the slide twice).
  Test traps: the fixture's looks have a 1 s transition while the maintainer's change
  at once; with two looks of different stream themes the old code cut the new slide
  in and hid the fault, so the regression test gives both looks the same theme.
- **2026-11-12/13** (0.137, 0.138): Clear to Logo; "self clearing when ANY other layer
  is turned back on", then audio excepted. The maintainer has since confirmed the
  logo being on the media layer.
- **2026-11-14, 2026-11-20**: Clear All stops the timelines but a clear-everything
  action does not (so an action on a timeline cannot stop the timeline it is on);
  `MediaSeek`, so a video keeps to a timeline whose playhead is moved without being
  reopened, which showed as a gap.
- **Constants**: look file write 300 ms after; safe write about 8 ms; paint-first
  limit 250 ms; gate limit 1.5 s; look-ahead 120 ms; macro depth 8; stage flash 8
  beats of 250 ms; advance timers precise to the millisecond ("a timer of a few
  seconds that Qt was left to round would be a twentieth out").

## 5. What is Qt's or Linux's and does not carry over

Nothing here is Linux's. Qt's, with the job each did:

- `QVariantMap`/`QVariantList` everywhere: untyped maps so that C++ and QML share one
  shape. A port should use typed values, reading only the keys the rules read
  (listed in the test helpers of `tst_showstate.cpp`).
- `QML_SINGLETON` objects with properties and signals (`Show`, `Looks`, `ClearGroups`,
  `Masks`): one observable owner each.
- Bindings: a scene's switches follow `Looks.live` because a binding read it. A port
  must push the live look's line to each scene explicitly, and do it before the
  slide that came with it (R3).
- `Qt.callLater`: "at the end of this turn of the event loop". R70 and
  `redressLater` depend on it. Native: the next main-queue turn.
- `QTimer` single shot, `Qt::PreciseTimer`.
- `QSaveFile`: write beside, flush to disk, rename over.
- `Loader`: a layer made only when first needed.
- `FrameFade`/`FrameClock`: a value stepped by the screen's own frames (Part 06).
- `layer.enabled` and an off-screen translate for the video delay (Part 09).

## 6. Building it again: Apple

- **The core** (known): a Swift package with Foundation only. `struct ShowState:
  Equatable` with `mutating` methods returning `[Effect]`; `enum Effect` with
  associated values; `struct Cue`; a `WorkspaceNames` value with a closure for the
  playlist look-up. Value semantics give R2's "copy, change, compare" for free. Keep
  the method names and the Note texts: the log is read by people and by AI models,
  and the tests look for parts of them.
- **The owner**: `@MainActor @Observable final class Show`. Its `change(_:)` must set
  the new state (so observers can read it) before it carries out effects, and must
  apply R3. Timers: `DispatchSource.makeTimerSource(flags: .strict, queue: .main)`
  with zero leeway for the advance and message timers (to check: that `.strict` is
  honoured on iPadOS in the foreground). "End of the turn": `DispatchQueue.main.async`.
- **Looks, clear groups, masks**: SwiftProtobuf messages keep unknown fields (known),
  and assigning one message to another copies it whole. Do the 300 ms later write
  off the main actor. Atomic replacement: write a temporary file in the directory
  `FileManager.url(for: .itemReplacementDirectory, in: .userDomainMask,
  appropriateFor: target, create: true)` gives, then `replaceItemAt` (to check inside
  a security-scoped folder). On the Mac a theme URL can be written exactly as the
  Linux app writes it, that being the Mac form.
- **The sandbox** (App Store): the workspace folder is reached through a
  security-scoped bookmark, so every one of these writes happens inside
  `startAccessingSecurityScopedResource`. The logo is a file outside the workspace:
  keep a bookmark for it, or copy it into the app's container when chosen.
- **The scene**: make R70 to R75 a plain, testable model in the core (a `LookGate`
  value with `arrives`, `landed`, `keep`, driven by a frame tick) rather than view
  code; here it is tested only by a scripted test. Each layer needs: an opacity, a
  two-content transition, "drop the old content unseen", a "change made" callback,
  and for the media layer "has a picture yet". Whether layers are `CALayer`s or
  textures in one Metal pass is Parts 06 and 09's choice; either way fades are
  stepped by the display (`CADisplayLink` / `CAMetalDisplayLink`), never by `Timer`.
- **Keys**: ProPresenter's F1 to F6 and F12 (`NSEvent` key codes; on a Mac keyboard
  they need Fn unless the user has set function keys as standard, as with
  ProPresenter itself).

**On the iPad.** Keep all of sections 1.1 to 1.11 and the looks as read and obeyed:
the live look per screen, a look made live from a menu and by actions, clear groups
as buttons, Clear to Logo, the announcements, going on by itself, masks drawn. Leave
out, in the first form, the Looks window, the clear groups window, the mask editor
and the Go To Next panel (editing is Quick Edit of words only). The one external
screen and each NDI screen are audience screens with their own scene and their own
line of the look. The clears are touch buttons; with a hardware keyboard,
`UIKeyCommand` has inputs for F1 to F12 (to check). The advance timers stop when the
app is suspended: say so in the app's own words, and keep the screen awake
(`isIdleTimerDisabled`). A workspace in iCloud Drive needs coordinated writes
(`NSFileCoordinator`) for the look file.

## 7. Building it again: Windows

- **The core** (known): a .NET class library with no WinUI reference. `ShowState` as
  a class with a cheap `Snapshot()` of the compared fields, or immutable records with
  `ImmutableList`; `abstract record Effect` with a sealed record per kind, carried
  out by a `switch`. xUnit for the tests.
- **The owner**: a `Show` on the UI thread raising `PropertyChanged` per group (R2),
  state first, effects after, looks first.
- **Timers** (to check): `DispatcherQueueTimer` goes by the system tick (about 15 ms).
  For the advance timers use a `System.Threading.Timer` or `Task.Delay` and
  `DispatcherQueue.TryEnqueue`, measured against a `Stopwatch`, or a high-resolution
  waitable timer. "End of the turn": `DispatcherQueue.TryEnqueue` at normal priority.
- **Files**: `Google.Protobuf` keeps unknown fields (known) and `Clone()` copies a
  message whole. Atomic write: a temporary file beside the target, `Flush(true)`,
  then `File.Replace` (or `File.Move` with overwrite when there is no target yet).
  A theme URL on Windows: read with `themePlace` unchanged (to check: whether
  ProPresenter for Windows writes back-slashes or another `root` in `local`; write
  what a file of its own making there has).
- **The scene**: the same plain gate model as on Apple, stepped by the render loop of
  the output's swap chain; each layer a texture drawn with an opacity, in the order
  of R5. Do not use XAML storyboards or composition animations for the look fades of
  an output that also plays video unless measured: the Linux lesson is that fades
  stepped by anything but the screen's own frames stole the video's turn.
- **Keys**: F1 to F6 and F12 as accelerators of the operator window. F1 is the
  system's Help by convention; ProPresenter uses it for Clear All and so does this.

## 8. Tests that hold it

**`tests/unit/tst_showstate.cpp`: 127 cases, 768 assertions.** It IS the
specification of sections 1.1 to 1.11. Its helpers define the shapes: `video`,
`picture`, `mediaRow`, `tune`, `soundEffect`, `slide`, the action makers, `Presentation`
(with `cue(i)`), `workspace()` (two prop collections, one single; macros Tidy, Blank,
Outer, Loop; two stage layouts and screens; two looks; three clear groups; two
messages), `withLogo()`, `withPlaylists()`; and `outside(effects)`, which joins the
kinds of the non-Note effects into a string such as "nomedia slide". Groups:

| Group (cases) | Asserts |
| --- | --- |
| a slide goes live (2) | place, flags, the Note; an index out of range does nothing |
| the media a slide brings (8) | R11 step 8, every branch of R12, Alt, missing media |
| a slide's actions (6) | slide then actions; a slide that clears itself stays the slide the show is at; clear-everything; not-done and unknown kinds |
| stepping (3) | R20 from live, from cleared, from another presentation; R21 |
| clearing (2) | idempotence; everything |
| the announcements layer (9) | R40 to R42, clears, a clear action naming them, stepping, follow |
| disabled slides (3) | R20 with disabled, R22, the announcements |
| going on by itself (10) | R43 to R46, the zero-seconds guard, both places apart, follow |
| Clear to Logo (7) | R35, R36, the action |
| clear groups (5) | R33, by id and name, a slide clearing itself through a group |
| media from the media bin (3) | R30, settings that make it other media |
| props (5), macros (1) | R48 for props; a macro run by hand |
| under the heading "the copyright display" (10) | the copyright line (R11 step 4); a marker's actions; where each layer's markers are kept, markers and a background's volume changed live; communication actions handed out in order; a slide cleared by a macro run by hand is not marked and by a macro of its own cue is (R15); a macro runs a macro, found by name failing its id; macros that run each other are stopped at eight |
| messages (7), the stage message (1) | R48 for messages: order, times started and stopped, clears, an action's words for the tokens |
| the stage (6) | R49 |
| looks (2) | R52, R3 |
| a presentation that changes under the show (4) | R47 |
| the audio layer, playlists of either bin (25) | R31, R32, audio clears |
| the video input layer (3), the timeline (5) | input stays under slides; NoTimeline; `runTimelineAction`, MediaSeek, `stopMusicOf` |

- `tst_lookfile.cpp` (19 cases): no file means no looks; ProPresenter's looks read
  per screen; the live look knows its origin; make live copies; live and saved change
  apart; save live; a live look made when needed; copy of another or of the live
  look; `themePlace`; each layer's switch; mask given and taken; an unchanged theme
  left named as it was; a line made for a screen that had none; rename, remove.
- `tst_clearfile.cpp` (19 cases): the standard group with no file and nothing
  written; written as ProPresenter's own; layers out and back byte for byte and in
  ProPresenter's order; no-op writes nothing; new group; first change writes the
  group with the change; rename, move, remove; picture, tint, hidden; Stop Timeline.
- `tst_maskfile.cpp` (8 cases): read in order; a bad file left alone; a new mask;
  free names; rename touching nothing else; removal takes it from every look.

Scripted tests (`tests/ui/t/`), each looking at what is drawn:

- `looks` (77 checks): looks read; each screen's scene has the live look's layers;
  slides dressed per screen with the presentation untouched and nothing written;
  made live from the toolbar, an action, a macro, the window; the live look changed
  and saved; the preview following the look.
- `lookreveal` (25): samples a stream window every 25 ms through a look change and
  shows the old slide is never drawn there, by a fade and by a cut (fails 5 checks
  without R3 and R70).
- `cleargroups` (54): buttons, red while there is something to clear, F1, the window,
  byte-for-byte undo, a group dragged onto a slide.
- `masks` (40), `announce` (49), `advance` (52, with real time passing): as their
  feature pages say.
- `smoke`: F1, F2, F3, Next after a clear, among much else.

Benchmark lines that pass through this part: every "show ...: work in the click
itself" and "to the output showing a slide".

**Port first**: `tst_showstate` whole, then the three file tests against files made
with the platform's protobuf library, then a unit test of the gate model (new: it has
none here), then one drawn test equal to `lookreveal`.

**Shared vectors.** The state machine's inputs and outputs are all plain data, so one
set of cases can serve three apps: a JSON file per group, each case a workspace, a
list of steps (`{call, args}`), and after each step the expected `outside` string,
the expected substrings of Notes and Problems, and the state's fields. A small driver
linking only `showstate.cpp` and `ccli.cpp` can run a scenario file and print the
effects and the state as JSON, which makes the Linux app the oracle; each port then
runs the same files. Until that exists, keep each translated case under its C++ name
so the three suites can be compared by name. The effect names to use are those of
`outside()`.

## 9. Open questions and guesses

Only the maintainer or a real ProPresenter can settle these.

1. The two props switches of a look's line (`props_enabled`, `props_layer_enabled`):
   which ProPresenter goes by, and what the other is for. This app goes by the second.
2. Whether making a look live overwrites a hand-changed live look that came from the
   same look (R51).
3. ProPresenter's own rule for a slide that changes the look (takes the look's
   length) is documented and not built; whether it does more is unseen (R70).
4. Whether ProPresenter's Clear All group has the same id in every workspace (R60); a
   workspace first written here could be given a second Clear All by ProPresenter.
5. F1 as "the first group of the list"; what a new group is given; whether the
   standard group can be renamed, moved and removed there (R62).
6. Whether "audio" in a clear group stops sound effects; whether plain clear
   everything stops the timelines; whether Clear to Logo clears the audio (R33 to
   R35). No clear-to-logo button in the clear columns: not asked for.
7. Previous after a clear (R20); a click on the live slide running its next build
   (R21).
8. Announcements: file or playlist row winning where they disagree on Destination;
   Destination changed while live; no theme on announcement slides; no key for their
   clear (F6 for the messages is also a guess).
9. A Go To Next of 0 seconds going on at once; a timer set while its slide is live
   starting nothing (the literal reading of the maintainer's words).
10. Masks: everything but the file's shape (R63); no mask size setting.
11. That the copyright line is the slide layer's and comes and goes at once (R74).
12. Playlist actions, Next Cue and audio "next": the guesses of R31 and R32.
13. What a blur or invert fill on a layer above the slides takes as "behind it":
    here the slides and what is under them, not the layers between (a guess noted in
    `OutputScene.qml`).
14. On Windows: how ProPresenter writes a theme's URL in a look.
