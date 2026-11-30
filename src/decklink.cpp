#include "decklink.h"

#include "sessionlog.h"

#include <DeckLinkAPI.h>
#include <DeckLinkAPIVideoOutput_v15_3_1.h>

#include <QElapsedTimer>
#include <QGuiApplication>
#include <QHash>
#include <QOpenGLContext>
#include <QOpenGLFramebufferObject>
#include <QOpenGLFunctions>
#include <QQuickGraphicsDevice>
#include <QQuickRenderControl>
#include <QQuickRenderTarget>
#include <QQuickWindow>
#include <QSettings>
#include <QTimer>

#include <algorithm>
#include <cstdlib>
#include <mutex>
#include <utility>
#include <vector>

#ifndef GL_BGRA
#define GL_BGRA 0x80E1
#endif
#ifndef GL_PACK_ROW_LENGTH
#define GL_PACK_ROW_LENGTH 0x0D02
#endif

// decklinkformats.cpp writes the SDK's codes for its formats out itself, so that its
// rules can be built without the SDK; here they are held against the SDK's own.
static_assert(bmdModeHD1080p24 == 0x32347073 && bmdModeHD1080p25 == 0x48703235 && bmdModeHD1080p2997 == 0x48703239
              && bmdModeHD1080p30 == 0x48703330 && bmdModeHD1080p50 == 0x48703530 && bmdModeHD1080p5994 == 0x48703539
              && bmdModeHD1080p6000 == 0x48703630 && bmdModeHD720p50 == 0x68703530 && bmdModeHD720p5994 == 0x68703539
              && bmdModeHD720p60 == 0x68703630,
              "decklinkformats.cpp's codes are not the SDK's");

// Which of the SDK's interfaces are asked for. A new version of the SDK gives some of
// its interfaces new ids, and a card's driver answers only to the ids of its own version
// and the ones before: a driver older than the SDK does not know the newest. Asked for by
// SDK 16.0's ids, as this file did at first, Desktop Video 15.0 answered for none of its
// connectors, and no output was found at all. So the app asks for the ids of Desktop
// Video 14.3 to 15.3.1, which the SDK keeps (its files with _v15_3_1 in the name) so
// that programs built for them go on working with later drivers: every driver from 14.3
// on answers to them, 16.0's and later's included. Nothing this app does needs what 16.0
// changed. (The other interfaces used here, IDeckLink, IDeckLinkIterator,
// IDeckLinkAPIInformation, IDeckLinkKeyer and the frames, have kept their ids since 14.3.)
using DeckLinkAttributes = IDeckLinkProfileAttributes_v15_3_1;
using DeckLinkOutput = IDeckLinkOutput_v15_3_1;
using DeckLinkBuffer = IDeckLinkVideoBuffer_v15_3_1;
static const REFIID &iidAttributes = IID_IDeckLinkProfileAttributes_v15_3_1;
static const REFIID &iidOutput = IID_IDeckLinkOutput_v15_3_1;
static const REFIID &iidBuffer = IID_IDeckLinkVideoBuffer_v15_3_1;
// The oldest Desktop Video those ids are known to, as BMDDeckLinkAPIVersion writes it
constexpr int64_t oldestVersion = 0x0e030000;

namespace decklink {

// The card's side of a screen sent out through it: the output opened, frames of the
// card's own to draw into, and a frame handed to the card. open() and the writing are
// done on the screen's thread, display() on a thread of its own, since the card may keep
// it until the frame is shown.
class Card
{
public:
    virtual ~Card() = default;
    // Opens the output with this id (or failing that, of this name) in this format, keyed
    // or not; answers with what went wrong, or nothing.
    virtual QString open(const QString &id, const QString &name, const decklinkformats::Format &format, bool keyed, bool external,
                         int blend) = 0;
    // How many frames there are to take turns with, and how many bytes a row of one has
    virtual int frames() const = 0;
    virtual int rowBytes() const = 0;
    // A frame's bytes, to be written; and then to be read (for picture())
    virtual uchar *beginWriting(int frame) = 0;
    virtual void endWriting(int frame) = 0;
    virtual const uchar *bytes(int frame) = 0;
    // Hands a frame to the card, to be its next. Says whether the card took it.
    virtual bool display(int frame) = 0;
    // The card's own frames, now: how far into one it is, and how long they are, in
    // nanoseconds, by the clock its frames go out by; false if it cannot say. (On the
    // thread display() is on: a card busy with a frame may keep its caller waiting.)
    virtual bool readClock(qint64 *inFrame, qint64 *period) = 0;
    // Whether the card says the output is locked to a reference signal (genlock): 1 that
    // it is, 0 that it is not, -1 if it cannot say (on the thread display() is on)
    virtual int reference() { return -1; }
    // For the tests: for each frame handed over since this was last asked, which of the
    // card's own frames it came in (counted from any start) and how far into it, in
    // milliseconds (the pretend card's only)
    virtual QList<QPointF> handedAt() { return {}; }
    virtual void close() = 0;
};

// The passes' clock (see Passes), in nanoseconds: steady, from the first time it is
// asked, and the same on every thread (the card's frames are read on the card's)
qint64 passesClock()
{
    static const QElapsedTimer started = [] {
        QElapsedTimer timer;
        timer.start();
        return timer;
    }();
    return started.nsecsElapsed();
}

// The output chosen as the clock (DeckLink::setClockSource): by its id, or failing that
// its name, as a screen finds its output; none for Automatic
struct ClockChoice
{
    QString id;
    QString name;
};

ClockChoice &clockChoice()
{
    static ClockChoice choice;
    return choice;
}

}

