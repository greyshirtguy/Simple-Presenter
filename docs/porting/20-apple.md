[Porting](README.md)

# The Apple apps: macOS and iPadOS

This page is for the session that builds the Mac app and the iPad app. It says what each
job of the Linux app becomes on Apple's platforms, how the code should be laid out so that
the two apps share one core, how each is handed out (the Mac app by download, the iPad
app through the App Store), and what that asks of each. The iPad's own page
([21-ipad.md](21-ipad.md)) has what is different there. Read
[02-the-shape-of-a-port.md](02-the-shape-of-a-port.md) first: this page fills that shape
in.

Where a line says **to check**, it is something recalled and not tried: this was written
on a Linux laptop with no Mac to hand. Try it on the machine before building on it, and
write what you find in `apple/NOTES.md`.

## 1. What is decided, and what is recommended

Decided by the maintainer (2026-12-04):

- Swift, native frameworks, no Qt. One core shared by the Mac app and the iPad app.
- "Best native UI frameworks for best performance first (and look-alike UI second)."
- **The Mac app is handed out by download, not through the App Store, and is not
  sandboxed.** That frees it: FFmpeg as a fall-back player, DeckLink, NDI inside the
  app, ProPresenter's own pictures on the buttons, workspaces in
  `~/Documents/SimplePresenter/WorkSpaces` as on Linux, media found by the paths the
  files hold, a second process where one helps, MCP over standard input and output.
- **The iPad app is kept fit for the App Store** (section 11). It may carry NDI's
  library inside it under NDI's licence, which the maintainer has read as allowing
  that. Its button pictures are drawn for it, recognisable to someone who knows
  ProPresenter, not taken from ProPresenter's own (section 11).
- **Newest systems only.** The Mac app needs **macOS 26** at least: SwiftUI has grown
  fast and the maintainer would sooner have its newer forms than support old ones (go
  down to macOS 15 only if 26 brings nothing that is used). The iPad app needs the
  **current iPadOS but one**: iPadOS 26, if iPadOS 27 is the current one when the work
  starts (to check). The oldest iPads to be quick on are an iPad Air with the M2 and
  the iPad (10th generation, A14). For now the iPad app runs in Xcode's simulator; the
  maintainer has no iPad yet.
- Workspaces are the app's own copies, as on Linux. ProPresenter's live folder is only
  ever read, by an import that copies from it. ProPresenter 22's new kind of workspace
  is the exception, read in place: [23-pro22-workspaces.md](23-pro22-workspaces.md).
- **Where the Linux app has made a choice, follow it.** The maintainer, 2026-12-04: "I
  trust choices landed in linux version - we used it a lot". So, for instance, a
  slide's thumbnail is the slide drawn small, timers and clocks in it ticking, as on
  Linux; how it is drawn is the port's own business.
- A setting ProPresenter has a place for is kept there, so that ProPresenter reads it
  too; what the Linux app keeps in its own settings by choice (which stage layout a
  screen shows, among others) stays in the app's own settings in the ports as well.
- **Dependencies that make sense are agreed to** (the maintainer, who leaves the choice
  to the session): say in `apple/NOTES.md` what each is, its licence and why.
- The Mac it is built on is a Mac Studio with an M1 Max and 32 GB. That is a fast
  machine, so it is not the test of "quick": see section 10.

Recommended here, and open to the maintainer's word:

- **Swift 6** with strict concurrency on. The show's state and everything the windows
  read live on the main actor; file reading and painting are off it.
- **AppKit for the windows that must be fast** (the slide grid, the lists, the editor's
  canvas, the output windows) and **SwiftUI for what is forms** (inspectors, settings,
  panels, sheets). On the iPad, **UIKit** for the grid and SwiftUI for the rest.
- **Metal** draws every screen. **Core Text and Core Graphics** paint words and shapes
  into pictures, once, off the main thread. **AVFoundation** plays video and
  **VideoToolbox** decodes and encodes it. **AVAudioEngine** mixes sound.
  **Network.framework** serves the API. **CoreMIDI** does MIDI.
