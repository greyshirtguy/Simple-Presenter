# Part 01: The workspace, its files, the library and playlists

A workspace is one folder laid out as ProPresenter lays out its own: libraries of
presentations, media, three playlists files, themes and a folder of configuration. The
operator picks a workspace at the left of the toolbar; the left of the window then lists
its libraries and playlists, and under them the presentations of whichever was picked,
which are opened by a click, searched by name and by words, renamed, trashed, made new,
and put into playlists as rows that can be reordered, copied, headed and removed. Every
one of those changes is a change to one of ProPresenter's own files, and this part is
where the first rule of the app lives: those files stay ProPresenter's.

## 1. What it does: the rules

Tags: [Pro] ProPresenter's own format or behaviour, [Own] this app's design, [GUESS] a
guess. Cite as `01-R<n>`.

### A. Writing ProPresenter's files (the first rule)

**R1 [Own, the rule everything else hangs on].** Every change to a file of
ProPresenter's is: read the whole file, parse it into its one top-level protobuf message,
change only the fields the change is about on that message, serialize the whole message,
put it in the file's place. Nothing is rebuilt from the parts the app understands; no
field, entry or file is dropped because the app has no use for it. The protobuf runtime
keeps every field it has no name for and writes it back. `workspace::readMessage` /
`writeMessage` (`src/workspacefiles.cpp`), `proconvert::readPresentation` /
`writePresentation` (`src/proconvert.cpp`), and `read`/`write` in `src/playlistfile.cpp`
are the same few lines each.

