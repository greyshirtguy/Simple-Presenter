# Tests

Two kinds, for two kinds of mistake.

## Unit tests: `tests/unit/`

The parts of the app that are plain rules are written so that they can be tried by
themselves: no window, no workspace on disk, nothing drawn. A unit test sets such a part
up from plain values, does one thing to it and looks at what came of it. They take a few
milliseconds, so they can be run after every change.

```
cmake --build build          # they are built with the app
ctest --test-dir build       # add --output-on-failure to see what failed
```

So far there are seventy-five:

| Test | What it tries |
| --- | --- |
| `tst_lookfile` | The looks in ProPresenter's set-up file (`src/lookfile.h`): what each gives each screen, the live look as a look of its own (made from a saved one, changed by itself, saved as that one, made again), a theme known by its place whatever computer named it, the messages and the announcements switched for one screen, a screen given a mask and having it taken away, the video input layer switched for a screen, and changes that leave the rest of the file alone |
| `tst_videoinputfile` | The workspace's video inputs in ProPresenter's set-up file (`src/videoinputfile.h`): the list read as ProPresenter writes it; an input added last, renamed and removed, with all else in the file kept, and a workspace with no such file given one; ProPresenter's Video Input Action read, one made as it writes one, and one there already given another input with the rest kept; a shape's fill as an input by its place; the mode Automatic takes, the largest picture up to 1920 by 1080 at its fastest; and a device's own sound found among the audio inputs by its name |
| `tst_maskfile` | The masks in ProPresenter's set-up file (`src/maskfile.h`), on a file made as ProPresenter might have left one: the masks read in the file's order, each with its slide whole; a new one, with nothing on it and a name no other has; one renamed; one removed, which takes it from every look that gave it to a screen; a workspace with no file given one for its first mask; and after each, that the screens, the looks and the rest of the file are as they were |
| `tst_chords` | Chords (`src/chords.h`): a chord's parts, changing key, the four notations, a key's own chords, what a typed chord might become, the stretch of the words a chord is written over in the file (with words, and with none), ChordPro there and back, a song read from a ChordPro file; and which sharps and flats are drawn as ♯ and ♭, held to the cases the chord editors for the Mac and Windows are held to (`tests/unit/data/signs.json`, copied from the same place as `tst_rtfstandins`'s, whose `tools/signs.py` made it) |
| `tst_sheethints` | The line of hints under the chord sheet (`src/sheethints.h`): what it says for each thing the person can be about (typing, an emptied box on a chord, carrying a chord of the sheet's or of the strip's, Ctrl held, over the strip, on a chord, on a word, nobody at the sheet), in the words the Mac and Windows chord editors have, each beginning with a capital; and how many go into a width, the last left off, but the two on copying and pasting put one under the other and made smaller instead, and how tall the line then is |
| `tst_songselect` | A song read from the lyrics file SongSelect gives out (`src/songselect.h`): the title, the parts under their labels and a part with no label, the details at the foot (authors, song number, year and publishers), what is not a part, line endings of any kind, and which lines are labels |
| `tst_rtfstandins` | A line of chords with no words changed where it stands in an RTF (`src/rtfstandins.h`): held to the cases the chord editors for the Mac and Windows are held to (`tests/unit/data/`, copied from [Pro7 Chord Editor](https://github.com/greyshirtguy/Pro7ChordEditor)'s `testdata/vectors`, whose `tools/standins.py` made them and is the rule's reference), so that all three write the same bytes; and its reader of RTF to what the app's own reader makes of the same samples |
| `tst_thememath` | Which text box of a slide goes into which text box of a theme (`src/thememath.h`): by name, by size, in order |
| `tst_searchindex` | Finding presentations by their names and words (`src/searchindex.h`): capitals, punctuation and accents, the order of what is found, the line that is shown; and a list on the screen narrowed to the names that have what was typed, a playlist's headings with it |
| `tst_ndisetup` | Reading NDI's installer (`src/ndisetup.h`): finding the licence it shows and the archive it carries, and not being fooled by something that is not it |
| `tst_decklinkformats` | What a screen sent out through a Blackmagic DeckLink card is sent as (`src/decklinkformats.h`): the formats offered, in the menu's order, each with its size, its rate and the code Blackmagic's SDK gives it; pictures made straight from premultiplied, rounded, never past white, and a pixel with nothing on it left alone; and the beat the screens are drawn on together: when a pass is due, which screens it takes, when each is next, and, played through a second of a transition, three outputs of one format drawn in every pass together, one that fell out of step back with them at the next, and outputs of two rates each drawn no oftener than its own frames come; and screens kept to a card's own frames: due a lead before each, a moment just gone still now, never twice in one of them, one whose card has no frame free not waited for, a card whose frames are longer than its format says kept to through a second of a transition, and the lead itself; and the outputs of one screen: which of them the others are kept to (the one whose frames begin first, and not changed for a hair), how far apart their frames begin, the lead that hands them over mid-stretch, frames ready as a frame begins held until just after, how long a pass is taken to take (not by the one held up), and ready together or not at all |
| `tst_httpapi` | The rules of the HTTP API (`src/httpapi.h`): requests read as they come, whole or in pieces, with their query and body, the path kept as it came as well as with its escapes undone, a client that waits to be told before it sends its body told once, and what is not HTTP refused; responses, JSON with CR LF CR LF after it, and chunks written as ProPresenter writes them; paths matched to ProPresenter's routes, words before parts; what `status/updates` takes, every stream Companion's module asks for among it; an id found by UUID, name or index in ProPresenter's order |
| `tst_httpapidoc` | The API's pages of documentation (`src/httpapidoc.h`): every route with a line of its own or said to answer nothing, and no line for a route there is not; what the page lists held to what the window's answerer has a case for, whose source it reads; the description's paths, the parts of each said once, its headings, what a route takes in its query and its body, and what it answers with; the description as the page loads it, a line of JavaScript; the page's files, each one the app carries; and which paths are of the page's folder |
| `tst_proremote` | ProPresenter Remote's side of the API (`src/proremote.h`): the key made of a password and the AES-256 CTR sealing and opening, against published vectors; a WebSocket's opening and frames, whole, masked, in pieces, too large or wrong; and the Remote's requests read and its answers written as ProPresenter's are |
| `tst_slidepictures` | The pictures of slides for the API (`src/slidepictures.h`): the size and kind asked for read as ProPresenter reads them, the checkerboard's squares, what is asked of the second process and what it answers, and the name a picture is kept in the cache by |
| `tst_timeline` | ProPresenter's timeline (`src/timeline.h`), on a presentation made as ProPresenter 22 writes one, with fields it knows nothing of: the cues read from the new list or the old one, slides named "Cue" and their place through the groups, a piece's length from its action or its media; what a playhead passing triggers and in what order, what a timeline started part way does, and which place of a slide that comes up twice is taken; and cues put on, moved and taken off, the old list copied over and left, the length and Loop, and whether it follows timecode and from what timecode, with everything else kept |
| `tst_timelineplayer` | What plays a timeline (`src/timelineplayer.h`), on the real clock with timelines of fractions of a second: its cues said due at their times and in order, stopping at its end or going round; started part way; paused, moved and rewound while it plays; stopped by another presentation; read again while it plays; recording, kept and not done until it is written; the playhead told only while something shows it; and following a timecode: started where it is told, with what is in force there said as entered, put right when it is a little out with nothing done again, sent there when it is far out, let go, and not going round while it follows |
| `tst_ltc` | Timecode read out of sound (`src/ltc.h`), on sound made for it (`ltcmaker.h`): a run read frame by frame, each said to end where its last bit does; every rate there is, at several sound cards' rates and from a source running fast and slow, with how fast it is going told from the frames' lengths; a signal turned over, quiet, off centre and with hiss; sound handed over in pieces of any size; a jump, and silence between two runs, with the first and last frame of each run read; what is not timecode (silence, hiss, a tone, music of a kind, timecode played backwards) read as none; and a frame whose digits are no time let go |
| `tst_timecode` | The rules of timecode (`src/timecode.h`): ProPresenter's four formats by its numbers; a timecode as a clock and back, as it is written and as it is typed; frames counted, with and without the dropping of frames at 29.97, and what that is in real time; when a sample was heard, from pieces of sound handed over late, and after sound was lost; a start and a jump believed at their second frame, one frame out of place passed over, a stop when the frames do, frames given late all at once, a source a little fast kept to; sound to frames to where the timecode is, as the app does it; and which presentation of a playlist the timecode is in |
| `tst_mediasettings` | What a piece of media's Media Inspector sets (`src/mediasettings.h`, `src/mediaeffects.h`), on media laid out as ProPresenter writes it with fields the app does not know: read as the inspector shows it; a change that changes the fields it names and nothing else, byte for byte; a value that cannot be changing nothing at all; trimming, and an out point at the end being none; effects kept by their ids, added from the catalogue and taken off, and added and taken off again leaving the media as it was; what a new effect is and what its shader is given; ProPresenter's forty, each once; another file keeping what still makes sense |
| `tst_httpapijson` | What the HTTP API's answers are made of (`src/httpapijson.h`): ids and colours; the slides now and next; where the show is, and nowhere; times as ProPresenter writes them; how a timer stands, and timers of each kind; a look for each audience screen; props and messages with their tokens; clear groups and macros in ProPresenter's words; libraries' UUIDs made from their names; playlist trees, and the media and audio ones |
| `tst_extendedapi` | The extended API's table of operations and who may ask (`src/extendedapi.h`): each operation named once, with a path of its own whose parts are its fields; a request found by its method and path, a theme's slide by its own path, a part with a slash in it kept one part; what an MCP tool takes and what the OpenAPI description has, both made of the table; the page for people (`docs/features/extended-api.md`) held to having every operation; and the requests turned away: all while it is off, another computer unless it is let in, a web page from elsewhere, and a name that is not this computer's |
| `tst_extendedapijson` | What the extended API sends and takes (`src/extendedapijson.h`): names to snake case and back, colours as a web page writes them, the app's maps as JSON has them; a text's format, its runs said and read back, a run taking what it does not say from the look there was; an element read as what is on it, what is switched off left out; what is sent to change one sorted into the app's own names and values, only what differs, an element sent back whole changing nothing, and what cannot be said so; a slide, a presentation in each amount of detail, a theme's slide and a playlist's rows. And, by reading `src/proconvert.cpp`, that the properties it lets through are exactly those the editor's own change reads |
| `tst_presentationedit` | A presentation's slides, groups and arrangements, and what is on a slide, changed as the extended API asks (`src/presentationedit.h`, `src/slideedit.h`), on a presentation built as ProPresenter writes one, with fields it knows nothing of on the presentation, a cue and an element: slides added in each place, a slide of words looking as its neighbour does, one made as it is described; a slide's words typed over keeping how they are set, its label, notes, background and whether it is enabled; a group begun at a slide; a slide moved and removed; a group renamed to one of the workspace's, recoloured, moved and removed with its slides; an arrangement made, changed and selected; a presentation made from a description; an element added, changed, reordered and taken off. After each, what the change was not about as it was, to the byte, and what cannot be done changing nothing |
| `tst_playlistrows` | The rows of a playlist changed as the extended API asks (`src/playlistrows.h`), on a playlist laid out as ProPresenter writes one, with a field it knows nothing of, a hidden row and a row of a kind the app does not open: a heading made as ProPresenter writes one, renamed and recoloured only where it differs; a playlist given a whole list of rows, the rows that stay keeping their ids and all else of them to the byte, a presentation asked for twice two rows, a row named by its id not taken by what looks like it, a heading's colour and a presentation's arrangement taken, the hidden rows kept; rows added under a row or at the end, the rows there were left where they are; and what cannot be leaving the playlist as it was |
| `tst_mcp` | MCP on top of the extended API (`src/mcp.h`, `src/mcpstdio.h`): the tools made of the table, each saying whether it reads, adds or changes; a conversation begun as the protocol's earlier revisions begin one, a notification taken and not answered, several messages at once; requests as its current revision has them, each saying its revision, the server discovered, a revision not spoken refused with those that are, what a request must say of its client, a method that revision has not; over HTTP, headers that must agree with the body; a tool's arguments sorted into its operation's path, query and body, a theme's slide asked for with `theme`; an operation that did not go through as a tool's error with its reason; and an HTTP response read when all of it has come, for the app started with `--mcp` |
| `tst_screenfile` | The list of a workspace's screens in ProPresenter's set-up file (`src/screenfile.h`): what a workspace with no file has, what adding, renaming and removing a screen write, a screen of two outputs side by side made and undone (its second output written as ProPresenter 7 wrote one, from a file it wrote), and that the rest of a file ProPresenter wrote goes back as it came |
| `tst_pptx` | Export to PowerPoint (`src/pptx*.h`), on files and text made for the purpose: the zip written and read back; ProPresenter's RTF read as ProToPPTX reads it; a font's names as Office goes by them; a deck written as a PowerPoint file, every part good XML and every value within the standard's ranges; a made-up presentation read slide for slide (its order with an arrangement and without, a background carried on, a slide turned off, notes, sections, a cut-out filled with what is behind it, title case, a face that is not installed named as Office knows it); a blur and an invert; a stopped export leaving nothing behind. And, only when given one (`PPTX_PRESENTATION`), a presentation of someone's own exported, printing numbers and the report's notes, never words |
| `tst_groupedit` | Putting slides into another group as ProPresenter does (`src/groupedit.h`): the whole group from its first slide, a split from a later one, what becomes of the arrangements, and that nothing else of the presentation is touched |
| `tst_arrangementedit` | A presentation's arrangements (`src/arrangementedit.h`), on a presentation built as ProPresenter writes one: a new one of every group once in Master's order, a copy straight after what it is a copy of, a name made free with a number, renaming and the names that are refused, removing the one selected and another, a group put in at each kind of gap, every move of every place against the list worked the long way, one coming up of a group taken out; and after each, the groups, the slides and the other arrangements as they were to the byte |
| `tst_labelfile` | Slide labels (`src/labelfile.h`): a label put on a slide's cue and taken off again, and the workspace's list of labels kept ready read, added to, changed and shortened with the rest of the file kept |
| `tst_decodingchoice` | Who decodes video (`src/decodingchoice.h`): who has the say as the app starts (the command line, the setting of three values, the environment as it was found, the guard), what Qt's variable is then set to, and what is said of it |
| `tst_decodingguard` | The guard on hardware video decoding (`src/decodingguard.h`), on folders made up to look like a system's: which graphics chip video would be decoded on, what of nouveau's firmware is looked for and where, and which computers are then held back |
| `tst_dragstart` | When a press becomes a drag (`src/dragstart.h`): twelve pixels away, straight, and the button held for 150 ms, both and not either; a press that shifts a few pixels, however long, and a sweep made within the first moment, however far, are not one; and the steady clock QML measures a press by |
| `tst_slidenumber` | A slide asked for by its number (`src/slidenumber.h`): what the digits typed so far make, what Backspace leaves of them, and which slide of a presentation a number is, or that none is |
| `tst_builds` | ProPresenter's builds (`src/builds.h`) and its transitions as its files know them (`src/transitionkinds.h`), on a lower third laid out as ProPresenter wrote one, with fields the app does not know: the builds read in the file's order, and those it does not name after them; when each runs, With Slide, With Previous and After Previous with their delays, and the steps On Click makes; a build added as ProPresenter makes one, taken off, changed (its start, its delay, its direction, another transition altogether, and put back as ProPresenter has it to begin with), and moved in the order, with nothing else of the slide changed, byte for byte, and moved back to the slide as it came; the slide's own transition set and taken off again, leaving the slide as it came; what cannot be, changing nothing; With Previous timed from when the build before was set going, before its delay (ProPresenter's lower third: the underline 0.2 s after the name); a slide dressed in a theme for a screen taking the theme's builds and its order; ProPresenter's forty-three, each once |
| `tst_communications` | Communication devices (`src/communications.h`): ProPresenter's list of devices read as connections from a file laid out as ProPresenter writes one (JSON, each device's parser XML in UTF-16 in base 64), its MIDI and RossTalk devices with their ids, names, ports and Auto Reconnect, and a kind this app has not counted; this app's own file, a list for each workspace, each kept when another is written, and the MIDI Map beside them, which leaves nothing of itself when it is ProPresenter's own again; what is wrong with a device; a command of words from its format and its values' ranges; a MIDI note's bytes; an HTTP request's address, headers and body; a MIDI Note On and a Custom Control made byte for byte as ProPresenter wrote them, read back, and changed with what else the action had kept; an HTTP request in ProPresenter's general form, with nothing in it ProPresenter does not define; ProPresenter's MIDI Map, its 33 notes, a note to its command, Auto Fill, and notes' names |
| `tst_playlistactions` | The actions that play a playlist of the media bin or of the audio bin (`src/playlistactions.h`): ProPresenter's Audio Bin Playlist read as ProPresenter wrote one (the playlist by id and name and nothing else), and one with all the file allows (an item, Select Playlist, Always Retrigger); another kind with a playlist in it not taken for one; a new one made as ProPresenter makes its own, byte for byte but for the type; Always Retrigger changed with the item, Select Playlist, the action's label and delay and a field this app knows nothing of all kept; another playlist letting the item go; and one with no playlist not made |
| `tst_elementorder` | Where an element dragged up or down the editor's list of a slide's elements lands (`src/elementorder.h`): the top of the list is the front and under its last row the back, a gap just over or just under the element changes nothing, and every element of a pile let go at every gap, against the list worked the long way |
| `tst_colortriggers` | A timer's Color Triggers (`src/colortriggers.h`): which is in force as a countdown comes down (ProPresenter's own example: orange at 1:00, yellow at 0:30, red for the last ten seconds and through an overrun; and its stage layouts' one red at nothing) and as an elapsed time goes up; two at one time; and a trigger's time written as ProPresenter writes it and read back as it is typed, and what is not a time |
| `tst_linejoin` | A text box's lines made one (`src/linejoin.h`), as Single Line and Replace Line Returns draw it: a verse's raised number first and red words, each run keeping its look; the delimiter between lines in the look of the run before it, a line break within a paragraph counting as a line's end; lines trimmed and empty ones left out; the first paragraph's alignment and spacing; and a text with nothing in it |
| `tst_bible` | Bibles (`src/bible.h`, `src/biblexml.h`), on Bibles made up in the test: the 66 books' names, short forms and ids; a passage as people type it (`john 3 16`, `Jn 3:16-18`, `Matt 1 2 3`, `Ps 23`, `Gen 1:1-2:3`, `Ruth 1-2`, a list of verses, a book of one chapter) and as it is written back; the verses of a passage, across chapters, cut at a chapter's end, and what is said for a book or chapter the Bible has not; the verse after and before a passage, across chapters and books; reading each of the four kinds of XML file, with its red letters, notes and titles left out, and books found by number, name or order; and the three Bibles that come with the app (`bibles/`), read with the app's reader, their books, chapters and verses counted and nothing of their words looked at |
| `tst_bibleflow` | How a passage is flowed across slides (`src/bibleflow.h`), on made-up words with a stand-in for the text box: a passage's words with their verses and red; what each place between two words costs; Fill as ProPresenter fills; Even making as many slides as Fill, never a scrap at the end, breaking at a full stop or a comma near the middle rather than between two words, not leaving a word or two of a phrase alone, and breaking a phrase longer than a slide; a word wider than the box on a slide of its own; Break on New Verse; and slides kept as they were, at the start, the end or the middle of a passage that has grown, the words either side flowed each by itself |
| `tst_apibible` | api.bible (`src/apibible.h`), on answers made in the test in api.bible's shape: the list of Bibles; the ids a passage is asked by; a passage's verses read from its JSON, the words of Jesus in red and notes left out; the verses wanted taken from whole chapters; what is said for each kind of refusal; and what FUMS is told |
| `tst_reflow` | The reflow editor's rules for a slide's words (`src/reflow.h`), on texts made in the test: where a slide is split for a caret, with the spaces around it going to neither slide and a line of chords alone not taken for space; a stretch taken with its look, a break taken with a line on either side of it; two texts joined; words typed over, a line break typed, everything deleted; the chords of a split slide, of two joined, and of a split joined again; and a text's fills going with its runs, a part cut keeping them and two joined numbering the second's as the first has them |
| `tst_clearfile` | Clear groups (`src/clearfile.h`): the group a workspace with no file is taken to have, written as ProPresenter's own is; a file of ProPresenter's read; a layer taken out and put back where it was; a group made, renamed, moved and removed; its picture, its tint and whether its button is shown; and that the rest of the file, and what is not known of in it, is kept |
| `tst_showstate` | The rules of the show (`src/showstate.h`): what a slide going live puts on the output and in what order, when the media it brings is started and when what is playing is left to, what a slide's actions do, what clearing leaves, what a clear group clears, how props stack and give way, what a macro does, where a step takes the show, Next and a click on the slide running its On Click builds before it goes on, a slide's communication actions handed out to be sent, how the show follows a presentation that is read again, and one that is renamed under it; and the audio layer: music one at a time, sound effects over it and each other, what follows a piece that has ended, and what clears which; the messages: several at once, one that goes by itself after its time, what clears them, and an action that shows one; and what the stage is told; the announcements: a presentation sent there goes to their layer, with media of its own under its slide, and the show stays where it was, what clears them, and stepping from where they are; and going on by itself: a slide's Go To Next Timer and its presentation's Slide Show, which of them wins, what stops it, the show and the announcements each by their own time, and a presentation that would never stop being stopped; and an action that plays a playlist of either bin: from its first row that is here, or the one it names, found by its id or its name, left to play on when the playlist is playing (whichever of its rows), started again from the first with Always Retrigger, music so played followed by the next; a message shown with the words an action gives its tokens; and a video of a media playlist that has played to its end followed as its Next Cue says (the next with a file, the first, a row it names, one at random), only where it was played from its playlist and is still the one on the layer; and disabled slides: passed over by Next and Previous, a Go To Next Timer and the announcements going round, round to the first that is not disabled, and shown when asked for by themselves |
| `tst_audiocue` | How a piece of audio plays (`src/audiocue.h`), on a row of the audio bin made as ProPresenter writes one: whether it stops, goes round or is followed by the next, whether it is music or a sound effect, how loud and how long; each of those changed, with a look at what else of the row is still as it was, to the byte; and what a new row is given |
| `tst_mediacue` | What follows a row of a media playlist when its video ends, ProPresenter's Next Cue (`src/mediacue.h`): a row as ProPresenter writes one read as followed by nothing; each kind read as the cue says it, a cue to go to by its id; anything to follow making the video stop at its end, with the rest of the row as it was; a cue to go to named and taken away again; nothing written that is as asked, or no such thing; and a picture, which has no going round to stop |
| `tst_playbackmarkers` | ProPresenter's Playback Markers (`src/playbackmarkers.h`), on a media action as ProPresenter writes one: a video or audio takes them and a picture does not; a new one's colour, at random, one its media's others have not; added in the order of their times, and taken away to the byte; renamed, recoloured and moved; their actions added, changed and taken off; a duplicate with ids of its own; and which marker a stage link means (first, previous, next, last, by name) |
| `tst_ccli` | The copyright display (`src/ccli.h`): the settings in ProPresenter's CCLI file read and changed with the rest kept; what a workspace with none has; a presentation's details; the line its details make by the layout, a detail it has not leaving its words out; and which slides show it |
| `tst_calendarfile` | ProPresenter's Calendar (`src/calendarfile.h`), on a calendar made as ProPresenter wrote the one looked at: read; each change (a name, a description, a start, the days, "ends on", the calendar on and off) changing that and nothing else, to the byte; an action written in both of the file's forms as ProPresenter writes them, another action the event had kept; events added and deleted; when events come due, once, every week, through the end of summer time on Sydney's clock, up to "ends on" and not on a day left out; how late one may still run; the window's list both ways; and dates and times written and typed |
| `tst_textscroller` | ProPresenter's Scrolling Text (`src/textscroller.h`): the two boxes of ProPresenter's that were looked at, read; each change of the editor's (the way the words go, the speed, repeating, the gap, starting off the box, the feathering, switched off) changing that and nothing else, to the byte, a field ProPresenter's descriptions do not name kept; a box switched to scrolling given ProPresenter's settings for a new one, or keeping its own; how fast a Speed is; and where the words are as they go, once and over and over |
| `tst_disabledatefile` | Disable dates (`src/disabledatefile.h`), this app's own: a file of them with keys the app does not know, read, and one that says too little left out; a date set, changed and taken out, with the rest of the file kept, its unknown keys included; a file that is not one said to be so; where the file is; and which dates have come and which is next |
| `tst_backgroundsoundfile` | Backgrounds played with their sound (`src/backgroundsoundfile.h`), this app's own: a file of them with keys the app does not know, read, with one that says too little, and the same slide twice, left out; a slide put in, put in again and taken out, with the rest of the file kept, its unknown keys included; a file that is not one said to be so; and where the file is |
| `tst_audiolevel` | The arithmetic of sound (`src/audiolevel.h`): the loudest sample of each channel of a stretch of sound, however its samples are written; how far up a meter that comes, by decibels, and how the meter rises and falls; and that two pieces crossing are together as loud all the way as either is alone |
| `tst_clocktext` | How a date and a time are written for a text box linked to the system clock (`src/clocktext.h`): each of the five ways ProPresenter names for each, the twelve and the twenty-four hour clock, both together, in the words of the locale it is given, and where in a pattern the clock goes |
| `tst_messagefile` | Messages (`src/messagefile.h`), on a file made as ProPresenter wrote the one that was looked at: a message read; a text as its words and its tokens in order; a message made, named, moved and removed; a text with tokens of each kind written as the file keeps them, a token the message has left as it is and one no longer in the text taken out; what a token is given; its theme; how it goes away; and after each, what else of the file is still as it was, to the byte; and what an action that shows a message gives its tokens, read as ProPresenter writes it (a timer token's setting among them), and words given to its text tokens with all else it says kept |
| `tst_audiomix` | The app's own mixer (`src/audiomix.h`), with no sound device and no player: sound pushed into feeds as a player's thread would, and mixed as a device's thread asks for it; what is heard where, by the routing, Mute, Solo and the test tone; channels' gains; a file at another rate brought to the device's; nothing heard until a feed has its fill, which is what a player hands over at once and the device takes at once (the device's first read, which fills Qt's own buffer, not counted), and a short sound heard all the same; a feed that leaves faded out and let go of; and a device whose clock runs fast kept up with, with no gap |
| `tst_capturesettings` | The rules about how a capture is set (`src/capturesettings.h`): ProPresenter's codecs and frame rates by their numbers, and which the app makes; what ProPresenter's API calls each codec, and which are listed for a file and for a stream; a stream's Encoding to and from its name; the sizes a picture can be; what stops a capture starting; a stream's address with its key, and without it for the log; what a file is called, and a name no file has yet; how a time is shown; where the sound goes; which encoders are tried, and the quality a graphics card's is run at for a stream |
| `tst_capturefile` | A workspace's capture settings in ProPresenter's set-up file (`src/capturefile.h`), on a file shaped as ProPresenter 7 wrote the maintainer's: read; each kind of change written with everything else exactly as it was, and a change that changes nothing writing nothing; destinations kept, taken out and put in; where a file is saved, with ProPresenter's own reference to a folder kept until another is chosen; the sound's routing changed and changed back to the byte; presets saved, chosen, replaced and removed; a workspace with no such file; Resi kept until another is chosen; a file that cannot be read left alone |
| `tst_captureencoder` | What compresses a capture and writes it (`src/captureencoder.h`), with no window, screen or streaming service: pictures handed over and a mixer's sound, and the file that comes of it opened again (its size, the spacing of its pictures, its colours, its sound); H.265; silence where there is no mixer; pictures that come faster than they can be compressed let go of and counted, with the thread that hands them over never kept waiting; a server (FFmpeg's own, listening on this computer) sent H.264 and AAC from a whole picture; a server that is not there said so, with the file going on and a stop not waiting on it; what cannot start saying why; and the try-out of an encoder |
| `tst_captureaction` | ProPresenter's Capture action (`src/captureaction.h`): a start, with and without a preset, and a stop, read and told in words; made new; one changed into the other; and what a stop of ProPresenter's holds kept |
| `tst_audiorouting` | Where sound goes (`src/audiorouting.h`): ProPresenter's Auto for a piece of media, as its files have it, and for the device; matrices cut to size and clicked; who is heard by Mute and Solo; a channel's gain by its decibels; the ramps; and what a player is told of a media's sound, nothing for media ProPresenter writes as it is, and the rest from its fields |
| `tst_audiosetupfile` | The app's channels of sound in ProPresenter's set-up file (`src/audiosetupfile.h`), on folders made for the purpose: what is read from a workspace with no file and from one as ProPresenter writes it (four channels, a device of six with its matrix, and an output for SDI and NDI); what each change writes; and that the rest of the file, the device and its matrix most of all, goes back as it came |
| `tst_mediachannels` | How many channels of sound a file has (`src/mediachannels.h`), read from files made for the purpose: WAV files of two and of six channels (the second with its layout said, as a surround file says it), a file that is not media, and one that is not there |
| `tst_framepacing` | When a screen playing a video draws what else moves on it (`src/framepacing.h`): how long a frame of the video lasts, from when they came, one late frame not counting; the moments after a frame for videos of the usual rates on a 60 Hz screen and on a 50 Hz one; and when a video counts as stopped |
| `tst_delayline` | The rules of a screen's video delay (`src/delayline.h`): which picture held is shown when, on a screen of sixty frames a second, with a picture drawn at each frame or now and then, a little before or after its moment; when the next is due; how many to hold |
| `tst_slideselection` | The slides selected (`src/slideselection.h`): a click with Ctrl adding a slide or letting it go, the live slide counted in; one with Shift adding every slide from the last one selected, or from the live one, or from the first; and what a change goes to, the slides selected or, with none, every slide |
| `tst_textformat` | The Text button's formats (`src/textformat.h`): what a run and a box are given, and only what differs from what they have; the size's arrows stepping each run's own size, never below a point, and the other numbers' each one's own, the opacity kept from 0 to 1 and the angle turned round; a face by its style's name; an outline turned on at three hundredths of a run's size, and by its colour alone; a shadow's colour turning it on; what many runs and boxes have in common, a key dropped for good at the first that differs |
| `tst_textfills` | ProPresenter's fills of a text's letters (`src/textfills.h`), on attributes made as ProPresenter writes them: a fill of the whole text and fills over ranges, the runs cut where a range begins or ends inside one and a paragraph break counted as one; the same fill over two ranges one fill; ranges read before the whole text's fill; a gradient's stops spread where the file has them at one place; a blur's size and saturation; a video filling nothing; which fills the graphics chip draws. And the fills written back from the runs: texts as ProPresenter writes them, not changed, byte for byte; the ranges written again for new words, each a copy of the file's own with what the app does not know of in it, over a paragraph break where it went over one; a fill set over all the words as ProPresenter writes one, over some of them as a range, the words' colour the text's own; back to a colour; a fill changed keeping the rest of the file's; a media fill given a file; a blur's amount shared over a slide, of words and shapes |
| `tst_fontnames` | Font names (`src/fontnames.h`), as the maintainer's CMG Sans has them: Qt's name for a family it has from two foundries (`CMG Sans [ULA ]`) made the family's own again, and a menu's list with each family once; what to ask Qt for to have a face of one of the foundries; style names compared whatever their spacing and case; the style part of a PostScript name |
| `tst_textshadow` | The shadow a slide's words cast, painted in a picture of its own (`src/textshadow.h`): MultiEffect's measured blur read off its table; a dot's shadow where the offset puts it, with all of the dot's cover, spread as far as the sigma asked for and in the colour asked for, at each size the picture is worked out at; what is under it left as it was; none for a colour with no opacity |
| `tst_zipreader` | The zip reader the playlist import reads ProPresenter's exported playlists with (`src/zipreader.h`): an archive laid out as a zip writer lays one out, read and copied out; and an entry that inflates to more than the directory says, found out as it goes past that and not after it has filled the memory or the disk |
| `tst_sourcesweep` | A sweep of the screens' scripts (`qml/`) for Qt's own animations, which the brief keeps off anything that moves on a screen (AGENTS.md): the files of what is drawn on an audience or a stage screen looked through, their comments aside, and the test failing on one |

**Adding one.** A part can be unit tested if it compiles without the windows: it takes
what it needs as values and says what is to happen as values, where the code round it
would reach for a window or a file. `src/showstate.h` says how that is done for the
show: the rules change a small struct and return a list of what is then to be done
outside, and the object QML talks to (`src/show.h`) carries the list out. Put the test
in `tests/unit/`, give `tests/unit/CMakeLists.txt` an executable for it built from the
part's sources alone, and add it with `add_test`.

## Scripted tests: `tests/ui/`

These work the whole app as someone would. Each is a QML script (`tests/ui/t/<name>.qml`)
that the app loads into its operator window and runs: it clicks, drags and types with
`testInput`, looks at what the windows then hold and show, and prints a line for each
thing it checks, `ok` or `FAILED`. A test fails as well if the app does not then end as
an app that was closed ends: one that crashes on its way out has failed, however its
checks went. (It used to pass. `sound` looks at what such a crash came of: that the
system's sound service has no stream of the app's left once it has begun to quit.) And
every test fails if the program's own ending is run once the app has closed: the app
ends the process before it, because Qt now and then crashes there (the end of `main` in
`src/main.cpp`), and the test hook says so if it is run after all.

```
cmake -B build-tests -G Ninja -DSIMPLEPRESENTER_TEST_HOOK=ON
cmake --build build-tests
tests/ui/run.py                  # all of them: about half an hour
tests/ui/run.py props stage      # or some
tests/ui/run.py --list
```

**The door.** A script gets into the app by `--script <file>`, which is only there in a
build made with `-DSIMPLEPRESENTER_TEST_HOOK=ON` (`src/testhook.h`). The build that is
used and the one that is packaged do not have it; hence a build folder of its own.

**Nothing of a run touches the real desktop, settings or workspaces.**

- Every test gets a fresh copy of the workspace it runs on, fresh settings and a
  documents folder of its own, in a folder made for the run under the system's
  temporary folder.
- Most tests need the windows really drawn, by the graphics card, with a pointer and a
  keyboard that behave as real ones do. They get a desktop of their own: a GNOME Shell
  with no screen, on a session bus of its own, started for the run and stopped after
  it. Nothing of it shows anywhere. (The few that can do without are drawn into memory.)
- Sound goes into a private audio service with sinks that play to nowhere
  (`tests/ui/audio/`): one of two channels, which is the system's own choice there, and
  one of six and one of eight, for where the app's channels go. The real service and
  the sound card are not touched. A test can have one of them recorded all the while
  it runs (`record=` in `run.py`), for its checks afterwards to say what was heard on
  which channel: by PipeWire's own recorder, told the sink's own order of channels, as
  anything else moves them about.

It needs `gnome-shell`, `pipewire`, `wireplumber` and `protoc` (which the build needs
anyway), all of which Ubuntu's desktop has.

One test, `screens`, has a desktop to itself with two displays, to send screens to. It
also sends a screen over NDI if NDI's library is there to be found ([docs/features/ndi.md](../docs/features/ndi.md) says
where the app looks; `NDI_RUNTIME_DIR_V6=<folder> tests/ui/run.py screens` points it at
one), and checks what the app says without it if not. While it runs with the library, a
source called "Test Screen" is on the local network for a few seconds. It also checks
that a screen set to a display fills that display the first time it is shown, which a
desktop that puts a new window where it likes had once stopped.

