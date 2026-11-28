#include "capture.h"

#include "audiomixer.h"
#include "captureencoder.h"
#include "sessionlog.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QJSEngine>
#include <QProcess>
#include <QSettings>

namespace {

using capturesettings::Settings;

Capture *s_capture = nullptr;

// How long a try of a graphics card's encoder is given: it takes a tenth of a second or
// so when all is well
constexpr int kProbePatienceMs = 6000;
// How long after a picture was let go of the capture goes on saying so
constexpr double kCautionSeconds = 5;
// How late the sound is read, in seconds (see captureencoder.h): a player's sound is
// handed to the app's mixer as its picture is shown, waits there until there is enough
// of it not to run dry (some 50 ms of a video's), and then again in the capture's own
// mixer (the 40 ms that one keeps at least, and a stretch of the sound device's and of
// the encoder's). Measured, not worked out: tests/ui/t/capture.qml has the measuring.
constexpr double kSoundDelay = 0.03;

QString destinationName(int destination)
{
    return destination == capturesettings::Rtmp ? QStringLiteral("rtmp") : destination == capturesettings::Resi ? QStringLiteral("resi") : QStringLiteral("disk");
}

QString megabits(int bits)
{
    return QString::number(bits / 1'000'000.0, 'g', 3);
}

}

Capture::Capture(QObject *parent)
    : QObject(parent)
{
    s_capture = this;
    m_poll.setInterval(250);
    connect(&m_poll, &QTimer::timeout, this, &Capture::poll);
    // The app's channels are the capture's to send on: as many as there come to be
    connect(AudioMixer::instance(), &AudioMixer::channelsChanged, this, [this] {
        configureSound();
        emit soundChanged();
    });
}

Capture::~Capture()
{
    // A capture that is running is finished properly: its file completed, its
    // connection told that this is the end
    if (m_probe)
        m_probe->kill();
    if (m_engine) {
        m_engine->stop();
        m_engine->wait();
        const captureencoder::Status status = m_engine->status();
        SessionLog::write("capture", QStringLiteral("the capture was stopped as the app closed, after %1").arg(capturesettings::timeText(status.seconds)));
        m_engine.reset();
    }
    if (AudioMixer *mixer = AudioMixer::existing())
        mixer->setTap(nullptr);
    if (s_capture == this)
        s_capture = nullptr;
}

Capture *Capture::instance()
{
    if (!s_capture)
        new Capture(QCoreApplication::instance());
    return s_capture;
}

Capture *Capture::existing()
{
    return s_capture;
}

Capture *Capture::create(QQmlEngine *, QJSEngine *)
{
    Capture *capture = instance();
    // (It is the app's, not QML's: what draws a screen for it uses it too.)
    QJSEngine::setObjectOwnership(capture, QJSEngine::CppOwnership);
    return capture;
}

QVariantMap Capture::settings() const
{
    const capturesettings::Encoder &encoder = m_settings.encoder;
    return {
        {"screenId", m_settings.screenId},
        {"screenName", m_settings.screenName},
        {"destination", destinationName(m_settings.destination)},
        {"address", m_settings.address},
        {"key", m_settings.key},
        {"saveLocal", m_settings.saveLocal},
        {"folderKind", m_settings.folder.kind},
        {"folderPath", capturesettings::folderPath(m_settings.folder)},
        {"folderName", capturesettings::folderName(m_settings.folder)},
        {"container", QString::fromLatin1(capturesettings::containerName(m_settings.container))},
        {"codec", encoder.codec},
        {"codecName", capturesettings::codecName(encoder.codec)},
        {"codecMade", capturesettings::codecMade(encoder.codec)},
        {"codecApi", capturesettings::codecApiName(encoder.codec)},
        {"width", encoder.width},
        {"height", encoder.height},
        {"rate", encoder.rate},
        {"rateName", capturesettings::rateOf(encoder.rate).name},
        {"videoBitrate", encoder.videoBitrate},
        {"soundBitrate", encoder.soundBitrate},
        {"encoding", capturesettings::encodingName(encoder)},
    };
}