namespace {

using decklink::Card;
using decklink::passesClock;
using decklinkformats::Format;

struct Output
{
    QString id;
    QString name;
    QString model;
    bool internal = false;
    bool external = false;
    QStringList formats;
    // Why a connector is not an output, for the log, when it is not
    QString left;
};

// What was found the last time the outputs were looked for. (One for the app, as the
// card is: every screen and the settings see the same.)
struct Found
{
    bool looked = false;
    bool available = false;
    QString version;
    QString problem;
    QList<Output> outputs;
};

Found &found()
{
    static Found kept;
    return kept;
}

bool pretending()
{
    return qEnvironmentVariableIsSet("SP_TEST_DECKLINK");
}

// A name the library hands over, which is the caller's to let go of
QString taken(const char *text)
{
    const QString made = QString::fromUtf8(text ? text : "");
    std::free(const_cast<char *>(text));
    return made;
}

// An output's id: the persistent id Desktop Video gives a connector, or failing that the
// place the card is in, or failing that its name
QString idOf(DeckLinkAttributes *attributes, const QString &name)
{
    int64_t value = 0;
    if (attributes->GetInt(BMDDeckLinkPersistentID, &value) == S_OK)
        return QStringLiteral("p") + QString::number(qulonglong(value), 16);
    if (attributes->GetInt(BMDDeckLinkTopologicalID, &value) == S_OK)
        return QStringLiteral("t") + QString::number(qulonglong(value), 16);
    return name;
}

// A card's device as an output, or one with no id if it is not one (and why, in left):
// it sends no video, or it is a connector a linked pair has taken (Desktop Video says it
// is inactive), or the driver did not answer for it.
Output describe(IDeckLink *deckLink)
{
    Output made;
    const char *text = nullptr;
    if (deckLink->GetDisplayName(&text) == S_OK)
        made.name = taken(text);
    if (deckLink->GetModelName(&text) == S_OK)
        made.model = taken(text);
    DeckLinkAttributes *attributes = nullptr;
    if (deckLink->QueryInterface(iidAttributes, reinterpret_cast<void **>(&attributes)) != S_OK) {
        made.left = QStringLiteral("Desktop Video would not say what it can do");
        return made;
    }
    int64_t io = 0;
    int64_t duplex = 0;
    const bool sends = attributes->GetInt(BMDDeckLinkVideoIOSupport, &io) == S_OK && (io & bmdDeviceSupportsPlayback);
    const bool inactive = attributes->GetInt(BMDDeckLinkDuplex, &duplex) == S_OK && duplex == bmdDuplexInactive;
    attributes->GetFlag(BMDDeckLinkSupportsInternalKeying, &made.internal);
    attributes->GetFlag(BMDDeckLinkSupportsExternalKeying, &made.external);
    const QString id = idOf(attributes, made.name);
    attributes->Release();
    if (!sends) {
        made.left = QStringLiteral("it does not send video");
        return made;
    }
    if (inactive) {
        made.left = QStringLiteral("Desktop Video has it inactive (taken by a linked pair, perhaps)");
        return made;
    }
    DeckLinkOutput *output = nullptr;
    if (deckLink->QueryInterface(iidOutput, reinterpret_cast<void **>(&output)) != S_OK) {
        made.left = QStringLiteral("Desktop Video would not give its output");
        return made;
    }
    for (const Format &format : decklinkformats::formats()) {
        bool supported = false;
        if (output->DoesSupportVideoMode(bmdVideoConnectionUnspecified, format.mode, bmdFormat8BitBGRA, bmdNoVideoOutputConversion,
                                         bmdSupportedVideoModeDefault, nullptr, &supported) == S_OK && supported)
            made.formats << format.name;
    }
    output->Release();
    made.id = id;
    return made;
}

void look()
{
    Found &kept = found();
    kept.looked = true;
    kept.outputs.clear();
    kept.problem.clear();
    if (pretending()) {
        QStringList all;
        for (const Format &format : decklinkformats::formats())
            all << format.name;
        kept.available = true;
        kept.version = QStringLiteral("(pretended, for the tests)");
        kept.outputs = {{QStringLiteral("pretend-1"), QStringLiteral("DeckLink Duo (1)"), QStringLiteral("DeckLink Duo 2"), true, true, all},
                        {QStringLiteral("pretend-3"), QStringLiteral("DeckLink Duo (3)"), QStringLiteral("DeckLink Duo 2"), false, false,
                         all.mid(0, 7)}};
        return;
    }
    // (The first of these is what finds Blackmagic's library: see DeckLinkAPIDispatch.cpp.)
    int64_t version = 0;
    if (IDeckLinkAPIInformation *information = CreateDeckLinkAPIInformationInstance()) {
        if (information->GetInt(BMDDeckLinkAPIVersion, &version) == S_OK)
            kept.version = QStringLiteral("%1.%2.%3").arg((version >> 24) & 0xff).arg((version >> 16) & 0xff).arg((version >> 8) & 0xff);
        else
            version = 0;
        information->Release();
    }
    if (version && version < oldestVersion) {
        kept.available = false;
        kept.problem = QStringLiteral("Blackmagic's Desktop Video here is version %1, and this needs 14.3 or later: it comes with the "
                                      "card's drivers, from Blackmagic Design.").arg(kept.version);
        SessionLog::write("decklink", QStringLiteral("no DeckLink outputs: %1").arg(kept.problem));
        return;
    }
    IDeckLinkIterator *iterator = CreateDeckLinkIteratorInstance();
    if (!iterator) {
        kept.available = false;
        kept.problem = QStringLiteral("Blackmagic's Desktop Video is not on this computer, or is older than version 14.3: it comes with the "
                                      "card's drivers, from Blackmagic Design.");
        SessionLog::write("decklink", QStringLiteral("no DeckLink outputs: %1").arg(kept.problem));
        return;
    }
    kept.available = true;
    IDeckLink *deckLink = nullptr;
    QStringList said;
    QStringList left;
    while (iterator->Next(&deckLink) == S_OK) {
        const Output output = describe(deckLink);
        deckLink->Release();
        if (output.id.isEmpty()) {
            left << QStringLiteral("\"%1\" (%2)").arg(output.name, output.left);
            continue;
        }
        kept.outputs << output;
        said << QStringLiteral("\"%1\" (%2; %3 formats; %4)").arg(output.name, output.model).arg(output.formats.size())
                    .arg(output.internal && output.external ? QStringLiteral("keys internally and externally")
                         : output.external ? QStringLiteral("keys externally") : output.internal ? QStringLiteral("keys internally")
                                                                                   : QStringLiteral("does not key"));
    }
    iterator->Release();
    SessionLog::write("decklink", QStringLiteral("Desktop Video %1: %2%3").arg(kept.version,
                                  said.isEmpty() ? QStringLiteral("no outputs found") : said.join(QStringLiteral("; ")),
                                  left.isEmpty() ? QString() : QStringLiteral("; left out: ") + left.join(QStringLiteral("; "))));
}

const Found &looked()
{
    if (!found().looked)
        look();
    return found();
}

// What the card answers, in words
QString said(HRESULT result)
{
    if (result == E_ACCESSDENIED)
        return QStringLiteral("it is in use by another program");
    if (result == E_OUTOFMEMORY)
        return QStringLiteral("the card had no room for it");
    if (result == E_INVALIDARG)
        return QStringLiteral("the card was asked for something it cannot do");
    return QStringLiteral("the card said no (%1)").arg(result);
}

// A card, through Blackmagic's library
class RealCard : public Card
{
public:
    ~RealCard() override { close(); }

