// The rules about how a capture is set (src/capturesettings.h): what ProPresenter's
// codecs and frame rates are called and which the app makes, a stream's Encoding to and
// from its name, the sizes a picture can be, what stops a capture starting, a stream's
// address with its key and without, what a file is called, how a time is shown, and
// which encoders are tried for a codec.

#include "capturesettings.h"

#include <QFile>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QTest>

using namespace capturesettings;

class CaptureSettingsTest : public QObject
{
    Q_OBJECT

private slots:
    void codecs()
    {
        QCOMPARE(codecName(H264), QStringLiteral("H.264"));
        QCOMPARE(codecName(H265Software), QStringLiteral("H.265 (Software)"));
        QCOMPARE(codecName(ProRes422HQ), QStringLiteral("ProRes 422 HQ"));
        QCOMPARE(codecName(99), QStringLiteral("Codec 99"));
        QVERIFY(codecMade(Automatic) && codecMade(H264) && codecMade(H265) && codecMade(H264Software) && codecMade(H265Software));
        QVERIFY(!codecMade(ProRes422) && !codecMade(Hap) && !codecMade(Notch) && !codecMade(99));
        for (const int codec : codecsOffered())
            QVERIFY(codecMade(codec));
    }

    // ProPresenter's API's names for the codecs: the lists are as the maintainer's
    // ProPresenter 22.0.1 answered /v1/capture/encodings/disk on 2026-11-28, less the
    // "automatic" it ends with
    void codecsAsTheApiNamesThem()
    {
        const QStringList seen = {
            QStringLiteral("h_264"), QStringLiteral("h_265"), QStringLiteral("prores_422_proxy"), QStringLiteral("prores_422_lt"),
            QStringLiteral("prores_422"), QStringLiteral("prores_422_hq"), QStringLiteral("prores_4444"), QStringLiteral("prores_4444_xq"),
            QStringLiteral("hap"), QStringLiteral("hap_alpha"), QStringLiteral("hap_q"), QStringLiteral("hap_q_alpha"),
        };
        for (int at = 0; at < seen.size(); ++at) {
            QCOMPARE(codecApiName(H264 + at), seen.at(at));
            QCOMPARE(codecOfApiName(seen.at(at)), H264 + at);
        }
        QCOMPARE(codecApiName(Automatic), QStringLiteral("automatic"));
        QCOMPARE(codecOfApiName(QStringLiteral("automatic")), int(Automatic));
        // (The three that list had not, in its pattern; and a number that is nobody's)
        QCOMPARE(codecApiName(Notch), QStringLiteral("notch"));
        QCOMPARE(codecApiName(H264Software), QStringLiteral("h_264_software"));
        QCOMPARE(codecOfApiName(QStringLiteral("h_265_software")), int(H265Software));
        QCOMPARE(codecApiName(99), QStringLiteral("codec_99"));
        // What the window calls one is not what the API calls it
        QCOMPARE(codecOfApiName(QStringLiteral("H.264")), -1);
        QCOMPARE(codecOfApiName(QStringLiteral("codec_99")), -1);
        QCOMPARE(codecOfApiName(QString()), -1);

        // What is listed for each kind of destination: what the app makes for it, and
        // "automatic" last
        QCOMPARE(apiEncodings(Disk), QStringList({QStringLiteral("h_264"), QStringLiteral("h_265"), QStringLiteral("h_264_software"),
                                                  QStringLiteral("h_265_software"), QStringLiteral("automatic")}));
        QCOMPARE(apiEncodings(Rtmp), QStringList({QStringLiteral("h_264"), QStringLiteral("h_264_software"), QStringLiteral("automatic")}));
        QCOMPARE(apiEncodings(Resi), QStringList());
        for (const QString &name : apiEncodings(Disk) + apiEncodings(Rtmp))
            QVERIFY2(codecMade(codecOfApiName(name)), qPrintable(name));
    }

    void frameRates()
    {
        QCOMPARE(rates().size(), 7);
        QCOMPARE(rateOf(3).name, QStringLiteral("29.97"));
        QCOMPARE(rateOf(3).numerator, 30000);
        QCOMPARE(rateOf(3).denominator, 1001);
        QCOMPARE(rateOf(7).numerator, 60);
        // A number that is none of ProPresenter's is thirty
        QCOMPARE(rateOf(0).number, 4);
        QCOMPARE(rateOf(42).number, 4);
        QCOMPARE(rateNear(59.94), 6);
        QCOMPARE(rateNear(60), 7);
        QCOMPARE(rateNear(23.976), 1);
        QCOMPARE(rateNear(1000), 7);
    }