**R2 [Own].** Nothing is held in memory between changes. Each change is its own function
that reads the file afresh, makes the one change and writes it back, "so the file on disk
is always the truth, whichever of this app and ProPresenter wrote it last"
(`src/playlistfile.h`). The lists the window shows are derived data, read again after a
write. (The slide editor is the one exception: it holds the open presentation's message
while it is up. That is Part 13's.)

**R3 [Own].** The file is replaced in one step: written under a temporary name in the
same folder, then renamed over the original (`QSaveFile`). A failure part way leaves the
original whole. A write makes the folder first if it is not there
(`Configuration/` may be absent in a new workspace).

**R4 [Own].** A change that changes nothing writes nothing. Where it is cheap the
function looks first (`ProDocument::setDestination`, `setSlideShow`,
`PlaylistFile::setRowsDestination`); elsewhere it serializes the item before and after
and compares (`PlaylistFile::setHeader`, `setItems`, `changeAudioItem`). A colour that
is the same colour is not written again "in other digits" (`playlistrows::recolour`
compares the colour as shown, `#rrggbb`).

**R5 [Own, the maintainer's rule of 2026-10-10].** Nothing is added to a file that the
change did not need, and a change of mind in the same run takes it out byte for byte. A
value that means "what a file says when it says nothing" is cleared, not written: no
destination (`CONTENT_DESTINATION_GLOBAL` = 0), no Slide Show
(`clear_slide_show_duration`), no label (`clear_label`), no arrangement on a row
(`clear_arrangement` and `clear_arrangement_name`), no colour on a label or heading
(`clear_color`). `ProDocument::setCueGoToNext` keeps, for the run, what a cue said before
a timer was first put on it, and puts exactly that back when the timer is taken off.
Showing or browsing a file never changes it.

**R6 [Pro, by the maintainer's own round-trip test, 2026-10-23].** ProPresenter 7 itself
drops fields it does not know when it saves a file. So nothing of the app's own can be
kept inside ProPresenter's files as extra fields. What is the app's own and should travel
with the workspace is kept in `<workspace>/SimplePresenter/` as JSON
(`Disable Dates.json`, `Background Sound.json`: Parts 13 and 07); what is this
computer's alone is in the app's settings. That ProPresenter ignores the extra folder is
a [GUESS], said in the docs.

**R7 [Own].** Before a file is changed "for good" by something sweeping, a copy of it as
it was is kept outside the workspace: `<app data>/Edit Backups/<workspace name>/<the
file's folder relative to the workspace>/<base name> yyyy-MM-dd HH.mm.ss[ before
<what>]<.ext>` (local time; a file with no ending, as most of ProPresenter's
configuration files, gets none). On Linux `<app data>` is
`~/.local/share/SimplePresenter/SimplePresenter`. Who keeps one:
- the editor, at the first change of an editing session, newest 20 per file
  (`PresentationEditor::backUp`);
- `workspace::keepCopy(path, workspace, what, newest)` before a theme is applied
  ("before theme"), a text style pasted ("before text style", "before text style to
  all"), the Text button's format ("before text format"), all kept; and before a request
  of the extended API ("before the API"), newest 20;
- the playlist import, before it replaces a presentation (`backUp` in
  `src/playlistimport.cpp`, no "before" tail).
A copy that cannot be made stops nothing except in the import, where it stops the import.
A file outside the workspace goes under its folder's bare name.

**R8 [Own].** A presentation is never deleted outright: Delete moves the file to the
system's Trash (`QFile::moveToTrash`); if that fails the file is left and the user told.
Removing a playlist, a folder or a row only ever removes lists and rows: the files they
refer to are untouched. Media already in the workspace is never overwritten by an import.

**R9 [Own].** Opening a workspace does write, twice, both once only: it makes
`Libraries/`, `Media/` and `Playlists/` if they are missing (`Catalog::openWorkspace`),
and if there is no `Playlists/Media` file it writes one that mirrors the folders under
`Media` (R37). An existing file is never touched by opening.

### B. The folder

**R10 [Pro layout; the app's reading of it Own].** What the app knows of a workspace:

| Path | Message (`rv.data.`), .proto | Read | Written | Part |
| --- | --- | --- | --- | --- |
| `Libraries/<library>/<name>.pro` | `Presentation`, presentation.proto | yes | yes | 01, 13 |
| `Media/...` any depth | image, video and sound files | yes | imports copy in; never overwritten | 07 |
| `Playlists/Library` | `PlaylistDocument`, propresenter.proto (playlist.proto) | yes | yes | 01 |
| `Playlists/Media` | `PlaylistDocument` | yes | yes; seeded if absent | 01, 07 |
| `Playlists/Audio` | `PlaylistDocument` | yes | yes | 01, 08 |
| `Themes/<theme>/Theme` (+ `Assets/`) | `Template.Document`, template.proto | yes | yes | 13 |
| `Configuration/Workspace` | `ProPresenterWorkspace`, proworkspace.proto (screens, looks, masks, audio buses, video inputs, recording) | yes | yes | 04, 08, 09, 11 |
| `Configuration/Timers` | `TimersDocument`, timers.proto | yes | yes | 05 |
| `Configuration/Props` | `PropDocument`, propDocument.proto | yes | yes | 05 |
| `Configuration/Stage` | `Stage.Document`, stage.proto | yes | yes | 10 |
| `Configuration/Macros` | `MacrosDocument`, macros.proto | yes | yes | 05 |
| `Configuration/Groups` | `ProGroupsDocument`, groups.proto | yes | yes (hotkeys) | 13 |
| `Configuration/KeyMappings` | `KeyMappingDocument`, keymapping.proto | yes | no | 13 |
| `Configuration/Labels` | `ProLabelsDocument`, labels.proto | yes | yes; made with the first label | 01 |
| `Configuration/ClearGroups` | `ClearGroupsDocument`, clearGroups.proto | yes | yes | 04 |
| `Configuration/Messages` | `MessageDocument`, messages.proto | yes | yes | 05 |
| `Configuration/Calendar` | `Calendar`, calendar.proto | yes | yes | 05 |
| `Configuration/CCLI` | `CCLIDocument`, ccli.proto | yes | yes | 05 |
| `Configuration/CommunicationDevices` | see Part 17 | yes | no | 17 |
| `SimplePresenter/*.json` | the app's own (R6) | yes | yes | 07, 13 |

A real ProPresenter folder holds more (presets, the rest of its configuration). All of it
is left alone. A library is nothing but a folder under `Libraries`, flat: only `*.pro`
directly in it are its presentations.

**R11 [Own].** Workspaces sit side by side in `<Documents>/SimplePresenter/WorkSpaces`.
The picker offers the open workspace and every folder beside it, whatever that folder
holds. At start the workspace is, in order: `--workspace <dir>`; the one used last (the
setting `workspace`, a full path) if its folder is still there; the first folder in
`WorkSpaces` by name; else a new one called `Default`. The self-test and the benchmark
ignore "used last" and neither read nor save settings (`src/main.cpp`, `runApp`).

**R12 [Own].** What was selected is remembered per workspace, keyed by the workspace's
folder name: settings `workspaces/<name>/<key>` for `library`, `playlist`,
`presentation`, `mediaPlaylist`, `audioPlaylist`, `previewScreen`, `stageLayouts`. A
value that is a path inside the workspace is stored relative to it, so it holds if the
folder moves. On opening, each is restored if still there, else the first library, the
first openable presentation, the first media and audio playlist (`restoreSelections` in
`qml/Main.qml`). Nothing is made live by opening a workspace.

**R13 [Own].** Switching workspace (`switchWorkspace` in `qml/Main.qml`): clear every
layer of the output; drop the live and viewed presentations and all selections; stage
screens back to the plain view; `Catalog::openWorkspace(path)`; every keeper of the
workspace's other files is pointed at the new folder (`openShowControls`: timers, props,
stage layouts, group keys, macros, screens, looks, labels, clear groups, messages, masks,
audio, capture, themes, devices, copyright display, calendar, search); selections
restored; the setting `workspace` saved. A running timer or a prop that was on goes with
the workspace it belonged to, and no file is made in the workspace left behind.

### C. References to files

**R14 [Pro].** No document holds a presentation or a media file; it refers to one with a
`URL` message (url.proto). A reference says where the file is twice:
- `absolute_string` (oneof `Storage`): a `file://` address, percent-encoded, as the file
  was on the machine that wrote it;
- `local` (oneof `RelativeFilePath`): a `LocalRelativePath { root, path }`. For a file
  inside ProPresenter's folder `root` is `ROOT_SHOW` (10) and `path` is relative to that
  folder, not percent-encoded, e.g. `Libraries/Default/Name.pro`;
- `platform`: `PLATFORM_MACOS` (1) or `PLATFORM_WIN32` (2), the system that wrote it.
Other roots exist (`ROOT_USER_HOME`, `ROOT_USER_DOCUMENTS`, `ROOT_BOOT_VOLUME`, ...,
`ROOT_CURRENT_RESOURCE`) and an `external` form for other volumes.

**R15 [Own].** Finding the file a reference is to, in this order
(`workspace::FileFinder::find`):
1. if `local.root == ROOT_SHOW` and `local.path` is not empty: `<workspace>/<path>`, if
   it exists;
2. `absolute_string` turned into a local path, if a file is there;
3. by name: the file name of (2), then of `local.path`, looked up lower-cased among every
   file under one folder of the workspace, `Media` for media and sound, `Libraries` for
   presentations. The first file of a name found wins.
Empty if none. Only `ROOT_SHOW` is understood; any other root falls through to (2) and
(3). Step 3 lists the whole folder tree once per finder, and one finder serves every
reference of whatever is being read ("a hundred missing files then cost one pass over
the folder, not a hundred"). `workspace::findMediaFile` is a process-wide finder for the
open workspace, mutex-guarded, callable from any thread, thrown away at each rescan so
that files that have come or gone are seen.

**R16 [Own].** Writing a new reference (`workspace::recordFile`): the message is cleared;
`absolute_string` = the file's `file://` address fully percent-encoded; and, if the file
is inside the workspace, `local = { ROOT_SHOW, path relative to the workspace }`.
`platform` is left unset (there is none for Linux). References the app did not make are
never rewritten wholesale.

**R17 [Own].** Pointing a reference at a file of another name in the same folder
(`workspace::renameFileIn`, used when a presentation is renamed): only the last path
component changes, in `absolute_string` (percent-encoded) and in `local.path` (as it
is). The platform, the way to the folder on the machine that wrote it, and everything
else stay as written.

**R18 [Own].** Which files count, by ending, case-insensitive
(`src/workspacefiles.cpp`): video `mp4 mov m4v mkv webm avi`; image
`jpg jpeg png webp bmp gif`; sound `mp3 m4a aac wav aif aiff flac ogg oga opus`. Lists of
files are sorted as a file manager sorts them: case-insensitive, digits as numbers
("Song 2" before "Song 10").

**R19 [Pro layout, as seen in ProPresenter's files; Own code].** A new media element
(`workspace::mediaElement`), which a slide's media action and a media playlist's row both
hold: `uuid`; `url` (R16); `metadata.format` = the ending in capitals; for a video
`video.drawing.alpha_type = ALPHA_TYPE_STRAIGHT`, `video.audio.volume = 1`,
`video.transport.play_rate = 1`, `video.transport.playback_behavior =
PLAYBACK_BEHAVIOR_LOOP`, `video.file.local_url` (R16 again); for a still
`image.drawing.natural_size` (if it can be read), `alpha_type` straight,
`image.file.local_url`.

### D. Identifiers and stamps

**R20 [Pro form].** An id is a `UUID { string }` holding a UUID in capitals with hyphens
and no braces (`workspace::newUuid`). Everything new gets one of its own: presentation,
cue, action, slide, element, playlist node, playlist row, heading. An id that exists is
never changed: rows, cues and groups are found again by them across reads, the show
follows the live slide by its cue's id, and ProPresenter's API knows a presentation by
its `uuid`. A playlist replaced by an import keeps the old node's id (R44).

**R21 [Own].** A copy gets new ids exactly where it must. A pasted slide
(`ProDocument::pasteCue`): the cue's own id, each action's, the slide's and each
element's are collected, and each is replaced by a fresh one everywhere it occurs in the
cue's serialized bytes (same length, so a plain byte replacement), which keeps links
inside the slide (an element showing another's text, or shown when another has text)
pointing inside the copy; references to things outside (media, a timer) are left. A
copied playlist row is the row whole with only its own `uuid` new
(`PlaylistFile::copyItems`). An imported playlist: every node and row gets a new id
(`adopt`).

**R22 [Own; the facts from 98 presentations written by ProPresenter 7.8 to 21.4].** A
presentation made here (`proconvert::newPresentation`) has `application_info`
{ `APPLICATION_PROPRESENTER`, version 7.16.2, no platform }, a `uuid`, its `name`, an
empty `background`, an empty `chord_chart`, an empty `ccli`, and `timeline.duration =
300`: all 98 had the first two blocks, 97 a chord chart, 90 a 300-second timeline. [GUESS,
untested] that ProPresenter opens a presentation that started here. Ordinary edits do
not touch `application_info`, `last_modified_date` or `last_date_used` (only the song and
Bible importers set `last_modified_date`).

### E. A presentation read into plain data

**R23 [Pro].** A `.pro` is a `Presentation`: `cues` (one per slide; a cue is a list of
`actions`, usually one that shows a slide and often one that plays media under it),
`cue_groups` (each a `group` with uuid, name, colour, hotkey, and `cue_identifiers`),
`arrangements` (name, uuid, `group_identifiers`, where a group may come up many times)
and `selected_arrangement`. With no arrangement the slides run in the stored order of
the groups, which ProPresenter calls Master.

**R24 [Own].** Display order (`ProDocument::load`): the arrangement asked for by name,
else (when none was asked for at all) the one the file has selected; its group ids in
order, ids that are no group's skipped; with no arrangement, every group in stored
order; each group's cue ids in order, ids that are no cue's skipped. A presentation with
no groups at all gives its cues in order. Asking for `""`, or a name the file lacks,
means Master. A group that comes up twice gives its slides twice, with the same ids.
`slides` empty sets the error "<file> contains no slides" (the document is still
returned).

**R25 [Own].** One cue becomes one grid entry. Only enabled actions are looked at
(`action.isenabled`). The action with `slide.presentation` gives the slide
(`proconvert::toSlideMap(base_slide, action.label.text)`); the first action with a video
or image element is the cue's media; every other action that `actions::listed` accepts
goes into `actions` (Part 05). A cue with media and no slide still gets an entry: an
empty 1920x1080 slide labelled with the file's name. Added to the entry: `id` (the
cue's uuid), `labelColor`, `transition` (the slide's own, if any), `notes`/`notesText`
(if any), `goToNext` { seconds, loop } (only when `completion_action_type ==
AFTER_TIME` and the target is NEXT or FIRST), `disabled: true` (only when the cue's
`isenabled` is off), `mediaName`, `mediaForeground`, `mediaVideo`, `mediaPlayback`,
`mediaLoopCount`, `mediaLoopSeconds`, `mediaSound` (only where true) and, if the file
can be found, `media` { name, path, source, video, settings?, foreground, loops,
retriggers, volume, playback, loopCount, loopSeconds, sound?, markers? }; and `group`,
`groupColor` ("#rrggbb" or "" when the group has no colour or its alpha is 0),
`groupStart` (true on the first slide of each run of a group).

**R26 [Own].** The slide map is flat and complete on purpose: "Whatever has to be worked
out is worked out here, once ... The views then only draw what they are given, and the
output, the thumbnails and the editor cannot disagree about it" (`src/proconvert.h`,
whose header lists every key of a slide and of an element; read it whole before designing
a port's model). Settled at read time, in `toSlideMap`:
- size: the slide's, or 1920x1080 if it has none; `drawsBackground`, `backgroundColor`;
- each element's `displayText`: its own text, or for `linkKind == "element"` the linked
  element's plain text (found by id, else by name) put through `linkTransform`, restyled
  in the look of the element's own first run with superscript taken off; stand-ins for
  what changes while on show (a timer at nothing, the clock at a fixed moment, no words
  for live-slide text); nothing for a link the app does not follow; then the element's
  own `textTransform`;
- `visible`: false if `hidden`, else by its visibility rules: criterion all (default),
  any (true if there are no conditions) or none, over conditions "element X has/has no
  text"; a condition on something the app does not track counts as met; one that depends
  on a timer or on the stage message is marked (`visibilityTimed`, `staged`) for whoever
  draws to ask at that moment. [GUESS] an element whose rule depends on the stage
  message is not hidden by the file's `hidden`;
- `hasText`; and the slide's `plainText`: the trimmed words of the elements that show,
  once each (not an element repeating another's, not live text), joined by newlines;
- `builds`/`buildSteps` only for a slide that has builds: "every slide's map is read
  again at every change of slide, and a key that is there costs that reading something
  each time".
Colours are floats 0..1 clamped (`proconvert::toColor`). All geometry is in slide units.

**R27 [Own].** The document besides its slides (`ProDocument`, and `Catalog::open`'s
map): `name` (the catalog gives the file's base name), `path`, `uuid`, `arrangements`
(names), `arrangement` (the one followed, "" for Master), `groups` [{ id, name, color,
slides }] in Master order, `arrangementList` [{ id, name, groups: every group id as the
file has them, dead ones included, so a place in the list is a place in the file }],
`hasChords`, `originalKey`, `userKey`, `destination` ("" or "announcements"),
`slideShow` (seconds, 0 for none), `transition`, `ccli`, `timeline`, `error`. [Pro] a
`music` block with no key in it means A flat, that being enum value 0, which proto3
leaves unwritten; no `music` block means no key.

**R28 [Own, for speed].** `ProDocument::arrangementsOf(path)` (names, ids, the selected
one, the destination) is asked of every file in every list at every rescan, so its
answer is cached per path for as long as the file's size and time of last change are
the same.

### F. The library

**R29 [Own].** Libraries are the folders directly under `Libraries`, sorted as R18. A
library's rows are its `*.pro`, sorted as R18, each { path, name (base name), kind
"presentation", file, missing false, playlistItem false, arrangement (the file's
selected), arrangements, destination, detail "[arrangement]" or "", color "" }. A library
is listed the first time it is asked for and kept up to date after; libraries never
looked into cost nothing (`Catalog::documentsIn`).

**R30 [Own].** New library: a folder; the name trimmed and single-spaced, not empty, no
`/`, not starting with a dot, not one that exists. A library can be renamed only while
empty: "playlists find their presentations by the library's name" (in `local.path`).

**R31 [Own; one GUESS].** New presentation (`ProDocument::create`): name as
`proconvert::presentationName` has it (whitespace collapsed, `/` to `-`, leading dots
and spaces removed; "New Presentation" if nothing is left), made unique in the library
with " 2", " 3"...; the file is `newPresentation` (R22) plus one cue made by
`proconvert::addBlankCue` (cue: uuid, name, `completion_action_type = LAST`, an empty
`hot_key`, `isenabled`; one action: uuid, `label.text` = name, `isenabled`, type
`ACTION_TYPE_PRESENTATION_SLIDE`, `slide.presentation.base_slide` with size 1920x1080
and a uuid) in one cue group with a uuid, no name and an empty `hotkey` (ProPresenter
keeps slides "in no group" in such a group: 101 of 103 looked at). [GUESS] that
ProPresenter starts a new presentation with one slide.

**R32 [Own; where ProPresenter offers it is a GUESS].** Rename a presentation
(`Catalog::renamePresentation`): the rows of playlists that are this file are found
first, while it is still there (`PlaylistFile::rowsOf`, by R15); the file is read (one
that cannot be read is not moved), renamed on disk, then written again with `name` set
to match (ProPresenter keeps the two the same); then each of those rows has its
reference renamed (R17), and its own name changed only if it was the presentation's old
name. A name the library has is refused, not numbered. If the playlists cannot be
written the user is told the presentation was renamed and the playlists were not. A
presentation that is live goes on from the slide it was at (`followRename` in
`qml/Main.qml`).

**R33 [Own; GUESS that ProPresenter leaves the rows].** Delete (R8) leaves the rows of
playlists that were that presentation; they show as missing. If it was live its slide is
cleared first.

**R34 [Own].** Slides changed from the grid go through `Catalog` to `ProDocument`, one
read and one write each (Part 13 has the editor's). New cues go just before or after a
named cue, in the list of cues and in that cue's group, or at the end of the last group;
a presentation with nothing in it gets a group first (`findPlace`, `settleCue`: added at
the end and swapped back up to its place). A new slide takes the size of the slide it
goes beside, else of the first slide with a size, else 1920x1080. Removing a cue removes
it from every group; a group left empty is kept (arrangements name it). Media dropped
between slides makes cues of a blank slide labelled with the file's name and a
foreground media action ([Pro] what ProPresenter makes of such a drop).

**R35 [Own, the maintainer's asks of 2026-11-08].** Media put on a slide
(`ProDocument::setCueMedia`): a cue with no media gets an action (uuid, enabled, type
`ACTION_TYPE_MEDIA`, an empty `media.audio`, the element of R19) as a background
(video loops) or a foreground (video plays once) as asked. A cue that has media keeps
that action, its layer, and what `mediasettings::carryOver` keeps of the old media, with
the new file in place of the old. The action's `duration` is cleared. The slide's label
becomes the file's name, overwriting any label, keeping its colour.

**R36 [Pro form, from 1,934 slides looked at; Own code].** Labels (`src/labelfile.h`). A
slide's label is on the action that shows the slide (`Action.label { text, color }`),
not the cue's `name`, which is left alone. No label: no `label` message (1,458 of 1,934).
No colour: no `color` (402 of 472 labels with words); wholly see-through white is read
as none; a colour is written with alpha 1. A colour with no words is a label. The
workspace's ready labels are `Configuration/Labels`, a list of the same message: add
(not twice, not without words), change by index, remove by index; the file is made with
the first label.

### G. Playlists

**R37 [Pro].** `Playlists/Library`, `Playlists/Media` and `Playlists/Audio` are each one
`PlaylistDocument { type, root_node }`. `root_node` is a `Playlist` that only holds the
top level. A `Playlist` node is a folder if its oneof `ChildrenType` is `playlists`, a
playlist if it is `items`: "Which of the two lists a node has is what makes it a folder
or a playlist." A row is a `PlaylistItem { uuid, name, is_hidden, oneof ItemType }`:
`header { color }`, `presentation { document_path, arrangement, arrangement_name,
content_destination, user_music_key }`, `cue` (media and audio rows), `planning_center`,
`placeholder`. A file the app starts has `type` set (`TYPE_PRESENTATION`, `TYPE_MEDIA`,
`TYPE_AUDIO`) and a root node with a uuid, the name "PLAYLIST" and `expanded` true. An
absent file is an empty set of playlists, not an error. A new node has a uuid, its name,
and an empty `playlists` (with `expanded` true) or an empty `items`.
[Own] Seeding `Playlists/Media` when absent (`seedMediaFromFolders`): `Media`'s own files
become a playlist called "Media"; a folder with only files a playlist of them; a folder
with folders a playlist folder holding a playlist of its own files first (same name),
then its subfolders; folders with no media nothing.

**R38 [Own].** What the lists get (`PlaylistFile`): `nodes`, the tree flattened in
display order, each { name, path (the node's id), parent, depth, folder, icon }; and
`items`, each playlist's rows by its id. Hidden rows are left out of what is shown, and
never removed. A row of presentations: { path (the row's own id: a presentation can be
in a playlist many times), name (the row's, which the user may have changed), kind
"header" / "presentation" / "other", file (R15 among `Libraries`, "" if not found),
missing, playlistItem true, arrangement, arrangements, destination, detail, color }. A
row the app cannot open (a cue, Planning Center, a placeholder) is listed as "other" and
kept.

**R39 [Own; GUESS that ProPresenter goes by the id first].** A row's arrangement is its
own. It is found by the row's `arrangement` uuid among the file's arrangements, else by
`arrangement_name` if the file still has one of that name, else Master. A library row
follows the arrangement selected in the file. Setting a row's arrangement writes both id
and name, or clears both. A row added for a presentation takes the arrangement the file
has selected at that moment.

**R40 [Pro, seen in the workspaces looked at; which one ProPresenter goes by is a
GUESS].** A presentation's destination (announcements) is kept in its own file and on
every row that is that presentation; a change is made in both
(`Catalog::setDestination`); the app reads the file's.

**R41 [Own].** Changes to nodes and rows, all kinds of file alike unless said:
- create a playlist or folder in a folder or at the top; a playlist cannot hold
  playlists;
- rename; remove (a folder goes with everything in it);
- move a node "before" or "after" another, or "onto" a folder; not into itself; only a
  folder holds nodes;
- add a presentation: uuid, name = file's base name, `document_path` (R16), arrangement
  (R39); at the end, or just under a named row (a heading or a presentation); a named
  row that has gone means the end;
- add a heading: uuid, `name` = its words, `header { color }` with alpha 1 ([Pro] seen
  in two workspaces; [GUESS] a heading with no colour is a `header` with none);
- remove one row, or several with one write (an error only if none is there);
- move a row before or after another row of the same playlist only;
- copy rows into a playlist under a row or at its end, in order, each under the one
  before, one write.
Rows are placed by adding at the end and swapping back up, which leaves every other
row's bytes where they were.

**R42 [Own, for the extended API].** `playlistrows::set` makes a playlist hold exactly
the rows wanted, in order, matching what is wanted to the rows there are so that a row
that stays keeps its id and everything else: rows named by id first; a heading matches
the first untaken heading of those words (and takes the colour asked, if one is); a
presentation the first untaken row of that file (and takes the arrangement asked, if one
is); what matches nothing is made. Rows left over go, except hidden ones, each kept
after the row it came after, or at the end if that row went: "a playlist given the rows
it has, in their order, is as it was to the byte". On any error the playlist is
untouched. `playlistrows::insert` only adds.

**R43 [Own; ProPresenter's row selection not looked at: GUESS].** In the window
(`qml/Main.qml`: `pickRow`, `selectRow`, `removeSelectedRows`, `pasteCopiedRows`): a
click opens a row's presentation and selects that row alone; Ctrl+click toggles a row,
Shift+click selects from the last row a click selected (else the open presentation) to
it, headings too, and neither opens anything; a heading can be selected by itself.
Delete removes the selected rows without asking and selects the row that took the
first's place, opening it only if the open one went. Ctrl+C/Ctrl+V copy and paste rows
under the selected row, into another playlist too, while the rows are what was last
clicked (the copy is the app's own, not the system clipboard). Search's Ctrl+Enter adds
under the lowest selected row, then under the one just added. A presentation dragged
onto a playlist's name goes to its end. In a library nothing is selected but the open
presentation.

**R44 [Pro format; Own handling; the question asked is a GUESS at ProPresenter's].**
Importing an exported playlist (`.proplaylist`): a zip, possibly zip64, whose entry
`data` is a `PlaylistDocument`, whose `.pro` entries are the presentations, and whose
other entries are media stored under the full path they had on the exporting machine.
- Presentations go into the chosen library by file name (into `Libraries/Imported` if
  none); media under `Media/` keeping the folders it had below the exporter's last
  `Media` path component, or `Media/Imported/<name>` if it had none; `.` and `..` are
  dropped, and the archive's path is never used as given.
- Before anything is copied the user is told which of the archive's presentations the
  library has and which of its playlists share a name with one here, and chooses Replace
  Them, Keep What Is Here or Cancel. Replace: each old presentation is backed up (R7)
  and replaced; each archive playlist takes the place of the first playlist of its name
  (depth first, folders searched), keeping that node's id. Keep: existing presentations
  stay, playlists are added beside. Media already there is always kept.
- Imported nodes and rows get new ids, and each presentation row is pointed at
  `<library>/<file name>` (R16).
- Copying runs on a worker thread, a megabyte at a time, so a large video is never in
  memory; the playlists file is changed back on the main thread; then a rescan and one
  sentence saying what was done.
- The zip reader (`src/zipreader.cpp`) trusts only where the directory starts and how
  many entries it has ([Pro] ProPresenter's archives record a directory size slightly
  off, which stricter readers reject); finds the zip64 end record by signature, not by
  its locator; reads lengths from each local header; stored and deflate only; checks
  CRC-32; and stops the moment an entry inflates past the size the directory gives.

**R45 [Pro form; the media bin one a GUESS].** Actions that start a playlist
(`src/playlistactions.h`): `ACTION_TYPE_AUDIO_BIN_PLAYLIST` (20) and
`ACTION_TYPE_MEDIA_BIN_PLAYLIST` (21), both `playlist_item { playlist_uuid,
playlist_name, item_uuid, item_name, select_playlist, always_retrigger }`.
ProPresenter's own audio ones name the playlist alone. A new one here is the playlist
and nothing else; `always_retrigger` is written only when on; an item and
`select_playlist` are kept when present and the item dropped only when the playlist is
changed. What they do when run is Part 04's.

### H. Finding

**R46 [Own; how ProPresenter matches is a GUESS].** Matching text
(`searchindex::folded`): Unicode NFKD, lower-cased; letters and digits kept; apostrophes
(straight and typographic) dropped without a gap; combining marks dropped; any other run
becomes one space. So "were" finds "We're" and an unaccented word its accented form.

**R47 [Own].** Search (`searchindex::find`): what is typed is folded and split into
words. A presentation is found by name if every word is a substring of its folded name;
otherwise by words if every word is in its folded words (all slides joined). Results: by
name first, then by words; each lot ordered by folded name, then path; at most `limit`
(80). One found by words carries the first line containing the whole folded phrase, else
the first line containing the first word. Nothing typed finds nothing. Only the
libraries are searched.

**R48 [Own].** The box under the list (`searchindex::narrowed`) narrows what is on
screen and keeps its order: a row stays if every typed word is in its folded name; a
heading stays only if a row under it (up to the next heading) stays; nothing typed keeps
everything. Enter opens the first left, Esc empties the box, opening another list
empties it. Arrow keys still step through every presentation.

**R49 [Own].** The index (`src/search.cpp`): one entry per `*.pro` under `Libraries`
(recursive): path, name (base name), library (folder name), each slide's words (the
plain text of its elements' RTF, joined by newlines), time of last change. Built on a
pool thread when a workspace opens and again after any change to the libraries; only
files whose time of last change differs are read again. A read asked for while one is
running is done after it; a generation number discards a stale result. Searching is then
quick enough for every letter typed.

### I. Following the disk

**R50 [Own].** The catalog watches the folder of workspaces, `Libraries`, `Playlists`
and each library folder. Events are waited out for 150 ms after the last, then the
workspace is read once (`Catalog::rescan`): workspaces, libraries, the three playlists
files, the libraries that have been looked into. The views are told (`changed`,
`revision` + 1) only if what they show came out different. A change made by the app
rescans at once without waiting (`afterChange`). While the editor is up, or while the
window is doing a multi-step change of its own, the lists are held and followed
afterwards (`listsStale`, `holdingLists` in `qml/Main.qml`).

## 2. ProPresenter's files it reads and writes

See the table in R10. For this part:

- **`Libraries/<library>/<name>.pro`**, `rv.data.Presentation`. Read: all of it (R23 to
  R27). Written by this part: `name`, `selected_arrangement`, `content_destination`,
  `slide_show_duration`, `music.original`/`music.user`, `cues` (added, removed, an
  action's `label`, a media action, `isenabled`, `completion_*`), `cue_groups`
  (`cue_identifiers`, a group made), `arrangements` (Part 13).
- **`Playlists/Library|Media|Audio`**, `rv.data.PlaylistDocument` (R37). Written:
  nodes added, renamed, removed, moved; rows added, removed, moved, copied; on a row
  `name`, `header.color`, `presentation.document_path`, `.arrangement`,
  `.arrangement_name`, `.content_destination`; on a media or audio row its `cue` and the
  media action in it (Parts 07, 08). Never touched: `is_hidden` rows, `hot_key`,
  `smart_directory`, `pco_plan`, `timing`, `startup_info`, `targeted_layer_uuid`,
  Planning Center and placeholder rows, `user_music_key`.
- **`Configuration/Labels`**, `rv.data.ProLabelsDocument { labels }` (R36).
- **`.proplaylist`** archives, read only (R44).

Traps:
- Use `third_party/ProPresenter7-Proto/autogen-proto` (dumped daily from ProPresenter
  for Mac by that repository's own workflow; `version.txt` said 21.4 at the time of
  writing). The older hand-made `proto/` folder beside it reads every file but has no
  name for many fields. Never build from it.
- proto3 leaves zero values unwritten, so "enum value 0" and "absent" are one thing
  (the A flat key, the global destination). Presence matters only for message fields
  (`has_color`, `has_music`, `has_selected_arrangement`) and proto3 `optional` scalars
  (`slide_show_duration`). A port must ask "is it there" in the same places the C++ does.
- A colour that is "there" with alpha 0 is no colour (labels, groups, headings).
- The oneof decides folder or playlist: touching `mutable_items()` on a folder would
  turn it into a playlist and throw its children away. Check before touching.
- A playlist row's `name` and a cue's `name` are the user's to give in ProPresenter and
  need not match the file or the label.
- `ProDocument::load` skips disabled actions; `removeCueMedia` removes the first
  enabled visual media action, the same one that is read.

## 3. How the Linux app does it

| File | Holds |
| --- | --- |
| `src/workspacefiles.h/.cpp` | Media kinds, natural sorting, `newUuid`, `FileFinder`, `recordFile`, `renameFileIn`, `fileNameOf`, `keepCopy`, `mediaElement`, `readMessage`/`writeMessage`, `MediaBehaviour` and its setters |
| `src/proconvert.h/.cpp` | Slide message to slide map (`toSlideMap`, `toElementMap`), the changes an element can take (`applyChanges`), text, notes and chords in and out, new presentations, cues and elements, names for files |
| `src/prodocument.h/.cpp` | A presentation read for showing (`load`), and every one-shot change to a `.pro` made outside the editor |
| `src/playlistfile.h/.cpp` | The three playlists files: read flat, and each change as one read-change-write |
| `src/playlistrows.h/.cpp` | Plain rules on a playlist's rows: headings, `set`, `insert` (no files, no windows) |
| `src/playlistimport.h/.cpp` | Unpacking a `.proplaylist` into the library and `Media` |
| `src/playlistactions.h/.cpp` | The two playlist actions, described and built |
| `src/zipreader.h/.cpp` | The tolerant zip and zip64 reader, over zlib |
| `src/labelfile.h/.cpp`, `src/labels.h/.cpp` | Labels: the rules, and the singleton QML talks to |
| `src/searchindex.h/.cpp`, `src/search.h/.cpp` | Matching and finding (plain), and the index built on a thread |
| `src/catalog.h/.cpp` | The one object QML asks about what is on disk, and through which every change to a workspace goes; the watcher |
| `qml/Sidebar.qml` | Libraries and playlists pane, the presentations list, the filter box, drags and drops |
| `qml/SidebarList.qml` | The list used for all of those: selection, headings, in-place rename, drag out, drop zones ("onto", "between", "both"), `flash` |
| `qml/SearchPanel.qml` | The search window |
| `qml/NewPresentation.qml`, `qml/SlideLabel.qml` | The panels a presentation is named in and a label made in |
| `qml/RowDrag.qml`, `qml/DragSource.qml`, `qml/RowIcon.qml` | What a dragged row is carried by; a mouse area whose rows can be dragged; row icons drawn as shapes |
| `qml/Main.qml` | `openLibrary`, `openPlaylist`, `openEntry`, `load`, `refreshLists`, `followCatalog`, `pickRow`, `removeSelectedRows`, `pasteCopiedRows`, `renamePresentation`, `followRename`, `presentationChangedOutside`, `switchWorkspace`, `restoreSelections`, `openShowControls` |

The protobuf classes: `CMakeLists.txt` lists 48 of `autogen-proto`'s 148 files
(`PRO_PROTO_NAMES`) and builds them into a static library `proproto` with
`protobuf_generate`; everything is in the C++ namespace `rv::data`.

Flow. `main` chooses the workspace and makes one `Catalog`, handed to QML as a property.
`Catalog` holds lists of plain maps (`QVariantList` of `QVariantMap`) and one signal,
`changed`. QML calls its functions; each returns an error message, empty on success (or a
small map with `error`), which the window shows in its notice line. A presentation is
opened by `catalog.open(path)` or `catalog.openArranged(path, arrangement)`, which
returns one map holding the list of slide maps: QML never sees a file format, and holds
that map as the "document" being viewed; a second one is the live document.

Threads. `Catalog`, `ProDocument::load` and every one-shot write run on the thread that
runs the windows, synchronously, at the click. That is deliberate and measured: the
benchmark's "open ...: to its slides all being drawn" is 78 ms for a presentation of
words and 274 ms for one of shapes on the 2017 laptop, most of it drawing. (Qt Quick
renders on another thread, so "the thread that draws" is not blocked by them; the rule
that binds here is that nothing is read per frame or per slide change.) Off that thread:
the search index (pool thread), playlist import (its own thread), thumbnails and media
(Parts 03, 07). `workspace::findMediaFile`, `arrangementsOf` and `backgroundsound::played`
are mutex-guarded because slide maps are also built on worker threads.

## 4. Why it is the way it is

- **2026-10-05/06, the first days.** Playlists were built straight onto ProPresenter's
  own `Playlists/Library`, "leaving the rest of it as it was", and the folder layout was
  made ProPresenter's so that "a copy of one is a workspace". The media bin first showed
  folders on disk and was changed the next day to show media playlists as ProPresenter's
  does; the once-only seeding (R37) exists so that what the bin showed before was still
  there.
- **2026-10-06, references in one place.** Reading, finding and writing a reference had
  been done separately for presentations, playlists and the media bin, and disagreed.
  One place (`workspacefiles`) fixed that. Relative-first is what makes a folder copied
  from a Mac work on another machine.
- **2026-10-06, rescanning less.** Bursts waited out (150 ms), views told only on a real
  difference, libraries listed lazily, arrangements cached by size and time. Before
  that every save rebuilt every list.
- **The zip reader is hand-written** because ProPresenter's archives fail stricter
  readers (R44). 2026-11-06: an entry was inflated to its end before its size was
  checked, so a damaged or hostile archive could fill memory or disk; it now stops at
  the size the directory gives, and an entry with no file name is skipped.
- **2026-10-08, where settings live.** The maintainer's rule: what ProPresenter has a
  file for is kept in that file; only what is the app's alone goes in the app's
  settings. Look at what real files hold before choosing (group hotkeys turned out to be
  in `Configuration/Groups`, not `KeyMappings`).
- **2026-10-10, autogen-proto.** Pages once named the wrong proto folder because a
  summary said so; the build file had always used `autogen-proto`. Check the build file.
- **2026-10-11, "actually used".** From real services: rename and delete a
  presentation, the filter box, groups and labels from the slide menu. Since then a
  fault costs a real service.
- **2026-10-23.** ProPresenter drops unknown fields (R6): the reason for
  `<workspace>/SimplePresenter/`.
- **2026-11-07.** Multi-row selection, Delete, add-under with feedback. A `.mov`
  refused in a drag was not the app's filter (it takes `.mov`); a refused drag is now
  logged with what came.
- **2026-11-08.** After live services: an import had silently kept the library's older
  copies, so the import now asks (R44); media dropped on a slide takes over how the old
  media played and relabels the slide (R35), because a news video dropped on a slide had
  played silently as a background for five minutes.
- **Do not repeat:** asking which drag is active inside a drop handler (it is over by
  then: read the drop's source); numbering a renamed presentation to make it unique (a
  rename that comes out as another name is a surprise: refuse); trusting a zip's
  directory size or zip64 locator.

## 5. What is Qt's or Linux's and does not carry over

- `QSaveFile`: the atomic replace of R3.
- `QFileSystemWatcher` (inotify) plus a single-shot `QTimer`: R50.
- `QCollator` in numeric, case-insensitive mode: R18's order.
- `QUuid`, `QUrl` (percent-encoding and `file://` to path), `QStandardPaths`
  (Documents, the app's data folder), `QSettings`.
- `QFile::moveToTrash`: the freedesktop Trash.
- D-Bus `org.freedesktop.FileManager1.ShowItems` for "show in folder", falling back to
  opening the folder (`Catalog::showInFolder`).
- `QVariantMap`/`QVariantList` as the data handed to QML, and `Q_INVOKABLE` functions
  returning error strings. A port wants typed values instead; keep "flat, complete,
  settled at read time".
- `QThread::create`, `QThreadPool`, queued `invokeMethod` back to the main thread.
- zlib (`inflate`, `crc32`) under the zip reader.
- Qt Quick's drag and drop (`Drag.keys`, `DropArea`, "text/uri-list" for files from
  another application) in the sidebar lists.
- Linux paths: a reference written here has a `file:///home/...` address and no
  `platform`.

## 6. Building it again: Apple

**Protobuf.** SwiftProtobuf (Apache 2.0, safe for the App Store; a dependency for the
maintainer to agree to). Generate with `protoc --proto_path=<autogen-proto>
--swift_out=<dir> --swift_opt=Visibility=Public <the .proto files>` and the
`protoc-gen-swift` plugin; the files carry `swift_prefix = "RVData_"`, so the types are
`RVData_Presentation`, `RVData_PlaylistDocument`, `RVData_URL`, `RVData_UUID` (whose
field is `string`). Start from the 48 names in `CMakeLists.txt`. SwiftProtobuf keeps
unknown fields through a binary parse and serialize (`unknownFields`): known. Unknown
enum values in proto3 are kept as `.UNRECOGNIZED(Int)`: known. To check on the machine,
before any feature writes: parse and serialize untouched each kind of real file and
compare bytes, then compare `protoc --decode` text if the bytes differ (field order of
unknown fields, and how `customOptions.proto`'s import of descriptor.proto generates).
Only the binary format keeps unknown fields: never go through JSON or text. The
maintainer's other repository, `greyshirtguy/Pro7ChordEditor`, already has a Swift app
reading and writing `.pro` files from these protos; read its notes first.

**Files.** Atomic replace: `Data.write(to:options: .atomic)` or
`FileManager.replaceItemAt` (known). Trash: `FileManager.trashItem(at:resultingItemURL:)`
(known on macOS; to check in the sandbox). Reveal:
`NSWorkspace.shared.activateFileViewerSelecting`. Watching: `DispatchSource` file-system
object sources per folder, or FSEvents for the tree, with the same 150 ms settle and the
same "tell the views only if different". Natural order:
`localizedStandardCompare`. Folding (R46): `decomposedStringWithCompatibilityMapping`,
lower-case, then the same filter over unicode scalars (do not use
`folding(options:)` alone: check it against `tst_searchindex`'s cases). UUID:
`UUID().uuidString` is already capitals with hyphens. Zip: there is no public zip
reader in the SDK; port `zipreader.cpp` over the `Compression` framework or zlib (both
in the SDK) so that its tolerance for ProPresenter's archives is kept.

**References on a Mac.** Here ProPresenter's files are on their native system: write
references as ProPresenter for Mac writes them, `platform = PLATFORM_MACOS` included (to
check: decode a file ProPresenter has just written and copy its form exactly, including
which root it uses for a file outside its folder). Reading can then honour the other
roots natively (home, Documents, Downloads, Music, Pictures, Movies, Desktop, Application
Support, boot volume): a [GUESS] at their meaning from their names, to check.
**A trap that Linux never met:** with own workspace copies on a Mac that also has
ProPresenter, step 2 of R15 (the address as recorded) will often resolve into
ProPresenter's live folder. For a presentation that would mean opening, and then writing
to, ProPresenter's own file. A port must not follow a recorded address that leaves the
open workspace for anything it may write (presentations, themes); for media, reading
outside is harmless but the sandbox will usually refuse it, and step 3 then finds the
copy by name.

**Sandbox (App Store).** `~/Documents/SimplePresenter/WorkSpaces` cannot simply be
opened. Either keep workspaces in the app's container (its Documents folder) or have the
user choose the folder once and keep a security-scoped bookmark
(`com.apple.security.files.user-selected.read-write`, `bookmarks.app-scope`); the
"folders beside it are the picker's workspaces" rule then needs access to the parent,
so the folder to choose is `WorkSpaces` itself. Edit Backups go under the container's
Application Support. An import that copies from ProPresenter's folder is a
user-selected read.

**Model and threads.** Typed, immutable Swift values for document, slide and element,
built once per read, shared by the grid, the output and the thumbnails. Parse off the
main actor and hand the result over (last request wins); the Linux app parses at the
click and can afford to, but an iPad reading through a file provider cannot assume a
fast disk. The catalog is one `@MainActor` object with typed lists and a revision.

**UI.** The sidebar's lists are dense and change often: `NSOutlineView`/`NSTableView`
on the Mac for speed, with drag and drop by pasteboard types for "presentation",
"playlist" and file URLs; SwiftUI is fine for the two panels and the search window.

### On the iPad

Keep: the workspace opened through the Files app (`UIDocumentPickerViewController` for a
folder, a security-scoped bookmark, `startAccessingSecurityScopedResource`), libraries,
playlists and their rows, opening presentations, a row's arrangement, search and the
filter box. Read and write through `NSFileCoordinator`, since the folder may belong to a
file provider (iCloud Drive files may need downloading first:
`startDownloadingUbiquitousItem`; to check how an atomic replace behaves there). Simplify:
one workspace at a time, chosen by the picker, no "folders beside it". Leave out of the
first form (my suggestion, not decided by the maintainer): new, renamed and deleted
libraries and presentations, playlist import, multi-row copy and paste, drags from other
apps. Quick Edit of words still obeys R1 to R7, backups included (in the app's container).
Touch replaces right-click menus with long-press context menus.

## 7. Building it again: Windows

**Protobuf.** `Google.Protobuf` (BSD-3-Clause) with `Grpc.Tools` in the project
(`<Protobuf Include="...\autogen-proto\*.proto" ProtoRoot="...\autogen-proto"
GrpcServices="None" />`) or `protoc --csharp_out`. The files carry `csharp_namespace =
"Pro.SerializationInterop.RVProtoData"`; nested messages are under `Types`
(`URL.Types.LocalRelativePath`). Google.Protobuf keeps unknown fields on parse and
writes them back by default (since 3.5): known; do not parse with
`WithDiscardUnknownFields(true)`. Unknown proto3 enum values stay as their number:
known. Message fields are null when absent, which is the presence test; scalars need
`HasX` only for proto3 `optional`. Same byte-comparison check as on Apple before
anything writes.

**Files.** Workspaces under
`Environment.GetFolderPath(SpecialFolder.MyDocuments)\SimplePresenter\WorkSpaces`; Edit
Backups under `%LOCALAPPDATA%\SimplePresenter` (unpackaged) or
`ApplicationData.Current.LocalFolder` (packaged): to choose. Atomic replace: write a
temporary file in the same folder, flush, then `File.Replace(temp, target, null)` or
`File.Move(temp, target, overwrite: true)` (known; `File.Replace` needs the target to
exist). Watching: `FileSystemWatcher` per folder with the 150 ms settle (it raises
several events per save, and can overflow its buffer: on `Error`, rescan). Recycle Bin:
`Microsoft.VisualBasic.FileIO.FileSystem.DeleteFile(path, UIOption.OnlyErrorDialogs,
RecycleOption.SendToRecycleBin)` or `IFileOperation` (to check which suits WinUI 3).
Reveal: `explorer.exe /select,"<path>"` or `SHOpenFolderAndSelectItems`. Natural order:
`StrCmpLogicalW` by P/Invoke, or a small comparer checked against the same cases.
Folding: `Normalize(NormalizationForm.FormKD)`, `ToLowerInvariant`, then the filter by
`char.IsLetterOrDigit` and `UnicodeCategory.NonSpacingMark`. UUID:
`Guid.NewGuid().ToString("D").ToUpperInvariant()`. Zip: `System.IO.Compression.ZipArchive`
may reject ProPresenter's archives for the reason R44 gives (to check with a real
export); if it does, port `zipreader.cpp` over `DeflateStream`. Keep the "stop at the
size the directory gives" check either way.

**Names.** `presentationName` only guards against `/` and a leading dot. Windows also
forbids `\ : * ? " < > |`, names ending in a dot or space, and reserved names (CON, NUL,
COM1...). Extend the rule there (the maintainer's old Windows chord editor failed on
exactly this). The file system is case-insensitive, so "a name the library has already"
is by that.

**References on Windows.** Write as ProPresenter for Windows writes
(`PLATFORM_WIN32`). Not known here, to check on a real file before writing any:
whether `local.path` uses forward slashes, the exact form of `absolute_string`
(`file:///C:/...`), and what an `external` reference to another drive looks like. Read
both separators. The live-folder trap of section 6 applies equally.

**Model, threads, UI.** As Apple: immutable records, parsed with `Task.Run`, handed to
the UI thread by the `DispatcherQueue`. Lists as `ListView`/`ItemsRepeater` with
virtualization; `TreeView` is slower and the tree is drawn flat with depth here anyway.
Drag and drop through `DataPackage` (`StorageItems` for files from Explorer).

## 8. Tests that hold it

Unit tests (`tests/unit/`), plain rules that port almost line for line:
- `tst_playlistrows.cpp` (10 cases), on a playlist laid out as ProPresenter writes one
  with an unknown field, an unopenable row and a hidden row: a heading is made as
  ProPresenter writes one; renamed and recoloured with nothing else touched; a playlist
  given the rows it has is as it was to the byte; rows that stay keep their ids and all
  else; a presentation asked for twice is two rows; a row named by id is not taken by a
  look-alike; a kept heading takes the colour asked and a presentation the arrangement;
  what cannot be leaves the playlist as it was; rows added under a row or at the end;
  a playlist given nothing keeps only what is hidden.
- `tst_playlistactions.cpp` (7): reads the audio bin's action as ProPresenter writes it
  and one with every field; another kind with a playlist in it is not one; a new one is
  the playlist alone; Always Retrigger changed with all else kept (unknown field
  included); another playlist lets the item go; none without a playlist.
- `tst_labelfile.cpp` (7): a label goes on the action that shows the slide; no colour
  writes none; taking it off takes it out of the cue; a cue with no slide has nothing to
  label; presets read as ProPresenter wrote them (see-through white is none); add,
  change, remove keep the rest of the file, unknown included; the first label makes the
  file.
- `tst_searchindex.cpp` (8): folding; narrowing by every word; a heading kept for its
  rows; nothing typed finds nothing; names before words, each alphabetical; every word in
  any order; the line that has the words; the limit.
- `tst_zipreader.cpp` (3): reads and copies out stored and deflated entries; an entry
  that inflates to 40 MB against 100 bytes said is damaged at once; a wrong checksum.

Scripted tests (`tests/ui/t/`, need the maintainer's fixtures):
- `library` (43 checks): the filter box in a library and a playlist; rename in place
  from each (file, name inside, rows, the show going on, the log); a taken name refused;
  Delete asks and moves to the Trash. `after_library` in `tests/ui/run.py` then decodes
  the files with `protoc` and checks only the name, and the rows' name and file,
  differ.
- `rows` (43): Ctrl and Shift selection, Delete, add-under from search, copy and paste.
  `after_rows` checks the playlists file row by row: only the rows that went and came
  differ.
- `playlistimport` (11): the question, Cancel, Keep What Is Here, Replace Them, the
  backup, the log.
- `search` (22), `switch` (13: timers, props and stage layouts go with the workspace and
  no file is made in the one left), `drop` (61: files dragged onto and between slides and
  into the bin, how each then plays), `link` (60: a text box linked to a timer, read
  from a ProPresenter file; mostly Parts 05 and 13).

Benchmark lines: "startup: ..." (four) and "open <presentation>: to its slides all being
drawn" / "open again ...". Baseline on the 2017 laptop: 78 ms words, 274 ms shapes,
78 ms pictures.

What a port should test first, in this order: (1) round trip of every kind of file,
untouched, bytes equal or decoded text equal; (2) each one-shot change, checking by
decoded diff that only the intended lines differ, on a file with an unknown field
planted in it; (3) a no-op change leaves the file's bytes and modification time alone;
(4) the five unit test files above. Good shared vectors: `folded()` input/output pairs;
`narrowed` and `find` cases; a small made-up workspace with its expected `nodes`,
`items` and slide maps as JSON; a set of `URL` messages with the path each should
resolve to in a given folder tree; `presentationName` pairs; the zip archives
`tst_zipreader` builds.

## 9. Open questions and guesses

Only a real ProPresenter, or the maintainer, can settle these:
- That ProPresenter opens a presentation, a playlists file or a labels file that
  started in this app (R22, R31, R37). Untested.
- That a new presentation there starts with one slide; that a heading with no colour is
  a `header` with no `color` (R41); how a media bin playlist action is written (R45).
- Whether ProPresenter goes by a row's arrangement id before its name (R39), and by the
  row's destination or the file's (R40).
- What ProPresenter does with the rows of a deleted presentation; where it offers Rename
  and Delete; how it selects rows and what it shows after Delete (R32, R33, R43).
- What its playlist import asks when things are already there (R44); how its filter box
  and search match (R46 to R48).
- That it ignores `<workspace>/SimplePresenter/` (R6).
- What references look like when ProPresenter for Mac and for Windows write them
  outside the show folder, and the Windows forms altogether (sections 6 and 7); what the
  other roots resolve to.
- Whether ProPresenter keeps `last_modified_date` current and whether anything reads it;
  the app does not maintain it (R22).
- Whether a port should write `platform` and its own `application_info` stamp
  differently from Linux (which writes none and "7.16.2"): to decide with the
  maintainer once real files from each platform have been looked at.

Things in the Linux app a port may want to do differently, to raise rather than copy
silently:
- By-name lookup takes "the first of a name" in the order the file system lists the
  tree, which is not a defined order; two files of one name in different folders can
  resolve either way.
- A row whose file resolves by its recorded address may be outside the workspace (see
  the trap in section 6).
- Presentations and playlists are parsed on the main thread at the click.
- `Search::find`'s `limit` cuts after ordering by name, so words-only hits can be cut
  entirely by many name hits.