Another, `ndisetup`, tries getting NDI's library through the app: the panel that comes
up, NDI's licence shown and declined and agreed to, and the screen going on the network
once the library is in place. It does not download anything: it is pointed at a copy
of NDI's installer kept on this computer (`third_party/ndi-sdk/download/`, which is not
in the repository), and where there is no such copy it tries what the app says when
the download fails instead.

And `httpapi` switches the HTTP API on in the settings and is a client of it on the
network, as Companion would be, writing its requests and reading what comes back as
bytes: the head and body as ProPresenter writes them, a stream of several things at
once and a chunked GET, what a slide taken live through it draws on the output against
what a click on it drew, and a presentation, a timer, the stage message and the
audience screens worked through it. Switched off, it lets its clients go.

And `extendedapi` is a client of the app's own API in the same way: off until its switch
in the settings is on, and then answered with why; a web page from elsewhere and a name
that is not this computer's turned away; a library and a presentation made through it,
in the window's lists and opened there; a slide changed while its presentation is being
viewed and live, which the window then shows and draws, the output left as it was until
the slide is next shown and then drawn as changed; slides added before the live one,
which the show follows; a presentation open in the editor left alone; an element changed
and a shape added, which the output draws; a theme made and put on; a playlist laid out
with headings, and given a whole list of rows; a presentation copied and the copy
deleted, to the Trash; MCP spoken both ways; and the log. `run.py` then reads the files
with `protoc`: a presentation of ProPresenter's own of which the test changed two slides
has nothing else changed, and a copy of it as it was is kept; and what was made are
files as ProPresenter keeps them. What carries the operations out
(`src/extendedapirun.h`) is tried by this test alone: it works on a whole workspace.
It asks for the pages of documentation too, ProPresenter's API's and the app's own:
each page, the description it draws and what draws it, and that the app's own is not
there while its API is off. (That a browser draws them, and that a request tried from
one is carried out, was looked at by hand in a browser: the tests have no browser.)