- **Few dependencies:** SwiftProtobuf (Apache 2.0, maintained by Apple) for both apps;
  on the Mac, FFmpeg's libraries as a fall-back player (section 6); NDI's library in
  both apps, under NDI's licence; for ProPresenter 22's workspaces, SQLite (part of the
  system) and a reader of Loro documents ([23-pro22-workspaces.md](23-pro22-workspaces.md)).
  Everything else is a system framework or code of the app's own.

## 2. How the code is laid out

```
apple/
  NOTES.md                    what this session found, decided and asks of the Linux one
  SimplePresenter.xcodeproj   two app targets and their tests
  Kit/                        a Swift package: the shared core, no AppKit or UIKit in it
    Package.swift
    Sources/
      ProProto/               Swift made from third_party/ProPresenter7-Proto/autogen-proto
      ProFiles/               a workspace's files read and changed (Part 01)
      ShowRules/              what is live and every other plain rule (Parts 04, 05, 12, 14)
      SlideText/              RTF, styled text, layout by Core Text (Part 02)
      SlideRender/            the one drawing of a slide: pictures, Metal, transitions
                              (Parts 03, 06)
      MediaPlay/              video into textures, the audio mixer (Parts 07, 08)
      Outputs/                a screen on a display, the frame clock, NDI (Part 09)
      Services/               the API, the Remote, MCP, devices, the log (Parts 16, 17, 19)
    Tests/                    one test target per module: `swift test` runs them in seconds
  Mac/                        the Mac app: AppKit windows, SwiftUI panels, DeckLink
  Pad/                        the iPad app: UIKit grid, SwiftUI panels, scenes
```

Three things about this layout matter more than its names.

**The lower four modules import nothing of a window.** `ProProto`, `ProFiles`,
`ShowRules` and the parsing half of `SlideText` build and test with `swift test` from a
terminal, with no simulator and no window, as the Linux unit tests run with `ctest`. This
is where the unit tests of `tests/unit/` are translated to, case for case. A rule that
cannot be tested there has been put in the wrong place.

**`SlideRender` is shared whole.** A slide is drawn by the same code on the Mac's
outputs, the iPad's external screen, every thumbnail, the previews and the editor. It
needs Metal, Core Text and Core Graphics, which both platforms have, and no AppKit or
UIKit. Where a platform type is needed (a colour, a font, a bitmap) use the Core
Graphics and Core Text ones (`CGColor`, `CTFont`, `CGImage`), never `NSColor` or
`UIColor`, in the package.

**The apps are thin.** `Mac/` and `Pad/` hold windows, views, menus and gestures. They
ask `ShowRules` for a change and are told what to show. They do not decide what the
audience sees.

## 3. Each job of the Linux app, and what does it here

