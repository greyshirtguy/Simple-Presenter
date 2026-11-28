#pragma once

#include "audiorouting.h"

#include <QByteArray>
#include <QDateTime>
#include <QList>
#include <QSize>
#include <QString>
#include <QStringList>

// What a capture is set to: ProPresenter's Capture Settings, as plain data, and the
// rules about them that need no window and no file (tests/unit/tst_capturesettings.cpp).
// capture.h has what a capture is; capturefile.h keeps these in ProPresenter's file.
//
// ProPresenter's window (support.renewedvision.com, "Streaming a ProPresenter Screen to
// An RTMP Server" and "Recording ProPresenter Screens") has a Source, which is one of
// the screens; a Destination, a video file ("Disk") or a stream to a server ("RTMP");
// and then, for a file, where it is saved, its codec, its resolution and its frame rate,
// and for a stream, the server's address and its key, an Encoding that is a size, a rate
// and a number of bits a second in one ("1080p60 (10 Mbps)"), and whether a copy is
// saved as a file as well. Its file has all of that as one encoder (a codec, a width and
// height, a rate, bits a second for picture and for sound) and a list of destinations,
// and that is what is kept here.
//
// What is not ProPresenter's, or is a GUESS:
//
//   - Which Encodings its list has. Only "1080p60 (10 Mbps)" has been seen (in a picture
//     in its help, and it is what the maintainer's own file holds). The four here are
//     that and three in its pattern; and whatever a file holds that is none of them is
//     named in the same pattern and kept.
//   - The codecs. ProPresenter's file names sixteen, most of them a Mac's (ProRes, HAP,
//     Notch). This app makes H.264 and H.265, each by the graphics card where it can and
//     by the processor where it cannot, or by the processor when that is what is asked
//     for ("H.264 (Software)"). A file that names another is kept as it is and the
//     capture says that it cannot be made.
//   - A stream is always H.264, whatever codec the file holds: it is what every
//     streaming service takes down RTMP. (ProPresenter's API lists H.265 for a stream as
//     well, and "automatic": it is not known which it writes for a stream of its own.)
//   - What a file is called, and where it goes when nowhere has been said: "Capture",
//     the day and the time, in the Videos folder.
namespace capturesettings {

// ProPresenter's numbers for a codec (Recording.Stream.Codec)
enum Codec {
    Automatic = 0,
    H264 = 1,
    H265 = 2,
    ProRes422Proxy = 3,
    ProRes422LT = 4,
    ProRes422 = 5,
    ProRes422HQ = 6,
    ProRes4444 = 7,
    ProRes4444XQ = 8,
    Hap = 9,
    HapAlpha = 10,
    HapQ = 11,
    HapQAlpha = 12,
    Notch = 13,
    H264Software = 14,
    H265Software = 15
};

// What a codec is called, whichever of ProPresenter's it is; whether this app makes it;
// and the ones it does, in the order they are offered
QString codecName(int codec);
bool codecMade(int codec);
QList<int> codecsOffered();
// What ProPresenter's API calls a codec ("h_264", "prores_422_hq"): its
// /v1/capture/encodings lists them so, and its settings name one so. Thirteen of the
// names are as the maintainer's ProPresenter gave them (22.0.1 on a Mac, 2026-11-28);
// the three its list had not (Notch, and the two made by the processor) are GUESSES in
// the same pattern, and a number that is none of ProPresenter's is "codec_" and the
// number, which is this app's own. And the codec a name asks for: -1 for none.
QString codecApiName(int codec);
int codecOfApiName(const QString &name);
// The codecs the API lists for a kind of destination, by those names: the ones this app
// makes for it, and "automatic" last, as ProPresenter has it. For a stream that is
// H.264 alone (see above; ProPresenter lists H.265 for one as well), and for Resi,
// which the app has not, nothing.
QStringList apiEncodings(int destination);

// A frame rate: ProPresenter's number for it (Recording.Stream.FrameRate), what it is
// called, and what it is as two whole numbers
struct Rate
{
    int number = 4;
    QString name;
    int numerator = 30;
    int denominator = 1;
};
QList<Rate> rates();
// (A number that is none of them is thirty a second)
Rate rateOf(int number);
// The rate nearest to so many frames a second
int rateNear(double framesASecond);

struct Encoder
{
    int codec = H264;
    int width = 1920;
    int height = 1080;
    int rate = 7;
    int videoBitrate = 10'000'000;
    int soundBitrate = 128'000;