And `quickedit` puts a slide's words right with Quick Edit: the panel up from the slide's
menu, over the slide's thumbnail at about twice its size and the window behind not
darkened, with its text box being typed in, words typed where the caret was put, Ctrl+B
doing nothing, a drag not moving the box, and Esc keeping it all, with the file holding
the words in the box's own formatting and nothing else of the slide changed, while the
output keeps what it had; a click outside writing nothing; and between boxes, Delete
and the arrows doing nothing and Tab going back to typing. And `mediainspector` works
the Media Inspector on a picture of four colours, made for it, and on a short video:
each setting (flipped, turned, cropped, stretched, an effect) told by the colours at
known points of its preview, in the file at once, then on the output and in the
operator's preview when the slide is shown again, and in the thumbnails, effect and
all; every one of
the effects drawn; another file in its place; a video's trim and picture set from the
inspector's player, and the video then starting at its in point and stopping at its out
point; a row of the media bin; and an element's picture fill turned in the editor,
drawn so there, and undone. And `builds` runs ProPresenter's builds, on a presentation
of blocks of colour made for it: on the output and in the operator's preview, each
block not there before its Build In and there after it, the other way round for a Build
Out, and a wipe half there half way through, at moments worked out from the times the
slide's steps were given; the presentation's own transition and a slide's own made in
place of the one chosen; Next running a slide's On Click builds one at a time before it
goes on, and a click on the slide doing the same; the thumbnails whole throughout. Then
the editor's Build tab: a build added, given another start, a delay, another
transition and a direction, a second added, the two dragged into another order and that
undone, one taken off and the other reset, the slide's own transition taken off; and
the file then holding just that, read with `protoc`. And `themebuilds` runs a theme's
builds on the screen a look dresses in it: the maintainer's "L3rd Name - Animated",
given the output by the look that the Names Library's slides make live by their macro,
the name not there while the slide comes in, wiped in, and the whole lower third
wiped out again some five seconds later, the underline (With Previous with 5.2 s)
0.2 s after the name (After Previous with 5 s) as in ProPresenter, on the output and
in the operator's preview, from when the look made it so, and on the next slide from
the slide; and the theme's slide in the editor's Build tab, with no Build In for the
slide.