    void encodings_data()
    {
        QTest::addColumn<int>("width");
        QTest::addColumn<int>("height");
        QTest::addColumn<int>("rate");
        QTest::addColumn<int>("bits");
        QTest::addColumn<QString>("name");
        QTest::newRow("the one in ProPresenter's help") << 1920 << 1080 << 7 << 10'000'000 << "1080p60 (10 Mbps)";
        QTest::newRow("720p30") << 1280 << 720 << 4 << 4'000'000 << "720p30 (4 Mbps)";
        QTest::newRow("a part of a megabit") << 1280 << 720 << 2 << 2'500'000 << "720p25 (2.5 Mbps)";
        QTest::newRow("29.97") << 1920 << 1080 << 3 << 6'000'000 << "1080p29.97 (6 Mbps)";
        QTest::newRow("4K") << 3840 << 2160 << 4 << 30'000'000 << "2160p30 (30 Mbps)";
    }

    // An encoder's name, and the encoder that name asks for
    void encodings()
    {
        QFETCH(int, width);
        QFETCH(int, height);
        QFETCH(int, rate);
        QFETCH(int, bits);
        QFETCH(QString, name);
        Encoder encoder;
        encoder.width = width;
        encoder.height = height;
        encoder.rate = rate;
        encoder.videoBitrate = bits;
        QCOMPARE(encodingName(encoder), name);
        Encoder back;
        back.codec = H264Software;
        back.soundBitrate = 96'000;
        QVERIFY(encodingOf(name, &back));
        QCOMPARE(back.width, width);
        QCOMPARE(back.height, height);
        QCOMPARE(back.rate, rate);
        QCOMPARE(back.videoBitrate, bits);
        // The codec and the sound are left as they were
        QCOMPARE(back.codec, int(H264Software));
        QCOMPARE(back.soundBitrate, 96'000);
    }

    void whatIsNoEncodingIsRefused()
    {
        Encoder encoder;
        const Encoder before = encoder;
        for (const char *name : {"", "1080p", "1080p60", "1080p61 (10 Mbps)", "1080i60 (10 Mbps)", "p60 (10 Mbps)", "1080p60 (0 Mbps)", "99999p60 (10 Mbps)",
                                 "1080p60 (10 Mbps) and more"}) {
            QVERIFY2(!encodingOf(QString::fromLatin1(name), &encoder), name);
            QVERIFY(encoder == before);
        }
        // Those offered are each what their own name asks for
        for (const Encoder &offered : capturesettings::encodings()) {
            Encoder back;
            QVERIFY(encodingOf(encodingName(offered), &back));
            QVERIFY(back == offered);
        }
        QCOMPARE(encodingName(capturesettings::encodings().first()), QStringLiteral("1080p60 (10 Mbps)"));
    }

    void sizes()
    {
        QCOMPARE(sizeNear(1920, 1080), QSize(1920, 1080));
        QCOMPARE(sizeNear(1366, 768), QSize(1364, 768));
        QCOMPARE(sizeNear(1281, 721), QSize(1280, 720));
        QCOMPARE(sizeNear(10, 10), QSize(64, 64));
        QCOMPARE(sizeNear(9000, 9000), QSize(3840, 2160));
    }

    void whatStopsItStarting()
    {
        Settings settings;
        QCOMPARE(problemOf(settings), QString());
        QVERIFY(files(settings) && !streams(settings));

        settings.destination = Rtmp;
        QVERIFY2(problemOf(settings).contains(QStringLiteral("no address")), qPrintable(problemOf(settings)));
        settings.address = QStringLiteral("example.com/live");
        QVERIFY2(problemOf(settings).contains(QStringLiteral("rtmp://")), qPrintable(problemOf(settings)));
        settings.address = QStringLiteral("rtmp:///live");
        QVERIFY2(problemOf(settings).contains(QStringLiteral("names no server")), qPrintable(problemOf(settings)));
        settings.address = QStringLiteral("rtmps://example.com/live");
        QCOMPARE(problemOf(settings), QString());
        QVERIFY(streams(settings) && !files(settings));
        settings.saveLocal = true;
        QVERIFY(streams(settings) && files(settings));

        // A stream is H.264 whatever the codec; a file is what it says, if the app makes it
        settings.encoder.codec = ProRes422;
        QCOMPARE(codecUsed(settings), int(H264));
        QCOMPARE(problemOf(settings), QString());
        settings.encoder.codec = H265Software;
        QCOMPARE(codecUsed(settings), int(H264Software));
        settings.destination = Disk;
        QCOMPARE(codecUsed(settings), int(H265Software));
        settings.encoder.codec = ProRes422;
        QVERIFY2(problemOf(settings).contains(QStringLiteral("ProRes 422 is not something this app can make")), qPrintable(problemOf(settings)));

        settings = Settings();
        settings.destination = Resi;
        QVERIFY2(problemOf(settings).contains(QStringLiteral("Resi")), qPrintable(problemOf(settings)));
        settings = Settings();
        settings.encoder.width = 1921;
        QVERIFY2(problemOf(settings).contains(QStringLiteral("multiple of four")), qPrintable(problemOf(settings)));
        settings = Settings();
        settings.encoder.videoBitrate = 0;
        QVERIFY(!problemOf(settings).isEmpty());
    }

    // A stream's address with its key, for FFmpeg; and without it, for the log
    void addresses()
    {
        QCOMPARE(streamUrl(QStringLiteral("rtmp://a.example.com/live2"), QStringLiteral("abcd-1234")), QStringLiteral("rtmp://a.example.com/live2/abcd-1234"));
        QCOMPARE(streamUrl(QStringLiteral(" rtmp://a.example.com/live2/ "), QStringLiteral(" abcd-1234 ")), QStringLiteral("rtmp://a.example.com/live2/abcd-1234"));
        QCOMPARE(streamUrl(QStringLiteral("rtmp://a.example.com/live2/abcd"), QString()), QStringLiteral("rtmp://a.example.com/live2/abcd"));
        // Neither a key that was put in the address nor anything after the server's name
        QCOMPARE(serverOf(QStringLiteral("rtmps://live-api.example.com:443/rtmp/SECRET-KEY?s_bl=1")), QStringLiteral("rtmps://live-api.example.com"));
        QCOMPARE(serverOf(QStringLiteral("RTMP://user:password@Example.com/app")), QStringLiteral("rtmp://example.com"));
        QCOMPARE(serverOf(QStringLiteral("nothing of the kind")), QStringLiteral("a server"));
    }

    void fileNames()
    {
        const QDateTime when(QDate(2026, 11, 27), QTime(9, 5, 3));
        QCOMPARE(fileName(when, Mp4), QStringLiteral("Capture 2026-11-27 09.05.03.mp4"));
        QCOMPARE(fileName(when, Mov), QStringLiteral("Capture 2026-11-27 09.05.03.mov"));
        QCOMPARE(fileName(when, ContainerUnknown), QStringLiteral("Capture 2026-11-27 09.05.03.mp4"));

        QTemporaryDir folder;
        const QString name = QStringLiteral("Capture 2026-11-27 09.05.03.mp4");
        QCOMPARE(freeName(folder.path(), name), name);
        QFile first(folder.filePath(name));
        QVERIFY(first.open(QIODevice::WriteOnly));
        first.close();
        QCOMPARE(freeName(folder.path(), name), QStringLiteral("Capture 2026-11-27 09.05.03 2.mp4"));
        QFile second(folder.filePath(QStringLiteral("Capture 2026-11-27 09.05.03 2.mp4")));
        QVERIFY(second.open(QIODevice::WriteOnly));
        second.close();
        QCOMPARE(freeName(folder.path(), name), QStringLiteral("Capture 2026-11-27 09.05.03 3.mp4"));
    }

    void folders()
    {
        QCOMPARE(folderName({}), QStringLiteral("Videos"));
        QCOMPARE(folderPath({}), QStandardPaths::writableLocation(QStandardPaths::MoviesLocation));
        QCOMPARE(folderName({QStringLiteral("desktop"), {}}), QStringLiteral("Desktop"));
        QCOMPARE(folderPath({QStringLiteral("documents"), {}}), QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation));
        QCOMPARE(folderName({QStringLiteral("other"), QStringLiteral("/mnt/recordings/Sunday")}), QStringLiteral("Sunday"));
        QCOMPARE(folderPath({QStringLiteral("other"), QStringLiteral("/mnt/recordings/Sunday")}), QStringLiteral("/mnt/recordings/Sunday"));
    }

