// What compresses a capture and writes it (src/captureencoder.h), tried without a
// window, a screen or a server: pictures handed over as the thread that draws would hand
// them, sound taken from a mixer that has some, and the file that comes of it opened
// again and looked at. That the file has the picture's size and rate and the sound's,
// that a picture in it has the colours that went in, that a picture said to be the same
// as the last is in it all the same, and that what cannot be started says why. The
// processor's own encoder is what is tried: a graphics card's is not there on every
// computer that runs this (Capture tries that in a process of its own: see probe()).

#include "audiomix.h"
#include "captureencoder.h"

#include <QElapsedTimer>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QTest>

extern "C" {
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
}

#include <arpa/inet.h>
#include <sys/socket.h>
#include <unistd.h>

#include <atomic>
#include <cmath>
#include <thread>

using namespace captureencoder;

namespace {

// A picture of one colour all over: its brightness, and its two colour values
std::vector<uchar> flat(Engine &engine, int width, int height, uchar y, uchar u, uchar v)
{
    std::vector<uchar> picture = engine.take();
    std::fill(picture.begin(), picture.begin() + size_t(width) * height, y);
    for (size_t at = size_t(width) * height; at + 1 < picture.size(); at += 2) {
        picture[at] = u;
        picture[at + 1] = v;
    }
    return picture;
}

// What a file made here turns out to hold
struct Found
{
    QString problem;
    QString video;
    int width = 0;
    int height = 0;
    // How far apart its pictures are, in seconds, on average: from the second on (the
    // first is made to start with the sound, whose encoder begins a fiftieth of a second
    // before its first sound, and so lasts that much longer in the file)
    double apart = 0;
    QString sound;
    int soundRate = 0;
    int soundChannels = 0;
    int pictures = 0;
    double seconds = 0;
    // The first picture's brightness and colour values in its middle
    int y = -1;
    int u = -1;
    int v = -1;
    // The loudest the sound gets
    double loudest = 0;
};

Found look(const QString &path)
{
    Found found;
    AVFormatContext *format = nullptr;
    if (avformat_open_input(&format, path.toUtf8().constData(), nullptr, nullptr) < 0) {
        found.problem = QStringLiteral("it could not be opened");
        return found;
    }
    avformat_find_stream_info(format, nullptr);
    AVCodecContext *pictures = nullptr;
    AVCodecContext *sounds = nullptr;
    int videoStream = -1;
    int soundStream = -1;
    for (unsigned index = 0; index < format->nb_streams; ++index) {
        const AVStream *stream = format->streams[index];
        const AVCodecParameters *parameters = stream->codecpar;
        const AVCodec *codec = avcodec_find_decoder(parameters->codec_id);
        if (parameters->codec_type == AVMEDIA_TYPE_VIDEO && videoStream < 0) {
            videoStream = int(index);
            found.video = QString::fromLatin1(avcodec_get_name(parameters->codec_id));
            found.width = parameters->width;
            found.height = parameters->height;
            pictures = avcodec_alloc_context3(codec);
            avcodec_parameters_to_context(pictures, parameters);
            avcodec_open2(pictures, codec, nullptr);
        } else if (parameters->codec_type == AVMEDIA_TYPE_AUDIO && soundStream < 0) {
            soundStream = int(index);
            found.sound = QString::fromLatin1(avcodec_get_name(parameters->codec_id));
            found.soundRate = parameters->sample_rate;
            found.soundChannels = parameters->ch_layout.nb_channels;
            sounds = avcodec_alloc_context3(codec);
            avcodec_parameters_to_context(sounds, parameters);
            avcodec_open2(sounds, codec, nullptr);
        }
    }
    found.seconds = format->duration > 0 ? double(format->duration) / AV_TIME_BASE : 0;
    AVPacket *packet = av_packet_alloc();
    AVFrame *frame = av_frame_alloc();
    double firstAt = 0;
    double lastAt = 0;
    const auto take = [&](AVCodecContext *context, bool isVideo) {
        while (avcodec_receive_frame(context, frame) == 0) {
            if (isVideo) {
                lastAt = double(frame->pts) * av_q2d(format->streams[videoStream]->time_base);
                if (found.pictures == 1)
                    firstAt = lastAt;
                if (found.pictures == 0) {
                    found.y = frame->data[0][size_t(frame->height / 2) * frame->linesize[0] + frame->width / 2];
                    found.u = frame->data[1][size_t(frame->height / 4) * frame->linesize[1] + frame->width / 4];
                    found.v = frame->data[2][size_t(frame->height / 4) * frame->linesize[2] + frame->width / 4];
                }
                ++found.pictures;
            } else {
                const auto *samples = reinterpret_cast<const float *>(frame->data[0]);
                for (int at = 0; at < frame->nb_samples; ++at)
                    found.loudest = std::max(found.loudest, double(std::abs(samples[at])));
            }
            av_frame_unref(frame);
        }
    };
    while (av_read_frame(format, packet) >= 0) {
        if (packet->stream_index == videoStream && pictures) {
            avcodec_send_packet(pictures, packet);
            take(pictures, true);
        } else if (packet->stream_index == soundStream && sounds) {
            avcodec_send_packet(sounds, packet);
            take(sounds, false);
        }
        av_packet_unref(packet);
    }
    if (pictures) {
        avcodec_send_packet(pictures, nullptr);
        take(pictures, true);
    }
    if (sounds) {
        avcodec_send_packet(sounds, nullptr);
        take(sounds, false);
    }
    if (found.pictures > 2)
        found.apart = (lastAt - firstAt) / (found.pictures - 2);
    av_frame_free(&frame);
    av_packet_free(&packet);
    avcodec_free_context(&pictures);
    avcodec_free_context(&sounds);
    avformat_close_input(&format);
    return found;
}

// Waits until the engine is in `state`, or for two seconds
bool reaches(Engine &engine, Status::State state)
{
    for (int turn = 0; turn < 400; ++turn) {
        if (engine.status().state == state)
            return true;
        std::this_thread::sleep_for(std::chrono::milliseconds(5));
    }
    return false;
}

// A port of this computer's that nothing is listening on at the moment
int freePort()
{
    const int descriptor = socket(AF_INET, SOCK_STREAM, 0);
    sockaddr_in address {};
    address.sin_family = AF_INET;
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    address.sin_port = 0;
    bind(descriptor, reinterpret_cast<sockaddr *>(&address), sizeof address);
    socklen_t size = sizeof address;
    getsockname(descriptor, reinterpret_cast<sockaddr *>(&address), &size);
    close(descriptor);
    return ntohs(address.sin_port);
}

// What a server that a capture was sent to was sent: FFmpeg's own, listening for one
// connection on a thread of its own, as a streaming service would be
struct Server
{
    std::thread thread;
    std::atomic<bool> listening {false};
    std::atomic<bool> connected {false};
    std::atomic<int> pictures {0};
    std::atomic<int> sounds {0};
    std::atomic<bool> firstIsWhole {false};
    QString video;
    QString sound;

