[Porting](README.md)

# The Windows app

This page is for the session that builds the Windows app. It says what each job of the
Linux app becomes on Windows, how the code should be laid out, and where C# needs care
to stay quick. Read [02-the-shape-of-a-port.md](02-the-shape-of-a-port.md) first: this
page fills that shape in.

Where a line says **to check**, it is something recalled and not tried: this was written
on a Linux laptop with no Windows machine to hand. Try it before building on it, and
write what you find in `windows/NOTES.md`.

## 1. What is decided, and what is recommended

Decided by the maintainer (2026-12-04):

- Written again natively, no Qt. **C# on .NET, with WinUI 3** for the windows.
- **Direct3D 11** draws every output.
- "Best native UI frameworks for best performance first (and look-alike UI second)."
- Workspaces are the app's own copies, as on Linux, never ProPresenter's live folder.
  ProPresenter 22's new kind of workspace is the exception, read in place:
  [23-pro22-workspaces.md](23-pro22-workspaces.md).
- **Handed out by download**, a zip on the GitHub release, **unsigned for now**
  (signing may be looked at later).
- **Dependencies that make sense are agreed to**; the maintainer leaves the choice to
  the session. Section 12 has the ones this page chose; say in `windows/NOTES.md`
  what each is, its licence and why.
- **FFmpeg as a fall-back player** is agreed to (section 6), and **NDI's runtime may
  go inside the package** under NDI's licence.
- ProPresenter's own pictures on the buttons, from the icon pack, as on Linux.
- **Where the Linux app has made a choice, follow it** ("I trust choices landed in
  linux version - we used it a lot"): a slide's thumbnail, for instance, is the slide
  drawn small with its timers and clocks ticking, as on Linux.
- A setting ProPresenter has a place for is kept there, so that ProPresenter reads it
  too; what the Linux app keeps in its own settings by choice stays in the app's own
  settings here as well.
- **The machine that must be quick enough** is a NUC with a Core i5-8259U (four cores,
  2018) and Iris Plus 655 graphics, 16 GB, Windows 11; "not too worried if this is a
  little slow". The comfortable machine is a laptop with a Core Ultra 5 226V and Arc
  graphics. Measure on the NUC: it is this port's equal of the 2017 laptop the Linux
  app is measured on.

Recommended here, and open to the maintainer's word:

- **.NET's current long-term release**, and the current Windows App SDK. Windows 11 only.
- **Direct3D 11, not 12.** Nothing this app draws needs 12, the old Iris graphics run
  11 well, and 12 is several times the code for the same picture.
- **DirectWrite and Direct2D** paint words and shapes into pictures, once, off the UI
  thread. **Media Foundation** plays what it can, with hardware decoding into Direct3D
  textures. **WASAPI** for sound.
- **The renderer in C#**, calling Direct3D through generated bindings (section 12 has
  the choice of bindings, which is a dependency for the maintainer to agree to). If C#
  proves too slow in the render loop, which is not expected, that one loop can move to
  a small C++ library later. Do not start there.
- The maintainer has written C# and XAML by hand (an earlier chord editor in WPF), so
  the code should stay readable to them: plain C#, few clever abstractions.

## 2. How the code is laid out

```
windows/
  NOTES.md                    what this session found, decided and asks of the Linux one
  SimplePresenter.sln
  src/
    ProProto/                 C# made from third_party/ProPresenter7-Proto/autogen-proto
    ProFiles/                 a workspace's files read and changed (Part 01)
    ShowRules/                what is live and every other plain rule (Parts 04, 05, 12, 14)
    SlideText/                RTF, styled text, layout by DirectWrite (Part 02)
    SlideRender/              the one drawing of a slide: pictures, Direct3D, transitions
                              (Parts 03, 06)
    MediaPlay/                video into textures, the audio mixer (Parts 07, 08)
    Outputs/                  a screen on a monitor, the frame clock, NDI, DeckLink (Part 09)
    Services/                 the API, the Remote, MCP, devices, the log (Parts 16, 17, 19)
    App/                      the WinUI 3 app: windows, panels, XAML
  tests/
    ProFiles.Tests/ ...       one test project a library; `dotnet test` runs them in seconds
```