    void times()
    {
        QCOMPARE(timeText(0), QStringLiteral("0:00:00"));
        QCOMPARE(timeText(7.9), QStringLiteral("0:00:07"));
        QCOMPARE(timeText(5025), QStringLiteral("1:23:45"));
        QCOMPARE(timeText(-3), QStringLiteral("0:00:00"));
        // As the indicator has it
        QCOMPARE(clockText(0), QStringLiteral("0:00"));
        QCOMPARE(clockText(36.4), QStringLiteral("0:36"));
        QCOMPARE(clockText(725), QStringLiteral("12:05"));
        QCOMPARE(clockText(3723), QStringLiteral("1:02:03"));
    }

    void sound()
    {
        Settings settings;
        // Auto: the first of the app's channels to the left, the second to the right
        QCOMPARE(soundRoutesOf(settings, 4), (audiorouting::Routes {{0}, {1}, {}, {}}));
        settings.soundCustom = true;
        settings.soundRoutes = {{}, {}, {0}, {0, 1}, {1}};
        // (No more of them than the app has channels, nor any channel the capture has not)
        QCOMPARE(soundRoutesOf(settings, 4), (audiorouting::Routes {{}, {}, {0}, {0, 1}}));
    }

    // Which encoders are tried: the graphics card's first, at a quality only for a file,
    // and the processor's last; the processor's alone when that is what is asked for
    void encodersToTry()
    {
        const auto set = [](int codec, bool streamed) {
            Settings settings;
            settings.encoder.codec = codec;
            settings.destination = streamed ? Rtmp : Disk;
            settings.address = QStringLiteral("rtmp://example.com/live");
            return settings;
        };
        const QList<Candidate> streamed = candidates(set(H264, true), false);
        QCOMPARE(streamed.size(), 2);
        QCOMPARE(streamed[0], (Candidate {"h264_vaapi", true, false, 0}));
        QCOMPARE(streamed[1], (Candidate {"libx264", false, false, 0}));
        const QList<Candidate> filed = candidates(set(Automatic, false), false);
        QCOMPARE(filed.size(), 3);
        QCOMPARE(filed[0].encoder, QByteArray("h264_vaapi"));
        QVERIFY(filed[1].hardware && filed[1].byQuality && filed[1].quality > 0);
        QCOMPARE(filed[2].encoder, QByteArray("libx264"));
        QCOMPARE(candidates(set(H264Software, false), true), (QList<Candidate> {{"libx264", false, false, 0}}));
        QCOMPARE(candidates(set(H265, false), false).first().encoder, QByteArray("hevc_vaapi"));
        QCOMPARE(candidates(set(H265, false), false).last().encoder, QByteArray("libx265"));
        // (A stream is H.264 whatever the codec: by the processor if that is what was asked for)
        QCOMPARE(candidates(set(H265Software, true), true), (QList<Candidate> {{"libx264", false, false, 0}}));
        QCOMPARE(candidates(set(H265, true), false).first().encoder, QByteArray("h264_vaapi"));
        // A stream by the graphics card at a quality, only where this computer is set to
        const QList<Candidate> allowed = candidates(set(H264, true), true);
        QCOMPARE(allowed.size(), 3);
        QCOMPARE(allowed[1], (Candidate {"h264_vaapi", true, true, streamQuality(Settings().encoder)}));
        QCOMPARE(allowed[2].encoder, QByteArray("libx264"));
        // Fewer bits for each pixel, a coarser quantiser: six for every halving
        Encoder encoder;
        encoder.width = 1920;
        encoder.height = 1080;
        encoder.rate = 4;
        encoder.videoBitrate = 6'000'000;
        const int usual = streamQuality(encoder);
        QVERIFY2(usual >= 26 && usual <= 28, qPrintable(QString::number(usual)));
        encoder.videoBitrate = 3'000'000;
        QCOMPARE(streamQuality(encoder), usual + 6);
        encoder.videoBitrate = 12'000'000;
        QCOMPARE(streamQuality(encoder), usual - 6);
        encoder.videoBitrate = 100'000;
        QCOMPARE(streamQuality(encoder), 40);
        encoder.videoBitrate = 100'000'000;
        QCOMPARE(streamQuality(encoder), 18);
        QVERIFY(candidateName(streamed[0]).contains(QStringLiteral("graphics card")));
        QVERIFY(candidateName(streamed[1]).contains(QStringLiteral("x264")));
        QVERIFY(candidateName(filed[1]).contains(QStringLiteral("quality")));
    }
};

QTEST_GUILESS_MAIN(CaptureSettingsTest)
#include "tst_capturesettings.moc"