    QString open(const QString &id, const QString &name, const Format &format, bool keyed, bool external, int blend) override
    {
        IDeckLinkIterator *iterator = CreateDeckLinkIteratorInstance();
        if (!iterator)
            return found().problem.isEmpty() ? QStringLiteral("Blackmagic's Desktop Video is not on this computer") : found().problem;
        // By its id, or failing that its name (the ids can change when Desktop Video
        // Setup arranges the connectors otherwise)
        IDeckLink *byName = nullptr;
        IDeckLink *deckLink = nullptr;
        while (iterator->Next(&deckLink) == S_OK) {
            const Output output = describe(deckLink);
            if (!output.id.isEmpty() && output.id == id) {
                if (byName)
                    byName->Release();
                byName = nullptr;
                m_deckLink = deckLink;
                break;
            }
            if (!output.id.isEmpty() && output.name == name && !byName)
                byName = deckLink;
            else
                deckLink->Release();
        }
        iterator->Release();
        if (!m_deckLink)
            m_deckLink = byName;
        if (!m_deckLink)
            return QStringLiteral("there is no Blackmagic output \"%1\" on this computer now").arg(name);
        if (m_deckLink->QueryInterface(iidOutput, reinterpret_cast<void **>(&m_output)) != S_OK)
            return QStringLiteral("\"%1\" does not send video").arg(name);
        bool supported = false;
        if (m_output->DoesSupportVideoMode(bmdVideoConnectionUnspecified, format.mode, bmdFormat8BitBGRA, bmdNoVideoOutputConversion,
                                           keyed ? bmdSupportedVideoModeKeying : bmdSupportedVideoModeDefault, nullptr, &supported) != S_OK
            || !supported)
            return QStringLiteral("\"%1\" cannot send %2%3").arg(name, format.name, keyed ? QStringLiteral(" keyed") : QString());
        HRESULT result = m_output->EnableVideoOutput(format.mode, bmdVideoOutputFlagDefault);
        if (result != S_OK)
            return QStringLiteral("\"%1\" could not be started: %2").arg(name, said(result));
        m_enabled = true;
        // Keyed: the card makes the key from the frames' opacity. (A GUESS at the order the
        // SDK wants: the keyer after the output is started, as its guide shows it.)
        if (keyed) {
            if (m_deckLink->QueryInterface(IID_IDeckLinkKeyer, reinterpret_cast<void **>(&m_keyer)) != S_OK)
                return QStringLiteral("\"%1\" cannot key").arg(name);
            result = m_keyer->Enable(external);
            if (result != S_OK)
                return QStringLiteral("\"%1\" would not key %2ly: %3").arg(name, external ? QStringLiteral("external") : QStringLiteral("internal"),
                                                                            said(result));
            m_keyer->SetLevel(uint8_t(qBound(0, blend, 100) * 255 / 100));
        }
        int32_t row = 0;
        if (m_output->RowBytesForPixelFormat(bmdFormat8BitBGRA, format.width, &row) != S_OK)
            row = format.width * 4;
        m_rowBytes = row;
        for (int i = 0; i < 3; ++i) {
            IDeckLinkMutableVideoFrame *frame = nullptr;
            result = m_output->CreateVideoFrame(format.width, format.height, row, bmdFormat8BitBGRA, bmdFrameFlagDefault, &frame);
            if (result != S_OK)
                return QStringLiteral("\"%1\" had no frames to give: %2").arg(name, said(result));
            DeckLinkBuffer *buffer = nullptr;
            if (frame->QueryInterface(iidBuffer, reinterpret_cast<void **>(&buffer)) != S_OK) {
                frame->Release();
                return QStringLiteral("\"%1\" gave a frame that cannot be drawn into").arg(name);
            }
            m_frames.push_back(frame);
            m_buffers.push_back(buffer);
        }
        return {};
    }

    int frames() const override { return int(m_frames.size()); }
    int rowBytes() const override { return m_rowBytes; }

    uchar *beginWriting(int frame) override
    {
        void *bytes = nullptr;
        if (m_buffers.at(frame)->StartAccess(bmdBufferAccessWrite) != S_OK || m_buffers.at(frame)->GetBytes(&bytes) != S_OK)
            return nullptr;
        return static_cast<uchar *>(bytes);
    }

    void endWriting(int frame) override { m_buffers.at(frame)->EndAccess(bmdBufferAccessWrite); }

    const uchar *bytes(int frame) override
    {
        void *bytes = nullptr;
        m_buffers.at(frame)->StartAccess(bmdBufferAccessRead);
        m_buffers.at(frame)->GetBytes(&bytes);
        m_buffers.at(frame)->EndAccess(bmdBufferAccessRead);
        return static_cast<const uchar *>(bytes);
    }

    bool display(int frame) override { return m_output->DisplayVideoFrameSync(m_frames.at(frame)) == S_OK; }

    // The card's hardware clock, which its frames go out by (asked for in nanoseconds:
    // the SDK gives it in whatever units it is asked for)
    bool readClock(qint64 *inFrame, qint64 *period) override
    {
        BMDTimeValue hardware = 0;
        BMDTimeValue within = 0;
        BMDTimeValue ticks = 0;
        if (!m_output || !m_enabled || m_output->GetHardwareReferenceClock(1'000'000'000, &hardware, &within, &ticks) != S_OK || ticks <= 0)
            return false;
        *inFrame = within;
        *period = ticks;
        return true;
    }

    int reference() override
    {
        BMDReferenceStatus status = 0;
        if (!m_output || !m_enabled || m_output->GetReferenceStatus(&status) != S_OK || (status & bmdReferenceNotSupportedByHardware))
            return -1;
        return (status & bmdReferenceLocked) ? 1 : 0;
    }

    void close() override
    {
        if (m_keyer) {
            m_keyer->Disable();
            m_keyer->Release();
            m_keyer = nullptr;
        }
        if (m_output && m_enabled)
            m_output->DisableVideoOutput();
        m_enabled = false;
        for (DeckLinkBuffer *buffer : m_buffers)
            buffer->Release();
        m_buffers.clear();
        for (IDeckLinkMutableVideoFrame *frame : m_frames)
            frame->Release();
        m_frames.clear();
        if (m_output)
            m_output->Release();
        m_output = nullptr;
        if (m_deckLink)
            m_deckLink->Release();
        m_deckLink = nullptr;
    }

private:
    IDeckLink *m_deckLink = nullptr;
    DeckLinkOutput *m_output = nullptr;
    IDeckLinkKeyer *m_keyer = nullptr;
    bool m_enabled = false;
    int m_rowBytes = 0;
    std::vector<IDeckLinkMutableVideoFrame *> m_frames;
    std::vector<DeckLinkBuffer *> m_buffers;
};

// The tests' card: frames in memory, taken as soon as they are handed over. Its own
// frames go by a clock of its own, as a card's do: two percent slower than the format's,
// which no card's crystal is (theirs are a few parts in a hundred thousand from the
// computer's), so that a test of a few seconds sees plainly whether the screens keep to
// the card's frames or to the app's. The frames of the first of the two outputs begin
// at the passes' clock's nought and every frame after, and the second's three
// milliseconds after the first's, as two outputs with no common reference may begin
// theirs apart: so that a test sees whether the two outputs of one screen are handed
// their frames between the same two of both. It keeps which of its frames each frame
// handed to it came in, and how far into it.
class PretendCard : public Card
{
public:
    QString open(const QString &id, const QString &name, const Format &format, bool keyed, bool, int) override
    {
        const Output *output = nullptr;
        for (const Output &candidate : looked().outputs) {
            if (candidate.id == id || (!output && candidate.name == name))
                output = &candidate;
        }
        if (!output)
            return QStringLiteral("there is no Blackmagic output \"%1\" on this computer now").arg(name);
        if (!output->formats.contains(format.name) || (keyed && !output->internal && !output->external))
            return QStringLiteral("\"%1\" cannot send %2%3").arg(output->name, format.name, keyed ? QStringLiteral(" keyed") : QString());
        m_rowBytes = format.width * 4;
        for (auto &frame : m_frames)
            frame.assign(size_t(m_rowBytes) * size_t(format.height), 0);
        m_period = decklinkformats::period(format) + decklinkformats::period(format) / 50;
        m_origin = output->id == QLatin1String("pretend-3") ? 3'000'000 : 0;
        return {};
    }
    int frames() const override { return 3; }
    int rowBytes() const override { return m_rowBytes; }
    uchar *beginWriting(int frame) override { return m_frames[frame].data(); }
    void endWriting(int) override {}
    const uchar *bytes(int frame) override { return m_frames[frame].data(); }
    bool display(int) override
    {
        const qint64 now = passesClock();
        const qint64 since = now - m_origin;
        const QPointF at(double(since >= 0 ? since / m_period : -1 - (-since - 1) / m_period), double(inFrame(now)) / 1e6);
        std::lock_guard<std::mutex> lock(m_handing);
        m_handedAt << at;
        // (Kept for a test to read; not without end, if none does)
        if (m_handedAt.size() > 20000)
            m_handedAt.removeFirst();
        return true;
    }
    bool readClock(qint64 *inFrame, qint64 *period) override
    {
        *inFrame = this->inFrame(passesClock());
        *period = m_period;
        return true;
    }
    QList<QPointF> handedAt() override
    {
        std::lock_guard<std::mutex> lock(m_handing);
        return std::exchange(m_handedAt, {});
    }
    void close() override {}

private:
    qint64 inFrame(qint64 now) const { return ((now - m_origin) % m_period + m_period) % m_period; }

    int m_rowBytes = 0;
    std::vector<uchar> m_frames[3];
    qint64 m_period = 33'366'666;
    qint64 m_origin = 0;
    std::mutex m_handing;
    QList<QPointF> m_handedAt;
};

}

namespace decklink {

// Every screen going out through a card, drawn in the same passes (see decklink.h, and
// the beat in decklinkformats.h): one clock and one timer for them all. There is one of
// these, made the first time a screen goes out through a card.
class Passes : public QObject
{
public:
    static Passes &the()
    {
        if (!made())
            made() = new Passes(QCoreApplication::instance());
        return *made();
    }