**`ProProto`, `ProFiles` and `ShowRules` reference nothing of Windows.** They are plain
.NET class libraries that build and test with `dotnet test` on any machine. This is
where the unit tests of `tests/unit/` are translated to, case for case. A rule that
cannot be tested there has been put in the wrong place.

**`SlideRender` is one renderer for everything that shows a slide:** the outputs, every
thumbnail, the previews and the editor's canvas.

**`App` is thin.** It holds windows, XAML and input. It asks `ShowRules` for a change
and is told what to show. It does not decide what the audience sees.

## 3. Each job of the Linux app, and what does it here

| The job | On Linux | On Windows | How sure |
|---|---|---|---|
| ProPresenter's file formats | protobuf C++ made by `protoc` | `Google.Protobuf`: `protoc --csharp_out` over `autogen-proto` (or `Grpc.Tools` doing it in the build) | known |
| Keeping what the app does not understand | protobuf keeps unknown fields | `Google.Protobuf` keeps them too when a message is parsed and written again | known; write the test first (Part 01) |
| Slide text as stored | the app's own RTF reader and writer | port the app's own. Windows has RTF in its RichEdit control, which is of no use here: it would write the RTF again in its own form | known |
| Finding a font named in a file | Fontconfig by PostScript name, with a table of fixes | DirectWrite: the system font collection searched by PostScript name (`IDWriteFontSet` filtered on the PostScript-name property), then by family and face as a fall-back; the names in the files are the Mac's, so the same kind of table of fixes will be wanted | to check; Part 02 has the Linux story |
| Laying text out | Qt's `QTextLayout`, in slide coordinates | `IDWriteTextLayout`, in slide coordinates, with its line metrics read back | known; matching line breaks is the work |
| Painting words with stroke, fill and shadow | `QPainter` into an image, on two threads kept for it | Direct2D into a bitmap on a thread kept for it: glyph runs turned to geometry for a stroke (`GetGlyphRunOutline`), a Gaussian blur effect for the shadow; the bitmap is a Direct3D texture | known |
| Drawing a screen | Qt Quick's scene graph over OpenGL | a renderer of the app's own over Direct3D 11, one swap chain a screen | known |
| Transitions and effects | fragment shaders in Vulkan-style GLSL, compiled by Qt's `qsb` | the same shaders in HLSL, compiled at build time by `fxc` or `dxc` to shader model 5. `docs/porting/shaders/` has each one already translated by Qt's own tool, as a starting point | see [31-test-data.md](31-test-data.md) |
| What moves, moving in step with the screen | `FrameClock`, driven by each window's frames | each output's swap chain made waitable; the render thread waits on it, so a frame is begun when that monitor is ready for one | known |
| Playing a video | Qt Multimedia over FFmpeg, VA-API decoding | Media Foundation with frames given to the app: `MediaPlayer` with `IsVideoFrameServerEnabled`, or `IMFMediaEngine`, copying each frame into a Direct3D 11 texture; DXVA decodes | to check which of the two keeps frames steadier |
| Files Media Foundation cannot play | FFmpeg plays everything | FFmpeg with D3D11VA decoding, as a second player behind the same interface: a dependency for the maintainer to agree to | see section 6 |
| Thumbnails of media | a keyframe by FFmpeg on worker threads, kept on disk | `IMFSourceReader` for one frame, or the shell's own thumbnails (`IShellItemImageFactory`), and WIC for stills at a reduced size; on a low-priority thread, kept under LocalAppData | known |
| Mixing and routing sound | the app's own mixer over a `QAudioSink` | the app's own mixer, ported, over WASAPI in shared mode, event driven | known |
| The sound of a playing video, into the mixer | Qt's audio output, handed to the mixer | the audio samples read out of Media Foundation (a source reader, or the media engine's audio taken through a custom sink) rather than played by it | to check; this is the hard part of sound |
| Timecode in | LTC decoded from a `QAudioSource` | the same decoder over a WASAPI capture client | known |
| A camera or capture device on a slide | `QCamera` | `MediaCapture` with a frame reader, or Media Foundation's capture source, into the same texture path as video | to check |
| Streaming and recording | FFmpeg, VA-API tried in a child process | Media Foundation's Sink Writer with the hardware H.264 encoder (Quick Sync on both of the maintainer's machines) for files; RTMP by a small client of the app's own, or FFmpeg if it is agreed to | RTMP is work; see Part 11 |
| A screen on a monitor | a full-screen Qt window; X11 or Wayland decides much | a borderless top-level window the size of the monitor, with a flip-model swap chain | known |
| Monitors coming and going | Qt's screen signals | `WM_DISPLAYCHANGE`, and DXGI's outputs enumerated again; a monitor is known again by its device path, not its number | to check what lasts across a reboot |
| Keeping the screens awake | a D-Bus call to the desktop | `SetThreadExecutionState(ES_DISPLAY_REQUIRED \| ES_CONTINUOUS)` | known |
| NDI out | NDI's library found when the app runs, frames read back from the GPU | NDI's runtime for Windows found when the app runs, called by P/Invoke; frames copied to a staging texture and mapped | known |
| DeckLink out | Blackmagic's API from C++ | Blackmagic's COM interfaces from C#, through an interop assembly made from its IDL, which is never in the repository | to check; Part 09 has which interface versions to ask for |
| MIDI | ALSA's sequencer | Windows MIDI Services if it is on the machine, or the WinRT `Windows.Devices.Midi` | to check which is present on Windows 11 as shipped |
| The API's server | the app's own HTTP over `QTcpServer` | the app's own HTTP over `Socket`, ported; or Kestrel | see section 9 |
| The Remote app's WebSocket | the app's own, with AES-256 in CTR mode from OpenSSL | the app's own framing, ported, or `System.Net.WebSockets`; AES in CTR mode built on the framework's AES in ECB mode | known; the framework has no CTR |
| Being found on the network | Avahi over D-Bus | Windows' own DNS-SD: `DnsServiceRegister` from Win32, or `Windows.Networking.ServiceDiscovery.Dnssd` | to check |
| Zip (bundles, .pptx) | the app's own reader and writer over zlib | `System.IO.Compression.ZipArchive` | known |
| XML (.pptx, Bibles) | Qt's XML reader | `XmlReader` | known |
| Settings of the app's own | `QSettings`, an .ini file | a JSON file under `%AppData%\SimplePresenter` | known |
| The log of a run | a text file under Documents, a watchdog, a crash handler | the same, under `Documents\SimplePresenter\Logs`; `AppDomain.UnhandledException` and the app's own watchdog thread | see Part 19 |
| Work that must not hold the app up | a second process at idle priority (slide pictures for the API) | a thread at below-normal priority; a second process is possible on Windows but not needed | known |
| Trying something that may crash | a child process (the hardware encoder) | a hardware encoder that is missing fails with an error, not an abort; no child process unless a driver proves otherwise | to check |
| Hardware decoding that hangs a driver | a guard for one Linux driver | nothing to begin with; keep the setting that turns hardware decoding off | known |
| The crash at the program's ending | ended by `_exit` to keep out of Qt's sound code | nothing: it was Qt's fault on PipeWire. Do stop the audio client and the players before the app ends | known |