    void start(const QString &url)
    {
        thread = std::thread([this, url] {
            AVFormatContext *format = nullptr;
            AVDictionary *options = nullptr;
            av_dict_set(&options, "listen", "1", 0);
            // (For as long as the test could take, and no longer)
            av_dict_set(&options, "timeout", "8", 0);
            listening = true;
            const int refused = avformat_open_input(&format, url.toUtf8().constData(), nullptr, &options);
            av_dict_free(&options);
            if (refused < 0)
                return;
            connected = true;
            AVPacket *packet = av_packet_alloc();
            while (av_read_frame(format, packet) >= 0) {
                const AVCodecParameters *parameters = format->streams[packet->stream_index]->codecpar;
                if (parameters->codec_type == AVMEDIA_TYPE_VIDEO) {
                    if (pictures == 0) {
                        firstIsWhole = (packet->flags & AV_PKT_FLAG_KEY) != 0;
                        video = QString::fromLatin1(avcodec_get_name(parameters->codec_id));
                    }
                    ++pictures;
                } else if (parameters->codec_type == AVMEDIA_TYPE_AUDIO) {
                    if (sounds == 0)
                        sound = QString::fromLatin1(avcodec_get_name(parameters->codec_id));
                    ++sounds;
                }
                av_packet_unref(packet);
            }
            av_packet_free(&packet);
            avformat_close_input(&format);
        });
    }

