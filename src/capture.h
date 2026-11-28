#pragma once

#include "audiomix.h"
#include "capturefile.h"
#include "capturesettings.h"

#include <QHash>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

#include <memory>

class QJSEngine;
class QProcess;
class QQmlEngine;

namespace captureencoder {
class Engine;
struct Plan;
}

// ProPresenter's Capture: one of the screens recorded as a video file, sent to a
// streaming service's server, or both.
//
// How a screen gets there. While a capture runs, the screen that is its source is drawn
// once more, out of sight, at the capture's own size and rate (CaptureScreen, which is
// to a capture what NdiScreen is to NDI): whatever the screen is otherwise sent out
// through, and whether or not it is on a display at all. Each picture is read back from
// the graphics card and handed to the encoder (captureencoder.h), which compresses it
// with the app's sound and writes the file and holds the connection, on threads of its
// own. With no capture running none of this is there: no screen is drawn, no thread
// runs, and the mixer hands its sound to nobody.
//
// The sound is the app's own channels, as they are after their Mute and Solo, sent to
// the capture's left and right by a routing of the capture's own (ProPresenter's Audio
// row: Auto is the first channel to the left and the second to the right). The app's
// mixer hands its channels on as it mixes them for the sound device (AudioMixer::setTap)
// and a second small mixer here, which the encoder asks, sends them where the routing
// says. So a capture has sound only while the app is playing some through a sound
// device: with none open it has silence. A video input's sound is not the app's mixer's
// (see AudioMixer), and so is not in a capture.
//
// Which encoder. The graphics card's is tried first (through VA-API), then, for a file
// only, the graphics card's run at a quality, and last the processor's own, which is
// there on any computer and costs a good part of a processor (capturesettings::candidates).
// A graphics card's encoder is never opened in the app before it has been tried in a
// process of its own, the app started again with `--capture-probe`: a driver that
// cannot encode may stop the program that asks it to (captureencoder::probe has what was
// seen). What a try found is kept until the app is closed.
//
// What the indicator says, as ProPresenter's does: green while it runs as it should
// ("active"), yellow while pictures are being let go of because the encoder or the
// network cannot keep up ("caution": any in the last five seconds), and red when the
// connection to the server is lost or could not be made, which goes on being tried, or
// when the capture has stopped for a reason of its own ("error").
//
// The settings are the workspace's, in ProPresenter's file (capturefile.h). They cannot
// be changed while a capture runs, but for where the sound goes.
//
// There is one of these, which QML reaches by its name.
class Capture : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    // How a capture is set, for the window: { screenId, screenName, destination ("disk",
    // "rtmp" or "resi"), address, key, saveLocal, folderKind, folderPath (where on this
    // computer), folderName, container ("mp4" or "mov"), codec, codecName, codecMade,
    // codecApi (the codec as ProPresenter's API names it),
    // width, height, rate, rateName, videoBitrate, soundBitrate, encoding (its name as a
    // stream's Encoding) }
    Q_PROPERTY(QVariantMap settings READ settings NOTIFY settingsChanged)
    // The presets, { id, name } each, and the id of the one that is active, if one is
    Q_PROPERTY(QVariantList presets READ presets NOTIFY settingsChanged)
    Q_PROPERTY(QString activePreset READ activePreset NOTIFY settingsChanged)
    // What can be chosen: the codecs this app makes, { codec, name } each; the frame
    // rates, { rate, name }; and a stream's Encodings by name, with the one the file
    // holds if it is none of the app's own
    Q_PROPERTY(QVariantList codecs READ codecs CONSTANT)
    Q_PROPERTY(QVariantList rates READ rates CONSTANT)
    Q_PROPERTY(QStringList encodings READ encodings NOTIFY settingsChanged)
    // The workspace's screens (Screens.screens: the window gives them), and the one that
    // is the source: the one the settings name, or the first audience screen if they
    // name none this workspace has; { id, name, kind }, or empty if there is no screen
    Q_PROPERTY(QVariantList screens READ screens WRITE setScreens NOTIFY screensChanged)
    Q_PROPERTY(QVariantMap source READ source NOTIFY sourceChanged)
    // Where each of the app's channels goes among the capture's two, and whether that is
    // the capture's own routing or Auto
    Q_PROPERTY(QVariantList soundRoutes READ soundRoutes NOTIFY soundChanged)
    Q_PROPERTY(bool soundRoutesOwn READ soundRoutesOwn NOTIFY soundChanged)

    // How it is going: "inactive", "starting", "active", "caution", "error" or
    // "stopping" (see above); whether a capture is under way at all (anything but
    // inactive, and an error that has stopped it); how long it has run, as it is shown;
    // what is to be said about it; what the last one could not start or go on for; the
    // file it is writing or last wrote; and which encoder is making it
    Q_PROPERTY(QString state READ state NOTIFY statusChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY statusChanged)
    Q_PROPERTY(QString time READ time NOTIFY statusChanged)
    // The same as the indicator shows it ("0:36"); how many bits a second are going out
    // (to the server, or with none into the file), measured over the last few seconds;
    // and what share of its pictures have been let go of, from 0 to 1
    Q_PROPERTY(QString clock READ clock NOTIFY statusChanged)
    Q_PROPERTY(double bitrate READ bitrate NOTIFY statusChanged)
    Q_PROPERTY(double dropShare READ dropShare NOTIFY statusChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)
    Q_PROPERTY(QString problem READ problem NOTIFY statusChanged)
    Q_PROPERTY(QString file READ file NOTIFY statusChanged)
    Q_PROPERTY(QString madeBy READ madeBy NOTIFY statusChanged)
    // For tests: how many pictures have been compressed and how many let go of; and how
    // long the next capture's encoder is to be held up at each picture, in thousandths of
    // a second, to be one that cannot keep up
    Q_PROPERTY(int frames READ frames NOTIFY statusChanged)
    Q_PROPERTY(int dropped READ dropped NOTIFY statusChanged)
    Q_PROPERTY(int testHoldUp MEMBER m_testHoldUp)

    // This computer's own, kept in the app's settings: whether a stream may be made by
    // the graphics card's encoder run at a quality, where that encoder cannot hold to a
    // number of bits a second (see capturesettings::candidates); and whether that is
    // read from and kept in the settings (not for the self-test)
    Q_PROPERTY(bool cardAtQuality READ cardAtQuality WRITE setCardAtQuality NOTIFY cardAtQualityChanged)
    Q_PROPERTY(bool remember READ remember WRITE setRemember NOTIFY rememberChanged)

    // What is to be drawn while a capture runs (for CaptureScreen): whether one is, and
    // its size and frames a second
    Q_PROPERTY(bool drawing READ drawing NOTIFY drawingChanged)
    Q_PROPERTY(int width READ width NOTIFY drawingChanged)
    Q_PROPERTY(int height READ height NOTIFY drawingChanged)
    Q_PROPERTY(int rateNumerator READ rateNumerator NOTIFY drawingChanged)
    Q_PROPERTY(int rateDenominator READ rateDenominator NOTIFY drawingChanged)

