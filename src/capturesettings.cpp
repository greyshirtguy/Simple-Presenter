#include "capturesettings.h"

#include <QDir>
#include <QFileInfo>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QUrl>

#include <cmath>
#include <utility>

namespace capturesettings {

namespace {

// The graphics card's encoder run at a quality: a quantiser that keeps lettering clean
// (less is better, and bigger)
constexpr int kQualityH264 = 23;
constexpr int kQualityH265 = 25;

}

QString codecName(int codec)
{
    switch (codec) {
    case Automatic:
        return QStringLiteral("Automatic");
    case H264:
        return QStringLiteral("H.264");
    case H265:
        return QStringLiteral("H.265");
    case ProRes422Proxy:
        return QStringLiteral("ProRes 422 Proxy");
    case ProRes422LT:
        return QStringLiteral("ProRes 422 LT");
    case ProRes422:
        return QStringLiteral("ProRes 422");
    case ProRes422HQ:
        return QStringLiteral("ProRes 422 HQ");
    case ProRes4444:
        return QStringLiteral("ProRes 4444");
    case ProRes4444XQ:
        return QStringLiteral("ProRes 4444 XQ");
    case Hap:
        return QStringLiteral("HAP");
    case HapAlpha:
        return QStringLiteral("HAP Alpha");
    case HapQ:
        return QStringLiteral("HAP Q");
    case HapQAlpha:
        return QStringLiteral("HAP Q Alpha");
    case Notch:
        return QStringLiteral("Notch");
    case H264Software:
        return QStringLiteral("H.264 (Software)");
    case H265Software:
        return QStringLiteral("H.265 (Software)");
    }
    return QStringLiteral("Codec %1").arg(codec);
}

bool codecMade(int codec)
{
    return codec == Automatic || codec == H264 || codec == H265 || codec == H264Software || codec == H265Software;
}

QList<int> codecsOffered()
{
    return {H264, H265, H264Software, H265Software};
}

namespace {

// ProPresenter's API's names for its codecs, by their numbers (the last three GUESSES:
// see the header)
constexpr const char *kApiNames[] = {
    "automatic", "h_264", "h_265", "prores_422_proxy", "prores_422_lt", "prores_422", "prores_422_hq", "prores_4444", "prores_4444_xq",
    "hap", "hap_alpha", "hap_q", "hap_q_alpha", "notch", "h_264_software", "h_265_software",
};
constexpr int kApiNameCount = int(sizeof kApiNames / sizeof *kApiNames);

}

QString codecApiName(int codec)
{
    if (codec >= 0 && codec < kApiNameCount)
        return QString::fromLatin1(kApiNames[codec]);
    return QStringLiteral("codec_%1").arg(codec);
}

int codecOfApiName(const QString &name)
{
    for (int codec = 0; codec < kApiNameCount; ++codec) {
        if (name == QLatin1String(kApiNames[codec]))
            return codec;
    }
    return -1;
}

QStringList apiEncodings(int destination)
{
    QList<int> codecs;
    if (destination == Disk)
        codecs = codecsOffered();
    else if (destination == Rtmp)
        codecs = {H264, H264Software};
    else
        return {};
    codecs.append(Automatic);
    QStringList names;
    for (const int codec : std::as_const(codecs))
        names.append(codecApiName(codec));
    return names;
}

QList<Rate> rates()
{
    return {
        {1, QStringLiteral("24"), 24, 1},
        {2, QStringLiteral("25"), 25, 1},
        {3, QStringLiteral("29.97"), 30000, 1001},
        {4, QStringLiteral("30"), 30, 1},
        {5, QStringLiteral("50"), 50, 1},
        {6, QStringLiteral("59.94"), 60000, 1001},
        {7, QStringLiteral("60"), 60, 1},
    };
}

Rate rateOf(int number)
{
    const QList<Rate> all = rates();
    for (const Rate &rate : all) {
        if (rate.number == number)
            return rate;
    }
    return all[3];
}

int rateNear(double framesASecond)
{
    int nearest = 4;
    double least = 1e9;
    for (const Rate &rate : rates()) {
        const double off = std::abs(double(rate.numerator) / rate.denominator - framesASecond);
        if (off < least) {
            least = off;
            nearest = rate.number;
        }
    }
    return nearest;
}

QString encodingName(const Encoder &encoder)
{
    // (Bits a second in millions, to a tenth where it is not a whole number of them)
    const double millions = encoder.videoBitrate / 1'000'000.0;
    const QString bits = std::abs(millions - std::round(millions)) < 0.05 ? QString::number(int(std::round(millions))) : QString::number(millions, 'f', 1);
    return QStringLiteral("%1p%2 (%3 Mbps)").arg(encoder.height).arg(rateOf(encoder.rate).name, bits);
}

QList<Encoder> encodings()
{
    const auto of = [](int width, int height, int rate, int bits) {
        Encoder encoder;
        encoder.width = width;
        encoder.height = height;
        encoder.rate = rate;
        encoder.videoBitrate = bits;
        return encoder;
    };
    return {of(1920, 1080, 7, 10'000'000), of(1920, 1080, 4, 6'000'000), of(1280, 720, 7, 6'000'000), of(1280, 720, 4, 4'000'000)};
}

bool encodingOf(const QString &name, Encoder *encoder)
{
    static const QRegularExpression pattern(QStringLiteral("^\\s*(\\d{2,4})p(\\d{2}(?:\\.\\d{1,2})?)\\s*\\((\\d{1,3}(?:\\.\\d)?)\\s*Mbps\\)\\s*$"),
                                            QRegularExpression::CaseInsensitiveOption);
    const QRegularExpressionMatch match = pattern.match(name);
    if (!match.hasMatch())
        return false;
    const int height = match.captured(1).toInt();
    const double framesASecond = match.captured(2).toDouble();
    const double millions = match.captured(3).toDouble();
    const Rate rate = rateOf(rateNear(framesASecond));
    // (A rate that is one of ProPresenter's, and not only the nearest to something else)
    if (std::abs(double(rate.numerator) / rate.denominator - framesASecond) > 0.01 || millions <= 0)
        return false;
    const QSize size = sizeNear(int(std::lround(height * 16.0 / 9.0)), height);
    if (size.height() != height)
        return false;
    encoder->width = size.width();
    encoder->height = size.height();
    encoder->rate = rate.number;
    encoder->videoBitrate = int(std::lround(millions * 1'000'000));
    return true;
}

QSize sizeNear(int width, int height)
{
    const int wide = qBound(64, width, 3840);
    const int high = qBound(64, height, 2160);
    return {wide / 4 * 4, high / 2 * 2};
}

QByteArray containerName(int container)
{
    return container == Mov ? QByteArrayLiteral("mov") : QByteArrayLiteral("mp4");
}

QString folderPath(const Folder &folder)
{
    if (folder.kind == QLatin1String("desktop"))
        return QStandardPaths::writableLocation(QStandardPaths::DesktopLocation);
    if (folder.kind == QLatin1String("documents"))
        return QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation);
    if (folder.kind == QLatin1String("other") && !folder.path.isEmpty())
        return folder.path;
    return QStandardPaths::writableLocation(QStandardPaths::MoviesLocation);
}

