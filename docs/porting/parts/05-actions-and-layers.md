# Part 05: Actions, macros, props, messages, timers, the calendar, copyright and colour triggers

Everything that happens "beside" a slide. A slide's cue, a macro, a playback marker, a
timeline cue and a calendar event all carry ProPresenter *actions* (start a timer, clear a
layer, put a prop on, show a message, run a macro...). The operator sees them as small icons
on a slide's thumbnail and as six tabs of show controls under the transport (timers, props,
stage, macros, audio, messages); the audience sees their results: a prop laid over the
slides, a message over the props, a countdown in a text box that changes colour as it runs
out, a copyright line over a song's first slide. This part is the files those things live
in, the rules for running them, and how text that changes every second is drawn cheaply.
What is live (which props are on, which messages are shown, the stage message, the
copyright line) is state of the show: Part 04 owns `show::State`; this part says what the
actions ask of it and hands over at `State::runAction`.

Tags: [Pro] ProPresenter's own behaviour or format, [Own] this app's design, [GUESS] a
guess (whose, and whether the maintainer has confirmed it).

## 1. What it does: the rules

### 1.1 Actions: what they are, and which are carried out

- **A-R1 [Pro, seen in files]** A cue is `rv.data.Cue` with `repeated Action actions`.
  Showing the slide is itself an action (`has_slide`), and so is the slide's media
  (`has_media` with a video or image element). Every *other* action is "listed": shown as
  an icon on the thumbnail and run. `actions::listed()`:
  `!action.has_slide() && !(action.has_media() && (element.has_video() || element.has_image()))`.
  A media action whose element is audio IS listed (it is the "audio" kind).
- **A-R2 [Own]** An action with `isenabled == false` is neither shown nor run, and is kept
  in the file (`prodocument.cpp` slidesForCue, `macros.cpp` describe). A new action made
  here gets a fresh uuid and `isenabled = true`; an existing one that is changed keeps its
  uuid and its `isenabled` (changed 2026-11-11: it used to be forced true on every change).
- **A-R3 [Own]** One place turns a protobuf Action into the plain map the UI and the show
  work with, and back: `actions::describe` / `actions::build` (`src/actions.cpp`). The map
  always has `id`, `kind`, `title` (a sentence for the log: `Run the macro "Opening"`),
  `label` (the bare name for a menu row; where one name can be done several ways the way
  follows it: `Countdown (Start)`, `Logo (Clear)`), `done` (whether this app runs it) and
  optionally `picture` (which ProPresenter icon stands for it). The order of the tests in
  `describe` matters, because several kinds overlap in the proto; keep it:
  timer, clear, stage, prop, capture, audience look, macro, audio, clear group,
  communication, message, video input, playlist (media bin or audio bin), visual media,
  else "other".
- **A-R4 [Own]** Kinds that are run, with what `State::runAction` does for each (Part 04
  has the layer rules it calls):

  | kind | proto | what running it does |
  |---|---|---|
  | `timer` | `Action.timer` (type 3) | effect `Timer` -> `Timers.act(action)` (T-R9) |
  | `clear` | `Action.clear` (type 5) | by `target_layer`: 0 all (slide, media, video input, announcements, props, messages, music, sounds, one by one, NOT the timelines); 1 audio (music + sound effects); 2 media; 3 video input; 4 props; 5 slide; 6 Clear to Logo; 7 messages; 8 sound effects only. `content_destination == ANNOUNCEMENTS` (with layer ALL) clears the announcements and is tested first |
  | `clearGroup` | `Action.clear_group` (24) | finds the group by id, else by name; clears its layers |
  | `stage` | `Action.stage` (1) | sets a layout per stage screen (S-rules in Part 10) |
  | `prop` | `Action.prop` (6) | `trigger` puts the prop on, `clear` takes it off; no-op if already so |
  | `look` | `Action.audience_look` (18) | makes that look live (effect `Look`, carried out before the slide: A-R7) |
  | `macro` | `Action.macro` (23) | runs the macro's actions, depth + 1 (M-R5) |
  | `audio` | `Action.media` with an audio element | plays it as a row of the audio bin, from no playlist (nothing follows it) |
  | `media` | `Action.media` with video/image, in a macro, marker or timeline only | shown on the media layer as a click on a bin row; a missing file is a Problem, not shown |
  | `mediaPlaylist`, `audioPlaylist` | `Action.playlist_item` (21, 20) | plays the playlist from its first row here (Part 07/08: `playlistactions.h`) |
  | `message` | `Action.message` (8) | shows the message with the action's own token words (G-R9) |
  | `videoInput` | see `videoinputfile.h` | puts input N on the video input layer |
  | `communication` | `Action.communication` (4) | effect `Communicate` -> devices (Part 17) |
  | `capture` | `Action.capture` (25) | effect `Capture` -> start/stop capture (Part 11) |
  | `other` | anything else | logged "not done here", drawn as a fainter three-dot icon, written back untouched |