## 4. Drawing: the renderer over Direct3D 11

This is the centre of the app and the first thing to get right. The Linux app's lesson,
paid for over many versions, is in three sentences of `docs/how-it-is-made.md`: nothing
is drawn twice; nothing is drawn while nothing changes; a slide's words are turned into a
picture once and from then on cost the graphics chip one rectangle. Build the renderer
to that shape from its first day.

**One device, one render thread.** One `ID3D11Device` for the whole app, made with BGRA
support (Direct2D needs it) and video support (Media Foundation needs it), with
multithread protection switched on because Media Foundation will use it from its own
threads. One thread of the app's own does all the drawing to outputs. The UI thread
never draws an output and never waits for one.

**Two stages.**

1. *Pictures.* Each element of a slide that does not change while it is shown (its
   shape with fill and stroke, its words with stroke, fill and shadow) is painted by
   Direct2D and DirectWrite into a bitmap at the size of the screen it is for, on a
   thread that is neither the UI thread nor the render thread, and becomes a texture.
   Pictures of the slides most likely next (the next, the one before, the first of
   each group) are painted before they are asked for and kept, up to a fixed budget
   (the Linux app keeps about 32 MB, each picture cut to the part of it that is not
   see-through). Part 02 and Part 03 have the rules.
2. *Composition.* A screen is a short list of textured rectangles: a media layer, a
   slide layer, announcements, props, messages, a mask. Each frame that something has
   changed, the render thread draws that list once. A transition is one pixel shader
   that is handed two textures and a number from 0 to 1, and it runs only while the
   transition runs; between transitions the layer is drawn directly.