QVariantList Capture::presets() const
{
    QVariantList list;
    for (const capturefile::Preset &preset : m_presets)
        list.append(QVariantMap {{"id", preset.id}, {"name", preset.name}});
    return list;
}

QVariantList Capture::codecs() const
{
    QVariantList list;
    for (const int codec : capturesettings::codecsOffered())
        list.append(QVariantMap {{"codec", codec}, {"name", capturesettings::codecName(codec)}});
    return list;
}

QVariantList Capture::rates() const
{
    QVariantList list;
    for (const capturesettings::Rate &rate : capturesettings::rates())
        list.append(QVariantMap {{"rate", rate.number}, {"name", rate.name}});
    return list;
}

QVariant Capture::apiEncodings(const QString &destination) const
{
    if (destination == QLatin1String("disk"))
        return capturesettings::apiEncodings(capturesettings::Disk);
    if (destination == QLatin1String("rtmp"))
        return capturesettings::apiEncodings(capturesettings::Rtmp);
    if (destination == QLatin1String("resi"))
        return capturesettings::apiEncodings(capturesettings::Resi);
    return {};
}

int Capture::codecOfApiName(const QString &name) const
{
    return capturesettings::codecOfApiName(name);
}

QStringList Capture::encodings() const
{
    QStringList names;
    for (const capturesettings::Encoder &encoder : capturesettings::encodings())
        names.append(capturesettings::encodingName(encoder));
    const QString own = capturesettings::encodingName(m_settings.encoder);
    if (!names.contains(own))
        names.prepend(own);
    return names;
}

void Capture::setCardAtQuality(bool on)
{
    if (m_cardAtQuality == on)
        return;
    m_cardAtQuality = on;
    if (m_remember)
        QSettings().setValue(QStringLiteral("capture/cardAtQuality"), on);
    emit cardAtQualityChanged();
}

void Capture::setRemember(bool remember)
{
    if (m_remember == remember)
        return;
    m_remember = remember;
    if (m_remember) {
        const bool kept = QSettings().value(QStringLiteral("capture/cardAtQuality"), false).toBool();
        if (kept != m_cardAtQuality) {
            m_cardAtQuality = kept;
            emit cardAtQualityChanged();
        }
    }
    emit rememberChanged();
}

void Capture::setScreens(const QVariantList &screens)
{
    if (m_screens == screens)
        return;
    m_screens = screens;
    emit screensChanged();
    emit sourceChanged();
}

QVariantMap Capture::source() const
{
    QVariantMap first;
    for (const QVariant &entry : m_screens) {
        const QVariantMap screen = entry.toMap();
        const QVariantMap brief {{"id", screen.value("id")}, {"name", screen.value("name")}, {"kind", screen.value("kind")}};
        if (!m_settings.screenId.isEmpty() && screen.value("id").toString() == m_settings.screenId)
            return brief;
        if (first.isEmpty() || (first.value("kind").toString() != QLatin1String("audience") && screen.value("kind").toString() == QLatin1String("audience")))
            first = brief;
    }
    return first;
}

QVariantList Capture::soundRoutes() const
{
    QVariantList list;
    for (const QList<int> &channels : capturesettings::soundRoutesOf(m_settings, AudioMixer::instance()->channelCount())) {
        QVariantList to;
        for (const int channel : channels)
            to.append(channel);
        list.append(QVariant(to));
    }
    return list;
}

bool Capture::busy() const
{
    return m_state != QLatin1String("inactive") && !(m_state == QLatin1String("error") && !m_engine);
}

void Capture::reread()
{
    const capturefile::Document document = capturefile::read(m_workspace);
    m_settings = document.settings;
    m_presets = document.presets;
    m_activePreset = document.activePreset;
    if (m_settings.destination == capturesettings::Rtmp) {
        m_keptAddress = m_settings.address;
        m_keptKey = m_settings.key;
    }
    configureSound();
    emit settingsChanged();
    emit sourceChanged();
    emit soundChanged();
    emit drawingChanged();
}

QString Capture::open(const QString &workspace)
{
    // (A capture is of the workspace it was started in: another is not opened under it)
    if (busy())
        stop();
    m_workspace = workspace;
    m_keptAddress.clear();
    m_keptKey.clear();
    const capturefile::Document document = capturefile::read(workspace);
    reread();
    return document.error;
}