- **A-R5 [Own; order confirmed by the maintainer's use]** Going live: the slide is shown
  first (with its media), THEN its listed actions run in the cue's order
  (`State::goLive`: effects for the slide, then `runActions(actions, 0, ...)`). So an
  action that clears the slide clears this very slide: that is how a cue that shows
  nothing of its own is made. The show is then still "at" that slide (`clearedByCue`): it
  is marked live and Next goes on from it. Going back to a slide runs its actions again.
- **A-R6 [Own]** Finding what an action names is always "by id, failing that by name"
  (timer, prop, macro, look, clear group, message, playlist), because the name is what
  still means something in another workspace. A target that is not found does nothing;
  the log says so ("there is no such prop here"); nothing is shown to the audience or
  reported as an error. Exception: a missing media or audio file is a `Problem`.
- **A-R7 [Own, 2026-11-11]** The effects of one change are carried out with any `Look`
  effect first, the rest in order (`show::looksFirst`). Reason in section 4.
- **A-R8 [Own]** Running any action writes nothing to disk. (A timer action's set-up is
  held in memory: T-R10.)
- **A-R9 [Own]** Making and changing actions: Add Action / Edit Action / Remove Action in
  a slide's menu and a macro's menu; a right click on an action's icon; drags from the show
  controls onto a slide or a macro (a timer or the stage screen open their panel; a prop
  asks Trigger or Clear; a macro, a piece of audio, a clear button, a playlist, a video
  input need nothing more; a message with text tokens opens a panel with a box per token).
  With several slides selected, an added action goes to each of them and the file is
  written once. "Edit" for clear, clear group, look, macro, prop, video input and stage is a
  submenu of the others of its kind with the current one ticked; picking another changes
  the same action in place (same uuid, everything else in it kept). [Pro has Edit Action in
  the same place; what its entries open was not looked at: the lists are what the
  maintainer asked for.]
- **A-R10 [Pro, seen in a presentation]** Forms written by `build`: a stage action is
  named `"Stage"` (no other kind is given a name) and names every stage screen, a screen
  left alone having an empty `layout`; a clear-group action is the group's id and name in
  `identification`; a prop or macro action carries `parent_collection` id and name when
  known; "clear the announcements" is `target_layer = ALL` +
  `content_destination = ANNOUNCEMENTS`, and changing it back to a layer sets
  `CONTENT_DESTINATION_GLOBAL`; a prop action that is not Clear gets an empty `trigger`
  (an existing `trigger` is kept, with its auto-clear fields).
- **A-R11 [Own]** An `audio` or `media` action is made as a COPY of the action of a bin
  row (`PlaylistFile::audioAction` / `mediaAction`, argument `item` = the row's id), with
  a uuid of its own, so that everything ProPresenter keeps with a piece of media goes with
  it. [GUESS, told, unconfirmed: no ProPresenter macro with media in it has been seen.]

### 1.2 Macros

- **M-R1 [Pro, seen]** `Configuration/Macros` is one `MacrosDocument`: `macros` (uuid,
  name, color, actions, `trigger_on_startup`, `image_type`, `image_data`) and
  `macro_collections` (uuid, name, `items` each a `macro_id`). One level of collections.
- **M-R2 [Own]** A macro no collection lists is shown in a collection of its own with an
  empty id, named "Macros", placed first; on the next write every stray is put into the
  first collection, or into a new one named `Default Collection` (ProPresenter's name for
  its first).
- **M-R3 [Own]** New macro: name `Macro`, then `Macro 2`...; an empty `color` message; no
  actions. Duplicate: same content, new uuid, new uuids for each action, free name, listed
  directly after the original. New collection: `New Collection`, `New Collection 2`...
  Removing a collection removes its macros. Move = unlist everywhere, append to the target.
- **M-R4 [Own]** Colour: `has_color && alpha > 0` is a colour, else none (drawn royal blue
  `#4169e1`). Picture: `image_type` 1..9 -> digits "1".."9", 10 -> "0", 36..61 -> "A".."Z";
  every other type, and a custom image, is drawn as the M in brackets and kept in the file.
- **M-R5 [Own]** Running: all enabled actions in order. A macro may run a macro; depth
  starts at 1 by hand (0 inside a cue) and at depth >= 8 the inner macro is not run and a
  Problem is logged ("macros that run each other have gone round eight times").
- **M-R6 [Own]** `trigger_on_startup` is kept and NOT acted on. (Not looked at in
  ProPresenter.)
- **M-R7 [Own]** Media or audio of a bin dropped on a macro adds the action; dropped on the
  bare list (or the strip shown along the bottom while dragging) makes a macro named after
  the file without its ending, whose one action shows or plays it. Hovering the drag over
  the macros tab for 550 ms brings the tab forward (`ShowControl.qml`).

### 1.3 Props

- **P-R1 [Pro, seen]** `Configuration/Props` is a `PropDocument`: `cues` (each a
  `rv.data.Cue` whose action of type `ACTION_TYPE_PROP_SLIDE` has
  `slide.prop.base_slide`), `prop_collections` (uuid, name, `items` each a
  `prop_cue_uuid`, `single_prop_enabled`) and a document `transition`. A cue without such
  a slide action is not a prop and is not shown.
- **P-R2 [Own]** Strays as for macros (collection named "Props" with no id until written;
  then `Default Collection`).
- **P-R3 [Pro, seen]** A new prop is written as: cue uuid, name `Prop`/`Prop 2`,
  `completion_action_type = LAST`, an empty `hot_key`, `isenabled`, one action (uuid,
  enabled, type PROP_SLIDE) whose base slide is 1920 x 1080 with a uuid and no elements.
- **P-R4 [Own]** Which props are on is show state, in no file: an ordered list of ids, the
  last turned on in front. Toggling on: if its collection is `single`, every other prop of
  THAT collection is taken off first; props of different collections never interfere.
  Turning a prop on takes the logo off (Clear to Logo's rule, Part 04). A prop removed from
  the file is no longer on. A prop edited while on shows as edited once the editor closes.
- **P-R5 [Own]** A prop comes and goes with a dissolve of `document.transition.duration`
  seconds, or 0.5 s if the file has no transition. A prop turned off is still drawn until
  its fade reaches 0, then let go. While the look keeps the props layer from a screen the
  fade is instant there (so that when the look gives the layer back, none is half way out).
- **P-R6 [Own]** Cleared by F4, the props clear button, Clear All, a clear group holding
  props, a clear action. Clearing the slide leaves props.
- **P-R7 [Own]** `PropTrigger.auto_clear_enabled / auto_clear_duration` are kept and not
  acted on; the HTTP API reports them as false / 0.
- **P-R8 [Own]** Editing a prop's look happens in the slide editor on the same file
  (Part 13, editor kind "props").

### 1.4 Messages and the stage message

- **G-R1 [Pro, from the proto, one published file of a Mac's v18, and since 2026-10-20 the
  maintainer's own]** `Configuration/Messages` is a `MessageDocument` of `Message`:
  `uuid`, `title`, `message_text`, `tokens`, `token_values`, `template`
  (`TemplateIdentification`: theme `name`, `slide_uuid`, `slide_name`, `slide_index`),
  `clear_type` (0 manual, 1 after time, 2 after timers), `time_to_remove`,
  `visible_on_network`. A token stands in the text as `${<token uuid>}`. A token is
  `text {name}`, `timer {name, timer_uuid}` or `clock {}`. What a token was last given is
  a separate `TokenValue` found by `token_id`, carrying `token_name` and one of
  `text {value}`, `timer {configuration, format}`, `clock {format}`.
- **G-R2 [Pro]** A just-made message is a uuid and a title and nothing else. An empty or
  missing file means no messages (ProPresenter leaves an empty file in a workspace that
  never had one). Token ids are made as an upper-case UUID without braces.
- **G-R3 [Own]** Splitting text into pieces: regex `\$\{([^{}]*)\}`; a match whose id is
  one of the message's tokens is a token piece, any other match stays words; adjacent
  words are merged (`messagefile::pieces`).
- **G-R4 [Own]** `setText(text, tokens)`: a token the message already has (by id) is left
  exactly as it is with its value; one it has not, that stands in the text, is made; one it
  has that is not in the list or not in the text is removed with its values. A change that
  changes nothing writes nothing (the unit test checks the file is not rewritten).
- **G-R5 [GUESS, unconfirmed]** What a new token is first given: a clock: date style 0,
  time style 1 (short), `military_time_enabled` false; a timer: format hour 0, minute 1,
  second 2, millisecond 0 ("5:03"), and no `configuration`.
- **G-R6 [Own]** `setValue` only for text tokens; giving empty words to a token that never
  had a value writes nothing. `setClear(1, s)` clamps s to >= 1; with 0 the stored
  `time_to_remove` is kept for next time. `setTheme` writes a fresh
  `TemplateIdentification`. The offered times are 5, 10, 15, 20, 30, 45, 60 s. The offered
  text tokens are `Name`, `Room`, `Message` [the maintainer's list, 2026-10-13]; a name
  typed and Enter makes another; asking again for a token of a name the message already
  has re-uses that token, so one typing fills every place [GUESS, accepted "great"].
- **G-R7 [Own]** Messages shown is show state: an ordered id list, last in front, on a
  layer above the props. Showing one that is shown brings it to the front and restarts
  its time. `clear_type == 1` hides it after `time_to_remove` seconds (one single-shot
  timer per message); type 2 ("after timers") is treated as manual [GUESS/not done].
  Showing a message takes the logo off. A message removed from the file is no longer shown.
  Cleared by F6, the fifth clear button, Clear All, a clear group or a clear action.
- **G-R8 [GUESS, accepted by the maintainer 2026-10-13 "those guesses were great"]** What
  is on the screens is the message as it was WHEN SHOWN (text, tokens, theme): typing while
  it is shown does not change the screens, and the button then reads Show (again).
- **G-R9 [Pro form seen; behaviour GUESS]** A message action
  (`Action.message { message_identificaton, content: repeated TokenValue }`) shows the
  message with the action's text values, by token id, in place of the message's own; a
  text token it does not name shows what it was last given on the tab; timers and the
  clock show as the message says. The message's own stored values are untouched.
  `setActionValues` changes only text values and keeps every other entry of `content`.
  (Note the proto's spelling: `message_identificaton`.)
- **G-R10 [GUESS, accepted]** Drawing: a message is the slide of its theme (theme found by
  NAME, the first of that name; its slide by id, else by name, else by index, else the
  first) with the message's words put in the slide's first text box that has words, or, if
  none has, its first element; the box's own first-run format and first-paragraph
  alignment are kept; the rest of the theme slide is drawn too. No theme, or a theme this
  workspace lacks: the app's own slide, 1920 x 1080, one box at (0, 840) 1920 x 180, fill
  rgba(0,0,0,200), white bold 64 pt centred, text scale "scale font down".
- **G-R11 [Own]** The words shown are worked out once for all screens: pieces in order,
  a text token -> its value, a clock token -> `Clocks.clockText(date, time, 24h, "${clock}")`,
  a timer token -> `Timers.linkedText(timerId, name, h, m, s, hundredths, underMinute, "${timer}")`.
  The timer is shown as it stands; the token's stored timer configuration is kept and not
  applied, the timer is not started.
- **G-R12 [Own, the maintainer's spec 2026-10-13]** The stage message: a line of text
  typed in the stage tab; Enter or Show makes every text box linked to the stage message
  (`DataLink.stage_message`, anywhere, mostly on stage layouts) show it; empty text hides.
  A box with `should_flash` has its fill replaced by `flash_color` (default `#ff2d21` when
  the file gives none) on at once, then toggled every 250 ms, 8 toggles, ending off: about
  two seconds. Shown again, it flashes again. The text typed is kept in the app's settings
  (`stageMessage`), not in a ProPresenter file. The log records only its length.
  [Pro, seen in its own stage layouts: such a box with a visibility rule "has text" and
  sometimes `hidden: true`; the app shows a hidden stage-message box while a message is
  shown. GUESS accepted.]
- **G-R13 [Own]** `visible_on_network` is kept and nothing is done with it.

### 1.5 Timers

- **T-R1 [Pro, seen]** `Configuration/Timers` is a `TimersDocument`: `timers` each
  `uuid`, `name`, `configuration` (oneof `countdown {duration}`,
  `countdown_to_time {time_of_day, period AM|PM|24}`, `elapsed_time {start_time, end_time,
  has_end_time}`, plus `allows_overrun`). Seconds, doubles.
- **T-R2 [Own]** A workspace with no Timers file is shown as having one countdown: id
  `8E5C1B4A-6D2F-4B0E-9A37-1C5F0D2E7A64` (fixed, so a link made before the file exists
  still holds), name `Countdown`, 300 s. The file is written with the first change by hand.
- **T-R3 [Own]** Run state is in memory only: `running`, `fresh` (not started since
  reset), `base` (seconds when last started/stopped), a monotonic stopwatch. Where it
  stands (`Timers::seconds`): countdown `fresh ? duration : base - ran`; elapsed
  `fresh ? start_time : base + ran`; countdown-to-time: `until(timeOfDay, now)` unless it
  has been stopped (then `base`). Without overrun: a countdown is clamped at >= 0, an
  elapsed time with an end at <= end.
- **T-R4 [Own; the six-hour window is the app's choice]** Time of day:
  `period == PM && t < 12h -> t + 12h`; `period == AM && t >= 12h -> t - 12h`. Then
  ```
  left = timeOfDay - now            // both seconds since local midnight
  if (left <= -6h) left += 24h      // went by long ago: the next one
  else if (left > 18h) left -= 24h  // went by less than six hours ago, across midnight
  ```
  So a time less than six hours past counts as past (0, or negative with overrun), anything
  else is ahead. A countdown-to-time that is fresh runs of itself (started on load and on
  reset); Stop holds it; it cannot be incremented.
- **T-R5 [Own]** Start: no-op if running; a finished timer restarts from its start. Stop:
  freezes at the current value. Reset: forget the run (fresh). Renaming does not reset;
  any other change of set-up does. A timer stops itself when finished (countdown <= 0;
  elapsed >= end when it has one) unless `allows_overrun`.
- **T-R6 [Pro: the four styles are the file's enum and ProPresenter's menu; rounding rule
  Own]** How a time is written, `Timers::written(seconds, countsDown, format)`. Styles per
  part (hours, minutes, seconds, hundredths): 0 None (hidden), 1 Short (number as is),
  2 Long (two digits), 3 RemoveShort, 4 RemoveLong (as 1/2 but left out while the part is
  0 and nothing larger has been written, unless it is the smallest of the three shown
  parts). The file calls the fourth part `millisecond`; what is shown is hundredths.
  ```
  digits = hundredths None ? 0 : (Short or RemoveShort) ? 1 : 2
  if (underMinuteOnly && |seconds| >= 60) digits = 0
  unit (in hundredths) = digits==2 ? 1 : digits==1 ? 10 : seconds shown ? 100
                       : minutes shown ? 6000 : hours shown ? 360000 : 0   // 0 -> ""
  whole = countsDown ? ceil(seconds*100/unit - 1e-6) : floor(seconds*100/unit + 1e-6)
  h = |whole| * unit;  rest = h / 100
  for each shown part (3600, 60, 1): value = rest / size; rest %= size   // hidden parts carry down
  join with ":" ; fraction = h % 100
  append "." + (two digits, or fraction/10 for one) unless digits==0,
         or the style is a Remove one and fraction == 0
  prefix "-" if whole < 0
  ```
  So a countdown starts on its full length and reaches zero exactly as it ends; seconds
  alone count past sixty. A link's pattern has `${timer}` replaced; a pattern without it
  shows the time alone.
- **T-R7 [Own]** The timers tab writes each row as hours Short, minutes Long, seconds Long
  ("0:05:00", "-0:00:02"); red `#ff6b6b` below zero. Lengths typed are read from the right
  (`90` = `1:30` = `0:01:30`; `.`, `,`, `;` count as `:`); a time of day is hours first on
  the 24-hour clock (`TimeField.qml`). A length typed and then Start pressed without Enter
  is the length that starts.
- **T-R8 [Pro]** A text box linked to a timer (`DataLink.timer_text {timer_uuid,
  timer_name, timer_format, timer_format_string, color_triggers}`) shows the time in the
  box's own style. A link that finds no timer shows the time at nothing (0, counting
  down); it is not an error. An element visibility rule can ask of a timer (criterion 0 has
  time left, 1 has run out, 2 running, 3 not running; `Timers::meets`): a missing timer is
  "not running" and nothing else; "run out" is true whether or not overrun is allowed.
- **T-R9 [Pro enum]** A timer action: `action_type` 0 Start, 1 Stop, 2 Reset,
  3 Reset and start, 4 Stop and reset (run as Reset), 5 Increment (`increment_amount`
  seconds added to where it stands; ignored for a countdown-to-time). If the action has
  `timer_configuration` and it differs from the timer's, the timer is first set up so
  (and reset).
- **T-R10 [Own]** A set-up made by a slide's action is NOT written; it is held by timer id
  and merged into the file at the next write made by hand (`readAsSetUp`). An action that
  builds a set-up clears the other kinds' settings; `countdownTo` is written with
  `period = 24`, time clamped to 0..86399.
- **T-R11 [Own]** New timer: `Timer`, `Timer 2`..., a 300 s countdown. Changing kind gives
  usable defaults: countdown 300 s; to-time 10:00 (36000, period 24); elapsed from 0, no
  end.
- **T-R12 [Own]** `held` (self-test, benchmark): nothing runs and a countdown-to-time
  stands at 0, so pictures are the same at any hour. `Clocks.held` fixes the clock at
  2000-01-01 12:00:00.

### 1.6 The clock, the video countdown

- **K-R1 [Pro]** `DataLink.clock_text {clock_format_string, format {date_type,
  time_format, military_time_enabled}}`. The two styles are Apple's date-formatter style
  numbers: 0 none, 1 short, 2 medium, 3 long, 4 full. One ProPresenter file had three such
  links, all: no date, short time, 24 h, pattern `${clock}`.
- **K-R2 [Own imitation of Apple's formatter]** In en_US: dates `11/23/37`,
  `Nov 23, 1937`, `November 23, 1937`, `Tuesday, November 23, 1937`; times `3:30 PM`,
  `3:30:32 PM`, long adds the zone abbreviation, full the zone's long name; 24 h:
  `15:30`, `15:30:32` (two-digit hour) and no AM/PM. Written in the system locale's words
  and order. A style outside 0..4 writes nothing.
- **K-R3 [GUESS, unconfirmed]** Between a date and a time: `", "` after a short date,
  `" at "` after any other. A pattern without `${clock}` shows the clock alone.
- **K-R4 [Pro link; behaviour GUESS]** `DataLink.video_countdown` shows how long the
  video on the media layer has left, written as a timer (same four parts, same triggers).
  A trimmed video ends at its out point. With no video: the time at nothing. A looping
  video counts down each time round unless `ignore_looping_videos`, when it shows nothing
  left.

### 1.7 Colour triggers

- **C-R1 [Pro, file and help]** `repeated ColorTrigger {double time; Color color}` on
  `TimerText`, `VideoCountdown` (and `AudioCountdown`, kept, not shown). ProPresenter's
  own stage layouts carry one: time 0, red (1, 0.176, 0.129).
- **C-R2 [Pro for counting down (its help); GUESS for counting up, seconds as unit, and
  "exactly at" counts]** `colortriggers::inForce(times, value, countsDown)`:
  ```
  countsDown: among triggers with value <= time + 1e-6, the one with the SMALLEST time
  counts up:  among triggers with value + 1e-6 >= time, the one with the LARGEST time
  ties: the first in the list; none qualifies: -1 (the box's own colour)
  ```
  The list's order never decides. The last colour stays through an overrun.
- **C-R3 [Own]** A trigger's time is shown as `m:ss.hh`, with hours when there are any
  (`1:01:00.00`), rounded to hundredths, never negative; read back from `1:00.00`, `1:00`,
  `0:30.5`, `:30`, `1:01:00`, `90`, `.5`; anything else is rejected (-1).
- **C-R4 [Own]** Editor: + adds the first at 0:00 red, each later one 30 s above the
  latest in yellow; rows can be dragged to reorder (ProPresenter cannot); Save as Default /
  Recall Default keep one list in the app's own settings (`colorTriggerDefault`), the same
  in every workspace. An unchanged trigger keeps its own message in the file.

### 1.8 The calendar

- **L-R1 [Pro, one file of ProPresenter 21 made by the maintainer for this]**
  `Configuration/Calendar` is `rv.data.Calendar { events, active }` (`active` = "Calendar
  Enabled"). NOT the Workspace file's calendar field, which is left alone. Event: `uuid`,
  `name`, `description`, `date` (Timestamp, seconds since 1970 UTC), `recurrence_days`
  (Sunday 1 .. Saturday 7; weekly at `date`'s time of day; empty = once),
  `recurrence_limit_date` ("ends on"), `recurrence_excluded_dates`, `action`, `actions`.
- **L-R2 [Pro, seen]** The action is written twice. `action.type` 101 = playlist
  (`playlist_uuid`, optional `playlist_item_uuid`), 102 = macro (`identification` with
  parent collection). And `actions` holds the same as an ordinary `rv.data.Action` whose
  OWN `uuid` is the playlist's or macro's id and whose `name` is its name: type
  `LIBRARY_PLAYLIST` (26) with `playlist_item {playlist_uuid, item_uuid}`, or `MACRO` (23).
  Both are written; a new ordinary action is put first in `actions`; other entries kept.
- **L-R3 [GUESS, told]** None = no `action` and its mirror removed. An event whose action
  is neither but has a Capture action among `actions` is "capture" (shown, run, cannot be
  made here). Anything else is "other": kept, shown as what it is.
- **L-R4 [GUESS, told]** Occurrences (`calendarfile::occurrences`): once: `start` itself.
  Repeating: day by day on the local clock from the later of the first day and the day of
  `after`, at the same wall-clock time of day (7 pm stays 7 pm through summer time), on the
  chosen weekdays only (the first day counts only if chosen), `at >= start`, up to and
  including "ends on"; a day in `recurrence_excluded_dates` (as a local date) is skipped.
- **L-R5 [the maintainer's choice, 2026-10-22]** Due events run only while the app has the
  workspace open and the calendar enabled. One more than 60 s late (`graceSeconds`) is
  missed: logged, never run late. Opening a workspace or switching the calendar on starts
  looking from now.
- **L-R6 [the maintainer's choice]** Running: a macro runs as from the show controls
  (found by id, else name). A playlist event opens that playlist, opens the named
  presentation (or the playlist's first openable one) and takes its first enabled slide
  live, leaving Bible mode first. Capture starts or stops the capture. What cannot be found
  is logged as a problem.
- **L-R7 [Own]** New event: `New Event`, once, at the next whole hour, no action. "Ends
  on", when ticked, starts a year after the start [as the file seen had it].
- **L-R8 [Pro window, from the maintainer's screenshots; "Current" a GUESS]** The list:
  with the recurring toggle, "current" = the last time each event came due, "upcoming" =
  times to come for about 400 days, at most 150; without, each event once at its first
  time. Past rows red. A playlist an event goes live from has a calendar mark in the
  library. Ctrl+Alt+C opens the window.

### 1.9 Copyright display

- **Y-R1 [Pro, file and help]** `Configuration/CCLI` is a `CCLIDocument`:
  `enable_ccli_display`, `ccli_license`, `display_type` (0 first, 1 last, 2 first and
  last, 3 all slides), `template` (a `Template.Slide` whose text box has a
  `DataLink.ccli_text`), `layout` (`CopyrightLayout.tokens`: type Text 0, Artist 1,
  Author 2, Publisher 3, Title 4, CopyrightYear 5, LicenseNumber 6, SongNumber 7; `text`
  only for Text). Each presentation has `Presentation.ccli` (`song_title`,
  `artist_credits`, `author`, `publisher`, `copyright_year`, `song_number`, `album`,
  `display`).
- **Y-R2 [Own]** The line is on a slide when: the display is enabled AND the
  presentation's `display` is true AND `shownOn(display, index, count)`, where index and
  count are of the presentation as played (its arrangement). Computed in `State::goLive`
  into `State::copyright`; empty otherwise, and when the slide is cleared.
- **Y-R3 [GUESS, told]** `ccli::compose`: each Text token belongs to the detail AFTER it
  and is dropped when that detail is empty; Text after the last detail belongs to the last
  detail; text that is only white space cannot begin the line; year and song number of 0
  are empty; the licence is shown as typed. Vectors in section 8.
- **Y-R4 [Own; default template a GUESS]** No file: ProPresenter's layout (Title, "\n",
  Artist, "\n", Publisher, "(c) " [the copyright sign and a space], Year, "\n", Licence),
  off, first slide, and a template of the app's own: one text box "Copyright" at (60, 860)
  1800 x 180 linked to the copyright. Nothing is written until something is changed.
- **Y-R5 [GUESS]** The template is drawn over the slide layer at once (no transition), as
  part of the slide layer for a look's purposes; the announcements get none. Any text box
  anywhere can be linked to the copyright and shows the same line.

## 2. ProPresenter's files it reads and writes

All under the workspace's `Configuration/` folder, each a single protobuf message with no
framing. Names as in `third_party/ProPresenter7-Proto/autogen-proto`.

| file | message | written when |
|---|---|---|
| `Timers` | `rv.data.TimersDocument` (timers.proto) | a timer is added, removed or set up by hand |
| `Macros` | `rv.data.MacrosDocument` (macros.proto) | any macro or collection change, a macro's actions |
| `Props` | `rv.data.PropDocument` (propDocument.proto) | prop/collection changes; the editor saves a prop's slide |
| `Messages` | `rv.data.MessageDocument` (messages.proto) | message changes, token values typed |
| `Calendar` | `rv.data.Calendar` (calendar.proto) | every change in the Calendar window |
| `CCLI` | `rv.data.CCLIDocument` (ccli.proto) | Settings -> Copyright, the template editor |
| a presentation (`.pro`) | `Presentation.ccli`; each `Cue.actions` | the editor's Copyright tab; Add/Edit/Remove Action |
| stage layouts, presentations | `Slide.Element.DataLink` (`timer_text`, `clock_text`, `video_countdown`, `stage_message`, `ccli_text`, color triggers) | the editor's Linked Text |

Rules common to all (AGENTS.md rule 1): read the whole file as it is NOW, change the one
thing, write the whole message back through a save-then-rename; unknown fields ride along
(the unit tests add an unknown varint field 900 and check it survives). A missing file is
"none", not an error, and is made at the first change. A file that will not parse is left
alone and the list is empty. `messagefile`, `calendarevents` and `ccli` also skip the
write when the serialised bytes are unchanged.

Traps:
- `PropDocument.PropCollection` also has `repeated Cue cues = 5`. The app reads only the
  document's top-level `cues`. Whether any ProPresenter version puts cues inside a
  collection is not known here (open question).
- `Timer.Format.is_wall_clock_time`, `is_24_hour_time`, `Clock.format` (string),
  `TimersLocalDocument`, `MessageLocalDocument`, `StageLayoutType.slide_target`,
  `Macro.trigger_on_startup`, `PropTrigger.auto_clear_*`, `Message.visible_on_network`
  and a timer token's `configuration` are kept and not understood.
- A `TemplateIdentification` names a theme by name only; two themes of one name are not
  told apart.
- The calendar's mirror action reuses the target's uuid as the ACTION's uuid (L-R2); do
  not "fix" it with a fresh id.

## 3. How the Linux app does it

C++ (`src/`), each a QML singleton unless said:

- `actions.{h,cpp}`: namespace. Action <-> map (A-R3). No state.
- `macros.{h,cpp}`: `Macros`. The Macros file; `collections` as plain data; `find`.
- `props.{h,cpp}`: `Props`. The Props file; `collections` with each prop's slide map
  (via `proconvert::toSlideMap`); `transitionDuration`.
- `messagefile.{h,cpp}`: namespace, plain rules on the Messages file and on a message
  action's values. Deliberately free of the app (its own read/write) so it unit-tests alone.
- `messages.{h,cpp}`: `Messages`. The list for QML; `slideOf` (a message as a slide);
  the words being shown (`setWords`/`words`/`revision`).
- `messagetext.{h,cpp}`: `MessageText` (not a singleton) and the image provider
  `TokenPictures` (`image://token/<scale>/<kind>/<label>`): tokens as inline pictures in a
  text document, each carrying its token id as a character property.
- `timers.{h,cpp}`: `Timers`. File, run state, `written`/`linked`, `act`, the tick/beat.
- `clocks.{h,cpp}`: `Clocks`. Time of day, video time left, playback-marker text; the
  "asked for, therefore watched" bookkeeping.
- `clocktext.{h,cpp}`: namespace, date/time writing rules.
- `colortriggers.{h,cpp}`: namespace, the three functions of C-R2/C-R3.
- `calendarfile.{h,cpp}`: namespace, all calendar rules on the message and on times.
- `calendarevents.{h,cpp}`: `CalendarEvents`. File I/O, the timer to the next due time,
  signal `due(event, at)`.
- `ccli.{h,cpp}`: namespace, settings/details/compose/shownOn.
- `copyrightdisplay.{h,cpp}`: `CopyrightDisplay`. The CCLI file, `settings`,
  `templateSlide`, `example()`.

QML (`qml/`): `ActionDialog` (panel for timer / stage / communication / message actions),
`ActionGlyph` + `ActionIcon` (icons: ProPresenter's pictures where its pack has one, own
drawings for playlists, media, audio, "other"), `MacrosPanel`, `MacroGlyph`, `PropsPanel`,
`PropsLayer` (the stacked, individually fading slides; used for props AND, a second
instance, for messages), `MessagesPanel`, `TimersPanel`, `TimeField`, `CalendarWindow`,
`CalendarGlyph`, `CopyrightSettings`. Wiring lives in `Main.qml` (search for `runMacro`,
`runCalendarEvent`, `messageSlide`, `messageWords`, `messagesAsShown`, `toggleProp`,
`commitAction`, `actionChoices`, `actionEditItems`, the `Binding`s that hand `Props`,
`Macros`, `Messages`, `CopyrightDisplay.settings` to `Show`). No shaders of its own.

Flow, all on the GUI thread (none of these files is large; reads happen at workspace open
and after each write, never during a frame):

1. A click on a slide -> `Show.goLive(cue)` -> `show::State::goLive` returns a list of
   `Effect`s (pure data, unit-tested) -> `Show::change` carries them out in `looksFirst`
   order, emitting signals: `timerAction` -> `Timers.act`; `messageShown(id, values)` ->
   Main copies the message as it is now into `messagesAsShown`; `MessageTime` -> a
   single-shot timer per message in `Show`; `communicate`, `captureAsked`, `lookAsked`.
2. Props: `Show.liveProps` (ids) -> Main maps to `[{id, slide}]` from `Props.collections`
   -> each `OutputScene.props` -> `PropsLayer` keeps its own model keyed by id so one
   prop's change leaves the others' items untouched, and a prop turned off stays as an
   item until its fade ends.
3. Messages: `Show.liveMessages` -> `shownMessages` `[{id, slide: messageSlide(...)}]` ->
   the messages `PropsLayer` (created on the first message, kept). One small object per
   shown message computes `messageWords` and pushes it to `Messages.setWords`; the text
   box (a slide element with `linkKind: "message"`) reads `Messages.words(id)` and
   re-reads when `Messages.revision` changes. The slide is built once; only words redraw.
4. Linked text: `SlideElement.liveLinkText` switches on `linkKind` and calls
   `Timers.linkedText`, `Clocks.clockText`, `Clocks.videoText`, `Show.copyrightText`,
   `Show.stageMessage`, `Messages.words`. The result goes to `StrokedText.replacement`
   (Part 02), colour to `replacementColor`.
5. Layer order in `OutputScene`, bottom to top: media, slide (+ the copyright template),
   announcements, props, messages, mask. Each look-controlled layer sits behind a
   `LookGate` (Part 04).

## 4. Why it is the way it is

- **Timers poll at 10 Hz and announce once a second (2026-10-07).** While any timer runs,
  a 100 ms timer checks whether the whole second any of them shows has changed and bumps
  `tick`; with none running nothing runs at all. Measured then: a running timer costs
  about a third of a percent of one core on the 2017 laptop. Hundredths need more: `beat`
  (33 ms) and `slowBeat` (every sixth beat, for thumbnails where hundredths cannot be
  read) run ONLY while some box is asking for a running timer's hundredths, and stop
  500 ms after the last ask. The pattern throughout this part is "asking is subscribing":
  nothing is registered or torn down; a consumer that stops asking stops the source.
- **Text that changes 30 times a second is not redrawn whole.** Drawing a large timer
  again each change took over a quarter of a core on a full-screen output; `StrokedText`
  lays a `replacement` out glyph by glyph and repaints only the glyphs that differ (the
  last digit or two). A change of colour (a trigger) redraws all of it, which is rare.
- **On a screen playing a video, a timer's change waits for the video's next frame
  (2026-11-06).** A timer changing at moments of its own made the screen draw a frame in
  the refresh just before a video frame as often as not, pushing that video frame a
  refresh late: 29 fps of the output's own measured over a video with hundredths on it.
  Now the change is drawn in the video's next frame (at most 1/30 s late); elsewhere at
  once (`StrokedText::replace`, `FrameClock::waitForVideoFrame`).
- **The clock ticks on the second**: a single-shot timer for `1000 - ms + 5` re-armed
  each tick only if somebody asked since the last one. A clock showing no seconds is asked
  every second and answers the same words for sixty of them, which draws nothing.
- **Video time is told only on a new whole second** unless a box shows hundredths; the
  player reports position many times a second and each report would otherwise re-evaluate
  every asking box. `videoWatched` is settled one event-loop turn later, because flipping
  it in the middle of a box computing its words re-entered that same computation.
- **Fades of props and messages go by the screen's frames (2026-11-06, commit 353bc49).**
  They were Qt animations, which with two windows showing are stepped by a timer out of
  time with the screen: a look change over a playing video "took the video's turn". Now
  `FrameFade`; a unit test (`tst_sourcesweep`) fails on any Qt animation type in a
  screen's QML.
- **A look is carried out before the slide it came with (2026-11-11, 0.135).** The
  maintainer saw the previous slide's words flash on a stream output when a slide's action
  switched to a look that gives the stream its slide layer back: effects ran slide first,
  look after, so the hidden layer had begun its old-to-new change when it was revealed.
  `looksFirst` plus `LookGate` fixed it. ProPresenter's documented rule (a slide with a
  look change uses the look's transition length) was found and deliberately NOT built.
- **A message is snapshotted when shown** so that an operator can type the next
  announcement into a message that is on the screens without the audience watching the
  typing.
- **Message words are computed once, not per screen**: one evaluation and one clock
  subscription however many screens and previews draw the message.
- **Layers that most shows never use are not made**: the messages layer, the copyright
  template and the Calendar window are behind loaders; `MessagesPanel` is loaded when its
  tab is first opened. A text box with no link gets no clock or timer plumbing at all
  (per-element cost is multiplied by every element of every thumbnail).
- **The Calendar window must accept its close (2026-10-23).** It first refused closing to
  hide itself; Qt asks every window to close on quit and stops if one refuses, so the app
  stayed running with no windows. Do not repeat: hide by state, never by refusing close.
- **Missed calendar events are skipped, not run late**: the maintainer's answer
  (2026-10-22). The timer to the next event is capped at an hour so a corrected clock or a
  sleep is caught; a clock put back restarts looking from the new now.
- **A drop handler must read the drop's source, not "which drag is active"** (found
  2026-10-20): the drag is no longer active when the drop arrives, which would have broken
  every action drop.
- **`messagefile` was a guess that became knowledge**: text token values were written on a
  guess until 2026-10-20, when a workspace of the maintainer's showed ProPresenter writes
  them the same way. The clock and timer token values are still guesses (G-R5).
- **Benchmarks around these features** (same laptop, alternated runs): messages (0.91)
  level, start-up 935 vs 940 ms; clock/video countdown level but two unexplained lines
  (editor open +15 ms of 150, a dissolve's first frame +2.5 of 48); playlist/message
  actions (0.103) level; calendar (0.109) level, +3.5 MB memory. None of this part runs in
  a slide change unless the slide has actions.

## 5. What is Qt's or Linux's and does not carry over

- **QML bindings as the subscription mechanism.** `Timers.tick >= 0 && ...` inside a
  binding is how a text box follows a timer. A port needs an explicit, equally lazy
  observer: a consumer registers while it is on show and the source idles with none.
- **QVariantMap as the lingua franca** between rules and UI. Use typed structs/records;
  keep the same field names so the Linux unit tests translate line for line.
- **QTimer** (10 Hz poll, 33 ms beat, single shots per message, the calendar's timer) and
  **QElapsedTimer** (monotonic; on Linux it does not advance while the computer sleeps).
- **QLocale / QTimeZone / QDateTime** for the clock's words and the calendar's wall-clock
  arithmetic.
- **QTextDocument inline images + QQuickImageProvider** for token pills.
- **QSaveFile** for write-then-rename.
- **QQuickPaintedItem partial repaint** (`StrokedText`), `FrameFade`/`FrameClock`.
- **`Instantiator`, `Loader`, `Repeater` + `ListModel`** as the lazy/keyed-list tools.
- Nothing here touches PipeWire, ALSA, Fontconfig, X11/Wayland, VA-API or D-Bus.

## 6. Building it again: Apple

- **Files.** SwiftProtobuf types are prefixed `RVData_` (the proto's `swift_prefix`):
  `RVData_Action`, `RVData_MacrosDocument`, `RVData_PropDocument`,
  `RVData_MessageDocument`, `RVData_TimersDocument`, `RVData_Calendar`,
  `RVData_CCLIDocument`. SwiftProtobuf keeps unknown fields and re-serialises them
  (known); write a round-trip test with an unknown field first, as the Linux tests do.
  Write with `Data.write(to:options:.atomic)`; inside a sandboxed, security-scoped or
  File-Provider folder check that the atomic write and `NSFileCoordinator` behave (to
  check on the machine). Put the rules (`actions`, `messagefile`, `calendarfile`, `ccli`,
  `colortriggers`, `clocktext`, the timer arithmetic) in the shared Swift core with no UI
  imports.
- **Timers.** An `@Observable` (or actor-backed) store on the main actor. Do not port the
  10 Hz poll: compute each running timer's next whole-second boundary and schedule one
  `DispatchSourceTimer` for the earliest. Pick the stopwatch on purpose: `SuspendingClock`
  matches Linux (stops in sleep), `ContinuousClock` counts through sleep (open question
  which ProPresenter does). Hundredths: drive from the display link of the screen showing
  them (`CADisplayLink`, or `CAMetalDisplayLink` on current systems, to check), never a
  free-running timer; on a screen playing video, apply the new text in the same frame as a
  new video frame.
- **Ticking text.** If outputs are composited in Metal, a glyph atlas per (font, size,
  stroke) and one quad per glyph makes a digit change a vertex update with no
  rasterising; otherwise keep a texture per box and update sub-rectangles
  (`MTLTexture.replace(region:...)`). Core Text gives glyph runs and positions (`CTLine`,
  `CTRun`). Either way keep the Linux rule: only what changed is redrawn.
- **The clock** is the native case: the file's numbers ARE `DateFormatter.Style` raw
  values, so `dateStyle`/`timeStyle` can be set straight from them and the joiner between
  date and time comes with it. 24-hour needs forcing (a locale with an hour-cycle
  override, or a template; to check). Trap: recent systems put a narrow no-break space
  before AM/PM, so the Linux test strings (`3:30 PM`) will not compare equal without
  normalising spaces.
- **Calendar.** `Foundation.Calendar` with `TimeZone.current`: build each occurrence from
  (day, hour, minute, second) so 7 pm stays 7 pm; `weekday` is already Sunday = 1, as the
  file's. Timer to the next due time with a wall-clock deadline, hour cap kept; also
  listen for wake (`NSWorkspace.didWakeNotification`) and clock/zone changes
  (`NSSystemClockDidChange`, `UIApplication.significantTimeChangeNotification`).
- **Token pills.** `NSTextView` / `UITextView` with `NSTextAttachment` per token (image or
  a view provider), the token id held on the attachment; read back by enumerating the
  `.attachment` attribute. Known API; the exact attachment class to use with TextKit 2 is
  to check.
- **Props and messages layers.** The same slide renderer, one instance per item keyed by
  id, opacity stepped per output frame in the compositor. If a layer is a `CALayer`, a
  Core Animation opacity animation is in step with the display by construction; the rule
  that carries over is "never step a fade from a wall-clock timer".
- **Sandbox / App Store.** Nothing here needs an entitlement of its own: every file is
  inside the workspace copy. Communication and capture actions do (Parts 17, 11).
- **On the iPad (first form).** Keep: running every action a slide, macro, marker or
  message carries (they are the show); the timers tab with start/stop/reset and typing a
  length; props on/off; macros run by a tap; messages show/hide with a box per text token;
  the stage message if a stage output exists; drawing of timers, clock, colour triggers,
  copyright line as the files say. Simplify: timers set-up limited to name, kind, time,
  overrun in a sheet (this writes `Configuration/Timers`: say so to the maintainer, since
  "Quick Edit only" was the brief). Leave out: Add/Edit/Remove Action and the action
  panel, drags that make actions, macro and prop management and collections, prop editing,
  composing a message's words/tokens/theme, colour-trigger editing, copyright settings and
  template editing, and the Calendar window. The calendar cannot be honest on an iPad: a
  backgrounded or locked app runs nothing, so every event not hit while frontmost falls
  under the 60 s "missed" rule. Suggest not running calendar events at all there in the
  first form and saying so in the UI text.

## 7. Building it again: Windows

- **Files.** Google.Protobuf C# classes in namespace
  `Pro.SerializationInterop.RVProtoData` (the proto's `csharp_namespace`). Unknown fields
  are preserved (known for current Google.Protobuf; test it first). Write to a temp file
  in the same folder, then `File.Replace` or `File.Move(..., overwrite: true)`.
- **Timers.** A view model on the UI thread; next-second scheduling with
  `DispatcherQueueTimer` (or one `System.Threading.Timer` marshalled back). `Stopwatch`
  for elapsed time; whether it advances across sleep on the target machines is to check,
  and should be made to match whatever the Apple port chooses. Hundredths from the
  output's Direct3D frame loop, applied with the video's frame on a screen playing video.
- **Ticking text.** DirectWrite layout (`IDWriteTextLayout`), drawn with Direct2D onto a
  DXGI surface shared with the D3D11 device; redraw only the dirty rectangle of changed
  glyphs (clip + clear + draw), or keep a glyph atlas. To check which is cheaper on the
  Iris-graphics NUC; measure, as the Linux app did.
- **The clock.** .NET has no five-style formatter. Port `clocktext.cpp`'s derivation with
  `CultureInfo.CurrentCulture.DateTimeFormat`: Full = `LongDatePattern`, Long = that
  without the weekday, Medium = Long with `MMMM` -> `MMM`, Short = `ShortDatePattern`;
  times built from `h:mm[:ss] tt` / `HH:mm[:ss]`. Check against the en-US, en-GB and de-DE
  vectors of `tst_clocktext`. Windows has no time-zone abbreviations ("PST"): what the
  Long time style appends is a decision to mark as a guess (`TimeZoneInfo.StandardName`
  is the long name).
- **Calendar.** `TimeZoneInfo.Local`; build local wall-clock `DateTime`s and convert.
  Trap: `ConvertTimeToUtc` throws for a local time inside a spring-forward gap
  (`IsInvalidTime`), and ambiguous times need a choice; Qt resolved both silently.
  `DayOfWeek` is Sunday = 0, the file's is Sunday = 1. Resume and clock changes:
  `Microsoft.Win32.SystemEvents.PowerModeChanged` / `TimeChanged` (to check they are
  raised in a WinUI 3 process), hour cap kept.
- **Token pills.** `RichEditBox`: its text object model can insert an inline image with
  alternate text, which can carry the token id, read back by walking the document (to
  check on the machine; the API is `ITextRange.InsertImage`). Fallback if that proves
  brittle: a custom editor where a token is an atomic run with a drawn background.
- **Layers and fades.** In the D3D11 output compositor, per frame. For operator-window
  previews, composition opacity animations are acceptable.
- **Drags that make actions.** WinUI drag and drop with a custom data format inside the
  app; read the payload from the drop's data, not from app-global "current drag" state
  (the Linux trap of section 4 has the same shape).

## 8. Tests that hold it

Unit tests (`tests/unit/`; Qt Test, no UI; they port almost line for line):

- `tst_messagefile.cpp` (16 cases): no file / empty file / not-a-protobuf; a message read
  as ProPresenter wrote it (timer token, theme, after-timers, unknown fields); text split
  into pieces; the first message makes the file; a new message goes last and the others
  are byte-identical; rename changes only the name; move and remove; a text with tokens of
  each kind written as the file keeps them; an existing token left alone and one no longer
  in the text removed; a text token given words; theme set and taken off; goes by hand or
  after a time; an action's values read; giving an action's tokens words keeps what else
  it says.
- `tst_ccli.cpp` (6): settings read; changed with the rest byte-identical (unknown field
  900 kept; same tokens again change nothing; bad display or token kind refused); no-file
  default; a presentation's details read and changed only where different; `compose`;
  `shownOn`.
- `tst_colortriggers.cpp` (5): counting down, counting up, two at one time, written, read.
- `tst_clocktext.cpp` (7): the five ways for time and date in en-US, 24 h, en-GB order,
  de-DE words, joiners, patterns, out-of-range styles.
- `tst_calendarfile.cpp` (7): read as ProPresenter wrote it; each change changes its field
  and nothing else, to the byte; actions written in both forms; add/remove; when events
  come due on a zone with summer time, through both changes; the window's list; dates and
  times written and typed.
- `tst_showstate.cpp` holds the running rules (Part 04's file); the cases for this part:
  `theSlideIsShownAndThenItsActionsAreDone`, `anActionOfAKindNotKnownIsNotedAndNotDone`,
  `aClearActionCanNameTheAnnouncements`, `aClearToLogoActionPutsUpTheLogo`,
  `anActionClearsItsGroupFoundByIdOrFailingThatByName`,
  `settingAPropOnOrOffIsTheSameDoneTwice`, `aPropThatIsNoLongerThereIsNoLongerOn`,
  `aPropActionFindsItsPropByIdOrFailingThatByName`, `aMacroRunByHandDoesItsActions`,
  `aMacroCanRunAMacroAndIsFoundByNameFailingItsId`, `macrosThatRunEachOtherAreStopped`,
  `aSlideClearedByAMacroOfItsOwnCueIsMarked`, `theCopyrightLineIsOnTheSlidesTheDisplaySays`,
  `aLookIsCarriedOutBeforeTheSlideItCameWith`, `aMacroShowsMediaAsTheBinDoes`,
  `aMessageThatGoesByItselfIsTimedAndShownAgainIsTimedAgain`,
  `clearingTheMessagesTakesThemAllAndStopsTheirTimes`,
  `anActionClearsTheMessagesAndAnActionShowsOneFoundByIdOrFailingThatByName`,
  `aMessageActionGivesTheMessagesTokensItsWords`, `theStageIsToldSomethingUntilItIsToldNoMore`.
- **Gap:** there is no unit test of `Timers::written`, `until()`, the run state, of
  `actions::describe/build`, or of the Macros and Props file rules; they are held only by
  scripted tests. A port should write these unit tests first, from T-R3..T-R6, M-R1..M-R4,
  P-R1..P-R3.

Scripted tests (`tests/ui/t/`, need the maintainer's fixtures; cannot be run elsewhere):

- `actions` (36 checks): timer actions on eleven slides: id vs name, each of the six
  things an action does, a set-up applied, nothing written to the Timers file; an action
  added to several selected slides at once.
- `acts` (65): macros read; a slide running a macro (stage layout, props cleared); the
  Add Action menus and the timer/stage panels; prop trigger/clear; actions in order;
  macros tab add/rename/run; mutual macros stopped; drags onto a slide.
- `editactions` (43): Edit Action for look, clear, macro, prop, stage; same action id
  afterwards; a ProPresenter-written Macros file byte-identical after change and restore.
- `props` (60): made from nothing, edited, on/off, stacking order looked at in pixels,
  F4, single collection, move, rename, duplicate, remove while on.
- `messages` (64): the stage message and its flash (pixels, timing); the messages tab;
  tokens of each kind; theme; after-time; drawn on the output and the preview; two at
  once; F6, clear group, action.
- `timers` (72): the whole of T-R2..T-R7, T-R11 including the six-hour rule both ways and
  "with nothing running, nothing ticks".
- `triggers` (22): colour triggers read from ProPresenter's layouts, edited, reordered,
  default saved/recalled, the colour drawn on the output above, at and past the triggers.
- `calendar` (33): the window, an event running a macro at its time, a playlist event
  going live, Test, repeats, ends on, an event missed while off, delete, and the app
  quitting with the window open.
- `copyright` (26): settings, layout chips, template editor, a presentation's details
  with undo, the line drawn on first and last slides and gone when cleared.
- `macromedia` (30): media dragged onto macros, the tab springing forward, run.
- `playacts` (42): playlist actions, Always Retrigger, message actions with their words.

Self-test and benchmark: both run with `Timers` and `Clocks` held (T-R12), so no picture
depends on the time of day; the benchmark's workspace has no actions, so no benchmark
line measures this part directly. A port's own benchmark should add: a slide change whose
cue has five actions; a full-screen timer with hundredths over a playing video (frames
per second of the output, target: the video's own rate).

Good shared vectors (plain data, no private content): the `inForce`, `written` and `read`
tables of `tst_colortriggers`; `compose` and `shownOn` of `tst_ccli`; the en-US strings of
`tst_clocktext`; a table for `Timers::written` to be generated from the Linux build
(seconds x counts-down x five styles per part x under-minute); `until()` at the hours
-7, -6, -5.99, -1, 0, +15, +18, +18.01; calendar occurrences across a summer-time change.
Worked examples of `compose` with ProPresenter's layout and song {A Made Up Song,
Someone, A Publisher, 2001}, licence 998877 (C = the copyright sign):
`A Made Up Song\nSomeone\nA PublisherC 2001\n998877`; no artist:
`A Made Up Song\nA PublisherC 2001\n998877`; no year and no licence:
`A Made Up Song\nSomeone\nA Publisher`; no publisher, no licence:
`A Made Up Song\nSomeoneC 2001`; words alone: empty.

## 9. Open questions and guesses

Only the maintainer or a real ProPresenter can settle these:

1. Whether ProPresenter writes prop cues inside `PropCollection.cues` in any version
   (the app would show such a collection as empty).
2. `Macro.trigger_on_startup`, `PropTrigger.auto_clear_*`, `StageLayoutType.slide_target`,
   a message's "after timers" and `visible_on_network`: kept, not done. Which matter?
3. Timers through sleep: stop (as Linux) or count on? And what ProPresenter shows for a
   countdown-to-time more than a few hours past (the six-hour window is the app's own).
4. Colour triggers: unit (seconds), counting up, "exactly at" (C-R2); unconfirmed.
5. Clock: the joiner between date and time, and every style other than "no date, short
   time, 24 h" as ProPresenter draws it; what a new clock or timer token's value is in the
   Messages file (G-R5).
6. Messages: how ProPresenter uses a theme for a message (G-R10, accepted but never
   compared); whether a timer token's stored configuration should set the timer going.
7. Media in a macro written as a copy of the bin row's action; a media-bin playlist
   action written like the audio one with type 21: no ProPresenter example seen.
8. Calendar: None/Capture forms, "Current", excluded dates, DST behaviour (L-R3, L-R4).
9. Copyright: the dropping of words with an empty detail (Y-R3), no transition (Y-R5),
   ProPresenter's own default template.
10. What ProPresenter's Edit Action opens for each kind.
11. For the iPad: whether changing a timer's length there (a write to
    `Configuration/Timers`) is inside "Quick Edit only", and whether calendar events
    should run at all.