public:
    explicit Capture(QObject *parent = nullptr);
    ~Capture() override;
    static Capture *instance();
    static Capture *existing();
    static Capture *create(QQmlEngine *, QJSEngine *);

    QVariantMap settings() const;
    QVariantList presets() const;
    QString activePreset() const { return m_activePreset; }
    QVariantList codecs() const;
    QVariantList rates() const;
    QStringList encodings() const;
    QVariantList screens() const { return m_screens; }
    void setScreens(const QVariantList &screens);
    QVariantMap source() const;
    QVariantList soundRoutes() const;
    bool soundRoutesOwn() const { return m_settings.soundCustom; }
    QString state() const { return m_state; }
    bool busy() const;
    QString time() const { return m_time; }
    QString clock() const { return m_clock; }
    double bitrate() const { return m_bitrate; }
    double dropShare() const { return m_frames + m_dropped > 0 ? double(m_dropped) / (m_frames + m_dropped) : 0; }
    QString statusText() const { return m_statusText; }
    QString problem() const { return m_problem; }
    QString file() const { return m_file; }
    QString madeBy() const { return m_madeBy; }
    int frames() const { return m_frames; }
    int dropped() const { return m_dropped; }
    bool cardAtQuality() const { return m_cardAtQuality; }
    void setCardAtQuality(bool on);
    bool remember() const { return m_remember; }
    void setRemember(bool remember);
    bool drawing() const { return m_drawing; }
    int width() const { return m_settings.encoder.width; }
    int height() const { return m_settings.encoder.height; }
    int rateNumerator() const { return capturesettings::rateOf(m_settings.encoder.rate).numerator; }
    int rateDenominator() const { return capturesettings::rateOf(m_settings.encoder.rate).denominator; }

    // Reads a workspace's settings. Answers with what went wrong, or nothing.
    Q_INVOKABLE QString open(const QString &workspace);
    // Changes to the settings, written to the workspace's file: any of the keys of
    // `settings` that are not names of things (and `encoding`, a stream's Encoding by
    // name, which sets the size, the rate and the bits a second together). Each of these
    // answers with what went wrong, or nothing.
    Q_INVOKABLE QString set(const QVariantMap &changes);
    Q_INVOKABLE QString savePreset(const QString &name);
    Q_INVOKABLE QString choosePreset(const QString &id);
    Q_INVOKABLE QString removePreset(const QString &id);
    // Where the sound goes: one cell of the matrix clicked; Auto; and none anywhere
    Q_INVOKABLE QString toggleSoundRoute(int channel, int captureChannel);
    Q_INVOKABLE QString autoSound();
    Q_INVOKABLE QString clearSound();
    // The whole routing at once, as the API has it: for each of the capture's channels,
    // the app's channels that are sent to it
    Q_INVOKABLE QString setSoundRoutes(const QVariantList &byCaptureChannel);

    // For the API, which names codecs in a way of its own (capturesettings::codecApiName):
    // the ones it lists for a kind of destination ("disk", "rtmp" or "resi"; nothing at
    // all for a word that is none of them), and ProPresenter's number for one of those
    // names, -1 for a name that is none
    Q_INVOKABLE QVariant apiEncodings(const QString &destination) const;
    Q_INVOKABLE int codecOfApiName(const QString &name) const;

    // Starts a capture as it is set. Answers with why it cannot be started, or nothing:
    // what goes wrong after that is in `state` and `problem`.
    Q_INVOKABLE QString start();
    Q_INVOKABLE void stop();

    // For CaptureScreen: the encoder to hand pictures to while one is running, and word
    // that the screen cannot be drawn, which ends the capture
    captureencoder::Engine *engine() const { return m_engine.get(); }
    void screenFailed(const QString &why);