QString Capture::write(const Settings &settings)
{
    if (m_workspace.isEmpty())
        return QStringLiteral("No workspace is open");
    const QString error = capturefile::write(m_workspace, settings);
    if (error.isEmpty()) {
        // (What the last start could not start for was about how it was set then)
        if (!m_problem.isEmpty() && m_state == QLatin1String("inactive")) {
            m_problem.clear();
            emit statusChanged();
        }
        reread();
    }
    return error;
}

QString Capture::set(const QVariantMap &changes)
{
    if (busy())
        return QStringLiteral("A capture is running: stop it to change how it is set");
    Settings wanted = m_settings;
    if (changes.contains("screenId")) {
        wanted.screenId = changes.value("screenId").toString();
        wanted.screenName.clear();
        for (const QVariant &entry : std::as_const(m_screens)) {
            if (entry.toMap().value("id").toString() == wanted.screenId)
                wanted.screenName = entry.toMap().value("name").toString();
        }
    }
    if (changes.contains("destination")) {
        const QString destination = changes.value("destination").toString();
        if (destination != QLatin1String("disk") && destination != QLatin1String("rtmp"))
            return QStringLiteral("A capture goes to Disk or to RTMP");
        wanted.destination = destination == QLatin1String("rtmp") ? capturesettings::Rtmp : capturesettings::Disk;
        if (wanted.destination == capturesettings::Rtmp && m_settings.destination != capturesettings::Rtmp) {
            wanted.address = m_keptAddress;
            wanted.key = m_keptKey;
        } else if (wanted.destination == capturesettings::Disk) {
            wanted.address.clear();
            wanted.key.clear();
            wanted.saveLocal = false;
        }
    }
    if (changes.contains("address"))
        wanted.address = changes.value("address").toString().trimmed();
    if (changes.contains("key"))
        wanted.key = changes.value("key").toString().trimmed();
    if (changes.contains("saveLocal"))
        wanted.saveLocal = changes.value("saveLocal").toBool();
    if (changes.contains("folderKind")) {
        const QString kind = changes.value("folderKind").toString();
        if (kind != QLatin1String("desktop") && kind != QLatin1String("documents") && kind != QLatin1String("videos") && kind != QLatin1String("other"))
            return QStringLiteral("A capture is saved to the Desktop, Documents or Videos folder, or to another that is named");
        const QString path = QDir::cleanPath(changes.value("folderPath").toString());
        if (kind == QLatin1String("other") && (changes.value("folderPath").toString().isEmpty() || !QFileInfo(path).isDir()))
            return QStringLiteral("There is no such folder to save to");
        wanted.folder = {kind, kind == QLatin1String("other") ? path : QString()};
    }
    if (changes.contains("container")) {
        const QString container = changes.value("container").toString();
        if (container != QLatin1String("mp4") && container != QLatin1String("mov"))
            return QStringLiteral("A capture's file is an MP4 or a MOV");
        wanted.container = container == QLatin1String("mov") ? capturesettings::Mov : capturesettings::Mp4;
    }
    if (changes.contains("encoding") && !capturesettings::encodingOf(changes.value("encoding").toString(), &wanted.encoder))
        return QStringLiteral("An Encoding is a height, a rate and megabits a second, as in \"1080p30 (6 Mbps)\"");
    if (changes.contains("codec")) {
        const int codec = changes.value("codec").toInt();
        if (!capturesettings::codecMade(codec))
            return QStringLiteral("%1 is not something this app can make").arg(capturesettings::codecName(codec));
        wanted.encoder.codec = codec;
    }
    if (changes.contains("width") || changes.contains("height")) {
        const int width = changes.value("width", wanted.encoder.width).toInt();
        const int height = changes.value("height", wanted.encoder.height).toInt();
        const QSize size = capturesettings::sizeNear(width, height);
        wanted.encoder.width = size.width();
        wanted.encoder.height = size.height();
    }
    if (changes.contains("rate")) {
        const int rate = changes.value("rate").toInt();
        if (capturesettings::rateOf(rate).number != rate)
            return QStringLiteral("There is no such frame rate");
        wanted.encoder.rate = rate;
    }
    if (changes.contains("videoBitrate"))
        wanted.encoder.videoBitrate = qBound(100'000, changes.value("videoBitrate").toInt(), 100'000'000);
    if (changes.contains("soundBitrate"))
        wanted.encoder.soundBitrate = qBound(32'000, changes.value("soundBitrate").toInt(), 512'000);
    return write(wanted);
}

QString Capture::savePreset(const QString &name)
{
    if (m_workspace.isEmpty())
        return QStringLiteral("No workspace is open");
    const QString error = capturefile::savePreset(m_workspace, name);
    if (error.isEmpty())
        reread();
    return error;
}

QString Capture::choosePreset(const QString &id)
{
    if (busy())
        return QStringLiteral("A capture is running: stop it to change how it is set");
    const QString error = capturefile::choosePreset(m_workspace, id);
    if (error.isEmpty())
        reread();
    return error;
}

QString Capture::removePreset(const QString &id)
{
    const QString error = capturefile::removePreset(m_workspace, id);
    if (error.isEmpty())
        reread();
    return error;
}

QString Capture::toggleSoundRoute(int channel, int captureChannel)
{
    const int channels = AudioMixer::instance()->channelCount();
    Settings wanted = m_settings;
    wanted.soundRoutes = audiorouting::toggled(capturesettings::soundRoutesOf(m_settings, channels), channel, captureChannel, channels, capturesettings::kSoundChannels);
    wanted.soundCustom = true;
    return write(wanted);
}

QString Capture::autoSound()
{
    Settings wanted = m_settings;
    wanted.soundCustom = false;
    return write(wanted);
}

QString Capture::clearSound()
{
    Settings wanted = m_settings;
    wanted.soundCustom = true;
    wanted.soundRoutes = audiorouting::fitted({}, AudioMixer::instance()->channelCount(), capturesettings::kSoundChannels);
    return write(wanted);
}

QString Capture::setSoundRoutes(const QVariantList &byCaptureChannel)
{
    const int channels = AudioMixer::instance()->channelCount();
    audiorouting::Routes routes = audiorouting::fitted({}, channels, capturesettings::kSoundChannels);
    for (int captureChannel = 0; captureChannel < qMin(int(byCaptureChannel.size()), capturesettings::kSoundChannels); ++captureChannel) {
        for (const QVariant &entry : byCaptureChannel[captureChannel].toList()) {
            const int channel = entry.toInt();
            if (channel >= 0 && channel < channels && !routes[channel].contains(captureChannel))
                routes[channel].append(captureChannel);
        }
    }
    Settings wanted = m_settings;
    wanted.soundCustom = true;
    wanted.soundRoutes = routes;
    return write(wanted);
}

void Capture::configureSound()
{
    const int channels = AudioMixer::instance()->channelCount();
    audiomix::Config config;
    config.buses = qMax(1, channels);
    config.deviceChannels = capturesettings::kSoundChannels;
    config.deviceRoutes = capturesettings::soundRoutesOf(m_settings, channels);
    m_sound.setConfig(config);
}

void Capture::setState(const QString &state, const QString &text)
{
    if (m_state == state && m_statusText == text)
        return;
    m_state = state;
    m_statusText = text;
    emit statusChanged();
}

QString Capture::start()
{
    if (busy())
        return {};
    QString problem = capturesettings::problemOf(m_settings);
    if (problem.isEmpty() && source().isEmpty())
        problem = QStringLiteral("There is no screen to capture");
    if (problem.isEmpty() && capturesettings::files(m_settings)) {
        const QString folder = capturesettings::folderPath(m_settings.folder);
        if (folder.isEmpty() || !QDir().mkpath(folder) || !QFileInfo(folder).isWritable())
            problem = QStringLiteral("The folder the file is to be saved in cannot be written to: %1").arg(folder);
    }
    m_problem = problem;
    if (!problem.isEmpty()) {
        SessionLog::write("capture", QStringLiteral("a capture was not started: %1").arg(problem));
        setState(QStringLiteral("inactive"), QString());
        emit statusChanged();
        return problem;
    }
    m_time = capturesettings::timeText(0);
    m_clock = capturesettings::clockText(0);
    m_bitrate = 0;
    m_went.clear();
    m_frames = 0;
    m_dropped = 0;
    m_file.clear();
    m_madeBy.clear();
    m_saidRunning = false;
    m_saidLost = false;
    m_saidDropped = 0;
    m_candidates = capturesettings::candidates(m_settings, m_cardAtQuality);
    setState(QStringLiteral("starting"), QStringLiteral("Starting"));
    emit statusChanged();
    tryNext();
    return {};
}

captureencoder::Plan Capture::planFor(const capturesettings::Candidate &candidate) const
{
    const capturesettings::Rate rate = capturesettings::rateOf(m_settings.encoder.rate);
    captureencoder::Plan plan;
    plan.width = m_settings.encoder.width;
    plan.height = m_settings.encoder.height;
    plan.rateNumerator = rate.numerator;
    plan.rateDenominator = rate.denominator;
    plan.encoder = candidate.encoder;
    plan.hardware = candidate.hardware;
    plan.bitrate = candidate.byQuality ? 0 : m_settings.encoder.videoBitrate;
    plan.quality = candidate.quality;
    plan.soundBitrate = m_settings.encoder.soundBitrate;
    plan.soundDelay = kSoundDelay;
    plan.holdUpMs = m_testHoldUp;
    return plan;
}

// The next encoder there is to try: the processor's own is used as it is, and a graphics
// card's is tried in a process of its own first, unless it has been already
void Capture::tryNext()
{
    if (m_state != QLatin1String("starting"))
        return;
    if (m_candidates.isEmpty()) {
        finish(QStringLiteral("there is no encoder for it on this computer"));
        return;
    }
    const capturesettings::Candidate candidate = m_candidates.takeFirst();
    if (!candidate.hardware) {
        begin(candidate);
        return;
    }
    const QStringList arguments = captureencoder::probeArguments(planFor(candidate));
    const QString key = arguments.join(u' ');
    const auto known = m_probed.constFind(key);
    if (known != m_probed.constEnd()) {
        if (*known)
            begin(candidate);
        else
            tryNext();
        return;
    }
    auto *probe = new QProcess(this);
    m_probe = probe;
    probe->setProcessChannelMode(QProcess::MergedChannels);
    auto *patience = new QTimer(probe);
    patience->setSingleShot(true);
    connect(patience, &QTimer::timeout, probe, &QProcess::kill);
    const auto over = [this, probe, candidate, key](bool worked, const QString &said) {
        if (m_probe != probe)
            return;
        m_probe = nullptr;
        probe->deleteLater();
        m_probed.insert(key, worked);
        SessionLog::write("capture", QStringLiteral("tried %1: %2").arg(capturesettings::candidateName(candidate), said));
        if (worked)
            begin(candidate);
        else
            tryNext();
    };
    connect(probe, &QProcess::finished, this, [probe, over](int code, QProcess::ExitStatus how) {
        const QString said = QString::fromUtf8(probe->readAll()).trimmed().section(u'\n', -1);
        if (how != QProcess::NormalExit)
            over(false, QStringLiteral("the try-out was stopped by the graphics driver, or took too long"));
        else
            over(code == 0, said.isEmpty() ? QStringLiteral("it said nothing") : said);
    });
    connect(probe, &QProcess::errorOccurred, this, [probe, over](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            over(false, QStringLiteral("the try-out could not be run"));
    });
    probe->start(QCoreApplication::applicationFilePath(), arguments);
    patience->start(kProbePatienceMs);
}

void Capture::begin(const capturesettings::Candidate &candidate)
{
    if (m_state != QLatin1String("starting"))
        return;
    captureencoder::Plan plan = planFor(candidate);
    if (capturesettings::files(m_settings)) {
        const QString folder = capturesettings::folderPath(m_settings.folder);
        plan.file = QDir(folder).filePath(capturesettings::freeName(folder, capturesettings::fileName(QDateTime::currentDateTime(), m_settings.container)));
        plan.container = capturesettings::containerName(m_settings.container);
    }
    if (capturesettings::streams(m_settings))
        plan.url = capturesettings::streamUrl(m_settings.address, m_settings.key);
    m_file = plan.file;
    m_madeBy = capturesettings::candidateName(candidate);
    m_using = candidate;

    // The sound: the app's channels handed on to a feed of the capture's own mixer
    configureSound();
    m_sound.restart();
    m_tap = std::make_shared<audiomix::Feed>();
    m_tap->setGain(1);
    m_sound.add(m_tap);
    AudioMixer::instance()->setTap(m_tap);

    m_engine = std::make_unique<captureencoder::Engine>();
    m_engine->start(plan, &m_sound);
    m_drawing = true;
    emit drawingChanged();
    emit statusChanged();
    m_poll.start();
}

void Capture::poll()
{
    if (!m_engine) {
        m_poll.stop();
        return;
    }
    const captureencoder::Status status = m_engine->status();
    m_frames = int(status.frames);
    m_dropped = int(status.dropped);
    const QString time = capturesettings::timeText(status.seconds);
    const bool ticked = time != m_time;
    m_time = time;
    m_clock = capturesettings::clockText(status.seconds);
    // The bits a second, over the last three seconds or so
    m_went.append({status.seconds, status.streaming ? status.sent : status.written});
    while (m_went.size() > 2 && status.seconds - m_went.first().first > 3)
        m_went.removeFirst();
    const double over = m_went.last().first - m_went.first().first;
    m_bitrate = over > 0.5 ? double(m_went.last().second - m_went.first().second) * 8 / over : 0;
    const QString server = capturesettings::serverOf(m_settings.address);

    if (status.state == captureencoder::Status::Failed) {
        // A graphics card's encoder that worked when it was tried and will not start in
        // the app all the same: the next there is to try is tried, as if the try had
        // found it out
        if (!m_saidRunning && m_using.hardware && !m_candidates.isEmpty() && m_state == QLatin1String("starting")) {
            SessionLog::write("capture", QStringLiteral("%1 would not start in the app (%2): the next encoder is tried").arg(m_madeBy, status.problem));
            m_probed.insert(captureencoder::probeArguments(planFor(m_using)).join(u' '), false);
            letGo();
            emit drawingChanged();
            tryNext();
            return;
        }
        finish(status.problem);
        return;
    }
    if (status.state == captureencoder::Status::Finished || m_engine->finished()) {
        finish(QString());
        return;
    }
    if (m_state == QLatin1String("stopping") || status.state != captureencoder::Status::Running) {
        if (ticked)
            emit statusChanged();
        return;
    }
    if (!m_saidRunning) {
        m_saidRunning = true;
        const capturesettings::Encoder &encoder = m_settings.encoder;
        QStringList to;
        if (status.streaming)
            to << QStringLiteral("to %1").arg(server);
        if (!m_file.isEmpty())
            to << QStringLiteral("to the file %1").arg(m_file);
        SessionLog::write("capture", QStringLiteral("capturing the screen \"%1\" %2: %3 x %4 at %5 frames a second, %6, made by %7")
                                         .arg(source().value("name").toString(), to.join(QStringLiteral(" and "))).arg(encoder.width).arg(encoder.height)
                                         .arg(capturesettings::rateOf(encoder.rate).name,
                                              m_using.byQuality ? QStringLiteral("as many bits as a quality of %1 takes").arg(m_using.quality)
                                                                : megabits(encoder.videoBitrate) + QStringLiteral(" Mbps"),
                                              m_madeBy));
    }
    // What the log is told of once each time it happens
    const bool lost = status.streaming && !status.connected;
    if (lost != m_saidLost && (lost ? !status.streamProblem.isEmpty() : true)) {
        m_saidLost = lost;
        SessionLog::write(lost ? "PROBLEM" : "capture",
                          lost ? QStringLiteral("The capture is not reaching %1 (%2): it goes on trying").arg(server, status.streamProblem)
                               : QStringLiteral("the capture is connected to %1").arg(server));
    }
    if (status.dropped > m_saidDropped && status.sinceDropped > 1) {
        SessionLog::write("capture", QStringLiteral("the capture has let go of %1 pictures it could not keep up with (%2 so far)")
                                         .arg(status.dropped - m_saidDropped).arg(status.dropped));
        m_saidDropped = status.dropped;
    }

    QString state = QStringLiteral("active");
    QString text;
    if (lost) {
        state = QStringLiteral("error");
        text = status.streamProblem.isEmpty() ? QStringLiteral("Connecting to %1").arg(server)
                                              : QStringLiteral("Not reaching %1 (%2): trying again").arg(server, status.streamProblem);
        // (A connection being made for the first time is not yet one that is lost)
        if (status.streamProblem.isEmpty())
            state = QStringLiteral("starting");
    } else if (status.sinceDropped >= 0 && status.sinceDropped < kCautionSeconds) {
        state = QStringLiteral("caution");
        text = QStringLiteral("Dropping frames (%1 so far)").arg(status.dropped);
    } else if (!status.fileProblem.isEmpty()) {
        state = QStringLiteral("caution");
        text = QStringLiteral("The copy is not being saved: %1").arg(status.fileProblem);
    } else {
        text = status.streaming ? QStringLiteral("Streaming to %1").arg(server) : QStringLiteral("Recording");
    }
    if (m_state != state || m_statusText != text) {
        m_state = state;
        m_statusText = text;
        emit statusChanged();
    } else if (ticked) {
        emit statusChanged();
    }
}

// The capture over: stopped as it was asked to be, or (with a problem) because it could
// not start or go on
void Capture::finish(const QString &problem)
{
    if (m_probe) {
        m_probe->kill();
        m_probe = nullptr;
    }
    if (m_engine) {
        m_engine->stop();
        m_engine->wait();
        const captureencoder::Status status = m_engine->status();
        m_frames = int(status.frames);
        m_dropped = int(status.dropped);
        m_time = capturesettings::timeText(status.seconds);
        m_clock = capturesettings::clockText(status.seconds);
        SessionLog::write("capture", QStringLiteral("the capture is over after %1: %2 pictures, %3 let go of%4%5")
                                         .arg(m_time).arg(status.frames).arg(status.dropped)
                                         .arg(status.streaming ? QStringLiteral(", %1 MB sent").arg(status.sent / 1'000'000.0, 0, 'f', 1) : QString(),
                                              m_file.isEmpty() ? QString() : QStringLiteral(", a file of %1 MB").arg(status.written / 1'000'000.0, 0, 'f', 1)));
    }
    const bool was = m_drawing;
    letGo();
    m_problem = problem;
    if (!problem.isEmpty())
        SessionLog::write("PROBLEM", QStringLiteral("The capture stopped: %1").arg(problem));
    // (How long it ran is in the log; with none running, the time is none)
    if (problem.isEmpty()) {
        m_time = capturesettings::timeText(0);
        m_clock = capturesettings::clockText(0);
        m_bitrate = 0;
    }
    m_state = problem.isEmpty() ? QStringLiteral("inactive") : QStringLiteral("error");
    m_statusText = problem.isEmpty() ? QString() : QStringLiteral("Stopped: %1").arg(problem);
    if (was)
        emit drawingChanged();
    emit statusChanged();
}

// The encoder, the sound handed on to it and the screen drawn for it, done with
void Capture::letGo()
{
    m_poll.stop();
    if (m_engine) {
        m_engine->stop();
        m_engine->wait();
        m_engine.reset();
    }
    AudioMixer::instance()->setTap(nullptr);
    if (m_tap) {
        m_tap->leave();
        m_tap.reset();
    }
    m_drawing = false;
}

void Capture::stop()
{
    if (m_state == QLatin1String("inactive"))
        return;
    // An error that had stopped it is put away; one that is starting is given up
    if (!m_engine) {
        m_candidates.clear();
        finish(QString());
        return;
    }
    if (m_state == QLatin1String("stopping"))
        return;
    m_engine->stop();
    // The screen is drawn no more; what has been handed over is finished on the
    // encoder's own threads, and poll() sees when it is done
    m_drawing = false;
    emit drawingChanged();
    setState(QStringLiteral("stopping"), QStringLiteral("Finishing"));
}

void Capture::screenFailed(const QString &why)
{
    if (!m_engine)
        return;
    finish(QStringLiteral("the screen could not be drawn for it: %1").arg(why));
}
