# Part 16: The API: ProPresenter's HTTP API, the app's own beside it, and MCP

Switched on in Settings, the app answers ProPresenter 7's own network API on a port of the
computer (50001 to begin with), so that a program made for ProPresenter (Bitfocus
Companion's module, ProPresenter Remote, a script) follows and operates the show here as it
would there: by the same paths, with the same JSON, with the same streams. Beside it, on the
same port and behind a switch of its own, is an API that is the app's own (`/sp/v1/`), which
makes and changes presentations, playlists and themes in the workspace's files, and the
same operations offered to an AI model as MCP tools (`/mcp`, and `SimplePresenter --mcp`).
The operator sees three switches, the addresses to give a client, two links to pages that
list each API, and lines in the log. The audience sees nothing of it but what a client does.

ProPresenter Remote's WebSocket, its encryption and the advertising on the network are
Part 17. The pictures of slides are drawn by Part 03's picture service; this part only
routes them. What a trigger or a clear does to the show is Part 04.

## 1. What it does: the rules

### The server and the wire

- **R1 [Pro]** The API is off until switched on, and while off no port is open and nothing
  of it is made (not the server, not the window's answerer). Settings, Network: **Enable
  Network**, **Network Name**, **Port** (default 50001, the port of ProPresenter's own
  documentation). The three settings and their names were the maintainer's answer on
  2026-10-17. The addresses a client reaches it at are shown (IPv4 addresses of interfaces
  that are up, running and not loopback).
- **R2 [Own]** A wrong port (outside 1..65535) or one in use does not stop the app: the
  settings say why (`problem`), and the log has a `PROBLEM` line ("The API is not
  listening: port N is in use by another program: choose another.").
- **R3 [Pro]** It listens on every address of the computer (IPv4 and IPv6 any-address) and
  answers anyone, with no password, and any web page open in a browser on the network
  (CORS, R9). ProPresenter does the same.
- **R4 [Own]** It speaks HTTP/1.x with a parser of its own (`httpapi::Parser`,
  `src/httpapi.cpp`): a request line of three parts whose third starts `HTTP/1.`; headers
  kept by lower-cased name; the path percent-decoded (a `+` stays a plus) and also kept
  raw; the query split on `&` and `=` and decoded. Limits: head at most 16 * 1024 bytes
  (else 431), body at most 1024 * 1024 bytes (else 413), a body only by `content-length`
  (a request with `transfer-encoding` is 400), a bad request line or header line is 400.
  After any of those the answer is sent with `connection: close` and nothing more is read.
- **R5 [Own]** `Expect: 100-continue` is answered `HTTP/1.1 100 Continue\r\n\r\n` once per
  request whose body has not come yet (curl sends it with a body over a kilobyte and
  otherwise waits a second).
- **R6 [Own]** Keep-alive: HTTP/1.1 stays open unless `connection: close`; HTTP/1.0 only
  with `connection: keep-alive`. Pipelined requests are answered in turn.
- **R7 [Own]** At most 64 clients at once (the 65th is aborted, and the log says so once
  per filling); a client that is not a stream and sends nothing for 120 s is let go; a
  client (stream or not) with more than 8 * 1024 * 1024 bytes written and unread is let go;
  whatever a client sends down a connection that has become a stream is read and thrown
  away. These are the app's own numbers (review of 2026-11-06): what ProPresenter allows is
  not known. Companion keeps one connection for requests and one for its stream and makes
  them again if they close.
- **R8 [Pro]** Response headers are written in lower case. Every response has `vary:
  Origin, Access-Control-Request-Method, Access-Control-Request-Headers`, a `date`, and
  `content-length` (a 204 has none). `content-type` only with a body.
- **R9 [Pro]** CORS: a request with an `Origin` has it given back in
  `access-control-allow-origin`. `OPTIONS` is answered 200 with
  `access-control-allow-methods: GET, OPTIONS, PUT, HEAD, TRACE, DELETE, CONNECT, PATCH,
  POST`, the asked headers echoed in `access-control-allow-headers`, and `content-length:
  0`. Seen of a ProPresenter 21.4 on 2026-10-17.
- **R10 [Pro]** A JSON body of a `/v1/` response is followed by CR LF CR LF, which
  `content-length` counts ("so a client can parse out complete JSON responses if they are
  split across chunks": the maintainer). `/version` has none. Seen on the wire.
- **R11 [Pro]** Anything not known (a path, a method for a path, an id, an index) is 404
  with an empty body. A body that is not what a route takes is 400, empty.
- **R12 [Pro/Own]** Statuses the window's answerer gives: 200 with data; 204 for something
  done (what operates the show answers nothing); 400; 404; 500 for something the app could
  not do; and the server answers 503 while there is no answerer. That operating routes
  answer 204 is as ProPresenter was seen to answer its GET triggers; that the PUTs do is a
  **[GUESS]** (comment in `qml/HttpApiControl.qml`, timers' PUT).
- **R13 [Pro]** `GET /version` (not under `/v1/`; `/v1/version` is 404) answers `{name,
  platform, os_version, host_description, api_version: "v1"}`. **[Own]** `name` is the
  Network Name or the computer's name; `platform` is `"linux"`; `host_description` is
  `"SimplePresenter <version>"`: the app does not pretend to be ProPresenter, and Companion
  only shows the words.
- **R14 [Own]** JSON is written compactly with an object's keys in alphabetical order and a
  whole number with no `.0` (ProPresenter writes its own key order and `1.0`): the same to
  anything that reads JSON. A port need not match either order.

### Routes and ids

- **R15 [Pro]** A route is a method and a pattern under `/v1/` whose parts in braces stand
  for something (`presentation/{uuid}/{index}/trigger`). The route for a request
  (`httpapi::match`): same number of parts, every literal part equal; where several fit,
  the one whose parts are literal words wins at the first place they differ
  (`presentation/active/trigger` over `presentation/{uuid}/trigger`). Implemented as a list
  of booleans per candidate (true = literal), compared lexicographically, greatest wins.
- **R16 [Pro]** An id in a path names a thing by its UUID, then by its name, then by its
  index from 0: "order of interpretation and search priority" in ProPresenter's own words
  for it. `httpapi::resolve`: UUIDs compared without regard to case or braces; a name must
  match exactly; an index must be a whole number within the list. A playlist id may also be
  a path of names through folders (`Folder/Playlist`, the slash sent as `%2F`), and by
  index it is among those in no folder (`playlistOf`, `binOf` in HttpApiControl.qml).
- **R17 [Pro]** Nearly everything is named in answers by an id object `{uuid, name,
  index}`. The index for "not in a list" is 4294967295 (seen as the active presentation's
  own index). A colour is `{red, green, blue, alpha}`, each 0 to 1.
- **R18** The table of routes is section 1a below. Every GET that ProPresenter's
  documentation gives `chunked` to (48 of them) is in the table whether or not the app has
  anything behind it, so that a client asking for many at once in `status/updates` is not
  refused for one of them. Two routes are in the table and answer only 404
  (`httpapidoc::unanswered`): `GET presentation/chord_chart/updates` and `DELETE
  transport/{layer}/auto_advance`.
- **R19 [Own]** Whether a route operates the show (`httpapi::operates`), which decides what
  a Remote's observer may ask (Part 17) and what the doc page describes as 204: every PUT,
  POST and DELETE but `status/updates`; and the GETs whose last word is one of trigger,
  focus, clear, play, pause, next, previous, go_to_end, auto_advance; and
  `clear/layer/{layer}`, `timers/{operation}`, `timer/{id}/{operation}`,
  `timer/{id}/increment/{time}`, the two skips, `stage/screen/{id}/layout/{layout_id}`,
  `capture/{operation}`, and anything ending `/timeline/{operation}`. (By that rule `GET
  transport/{layer}/auto_advance`, which here only reports whether a Go To Next timer is
  waiting, counts as operating.)

### Streams

- **R20 [Pro]** A GET that streams, asked with `?chunked=true` (present and not `false` or
  `0`), is answered 200 with `transfer-encoding: chunked`, `content-type:
  application/json`, and the connection stays open. Each chunk is one whole answer: the
  JSON followed by CR LF CR LF. One is sent at first and again each time the answer would
  be different. If the first evaluation is not 200, that status is sent and no stream
  starts.
- **R21 [Pro]** `POST /v1/status/updates` with a body that is a JSON array of strings, each
  a bare path of a GET that streams (`"status/slide"`, not `"/v1/status/slide"`, no query),
  streams them all: 200, `transfer-encoding: chunked`, `connection: close`, `content-type:
  application/octet-stream`; each chunk is `{"url": <the path as asked>, "data": <its
  answer>}` followed by CR LF CR LF, with `url` written before `data`. Each path is sent
  once at first (those that evaluate to 200) and again when it changes.
  `timer/system_time` is sent first and every second whatever was asked (ProPresenter was
  seen to do so; Companion uses it as its heartbeat). `presentation/current` is taken as
  `presentation/active`. A body that is not such an array, or names a path that does not
  stream, is 400 with nothing and the connection closed.
- **R22 [Own]** When a stream is looked at again. The window calls `HttpApi.changed()`
  whenever anything the API reports may have changed; the calls are coalesced into one
  pass on the next turn of the event loop; in the pass every watched path of every stream
  is evaluated, written as JSON, and sent only if its bytes differ from what was last sent
  for it. Routes marked `clocked` (timers, the clock, a video's time, timelines, capture
  status) are looked at every 250 ms by a timer that runs only while some stream watches a
  clocked route. With no stream open `changed()` returns at once, and the window does not
  even connect the signals that call it (`following`, R25).
- **R23 [Own]** `timer/system_time` is seconds since 1970 as a whole number
  (ProPresenter's, seen) and is answered by the server itself, as `/version` is.

### Who answers, and the cost

- **R24 [Own]** Everything else is answered by the operator window: while the API listens,
  the window loads `HttpApiControl.qml`, which gives the server one function,
  `handle(route, params, query, body)`, called with the route's pattern (with `#PUT`,
  `#POST` or `#DELETE` after it for those methods), and returning `{status, data}` or
  nothing (404). What it reports it reads where the window and the show keep it; what it
  does it does with the window's own functions, the ones its buttons and keys use
  (`goLiveIn`, `step`, `clearSlide`, `setProp`, `Timers.start`, ...). So a client operates
  the show exactly as the person at the window would, and through `Show` (Part 04). The
  JSON shapes are made in plain C++ with unit tests (`httpapijson`, `httpapifiles`).
- **R25 [Own]** The API switched on with no client must cost a click nothing. Two things
  were needed (2026-11-13): the answerer keeps no property bound to the live or open
  presentation (it reads them through functions when asked), and its signal connections
  are enabled only while a stream is open. See section 4.
- **R26 [Own]** No request reads the whole library on the app's thread per request: a
  presentation's UUID is read from the first bytes of its file and cached until the file
  changes; a presentation by UUID is found in an index of all libraries built once and
  again only when the libraries change or a UUID is missing from it (at most every 10 s);
  `presentation/{uuid}` as JSON is cached per file until the file changes.
- **R27 [Own]** A route that answers with a picture of a slide does none of the drawing on
  the app's thread: the answerer says only which file, arrangement and cue; the picture
  service (Part 03) draws it elsewhere and the request is answered when it comes; the
  client's later requests on that connection wait meanwhile. `quality` is the longer side
  in pixels (400 unless asked, 16..1920: the bounds are a **[GUESS]**),
  `thumbnail_type=png` or an `accept` header asks for PNG, else JPEG. While something goes
  live the picture service is held still for `min(3000, 1000 * longest transition + 500)`
  ms.
- **R28 [Own]** The log (`network`) says: listening and at which addresses; stopped; each
  stream started ("<peer> streams a, b, c") and ended; every request that is not a
  streaming route and not `/version`, as "<METHOD> <path> from <peer>: <status>". What
  only reads the show and can be streamed is not logged, as a client may ask often.

### Where it is knowingly not quite ProPresenter's

- **R29 [Pro, the maintainer]** `look/current` is the live look with an id of its own, not
  the id of the saved look it was made from (the maintainer maintains the Companion module
  for this API and knows it first-hand). Its name is that of the saved look it came from.
- **R30 [Own]** ProPresenter's UUIDs for libraries are not in the workspace folder, so each
  library gets one made from its name, the same every time (`httpapijson::libraryUuid`).
  ProPresenter's documentation prefers a library by name anyway.
- **R31 [Own]** The app's list of slides leaves disabled cues out, so `{index}` can differ
  from ProPresenter's in a presentation that has one; `presentation/{uuid}` lists every cue,
  disabled ones too, marked.
- **R32 [GUESS]** A presentation triggered from a library or a playlist goes live without
  the window opening it (ProPresenter's `focus` paths are for that). Triggers on
  `playlist/focused` and `presentation/focused` act in the window. Told in the README;
  not confirmed.
- **R33 [GUESS]** `trigger/next` and `trigger/previous` do what the arrow keys do here
  (they stay in the presentation). `status/slide` gives an empty current slide while the
  slide layer is cleared; the next slide is still given.
- **R34 [GUESS]** Smaller shapes: a countdown-to-time as seconds from midnight; a timer's
  time with a minus when overrun; `timer/video_countdown` as `H:MM:SS` (one figure of
  hours, as seen; the documentation's example has two); `video_inputs` entries as `{id}`;
  capture's `audio_routing` outer list as the capture's channels; an RTMP `encoding` as a
  codec name. Each is marked in `src/httpapijson.h` or HttpApiControl.qml.
- **R35 [Own]** Transport: every layer can be asked what plays on it, but only the
  `presentation` layer's video can be played, paused and moved through.
- **R36 [Own, decided]** Not done: ProPresenter's TCP/IP form of the API and server-sent
  events (the maintainer: HTTP alone is fine). ProPresenter's own routes that make, change
  or delete things in files are not built, except `PUT timer/{id}` and `PUT
  timer/{id}/{operation}` (Companion's Timer Set sends the latter; 2026-11-07).

### The pages that list the API

- **R37 [Pro]** `GET /v1/doc` is 302 to `/v1/doc/index.html`; `/v1/doc/` and a file not
  there are 404; the page is Swagger UI; beside it `swagger.json` is not JSON but one line
  of JavaScript, `var openapi_spec = {...};`, sent as `application/json`. Seen of a
  ProPresenter 22 on 2026-11-17.
- **R38 [Own, the maintainer]** The description is made here from the table of routes and
  lists only what the app answers ("only document the API endpoints that we implemented").
  Every word of every summary is the app's own (`httpapidoc::summaries`); nothing is copied
  from ProPresenter's documentation, whose text is Renewed Vision's. The headings are
  ProPresenter's names for the parts of its API. A route added to the table without a
  summary fails a unit test, and so does a summary for a route the answerer has no `case`
  for.
- **R39 [Own]** `/sp/v1/doc/index.html` is the same page for the app's own API, held as
  close as that API (R43). Both pages come wholly from the app (no internet). `asScript`
  escapes U+2028, U+2029 and `</` so the JSON is safe as a script.

### The app's own API, `/sp/v1/`

- **R40 [Own]** Nothing of it is under ProPresenter's `/v1/`. Names are lower case with
  underscores; a colour is `#rrggbb` or `#rrggbbaa` (alpha last, as a web page writes it;
  taken also as `#rgb` or a CSS name); lengths are in the slide's own units; an error is a
  status and `{"error": why}` in words a person or a model can act on.
- **R41 [Own]** One table (`extendedapi::operations()`, 48 operations) says what there is.
  Three things are generated from it and so cannot differ: the routes (`match`), the
  OpenAPI 3.1 description (`GET /sp/v1/openapi.json`), and the MCP tools (44: every
  operation but `get_openapi`, `list_libraries`, `list_themes`, `list_playlists`). A fourth
  thing is held to it by a unit test: the page `docs/features/extended-api.md`, which the
  app also carries as a resource and serves (`GET /sp/v1/reference`, `?topic=`).
- **R42 [Own]** An operation: `name` (the MCP tool's name and the operationId), `method`,
  `pattern`, optionally a `themePattern` (the same operation on a theme's slide), `kind`
  (Read, Change, Remove), `title`, `description`, `fields` (each `name`, `where`: path,
  query or body, `type`, `required`, `description`, `items`, `choices`), and `tool`.
  Matching is as R15 but on the raw path, each part percent-decoded after the split, so
  that a part may hold a slash as `%2F` (a theme in a folder). A known path asked with the
  wrong method is 405 with `allow` and an error body; an unknown path is 404 with an error
  that points to `openapi.json`.
- **R43 [Own, GUESS at what is wanted]** Who may ask (`extendedapi::refusal`), checked in
  this order: (1) switched off -> 404, as a path with nothing at it; (2) the asker is not
  this computer and "From Other Computers" is off -> 403; (3) the `Host` header is not one a
  local network could give this computer -> 403; (4) the `Origin` is a web page from
  elsewhere -> 403. "This computer" is a loopback peer or a peer address that is one of the
  computer's own. Host allowed: empty; any IP literal; `localhost` or `*.localhost`; the
  machine's name, its first label, or that label with a local ending; one word; a name
  ending `.local`, `.lan`, `.home`, `.home.arpa`, `.internal`, `.localdomain`,
  `.localhost`. Origin allowed: none; an IP that is loopback or one of the computer's own;
  a loopback or machine name; and only with the network opened, a private, link-local or
  unique-local IP or a local name. `Origin: null` is always refused. A refused request does
  not get its Origin echoed. This is the guard against a page on the internet reaching the
  API through a browser here, and against DNS rebinding, which MCP's specification asks
  for. The maintainer has not confirmed any of it.
- **R44 [Own]** Statuses: 200 with what was asked for or what is now so; 201 for a POST
  whose name starts `create_`, `add_` or `duplicate_`; 400 what cannot be understood; 404
  what is named but not there (in the path or the body); 409 what is in the way (a taken
  library name; a file open in the window's editor); 403 who may not ask; 405; 500; 503
  while the app is not ready.
- **R45 [Own]** How a change is made (`src/extendedapirun.h`): only by the app's own ways
  of changing files (the functions the window's buttons use, and the same plain rules:
  Parts 01 and 13). One request is one change to a file: the request works on a copy of the
  presentation's file in a folder of its own, each step reading and writing the copy, and
  only when every step has gone well does the copy take the file's place in one step. A
  request that fails part way leaves the file exactly as it was; one that changes nothing
  writes nothing (`elementChanges` drops what is the same as the element has). A request is
  checked whole before any part of it is done.
- **R46 [Own]** Never losing what was there: before a file is changed a copy of it as it
  was is kept with the editor's own copies ("before the API"), the newest twenty of each
  file: always when the file is not as the API itself last left it (a hash of the file is
  remembered after each request), otherwise at most once in ten minutes. A presentation or
  a theme deleted goes to the computer's Trash. A playlist removed is gone from the
  playlists' file, of which the copy is whole.
- **R47 [Own]** A presentation or theme open in the window's editor is the editor's (it
  writes the whole file at each change): a request to change it is 409 and says why
  (`busy`).
- **R48 [Own]** After a change the window is told (`presentationChanged`,
  `presentationRenamed` with `renaming` held around it, `themesChanged`, `did`) and reads
  again; a presentation on the output stays as it is there until a slide of it is next
  shown. Changes are made on the app's own thread, so a playing video may miss a frame: it
  is for setting a service up, not for the middle of one.
- **R49 [Own]** Changes (not reads) are logged with who asked: "<METHOD> <path> from
  <peer>: <status>", or "MCP <tool> from <peer>: <status>"; refusals too, with the reason.

### MCP

- **R50 [Own]** MCP is the protocol alone in plain code (`src/mcp.cpp`): a message in, a
  message out, and a function it is given to carry a tool out with. Tools only: no
  resources, prompts, sampling, logging, subscriptions, sessions or streams; every answer
  is one JSON object on one line.
- **R51** Two eras are answered ("dual-era"), read from the specification's pages on
  2026-11-17. **Modern, 2026-07-28**: no `initialize`; every request carries
  `params._meta["io.modelcontextprotocol/protocolVersion"]` and
  `["io.modelcontextprotocol/clientCapabilities"]`; `server/discover` answers
  `{resultType: "complete", supportedVersions, capabilities: {tools: {}}, _meta serverInfo,
  instructions, ttlMs: 3600000, cacheScope: "public"}`; `tools/list` and `tools/call`
  results carry `resultType` and `_meta` serverInfo; over HTTP the headers
  `MCP-Protocol-Version`, `Mcp-Method` and (for `tools/call`) `Mcp-Name` must be there and
  agree with the body (a non-ASCII value as `=?base64?...?=`). **Legacy, 2025-11-25,
  2025-06-18, 2025-03-26, 2024-11-05**: `initialize` (answers the asked revision if it is
  one of these, else the newest), `ping`, `tools/list`, `tools/call`; a batch (a JSON array)
  is answered as an array. A request with none of the modern `_meta` is legacy.
- **R52** Errors: -32700 not JSON (HTTP 400); -32600 not a JSON-RPC 2.0 request (400);
  -32601 method not found (HTTP 404 modern, 200 legacy); -32602 invalid params (unknown
  tool, arguments not an object, modern `_meta` without capabilities; 400 modern); -32020
  header mismatch (400); -32022 unsupported protocol version with `data: {supported,
  requested}` (400). A notification (no id) and a stray result are 202 with no body. That
  a modern header with a body lacking the modern `_meta` is -32020 is a **[GUESS]**.
- **R53 [Own]** A tool's result is `{content: [{type: "text", text}], isError}`: the
  operation's answer as compact JSON text; "Done." for an answer with no data; the
  reference as its own text; or, for a status outside 200..299, the `error` words with
  `isError: true`, so that the model can put it right. An unknown tool is a protocol error,
  not a tool's.
- **R54 [Own]** Tool arguments are the operation's fields; `mcp::sorted` puts each into
  the path, the query or the body. An operation with a `themePattern` takes `presentation`
  or `theme`, exactly one. A whole number given for a path part is taken as its text.
  Annotations: `readOnlyHint` for Read; `destructiveHint` for a change that is not a
  create/add/duplicate; `idempotentHint` for reads and for changes that are neither
  additive nor `format_text`; `openWorldHint: false`.
- **R55 [Own]** HTTP form: `POST /mcp` on the API's port (any other method is 405 with
  `allow: POST`), behind the same switch and the same refusal rule as `/sp/v1/`.
- **R56 [Own]** stdio form: the app started as `SimplePresenter --mcp` opens no window, no
  log and no workspace. It reads one JSON message a line from standard input and writes one
  a line to standard output (nothing else goes there; the rest to standard error), lists
  the tools by itself, and carries a tool out by one HTTP request to the running app's
  `/sp/v1/` at 127.0.0.1 and the port in the app's settings (key `networkPort`), or where
  `--mcp-api <address>` says. It ends when standard input closes. If the app cannot be
  reached, the tool's answer says what to switch on. Because each tool call is one request
  to the API, the two forms cannot differ.

### 1a. The table of ProPresenter's routes answered

Taken from `httpapi::routes()` in `src/httpapi.cpp` on 2026-12-04. S = streams (takes
`chunked`, may be named in `status/updates`); C = streams and clocked; P = picture.
Unmarked GETs answer once. All are under `/v1/` but `version`.

- `GET version`
- Status: S `status/layers`, S `status/slide`, S `status/screens`, S
  `status/audience_screens` (+PUT), S `status/stage_screens` (+PUT), `POST status/updates`
- Presentations: S `presentation/active`, S `presentation/focused`, S
  `presentation/slide_index`, C `presentation/active/timeline`, C
  `presentation/focused/timeline`, `presentation/{active|focused|{uuid}}/timeline/{operation}`,
  S `presentation/chord_chart/updates` (404), `presentation/{uuid}`; for each of `active`,
  `focused`, `{uuid}`: `/trigger`, `/next/trigger`, `/previous/trigger`, `/{index}/trigger`,
  `/group/{group_id}/trigger`, and (not for `focused`) `/focus`; `presentation/next/focus`,
  `presentation/previous/focus`
- Pictures: P `presentation/{uuid}/thumbnail/{index}`, P
  `playlist/{playlist_id}/{index}/thumbnail/{cue_index}`, P
  `playlist/active/presentation/{index}/thumbnail/{cue_index}`, P
  `playlist/active/announcement/{index}/thumbnail/{cue_index}`
- Triggers: `trigger/next`, `trigger/previous`, `trigger/media/next`,
  `trigger/media/previous`, `trigger/audio/next`, `trigger/audio/previous`
- Libraries: `libraries`, S `library/{library_id}`,
  `library/{library_id}/{presentation_id}/trigger`,
  `library/{library_id}/{presentation_id}/{index}/trigger`
- Playlists: S `playlists`, `playlist/{playlist_id}`, S `playlist/{playlist_id}/updates`,
  S `playlist/active`, S `playlist/focused`, `playlist/focused/next`,
  `playlist/focused/previous`, C `playlist/focused/{index}/timeline`,
  `playlist/focused/{index}/timeline/{operation}`,
  `playlist/{playlist_id}/{index}/timeline/{operation}`; for each of `focused`,
  `{playlist_id}`: `/trigger`, `/next/trigger`, `/previous/trigger`, `/{index}/trigger`,
  `/{index}/{cue_index}/trigger`; `playlist/{playlist_id}/focus`, `playlist/next/focus`,
  `playlist/previous/focus`; for each of `playlist/active/presentation` and
  `playlist/active/announcement`: `/focus`, `/trigger`, `/{index}/trigger`,
  `/{index}/{cue_index}/trigger`, C `/{index}/timeline`, `/{index}/timeline/{operation}`
- Announcements: S `announcement/active`, S `announcement/slide_index`, C
  `announcement/active/timeline`, `announcement/active/timeline/{operation}`,
  `announcement/active/trigger`, `/next/trigger`, `/previous/trigger`, `/{index}/trigger`,
  `announcement/active/focus`
- Clearing: `clear/layer/{layer}` (audio, props, messages, announcements, slide, media,
  video_input), `clear/groups`, `clear/group/{id}`, `clear/group/{id}/trigger`
- `groups`; S `looks`, S `look/current`, `look/{id}`, `look/{id}/trigger`; S `macros`,
  `macro/{id}`, `macro/{id}/trigger`, S `macro_collections`, `macro_collection/{id}`;
  `masks`, `mask/{id}`
- For each of `media` and `audio`: S `<kind>/playlists`, `<kind>/playlist/{playlist_id}`,
  S `.../{playlist_id}/updates`, S `<kind>/playlist/active`, S `<kind>/playlist/focused`;
  for each of `active`, `focused`, `{playlist_id}`: `/trigger`, `/next/trigger`,
  `/previous/trigger`, `/{media_id}/trigger` (audio: `/{id}/trigger`);
  `<kind>/playlist/{playlist_id}/focus`, `/active/focus`, `/next/focus`, `/previous/focus`
- Messages: S `messages`, `message/{id}`, `POST message/{id}/trigger` (body: the words of
  its text tokens, optional), `message/{id}/clear`
- Props: S `props`, `prop/{id}`, `prop/{id}/trigger`, `prop/{id}/clear`, S
  `prop_collections`, `prop_collection/{id}`
- Stage: S `stage/screens`, S `stage/layouts`, S `stage/layout_map` (+PUT),
  `stage/screen/{id}/layout`, `stage/screen/{id}/layout/{layout_id}` (sets it), S
  `stage/message` (+PUT a JSON string, +DELETE)
- Timers: S `timers`, C `timers/current`, `timers/{operation}`, `timer/{id}`,
  `timer/{id}/{operation}` (start, stop, reset), `PUT timer/{id}`, `PUT
  timer/{id}/{operation}`, `timer/{id}/increment/{time}`, C `timer/system_time`, C
  `timer/video_countdown`
- Transport: S `transport/{layer}/current`, C `transport/{layer}/time` (+PUT seconds),
  `transport/{layer}/play`, `/pause`, `/skip_forward/{time}`, `/skip_backward/{time}`,
  `/go_to_end` (`?time=` seconds before the end), `transport/{layer}/auto_advance` (GET
  reports; DELETE is 404)
- Capture: C `capture/status`, `capture/settings` (+PUT), `capture/encodings/{type}`
  (disk, rtmp, resi), `capture/{operation}` (start, stop)
- Video inputs: `video_inputs`, `video_inputs/{id}/trigger`

Remember that many of ProPresenter's GETs do things. When trying a port against a real
ProPresenter, ask only for state.

### 1b. The app's own operations (48)

Workspace: `get_workspace` GET workspace; `get_reference` GET reference; `get_openapi` GET
openapi.json (no tool); `list_libraries` GET libraries (no tool); `create_library` POST
libraries; `list_presentations` GET library/{library}; `search_presentations` GET search.
Presentations: `create_presentation` POST library/{library}/presentations;
`get_presentation` GET, `update_presentation` PATCH, `delete_presentation` DELETE
presentation/{presentation}; `duplicate_presentation` POST .../duplicate; `apply_theme`
POST .../theme; `format_text` POST .../format; `update_group` PATCH and `delete_group`
DELETE .../group/{group}; `set_arrangement` PUT and `delete_arrangement` DELETE
.../arrangement/{arrangement}; `update_timeline` PATCH .../timeline. Slides: `add_slides`
POST .../slides; `get_slide` GET, `update_slide` PATCH, `delete_slide` DELETE
.../slide/{slide}; `duplicate_slide` POST .../slide/{slide}/duplicate. Elements (also on
`theme/{theme}/slide/{slide}/...`): `add_element` POST .../elements; `update_element`
PATCH and `delete_element` DELETE .../element/{element}. Actions: `add_action` POST
.../slide/{slide}/actions; `update_action` PATCH and `delete_action` DELETE
.../action/{action}. Themes: `list_themes` GET themes (no tool); `create_theme` POST
themes; `get_theme` GET and `delete_theme` DELETE theme/{theme}; `add_theme_slide` POST
theme/{theme}/slides; `update_theme_slide` PATCH and `delete_theme_slide` DELETE
theme/{theme}/slide/{slide}. Playlists: `list_playlists` GET playlists (no tool);
`create_playlist` POST playlists; `get_playlist` GET, `update_playlist` PATCH,
`delete_playlist` DELETE playlist/{playlist}; `set_playlist_items` PUT and
`add_playlist_items` POST playlist/{playlist}/items; `update_playlist_item` PATCH and
`delete_playlist_item` DELETE playlist/{playlist}/item/{item}. Media and targets:
`list_media` GET media; `list_action_targets` GET action_targets. (`get_slide` also has the
theme path.) The fields and words of each are in the table in `src/extendedapi.cpp`; do
not retype them, export them (section 6).

## 2. ProPresenter's files it reads and writes

ProPresenter's part of the API reads almost nothing itself: its answers are made from what
the window and the show already hold. The exceptions: `presentation/active` and
`presentation/{uuid}` read the presentation's file for its groups, cues (disabled too) and
arrangements (`httpapifiles::presentation`, cached per file until it changes);
`presentationUuid` reads the UUID from the start of a `.pro` file, where ProPresenter
writes it after the application-info, falling back to the whole file; a trigger of a
presentation that is not open loads it as the window would. It writes one thing: `PUT
timer/{id}` goes through `Timers.configure` (Part 05) into ProPresenter's timers file.

The app's own API writes presentations (`.pro` in a library folder), the playlists' file,
themes (their folders under Themes) and library folders, always through the functions and
rules of Parts 01 and 13: the whole file parsed, only the fields the change is about
altered, the whole written back, unknown fields kept. It reads `list_action_targets`
through ProPresenter's own routes (the server gives ExtendedApi a function that evaluates
`timers`, `macros`, `looks` and so on with the window's answerer). The traps are those of
Part 01, and one of this part's own: a rename is the one step done after the rest of a
request, and the window's lists are held (`renaming`) between the file having its new name
and the window being told.

## 3. How the Linux app does it

| File | What it holds |
| --- | --- |
| `src/httpapi.h/.cpp` | The wire rules with nothing of the network in them: `Parser`, `head`, `json`, `chunk`, `common`, the table `routes()`, `match`, `updatesPath(s)`, `resolve`, `operates` |
| `src/httpapiserver.h/.cpp` | `HttpApi`, a QML singleton: the listener, clients, limits, streams, `evaluate` (calls the window's handler), pictures, the Remote's WebSocket (Part 17), `respondOwn` (the app's own paths and MCP), `respondDoc` |
| `src/httpapijson.h/.cpp` | ProPresenter's JSON shapes made from the app's maps: id, colour, slide status, slide index, libraries, playlist tree, timers, look, prop, message, clear group, macro, video input, bin tree and items, video countdown |
| `src/httpapifiles.h/.cpp` | Shapes read from files and cached: a presentation, its UUID, a library's items, a playlist's items |
| `src/httpapidoc.h/.cpp` | Summaries for every answered route, headings, `unanswered()`, the OpenAPI 3.0.3 description of ProPresenter's part, `asScript`, the doc folder's files |
| `src/apidoc.html` | The one page both doc addresses serve; it loads Swagger UI and `swagger.json` |
| `third_party/swagger-ui/` | Swagger UI's release as it comes (bundle, css, LICENSE, NOTICE; Apache-2.0), never edited; agreed by the maintainer 2026-11-17 |
| `qml/HttpApiControl.qml` | The window's answerer `handle()`: one `case` per route; the change signals that call `HttpApi.changed()`; the bindings that give `ExtendedApi` the catalog, groups, busy files and search |
| `src/extendedapi.h/.cpp` | The table of operations, `match`, `methodsOf`, `pathOf`, `inputSchema`, `openApi`, sections, and who may ask (`refusal`, `originAllowed`, `hostAllowed`) |
| `src/extendedapijson.h/.cpp` | The API's JSON made from the app's maps by rule, both ways: `snake`/`camel`, colours, words for enumerations, `format`, `paragraphs`, `element`, `elementChanges`, `slide`, `presentation`, playlist rows, `error` |
| `src/extendedapirun.h/.cpp` | `ExtendedApi`, a QML singleton that carries each operation out on the open workspace's files (the working copy, the kept copies, the Trash, `busy`) |
| `src/mcp.h/.cpp` | MCP as plain rules: `handle`, `tools`, `sorted`, `toolResult`, `headerValue`, the versions |
| `src/mcpstdio.h/.cpp` | `--mcp`: the line loop, and a small blocking HTTP client that asks the running app |

Flow of a request. Bytes come on a socket on the app's own thread (the one that draws;
there is no other thread in this part). `Parser::feed` yields whole requests.
`HttpApi::respond`: the app's own paths first (`extendedapi::own` -> `respondOwn`:
refusal, OPTIONS, the doc page, `/mcp` -> `mcp::handle`, else `extendedapi::match` ->
`ExtendedApi::answer`); then OPTIONS; then `/v1/ws` (Part 17); then `/v1/doc`; then
`httpapi::match`. A picture route goes to the picture service and is answered later.
`status/updates` and a chunked GET start a stream. Otherwise `evaluate` calls the window's
JavaScript function with plain values and gets `{status, data}` back, and `send` writes
head and body in one write.

What crosses to QML: the pattern as a string, the path parts and the query as maps, the
body as a string; back, a status and a plain value. The shapes go back through C++
(`HttpApi.id()`, `HttpApi.look()`, ...) so that they have unit tests.

What runs on the drawing thread: all of it, deliberately small. Kept off it: drawing
pictures (another process), and anything while no client asks. The app's own API also
runs there and writes files there (R48); that is accepted and said in its page.

## 4. Why it is the way it is

- **2026-10-17/18, the first round (released as 0.99).** The maintainer asked for the API
  "that the ProPresenter desktop application itself vends", HTTP only, plain JSON, chunked
  streams, and chose "read + control" first: every state request and stream the app can
  answer and everything that operates the show; what edits files, and thumbnails, later.
  The wire details in R8 to R11, R20 and R21 were found by asking a real ProPresenter 21.4
  for state only. Its specification then had 205 paths and 242 operations, 48 GETs taking
  `chunked`.
- **Own server, not a library's.** A hand-written HTTP/1.1 on a TCP listener because Qt's
  HTTP server module would have been a new dependency, and because the quirks (the
  trailing CR LF CR LF counted in the length, the chunk-per-answer streams, later taking a
  connection over for the Remote's encrypted WebSocket) want the bytes in hand anyway.
- **The window answers.** The alternative, a second model of "what is open and live" for
  the API, would drift from the window. One answerer made of the window's own functions
  cannot. The price is that the answerer must cost nothing when idle (next item).
- **2 ms a click, 2026-11-13.** With Enable Network on and no client, the work in each
  slide click over a video measured 4.8 ms against 3.0 with the API off. Cause: two
  properties of the answerer bound to the live and the open presentation (`property var
  activeDocument: Show.atSlide ? window.liveDocument : null`), re-evaluated at every slide
  change, handing a whole presentation through a `property var`. Fix: make them functions
  read when asked (2.8 ms after). Disabling the answerer's twenty-odd signal connections
  made no difference to that measurement; they are gated on `following` anyway, so that no
  script runs for nobody. The platform-neutral lesson: an API layer must not observe the
  show; it reads on demand, and subscribes only while a stream is open.
- **Change detection by bytes.** No per-route "what changed" logic: any change anywhere
  re-evaluates the watched paths once and compares the JSON. Simple, and exact (a client
  never gets a chunk that says the same thing). It costs evaluation per change per watched
  path, which is why everything behind a stream must be cached or in memory (R26).
- **The picture requests, 2026-11-13.** A phone leafing through a presentation asks for a
  picture of every slide by the presentation's UUID, a dozen a second. Looking through
  every file of the libraries for each held up a video and made garbage that slowed the
  clicks after it: hence the UUID index and the per-file UUID cache (R26), and the drawing
  in another process held still at slide changes (R27).
- **Limits, 2026-11-06 (0.124).** A read-only security review found that one client could
  grow the app's memory and hold connections without limit (requests sent down a stream's
  connection were kept; answers were written with no check on what was unread; no cap on
  clients; no idle timeout). R7 is the fix. A connection costs a file descriptor, and a
  few hundred held would stop the app opening a video.
- **Timer PUT, 2026-11-07.** Companion's Timer Set sends `PUT timer/{id}/{operation}` with
  the timer's new shape; it is the one file-changing route of ProPresenter's that is built.
- **Companion.** The maintainer tried it from another machine on 2026-10-18: "it worked
  well (in very short tests)". Companion subscribes to about twenty status paths in one
  `status/updates` and uses `timer/system_time` as its heartbeat.
- **The app's own API and MCP, 2026-11-17 (released as 0.141).** Asked for as "our own
  extended API for CRUD operations for ALL documents/presentations" so that "a programmer
  can use the API to setup ANYTHING in a playlist" and "an average user can use an LLM with
  the MCP to do the same". Every design choice in R40 to R49 and R43's security rule is
  this session's, listed to the maintainer twice and not yet confirmed or changed.
  ProPresenter's own CRUD routes were deliberately not built in that round.
- **An independent review the same day** (16 findings, all fixed) is why: `Origin: null` is
  refused; Host and Origin names are checked whole; a copy is kept whenever the file is not
  as the API last left it; requests are checked whole before any part is done; "named but
  not there" is 404 everywhere; a taken library name is 409; a modern MCP header without
  the modern `_meta` is -32020.
- **Swagger UI** was the one new dependency, agreed by the maintainer ("Bundle Swagger
  UI"), version 5.34.1, only the bundle, the css and its licence files.
- **Dead ends, do not repeat:** binding API state to the show (above); looking through the
  library per request (above); copying any wording of ProPresenter's swagger.json (use it
  only to check structure); calling a real ProPresenter's triggering GETs while testing.
- **Not tried:** real MCP client programs beyond the app's own tests; files made by the
  API opened in ProPresenter; the doc pages in a browser other than Chrome.

## 5. What is Qt's or Linux's and does not carry over

- `QTcpServer`/`QTcpSocket` on the GUI thread's event loop: the listener and the sockets.
  A port needs a listener, per-connection buffers, and one place where requests meet the
  show's state.
- `QJSValue handler`: the window's JavaScript function called from C++. In a port the
  answerer is a plain object of the app (a protocol or interface) that reads the show's
  state and calls the same commands the buttons call.
- `QVariantMap` as the currency of every shape, and `QJsonDocument` writing keys in
  alphabetical order. A port uses its own dictionaries or typed values; order is free.
- QML `Connections { enabled: following }`: in a port, subscribe to the show's change
  notifications only while a stream is open.
- Qt resources `:/apidoc/` for the page's files and the reference Markdown: a port bundles
  the same files as app resources.
- `QSettings("SimplePresenter", "SimplePresenter")` key `networkPort`, read by `--mcp` from
  the same settings file as the app.
- `QHostInfo::localHostName`, `QSysInfo::machineHostName`, `QNetworkInterface`: the
  computer's name and addresses.
- The Trash (`QFile::moveToTrash` inside Catalog) and the copies folder under the app's
  data folder (Part 01).
- Nothing here is PipeWire's, ALSA's, X11's or VA-API's. D-Bus is used only by Part 17's
  advertising through Avahi.

## 6. Building it again: Apple

**Shared data first (all three apps).** The two tables should be data files in the
repository that every app reads or generates code from, so the three cannot drift:

- `sp-operations.json`: `{ "prefix": "/sp/v1/", "mcp_path": "/mcp", "sections": [{name,
  about}], "operations": [ { "name", "method", "pattern", "theme_pattern", "kind":
  "read|change|remove", "title", "description", "tool": bool, "section", "makes": bool,
  "fields": [ { "name", "where": "path|query|body", "type", "required", "description",
  "items", "choices": [] } ] } ] }`, in the table's order (the order is the order of
  `tools/list` and of the pages). Plus the few shared strings (`kTheme`, `kThemeSlide`) the
  theme variants swap in, and `mcp::instructions()`.
- `pro-routes.json`: `[ { "method", "pattern", "streams", "clocked", "picture",
  "operates", "answered", "tag", "summary" } ]` from `httpapi::routes()`,
  `httpapi::operates`, and `httpapidoc`.

Export from Linux: a unit test (or a hidden command-line mode) that writes both files from
`extendedapi::operations()` and `httpapi::routes()`, and a test that fails when the
checked-in files differ from the tables, so that the Linux table stays the source and a
change there shows up as a diff the ports must follow. The reference page
`docs/features/extended-api.md` is bundled as it is. From the JSON a port generates or
builds at start: its router, `openapi.json`, `tools/list`, and the summaries of the doc
page. The JSON shapes (`httpapijson`, `extendedapijson`) are code in each app, held to the
Linux app by shared vectors (section 8).

**The server.** Network.framework: `NWListener(using: .tcp, on: port)`, one
`NWConnection` per client, `receive(minimumIncompleteLength:maximumLength:)` feeding a
Swift port of `httpapi::Parser` (known API; the parser is about 150 lines and its tests
port directly). Do not use `URLSession` or a web framework: the wire quirks need the bytes.
Put the listener and connections on one serial queue; hop to the main actor only to
evaluate a route against the show and hop back to write. Keep per-connection order
(pipelined requests answered in turn; a waiting picture blocks that connection only). The
limits of R7 carry over as they are; "unsent bytes" becomes a count of bytes handed to
`send` whose completion has not come. Streams: a set of watched paths per connection, last
bytes per path, a single coalesced "look again" scheduled on the main actor, a 250 ms
`DispatchSourceTimer` only while a clocked path is watched. JSON: `JSONSerialization` with
`.sortedKeys` and `.withoutEscapingSlashes` gives stable bytes for the compare (to check
that whole doubles are written without `.0`; `Int` values are). A port may do better than
Linux in one place: read a file a request needs (`presentation/{uuid}`, a trigger of a
presentation not open) off the main thread before the hop.

**The answerer** is a type in the shared Swift core that holds a reference to the show
(Part 04) and the window's commands behind a protocol, so the Mac and the iPad share it
and each supplies "what is open in the window". `/version` should say this platform: what
ProPresenter itself says in `platform` on a Mac is to check against a real one before
choosing the app's word.

**Sandbox and App Store.** A sandboxed Mac app needs `com.apple.security.network.server`
(to listen) and `com.apple.security.network.client` (for `--mcp`'s request and for
anything outgoing). The first listen on macOS 15 and later may bring the system's
local-network prompt (to check). Swagger UI is Apache-2.0: bundle it with its LICENSE and
NOTICE, as here. Deleting to the Trash is `FileManager.trashItem(at:resultingItemURL:)`
(works on files the app has access to; to check inside a security-scoped workspace
folder). The copies kept go in the app's container.

**MCP over stdio on a Mac.** `--mcp` is a second mode of the same executable, started by
another program (an AI model's desktop app), not by the user. A sandboxed app's executable
started that way is sandboxed by its own signature and has its own container, so it can
read the port from the app's defaults and needs only the network-client entitlement; that
it can be started so from inside an App Store bundle path, and reads the same defaults
domain, is to check on the machine. If it cannot, ship a small command-line helper inside
the bundle sharing the core package, taking the port from an argument (default 50001). The
HTTP form `/mcp` needs none of this and is the form to recommend to users there.

### On the iPad

Keep ProPresenter's part whole: it is what makes the iPad useful with Companion and the
Remote. It needs `NSLocalNetworkUsageDescription` in Info.plist (and `NSBonjourServices`
for Part 17's advertising); the first listen shows the local-network prompt. A listener
does not survive the app leaving the front: iPadOS suspends the app and the connections
die. Cancel the listener on going to the background, start it again on coming forward,
and say so in the settings ("answers while the app is in front"); clients such as
Companion reconnect by themselves. The device's name is no longer the user's own since
iPadOS 16 (`UIDevice.current.name` is generic without an entitlement), so the Network Name
setting matters more there. There is no stdio MCP on an iPad. My suggestion for the first
form: leave the app's own API and MCP out (the first form edits only by Quick Edit, and
there is no Trash to delete to: `trashItem` is not generally available on iOS, to check),
or offer only its reads. That is a choice for the maintainer.

## 7. Building it again: Windows

**The server.** Three roads:

- **Sockets with the app's own parser** (`System.Net.Sockets.TcpListener` or `Socket` with
  async reads, a C# port of `httpapi::Parser`). No dependency, the same behaviour byte for
  byte, the same unit tests, and the connection can be handed to Part 17's WebSocket
  frames. This is what I would build: the HTTP here is about 600 lines with its tests
  already written.
- **Kestrel** (ASP.NET Core, `WebApplication.CreateSlimBuilder`): the easy road for
  routing and WebSockets. It brings the ASP.NET Core shared framework into a
  self-contained app (tens of megabytes before trimming; to measure) and its host takes a
  noticeable time to build (to measure on the NUC; build it lazily and off the UI thread,
  only when the API is switched on, so that R1's "costs nothing while off" holds). The
  exact bytes (lower-case header names, the trailing CR LF CR LF counted in the length,
  one chunk per answer flushed at once) are all possible but each has to be forced.
- **`HttpListener`**: not this. It sits on http.sys and needs a URL reservation or
  administrator rights to listen on anything but localhost.

Whichever: all connection work on the thread pool, one hop to the UI thread
(`DispatcherQueue.TryEnqueue`) to evaluate a route, never a blocking wait on it. JSON with
`System.Text.Json` (`Utf8JsonWriter`, or `JsonSerializer` with source generation for
trimming); it keeps insertion order, which is fine. The first listen on a network brings
Windows' firewall prompt for an unpackaged app; a packaged (MSIX) app declares
`privateNetworkClientServer` (to check for a full-trust WinUI 3 app). The Trash is the
Recycle Bin: `Microsoft.VisualBasic.FileIO.FileSystem.DeleteFile(path,
UIOption.OnlyErrorDialogs, RecycleOption.SendToRecycleBin)` or `IFileOperation` through
CsWin32. The computer's name is `Environment.MachineName`; addresses from
`NetworkInterface.GetAllNetworkInterfaces()`.

**MCP over stdio.** A WinUI 3 app is a windowed executable; a parent's redirected standard
handles do reach it, but reading them reliably from a windowed app is to check. Simpler: a
small console executable beside the app (`SimplePresenter.Mcp.exe`) that references the
same core library for `mcp` and reads the port from the same settings store. `/version`'s
`platform` word for Windows is to check against a real ProPresenter there.

## 8. Tests that hold it

**Unit tests** (plain rules; they port nearly line for line):

- `tst_httpapi.cpp`: the parser (a request in pieces, pipelining, query decoding, limits
  431/413, a chunked body refused, 100-continue once, keep-alive by version), `head`,
  `json` (a bare string, number and boolean; the separator), `chunk`, `httpDate`, `common`
  (the Origin echo), route matching (literal beats placeholder, `/version` only at
  `/version`, methods), `updatesPath(s)` (bare paths only, `presentation/current`),
  `resolve` (UUID, then name, then index; case and braces), `operates`.
- `tst_httpapijson.cpp`: each shape of `httpapijson` against expected maps (id, colour,
  slide status, slide index with and without a presentation, libraries and their made
  UUIDs, playlist tree, timer kinds and states and times, `timerChanges` and its errors,
  look, prop, message tokens, clear group, macro, video input, bin tree and items, video
  countdown).
- `tst_httpapidoc.cpp`: every route in `routes()` has a summary or is in `unanswered()`
  and nothing else has one; every summarised route has a `case` in
  `qml/HttpApiControl.qml` (the test reads the QML file's labels); headings; the OpenAPI
  description's structure; `asScript`'s escapes; `nameIn` and `file` (no way out of the
  folder).
- `tst_extendedapi.cpp`: the table (unique names, every path field in its pattern),
  `match` (literal beats placeholder, `%2F` inside a part, theme paths), `methodsOf`,
  `pathOf`, `inputSchema`, `openApi`, every operation named in
  `docs/features/extended-api.md`, and the whole of who may ask (`hostAllowed`,
  `originAllowed`, `refusal` in its order).
- `tst_extendedapijson.cpp`: `snake`/`camel` both ways, colours in and out, the words for
  enumerations, `format` and `formatChanges`, `paragraphs` and `paragraphsOf`, `element`
  (what is left out), `elementChanges` (unknown and read-only names are errors; what is
  the same is dropped), `slide`, `presentation` at each detail, playlist rows.
- `tst_mcp.cpp`: both eras: `server/discover`, `tools/list`, `tools/call` with the modern
  `_meta` and header checks (-32020, -32022), `initialize` and the legacy calls, batches,
  notifications (202), unknown methods and tools, `sorted` (theme or presentation, path
  parts, numbers as text), `toolResult` (JSON text, "Done.", errors), `headerValue`.

**Scripted tests:** `tests/ui/t/httpapi.qml` drives the running app through a test hook
that opens a socket to the app's own port (`httpSend`, `httpReceived`, `httpOpen`,
`httpClose`): `/version`, 404s, state routes, triggers that really take slides live and
clear layers (checked against the show), a chunked GET and `status/updates` receiving a
chunk after a change, timers, the stage message, CORS. `tests/ui/t/extendedapi.qml` (the
largest in this part) works a copy of a workspace through the app's own API and MCP:
making a library, presentations by `groups`, `slides` and `lyrics`, themes applied, slides
and elements changed, actions, playlists laid out, deletes going to the Trash, the 409 of a
file open in the editor, the refusals, both MCP eras over HTTP; and `run.py` looks at the
files afterwards (`after_extendedapi`). `ExtendedApi::run` itself has no unit test, since
it needs a whole workspace: the scripted test is what holds it. `proremote.qml` (Part 17)
exercises the same routes over the WebSocket.

**Benchmark:** no line times the API, but the lines for a slide click (the work in the
click itself, and click to output) are what caught R25: run them with the API switched on
and no client, against off.

**What a port should test first:** the parser and writer; the router against
`pro-routes.json`; `resolve`; then the stream loop with a fake answerer (a change sends
exactly one chunk; no change sends none; `timer/system_time` each second). Good shared
vectors: (a) request bytes -> parsed request or error status; (b) route patterns + path ->
matched pattern and params; (c) `refusal` cases as rows of (local, origin, host, enabled,
network, machine name, own addresses) -> allowed or which reason; (d) MCP message + headers
-> reply status and JSON; (e) each `httpapijson` and `extendedapijson` shape as input map
-> output JSON. All five can be exported from the Linux unit tests' own cases.

## 9. Open questions and guesses

- Every choice of the app's own API (R40 to R49), and R43's who-may-ask rule, is this
  session's and unconfirmed by the maintainer.
- Guesses about ProPresenter listed in R12, R32, R33, R34, and in Part 17 (an observer's
  403). None has been checked against a real ProPresenter since.
- What ProPresenter allows of clients, idle time and unread data (R7): not known.
- `platform` and `os_version` in `/version` on a Mac and on Windows: ask a real
  ProPresenter on each.
- The cause of ProPresenter sending `timer/system_time` in every `status/updates` is not
  known; the app copies the behaviour.
- Files made or changed through the app's own API have not been opened in ProPresenter.
- No real MCP client program has been tried against either form.
- R19 counts `GET transport/{layer}/auto_advance` as operating although here it only
  reports; whether an observer should be allowed it is undecided.
- For the ports: whether the iPad's first form has the app's own API at all; whether a
  sandboxed Mac app's `--mcp` mode works when started by another program; whether the
  shared `sp-operations.json` becomes the source on Linux too, or stays an export.
- ProPresenter's API grows with its versions (the route count above is of 21.4; capture
  and timeline answers were seen of 22). The table should be compared with a current
  ProPresenter's own list of paths (structure only) from time to time.