And `devices` works communication devices on a workspace given ProPresenter's own
devices file and a presentation with ProPresenter's own MIDI Note On and Custom Control:
ProPresenter's two devices offered and added in Settings → Devices, connected (the
RossTalk one to a stand-in switcher `run.py` keeps on this computer), an HTTP Requests
device added, all kept in this app's file; an HTTP request added to a slide through Add
Action → Communication. Then the show, end to end: the first slide's note sent to Midi
Through, the kernel's own MIDI loop, heard back from it, and taking the next slide live
by the MIDI Map, whose Custom Control reaches the switcher; the next slide's request
reaching a stand-in web server with its headers and its body; the MIDI Map's Auto Fill
moving the note away, after which it does nothing. ALSA's own `aseqdump` listens on
Midi Through from outside the app, and the files are read with `protoc` after. (So the
test sends notes on this computer's Midi Through: anything else listening there hears
them.)

And `playacts` works the actions that play a playlist of either bin and the one that
shows a message, on a media bin, an audio bin, two messages and a presentation of
blocks of the test's own (the pictures and the tones in the test's folder): a media
playlist from Add Action, in its folder, and given Always Retrigger from its icon's
menu; an audio playlist, a message and a media playlist dragged out of their lists onto
slides and a macro (a folder of playlists not taken); the panel for a message's tokens,
and a message with none needing nothing more. Then the show: the output and the
operator's preview showing the playlist's first picture round the slide's block, left
to play on when it is playing, started again with Always Retrigger; music from the
audio playlist followed by the next; a message shown with the action's words and then
from its tab with its own; and ProPresenter's own two actions, one finding its playlist
by name. The files are read with `protoc` after: each action as ProPresenter writes its
kind, ProPresenter's own to the byte, and the messages file untouched.