| The job | On Linux | On Apple | How sure |
|---|---|---|---|
| ProPresenter's file formats | protobuf C++ made by `protoc` | SwiftProtobuf: `protoc --swift_out` over `autogen-proto`, the result checked in or made by a build script | known |
| Keeping what the app does not understand | protobuf keeps unknown fields | SwiftProtobuf keeps them too (`unknownFields`) when a message is parsed and written again | known; write the test first (Part 01) |
| Slide text as stored | the app's own RTF reader and writer | port the app's own reader and writer. `NSAttributedString` reads and writes RTF natively, and ProPresenter is a Cocoa app, but see section 5 before using it | decision in section 5 |
| Finding a font named in a file | Fontconfig by PostScript name, with a table of fixes | `CTFontCreateWithName` with the name as stored: the names in the files are the Mac's own | known |
| Laying text out | Qt's `QTextLayout`, in slide coordinates | Core Text: `CTFramesetter` or `CTTypesetter` line by line, in slide coordinates | known; matching line breaks is the work |
| Painting words with stroke, fill and shadow | `QPainter` into an image, on two threads kept for it | Core Graphics into a bitmap, on a queue kept for it; the bitmap becomes a Metal texture | known |
| Drawing a screen | Qt Quick's scene graph over OpenGL | a renderer of the app's own over Metal, one `CAMetalLayer` a screen | known |
| Transitions and effects | fragment shaders in Vulkan-style GLSL, compiled by Qt's `qsb` | the same shaders in Metal Shading Language. `docs/porting/shaders/` has each one already translated by Qt's own tool, as a starting point | see [31-test-data.md](31-test-data.md) |
| What moves, moving in step with the screen | `FrameClock`, driven by each window's frames | a display link per screen: `CADisplayLink` from the `NSScreen` or the view (macOS 14), or `CAMetalDisplayLink` | to check which gives the steadier frames |
| Playing a video | Qt Multimedia over FFmpeg, VA-API decoding | `AVPlayer` with an `AVPlayerItemVideoOutput`; frames as `CVPixelBuffer`, made Metal textures without a copy by `CVMetalTextureCache` | known |
| A video's first frame before it is shown | `firstframe` | wait for the item's `status == .readyToPlay` and for the video output to have a buffer | to check |
| Thumbnails of media | a keyframe by FFmpeg on worker threads, kept on disk | `AVAssetImageGenerator` (and `CGImageSource` with a maximum size for stills) on a low-priority queue, kept in the Caches folder | known |
| Reading a large still | on another thread, no larger than it can be shown | `CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceThumbnailMaxPixelSize`, off the main thread | known |
| Mixing and routing sound | the app's own mixer over a `QAudioSink` | `AVAudioEngine`: a player node a source, a mixer, a channel map on the output; Core Audio's HAL to choose a device on the Mac | to check the channel map per source |
| The sound of a playing video, into the mixer | Qt's audio output, handed to the mixer | an `MTAudioProcessingTap` on the player item's audio mix, or play the audio track separately through the engine and keep it in step | to check; this is the hard part of sound |
| Meters | levels measured in the mixer | the same arithmetic on the mixer's buffers (a tap on the mixer node) | known |
| Timecode in | LTC decoded from a `QAudioSource` | the same decoder over the engine's input node (microphone permission) | known |
| A camera or capture device on a slide | `QCamera` | `AVCaptureSession` with an `AVCaptureVideoDataOutput` into the same texture path as video | known |
| Streaming and recording | FFmpeg, VA-API tried in a child process | `VTCompressionSession` for H.264 and HEVC, `AVAssetWriter` for files, and an RTMP client of the app's own over `NWConnection` | RTMP is work; see Part 11 |
| A screen on a display | a full-screen Qt window; X11 or Wayland decides much | a borderless `NSWindow` covering the `NSScreen`, at a high window level, holding a Metal layer | known; details in section 4 |
| Displays coming and going | Qt's screen signals | `NSApplication.didChangeScreenParametersNotification`, and `CGDisplayRegisterReconfigurationCallback` for the ids that last | known |
| Keeping the screens awake | a D-Bus call to the desktop | `ProcessInfo.beginActivity` with `.idleDisplaySleepDisabled` (or an `IOPMAssertion`) | known |
| NDI out | NDI's library found when the app runs, frames read back from the GPU | NDI's SDK for Apple, frames read from the Metal texture through its `IOSurface` or a blit to a shared buffer | see section 11 for the licence |
| DeckLink out | Blackmagic's API from C++ | the same C++ API from an Objective-C++ file in `Mac/`; none on the iPad | known; Part 09 has which interface versions to ask for |
| MIDI | ALSA's sequencer | CoreMIDI (`MIDIClient`, `MIDIInputPort`, the newer event-list calls) | known |
| The API's server | the app's own HTTP over `QTcpServer` | the app's own HTTP over `NWListener` and `NWConnection` | known |
| The Remote app's WebSocket | the app's own, with AES-256 in CTR mode from OpenSSL | `NWProtocolWebSocket`, or the app's own framing as on Linux; AES in CTR mode from CommonCrypto (`CCCryptorCreateWithMode`, `kCCModeCTR`) | to check; CryptoKit has no CTR |
| Being found on the network | Avahi over D-Bus | Bonjour: `NWListener.service`, or `NetService` | known |
| Zip (bundles, .pptx) | the app's own reader and writer over zlib | the same, over the system's zlib (`import zlib`) or the Compression framework | known; Foundation has no public zip API |
| XML (.pptx, Bibles) | Qt's XML reader | `XMLParser` | known |
| Settings of the app's own | `QSettings`, an .ini file | `UserDefaults` | known |
| The log of a run | a text file under Documents, a watchdog, a crash handler | a text file in the app's own Logs folder; `OSLog` beside it if wanted; MetricKit for crash reports | see Part 19 |
| Work that must not hold the app up | a second process at idle priority (slide pictures for the API) | a queue at `.utility` or `.background` quality of service. No second process: the iPad cannot have one and the Mac does not need one | known |
| Trying something that may crash | a child process (the hardware encoder) | not needed: VideoToolbox does not abort the process when an encoder is missing | known |
| Hardware decoding that hangs a driver | a guard for one Linux driver | nothing: no such driver | known |
| The crash at the program's ending | ended by `_exit` to keep out of Qt's sound code | nothing: it was Qt's fault on PipeWire. Do stop the audio engine and the players before the app ends | known |