    // The one there is, or null while no screen has gone out through a card
    static QPointer<Passes> &made()
    {
        static QPointer<Passes> passes;
        return passes;
    }

    qint64 now() const { return passesClock(); }

    void join(DeckLinkScreen *screen)
    {
        if (!m_screens.contains(screen))
            m_screens << screen;
        // (Its screen's outputs are found again, and said again in the log)
        m_groups.remove(screen->m_group);
        keptTo();
    }

    void leave(DeckLinkScreen *screen)
    {
        m_screens.removeAll(screen);
        m_groups.remove(screen->m_group);
        screen->setClock(QString(), false, -1);
        keptTo();
    }

    // The output chosen as the clock has changed, or a screen has been made one of the
    // outputs of another screen, or a card's frames have been read for the first time
    // since a screen started going out through it
    void clockChanged()
    {
        keptTo();
        schedule();
    }

    // A pass when the soonest of the screens waiting is due, unless one is coming sooner.
    // (Asked at every change of every screen, which is many a frame in a transition: it
    // only looks at the few screens there are.)
    void schedule()
    {
        const qint64 now = this->now();
        const qint64 due = decklinkformats::passDue(waitingNow(now, nullptr));
        if (due < 0)
            return;
        const int wait = int(qMax<qint64>(0, due - now) / 1'000'000);
        if (m_timer.isActive() && m_timer.remainingTime() <= wait)
            return;
        m_timer.start(wait);
    }

private:
    explicit Passes(QObject *parent)
        : QObject(parent)
    {
        m_timer.setSingleShot(true);
        m_timer.setTimerType(Qt::PreciseTimer);
        connect(&m_timer, &QTimer::timeout, this, &Passes::pass);
    }

    // The screen going out through the output chosen as the clock, if one is: by its id,
    // or failing that its name, as a screen finds its output
    DeckLinkScreen *clockScreen() const
    {
        const ClockChoice &choice = clockChoice();
        if (choice.id.isEmpty())
            return nullptr;
        DeckLinkScreen *byName = nullptr;
        for (DeckLinkScreen *screen : m_screens) {
            if (!screen->m_sending)
                continue;
            if (screen->m_output == choice.id)
                return screen;
            if (!byName && !choice.name.isEmpty() && screen->m_outputName == choice.name)
                byName = screen;
        }
        return byName;
    }

    // Whether a screen is drawn by the clock's card's frames: it is going out at the rate
    // that card is going out at (one of another rate keeps the app's beat)
    static bool keptToClock(const DeckLinkScreen *screen, const DeckLinkScreen *source)
    {
        return source && source->m_cardClock.period > 0 && screen->m_sending && screen->m_period == source->m_period;
    }

    // The outputs of the screen that `screen` is an output of, itself among them: those
    // going out at its rate. None for a screen of one output.
    QList<DeckLinkScreen *> groupOf(const DeckLinkScreen *screen) const
    {
        QList<DeckLinkScreen *> group;
        if (screen->m_group.isEmpty() || !screen->m_sending)
            return group;
        for (DeckLinkScreen *other : m_screens) {
            if (other->m_sending && other->m_group == screen->m_group && other->m_period == screen->m_period)
                group << other;
        }
        return group;
    }

    // What a screen is kept to: the output whose frames it is drawn by, if any, and how
    // long before each of them its pass begins; and, for one of the outputs of one
    // screen, kept to one of themselves (`shared`), how far apart those outputs' frames
    // begin
    struct Kept
    {
        DeckLinkScreen *source = nullptr;
        qint64 lead = 0;
        bool shared = false;
        qint64 apart = 0;
    };

    // One of the outputs of one screen: kept to the frames of one of themselves
    // (decklinkformats::together), once two or more are going out and the frames of each
    // have been read
    Kept keptWithItsOwn(const DeckLinkScreen *screen)
    {
        const QList<DeckLinkScreen *> group = groupOf(screen);
        if (group.size() < 2)
            return {};
        QList<decklinkformats::CardClock> clocks;
        for (const DeckLinkScreen *output : group)
            clocks << output->m_cardClock;
        Group &kept = m_groups[screen->m_group];
        const decklinkformats::Together found = decklinkformats::together(clocks, int(group.indexOf(kept.first.data())));
        if (found.first < 0)
            return {};
        kept.first = group[found.first];
        kept.apart = found.apart;
        return {kept.first, decklinkformats::leadTogether(m_passLength, kept.first->m_cardClock.period, found.apart), true, found.apart};
    }

    // The outputs of one screen come first: they are kept to the frames of one of
    // themselves, whatever the Clock Source is. Any other screen is kept to the Clock
    // Source, if one is chosen and going out at its rate. And by Automatic, a screen
    // going out at the rate of a screen of several outputs is drawn with those, by the
    // same frames and as long before them: so that every screen of one rate is still
    // drawn in one pass, as by the app's clock they all were. (Kept to the app's clock
    // beside outputs kept to a card's, it would be drawn in passes of its own, between
    // theirs, for as long as the two clocks happened to be half a frame apart.)
    Kept keptOf(const DeckLinkScreen *screen)
    {
        const Kept own = keptWithItsOwn(screen);
        if (own.source)
            return own;
        DeckLinkScreen *source = clockScreen();
        if (keptToClock(screen, source))
            return {source, decklinkformats::leadFor(m_passLength, source->m_cardClock.period), false, 0};
        if (clockChoice().id.isEmpty() && screen->m_sending) {
            for (const DeckLinkScreen *other : std::as_const(m_screens)) {
                if (other == screen || other->m_group.isEmpty() || other->m_period != screen->m_period)
                    continue;
                const Kept theirs = keptWithItsOwn(other);
                if (theirs.source)
                    return {theirs.source, theirs.lead, false, 0};
            }
        }
        return {};
    }

    // Each screen says which output's frames it is drawn by, if any (for the settings,
    // and the statistics on the screens)
    void keptTo()
    {
        for (DeckLinkScreen *screen : std::as_const(m_screens)) {
            const Kept kept = keptOf(screen);
            screen->setClock(kept.source ? kept.source->m_sentName : QString(), kept.shared, kept.shared ? kept.apart : -1);
        }
    }