And `videoinputs` works video inputs on a workspace whose ProPresenter has one, with no
camera: with `SP_TEST_VIDEOINPUT` set (which `run.py` does for it), the app has a
pretend device more, whose picture is one colour the test changes. ProPresenter's own
input read from its file, one added and renamed in Settings → Inputs, the pretend device
chosen, its preview and a thumbnail taken of it; the media bin's Video Inputs, an input
clicked onto the layer and seen on the output and in the operator's preview, following
the device's colour, taken off one screen by a look and given back, cleared by its
button, and let go once nothing shows it; ProPresenter's HTTP API listing the inputs,
triggering one by name, saying the layer is on and clearing it; Video Input from Add
Action, an input dragged out of the bin onto a slide, the input changed from the
action's menu, the slide shown and Clear All; and the fill: Video Input chosen in the
editor, drawn live there, another input and a scale chosen, all undone to the byte, and
the slide on the output with the input in its shape, its thumbnail showing the input's
own thumbnail and holding nothing. The files are read with `protoc` after:
ProPresenter's input as it was, the added one with nothing of this computer's in it,
the actions and the fill as ProPresenter writes them, and the rest as it was.

And `transports` works the tabs over the transport and the media bin's Next Cue, on a
media bin, an audio bin and a presentation of the test's own (three videos of three
seconds and a long one, made with ffmpeg in the test's folder, and a long tone): Next
Cue's menu and its choices, a still having none; a run of the three videos on the output
and in the operator's preview, each going on as its row says (the next, a row it names,
the first), and Random; the media's tab working the long video, paused and played; a
presentation sent to the announcements with the long video under its slide, the
announcements' tab working that video and not the other; the long tone from the audio
bin, its tab working it, a sound effect over it not taking its place, paused and played
on from where it was; and with everything cleared, nothing to work. The media bin is
read with `protoc` after: each row's Next Cue as ProPresenter keeps it, and the rest as
it was.

