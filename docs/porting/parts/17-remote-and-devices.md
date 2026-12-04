# Part 17: The ProPresenter Remote app, announcing on the network, and communication devices

Two things that reach outside the app. First, Renewed Vision's phone and tablet app,
ProPresenter Remote, finds the app on the network by itself and works the show through
it, exactly as it does with ProPresenter: the operator switches it on in Settings ->
Network, sets a controller's and an observer's password, and a phone on the same network
lists the computer by its Network Name. Second, "devices": things a slide or a macro
tells something when it goes live (a MIDI note to a port, a Custom Control to a Ross
switcher over RossTalk, an HTTP request to a web address), and MIDI notes coming the
other way that work the show by ProPresenter's MIDI Map. The audience sees none of it;
the operator sees a settings page for each and lines in the log.

The HTTP API whose routes the Remote uses is Part 16. The process that draws the
pictures of slides the Remote shows is Part 03. Actions as such are Part 05, the show
state they come out of is Part 04.

## 1. What it does: the rules

### The Remote: being found

- **R1 [Pro]** While the Remote is on, the app announces one DNS-SD (Bonjour) service:
  type `_proapiv1ws._tcp`, instance name = the Network Name (the same name `/version`
  reports; by default the computer's name), port = the API's port, one TXT string
  `path=/v1/ws`. Seen of a ProPresenter 22 on the wire on 2026-11-13: instance
  `<NetworkName>._proapiv1ws._tcp.local`, SRV to the host at the API port, TXT
  `path=/v1/ws`; ProPresenter announces only while its Remote is switched on.
- **R2 [Own]** The announcement is there exactly when `listening() && remoteEnabled &&
  (controller on || observer on)`, and is withdrawn (with a goodbye) otherwise, and when
  the app quits however it quits. A change of name or port replaces it.
  (`HttpApi::settleRemote`, `src/httpapiserver.cpp`.)
- **R3 [Own]** A name already taken on the network by another announcer of the same type
  is a collision: the app takes the alternative the system offers ("Name #2"), shows the
  name actually in use in the settings, and logs it. On Apple and Windows the system's
  own API does this renaming; keep showing the name in use.
- **R4 [Own]** If announcing cannot be done, nothing else fails: the settings say "Not
  found on the network by itself: <why>. A Remote can still be given this computer's
  address.", and the WebSocket still works. The reason is logged once per new reason.

### The Remote: the connection

- **R5 [Pro]** The Remote opens a WebSocket (RFC 6455, version 13) with `GET /v1/ws` on
  the API's port. The answer is `101 Switching Protocols` with `connection: upgrade`,
  `upgrade: websocket`, `sec-websocket-accept`, plus the API's usual headers (the
  `vary: Origin` and `access-control-allow-origin` echo of Part 16) and a `date`. No
  extension or subprotocol is agreed to.
