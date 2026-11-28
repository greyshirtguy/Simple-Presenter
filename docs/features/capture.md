[Simple Presenter](../../README.md) › [What it can do](../../README.md#what-it-can-do)

# Capture: streaming and recording

ProPresenter's Capture: one of the screens recorded as a video file, sent to a streaming
service's server, or both. What ProPresenter's help says of it ("Streaming a ProPresenter
Screen to An RTMP Server", "Recording ProPresenter Screens") and the pictures in it are
what is followed here; what they do not say is guessed, and listed at the foot.

Nothing here has been tried against a real streaming service: the server it was tried
with is FFmpeg's own, on the same computer. Of ProPresenter itself, what its API answers
about a capture has been read (the maintainer's, 22.0.1 on a Mac, set to record a file);
a capture has not been made by both and the two compared.

## The Live button

In the toolbar, after the look and before the switches for the output and the stage,
which is where ProPresenter's toolbar has its own, and with ProPresenter's picture for
it, a dot in its rings:

- with no capture under way it says **Live**, and opens the Capture Settings window;
- while a capture runs, the picture is in colour and under it is how long the capture
  has run, in the same colour: **green** while it runs as it should, **yellow** while
  pictures are being dropped (the encoder or the network cannot keep up: any in the last
  five seconds), and **red** when the server cannot be reached, or when the capture has
  stopped for a reason of its own. Clicked, it shows how the capture is going, where it
  is going, what share of its pictures have been dropped and how many bits a second are
  going out, with **Stop Capture** and **Capture Settings…** under them.

## The Capture Settings window

ProPresenter's rows, in its order.

- **Preset**: No Preset, the presets that have been saved, and **Save As…**, which asks
  for a name and saves the settings as they are. A preset chosen makes its settings the
  settings; a setting changed after that makes it No Preset again, and leaves the preset
  as it was saved. With a preset chosen there is **Remove** for it as well, which is this
  app's own.
- **Source**: one of the workspace's screens, audience or stage. A capture is of one
  screen, and it is the whole screen, at the capture's own size, whatever the screen is
  otherwise sent out through (a window, a display, NDI, a card, or nothing).
- **Destination**: **Disk**, a video file, or **RTMP**, a stream to a server.

For a file:

- **Save To**: the Desktop, Documents or Videos folder, or another (**Other…**). The file
  is called `Capture`, the day and the time, and is never written over another.
- **Codec**: H.264 or H.265, each made by the graphics card where it can be and by the
  processor where it cannot; or **H.264 (Software)** and **H.265 (Software)**, made by
  the processor whatever the graphics card can do. ProPresenter's other codecs (ProRes,
  HAP, Notch) are not made here: a workspace set to one says so in the list, and the
  capture will not start until another is chosen.
- **Resolution**: 1920 x 1080, 1280 x 720, or **Custom**, any size from 64 to 3840 wide
  and from 64 to 2160 high (its width a multiple of four and its height of two: what is
  typed is brought to the nearest).
- **Frame Rate**: ProPresenter's seven, from 24 to 60 frames a second.

For a stream:

- **Address**, the server's, which begins `rtmp://` or `rtmps://`, and **Key**, both from
  whoever the stream is sent to. The key is shown as dots except while it is being typed.
- **Encoding**: a size, a rate and megabits a second in one, as ProPresenter has them:
  `1080p60 (10 Mbps)`, `1080p30 (6 Mbps)`, `720p60 (6 Mbps)` and `720p30 (4 Mbps)`. A
  stream is H.264 with AAC sound at 128 kbit a second, which is what a streaming service
  takes.
- **Save Local Copy**: the stream saved as a file as well, with **Save To** for where.
- **Graphics Card: even if it cannot hold the bitrate**, which is this app's own and this
  computer's (see [Which encoder](#which-encoder)).

And for both, **Audio: Routing…**, which opens a matrix of the app's
[channels](audio.md) against the capture's left and right: a cell is clicked to send a
channel there or not, and **Mapping** has **Auto** (the first channel to the left and the
second to the right) and **Clear**.

Under a line is the one button: **Start Capture** for a file, **Start Stream** for a
stream, and **Stop Capture** while one runs. Above it, while one runs, is how long it has
run, what it is doing, and which encoder is making it.

The settings cannot be changed while a capture runs, but for where the sound goes.

## What is captured

The screen's picture, drawn once more out of sight at the capture's size and frame rate:
the layers and the theme the live [look](looks.md) gives that screen, its
[mask](masks.md), and its transitions as they run. It is not the screen's own drawing
read back, so it is the same whether or not the screen is on a display, and it is not
delayed by the screen's Video Delay.

The sound is the app's own channels, as they are after their Mute and Solo, sent to the
capture's left and right by its routing. So a capture has the sound of whatever the app
is playing through its mixer: videos, the audio bin, a channel's tone. It has silence
while nothing is playing, and it has no sound at all on a computer with no sound device
for the app to play through, since the app's channels are mixed as they are sent to one.
A [video input](video-inputs.md)'s sound is not played through the app's mixer, and so
**is not in a capture**: a camera's sound has to reach the stream some other way.

Picture and sound are kept together: in a capture of a video whose flashes and beeps
come at the same moments, on the laptop this is made on, each beep was within a
fiftieth of a second of its flash.

A file is written in pieces as it goes and made an ordinary MP4 or MOV when the capture
is stopped, so that what there is of it, but for its last second or two, can still be
read if the app is killed or the computer loses its power (tried by killing FFmpeg as it
wrote one the same way). A capture that is running when the app is closed is finished
properly first.

## Starting and stopping

- the button in the Capture Settings window;
- **Stop Capture** in the Live button's menu;
- a **Capture** [action](actions.md) on a slide, in a macro or on a timeline: **Start**
  (as the capture is set), **Start** as one of its presets has it, or **Stop**;
- an event of the [calendar](calendar.md) that ProPresenter set to Capture (one cannot be
  made here yet);
- [the API](api.md): `/v1/capture/start` and `/v1/capture/stop`, with
  `/v1/capture/status`, `/v1/capture/settings` (GET and PUT) and
  `/v1/capture/encodings/{type}`, as ProPresenter has them.

In the API a codec has a name of the API's own: `h_264`, `h_265`, `prores_422_hq`,
`automatic`, and here `h_264_software` and `h_265_software` for the two made by the
processor. `/v1/capture/encodings/disk` lists those the app makes for a file, and
`/v1/capture/encodings/rtmp` those it makes for a stream, each with `automatic` last
(which is H.264 here). A stream's `encoding` in the settings is its codec by one of those
names. So the window's **Encoding**, which is a stream's size, rate and bits a second,
is not in the API at all: neither read there nor set.

## A server that cannot be reached

A stream whose server cannot be reached, or whose connection is lost, goes on being
tried every three seconds until the capture is stopped. Meanwhile the Live button is red
and says what went wrong, and a local copy goes on being saved. When the connection is
made again the stream starts at a whole picture, so a viewer sees it at once.

A network that takes the stream more slowly than it is made is given five seconds'
worth; after that what is waiting is let go of, counted as dropped, and the stream
starts again at the next whole picture.

## Which encoder

Compressing video is the costly part, and there are two things that can do it.

- **The graphics card's encoder** (through VA-API), which costs very little of the
  processor.
- **The processor's own** (x264 or x265), which is there on any computer and costs a good
  part of a processor.

The graphics card's is tried first. For a file, if it cannot hold to a number of bits a
second it is run at a quality instead (the file is then as big as its pictures need). For
a stream it is used only if it can hold to the Encoding's bits a second, since a
connection cannot take more than it can take; where it cannot, the stream is made by the
processor, unless **Graphics Card: even if it cannot hold the bitrate** is ticked, which
lets it be run at a quality for a stream too. Lettering on a plain ground then takes a
small part of the Encoding's bits, and a picture that is all movement can take more than
them. The window and the [log](log.md) say which encoder is making a capture.

Some graphics drivers can encode only at a quality. One is the Intel driver as Ubuntu
installs it (`intel-media-va-driver`) on the laptop this is made on, whose graphics are
Intel's of 2017. Ubuntu's `intel-media-va-driver-non-free` is a fuller build of the same
driver, and is said to hold a bitrate on such graphics: that has not been tried here.
A computer with an NVIDIA card has no encoder of the card's that this app uses, and so
uses the processor's.

A graphics card's encoder is never opened by the app before it has been tried in a
process of its own, since a driver that cannot encode may stop the program that asks it
to: the older Intel driver (`i965`), as Ubuntu builds it, does.

## What it costs

With no capture running, nothing: no screen is drawn for one, no thread runs, and the
mixer hands its sound to nobody.

While one runs, on the 2017 laptop this is made on (two cores, four threads, Intel HD
620), at 1920 by 1080 and thirty frames a second:

- drawing the screen for the capture and taking it back from the graphics card takes the
  app's own thread under three thousandths of a second a frame, and nothing for a frame
  at which the screen has not changed;
- what the whole app takes of the processor, as a share of one of its four threads:

| | A still slide | A video all in movement |
| --- | --- | --- |
| No capture | 0% | 7% |
| Captured, by the graphics card | 2% | 18% |
| Captured, by the processor | 35% | 66% |
| Captured at 1280 by 720, by the processor | 17% | 36% |

The video was FFmpeg's test picture, every pixel of which changes at every frame: filmed
pictures and motion backgrounds take less. No picture was dropped in any of these.

Sixty frames a second by the processor at 1920 by 1080 took more than one of its threads
whole, and dropped pictures as it started: more than that laptop has to give while it
also runs a show. By the graphics card, sixty a second cost no more than thirty.

The processor's encoder is x264 at its "veryfast" setting, or on a computer of four
threads or fewer the next quicker ("superfast"), and it runs a little below the rest of
the app, so that when the processor is short it is the capture that waits.

## Where it is kept

The settings and the presets are the workspace's, in ProPresenter's file of how the
workspace is set up (`Configuration/Workspace`, its `record_settings`), where
ProPresenter keeps them: a capture set up there is set up here, and the other way about.
A stream's key is in that file, as ProPresenter has it, and is given by the API's
`/v1/capture/settings`; it is never written in the log.

**Graphics Card: even if it cannot hold the bitrate** is this computer's, in the app's
own settings.

## Not here

- ProPresenter's **Resi** destination. A workspace set to it says so, and is left so
  until another destination is chosen.
- ProRes, HAP and Notch files.
- A stream in H.265, which ProPresenter's API lists for one: a stream here is H.264,
  whatever the workspace's file says.
- More than one destination of a kind: one server, as in ProPresenter.
- A video input's sound in a capture (see above).
- More than two channels of sound.
- Making a calendar event that captures.

## What is a guess

The maintainer has read through these and is content with them as they are. They are
still not known to be what ProPresenter does.

- Which **Encodings** ProPresenter's list has. Only `1080p60 (10 Mbps)` has been seen;
  the other three are in its pattern. Whatever a workspace's file holds that is none of
  them is named in the same pattern, listed and kept. (ProPresenter's API does not say:
  what it calls encodings are codecs.)
- How ProPresenter's Live button looks while a capture runs. Its place in the toolbar
  and its picture are ProPresenter 22's; the pictures in its help of one that is running
  are of an older ProPresenter, a green box with the time in it over the preview. The
  colours are from those. That they are given to the picture and to the time under it is
  this app's.
- That a stream with **Save Local Copy** is two destinations in ProPresenter's file, the
  server and then the file.
- That a setting changed while a preset is chosen leaves the preset as it was (and makes
  it No Preset), where ProPresenter might change the preset.
- What a file is called, and that it goes to the Videos folder when nowhere has been said.
- What ProPresenter does when a server cannot be reached, beyond its indicator going red.
  Trying again every three seconds is this app's.
- In the API: which way round `audio_routing` is. ProPresenter's own answer for the first
  channel to the left and the second to the right is `[[0],[1]]`, which reads the same
  either way; here the outer list is the capture's two channels and each inner one the
  app's channels sent to it. That a stream's `encoding` is its codec, which is what
  ProPresenter lists as a stream's encodings (no stream's settings have been read from
  it). And the names `notch`, `h_264_software` and `h_265_software`, which the list read
  from a Mac had not: they are in the pattern of the thirteen it had.
- Which codec ProPresenter writes for a stream of its own.
- That a Capture action's start with no preset starts the capture as it is set; and how
  ProPresenter writes such actions, none having been seen in a file of its own.
- That the capture's sound is the channels after their Mute and Solo.
- The words in the Live button's menu for a capture that is not Active.