And `timecode` works ProPresenter's Timecode, on a media bin of the test's own (a video
of ffmpeg's moving test picture, made in the test's folder) and two songs of the Act
workspace put in a playlist: a timeline's Timecode box ticked and its start typed, a
start that is no timecode refused; the Timecode window opened by the clock beside them,
its figures, its word and its list of the playlist; then, with the timecode made here,
a timeline following from where the timecode is, its slide live and its video started
part way; jumps, with the same video sent there and found in step with its timeline to
two frames (by its own player's place, and by what `MediaChase` measured, which the test
prints); a jump within one slide's time not triggering the slide again; a jump into the
other song's timeline and out of both; a slide taken live by hand stopping the timeline
until the timecode next jumps; a stop, with the video held, and playing on in step. Then
the same from sound: the private desktop has a sound input, "Test source" (see
`tests/ui/audio`), and a test declared with `play` has a sound file of its own played
into it once the app's log says the app is listening (see `play_when` in `run.py`); the
file is timecode at thirty frames a second on its second channel, made in the test's
folder (`write_timecode`), with a tone on its first, so the test hears a start, a jump
into the other song and a stop as a rig would send them, and hears nothing on the
channel with the tone. Last, a text box set in the editor to show ProPresenter's
Timecode, written to the file and drawn on the output. The song is read with `protoc`
after: the box and the start as ProPresenter keeps them, and nothing outside its
timeline changed.

And `capture` works ProPresenter's Capture, with what it needs made in the test's own
folder: a picture whose quarters are four colours, a video that flashes and beeps at the
same moments, and two servers that are FFmpeg's own, listening on this computer, of which
the first takes three seconds of a stream and goes away and the second is there two
seconds later. The Live button, in its place in the toolbar with ProPresenter's picture,
and the Capture Settings window, with ProPresenter's rows for a file and for a stream, a
key shown as dots and a preset saved, chosen and undone by a change; a capture to a file, looked at as it is handed to the encoder (each colour in
its quarter, the right way up) with the button green, its menu as ProPresenter's and the
settings held while it runs; the flashing video captured; an encoder that is held up,
which is caution and yellow; a stream started through the API to the server that goes
away, red while it is gone and green when the next is found, with a copy saved through
the gap; the API's settings, its codecs by ProPresenter's names for them, and its
refusals; a file made by the processor's own
encoder; a slide's Capture actions starting and stopping it; a stage screen as the
source; and a capture left running as the app closes. Afterwards the files themselves
are read with FFmpeg and not by the app: each a whole file of the size, rate and codecs
it was set to, the four colours in the file and in what the server was sent, how far a
beep is from its flash (within a fifteenth of a second, and said), both servers sent the
stream; and the workspace's file and the presentation are read with `protoc`: the
capture's settings and its preset in ProPresenter's own, everything else as it was, and
the two actions as ProPresenter writes them. The stream's key is looked for in the log
and is not there.

And `markers` works playback markers, on a media bin and an audio bin of the test's own
(a video made with ffmpeg in the test's folder, a still, a tone): the Media Inspector's
Playback Markers tab for the video and none for the still; markers added at the player
and by a right click on the bar, each a colour the other has not, renamed, given a
Clear and a prop's Trigger, coloured from the menu and with Other…'s picker, duplicated,
deleted, dragged along the bar by its flag (the player following) and moved to the
player, and a flag clicked; the video played over a live slide, the
first marker clearing the slide and the second putting the prop on as playback reaches
them; the transport's Marker menu, and its flags: on the top of the handle, a click on
the bar under one still the slider's, one dragged (shown as it goes, the live video left
where it is) and kept, and run at its new time as the video plays on, its right-click
menu and Rename; the audio tab's flag; a stage layout's box linked in the
editor to the previous marker's name in its colour, empty before it and drawn red after;
and the tone's Inspector, with that tab alone, and its marker run as it plays. The bins
are read with `protoc` after.

And `copyright` works the copyright display, on a workspace with no file of it:
Settings → Copyright, ProPresenter's layout and its example, the display enabled (which
makes the file), a licence number, the first and last slides, a chip taken out and one
added; Edit Template, the editor on the template and its box moved; a presentation's
details typed in the editor's Presentation tab; and the line on the first and last slides
on the output and in the operator's preview, drawn, and on no other. The files are read
with `protoc` after.

