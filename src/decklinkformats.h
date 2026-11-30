#pragma once

#include <QList>
#include <QString>
#include <QtGlobal>

// What a screen sent out through a Blackmagic DeckLink card is sent as (see decklink.h):
// the video formats offered for one, and what is done to its pictures on the way.
//
// The formats. ProPresenter offers a long list under each card output; these are the
// ones the maintainer asked for, as the card is asked for them: 1080 lines at 24, 25,
// 29.97, 30, 50, 59.94 and 60 frames a second, and 720 at 50, 59.94 and 60, all
// progressive. (720 at 25 and 30 were asked for too; Blackmagic's SDK has no such
// formats, so they are not here.) Each is known by the name the settings show
// ("1080p29.97"), which is also what is kept in the app's settings, and has the code the
// SDK gives it, which is written out here, as the SDK writes it, so that these rules do
// not need the SDK to be built or tested (decklink.cpp checks that the two agree).
//
// The pictures. The app draws a screen with the colours of what is see-through already
// multiplied by how see-through it is ("premultiplied"), which is what a vision mixer
// keying a fill over a picture mostly wants, and what ProPresenter calls Premultiplied.
// Straight is the colours as they would be if they were not: each pixel's colour divided
// by its opacity, which unpremultiplied() does, on the four bytes a pixel the card is
// handed (blue, green, red and opacity, in that order). A pixel nothing is drawn on has
// no colour either way.
//
// The beat. Every screen going out through a card is drawn in the same passes, so that
// outputs change together rather than one after another (see decklink.h); these are the
// rules of when. A screen is drawn when something in it has changed, at most once a
// frame of its format, on the beat of the frames drawn before it, and a pass is due when
// the soonest of the screens waiting to be drawn is. It takes with it every other screen
// waiting that would be due within half a frame of its own: drawn a little early and in
// step, rather than on its own a moment later. Screens of one format share their beat
// from their first pass together, and so are always drawn together; the half frame is
// for formats of different rates. One drawn early keeps its own beat, so it is never
// drawn oftener than its format's frames come. And a screen that has changed but whose
// card has not yet given back a frame to draw into (the card keeps one while it is
// handed over, which can take it up to a frame) is waited for, half a frame at most,
// so as to be drawn with the others rather than alone a moment after them: once one
// screen is drawn on its own, it stays out of step with the rest until the next pass
// that waits for it. (Seen with a stand-in for the card that was slow to give frames
// back: the screens fell into alternate passes.)
//
// The card's frames as the clock. That beat is the app's own clock's, at the format's
// rate, and a card sends its frames by a clock of its own (its crystal, or what it is
// locked to): the two drift apart, a little each frame, so that while a screen moves the
// card now and then shows a frame twice, or a frame comes too late for its turn and the
// one after it is skipped. ProPresenter lets one of its outputs be the "clock source" for
// its drawing (in its Screens settings: its words for that are not known here, and the
// setting is called Clock Source after the field of its preferences that keeps it), and
// so can this app, for its screens going out through a card. While one of the card's
// outputs is that, and is sending, every screen going out through a card at the same
// rate is drawn by its frames: each is drawn `lead` before one of the card's frames
// begins, as read from the card (CardClock), and never twice in one of its frames. A
// screen of another rate keeps the app's beat. (A window on a display is drawn by the
// display's own refreshes, whatever this is set to: see FrameClock.)
//
// The outputs of one screen. A screen of several outputs drawn as one (a combined screen:
// see Screens) is one picture in parts, and where the parts meet on a wall, a part that
// is a frame behind the other shows as a tear in whatever moves. A frame handed to an
// output goes out as that output's next frame begins (Blackmagic's staff, on its forum:
// "at the next clock interval"), so two outputs handed their parts at the same moment
// send them out together only if no frame of either begins between that moment and the
// handing over being done. By the app's own clock that moment drifts through the card's
// frames, and for as long as it is near where they begin, one part may go out a frame
// after the other. So the outputs of one screen that go out through a card are always
// kept to a card's frames, whatever the Clock Source is: to those of one of themselves
// (together()), drawn so as to be handed over in the middle of the stretch in which no
// frame of any of them begins (leadTogether()), held if they are ready outside it
// (heldFor()), and drawn in the same passes or in none (readyTogether()). (And while the
// Clock Source is Automatic, any other screen going out through a card at their rate is
// drawn with them, by the same frames: see Passes::keptOf in decklink.cpp.)
//
// What that cannot do is move the outputs' own frames. The outputs of a card that is
// locked to a reference signal (genlock) begin their frames together; with none, each
// output is timed by itself (Blackmagic's guide asks for a common reference before
// outputs can be started in step, and says nothing of a DeckLink Duo 2's being in step
// without one: what a real one does has not been seen here). Outputs whose frames begin
// apart send what they are handed that far apart at best, and that is what together()
// finds, and the log and the settings say. (Blackmagic's SDK has a surer way, playback
// groups, which start outputs on the same frame: for frames scheduled ahead only, and
// on a Duo 2 only with a reference signal. Not done: see decklink.h.)
namespace decklinkformats {

struct Format
{
    QString name;
    int width = 0;
    int height = 0;
    // Frames a second, as a fraction (30000 over 1001 for 29.97)
    int rateNumerator = 0;
    int rateDenominator = 1;
    // The SDK's code for it (its BMDDisplayMode)
    quint32 mode = 0;
};

// Every format offered, in the order the menu offers them
const QList<Format> &formats();

// The format of that name, or null
const Format *formatNamed(const QString &name);

// Turns pixels of blue, green, red and opacity, premultiplied, into straight ones, in
// place: `pixels` of them, four bytes each.
void unpremultiplied(uchar *pixels, qsizetype count);

// A frame of the format, in nanoseconds (33,366,666 for 29.97)
qint64 period(const Format &format);

// A screen waiting to be drawn (something in it has changed): when it may next be, how
// long a frame of its format is (in nanoseconds, on one clock for all), and whether its
// card has a frame free to draw it into
struct Waiting
{
    qint64 next = 0;
    qint64 period = 0;
    bool ready = true;
    // Kept to a card's frames (onCard): drawn only at its moment, `next`, and not with
    // another a little early
    bool onCard = false;
};

// When the next pass is due: when the soonest of these that has a frame free may be
// drawn, or, if one that would be drawn with it has no frame free yet, half a frame of
// that one's later (when its frame comes back sooner, it is due again at once); -1 if
// none has a frame free
qint64 passDue(const QList<Waiting> &waiting);

// Whether a pass at `now` draws this one: it is due, or would be within half a frame
// (and has a frame to be drawn into)
bool drawnInPass(const Waiting &screen, qint64 now);

// When a screen drawn at `now` may next be drawn: a frame on from when it was due, if it
// was drawn within a frame of that (on the beat of the frames before, or a little early),
// and a frame from now if it was not (it comes after a while of nothing). One kept to a
// card's frames, half a frame from now: so that its next moment is in the card's next
// frame, whichever way the card's frames have drifted from the format's.
qint64 nextAfter(const Waiting &screen, qint64 now);

// A card's own frames, as read from it at a moment of the passes' clock (`at`): how far
// into one of its frames it was then, and how long its frames are (by its own clock: the
// format's length, near enough, and what keeps the reading true for a while), all in
// nanoseconds
struct CardClock
{
    qint64 at = 0;
    qint64 inFrame = 0;
    qint64 period = 0;
};

// How late a pass can be woken and still be the one for its moment: a timer's lateness,
// and the GUI thread finishing what it was doing (the lead has room for it)
constexpr qint64 kLate = 3'000'000;

// A screen waiting, kept to the card's frames: due `lead` before the first of the card's
// frames that is to begin at or after when it may be drawn (and a moment ago, up to
// kLate, is still now), and marked as kept to them
Waiting onCard(Waiting screen, const CardClock &card, qint64 lead, qint64 now);

// How long a pass is taken to take, for beginning it in time: of how long the last
// passes took, the longest but for the few that took longest of all (one in eight). Not
// the very longest: a pass held up once (the app's thread busy with something else) is
// not what the next thirty are to be timed by, which would put them all at another point
// of the card's frames for half a second, and back again.
qint64 passLength(QList<qint64> lately);

// How long before a card's frame begins its pass is to begin: as long as a pass takes
// (passLength), and 8 ms for handing the frame over, which with a 1080 frame is 8 MB on
// its way to the card (a GUESS at what a card needs: the SDK's guide does not say how
// long before its frame a frame handed over synchronously must come). It may come to
// more than a frame, for passes that take long: the moments are a frame apart whatever
// it is, and the frames then go out a frame of the card's later.
// (It was held to three quarters of a frame at first. With two 1080 outputs at sixty
// frames a second a pass can take ten milliseconds and more, which is read back from
// the graphics chip twice; held to 12.5 ms the frames were then handed over as the
// card's next frame began.)
qint64 leadFor(qint64 pass, qint64 period);

// Where in the card's frames the outputs of one screen may be handed theirs. Two outputs
// handed their parts of a picture as a frame of theirs begins may send them out a frame
// apart: one takes its part for the frame beginning, and the other has it for the next.
// So nothing is handed to them from kBeforeFrame before a frame of the one they are kept
// to begins, until kAfterFrame after the last of the others' has begun (`apart` after
// the first's: see together()). kBeforeFrame is a GUESS at the most a card may need to
// take a frame in, with something over for one output taking a little longer than the
// other (the SDK's guide does not say; what a real card needs has not been measured);
// kAfterFrame is for the readings of the card's frames being a little out.
constexpr qint64 kBeforeFrame = 6'000'000;
constexpr qint64 kAfterFrame = 1'000'000;

// The same for the outputs of one screen (see together()): as long as a pass takes, and
// as long again as puts the handing over in the middle of the stretch in which they may
// be handed their frames, as far from either end of it as can be (at sixty frames a
// second, with outputs in step, a frame is 16.7 ms, the stretch 9.7, and that is 10.8 ms
// before the frame begins); but no more than 12 ms before, which at slower rates is far
// enough from the end and keeps what is drawn from going out later than it need.
qint64 leadTogether(qint64 pass, qint64 period, qint64 apart);

// How long the frames of one screen's outputs, ready to be handed over at `now`, are
// held first: nothing, in the stretch in which they may be handed over; and until that
// stretch next begins, if a pass has taken longer than it was taken to take and they are
// ready as the outputs' frames begin (kBeforeFrame, kAfterFrame). They then go out a
// frame later, all of them, and not one part a frame after the other. `first` is the
// frames of the output they are kept to, and `apart` how long after its frames the last
// of the others' begins. Nothing if there is no such stretch (outputs most of a frame
// apart every way), or the card's frames are not known.
qint64 heldFor(const CardClock &first, qint64 apart, qint64 now);

// Which of the outputs of one screen the others are kept to, and how far apart their
// frames begin: of the outputs' frames as read from their cards (all of one rate), the
// one after whose frame's beginning the others' follow soonest, and how long after it
// the last of them begins (`apart`). Handed over before that one's frame begins, and
// after the last of the others' has, the parts go out `apart` from each other, which is
// the least they can: 0 for outputs in step. `current` is the one they are kept to now
// (-1 for none), which they stay with while its frames begin within a millisecond of
// that one's: two readings of outputs in step differ by a hair either way, and the
// passes are not to hop from one to the other. `first` is -1 if any has not been read.
struct Together
{
    int first = -1;
    qint64 apart = 0;
};
Together together(const QList<CardClock> &outputs, int current = -1);

// The outputs of one screen are drawn in the same passes or in none: `groups` says for
// each of `waiting` which screen it is an output of (-1 for a screen of one output),
// and where one of a screen's outputs has no frame free to be drawn into, none of that
// screen's outputs is ready. (One drawn and the other not is a part of the picture a
// frame ahead of the other; both are drawn when the frame has come back.)
void readyTogether(QList<Waiting> &waiting, const QList<int> &groups);

}