    bool operator==(const Encoder &other) const = default;
};

// A stream's Encoding: what an encoder's size, rate and bits a second are called in
// ProPresenter's pattern ("1080p60 (10 Mbps)"); the ones offered; and the encoder a
// name in that pattern asks for (its size sixteen by nine), if it is one. The codec
// and the sound are left as `encoder` has them.
QString encodingName(const Encoder &encoder);
QList<Encoder> encodings();
bool encodingOf(const QString &name, Encoder *encoder);

// The size a picture can be captured at nearest to one asked for: no smaller than 64
// either way and no larger than 3840 by 2160, its width a multiple of four and its
// height of two (which the encoders need, and the way the picture is read back)
QSize sizeNear(int width, int height);

enum Destination { Disk = 0, Rtmp = 1, Resi = 2 };
enum Container { ContainerUnknown = 0, Mov = 1, Mp4 = 2 };
// A container's name for FFmpeg, and for the end of a file's name ("mp4", "mov")
QByteArray containerName(int container);

// Where a file is saved: one of the folders ProPresenter offers by name ("desktop",
// "documents", "videos"), another ("other", with its path), or nowhere said yet ("")
struct Folder
{
    QString kind;
    QString path;

    bool operator==(const Folder &other) const = default;
};
// The folder itself, on this computer; and what it is called in the window
QString folderPath(const Folder &folder);
QString folderName(const Folder &folder);

struct Settings
{
    // The source: a screen, by its id and (for a file that names one this workspace no
    // longer has) its name
    QString screenId;
    QString screenName;
    int destination = Disk;
    // A stream's server, and its key
    QString address;
    QString key;
    // A stream saved as a file as well
    bool saveLocal = false;
    Folder folder;
    int container = Mp4;
    Encoder encoder;
    // The sound: whether the app's channels go to the capture's two by ProPresenter's
    // Auto (the first to the left, the second to the right), or as `soundRoutes` has
    // them: for each of the app's channels, which of the capture's it goes to
    bool soundCustom = false;
    audiorouting::Routes soundRoutes;

    bool operator==(const Settings &other) const = default;
};

// How many channels a capture's sound has: left and right
constexpr int kSoundChannels = 2;
// Where the app's channels go in a capture (see Settings), for a workspace of
// `appChannels`
audiorouting::Routes soundRoutesOf(const Settings &settings, int appChannels);

// Whether it writes a file, and whether it sends to a server
bool files(const Settings &settings);
bool streams(const Settings &settings);
// The codec it is made with: the one chosen, or for a stream H.264 (see above)
int codecUsed(const Settings &settings);
// Why it cannot be started as it is set, or nothing. (That its screen is one the
// workspace has is Capture's to see.)
QString problemOf(const Settings &settings);

// A stream's address with its key, as FFmpeg is given it; and the address as it may be
// written in a log, which a key never is: its kind and the server's name, and no more
QString streamUrl(const QString &address, const QString &key);
QString serverOf(const QString &address);

// What a file made at a moment is called; and a name like it that no file in a folder
// has yet (" 2" put after it, and so on)
QString fileName(const QDateTime &when, int container);
QString freeName(const QString &folder, const QString &name);

// How long a capture has run: in full, "0:00:07", "1:23:45"; and as ProPresenter's
// indicator has it, with no hours until there are some, "0:07", "1:23:45"
QString timeText(double seconds);
QString clockText(double seconds);

// An encoder that could make a capture: FFmpeg's name for it, whether it is the
// graphics card's, and whether it is run at a quality (`quality`, a quantiser) because
// it cannot hold a number of bits a second
struct Candidate
{
    QByteArray encoder;
    bool hardware = false;
    bool byQuality = false;
    int quality = 0;

    bool operator==(const Candidate &other) const = default;
};
// The encoders to try for a capture, the best first; the last is the processor's own,
// which is there on any computer. The graphics card's at a quality is tried for a file,
// which can be any size; for a stream only if `cardAtQuality` says so (a setting of
// this computer's: see Capture), since a connection cannot take more than it can take
// and an encoder run at a quality sends as much as the picture needs. The quality is
// then one that keeps an ordinary picture near the bits a second that were asked for
// (streamQuality).
QList<Candidate> candidates(const Settings &settings, bool cardAtQuality);
// The quantiser for a graphics card's encoder making a stream it cannot hold to a number
// of bits a second: by how many bits there are for each pixel of each picture. A GUESS at
// what keeps filmed pictures near that number (a tenth of a bit a pixel at 27, and six
// more for every halving); lettering on a plain ground takes a small part of it, and a
// picture that is all movement more.
int streamQuality(const Encoder &encoder);
// What an encoder is called where the app says which is in use
QString candidateName(const Candidate &candidate);

}