And `calendar` works the Calendar, on a workspace with no calendar and a playlist the test
makes of two of its presentations: the toolbar's button opening its window; an event added,
named, given a time a few seconds on and a macro from the Action menu, the calendar
enabled, and the macro run at its time; a second given one presentation of the playlist,
the playlist marked in the library, and the presentation live on its first slide at its
time, on the output too; Test; the days of the week, the list each way, and "ends on"; an
event whose time passes while the calendar is off not run when it is switched on; one
deleted from its menu; the list's colours as drawn; the window put away by the button and
by its own close, and opened again; and the app quitting with it open. The file is read
with `protoc` after.

`disabled` works disabled slides, on "It Is Well" of the Demo workspace, which has a slide
ProPresenter disabled: that slide listed and faded, in the slides and the editor's list;
Next and Previous passing over it; a click showing it, and Next going on from it; Enable
Slide and Disable Slide from a slide's menu, kept in the file; a Go To Next Timer passing
over a disabled slide; and the next slide the operator is shown being the next that is
not disabled. The file is read with `protoc` after: three cues changed, and nothing else.

`scrolling` works Scrolling Text, on the same presentation, whose slides have thirteen
boxes ProPresenter made to scroll, behind the lyrics: on the output the box's words going
by one shader, at the speed its slider says, and drawn moving; going in the operator's
preview and still in the thumbnail and the editor; the editor's Text tab with
ProPresenter's settings, changed (going right, from off the box, quicker, feathered at one
end, once), shown again so, and gone once across; switched off and on again; and set
going down, its words then as wide as the box. The file is read with `protoc` after.

`guide` works the guide: the ? at the right of the toolbar putting up its window, which
shows `docs/guide.md` from its first heading on, made rich text from its Markdown with its
links in the app's orange, the app's line in it; the button again and the window's own
close putting it away; and the app quitting with it open. (Esc is not tried: the test's
desktop makes no window active that a person's own click did not open.)

`frames` counts the output's frames as slides change, on slides with nothing that moves and
no shadows: a cut is drawn once, and not again a moment later for the textures a transition
would be drawn from; five cuts over a video from the media bin draw a frame of their own
each at most (VideoTiming in `src/benchmark.h`, through the test hook); a dissolve is drawn
at the screen's refreshes, a frame at each, and ends when it should. (Words with a shadow
are drawn through layers of Qt's, which draw two frames more after any change, whatever the
app does; on those slides the counts are not this app's to keep.)

The scrolling test (`scrolling`) also checks, at every sync of the output, that the words
move on by the same in each frame (a probe of the benchmark's, MotionTiming in
`src/benchmark.h`): Qt's own animations stepped by a timer of their own, and one frame in
twenty-five or so, every 0.4 s, moved them twice as far.

The Screen Preview test (`screenpreview`) also checks that what moves on the output moves
in a picture of it on the stage: a slide brought in by its transition, mixed in the
picture too, and a box of words that scrolls, with the stage's pixels along its line
changing; the same in the operator window's preview of the stage, and the preview of the
output making the output's transition, each unless its switch in Settings → Windows is
off.

`disabledates` works disable dates, on "Holy Holy Holy" of the Demo workspace, with a file
of dates the runner leaves in the workspace before the app starts, one of them long past:
at open that slide disabled and the date gone from the file; then from a slide's menu,
Disable On…, the panel with the start of tomorrow, a time a few seconds on typed and said in
words, one that cannot be read, saved; the slide marked in the grid, its menu saying the
date, the file having it; at that time the slide disabled and its mark gone; a date set
and taken off with Remove Date; and a time that has passed, disabling a slide at once. The
presentation is read with `protoc` after (three cues disabled, each in that alone), and the
file of dates (none left, its own key kept).

And `decklink` sends a screen out through a Blackmagic DeckLink card's output, with no
card: with `SP_TEST_DECKLINK` set (which `run.py` does for it), the app pretends two
outputs, one that can key as a linked pair of connectors can, and one that cannot, and
keeps each picture it would have handed the card for the test to look at. Everything
but the handing over is the app's own: the menu, the formats, the alpha settings, the
drawing, the reading back, starting and stopping, and two screens at once, drawn in the
same passes and handed over together, halfway through a dissolve as much as after a
change. Whether a real card takes what it is given is not tested here.

`videodelay` gives the first audience screen a video delay of twelve frames in Settings →
Screens: a picture of four colours put on the media layer reaches the output that much
later, the right way up and only where the screen's scene is (the window's title bar
still over it), while the operator's preview has it at once; taken off, it goes late
too; at none, a change is at once again. Then a screen through a pretend card, which is
drawn with its rows the other way up: delayed by the card's frames, and the right way up
too.

`cardclock` sets the Clock Source, with the same pretend outputs, whose own frames are
made two percent longer than their format's (a card's clock is not the computer's): by
the app's clock, through a dissolve of three seconds, the frames handed to the card come
at every point of its frames, and now and then two in one; with an output chosen from
the Clock Source's menu, one in each of them, never two, and the screen's settings saying
what it is drawn by; then Automatic again.

`textfills` shows presentations of the test's own made of ProPresenter's text fills
(run.py's `prepare_textfills`), each slide over a picture of four colours, and looks at
what is drawn as shares of a colour where the letters are: letters filled with an invert
are the picture inverted, cyan over the red, magenta over the green, and not their own
black, on the output, in the operator's preview and in a thumbnail; with a blur, the red
and the blue mixed where they meet, which the picture beside them is not; cut out of a
navy box, the red behind it; with a picture, its colours where the box has them; a
gradient over the first three letters, and the rest their own black; a box blurred; an
oval inverted inside it, and the red as it was at the corner of its box. In the editor,
the invert over the slide's picture, and letters filled with a blur of nothing half
see-through white. Two letters typed before the gradient's take its fill, and the file,
read afterwards with protoc, has the gradient's one range over the five, its stops as
they were. Then the Text tab's Fill menu, ProPresenter's six, on the first slide's words:
Background Blur, its sliders and ProPresenter's note, the Blur slider setting its amount;
Text Gradient, its angle set to 0, its first colour yellow at the left of the words, at the
right once swapped, Use object bounds for gradient ticked; a picture given to the words,
drawn there, with ProPresenter's gear and magnifier beside its name, Stretch to Fill, the
Media Inspector on it turning it half round, drawn so; and Text Color, the words their
own black again, the file with no fill left in it. And on a slide of blurred words over a
blurred box, the words' blur set: the box's is the same, in the editor and in the file.
Then the Shape tab on the blurred box: its Fill menu saying Background Blur, with the
sliders and the note, the Blur slider setting it; Background Invert, the red behind it
cyan; and Colour again.

`pptx` exports a presentation of the test's own (run.py's `prepare_pptx`: two groups, an
arrangement, a picture behind the first slide, a picture that is not there, notes) by a
right click on its row: the panel drawn over the window with ProToPPTX's options, an
option changed being kept; exported into the test's own folder (the file dialog passed
over), it says how many slides went where and lists the missing picture; the file is read
back through the test door (`zipEntries`, `zipText`): its slides' words in Master's order,
the picture as the first slide's background and kept on the next, the notes, the groups
as sections; the log says so; exported again in its arrangement's order, the chorus
first. And a Demo presentation with a video: the video goes into the file with a still,
and starts by itself.