QString folderName(const Folder &folder)
{
    if (folder.kind == QLatin1String("desktop"))
        return QStringLiteral("Desktop");
    if (folder.kind == QLatin1String("documents"))
        return QStringLiteral("Documents");
    if (folder.kind == QLatin1String("other") && !folder.path.isEmpty()) {
        const QString name = QDir(folder.path).dirName();
        return name.isEmpty() ? folder.path : name;
    }
    return QStringLiteral("Videos");
}

audiorouting::Routes soundRoutesOf(const Settings &settings, int appChannels)
{
    if (!settings.soundCustom)
        return audiorouting::autoDevice(appChannels, kSoundChannels);
    return audiorouting::fitted(settings.soundRoutes, appChannels, kSoundChannels);
}

bool files(const Settings &settings)
{
    return settings.destination == Disk || (settings.destination == Rtmp && settings.saveLocal);
}

bool streams(const Settings &settings)
{
    return settings.destination == Rtmp;
}

int codecUsed(const Settings &settings)
{
    if (!streams(settings))
        return settings.encoder.codec;
    return settings.encoder.codec == H264Software || settings.encoder.codec == H265Software ? H264Software : H264;
}

QString problemOf(const Settings &settings)
{
    if (settings.destination == Resi)
        return QStringLiteral("Resi is not something this app can send to: choose Disk or RTMP");
    if (settings.destination != Disk && settings.destination != Rtmp)
        return QStringLiteral("The destination is not one this app knows of: choose Disk or RTMP");
    if (streams(settings)) {
        const QString address = settings.address.trimmed();
        if (address.isEmpty())
            return QStringLiteral("The stream has no address: it is the server's, from whoever the stream is sent to");
        if (!address.startsWith(QLatin1String("rtmp://"), Qt::CaseInsensitive) && !address.startsWith(QLatin1String("rtmps://"), Qt::CaseInsensitive))
            return QStringLiteral("A stream's address begins rtmp:// or rtmps://");
        if (QUrl(address).host().isEmpty())
            return QStringLiteral("The stream's address names no server");
    }
    if (!codecMade(codecUsed(settings)))
        return QStringLiteral("%1 is not something this app can make: H.264 and H.265 are what it has").arg(codecName(settings.encoder.codec));
    const Encoder &encoder = settings.encoder;
    if (sizeNear(encoder.width, encoder.height) != QSize(encoder.width, encoder.height))
        return QStringLiteral("A capture is from 64 to 3840 wide and from 64 to 2160 high, its width a multiple of four and its height of two");
    if (encoder.videoBitrate < 100'000)
        return QStringLiteral("A capture needs at least a tenth of a megabit a second for its picture");
    return {};
}

QString streamUrl(const QString &address, const QString &key)
{
    QString url = address.trimmed();
    const QString last = key.trimmed();
    if (last.isEmpty())
        return url;
    if (!url.endsWith(u'/'))
        url += u'/';
    return url + last;
}

QString serverOf(const QString &address)
{
    const QUrl url(address.trimmed());
    if (url.host().isEmpty())
        return QStringLiteral("a server");
    return url.scheme().toLower() + QStringLiteral("://") + url.host();
}

QString fileName(const QDateTime &when, int container)
{
    return QStringLiteral("Capture %1.%2").arg(when.toString(QStringLiteral("yyyy-MM-dd HH.mm.ss")), QString::fromLatin1(containerName(container)));
}

QString freeName(const QString &folder, const QString &name)
{
    const QFileInfo wanted(name);
    QString candidate = name;
    for (int number = 2; QFileInfo::exists(QDir(folder).filePath(candidate)); ++number)
        candidate = QStringLiteral("%1 %2.%3").arg(wanted.completeBaseName()).arg(number).arg(wanted.suffix());
    return candidate;
}

QString timeText(double seconds)
{
    const qint64 whole = qMax<qint64>(0, qint64(seconds));
    return QStringLiteral("%1:%2:%3").arg(whole / 3600).arg((whole / 60) % 60, 2, 10, QLatin1Char('0')).arg(whole % 60, 2, 10, QLatin1Char('0'));
}

QString clockText(double seconds)
{
    const qint64 whole = qMax<qint64>(0, qint64(seconds));
    if (whole >= 3600)
        return timeText(seconds);
    return QStringLiteral("%1:%2").arg(whole / 60).arg(whole % 60, 2, 10, QLatin1Char('0'));
}

int streamQuality(const Encoder &encoder)
{
    const Rate rate = rateOf(encoder.rate);
    const double pictures = double(rate.numerator) / rate.denominator;
    const double bitsAPixel = encoder.videoBitrate / (double(qMax(1, encoder.width)) * qMax(1, encoder.height) * pictures);
    return qBound(18, int(std::lround(27 - 6 * std::log2(qMax(0.001, bitsAPixel) / 0.1))), 40);
}

QList<Candidate> candidates(const Settings &settings, bool cardAtQuality)
{
    const int codec = codecUsed(settings);
    const bool streamed = streams(settings);
    const bool h265 = codec == H265 || codec == H265Software;
    const QByteArray own = h265 ? QByteArrayLiteral("libx265") : QByteArrayLiteral("libx264");
    QList<Candidate> list;
    if (codec != H264Software && codec != H265Software) {
        const QByteArray card = h265 ? QByteArrayLiteral("hevc_vaapi") : QByteArrayLiteral("h264_vaapi");
        list.append({card, true, false, 0});
        if (!streamed)
            list.append({card, true, true, h265 ? kQualityH265 : kQualityH264});
        else if (cardAtQuality)
            list.append({card, true, true, streamQuality(settings.encoder)});
    }
    list.append({own, false, false, 0});
    return list;
}

QString candidateName(const Candidate &candidate)
{
    if (!candidate.hardware)
        return QStringLiteral("the processor (%1)").arg(candidate.encoder == "libx265" ? QStringLiteral("x265") : QStringLiteral("x264"));
    return candidate.byQuality ? QStringLiteral("the graphics card, at a quality (VA-API)") : QStringLiteral("the graphics card (VA-API)");
}

}