    ~Server()
    {
        if (thread.joinable())
            thread.join();
    }
};

Plan small(const QString &file)
{
    Plan plan;
    plan.width = 320;
    plan.height = 240;
    plan.rateNumerator = 30;
    plan.encoder = "libx264";
    plan.bitrate = 600'000;
    plan.file = file;
    plan.soundDelay = 0.05;
    return plan;
}

}

class CaptureEncoderTest : public QObject
{
    Q_OBJECT

private slots:
    // Pictures and sound for a little under a second, into a file: the file is a whole
    // one, with the pictures as they went in and the sound that the mixer had
    void aFileIsMadeOfPicturesAndSound()
    {
        QTemporaryDir folder;
        const QString path = folder.filePath(QStringLiteral("made.mp4"));

        // A mixer with a steady sound in it, for a second: more than is taken
        audiomix::Mixer mixer(48000);
        audiomix::Config config;
        config.buses = 2;
        config.deviceChannels = 2;
        mixer.setConfig(config);
        auto feed = std::make_shared<audiomix::Feed>();
        feed->setGain(1);
        mixer.add(feed);
        std::vector<float> tone(size_t(48000) * 2);
        for (int at = 0; at < 48000; ++at)
            tone[size_t(at) * 2] = tone[size_t(at) * 2 + 1] = 0.5f * float(std::sin(at * 2 * M_PI * 440 / 48000));
        for (int at = 0; at < 48000; at += 960)
            feed->push(tone.data() + size_t(at) * 2, 960, 2, 48000);

        Engine engine;
        engine.start(small(path), &mixer);
        QVERIFY(reaches(engine, Status::Running));
        // Twenty-four pictures, a thirtieth of a second apart: the first eight handed
        // over, and the rest said to be the same as the eighth
        for (int index = 0; index < 24; ++index) {
            if (index < 8)
                engine.push(flat(engine, 320, 240, 180, 90, 200), index);
            else
                engine.repeat(index);
            std::this_thread::sleep_for(std::chrono::milliseconds(33));
        }
        engine.stop();
        engine.wait();
        const Status status = engine.status();
        QCOMPARE(status.state, Status::Finished);
        QCOMPARE(status.problem, QString());
        QCOMPARE(status.frames, 24);
        QCOMPARE(status.dropped, 0);
        QVERIFY(status.written > 1000);

        const Found found = look(path);
        QCOMPARE(found.problem, QString());
        QCOMPARE(found.video, QStringLiteral("h264"));
        QCOMPARE(found.width, 320);
        QCOMPARE(found.height, 240);
        QVERIFY2(std::abs(found.apart - 1.0 / 30) < 0.0005, qPrintable(QString::number(found.apart)));
        QCOMPARE(found.pictures, 24);
        // The colours that went in, to within what compressing them costs
        QVERIFY2(std::abs(found.y - 180) <= 4, qPrintable(QString::number(found.y)));
        QVERIFY2(std::abs(found.u - 90) <= 4, qPrintable(QString::number(found.u)));
        QVERIFY2(std::abs(found.v - 200) <= 4, qPrintable(QString::number(found.v)));
        QCOMPARE(found.sound, QStringLiteral("aac"));
        QCOMPARE(found.soundRate, 48000);
        QCOMPARE(found.soundChannels, 2);
        // The mixer's sound, at about the loudness it had
        QVERIFY2(found.loudest > 0.3 && found.loudest < 0.7, qPrintable(QString::number(found.loudest)));
        QVERIFY2(found.seconds > 0.6 && found.seconds < 1.2, qPrintable(QString::number(found.seconds)));
    }