## 4. Drawing: the renderer over Metal

This is the centre of the app and the first thing to get right. The Linux app's lesson,
paid for over many versions, is in three sentences of `docs/how-it-is-made.md`: nothing
is drawn twice; nothing is drawn while nothing changes; a slide's words are turned into a
picture once and from then on cost the graphics chip one rectangle. Build the Metal
renderer to that shape from its first day.

**Two stages.**

1. *Pictures.* Each element of a slide that does not change while it is shown (its
   shape with fill and stroke, its words with stroke, fill and shadow) is painted by
   Core Graphics and Core Text into a bitmap, at the size of the screen it is for, on a
   queue that is not the main thread, and uploaded as a texture. Pictures of the slides
   most likely next (the next, the one before, the first of each group) are painted
   before they are asked for and kept, up to a fixed budget (the Linux app keeps about
   32 MB, each picture cut to the part of it that is not see-through). Part 02 and
   Part 03 have the rules.
2. *Composition.* A screen is a short list of textured rectangles: a media layer, a
   slide layer, announcements, props, messages, a mask. Each frame that something has
   changed, Metal draws that list once. A transition is one shader that is handed two
   textures and a number from 0 to 1, and it runs only while the transition runs;
   between transitions the layer is drawn directly.

**What is live in a slide is drawn each frame, and only it.** A video, a camera, a
timer's digits, scrolling text. A timer that shows hundredths is drawn a glyph at a time
(Part 05).

**One frame clock a screen.** Each output has its own display link, tied to the display
it is on. The link's callback does this and nothing else:

- asks each playing video's `AVPlayerItemVideoOutput` whether it has a new buffer for
  the time of the coming refresh (`itemTime(forHostTime:)`, then
  `hasNewPixelBuffer(forItemTime:)`);
- moves on whatever is moving (a transition, a build, a scroll, a fade) by the time of
  that refresh, not by a timer of its own;
- if anything changed, draws the screen once and presents it; if nothing did, draws
  nothing.

A change of slide over a playing video is drawn in the same frame as the video's next
picture, with its words already painted. That is the Linux app's whole cure for the
hitch at slide changes (Part 06, Part 07), and with a display link and a video output
it is the natural way to write the loop. When nothing is moving and no video plays,
pause the link: a still slide must cost nothing.

