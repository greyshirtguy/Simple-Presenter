#pragma once

#include <QByteArray>
#include <QString>
#include <QStringList>

#include <memory>
#include <vector>

namespace audiomix {
class Mixer;
}

// What turns a screen's pictures and the app's sound into a video file, a stream to a
// server, or both: ProPresenter's Capture (capture.h has the whole of it, and
// capturesettings.h what is chosen). This is the part that compresses and sends, as
// plain C++ with nothing of the windows in it, so that it is tried by itself
// (tests/unit/tst_captureencoder.cpp).
//
// It is FFmpeg's libraries that do the work, which the app is built with already: the
// video compressed as H.264 (or H.265), the sound as AAC, and the two put together as an
// MP4 or MOV file, and as FLV down an RTMP connection, which is what a streaming service
// takes.
//
// Three threads, of which the one that draws only ever hands over:
//
//   - The thread that draws hands over a picture for each frame (push), or says that the
//     picture is as it was (repeat). It never waits: if four are already waiting to be
//     compressed, the new one is let go of and counted, which is what "dropping frames"
//     means here.
//   - The encoder's thread, made by start(), compresses each picture, asks the mixer it
//     was given for the sound that is due and compresses that, and writes both to the
//     file. It runs a little below the app's other threads (a "nice" of 5, which the
//     compressor's own threads take after it), so that when the processor is short it is
//     the capture that waits and not what the audience is looking at.
//   - The sender's thread, made when there is a server to send to, holds the connection.
//     What has been compressed is put in a line for it, so that a network that has
//     stopped taking it holds up neither the file nor the encoder: when the line is five
//     seconds long it is emptied, and sending starts again at the next whole picture. A
//     connection that is lost, or cannot be made, is tried again every three seconds
//     until the capture is stopped. (A GUESS at what is wanted: ProPresenter's help says
//     only that its indicator goes red.)
//
// The pictures come as NV12: the brightness of every pixel, a row after another from
// the top, and then the two colour values of every two-by-two block, side by side, for
// half as many rows. It is what a graphics card's encoder takes as it is, and is
// three-eighths the size of the picture as red, green, blue and alpha, which matters
// because every picture is read back from the graphics card (CaptureScreen does the
// conversion there, in a shader).
//
// The graphics card's encoder (VA-API), where the plan says to use it, is handed each
// picture and gives back the compressed one, at a few percent of a processor; the
// processor's own (x264) costs a good part of one. Which is used is decided before this
// is started (capturesettings::candidates, and Capture, which tries the graphics card's
// in a process of its own first: see probe()).
//
// Picture and sound are kept together by the clock: a picture is stamped with the frame
// it was drawn for, and the sound with how much of it there has been, which is read
// from the mixer `soundDelay` seconds late, since that is how much later than its
// picture a player's sound comes out of the app's mixers.
//
// A file is written so that it can be read even if the app is killed before it is
// finished ("hybrid fragmented": in pieces a few seconds long as it goes, and made an
// ordinary file when it is finished properly).
namespace captureencoder {

struct Plan
{
    int width = 1920;
    int height = 1080;
    // Frames a second, as two whole numbers (30000 over 1001 for 29.97)
    int rateNumerator = 30;
    int rateDenominator = 1;
    // The video encoder, by FFmpeg's name for it ("libx264", "h264_vaapi", "libx265",
    // "hevc_vaapi"), and whether it is the graphics card's
    QByteArray encoder = "libx264";
    bool hardware = false;
    // Bits a second, which the encoder holds to; or 0, and `quality` (a quantiser, from
    // 1 to 51, less being better and bigger) for an encoder that cannot hold to one
    int bitrate = 6'000'000;
    int quality = 0;
    int soundBitrate = 128'000;
    // Where it goes, either or both: a file, in the container named ("mp4" or "mov"),
    // and a server, as rtmp://…/key
    QString file;
    QByteArray container = "mp4";
    QString url;
    // How late the sound is read (see above), in seconds
    double soundDelay = 0.12;
    // For the tests, which need an encoder that cannot keep up: how long it is made to
    // wait at each picture, in thousandths of a second
    int holdUpMs = 0;
};

struct Status
{
    enum State {
        // Not started
        Idle,
        // Its encoders and its file are being opened
        Starting,
        Running,
        // It could not start, or could not go on: `problem` says why
        Failed,
        // Stopped, with everything written
        Finished
    };
    State state = Idle;
    QString problem;
    // Whether it has a server to send to, whether it is connected to it now, and if it
    // is not, what went wrong the last time it tried
    bool streaming = false;
    bool connected = false;
    QString streamProblem;
    // What the file could not be written for, if it could not (the stream goes on)
    QString fileProblem;
    // How many pictures have been compressed; how many were let go of because the
    // encoder had not caught up, or because the network had not; and how long ago the
    // last was, in seconds (less than 0 for never)
    qint64 frames = 0;
    qint64 dropped = 0;
    double sinceDropped = -1;
    // How long it has been running, in seconds, and how much has gone to the server
    // and into the file, in bytes
    double seconds = 0;
    qint64 sent = 0;
    qint64 written = 0;
};

class Engine
{
public:
    Engine();
    ~Engine();
    Engine(const Engine &) = delete;
    Engine &operator=(const Engine &) = delete;

    // Starts it, and comes straight back: status() says how it is going. `sound` is the
    // mixer to take the sound from, which gives two channels at 48 kHz and is asked only
    // from the encoder's thread; with none, the sound is silence.
    void start(const Plan &plan, audiomix::Mixer *sound);
    // Somewhere to put a picture: as many bytes as one takes (pictureBytes), one that
    // has been used before where there is one
    std::vector<uchar> take();
    // The picture of frame `index` (the frames counted from the start, at the plan's
    // rate), or word that it is the same as the last. A frame that is left out is a
    // picture held for longer.
    void push(std::vector<uchar> &&picture, qint64 index);
    void repeat(qint64 index);
    // Asks it to finish: what is waiting is compressed, the file is completed and the
    // connection closed, on its own threads. finished() says when that is done, and
    // wait() does not come back until it is.
    void stop();
    bool finished() const;
    void wait();
    Status status() const;
    // The moment its frames are counted from, on the computer's steady clock, in
    // billionths of a second; less than 0 until it is running. (What hands it pictures
    // counts frames from the same moment, so that picture and sound keep together.)
    qint64 beganAt() const;

private:
    struct Private;
    std::unique_ptr<Private> d;
};

// How many bytes a picture is
inline size_t pictureBytes(int width, int height)
{
    return size_t(width) * size_t(height) * 3 / 2;
}

// Tries a plan's video encoder out: opens it and has it compress three pictures.
// Answers 0 if it did, and says in `said` what it found either way.
//
// This is for a process of its own (main.cpp, `--capture-probe`), which Capture runs
// before the app itself ever opens a graphics card's encoder. A graphics driver that
// cannot encode does not always say so: the older Intel driver, as Ubuntu builds it,
// stops the whole program instead (an assertion in i965_drv_video, seen 2026-11-27 on
// the laptop this is made on). A process that is stopped that way is only a failed
// try; the app would be the show.
int probe(const Plan &plan, QString *said);
// The same as a program: what the try-out is run with (after the program's own name),
// whether a program was started to be one, and the try-out run, with what it found
// written out, for main() to return.
QStringList probeArguments(const Plan &plan);
bool isProbe(int argc, char *argv[]);
int runProbe(int argc, char *argv[]);

}