    // With no mixer the sound is silence, and is there all the same: a file with no
    // sound in it at all is not what a streaming service or an editor expects
    void withNoMixerTheSoundIsSilence()
    {
        QTemporaryDir folder;
        const QString path = folder.filePath(QStringLiteral("quiet.mov"));
        Plan plan = small(path);
        plan.container = "mov";
        Engine engine;
        engine.start(plan, nullptr);
        QVERIFY(reaches(engine, Status::Running));
        for (int index = 0; index < 6; ++index) {
            engine.push(flat(engine, 320, 240, 60, 128, 128), index);
            std::this_thread::sleep_for(std::chrono::milliseconds(33));
        }
        engine.stop();
        engine.wait();
        QCOMPARE(engine.status().state, Status::Finished);
        const Found found = look(path);
        QCOMPARE(found.pictures, 6);
        QCOMPARE(found.sound, QStringLiteral("aac"));
        QVERIFY(found.loudest < 0.001);
        QVERIFY2(std::abs(found.y - 60) <= 4, qPrintable(QString::number(found.y)));
    }

    // H.265, whose encoder takes the colour values apart: the colours come out as they
    // went in
    void h265KeepsTheColours()
    {
        if (!avcodec_find_encoder_by_name("libx265"))
            QSKIP("this computer's FFmpeg has no libx265");
        QTemporaryDir folder;
        const QString path = folder.filePath(QStringLiteral("made.mp4"));
        Plan plan = small(path);
        plan.encoder = "libx265";
        Engine engine;
        engine.start(plan, nullptr);
        QVERIFY(reaches(engine, Status::Running));
        for (int index = 0; index < 6; ++index) {
            engine.push(flat(engine, 320, 240, 150, 60, 170), index);
            std::this_thread::sleep_for(std::chrono::milliseconds(33));
        }
        engine.stop();
        engine.wait();
        QCOMPARE(engine.status().state, Status::Finished);
        const Found found = look(path);
        QCOMPARE(found.video, QStringLiteral("hevc"));
        QCOMPARE(found.pictures, 6);
        QVERIFY2(std::abs(found.y - 150) <= 5, qPrintable(QString::number(found.y)));
        QVERIFY2(std::abs(found.u - 60) <= 5, qPrintable(QString::number(found.u)));
        QVERIFY2(std::abs(found.v - 170) <= 5, qPrintable(QString::number(found.v)));
    }

    // What cannot be started says why, and is finished with at once
    void whatCannotStartSaysWhy()
    {
        QTemporaryDir folder;
        {
            Plan plan = small(folder.filePath(QStringLiteral("made.mp4")));
            plan.encoder = "no-such-encoder";
            Engine engine;
            engine.start(plan, nullptr);
            QVERIFY(reaches(engine, Status::Failed));
            QVERIFY2(engine.status().problem.contains(QStringLiteral("no-such-encoder")), qPrintable(engine.status().problem));
            engine.wait();
            QVERIFY(engine.finished());
        }
        {
            // A folder that is not there
            Engine engine;
            engine.start(small(folder.filePath(QStringLiteral("nowhere/made.mp4"))), nullptr);
            QVERIFY(reaches(engine, Status::Failed));
            QVERIFY2(engine.status().problem.contains(QStringLiteral("the file could not be started")), qPrintable(engine.status().problem));
            engine.wait();
            QVERIFY(!QFileInfo::exists(folder.filePath(QStringLiteral("nowhere/made.mp4"))));
        }
    }

    // Pictures that come faster than they can be compressed are let go of and counted,
    // and the thread that hands them over is never kept waiting
    void whatCannotBeKeptUpWithIsCounted()
    {
        QTemporaryDir folder;
        Plan plan = small(folder.filePath(QStringLiteral("made.mp4")));
        plan.width = 1280;
        plan.height = 720;
        Engine engine;
        engine.start(plan, nullptr);
        QVERIFY(reaches(engine, Status::Running));
        QElapsedTimer timer;
        timer.start();
        // Two hundred at once
        for (int index = 0; index < 200; ++index)
            engine.push(flat(engine, 1280, 720, uchar(index), 128, 128), index);
        const qint64 handingOver = timer.elapsed();
        engine.stop();
        engine.wait();
        const Status status = engine.status();
        QCOMPARE(status.state, Status::Finished);
        QVERIFY2(status.dropped > 0, "none were let go of");
        QCOMPARE(status.frames + status.dropped, 200);
        QVERIFY(status.sinceDropped >= 0);
        // (Filling two hundred pictures is most of this; compressing them would be
        // several times as long)
        QVERIFY2(handingOver < 2000, qPrintable(QString::number(handingOver)));
    }