**One video, several screens, one frame.** A video is decoded once. Every view that
shows it (two outputs of a combined screen, the stage's picture of the audience screen,
the operator's preview) is handed the same texture for the same frame. Two halves of a
combined screen must never show different frames: draw the combined canvas once and cut
it, or drive both halves from one clock (Part 09 has what went wrong on Linux and why).

**Colour and alpha, so that the three apps look alike.** Qt Quick blends colours as
they are stored, without turning them to linear light first, and keeps alpha
premultiplied all the way through. Do the same: `MTLPixelFormat.bgra8Unorm` for layers
and pictures (not the `_srgb` form), premultiplied alpha in every picture (Core
Graphics bitmaps are that already), blending `one, oneMinusSourceAlpha`. Set the
layer's `colorspace` to sRGB so the system does not reinterpret it. A dissolve then
looks as it does on Linux, and the transition shaders, which are written for
premultiplied alpha, need no change of arithmetic.

**The output window on a Mac.** A borderless `NSWindow` whose frame is the `NSScreen`'s
frame, at a window level above the menu bar and the Dock, with a content view backed by
a `CAMetalLayer`. Not the system's own full screen, which makes a Space of its own and
animates. Things to try on the machine and write down:

- with "Displays have separate Spaces" on, each display has a menu bar: the window's
  level has to cover it (to check which level is the lowest that does);
- App Nap and timer coalescing slow an app that is not in front. While a show is
  running hold a `ProcessInfo.beginActivity` with `.userInitiated`, `.latencyCritical`
  and `.idleDisplaySleepDisabled`. Without it a show can stutter when another app is in
  front (to check; this is the Mac's equal of several Linux desktop quirks);
- the pointer is hidden over an output, and an output never takes the keyboard from
  the operator window (`canBecomeKey` false);
- `layer.displaySyncEnabled` stays on; `presentsWithTransaction` stays off.

**Thumbnails, previews and the editor use the same renderer.** A thumbnail is the slide
drawn small into an off-screen texture and read back once into a `CGImage`, without
shadows (they cannot be seen at that size and are the dear part), on a low-priority
queue, and kept. A preview is the output's own texture shown again in a small layer,
never the scene drawn a second time (Part 10). The editor's canvas is the renderer with
the grips and guides drawn over it by AppKit or UIKit.

## 5. Text

Part 02 has the rules. Three points belong here because they are the platform's.

**Fonts.** ProPresenter writes a font by the name the Mac knows it by. On Linux that
needed Fontconfig and a table of corrections (Part 02 tells that story). On a Mac it is
the native case: ask Core Text for the name as stored. What is left is the font that is
not installed: say so in the log and to the operator as the Linux app does, and fall
back as ProPresenter would on that Mac (to check what it does).

**RTF: keep the app's own reader and writer.** `NSAttributedString` can read and write
RTF, and ProPresenter itself is a Cocoa app, so it is tempting. Do not use it for
writing. It writes the whole RTF again in its own form, and the first rule of this
project is that a change touches only what it is about. The Linux app's `rtf.*` and
`rtfwriter.*` were written to change RTF the way ProPresenter's own files have it, and
their unit tests pin that down (`tst_rtfstandins`, the files of `tests/unit/data`).
Port those. `NSAttributedString` is useful as a second opinion in a test: read the
same RTF both ways and compare the runs.

**Layout must break lines where the Linux app does.** The same slide must put the same
words on the same lines on every platform, at every size, because an operator who made
a slide on one will show it on another. Lay text out in the slide's own coordinates
and scale the picture, as the Linux app does; never lay out at the size of the
thumbnail. The public test set has slides with their lines as the Linux app broke
them ([31-test-data.md](31-test-data.md)). Expect small differences from Core Text's
line breaking and kerning against Qt's; where they move a word to another line, that
is a fault to chase, and where they move a glyph by a pixel, it is not.

## 6. Video

Part 07 has the rules and the measurements.

- **Play with `AVPlayer`, draw with Metal.** An `AVPlayerItemVideoOutput` asked for
  Metal-compatible, `IOSurface`-backed pixel buffers (`kCVPixelBufferMetalCompatibilityKey`)
  in a biplanar YUV format, turned into textures by a `CVMetalTextureCache` and to RGB
  in the fragment shader. No copy of a frame is made by the app. Ask for 8-bit video
  range unless a file needs more.
- **Loops** want `AVQueuePlayer` with `AVPlayerLooper`, or seeking to the start at the
  item's end notification; try which loops without a held frame (to check). The Linux
  app's rules for what happens at the end of a video are in Part 07.
- **What AVFoundation will not play.** VP9 in WebM and anything in Matroska (`.mkv`)
  are not played by AVFoundation. The Linux tests have one of each. **On the Mac**,
  FFmpeg plays them: its libraries (built as LGPL, without its GPL parts, and linked
  as separate dylibs inside the app bundle), decoding with VideoToolbox through
  FFmpeg's own `videotoolbox` hardware decoder, frames handed to the same texture path
  as AVFoundation's, behind one player interface. AVFoundation stays first for what it
  plays, since it is the system's and costs least. **On the iPad**, kept fit for the
  App Store, there is no FFmpeg: say plainly to the operator that the file is of a kind
  this iPad cannot play, in the media bin and in the log, and never put a black
  rectangle on the audience's screen without a word. ProRes, H.264 and HEVC in `.mov` and `.mp4` are the common
  case in a church's media and play natively, ProRes included, which Linux decodes in
  software.
- **Alpha.** HEVC with alpha and ProRes 4444 carry an alpha channel that AVFoundation
  gives you (to check the pixel format to ask for). Keep it premultiplied on the way to
  the screen.
- **Sound of a video** goes through the app's mixer, not straight to the system, or it
  cannot be routed, metered or delayed (Part 08).

## 7. Sound

Part 08 has the rules. The mixer's arithmetic (levels, fades, routing matrices, the
meter's scale) is plain code with unit tests and ports as it is. What changes is the
device:

- `AVAudioEngine` with one `AVAudioPlayerNode` (or source node) a sound source, a main
  mixer, and the output node's audio unit given a channel map, for routing to more
  than two channels of a device;
- on the Mac the device is chosen by setting `kAudioOutputUnitProperty_CurrentDevice`
  on the output node's audio unit, with the list of devices read from Core Audio's
  HAL (`AudioObjectGetPropertyData`). Watch for the device going away;
- the engine's own render thread is realtime: no allocation, no lock that the main
  thread holds, no Swift work that can take a lock there. Hand it lock-free buffers,
  as the Linux mixer does;
- let go of the engine before the app ends. The Linux app's crash at the program's
  ending was Qt's alone, but the lesson is general.

## 8. Files

The Mac app is not sandboxed; the iPad app is (its page, section 4, has how it reaches
files).

- **Where workspaces live, on the Mac:** `~/Documents/SimplePresenter/WorkSpaces`, each
  a folder, as on Linux, with the logs beside them in `~/Documents/SimplePresenter/Logs`.
  The app's own settings in `UserDefaults`; copies of files as they were before an
  edit, imported Bibles and caches under `~/Library/Application Support/SimplePresenter`
  and `~/Library/Caches/SimplePresenter`.
- **Import from ProPresenter.** The person picks ProPresenter's folder; the app copies
  it into a new workspace and never writes to the folder it was copied from. To be
  found out on the Mac: where ProPresenter keeps its folder by default and where it
  records a moved one, so that the open panel can start in the right place.
- **Media that a file points at.** A presentation names its media by a path, which on a
  Mac is in its native form, so most of it is found where the file says. Part 01 has
  how the Linux app finds a file that has moved, and its warning: on a Mac that also
  has ProPresenter, an address in a file can lead into ProPresenter's own folder. Read
  media from there if need be; never write there.
- **Writing a file** is as on Linux: the whole file parsed, the fields changed, the
  whole written to a temporary file beside it and moved into its place
  (`FileManager.replaceItemAt`), with the copy of the file as it was kept in
  Application Support.
- **Watching a workspace for changes** made by something else: `DispatchSource` on the
  folders, or `FSEvents` on the Mac. Rebuild what is on screen only if what it shows
  is different.
- **No file is read on the main thread.** Not a presentation, not a picture, not a
  font's file. On the iPad a file may also have to be fetched by its provider first.

## 9. The operator window on the Mac

Part 18 has the map of the window and the maintainer's taste. Look-alike comes second,
so make a Mac app that a Mac user finds ordinary:

- a real menu bar, with the keys in it (the Linux app's menus and its table of keys
  move there, and ProPresenter's own keys stay ProPresenter's);
- the main window as an `NSSplitView` of panes whose sizes are remembered;
- the slide grid as an `NSCollectionView` (or a single custom view that draws its
  cells itself, if a collection view cannot hold sixty frames a second while
  scrolling a thousand slides: measure before choosing). Each cell is a picture. A
  cell is never a live SwiftUI view per slide element;
- inspectors, settings, the show controls' tabs and the sheets in SwiftUI, hosted in
  `NSHostingView`;
- dark by default, as ProPresenter is, with ProPresenter's own pictures on the buttons
  (the iPad app has a set drawn for it: section 11)
  (Part 18 has where they come from and the question about them);
- the editor's canvas is the Metal renderer with AppKit drawing the grips over it.

SwiftUI traps that match lessons the Linux app learnt in QML (Part 19): a view made at
launch costs every launch, so make panels when they are first shown; a change to one
large observed object re-evaluates every view that reads it, so keep observed state
small and close to its view (`@Observable` types with narrow properties); a hidden
view that animates may still be evaluated; and anything made per slide element is made
thousands of times.

## 10. Quick, on this machine and on slower ones

An M1 Max hides slowness that the Linux laptop would show at once. So "quick" is
measured, from the first week, by the app's own benchmark (Part 19 lists what the
Linux one measures: use the same names so the three can be read side by side, though
figures are never compared across machines). Sensible targets on the M1 Max, as a
guess to be replaced by the first measurements: a click to the output within one
refresh of the display; nothing drawn and no processor used with a still slide up;
every frame of a 4K video shown, none late, with a Screen Preview on the stage;
start-up to the first frame well under half a second.

Tools: `os_signpost` intervals around the things the benchmark names, read by
Instruments (Time Profiler, the Metal System Trace, the Animation Hitches template),
and the Xcode Metal frame debugger. An Apple silicon Mac has efficiency cores: run a
measurement with the process held to them (`taskpolicy -b`, to check) to see something
nearer a slow machine. If the maintainer has an older Mac or the oldest iPad the app
is meant for, that is the real test.

In Swift, the things that cost in a hot path are reference counting on objects passed
about, existential types (`any`), bridging to Objective-C collections, and work that
hops to an actor and back. Per-frame code should touch structs and plain buffers.

## 11. Handing the apps out

### The Mac app: by download

Decided by the maintainer, 2026-12-04: no App Store for the Mac, so no sandbox.

- A zipped `.app` (or a disk image) on the GitHub release, as the Linux package is.
  Unsigned to begin with: an Apple-silicon Mac runs only signed code, so the build is
  at least signed ad hoc (Xcode does this), and a person opening a downloaded unsigned
  app has to allow it in System Settings, Privacy & Security, once. The page that
  offers it should say so plainly. The maintainer has an Apple developer account, so
  signing with a Developer ID and notarizing is open to them later, which ends that
  step for the person.
- The hardened runtime, if the app is notarized later, needs entitlements for what
  loads code from elsewhere (NDI's and FFmpeg's libraries inside the bundle are
  signed with it; Blackmagic's framework is outside it: to check whether that needs
  `com.apple.security.cs.disable-library-validation`).
- Usage strings in `Info.plist` for the microphone (timecode), the camera (video
  inputs) and the local network (the API, the Remote, NDI), which macOS asks the
  person about the first time.
- NDI's library and FFmpeg's go inside the bundle (`Contents/Frameworks`), with their
  licence texts in the app's About and in the release. NDI's SDK itself is never in
  the repository: the build takes the library from the developer's own installation
  of NDI's SDK.
- DeckLink needs Blackmagic's Desktop Video installed; the app looks for its framework
  when it runs and says plainly when it is not there.
- MCP's standard-input form (`--mcp` on Linux) works as on Linux: the same program
  started by an AI model's program.
- ProPresenter's own pictures on the buttons, from the icon pack as on Linux.

### The iPad app: fit for the App Store

Decided by the maintainer, 2026-12-04: the iPad app is kept fit for the App Store.
Each line here is **to check** against the current review guidelines, which change:

- **The sandbox** is the iPad's only way; the app reaches files through its own
  container and the Files app ([21-ipad.md](21-ipad.md), section 4).
- **No code fetched at run time, nothing GPL or LGPL linked in.** So no FFmpeg; video
  is AVFoundation's alone.
- **NDI's library inside the app**, under NDI's licence, which the maintainer has read
  as allowing that (read its current terms for apps sold or given through the App
  Store, and its rules on naming and showing NDI, before the first build that goes
  out). NDI's SDK itself is never in the repository: the build takes the library from
  the developer's installation.
- **The pictures on the buttons are drawn for the iPad app**: not ProPresenter's own,
  but recognisable to someone who knows ProPresenter (the same ideas: a clear's
  eraser, the layers, a stage, a timer), drawn as one family in the system's manner,
  or SF Symbols where one says the same thing. The maintainer's words: "we would need
  custom made versions that are familiar/recognisable".
- **Names.** The app must not look as if it were Renewed Vision's. "ProPresenter" may
  describe what files the app opens; it should not be in the app's name, icon or
  keywords.
- **A privacy manifest** (`PrivacyInfo.xcprivacy`) naming the reasons for the system
  calls that need one (file timestamps, `UserDefaults`, free disk space, the uptime
  clock), and no data collected. Usage strings for the local network (with the
  Bonjour service types the app announces: Part 17), the camera if inputs come.
- **Encryption.** The Remote app's protocol uses AES and the app talks HTTPS to
  api.bible. The export question in App Store Connect is the maintainer's to answer.
- **The api.bible key** is taken at build time from a file git ignores, as on Linux; a
  build without one has no api.bible. A key is never in the repository.
- **What the store listing says** is the maintainer's. The project's own words hold
  there as everywhere: say plainly what it does; never promise help; never call it a
  product or suggest it is fit to be relied on. The store asks for a support address;
  a page that says honestly that there is no support is an address.
- The HTTP form of MCP works; there is no standard-input form on the iPad.

Keep what differs between the two apps to a handful of build settings in the shared
core (FFmpeg, DeckLink, the picture set), and say in each app's About which it is.

## 12. What to build first

[30-plan.md](30-plan.md) has the whole order with what to check at each step. In short:
the files and the rules first, with their tests, before any window; then one slide
drawn by Metal and compared with the Linux app's picture of it; then a show that can be
run (a library, the grid, a click to an output, the clears); then video; then
everything else, a part at a time.

## 13. What is here already

- The maintainer's repository `github.com/greyshirtguy/Pro7ChordEditor` (MIT) has a
  written specification of the chord editor and a Mac app in SwiftUI begun from it by
  another session. Part 14 says what is there. Read it before building chords; its
  file handling (SwiftProtobuf, finding ProPresenter's folder on a Mac) answers some
  of this page's "to check" lines.
- `docs/porting/shaders/` has every shader as Metal Shading Language, made by Qt's
  tool from the GLSL: a starting point to tidy, not finished code.
- [31-test-data.md](31-test-data.md) says what test data there is and how to get the
  maintainer's private fixtures onto the Mac.