signals:
    void settingsChanged();
    void screensChanged();
    void sourceChanged();
    void soundChanged();
    void statusChanged();
    void drawingChanged();
    void cardAtQualityChanged();
    void rememberChanged();

private:
    void reread();
    QString write(const capturesettings::Settings &settings);
    void tryNext();
    void begin(const capturesettings::Candidate &candidate);
    captureencoder::Plan planFor(const capturesettings::Candidate &candidate) const;
    void poll();
    void finish(const QString &problem);
    void letGo();
    void configureSound();
    void setState(const QString &state, const QString &text);

    QString m_workspace;
    capturesettings::Settings m_settings;
    QList<capturefile::Preset> m_presets;
    QString m_activePreset;
    QVariantList m_screens;
    // A server's address and key, kept while the app runs for a Destination that is
    // changed to a file and back (the file has only one or the other)
    QString m_keptAddress;
    QString m_keptKey;

    QString m_state = QStringLiteral("inactive");
    QString m_time = QStringLiteral("0:00:00");
    QString m_clock = QStringLiteral("0:00");
    double m_bitrate = 0;
    // How many bytes had gone out at each of the last few looks, and when (seconds into
    // the capture), for the bits a second
    QList<QPair<double, qint64>> m_went;
    QString m_statusText;
    QString m_problem;
    QString m_file;
    QString m_madeBy;
    int m_frames = 0;
    int m_dropped = 0;
    bool m_drawing = false;
    int m_testHoldUp = 0;
    bool m_cardAtQuality = false;
    bool m_remember = false;
    bool m_saidRunning = false;
    bool m_saidLost = false;
    qint64 m_saidDropped = 0;

    // The encoders still to be tried for the capture that is starting, the one being
    // tried in a process of its own, and what earlier tries found (by what they were
    // run with)
    QList<capturesettings::Candidate> m_candidates;
    capturesettings::Candidate m_using;
    QPointer<QProcess> m_probe;
    QHash<QString, bool> m_probed;

    std::unique_ptr<captureencoder::Engine> m_engine;
    // The capture's own mixer: the app's channels to its left and right
    audiomix::Mixer m_sound {48000};
    std::shared_ptr<audiomix::Feed> m_tap;
    QTimer m_poll;
};