    // Sent to a server, with no file: the server is sent H.264 and AAC, beginning at a
    // whole picture, and is told when it is over
    void aServerIsSentIt()
    {
        const QString url = QStringLiteral("rtmp://127.0.0.1:%1/live/the-key").arg(freePort());
        Server server;
        server.start(url);
        while (!server.listening)
            std::this_thread::sleep_for(std::chrono::milliseconds(2));
        // (A moment for it to be listening in fact)
        std::this_thread::sleep_for(std::chrono::milliseconds(150));

        Plan plan = small(QString());
        plan.url = url;
        Engine engine;
        engine.start(plan, nullptr);
        QVERIFY(reaches(engine, Status::Running));
        bool connected = false;
        for (int index = 0; index < 30; ++index) {
            engine.push(flat(engine, 320, 240, uchar(60 + index), 128, 128), index);
            std::this_thread::sleep_for(std::chrono::milliseconds(33));
            connected = connected || engine.status().connected;
        }
        const Status during = engine.status();
        QVERIFY(during.streaming);
        QVERIFY2(connected, qPrintable(during.streamProblem));
        QCOMPARE(during.streamProblem, QString());
        QVERIFY(during.sent > 1000);
        engine.stop();
        engine.wait();
        QCOMPARE(engine.status().state, Status::Finished);
        QVERIFY(!engine.status().connected);
        server.thread.join();
        QVERIFY(server.connected);
        QCOMPARE(server.video, QStringLiteral("h264"));
        QCOMPARE(server.sound, QStringLiteral("aac"));
        QVERIFY(server.firstIsWhole);
        // All of them but those from before the connection was made
        QVERIFY2(server.pictures > 12 && server.pictures <= 30, qPrintable(QString::number(server.pictures)));
        QVERIFY2(server.sounds > 12, qPrintable(QString::number(server.sounds)));
    }

    // A server that is not there: the capture goes on (its file is still being made),
    // says what went wrong with the connection, and stops when asked without waiting on it
    void aServerThatIsNotThereIsSaidSoAndTheFileGoesOn()
    {
        QTemporaryDir folder;
        const QString path = folder.filePath(QStringLiteral("made.mp4"));
        Plan plan = small(path);
        plan.url = QStringLiteral("rtmp://127.0.0.1:%1/live/the-key").arg(freePort());
        Engine engine;
        engine.start(plan, nullptr);
        QVERIFY(reaches(engine, Status::Running));
        for (int index = 0; index < 12; ++index) {
            engine.push(flat(engine, 320, 240, 100, 128, 128), index);
            std::this_thread::sleep_for(std::chrono::milliseconds(33));
        }
        const Status during = engine.status();
        QCOMPARE(during.state, Status::Running);
        QVERIFY(during.streaming);
        QVERIFY(!during.connected);
        QVERIFY2(!during.streamProblem.isEmpty(), "it does not say what went wrong");
        QElapsedTimer timer;
        timer.start();
        engine.stop();
        engine.wait();
        QVERIFY2(timer.elapsed() < 1000, qPrintable(QString::number(timer.elapsed())));
        QCOMPARE(engine.status().state, Status::Finished);
        QCOMPARE(look(path).pictures, 12);
    }

    // The try-out that Capture runs in a process of its own
    void probeSaysWhetherAnEncoderWorks()
    {
        QString said;
        QCOMPARE(probe(small(QString()), &said), 0);
        QVERIFY2(said.contains(QStringLiteral("works")), qPrintable(said));
        Plan plan = small(QString());
        plan.encoder = "no-such-encoder";
        QCOMPARE(probe(plan, &said), 1);
        QVERIFY2(said.contains(QStringLiteral("no-such-encoder")), qPrintable(said));
    }
};

QTEST_GUILESS_MAIN(CaptureEncoderTest)
#include "tst_captureencoder.moc"