- **R6 [GUESS, the app's]** With the Remote off, `/v1/ws` is 404 like any path the API
  has not; with it on but the request not a proper upgrade, 400. What ProPresenter does
  with its Remote off was not seen.
- **R7 [Pro]** Every message, both ways, is sealed: AES-256 in CTR mode.
  - Key = SHA-512/256 of the password's UTF-8 bytes (32 bytes). SHA-512/256 is the
    FIPS 180-4 truncated variant with its own initial values, NOT the first 32 bytes of
    SHA-512. Vectors (`tests/unit/tst_proremote.cpp`): `"abc"` ->
    `53048e2681941ef99b2e29b76b4c7dabe4c2d0c634fc6d46e0e2f13107e7af23`; the empty
    password -> `c672b8d1ef56ed28ab87c3622c5114069bdd3ad7b8f9737498d0c01ecef0967a`.
  - Each message gets a fresh random 16-byte IV, sent in front of the ciphertext:
    `sealed = IV || AES-256-CTR(key, IV, plain)`. The IV is the whole initial counter
    block, incremented as one 128-bit big-endian number per block (what OpenSSL's
    `EVP_aes_256_ctr` and NIST SP 800-38A F.5.5 do). No padding: ciphertext length =
    plaintext length. A sealed message shorter than 16 bytes opens to nothing.
  - A text frame carries `base64(sealed)`; a binary frame carries `sealed` raw.
  - This is as Renewed Vision describes it (pasted by the maintainer, 2026-11-13) and
    was confirmed by decrypting captures of a real Remote session.
- **R8 [Pro]** CTR has no integrity check. "The password was right" means: what the
  message opens to parses as a JSON object. A message that does not is **not answered
  at all** (no error, no close). The app logs that once per client.
- **R9 [Pro]** The server speaks first: immediately after the upgrade it sends its
  answer to `/version` as `{"data": <the /version answer>, "url": "version"}`, sealed, in
  a text frame, so the Remote can tell whether its password opens it.
- **R10 [GUESS, the app's; not confirmed]** ProPresenter's settings have a Controller
  and an Observer password (the maintainer said so). With both on, the app sends the
  welcome of R9 twice, once under each key, the controller's first. ProPresenter with an
  observer's password on has not been seen on the wire.
- **R11 [Own]** A client has no key until its first message that opens: each message is
  tried with the controller's key, then the observer's; the first key that opens one is
  that client's from then on (and decides whether it is an observer). Logged: "ProPresenter
  Remote at <ip> is in, as a controller / an observer".
- **R12 [Pro]** A request is the JSON of ProPresenter's TCP/IP API:
  `{"url": ..., "method": ..., "body": ..., "chunked": ...}`.
  - `url` is an HTTP API path without its leading slash (`v1/looks`), and `version`
    bare (`v1/version` is 404). It may carry a query. Leading slashes are tolerated.
  - `method` defaults to GET, or POST if there is a non-null `body`; it is upper-cased.
  - `body` is JSON itself, not a string of JSON; it is handed on re-serialised
    compactly (a string body becomes `"\"Hello\""`).
  - Stream wanted = member `chunked: true`, or `chunked` in the query with any value
    but `false` or `0` (the query wins). The Remote asks the second way.
  - The path's and the query's percent-escapes are undone for routing; `+` in a query
    is a space.
- **R13 [Pro]** An answer is `{"data": <json>, "url": <the url exactly as asked, query
  and all>}`. A failure is `{"error": "404 Not Found", "url": ...}` (status and reason
  phrase). A 204 is answered with **nothing**. Member order as written here (`data` or
  `error` first, then `url`). An answer goes back in the kind of frame (text or binary)
  its request came in. The Remote tags each request with `?id=<uuid>` and a `queryKey`
  of its own, which is why the url must come back verbatim.
- **R14 [Pro]** Routing is the HTTP API's own table: the Remote gets what an HTTP client
  gets. Seen from the Remote: `presentation/{uuid}/{i}/trigger`,
  `presentation/active/{i}/trigger`, `playlist/{uuid}/{i}/{cue}/trigger`,
  `macro/{id}/trigger`, `look/{id}/trigger`, `timer/{id}/start|stop|reset`,
  `stage/screen/{id}/layout/{layout_id}`, and streams of slide index, layer status,
  timers and the like.
- **R15 [Pro]** A stream request for a route that streams is answered at once and again
  each time its answer would differ, every time with the same url. A stream request for
  a route that does not stream is `400 Bad Request` (seen: `libraries` asked chunked);
  but if the thing is not there at all it is `404` first (seen: the Remote's own
  `macro/collections`). The app finds "not there" by evaluating the route, and never
  evaluates a route that operates the show for that purpose.
- **R16 [Own]** Per client: a new stream for a url already streaming replaces the old
  one; at most 100 streams (`mostWatched`), the oldest dropped first. How the real
  Remote ends a stream it no longer wants is not known. Streams are refreshed by the
  same change-and-tick machinery as HTTP streams (Part 16): looked at once after
  changes, and four times a second for routes that change with time alone.
- **R17 [GUESS, the app's]** An observer asking for a route that operates the show is
  answered `{"error": "403 Forbidden", ...}` and it is logged. "Operates"
  (`httpapi::operates`, `src/httpapi.cpp`): every PUT, POST and DELETE except
  `status/updates`; every GET whose last path word is `trigger`, `focus`, `clear`,
  `play`, `pause`, `next`, `previous`, `go_to_end` or `auto_advance`; and the GETs
  `clear/layer/{layer}`, `timers/{operation}`, `timer/{id}/{operation}`,
  `timer/{id}/increment/{time}`, `transport/{layer}/skip_forward/{time}`,
  `transport/{layer}/skip_backward/{time}`, `stage/screen/{id}/layout/{layout_id}`,
  `capture/{operation}`, and anything ending `/timeline/{operation}`.
- **R18 [Own]** Over the WebSocket, `status/updates`, the picture routes and unknown
  paths are 404; an object with no `url` is 400.
- **R19 [Pro/GUESS]** Pictures of slides are fetched by the Remote over plain HTTP, not
  the WebSocket, on several connections at once:
  `GET /v1/presentation/{uuid}/thumbnail/{n}?quality=400` and
  `/v1/playlist/{uuid}/{i}/thumbnail/{n}`, JPEG, about 25 KB; index -1 is 404 [Pro,
  seen]. That one asked over the WebSocket is 404 is a GUESS. The picture rules
  (quality = longer side, default 400, `thumbnail_type=png`, the checkerboard, the
  index following the arrangement) are in Part 03 and Part 16.
- **R20 [Own]** WebSocket housekeeping: ping -> pong with the same payload; a close ->
  an empty close frame back, then disconnect; malformed frames -> close 1002; a message
  over 1 MiB (whole, fragments joined) -> close 1009; a client not reading its answers
  (the unsent backlog over the API's limit) is dropped. Unmasked client frames are read
  rather than refused. Fragmented messages are joined; control frames may come between
  fragments.
- **R21 [GUESS, the app's]** Changing a password, switching a role off, or switching the
  Remote off closes (code 1008) every client whose key no longer lets it in. A client
  that has not yet sent anything that opened stays while the Remote is on. The exact
  test (`settleRemote`): stay if no key yet, or controller with key == controller key,
  or observer with key == observer key and != controller key.
- **R22 [Own]** What operates the show through the Remote is logged with who asked and
  the status, as HTTP requests that operate are; reads are not logged. Connect,
  "is in as", refusals and "has gone" are logged. **No password and no key is ever
  written to the log.**
- **R23 [GUESS, the app's]** Settings: a switch "Enable ProPresenter Remote" under the
  API's own switch; a Controller row (tick + password, on by default) and an Observer
  row (tick + password, off by default); a status line ("Off.", "Off: neither the
  controller nor the observer is on.", "On the network as <name>. N Remotes are
  connected.", or the problem of R4). Names, order and defaults are guesses at
  ProPresenter's page. The Remote needs the API on as well.
- **R24 [Own]** The passwords are this computer's, in the app's own settings (keys
  `remoteEnabled`, `remoteController`, `remoteControllerPassword`, `remoteObserver`,
  `remoteObserverPassword`), not in the workspace; ProPresenter keeps its own in its
  preferences.

### Devices: what there is and where it is kept

- **R30 [Own, decided by the maintainer 2026-10-20]** Three kinds only: `midi`,
  `rosstalk`, `http`. HTTP Requests is this app's own; ProPresenter does not have it.
  ProPresenter's other kinds (DMX, Global Cache, GVG 100, Sony BVS, scoreboards) are not
  done.
- **R31 [Own]** A connection (`communications::Connection`): `id`, `name`, `kind`,
  `connected` (its Connect button), `autoReconnect`, and by kind: MIDI `sources` and
  `destinations` (port names); RossTalk `address` and `port` (default 7788); HTTP
  `baseUrl` and `headers` ("Name: value" lines sent with every request).
- **R32 [Own, decided 2026-10-20]** Connections are kept in the app's own file
  `Devices.json` in its settings folder, as
  `{"workspaces": {<workspace folder path>: [connection, ...]}, "midiMap": {<command
  key>: note}}`. Writing one workspace's list keeps every other list and the map.
  Written atomically (temp file then rename), indented. A missing or unreadable file is
  empty. Every change in the settings page is saved at once.
- **R33 [Pro, read only]** ProPresenter's own list is the workspace's
  `Configuration/CommunicationDevices`: a JSON array of
  `{name, reconnect, was_connected, id, parser}`. `parser` is base64 of XML in UTF-16
  with a byte-order mark. MIDI:
  `<RVProtocolParserMIDI ... behavior="2"><RVMIDIHardwareCommunicator sources="A"
  destinations="A|B">` (names separated by `|`). RossTalk:
  `<RVProtocolParserRossTalk ...><RVTCPNetworkHardwareCommunicator interface=""
  port="7788" address="" mode="1">`. The root elements also carry `bundleName` and
  `bundleIdentifier` of ProPresenter. Seen in the maintainer's own files; in the real
  file the RossTalk `address` was empty although ProPresenter's window showed one.
  **The file is never written.**
- **R34 [Own]** ProPresenter's MIDI and RossTalk devices that are not yet connections
  here (matched by `id`) are "offered" under the list; adding one copies its id, name,
  ports/address and `reconnect`, unconnected. Keeping ProPresenter's id and name is the
  point: ProPresenter's own actions name a device by both. Devices of other kinds, or
  without an id, are counted and reported in the log, not offered.
- **R35 [Own]** A new device is named for its kind ("MIDI", "RossTalk", "HTTP Requests")
  with " 2", " 3" ... if taken; id a new upper-case UUID; an HTTP one starts with
  `baseUrl` "http://".
- **R36 [Own]** `problemWith` (shown, and blocks Connect): empty name; MIDI with neither
  a source nor a destination; RossTalk without an address or with a port outside
  1..65535; HTTP whose base is not a valid http/https address with a host, or with a
  header line lacking "Name:".
- **R37 [GUESS at ProPresenter's Auto Reconnect]** On opening a workspace, a connection
  saved as connected is connected again only if it has Auto Reconnect; otherwise it
  starts down. A RossTalk connection that drops is retried every 3 s while Auto
  Reconnect is on, else it goes "off" and un-ticks Connect. A MIDI connection whose port
  goes: with Auto Reconnect it stays "connected" with the problem "Not here: <ports>"
  and picks the port up again the moment it reappears; without, it goes off. States:
  `connected`, `connecting`, `off`, and `ready` for HTTP (nothing to connect).
- **R38 [Own]** With `remember` off (self-test, benchmark) nothing is read or written:
  the list is empty, ProPresenter's devices are offered, the MIDI Map is the default.

### Devices: the actions

- **R40 [Pro]** A communication action is `rv.data.Action` with
  `type = ACTION_TYPE_COMMUNICATION` and `communication` (`Action.CommunicationType`):
  `device_identification {parameter_uuid, parameter_name}` names the device by id and
  name.
- **R41 [Pro]** MIDI note, exactly as ProPresenter writes one (byte for byte, tested):
  action `name` "MIDI Note On" / "MIDI Note Off", `isEnabled` true, `midi_command
  {state, channel, note, intensity}`. `STATE_ON` is 0 and therefore absent from the
  bytes. Channel as the file counts, 1..16 (0 read as 1). No `format`, `description` or
  `commands`.
- **R42 [Pro]** RossTalk Custom Control, byte for byte: action `name` "Custom Control",
  `format` "CC x", `description` "Executes the specified custom control.", one command
  `{name: "Custom Control", value: <typed>, replacement_range {start 3, end 4}}`.
- **R43 [Pro]** The text sent for a "command of words" (`commandText`): take `format`,
  and for each command with a `replacement_range`, replace `[start, end)` with its
  `value`, working from the highest start to the lowest so earlier ranges stay put; a
  range not inside the format is skipped. "CC x" + "1/3/2" at 3..4 -> "CC 1/3/2".
  Any words-command ProPresenter made (its other RossTalk commands) is sent as it is,
  though only Custom Control can be made here.
- **R44 [Own, decided 2026-10-20: no field or action kind of the app's own]** An HTTP
  request is written in that same general form: action `name` "HTTP Request", `format`
  "HTTP", `description` "Sends an HTTP request.", commands by name: `Method` (value
  GET/POST/PUT/DELETE, with those four as `possible_values`), `Path`, then `Body` only
  if there is one, then one `Header` per header line. It is recognised by format "HTTP"
  plus a command named "Method". To ProPresenter it is an action for a device it does
  not have.
- **R45 [Own]** Building keeps the action's uuid and every field not being set
  (unknown fields survive: tested); a new action gets an upper-case UUID. Switching
  kind clears the other kind's fields (`midi_command` vs `format`/`commands`).
  Validation: MIDI channel 1..16, note and velocity 0..127; Custom Control value not
  blank; HTTP method one of the four, headers well formed; a device name is required.
- **R46 [Own]** Describing for the UI (`communications::describe`): `kind
  "communication"`, `deviceId`, `deviceName`, `command` = `midi` | `words` | `http` |
  `other`, `done` (false for Global Cache, GVG 100 and Sony BVS commands, which are kept
  in the file and shown but not carried out), a `title` saying what it sends and to
  whom, and a short `label` for a menu row. A words-command also has `format`,
  `description`, `words`, `customControl` and `value`.
- **R47 [Own]** When a slide or macro goes live, show state emits a log note and, if
  `done`, an effect `Communicate` carrying the described action; `Show` emits
  `communicate(action)`; the window hands it to `Devices.send`. The device layer logs
  what became of it. Sending never blocks the click.
- **R48 [Own]** `Devices.send`: find the connection by id, else by name; none -> PROBLEM
  "there is no such device here: Settings, Devices". Kind mismatch -> PROBLEM. Then:
  - MIDI: must be connected; note on = status `0x90 | (channel-1)`, off = `0x80 |
    (channel-1)`, then note, then velocity, each clamped (`midiMessage`); sent to every
    destination; logged with which ports were missing.
  - RossTalk: must be connected; the words as UTF-8 followed by CR LF. The CR LF is a
    **GUESS** from RossTalk's published form.
  - HTTP: URL = base (trailing slashes cut) + "/" + path (leading slashes cut), or the
    path alone if it is itself an http(s) address, or the base alone if the path is
    empty. Headers = the connection's, then the action's, a later one replacing an
    earlier of the same name case-insensitively. A body with no Content-Type gets
    `application/json` if, trimmed, it starts with `{` or `[`, else `text/plain;
    charset=utf-8` (a GUESS at what is wanted). Timeout 10 s. Logged on completion:
    "<METHOD> <url>: <status> in <n> ms", or the error. The URL is logged with any
    user-info removed, and headers and bodies are never logged.
- **R49 [Pro, menu shape]** Add Action -> Communication -> kind -> device (only if
  several of the kind) -> command ("MIDI Note On...", "MIDI Note Off...", "Custom
  Control...", "HTTP Request..."), then a panel for its values.

### Devices: MIDI in and the MIDI Map

- **R50 [Pro, from a picture of its window, 2026-10-20]** The MIDI Map has 33 commands,
  each with a default note, in this order under these headings
  (`communications::midiCommands`; key, label, note):

```
Clear Commands:        clearAll All 0; clearSlide Slide 1; clearBackground Background 2;
                       clearAnnouncements Announcements 30; clearProps Props 3;
                       clearMessages Messages 28; clearAudio Audio 4; bailToLogo Bail to Logo 5
Video Controls:        goToBeginning 6; playPause Play/Pause 7; play 8; pause 9
Presentation Actions:  nextPlaylistItem 10; previousPlaylistItem 11; nextSlide 12;
                       previousSlide 13; startTimeline 14; stopTimeline 15; rewindTimeline 16
Select by Index:       selectPlaylist 17; selectPlaylistItem 18; triggerSlide 19;
                       selectMediaPlaylist 20; triggerMedia 21; selectAudioPlaylist 22;
                       triggerAudio 23; selectPropCollection 32; toggleProp 24;
                       selectMacroCollection 31; triggerMacro 29; startTimer 25;
                       stopTimer 26; resetTimer 27
```

- **R51 [Pro]** A note-on heard from a source of a connected MIDI connection, on any
  channel, with velocity > 0, runs the command whose note it is (a note-on with
  velocity 0 is a note-off and does nothing). For "Select by Index" commands the
  velocity 1..127 is which one, from 1. Note names: 0 is "C-2", 60 is "C3"
  (`name = names[note % 12] + (note / 12 - 2)`).
- **R52 [Own]** Where two commands share a note, the first in the order above wins. A
  note of -1 means "no note". Only notes that differ from the defaults are stored;
  putting the map back to the defaults removes `midiMap` from the file. The map is this
  computer's, for every workspace.
- **R53 [GUESS]** Auto Fill from note N gives each command `N + its default note`
  (so ProPresenter's own order of defaults); notes past 127 become -1.
- **R54 [GUESS, from the commands' names]** What each command does here
  (`qml/MidiControl.qml`): the clears call Show's clears; the video controls work the
  live media player and do nothing without live media; Next/Previous Playlist Item open
  the next/previous openable presentation of the open playlist and take its first slide
  live; Next/Previous Slide are the arrow keys' step; Start/Stop/Rewind Timeline are the
  open presentation's timeline Play/Pause/Rewind; Select Playlist / Media Playlist /
  Audio Playlist open the nth (folders not counted); Select Playlist Item opens the nth
  row; Trigger Slide takes the nth slide of the open presentation live; Trigger Media /
  Audio play the nth row of the open media/audio playlist; Select Prop/Macro Collection
  remember a collection (the first until one is chosen); Toggle Prop and Trigger Macro
  count within it; the timer commands take the nth timer. "Bail to Logo" is not done and
  is greyed in the map. A command that could not be done is logged.
- **R55 [Own]** The map's window shows the last note heard from any port: name, number,
  velocity, channel, port, and what it did ("off", "no command", or the command's label).
- **R56 [Pro]** ProPresenter listens on all channels; so does the app. MIDI named by
  ProPresenter's key mappings is not done.

## 2. ProPresenter's files it reads and writes

- `Configuration/CommunicationDevices` in the workspace: read only (R33). Never written,
  never created.
- Presentations (`.pro`) and the macros file: the communication actions inside them
  (`rv.data.Action`, field `communication` of type `Action.CommunicationType` with
  `device_identification` (`CollectionElementType`: `parameter_uuid`, `parameter_name`),
  `format`, `description`, `commands[]` (`name`, `value`, `replacement_range {start,
  end}`, `possible_values[]`), `midi_command` (`state`, `channel`, `note`, `intensity`),
  and `global_cache_command`, `gvg100_command`, `sony_bvs_command`, which are only
  recognised). Written through the ordinary edit path of Part 01/13: the whole file
  parsed, this one action changed, everything else and every unknown field kept.
- Nothing of the Remote is in any ProPresenter file.
- The app's own: `Devices.json` (R32) and five keys in its settings (R24).

Traps: the `parser` XML is UTF-16 with a BOM inside base64 inside JSON, so decode in
that order; do not try to write this file back, since it names ProPresenter's own
classes and bundle and what ProPresenter does with a changed one is unknown.

## 3. How the Linux app does it

| File | Holds |
| --- | --- |
| `src/proremote.h/.cpp` | Plain rules, no network: `key`, `seal`, `open`; WebSocket `isUpgrade`, `acceptKey`, `frame`, `FrameReader`; `read` (a request from JSON), `answer`, `failure`. |
| `src/dnssd.h/.cpp` | `DnsSd`: announce or withdraw one service; state, name in use, problem. |
| `src/httpapiserver.h/.cpp` | Part 16's server; the Remote part is `settleRemote`, `upgrade`, `readRemote`, `heard`, `answerRemote`, `sendRemote`, `closeRemote`, and the `remote*` properties. |
| `src/httpapi.h/.cpp` | The route table and `operates(route)` (Part 16). |
| `src/communications.h/.cpp` | Plain rules for devices: `Connection`, the two files, `commandText`, `midiMessage`, `httpRequest`, `describe`, `build`, the MIDI Map. |
| `src/devices.h/.cpp` | `Devices`, a singleton handed to the UI: live connections, their state, `send`, MIDI in, saving. |
| `src/alsamidi.h/.cpp` | `AlsaMidi`: one sequencer client, ports list, listen, send, hot-plug. |
| `qml/DevicesSettings.qml` | Settings -> Devices: list, a page per device, offers, the MIDI Map with Auto Fill. |
| `qml/MidiControl.qml` | Runs a MIDI Map command through the window's own functions and `Show`. |
| `qml/SettingsScreen.qml` | The Remote's rows in Settings -> Network. |
| `qml/HttpApiControl.qml` | The window's answers to API routes, including which file/arrangement/cue a picture is of, and holding the picture process still while something goes live. |
| `qml/ActionDialog.qml`, `qml/Main.qml` | The Communication panel and menu; `Show.communicate -> Devices.send`; the settings' load and save. |

Flow, Remote: TCP accept (Part 16) -> HTTP parse -> `/v1/ws` -> `upgrade` writes the
101, marks the client `remote`, sends the welcome(s), then feeds any bytes that came
after the request head to the frame reader. From then on bytes -> `FrameReader` ->
`heard` (un-base64 if text, try keys, `proremote::read`) -> `answerRemote` -> the same
`evaluate(route, ...)` an HTTP request uses, which calls the window's handler function
-> `sendRemote` seals and frames the answer. Streams live in the client's `watched`
list and are re-evaluated by the server's change/tick pass.

Flow, devices: show state -> `Effect::Communicate` -> `Show::communicate` signal ->
`Devices.send`. MIDI in: sequencer file descriptor readable -> `AlsaMidi::readEvents`
-> `noteHeard` -> `Devices::noteHeard` (is the port a source of a connected
connection? which command?) -> signal `midiCommand(key, velocity)` -> `MidiControl.run`.

Threads: everything in this part is on the app's main thread, driven by socket
readiness; nothing blocks. D-Bus calls to Avahi are asynchronous, RossTalk and HTTP
are asynchronous sockets, the sequencer is non-blocking. No file of this part is read
at a click: `Devices.json` and ProPresenter's list are read when a workspace opens.
The one heavy thing a Remote causes, drawing pictures of slides, is in another process
(Part 03) so that it cannot take frames from a video.

## 4. Why it is the way it is

- **2026-10-20, devices (0.102).** The maintainer asked for two of ProPresenter's device
  kinds, MIDI and RossTalk ("all we need is Rosstalk custom control for now"), plus an
  HTTP Requests device of the app's own, with MIDI notes also working the show. Their
  decisions: MIDI through ALSA (a new dependency, agreed); HTTP actions inside
  ProPresenter's existing communication fields with no schema change; connections in
  the app's own settings, a list per workspace, with ProPresenter's devices offered
  read-only by id and name; the MIDI Map in the app's settings with ProPresenter's
  defaults, and rows the app cannot do greyed.
- **Why not write ProPresenter's device file:** ports and addresses are one computer's;
  the file embeds ProPresenter's class and bundle names; "what ProPresenter has a file
  for stays in that file" does not stretch to a file whose contents the app cannot
  honestly produce.
- **2026-11-13, the Remote (0.138, 2026-11-14).** Built from Renewed Vision's
  description of `/v1/ws` and two captures of a real Remote talking to ProPresenter 22.
  The first capture's phone had an empty password, so ProPresenter ignored it: that is
  how "no answer at all to what does not open" was seen. OpenSSL's libcrypto was the
  agreed dependency for SHA-512/256 and AES-CTR.
- **Announcing through Avahi over D-Bus, not a library:** Avahi already answers
  multicast DNS for the whole computer, the app already had Qt's D-Bus module, and a
  second mDNS responder in the process would fight the system's. Do not write your own
  mDNS responder on any platform. A trap found: Avahi's `AddService` wants the port as
  an unsigned 16-bit value; a plain int fails with a signature error.
- **A WebSocket by hand:** about 150 lines, with RFC 6455's own examples as tests; the
  server already owned the socket and the HTTP parse.
- **The picture process (same round).** A thread would not have helped on Qt (slides
  are built on the UI thread), so a second process at idle priority draws them, and the
  app stops it outright while anything goes live until the transition is over plus half
  a second. Measured on the 2017 laptop: without the hold, slide changes while pictures
  were being made cost about twice the click work (2.8 -> 5.7 ms) and held three frames
  instead of one; with it, level with no pictures. The lesson that carries: a Remote
  leafing through a presentation asks for every slide's picture at once, about a dozen a
  second; that work must never be able to delay a slide change or a video frame.
- **The API being on cost 2 ms a click** for a while, found in this round: the window's
  API answerer bound whole presentations into properties that were recomputed at every
  click. Fixed by computing on demand, and by not following changes at all while no
  stream is open. Carry over: with no client listening, the API and the Remote must
  cost a click nothing.
- **Not confirmed as of 0.138's release:** the app had been checked with a script
  playing the Remote's opening requests and by seeing the announcement on the network,
  not yet with the real phone app.
- **Do not repeat:** logging a password or a URL's user-info; answering an unopenable
  message with an error (it tells a guesser something, and ProPresenter does not);
  announcing on the real network from a unit test (the scripted test does, for a few
  seconds, under a random name).

## 5. What is Qt's or Linux's and does not carry over

- **Avahi over D-Bus** (`dnssd.cpp`): the job is "announce one service, withdraw it,
  report a collision's new name and a failure". Every platform has its own call for it.
- **ALSA sequencer** (`alsamidi.cpp`): the job is "list ports with direction, by name;
  hear note on/off from chosen ports with which port they came from; send note on/off to
  chosen ports; be told when ports come and go". Port matching by name tries
  "client:port", then the port's name, then the client's name, because a ProPresenter
  file names ports as a Mac's CoreMIDI shows them.
- **OpenSSL** for SHA-512/256 and AES-256-CTR, and Qt for SHA-1 and base64.
- **QTcpSocket / QNetworkAccessManager / QSocketNotifier / QTimer**: asynchronous
  sockets on the main loop. **QSaveFile**: atomic write. **QSettings** through the
  window for the Remote's settings.
- **QJsonDocument** writes object members in alphabetical order, which is why answers
  are assembled by hand to get `data` before `url`.
- The window answering API routes through a JavaScript handler is Qt Quick's shape, not
  a requirement: a port routes to its own model directly.

## 6. Building it again: Apple

- **Announcing**: `NWListener` with `listener.service = NWListener.Service(name:
  networkName, type: "_proapiv1ws._tcp", txtRecord: NWTXTRecord(["path": "/v1/ws"]))`
  (known). If the HTTP server is that same `NWListener`, the service rides on it and
  takes its port. The listener's `serviceRegistrationUpdateHandler` reports the name
  actually registered after a collision (to check). `NetService` also works and is
  deprecated.
- **WebSocket**: either keep the hand-written framing (it ports in an hour and its
  tests come with it), or use `NWProtocolWebSocket` on the connection. The catch with
  the system's: the same port must serve plain HTTP and upgrade `/v1/ws` only, and
  `NWProtocolWebSocket` wants to own the handshake from the start (to check whether a
  listener can do both; if not, hand-written framing over a plain TCP `NWConnection` is
  the sure road, and is what the Linux app does).
- **Crypto**: CryptoKit has neither AES-CTR nor SHA-512/256 (to check on the current
  SDK). CommonCrypto has AES-CTR: `CCCryptorCreateWithMode(kCCEncrypt, kCCModeCTR,
  kCCAlgorithmAES, ccNoPadding, iv, key, 32, nil, 0, 0, kCCModeOptionCTR_BE, &ref)`
  (known; CTR big-endian is the only CTR it offers). SHA-512/256: CommonCrypto has
  SHA-512 but, as far as recalled, not the /256 variant: implement it (SHA-512 with the
  FIPS 180-4 SHA-512/256 initial values, output truncated to 32 bytes; about 80 lines)
  and hold it to the two vectors in R7. Do not link OpenSSL: it is not needed and adds
  licence notices.
- **MIDI**: CoreMIDI on both Mac and iPad. `MIDIClientCreateWithBlock` for hot-plug
  notifications, `MIDIInputPortCreateWithProtocol` / `MIDIPortConnectSource` to hear,
  `MIDISendEventList` (or `MIDISend`) to send; endpoint names from
  `kMIDIPropertyDisplayName`. This is the native case: ProPresenter's device files name
  ports by exactly these names, so the three-way name matching collapses to one
  comparison (keep a fallback on `kMIDIPropertyName`). Network MIDI sessions and
  Bluetooth MIDI appear as ordinary endpoints once the user has set them up. Callbacks
  arrive on CoreMIDI's thread: hop to the main actor before touching show state.
- **RossTalk**: `NWConnection` to host:port over TCP, with a 3 s retry timer.
- **HTTP requests**: `URLSession` with `timeoutInterval = 10`. Note App Transport
  Security: plain `http://` to a device on the LAN is the normal case here, so the app
  needs `NSAllowsLocalNetworking` (and, for arbitrary http hosts an operator may type,
  `NSAllowsArbitraryLoads`, which App Review asks to be justified: say so to the
  maintainer).
- **Sandbox / App Store**: entitlements `com.apple.security.network.server` and
  `.client`. On iPadOS (and for Bonjour on macOS 15 and later, to check) the Info.plist
  needs `NSLocalNetworkUsageDescription` and `NSBonjourServices` listing
  `_proapiv1ws._tcp`; the first announcement or LAN connection raises the system's
  local-network prompt, and until it is allowed everything silently fails: show that
  state in the settings line of R4. Export compliance: AES is used; declare it under
  the standard exemption question (the maintainer's to answer).
- **Passwords**: the Linux app keeps them in plain settings. The Keychain is the native
  place; they are low-value shared secrets typed into phones, so either is defensible.
  Recommend the Keychain; never the log either way.

### On the iPad

Keep: the Remote's protocol and the announcing (a phone as the remote for an iPad is
the natural pair), and with it the picture routes (Part 03: no child process is possible
on iPadOS, so a low-QoS queue that is paused while something goes live). Keep MIDI in
with the MIDI Map through CoreMIDI: it is cheap there, and a Bluetooth or network MIDI
controller is a plausible way to run an iPad show. Carry out communication actions that
are already in a presentation (MIDI out comes with CoreMIDI; RossTalk and HTTP are a
socket and a URLSession call), but leave the making of such actions and most of the
Devices page to the Mac; a short page listing devices with Connect is enough. The
server stops when the app leaves the foreground: say so on the page rather than
pretending otherwise, and re-announce on return.

## 7. Building it again: Windows

- **Announcing**: Win32 `DnsServiceRegister` / `DnsServiceDeRegister` (dnsapi, Windows
  10 1809 and later; known) through CsWin32 or P/Invoke, with the TXT pair
  `path=/v1/ws`. `Windows.Networking.ServiceDiscovery.Dnssd.DnssdServiceInstance` is the
  WinRT road, but it wants to be bound to a WinRT `StreamSocketListener`, which the
  server will not be (to check). Collision behaviour of `DnsServiceRegister` (whether
  it renames or fails): to check on the machine; report whichever in the settings line.
  The Windows firewall will prompt on first listen: explain it in the settings text.
- **WebSocket**: if the server is Kestrel, `HttpContext.WebSockets.AcceptWebSocketAsync`
  on `/v1/ws` gives a `System.Net.WebSockets.WebSocket` (known) and handles ping/pong
  and fragments; then only R7 to R21 remain. If the server is a hand-written listener,
  port `FrameReader` and `frame` with their tests, or use
  `WebSocket.CreateFromStream(stream, isServer: true, ...)` after writing the 101 by
  hand (known).
- **Crypto**: .NET has no CTR mode and no SHA-512/256 (to check on the current .NET).
  CTR: `Aes` in ECB mode with no padding as the block function; encrypt the 16-byte
  counter, XOR, increment the counter as a 128-bit big-endian integer. SHA-512/256:
  implement as on Apple. Both are held by the vectors in `tst_proremote.cpp`
  (SP 800-38A F.5.5, including a 21-byte partial-block case).
- **MIDI**: the WinRT `Windows.Devices.Midi` API (`MidiInPort`, `MidiOutPort`,
  `DeviceWatcher` for hot-plug) is in every Windows 11 and needs no dependency (known).
  Windows MIDI Services (the new MIDI 2.0 stack and its SDK) is the newer road and
  brings network MIDI and loopback ports, but is a separate install and a dependency to
  agree: start with WinRT MIDI. Port names on Windows differ from a Mac's, so keep the
  Linux app's forgiving name matching and expect a workspace made on a Mac to show
  "Not here: <port>" until the operator re-ticks the ports. Message callbacks are not on
  the UI thread: marshal to the dispatcher.
- **RossTalk**: `TcpClient` / `Socket` with async connect and a 3 s retry.
- **HTTP requests**: one shared `HttpClient`, per-request 10 s cancellation.
- **Files**: `Devices.json` under the app's local settings folder, written to a temp
  file and moved over the old one (`File.Replace` / `File.Move` with overwrite).
- **Passwords**: DPAPI (`ProtectedData`) or the Credential Locker if not plain settings;
  same reasoning as on Apple.

## 8. Tests that hold it

**Unit, `tests/unit/tst_proremote.cpp`** (ports line for line; do these first):
- key = SHA-512/256 of the password, with the "abc" and empty-string vectors;
- seal/open against NIST SP 800-38A F.5.5 (AES-256 CTR), including a length that is not
  whole blocks; IV in front; a fresh IV each time; the wrong password opens to noise
  that is not a request; under 16 bytes opens to nothing;
- the handshake: RFC 6455's sample key -> `s3pPLMBiTxaQ9kYGzzhZRbK+xOo=`; what is and
  is not an upgrade (case, "keep-alive, Upgrade", missing key, version 8);
- frames written as RFC 6455's examples (short, masked, 16-bit and 64-bit lengths,
  close); frames read a byte at a time with a ping between two fragments; reserved
  bits, stray continuation, fragmented or long control frames -> 1002; too big -> 1009;
- a request read as the Remote sends it (id, chunked=true, queryKey with an escaped
  comma) and as the TCP/IP API has it (chunked member; string and array bodies; PUT;
  `chunked=false`; an escaped path; an object without a url; non-objects refused);
- answers and failures give the url back verbatim, members in order.

**Unit, `tests/unit/tst_communications.cpp`**:
- ProPresenter's device list read (UTF-16 XML in base64): MIDI with sources and
  destinations, RossTalk with address and port, a DMX device counted as skipped; empty
  list and non-JSON;
- the app's file: a list per workspace survives writing another's; the MIDI Map beside
  them; a map back at defaults leaves nothing in the file;
- `problemWith` for each kind; `commandText` with one and two ranges and a range past
  the end; `midiMessage` bytes (channel 0 as 1);
- `httpRequest`: joining base and path, a whole-address path, header override by case,
  the guessed Content-Type, an empty path, a refused method;
- ProPresenter's MIDI Note On and Custom Control described, then built again **equal
  byte for byte**; an unknown field on the action survives a change; bad channel refused;
- an HTTP action uses only ProPresenter's fields (no unknown fields), reads back as
  made, has four possible values on Method, and no Body/Header commands when there are
  none;
- the MIDI Map: 33 commands, 33 distinct default notes with 32 the highest, stored
  overrides, note -> command, Auto Fill, note names (0 C-2, 30 F#0, 60 C3, 127 G8).

**Scripted, `tests/ui/t/proremote.qml`** (about 25 checks): the Remote's settings rows
and status text; 404 on `/v1/ws` while off; the announcement appears under the Network
Name and is logged; three played Remotes (controller, observer, wrong password) over
real sockets: the 101 with the accept key and the API's headers, the welcome under each
password, streams answered at once with their url, a plain request, 400 for a stream of
what does not stream, 404 for what is not there, binary in -> binary out, bare
`version`, the observer answered reads and refused a trigger with 403 while nothing
goes live, the stranger answered nothing but kept connected, the log lines; a
controller's trigger takes a slide live with no answer (204), the output is looked at
for what is drawn, and both streams send again; a changed password closes the
controller with 1008 and keeps the observer; switching off drops the rest and leaves
the network.

**Scripted, `tests/ui/t/devices.qml`**: on a workspace prepared by `run.py` with a
ProPresenter device file (a MIDI device on the system's loopback port, a RossTalk
switcher, one unsupported kind) and a presentation carrying ProPresenter-written
actions: the offers, adding with ProPresenter's id and name, connecting; a RossTalk
stand-in TCP server and an HTTP stand-in server; an HTTP device made and saved in the
app's file; an HTTP action added through the menu and panel; then the show: slide 1's
note goes out to the loopback port, is heard back, is "Next Slide" by the map and takes
slide 2 live, whose Custom Control reaches the switcher as `CC 1:3`; slide 3's POST
reaches the web server under the base address with both headers, the body, and a JSON
content type; the log line with status and time; the MIDI Map's defaults, last note,
Auto Fill from 20, after which note 12 does nothing. `run.py` afterwards checks what
the system's own MIDI monitor heard and what the files hold.

No self-test picture or benchmark line is this part's own; the benchmark lines about
pictures of slides being made while slides change belong to Part 03.

**Good shared vectors** (plain data, the same for all three apps): the two key vectors;
the CTR vectors; the frame byte strings; the request JSON -> parsed fields table; the
three ProPresenter action byte strings (Note On, Custom Control, HTTP) as hex with their
described forms; the device-file sample; the MIDI Map table. A port should test in this
order: crypto vectors, frames, request reading, action bytes, then a played Remote
against the running app (the scripted test's sequence is the script).

## 9. Open questions and guesses

- Never tried with the real Remote app as of the last note on it; only with captured
  traffic replayed and a script. The first thing a port on a Mac beside a real phone
  can settle.
- With both passwords on, does ProPresenter send one welcome or two, and under which
  key? (R10.) What does it answer an observer who asks to operate? (R17, guessed 403.)
  What does it do to connected Remotes when a password changes? (R21.)
- What ProPresenter answers on `/v1/ws` with its Remote off (R6), and whether the real
  Remote ever asks for a picture over the WebSocket (R19).
- How the Remote ends a stream; the limit of 100 is the app's own.
- The settings' names, order and defaults for the Remote (R23).
- RossTalk's line ending (CR LF) and whether a switcher answers anything worth reading:
  what comes back is ignored. Untried against a real Ross switcher.
- What ProPresenter's Auto Reconnect really covers (R37); the order Auto Fill goes in
  (R53); what each MIDI Map command does in ProPresenter beyond its name (R54),
  especially whether the timeline commands mean the open presentation or the live one;
  what Bail to Logo does beside Clear to Logo.
- Whether ProPresenter keeps, drops or complains about an HTTP action (a communication
  action for a device it does not have) when it saves the presentation: expected to be
  kept, as an action whose device was deleted is, but not checked in ProPresenter.
- In ProPresenter's device file the RossTalk address was empty in the sample seen,
  though its window showed one: where ProPresenter keeps it is not known.
- Platform checks flagged above: whether one `NWListener` can serve HTTP and upgrade a
  WebSocket with the system's framing; CryptoKit / CommonCrypto / .NET having no
  SHA-512/256; `DnsServiceRegister`'s collision behaviour; the WinRT DNS-SD class's need
  of a WinRT listener; Bonjour and local-network keys on current macOS.
- A decision for the maintainer on Apple: arbitrary `http://` addresses in HTTP Requests
  need an App Transport Security exception that App Review asks about; and whether the
  Remote's passwords move to the Keychain.