`combined` makes a second audience screen Combined, two outputs side by side, with the
two card outputs the app pretends for its tests: one screen twice as wide, with a line
for its second output in the settings. Each output given a card output, a picture of
four colours on the media layer is split between them, red over blue at the right edge
of the left one and green over white at the left of the right one, drawn in the same
pass and handed over together; the operator's preview is of the whole screen, twice as
wide as high; a slide of 1920x1080 is centred on it, as ProPresenter has it (a block at
a slide's left edge in the left output's right half, one at its right edge in the right
output's left half, and both in the preview); the second output in a window shows the
right half; and Single again takes the second output's settings away.

`combinedsync` makes the first audience screen Combined, the one whose scene plays the
videos, each of its outputs one of the pretended card outputs at 1080p59.94, whose
frames begin three milliseconds apart. By Automatic they are drawn by the frames of the
one whose frames begin first, which the settings say beside each, with how far apart
their frames begin, and the log says once. What each output is handed is kept pass by
pass, and the left output's colour near its right edge held against the right's near
its left: through twenty seconds of a video every frame of which is another grey they
are never apart, each pass hands both their frames between the same two frames of both
(three milliseconds apart in them, never the rest of a frame, and never within a
millisecond of where either's begin), and the same with the two outputs the other way
round; nor are they apart through dissolves and cuts between a dark picture and a light
one, or between slides that are a bar of colour across the whole slide. (Before the
video's frames were handed to every scene in one turn of the app's thread, this failed
in one pass of a thousand.)

`slidesize` makes slides another size (`src/slidesize.h`), on two presentations of its
own of 1920x1080 with a block at a slide's left or right edge. No warning sign over one
while the audience screen is 1920x1080; the screen made Combined, 3840x1080, the sign is
there and drawn, and the slide is drawn in the middle half of the operator's preview.
The sign's menu has the screen's size; picked, every slide is 3840x1080, the block
twice as wide and as far along, as high and as far down, the sign gone and the slide
drawn across the whole preview, and its thumbnails 32:9 and filled by the slide in the
grid, Table View and Easy View, and at the smallest. A background video's three icons
on a slide of Demo's, one over another in a 16:9 thumbnail; the slide made 3840x1080,
side by side in its thumbnail at the smallest, inside it. Then the editor's
Presentation tab: the size, Custom, the sign drawn, the copyright details under them;
the screen picked, the block in the right third of the slide the editor draws and of
its thumbnail in the list, 32:9, as one step to undo; words typed in a text box; a
height typed, the block twice as far down and twice as high, the words twice the size
and drawn twice as high, the list's thumbnail 16:9; undone, the words as they were;
undone to the start.
The files are read with `protoc` after: the first is as it was but for the two widths,
the second as it was to the byte.

`statistics` ticks Show Performance Statistics On Screen: the audience screen shows its
lines, lit at its top left, and the operator's preview does not; given a video delay
they say so, shown at once over the delayed picture; unticked, they are gone.

`fonts` makes up a family for itself, from two of the system's Lato files copied into
its own fonts folder and renamed there by a fontconfig file of its own as they are read:
"Test Sans", its Regular from one foundry and its Light from another, as the
maintainer's CMG Sans is. A box's words named Light by its PostScript name are drawn
lighter than Regular in the editor, on the output and in the operator's preview; the
editor's font box calls the family by its own name, not missing, and lists it once;
picking it, or a family in Qt's form with its foundry, writes the family's own name and
the face's real PostScript name; and a face named by another maker's name is drawn in
the family's face of its style.

`textformat` works the Text button, on a song of the Act workspace that ProPresenter
wrote. Slides are selected with Ctrl and with Shift, with a blue ring drawn round each
and nothing taken live, and let go of with Esc, a click alone and another presentation.
A size typed with none selected goes to every slide. With two selected, the arrows, a
colour, the alignments, the outline, the shadow, the capitals, the style and the family
go to theirs alone, each looked at in the file, with all else in it as it was. The red
is drawn on the output, in the operator's preview and in the thumbnail, and not in
another's. An empty box left with nothing typed changes nothing, and Up in it steps each
run's own size. Revert puts the file back byte for byte. Apply This Text Style to All is
tried from the show's slide menu and from the editor's, where undoing it leaves the file
byte for byte as it was.

**What a run leaves.** A line for each test, and its failures:

```
props       60 ok, 0 failed, 0 QML errors
```

A test whose app has not quit by its time limit has failed too, though every check
passed: an app that does not quit when it is told to is a fault (a window that would not
close once kept it running with no windows).

The run's folder has every test's full output (`logs/<name>.log`) and the pictures it
took (`frames/<name>/`). It is removed if every test passed, and kept, with its path
printed, if any did not or if `--keep` was given.

**The workspaces the tests run on are not in the repository.** They are in
`tests/ui/fixtures/`, which git is told to leave alone, because they are snapshots of
real workspaces: the presentations are songs and services, and their words are not this
repository's to publish. The scripts go by what is in them (the names of presentations,
the number of slides, the colour of a macro), so they cannot simply be pointed at any
other workspace. On a computer without that folder the scripted tests say so and stop;
the unit tests run anywhere.

What the folder holds:

| In `tests/ui/fixtures/` | What it is |
| --- | --- |
| `workspaces/Demo` | Presentations and playlists; its `Media` is a link to a real media folder, which is only read |
| `workspaces/ProPresenter MR` | Presentations, timers, props, stage layouts and playlists as ProPresenter itself wrote them |
| `workspaces/Act` | The same presentations with ProPresenter's macros, groups, its own account of the workspace (screens and looks) and its themes |
| `workspaces/Shapes` | One presentation and two pictures, for the editor |
| `songs/` | Two songs with chords, as Multitracks and ProPresenter wrote them, which the five `chords` tests copy into their workspaces |

The `bible` and `bible2` tests need nothing more of them (`bible` also finds a verse in the KJV that comes with the
app, and looks only at whether it was found): `run.py` writes a Bible of its
own making into the test's copy of the workspace (every verse is "Made up words of verse
…"), and for `bible` plays api.bible itself, on a port of this computer, with a made-up
key, a Bible of the same kind and FUMS. No Bible's words are in the tests, and the tests
ask nothing of the internet. `bible2` uses a theme the Act workspace has, whose Bible
slide's verse box is Single Line, which its slides keep.
| `made/` | Small videos and pictures made for the tests: one keyframe in twenty seconds, dark until nine seconds in, VP9, HEVC, one with sound |

**A trap in them: a playlist's row can lead out of the test.** A row of a playlist says
where its presentation is twice over, by the path from the workspace's folder and by
the file's whole address on the computer the row was made on, and a row is found by the
first of those that is there. The fixtures' rows were made on the maintainer's
computer, in a real workspace. So for as long as a test's copy of a presentation is
where the row says, the row finds the copy; but **a test that deletes or renames the
copy sends the row to the real file**, and whatever the test then does to that row it
does to somebody's song. A test that takes presentations away or renames them has to
give its workspace rows that lead nowhere real first: `prepare_library` in `run.py`
rewrites every address as ProPresenter writes one on a Mac.

**Writing one.** Start from a short one (`t/rapid.qml`). A script is a `QtObject` with a
list of steps; each step does something and says how many milliseconds to wait before
the next, so that the app can draw in between. Where the script has `//COMMON`, the
runner puts in the helpers every script shares (`t/common.txt`: `check()`, finding an
item by its `objectName`, clicking it, the panel it is in scrolled to it first if it is out
of sight there, as a person would); `t/lib.js` has more. Because the script is
loaded in the operator window's own scope, it calls the window's functions and reads its
properties by name. Then give it a line in the `TESTS` table of `run.py`, which says the
workspace it runs on and whether it has to be really drawn.

**Dragging in one.** A press becomes a drag only once the button has been held a moment
(`src/dragstart.h`), so a drag made all in one step, press, moves and release at once, is
taken as a click made in passing, and drags nothing. `drag()` in `t/common.txt`, and the
scripts' own `dragTo()`, call `testInput.hold(200)` after the press, which has the app
wait as a hand holds the button; or press in one step and move in the next.

**Pictures.** The pictures of the chord editors and the show controls in the README and
in [docs/features](../docs/features) were taken this way and not by hand: a script that
sets a scene and calls `testInput.grab("name")`, run with `--keep`, leaves
`frames/<test>/name.png` in the run's folder. For pictures at twice the
size, as a high-density display would show the app, give the test's line in `TESTS`
`env={"QT_SCALE_FACTOR": "2"}` and the test desktop a display large enough for the
window, with `SP_TEST_MONITOR=3840x2160 tests/ui/run.py <test> --keep`. Such a script
is not a test, and is not kept here.

## And two more, in the app itself

`SimplePresenter --selftest <dir>` saves pictures of a fixed run for comparing before
and after a change to anything that draws, and `benchmark/run.py` times a fixed run
against a baseline. [docs/how-it-is-made.md](../docs/how-it-is-made.md) has both.