**What is live in a slide is drawn each frame, and only it.** A video, a camera, a
timer's digits, scrolling text. A timer that shows hundredths is drawn a glyph at a time
(Part 05).

**One frame clock a screen.** Each output's swap chain is a flip-model one
(`DXGI_SWAP_EFFECT_FLIP_DISCARD`) made with the waitable-object flag and a maximum
frame latency of one. The render thread waits on the outputs' waitable handles and on
an event that says "something changed". When an output's handle is signalled and that
output has something new to show, the thread:

- takes each playing video's newest frame for that output;
- moves on whatever is moving (a transition, a build, a scroll, a fade) by the time of
  the coming refresh, not by a timer of its own;
- draws the screen once and presents it with a sync interval of one.

When nothing has changed, it presents nothing: the desktop keeps showing the last
frame, and the app uses no processor and no graphics time. A still slide must cost
nothing. A change of slide over a playing video is drawn in the same frame as the
video's next picture, with its words already painted: that is the Linux app's whole
cure for the hitch at slide changes (Part 06, Part 07).

**One video, several screens, one frame.** A video is decoded once. Every view that
shows it (two outputs of a combined screen, the stage's picture of the audience screen,
the operator's preview) is handed the same texture for the same frame. Two halves of a
combined screen must never show different frames: draw the combined canvas once and cut
it, and present both halves from the same pass (Part 09 has what went wrong on Linux
and why). Two monitors are not in step with each other unless the hardware makes them
so; say so rather than pretend.

**Colour and alpha, so that the three apps look alike.** Qt Quick blends colours as
they are stored, without turning them to linear light first, and keeps alpha
premultiplied all the way through. Do the same: `DXGI_FORMAT_B8G8R8A8_UNORM` for swap
chains and pictures (not the `_SRGB` form), premultiplied alpha in every picture
(Direct2D's `D2D1_ALPHA_MODE_PREMULTIPLIED`), blending `ONE, INV_SRC_ALPHA`. A dissolve
then looks as it does on Linux, and the transition shaders, which are written for
premultiplied alpha, need no change of arithmetic.

**The output window.** A plain Win32 top-level window (made by the app itself through
P/Invoke, not a WinUI `Window`: an output needs no XAML and should carry none), with
`WS_POPUP`, placed over the monitor's whole rectangle, topmost, never activated
(`WS_EX_NOACTIVATE`), with the pointer hidden over it. Its swap chain is made for the
window handle (`CreateSwapChainForHwnd`). Borderless and the size of the monitor, the
desktop gives such a window a direct path to the screen (to check with the frame
statistics that it does). Handle the device being lost (`DXGI_ERROR_DEVICE_REMOVED`:
a driver update, a dock unplugged) by making the device and everything on it again and
carrying on, with a line in the log.

**Thumbnails, previews and the editor use the same renderer.** A thumbnail is the slide
drawn small into an off-screen texture and read back once into a bitmap, without
shadows (they cannot be seen at that size and are the dear part), on a low-priority
thread, and kept. A preview inside the operator window is the output's own texture
shown again through a `SwapChainPanel` (a composition swap chain the render thread
copies the texture into), never the scene drawn a second time (Part 10). The editor's
canvas is a `SwapChainPanel` with the grips and guides drawn over it in XAML.

## 5. Text

Part 02 has the rules. Three points belong here because they are the platform's.

**Fonts.** ProPresenter writes a font by the name a Mac knows it by. Many of those
fonts are not on a Windows machine, and those that are may go by another name. The
Linux app met the same thing and Part 02 tells what it took. Expect to write the same
kind of matching: by PostScript name first, then family and style, then a table of
known stand-ins, and always a plain word to the operator and a line in the log when a
font is missing. To be found out on Windows: what ProPresenter for Windows itself
writes for a font, since a file made there may differ from one made on a Mac.

**RTF: port the app's own reader and writer.** The Linux app's `rtf.*` and
`rtfwriter.*` were written to change RTF the way ProPresenter's own files have it, and
their unit tests pin that down (`tst_rtfstandins`, the files of `tests/unit/data`).
To be found out on Windows: whether ProPresenter for Windows writes RTF of the same
shape as the Mac's. The maintainer has that program; ask for a small file made by it.

**Layout must break lines where the Linux app does.** The same slide must put the same
words on the same lines on every platform, at every size. Lay text out in the slide's
own coordinates and scale the picture; never lay out at the size of the thumbnail. The
public test set has slides with their lines as the Linux app broke them
([31-test-data.md](31-test-data.md)). Expect small differences from DirectWrite's line
breaking and kerning against Qt's; where they move a word to another line, that is a
fault to chase, and where they move a glyph by a pixel, it is not.

## 6. Video

Part 07 has the rules and the measurements.

- **Frames come to the app; the app draws them.** Never a video control placed in a
  window: a video is one layer of a scene that has words, transitions and effects over
  and under it, and the same frame has to reach several screens.
- **Media Foundation first.** It decodes H.264 with every machine's hardware and puts
  the frame in a Direct3D 11 texture without a copy through the processor.
- **What Media Foundation will not play, or not everywhere.** HEVC needs an extension
  from the Microsoft Store that is not on every machine. VP9 and AV1 need theirs.
  ProRes, which churches' media is often in, is to check. Matroska is patchy. So
  either the app says plainly that this machine cannot play the file (in the media
  bin and in the log, never a black rectangle on the audience's screen without a
  word), or FFmpeg plays it. **FFmpeg is agreed to** as a second player behind the
  same interface: its libraries built as LGPL (without its GPL parts), shipped as
  separate DLLs beside the app with their licence text, decoding with D3D11VA into
  the same Direct3D textures. Media Foundation stays first for what it plays well;
  FFmpeg takes what it will not, or plays badly.
- **Alpha.** Video with an alpha channel is to check; it may only be possible through
  FFmpeg.
- **Sound of a video** goes through the app's mixer, not straight to the system, or it
  cannot be routed, metered or delayed (Part 08).

## 7. Sound

Part 08 has the rules. The mixer's arithmetic (resampling, levels, fades, routing
matrices, the meter's scale) is plain code with unit tests and ports as it is. What
changes is the device:

- WASAPI, shared mode, event driven: the app's own thread at the "Pro Audio" class of
  the multimedia scheduler (`AvSetMmThreadCharacteristics`) fills the buffer when
  Windows asks;
- the device opened in its own mix format, with as many channels as it has, and the
  channel order kept (Part 08 says why: ProPresenter numbers channels from 0 and
  routes by number). Many interfaces with many channels show Windows only pairs
  without ASIO; say what the device offers and do not pretend;
- no allocation and no lock shared with the UI thread on the audio thread. In C# that
  means no `new`, no LINQ, no boxing, no string work there: a garbage collection must
  never be caused by the audio thread, and one caused elsewhere can still pause it,
  so keep the buffer a little longer than the Linux app's;
- watch for the default device changing (`IMMNotificationClient`) and follow it;
- let go of the device before the app ends.

Calling WASAPI from C# needs COM bindings: the same choice as for Direct3D
(section 12).

## 8. Files

- **Where workspaces live:** `Documents\SimplePresenter\WorkSpaces`, each a copy of a
  ProPresenter folder, as on Linux. Logs beside it in `Documents\SimplePresenter\Logs`.
  Settings of the app's own under `%AppData%\SimplePresenter`; copies of files as they
  were before an edit, imported Bibles and caches under `%LocalAppData%\SimplePresenter`.
- **Import from ProPresenter.** The person picks ProPresenter's folder; the app copies
  it into a new workspace and never writes to the folder it was copied from. To be
  found out on Windows: where ProPresenter keeps its folder by default
  (`Documents\ProPresenter`, to check) and where it records a moved one.
- **Paths inside the files.** A presentation names its media by a path, and
  ProPresenter writes it differently on a Mac and on Windows. Part 01 has every form
  the Linux app has met and how it finds the file again. On Windows the Windows forms
  are native and the Mac forms are the foreign ones.
- **Writing a file** is as on Linux: the whole file parsed, the fields changed, the
  whole written to a temporary file beside it and moved into its place
  (`File.Replace`), with the copy of the file as it was kept under LocalAppData.
- **Long paths and odd names.** Songs have names with characters Windows forbids in a
  file name, and a workspace copied from a Mac may hold some. Find out what
  ProPresenter for Windows does with them and do that.
- **Watching a workspace for changes** made by something else: `FileSystemWatcher`,
  which is known to miss and to repeat events, so treat an event only as "look
  again", and rebuild what is on screen only if what it shows is different.
- **No file is read on the UI thread or the render thread.**

## 9. The API's server

Part 16 has the routes and the rules. Two roads:

- *Port the app's own small HTTP server* onto `System.Net.Sockets`. It is a few
  hundred lines, has the limits the Linux one has by construction, adds nothing to
  start-up, and behaves the same on all three platforms. Recommended.
- *Kestrel* (ASP.NET Core's server) is less code to write and far more code to carry:
  it adds to start-up time and to the size of the app, and brings behaviour of its own
  that the other two apps will not have.

Listening on a port for other machines makes Windows Firewall ask the person the first
time. Say in the app, before it happens, why it will.

## 10. The operator window in WinUI 3

Part 18 has the map of the window and the maintainer's taste. Look-alike comes second,
so make a Windows app that a Windows user finds ordinary, while keeping it the dense
tool it is:

- not a `NavigationView`: this is a workbench of panes, not a settings app. A `Grid`
  of panes with splitters between them whose sizes are remembered, a `MenuBar`, a bar
  of buttons of the app's own;
- the slide grid as an `ItemsRepeater` (or `ItemsView`) with a virtualising layout,
  each cell one image. A cell is never a tree of XAML elements per slide element. If
  a repeater cannot hold sixty frames a second while scrolling a thousand slides on
  the NUC, draw the whole grid yourself into one `SwapChainPanel`: measure before
  choosing;
- inspectors, settings and the show controls' tabs in ordinary XAML;
- dark by default, as ProPresenter is, with ProPresenter's own pictures on the buttons
  (Part 18 has where they come from);
- several top-level windows (the operator window, floating output and stage windows,
  the Looks window, search): WinUI 3 has each as a `Window` with an `AppWindow`
  behind it for placing and sizing.

WinUI traps that match lessons the Linux app learnt in QML (Part 19): everything in
the XAML of the main window is made at launch, so load panels when they are first
shown (`x:Load`, or made in code); a binding that fires for every slide on every
change is the same fault as a QML binding that does; `x:Bind` is compiled and
`Binding` is not; an animation in a panel that is collapsed should be stopped, not
left running.

## 11. Quick, and C#

"Quick" is measured, from the first week, by the app's own benchmark on the NUC
(Part 19 lists what the Linux one measures: use the same names so the three can be
read side by side, though figures are never compared across machines). Sensible
targets on the NUC, as a guess to be replaced by the first measurements: a click to
the output within two refreshes; nothing drawn and no processor used with a still
slide up; every frame of a 1080p video shown, none late, with words over it;
start-up to the first frame in about a second.

What costs in C#, and what to do about each:

- **Garbage collection.** A collection in the middle of a click or a frame is this
  platform's form of a lesson the Linux app learnt about QML's collector (Part 19).
  Allocate nothing per frame on the render thread and nothing per buffer on the audio
  thread: structs, `Span<T>`, pooled arrays, no LINQ, no lambdas that capture, no
  boxing, no string formatting. Use the concurrent workstation collector and
  `GCSettings.LatencyMode = SustainedLowLatency` while a show runs (to check what
  that costs in memory).
- **Start-up.** Just-in-time compiling is slow to start. Publish with ReadyToRun at
  least; try Native AOT, which the Windows App SDK supports in part (to check with
  the libraries in use). Measure start-up on the NUC from a cold boot, not on the
  laptop.
- **COM calls** into Direct3D are cheap one by one and dear by the thousand: a frame
  should be tens of calls, not thousands. The composition stage is a short list of
  rectangles for that reason.
- **The UI thread** must never wait for the disk, the network, the render thread or
  the audio thread.

Tools: `Stopwatch` and `EventSource` events around the things the benchmark names,
read with PerfView or Windows Performance Analyzer; PresentMon for whether frames
reached the screen when they were meant to; Visual Studio's graphics debugger or
RenderDoc for what a frame draws.

## 12. Dependencies

The maintainer agreed, 2026-12-04, to "dependancies that make sense", leaving the
choice to the session. These are the ones this page chose. Add another only for a clear
gain, and write it in `windows/NOTES.md` with its licence and why:

| What | For | Licence | Without it |
|---|---|---|---|
| .NET SDK, Windows App SDK (WinUI 3) | the app | MIT | no app |
| `Google.Protobuf` and `protoc` | ProPresenter's files | BSD 3-clause | no app |
| Bindings for Direct3D 11, DXGI, Direct2D, DirectWrite, Media Foundation, WASAPI | drawing, video, sound | MIT: either Microsoft's `CsWin32`, which writes the bindings into the project at build time and adds nothing at run time, or a ready-made library such as `Vortice.Windows` | hand-written COM declarations, a great deal of them |
| FFmpeg, as separate DLLs | video Media Foundation cannot play; perhaps RTMP | LGPL 2.1 or later when built without GPL parts | such files are refused with a plain word |
| NDI's runtime | NDI out | NDI's own licence: may go inside the package; the SDK is never in the repository | no NDI |
| `Microsoft.Data.Sqlite` (or SQLite itself) and a Loro reader | ProPresenter 22's workspaces | public domain and MIT ([23-pro22-workspaces.md](23-pro22-workspaces.md)) | no ProPresenter 22 workspaces |
| Blackmagic's Desktop Video | DeckLink out | Blackmagic's; only what its licence allows is in the repository | no DeckLink |

Recommended: `CsWin32`, for being Microsoft's own, adding nothing to what is shipped,
and covering every one of those APIs from one source.

## 13. Handing it out

There is no store in the plan for Windows. A build is a folder, zipped, on the GitHub
release: self-contained (the .NET runtime and the Windows App SDK inside it, so that
nothing has to be installed first), not signed for now (the maintainer, 2026-12-04;
signing may be looked at later). Windows will warn about an unsigned program from the
internet, and the page that offers it should say so plainly. NDI's runtime and FFmpeg's
DLLs go in the folder with their licence texts. The
project's own words hold here as everywhere: say what it does; never promise help;
never call it a product or suggest it is fit to be relied on.

## 14. What to build first

[30-plan.md](30-plan.md) has the whole order with what to check at each step. In short:
the files and the rules first, with their tests, before any window; then one slide
drawn by Direct3D and compared with the Linux app's picture of it; then a show that can
be run (a library, the grid, a click to an output, the clears); then video; then
everything else, a part at a time.