    // The screens waiting to be drawn, and what each is waiting for: kept to a card's
    // frames if it is (keptOf). (The card's frames as last read, which is as each frame
    // is handed over to it: read again if that was a second ago, and until the new
    // reading comes, the old one, which is the card's frames still, near enough. Its
    // crystal and the computer's are a few parts in a hundred thousand apart.) And the
    // outputs of one screen are ready together or not at all (readyTogether).
    QList<decklinkformats::Waiting> waitingNow(qint64 now, QList<DeckLinkScreen *> *who)
    {
        const auto readAgain = [now](DeckLinkScreen *screen) {
            if (screen->m_cardClock.period <= 0 || now - screen->m_cardClock.at > 1'000'000'000)
                screen->readClockSoon();
        };
        if (DeckLinkScreen *source = clockScreen())
            readAgain(source);
        QList<decklinkformats::Waiting> waiting;
        QList<int> groups;
        QStringList groupNames;
        for (DeckLinkScreen *screen : std::as_const(m_screens)) {
            if (!screen->waiting())
                continue;
            decklinkformats::Waiting beat = screen->beat();
            const QList<DeckLinkScreen *> group = groupOf(screen);
            for (DeckLinkScreen *output : group)
                readAgain(output);
            const Kept kept = keptOf(screen);
            if (kept.source)
                beat = decklinkformats::onCard(beat, kept.source->m_cardClock, kept.lead, now);
            waiting << beat;
            if (group.size() >= 2) {
                if (!groupNames.contains(screen->m_group))
                    groupNames << screen->m_group;
                groups << int(groupNames.indexOf(screen->m_group));
            } else {
                groups << -1;
            }
            if (who)
                *who << screen;
        }
        decklinkformats::readyTogether(waiting, groups);
        return waiting;
    }

    // Each screen the pass takes is drawn, then each is read back into a frame of its
    // card, then all are handed over at once.
    void pass()
    {
        const qint64 now = this->now();
        QList<DeckLinkScreen *> screens;
        const QList<decklinkformats::Waiting> waiting = waitingNow(now, &screens);
        // Not yet: it waits for a card to give a frame back (or the clock woke it early)
        if (decklinkformats::passDue(waiting) - now > 1'000'000) {
            schedule();
            return;
        }
        QList<DeckLinkScreen *> taken;
        QList<decklinkformats::Waiting> beats;
        for (qsizetype i = 0; i < screens.size(); ++i) {
            if (decklinkformats::drawnInPass(waiting[i], now)) {
                taken << screens[i];
                beats << waiting[i];
            }
        }
        if (!taken.isEmpty()) {
            ++m_passes;
            QElapsedTimer took;
            took.start();
            QList<DeckLinkScreen *> drawn;
            for (DeckLinkScreen *screen : std::as_const(taken)) {
                if (screen->render())
                    drawn << screen;
            }
            QList<int> frames;
            for (DeckLinkScreen *screen : std::as_const(drawn))
                frames << screen->readBack();
            const qint64 spent = took.nsecsElapsed();
            // The outputs of one screen are not handed their frames as their cards' frames
            // begin: held until just after, all of them to the same moment (worked out
            // once, here: each working it out for itself, one might be held and not the
            // other). On the thread each is handed over on, so that nothing waits here.
            const qint64 ready = this->now();
            for (qsizetype i = 0; i < drawn.size(); ++i) {
                if (frames[i] < 0)
                    continue;
                const Kept kept = keptOf(drawn[i]);
                const qint64 held = kept.shared ? decklinkformats::heldFor(kept.source->m_cardClock, kept.apart, ready) : 0;
                drawn[i]->handOver(frames[i], m_passes, spent, held > 0 ? ready + held : 0);
            }
            for (qsizetype i = 0; i < taken.size(); ++i)
                taken[i]->m_next = decklinkformats::nextAfter(beats[i], now);
            // How long a pass takes, for beginning the next ones in time for the card's
            // frames: by the last thirty or so
            m_spent << spent;
            if (m_spent.size() > 32)
                m_spent.removeFirst();
            m_passLength = decklinkformats::passLength(m_spent);
            sayGroups(now);
        }
        // Any still waiting: one not due yet, or one that changed again as it was drawn
        schedule();
    }

    // Into the log, once for each screen of several outputs going out through a card (and
    // again, a minute or more later, if it has changed by two milliseconds: outputs of
    // two cards with no common reference drift; and when what the card says of its
    // reference signal has changed): which outputs they are, whose frames
    // they are drawn by, how far apart their frames begin, and what the card says of its
    // reference signal. It is what there is to go on when the parts of a picture are seen
    // out of step on a wall. And the settings are told the same.
    void sayGroups(qint64 now)
    {
        bool tell = false;
        for (auto group = m_groups.begin(); group != m_groups.end(); ++group) {
            Group &kept = group.value();
            if (!kept.first)
                continue;
            // (The settings, when it has moved by half a millisecond: not at every reading)
            if (kept.toldApart < 0 || qAbs(kept.apart - kept.toldApart) >= 500'000) {
                kept.toldApart = kept.apart;
                tell = true;
            }
            const QList<DeckLinkScreen *> outputs = groupOf(kept.first);
            if (outputs.size() < 2)
                continue;
            QStringList names;
            int locked = 0;
            int unlocked = 0;
            for (const DeckLinkScreen *output : outputs) {
                names << QStringLiteral("\"%1\"").arg(output->m_sentName);
                locked += output->m_reference == 1 ? 1 : 0;
                unlocked += output->m_reference == 0 ? 1 : 0;
            }
            // (Said again at once when what the card says of its reference has changed: a
            // card takes a moment to lock to one after an output is started, and one may
            // be plugged in or pulled out)
            const int references = locked * 100 + unlocked;
            if (kept.saidApart >= 0 && references == kept.saidReferences
                && (qAbs(kept.apart - kept.saidApart) < 2'000'000 || now - kept.saidAt < 60'000'000'000))
                continue;
            const QString reference = locked == outputs.size() ? QStringLiteral("; the card says each is locked to a reference signal")
                                    : unlocked == outputs.size() ? QStringLiteral("; the card says it has no reference signal to lock them to")
                                    : locked + unlocked > 0 ? QStringLiteral("; the card says %1 of them %2 locked to a reference signal").arg(locked)
                                                                  .arg(locked == 1 ? QStringLiteral("is") : QStringLiteral("are"))
                                                            : QString();
            SessionLog::write("decklink", QStringLiteral("the outputs of one screen, %1, are drawn together by the frames of \"%2\": by the card's "
                                                         "clocks their frames begin %3 ms apart, which is how far apart what they are handed "
                                                         "goes out%4")
                                              .arg(names.join(QStringLiteral(" and ")), kept.first->m_sentName)
                                              .arg(double(kept.apart) / 1e6, 0, 'f', 1).arg(reference));
            kept.saidApart = kept.apart;
            kept.saidAt = now;
            kept.saidReferences = references;
        }
        if (tell)
            keptTo();
    }

    // A screen of several outputs going out through a card (by the screen's id): the one
    // of its outputs the others are kept to, how far apart their frames begin, and what
    // of that the log has been told, and when
    struct Group
    {
        QPointer<DeckLinkScreen> first;
        qint64 apart = 0;
        qint64 saidApart = -1;
        qint64 saidAt = 0;
        int saidReferences = 0;
        // (And what the settings were last told)
        qint64 toldApart = -1;
    };

    QList<DeckLinkScreen *> m_screens;
    QHash<QString, Group> m_groups;
    QTimer m_timer;
    int m_passes = 0;
    // How long passes have taken lately, and so how long a pass is taken to take, for
    // beginning it in time before a card's frame while a card's frames are the clock
    QList<qint64> m_spent;
    qint64 m_passLength = 0;
};

}

using decklink::Passes;

namespace {

// The card's frames, read now, on the passes' clock; none if the card cannot say
decklinkformats::CardClock readCardClock(decklink::Card *card)
{
    // (The moment it was read at: halfway through the asking, which a card may take a
    // while to answer)
    decklinkformats::CardClock clock;
    const qint64 asked = decklink::passesClock();
    if (!card->readClock(&clock.inFrame, &clock.period))
        return {};
    clock.at = asked + (decklink::passesClock() - asked) / 2;
    return clock;
}

}

DeckLink::DeckLink(QObject *parent)
    : QObject(parent)
{
}

QString DeckLink::clockSource() const
{
    return decklink::clockChoice().id;
}

QString DeckLink::clockSourceName() const
{
    return decklink::clockChoice().name;
}

void DeckLink::setRemember(bool remember)
{
    if (remember == m_remember)
        return;
    m_remember = remember;
    emit rememberChanged();
    if (remember) {
        const QSettings settings;
        choose(settings.value("decklink/clockSource").toString(), settings.value("decklink/clockSourceName").toString());
    }
}

void DeckLink::setClockSource(const QString &id, const QString &name)
{
    if (m_remember) {
        QSettings settings;
        if (id.isEmpty()) {
            settings.remove("decklink/clockSource");
            settings.remove("decklink/clockSourceName");
        } else {
            settings.setValue("decklink/clockSource", id);
            settings.setValue("decklink/clockSourceName", name);
        }
    }
    choose(id, name);
}

void DeckLink::choose(const QString &id, const QString &name)
{
    decklink::ClockChoice &choice = decklink::clockChoice();
    if (id == choice.id && name == choice.name)
        return;
    choice = {id, id.isEmpty() ? QString() : name};
    SessionLog::write("decklink", id.isEmpty() ? QStringLiteral("the screens going out through a card are drawn by the app's own clock")
                                               : QStringLiteral("the screens going out through a card at the rate of \"%1\" are drawn by its frames, "
                                                                "while it is going out").arg(name));
    // (Only if there are passes: none are made for it, on a computer with no card)
    if (Passes::made())
        Passes::the().clockChanged();
    emit clockSourceChanged();
}

bool DeckLink::available() const
{
    return found().available;
}

QString DeckLink::version() const
{
    return found().version;
}

QString DeckLink::problem() const
{
    return found().problem;
}

bool DeckLink::looked() const
{
    return found().looked;
}

QVariantList DeckLink::outputs() const
{
    QVariantList list;
    for (const Output &output : found().outputs) {
        list << QVariantMap {{"id", output.id}, {"name", output.name}, {"model", output.model}, {"internal", output.internal},
                             {"external", output.external}, {"formats", output.formats}};
    }
    return list;
}

void DeckLink::refresh()
{
    look();
    emit changed();
}

DeckLinkScreen::DeckLinkScreen(QObject *parent)
    : QObject(parent)
{
}

DeckLinkScreen::~DeckLinkScreen()
{
    stop();
    // The scene goes first, while the window it is in is still there (see NdiScreen).
    delete m_scene.data();
    releaseDrawing();
}

double DeckLinkScreen::frameInterval() const
{
    const decklinkformats::Format *format = decklinkformats::formatNamed(m_format);
    return format ? decklinkformats::period(*format) / 1e6 : 1000.0 / 30;
}

void DeckLinkScreen::setOutput(const QString &output)
{
    if (m_output == output)
        return;
    m_output = output;
    emit settingsChanged();
    settleSoon();
}

void DeckLinkScreen::setFormat(const QString &format)
{
    if (m_format == format)
        return;
    m_format = format;
    if (const decklinkformats::Format *known = decklinkformats::formatNamed(format))
        m_size = QSize(known->width, known->height);
    fit();
    emit settingsChanged();
    settleSoon();
}

void DeckLinkScreen::setAlpha(const QString &alpha)
{
    if (m_alpha == alpha)
        return;
    m_alpha = alpha;
    emit settingsChanged();
    settleSoon();
}

void DeckLinkScreen::setKey(const QString &key)
{
    if (m_key == key)
        return;
    m_key = key;
    emit settingsChanged();
    settleSoon();
}

void DeckLinkScreen::setBlend(int blend)
{
    blend = qBound(0, blend, 100);
    if (m_blend == blend)
        return;
    m_blend = blend;
    emit settingsChanged();
    settleSoon();
}

void DeckLinkScreen::setActive(bool active)
{
    if (m_active == active)
        return;
    m_active = active;
    emit activeChanged();
    settleSoon();
}

void DeckLinkScreen::setScene(QQuickItem *scene)
{
    if (m_scene == scene)
        return;
    m_scene = scene;
    // In the window nobody sees from the start, sending or not, as an NDI screen's is
    if (m_scene && prepareDrawing()) {
        m_scene->setParentItem(m_window->contentItem());
        m_scene->setPosition({0, 0});
        m_scene->setSize(m_size);
    }
    emit sceneChanged();
    settleSoon();
}

void DeckLinkScreen::fail(const QString &why)
{
    if (m_problem == why)
        return;
    m_problem = why;
    if (!why.isEmpty())
        SessionLog::write("PROBLEM", QStringLiteral("A screen is not being sent through the Blackmagic output \"%1\": %2").arg(m_outputName, why));
    emit statusChanged();
}

// What it is sending as, in a few words: a change to any of it is a start again
static QString wanted(const DeckLinkScreen *screen)
{
    return QStringList {screen->output(), screen->format(), screen->alpha(), screen->key(), QString::number(screen->blend())}.join(u'|');
}

void DeckLinkScreen::componentComplete()
{
    m_complete = true;
    settle();
}

void DeckLinkScreen::settleSoon()
{
    if (m_settling)
        return;
    m_settling = true;
    QMetaObject::invokeMethod(this, [this] {
        m_settling = false;
        settle();
    }, Qt::QueuedConnection);
}

void DeckLinkScreen::settle()
{
    if (!m_complete)
        return;
    const bool want = m_active && m_scene && !m_output.isEmpty();
    if (m_sending && (!want || m_sendingAs != wanted(this)))
        stop();
    if (want && !m_sending)
        start();
    if (!want)
        fail(QString());
}

// The window nobody sees, and what draws it: NdiScreen's, again.
bool DeckLinkScreen::prepareDrawing()
{
    if (m_window)
        return true;
    if (QQuickWindow::sceneGraphBackend() == QLatin1String("software") || QGuiApplication::platformName() == QLatin1String("offscreen")) {
        fail(QStringLiteral("the app is drawing without the graphics card, and a screen cannot be drawn for a Blackmagic card that way."));
        return false;
    }
    m_control = new QQuickRenderControl(this);
    m_window = new QQuickWindow(m_control);
    m_window->setColor(Qt::black);
    m_context = new QOpenGLContext(this);
    m_context->setFormat(QSurfaceFormat::defaultFormat());
    if (QOpenGLContext *shared = QOpenGLContext::globalShareContext())
        m_context->setShareContext(shared);
    if (!m_context->create()) {
        fail(QStringLiteral("the graphics card would not give the app somewhere to draw it (no OpenGL context)."));
        releaseDrawing();
        return false;
    }
    m_window->setSurfaceType(QSurface::OpenGLSurface);
    m_window->setFormat(m_context->format());
    m_window->setGeometry(0, 0, m_size.width(), m_size.height());
    m_window->create();
    m_surface = m_window;
    if (!m_context->makeCurrent(m_surface)) {
        fail(QStringLiteral("the graphics card would not let the app draw out of sight."));
        releaseDrawing();
        return false;
    }
    m_window->setGraphicsDevice(QQuickGraphicsDevice::fromOpenGLContext(m_context));
    connect(m_control, &QQuickRenderControl::renderRequested, this, [this] {
        m_changed = true;
        schedule();
    });
    connect(m_control, &QQuickRenderControl::sceneChanged, this, [this] {
        m_changed = true;
        schedule();
    });
    return true;
}

void DeckLinkScreen::releaseDrawing()
{
    if (m_context && m_surface && m_context->isValid())
        m_context->makeCurrent(m_surface);
    if (m_window)
        m_window->setRenderTarget(QQuickRenderTarget());
    delete m_target;
    m_target = nullptr;
    if (m_scene && m_window && m_scene->parentItem() == m_window->contentItem())
        m_scene->setParentItem(nullptr);
    delete m_window;
    m_window = nullptr;
    delete m_control;
    m_control = nullptr;
    if (m_context)
        m_context->doneCurrent();
    m_surface = nullptr;
    delete m_context;
    m_context = nullptr;
    m_initialised = false;
}

void DeckLinkScreen::fit()
{
    if (m_window) {
        m_window->setGeometry(0, 0, m_size.width(), m_size.height());
        m_window->contentItem()->setSize(m_size);
    }
    if (m_scene)
        m_scene->setSize(m_size);
}

bool DeckLinkScreen::start()
{
    const decklinkformats::Format *format = decklinkformats::formatNamed(m_format);
    if (!format) {
        fail(QStringLiteral("\"%1\" is not a format the app sends").arg(m_format));
        return false;
    }
    if (!prepareDrawing())
        return false;
    if (QQuickWindow::graphicsApi() != QSGRendererInterface::OpenGL && QQuickWindow::graphicsApi() != QSGRendererInterface::Unknown) {
        fail(QStringLiteral("the app is drawing with something other than OpenGL, which is what a screen is drawn for a card with."));
        return false;
    }
    if (!m_context->makeCurrent(m_surface)) {
        fail(QStringLiteral("the graphics card would not let the app draw it."));
        return false;
    }
    if (!m_initialised) {
        if (!m_control->initialize()) {
            fail(QStringLiteral("the app's drawing could not be started for it."));
            return false;
        }
        m_initialised = true;
    }
    // Keyed, it is drawn on nothing, so that what is not drawn on is not there in the
    // key; otherwise on black, as any screen is.
    const bool keyed = m_alpha == QLatin1String("premultiplied") || m_alpha == QLatin1String("straight");
    m_window->setColor(keyed ? QColor(Qt::transparent) : QColor(Qt::black));
    // (The window lets go of the picture it drew into before that goes: see NdiScreen.)
    m_window->setRenderTarget(QQuickRenderTarget());
    delete m_target;
    m_target = new QOpenGLFramebufferObject(m_size, QOpenGLFramebufferObject::CombinedDepthStencil);
    if (!m_target->isValid()) {
        fail(QStringLiteral("the graphics card has no room for a picture of %1 x %2.").arg(m_size.width()).arg(m_size.height()));
        return false;
    }
    QQuickRenderTarget target = QQuickRenderTarget::fromOpenGLTexture(m_target->texture(), m_size);
    target.setMirrorVertically(true);
    m_window->setRenderTarget(target);
    fit();
    if (m_scene)
        m_scene->setParentItem(m_window->contentItem());

    // The card last, once there is something to send it
    looked();
    m_card = pretending() ? std::unique_ptr<decklink::Card>(new PretendCard) : std::unique_ptr<decklink::Card>(new RealCard);
    const QString error = m_card->open(m_output, m_outputName, *format, keyed, m_key != QLatin1String("internal"), m_blend);
    if (!error.isEmpty()) {
        m_card->close();
        m_card.reset();
        fail(error);
        return false;
    }

    m_free.clear();
    for (int i = 0; i < m_card->frames(); ++i)
        m_free << i;
    m_slotPass = QList<int>(m_card->frames(), -1);
    m_worker = new QObject;
    m_worker->moveToThread(&m_thread);
    m_thread.start();
    m_sending = true;
    ++m_run;
    m_sendingAs = wanted(this);
    m_sentName = m_outputName;
    m_sentSize = m_size;
    m_framesSent = 0;
    m_lastSlot = -1;
    m_changed = true;
    m_next = 0;
    m_period = decklinkformats::period(*format);
    m_drawings = 0;
    m_drawingTotal = 0;
    m_drawingLongest = 0;
    m_cardClock = {};
    m_clockAsked = false;
    m_reference = -1;
    m_problem.clear();
    SessionLog::write("decklink", QStringLiteral("a screen goes out through \"%1\" as %2%3").arg(m_outputName, m_format,
                                  keyed ? QStringLiteral(", keyed %1ly, %2, at %3%").arg(m_key, m_alpha).arg(m_blend) : QString()));
    emit statusChanged();
    emit framesSentChanged();
    Passes::the().join(this);
    // (The card's frames, from the start: for when it is the clock)
    readClockSoon();
    schedule();
    return true;
}

void DeckLinkScreen::stop()
{
    if (!m_sending)
        return;
    Passes::the().leave(this);
    // The thread that hands frames to the card finishes what it has first.
    m_thread.quit();
    m_thread.wait();
    delete m_worker;
    m_worker = nullptr;
    if (m_card)
        m_card->close();
    m_card.reset();
    m_free.clear();
    m_sending = false;
    m_lastSlot = -1;
    m_cardClock = {};
    // (With how long drawing took, the other screens going out through a card with it:
    // what an older computer can keep up with is in that.)
    SessionLog::write("decklink", QStringLiteral("the screen sent through \"%1\" has stopped, after %2 %3%4").arg(m_sentName).arg(m_framesSent)
                                  .arg(m_framesSent == 1 ? QStringLiteral("frame") : QStringLiteral("frames"))
                                  .arg(m_drawings > 0 ? QStringLiteral(", each drawn (with any other screens going out through a card) in "
                                                                         "%1 ms on average, %2 ms at most")
                                                                .arg(double(m_drawingTotal) / m_drawings / 1e6, 0, 'f', 1)
                                                                .arg(double(m_drawingLongest) / 1e6, 0, 'f', 1)
                                                        : QString()));
    emit statusChanged();
}

bool DeckLinkScreen::waiting() const
{
    // (Not while what is wanted has changed and the card is about to be started again
    // for it: the size may no longer be the card's.)
    return m_sending && m_changed && m_sendingAs == wanted(this);
}

decklinkformats::Waiting DeckLinkScreen::beat() const
{
    return {m_next, m_period, !m_free.isEmpty()};
}

bool DeckLinkScreen::render()
{
    if (!m_context->makeCurrent(m_surface)) {
        m_changed = false;
        fail(QStringLiteral("the graphics card would not let the app draw it."));
        return false;
    }
    m_control->polishItems();
    m_control->beginFrame();
    m_control->sync();
    m_control->render();
    m_control->endFrame();
    m_changed = false;
    // Sent to the graphics chip now, to be drawn while the others are
    m_context->functions()->glFlush();
    return true;
}

int DeckLinkScreen::readBack()
{
    const int slot = m_free.takeFirst();
    // Read back straight into the card's own frame: blue, green, red, opacity, the
    // order the card takes them in. Premultiplied is how the app draws, so only straight
    // has anything done to it.
    uchar *bytes = m_context->makeCurrent(m_surface) ? m_card->beginWriting(slot) : nullptr;
    if (!bytes) {
        m_free.prepend(slot);
        return -1;
    }
    QOpenGLFunctions *gl = m_context->functions();
    gl->glBindFramebuffer(GL_FRAMEBUFFER, m_target->handle());
    gl->glPixelStorei(GL_PACK_ALIGNMENT, 4);
    if (m_card->rowBytes() != m_sentSize.width() * 4)
        gl->glPixelStorei(GL_PACK_ROW_LENGTH, m_card->rowBytes() / 4);
    gl->glReadPixels(0, 0, m_sentSize.width(), m_sentSize.height(), GL_BGRA, GL_UNSIGNED_BYTE, bytes);
    gl->glPixelStorei(GL_PACK_ROW_LENGTH, 0);
    gl->glBindFramebuffer(GL_FRAMEBUFFER, 0);
    if (m_alpha == QLatin1String("straight")) {
        for (int row = 0; row < m_sentSize.height(); ++row)
            decklinkformats::unpremultiplied(bytes + qsizetype(row) * m_card->rowBytes(), m_sentSize.width());
    }
    m_card->endWriting(slot);
    return slot;
}

void DeckLinkScreen::handOver(int slot, int pass, qint64 took, qint64 notBefore)
{
    m_slotPass[slot] = pass;
    ++m_drawings;
    m_drawingTotal += took;
    m_drawingLongest = qMax(m_drawingLongest, took);
    if (m_trailing) {
        const uchar *row = m_card->bytes(slot) + qsizetype(m_sentSize.height() / 2) * m_card->rowBytes();
        const auto at = [row](int x) { return qRgba(row[x * 4 + 2], row[x * 4 + 1], row[x * 4], row[x * 4 + 3]); };
        m_trail << Handed {pass, at(m_sentSize.width() / 4), at(m_sentSize.width() * 3 / 4)};
        // (Kept for a test to read; not without end, if it stops asking)
        if (m_trail.size() > 20000)
            m_trail.removeFirst();
    }
    decklink::Card *card = m_card.get();
    QPointer<DeckLinkScreen> self(this);
    const int run = m_run;
    QMetaObject::invokeMethod(m_worker, [card, run, slot, self, notBefore] {
        // (Held until then, on the passes' clock: see Passes::pass)
        const qint64 wait = notBefore > 0 ? notBefore - passesClock() : 0;
        if (wait > 0)
            QThread::usleep(static_cast<unsigned long>(wait / 1000));
        const bool ok = card->display(slot);
        // The card's frames, read as each frame is handed over, here on the card's thread
        // (see Passes): what the passes keep to while this card is the clock
        const decklinkformats::CardClock clock = readCardClock(card);
        if (self)
            QMetaObject::invokeMethod(self.data(), [self, run, slot, ok, clock] {
                if (self)
                    self->shown(run, slot, ok, clock);
            }, Qt::QueuedConnection);
    }, Qt::QueuedConnection);
}

void DeckLinkScreen::readClockSoon()
{
    if (!m_sending || m_clockAsked)
        return;
    m_clockAsked = true;
    decklink::Card *card = m_card.get();
    QPointer<DeckLinkScreen> self(this);
    const int run = m_run;
    QMetaObject::invokeMethod(m_worker, [card, run, self] {
        const decklinkformats::CardClock clock = readCardClock(card);
        // (And what the card says of its reference signal, which is asked no oftener)
        const int reference = card->reference();
        if (self)
            QMetaObject::invokeMethod(self.data(), [self, run, clock, reference] {
                if (self)
                    self->clockRead(run, clock, reference);
            }, Qt::QueuedConnection);
    }, Qt::QueuedConnection);
}

void DeckLinkScreen::clockRead(int run, const decklinkformats::CardClock &clock, int reference)
{
    m_clockAsked = false;
    if (!m_sending || run != m_run)
        return;
    if (reference != m_reference) {
        m_reference = reference;
        emit clockChanged();
    }
    takeClock(clock);
    Passes::the().schedule();
}

void DeckLinkScreen::takeClock(const decklinkformats::CardClock &clock)
{
    if (clock.period <= 0)
        return;
    const bool first = m_cardClock.period <= 0;
    m_cardClock = clock;
    if (first)
        Passes::the().clockChanged();
}

void DeckLinkScreen::setClock(const QString &name, bool shared, qint64 apart)
{
    // (How far apart, to a tenth of a millisecond: each reading of it differs by a hair,
    // and the settings are not to be told so at every frame)
    const qint64 rounded = apart < 0 ? -1 : (apart + 50'000) / 100'000 * 100'000;
    if (name == m_clock && shared == m_clockShared && rounded == m_apart)
        return;
    m_clock = name;
    m_clockShared = shared;
    m_apart = rounded;
    emit clockChanged();
}

void DeckLinkScreen::setGroup(const QString &group)
{
    if (group == m_group)
        return;
    // (The passes keep what they know of a screen's outputs by the screen)
    const bool joined = m_sending;
    if (joined)
        Passes::the().leave(this);
    m_group = group;
    emit groupChanged();
    if (joined) {
        Passes::the().join(this);
        Passes::the().clockChanged();
    }
}

QList<QPointF> DeckLinkScreen::handedAt() const
{
    return m_card ? m_card->handedAt() : QList<QPointF>();
}

QList<DeckLinkScreen::Handed> DeckLinkScreen::trail()
{
    m_trailing = true;
    return std::exchange(m_trail, {});
}

void DeckLinkScreen::schedule()
{
    if (m_sending && m_changed)
        Passes::the().schedule();
}

void DeckLinkScreen::shown(int run, int slot, bool ok, const decklinkformats::CardClock &clock)
{
    if (!m_sending || run != m_run)
        return;
    takeClock(clock);
    if (m_lastSlot >= 0 && !m_free.contains(m_lastSlot))
        m_free << m_lastSlot;
    // (The frame shown last is kept out of the turns until the next is shown: it is what
    // picture() reads.)
    m_lastSlot = slot;
    if (ok) {
        ++m_framesSent;
        emit framesSentChanged();
        fail(QString());
    } else {
        fail(QStringLiteral("the card did not take a frame."));
    }
    // A change that waited for a frame to be free
    schedule();
}

int DeckLinkScreen::shownPass() const
{
    return m_lastSlot >= 0 && m_lastSlot < m_slotPass.size() ? m_slotPass[m_lastSlot] : -1;
}

QImage DeckLinkScreen::picture() const
{
    if (!m_card || m_lastSlot < 0)
        return QImage();
    // As the card was given it: the bytes taken as they are, opacity and all
    return QImage(m_card->bytes(m_lastSlot), m_sentSize.width(), m_sentSize.height(), m_card->rowBytes(), QImage::Format_ARGB32).copy();
}
