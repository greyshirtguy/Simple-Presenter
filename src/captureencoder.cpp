#include "captureencoder.h"

#include "audiomix.h"

#include <QFileInfo>

extern "C" {
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/channel_layout.h>
#include <libavutil/hwcontext.h>
#include <libavutil/opt.h>
}

#include <sys/resource.h>
#include <sys/syscall.h>
#include <unistd.h>

#include <atomic>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <deque>
#include <mutex>
#include <thread>

namespace captureencoder {

namespace {

using Clock = std::chrono::steady_clock;

// A whole picture, which a viewer who joins, or a connection made again, can start from,
// every two seconds: what the streaming services ask for.
constexpr double kWholePictureEvery = 2.0;
// How many pictures may be waiting for the encoder before a new one is let go of: more
// than that and it is not a moment's lateness but an encoder that cannot keep up.
constexpr int kMostWaiting = 4;
// How much may be waiting for the network, in seconds, before it is let go of (see the
// header)
constexpr double kMostQueued = 5.0;
// How long a connection is given to be made, how long the network may take nothing
// before the connection is taken for lost, how long after that it is tried again, and
// how long a connection that is busy is given to finish when the capture is stopped
constexpr int kConnectPatienceMs = 10'000;
constexpr int kWritePatienceUs = 8'000'000;
constexpr int kRetryAfterMs = 3000;
constexpr int kStopPatienceMs = 2500;
// The sound: what a streaming service takes
constexpr int kSoundRate = 48000;
constexpr int kSoundChannels = 2;
// How far below the app's other threads the encoder runs (see the header)
constexpr int kNice = 5;

QString saidOf(int error)
{
    char text[AV_ERROR_MAX_STRING_SIZE] = {};
    av_strerror(error, text, sizeof text);
    return QString::fromUtf8(text);
}

qint64 nowMs()
{
    return std::chrono::duration_cast<std::chrono::milliseconds>(Clock::now().time_since_epoch()).count();
}

// The video encoder, and the pictures on their way into it.
struct VideoEncoder
{
    AVCodecContext *context = nullptr;
    // The graphics card, and the pictures of its own that it encodes from
    AVBufferRef *device = nullptr;
    AVBufferRef *cardPictures = nullptr;
    // The picture as it was handed over, described for the encoder
    AVFrame *plain = av_frame_alloc();
    // The one last sent in, to be sent again when the picture has not changed: the
    // graphics card's copy of it, or `plain`
    AVFrame *onCard = nullptr;
    bool sentOne = false;
    // The picture `plain` describes, which is kept until the next has come; and its
    // colour, taken apart, for an encoder that wants the two colour values each in a
    // plane of its own (x265)
    std::vector<uchar> picture;
    std::vector<uchar> apart;
    bool sideBySide = true;

    ~VideoEncoder()
    {
        av_frame_free(&onCard);
        av_frame_free(&plain);
        avcodec_free_context(&context);
        av_buffer_unref(&cardPictures);
        av_buffer_unref(&device);
    }

    // Answers with what went wrong, or nothing
    QString open(const Plan &plan)
    {
        const AVCodec *codec = avcodec_find_encoder_by_name(plan.encoder.constData());
        if (!codec)
            return QStringLiteral("this computer's FFmpeg has no encoder called %1").arg(QString::fromLatin1(plan.encoder));
        context = avcodec_alloc_context3(codec);
        const double rate = double(plan.rateNumerator) / qMax(1, plan.rateDenominator);
        context->width = plan.width;
        context->height = plan.height;
        context->time_base = {qMax(1, plan.rateDenominator), qMax(1, plan.rateNumerator)};
        context->framerate = {qMax(1, plan.rateNumerator), qMax(1, plan.rateDenominator)};
        context->gop_size = qMax(1, int(std::lround(rate * kWholePictureEvery)));
        // No picture made from one that comes after it: each goes out as soon as it is
        // compressed, and in the order it came.
        context->max_b_frames = 0;
        // What a file and a connection both want said once, at their start, and not in
        // every whole picture
        context->flags |= AV_CODEC_FLAG_GLOBAL_HEADER;
        // The colours as CaptureScreen's shader makes them (shaders/capture.frag): the
        // high-definition standard, in the range video is in
        context->color_range = AVCOL_RANGE_MPEG;
        context->color_primaries = AVCOL_PRI_BT709;
        context->color_trc = AVCOL_TRC_BT709;
        context->colorspace = AVCOL_SPC_BT709;
        context->chroma_sample_location = AVCHROMA_LOC_CENTER;

        AVDictionary *options = nullptr;
        if (plan.bitrate > 0) {
            // Held to, and not only on average: a second's worth at most kept back or
            // run ahead, which is what a connection of a known size needs
            context->bit_rate = plan.bitrate;
            context->rc_max_rate = plan.bitrate;
            context->rc_buffer_size = plan.bitrate;
        }
        const QByteArray name = plan.encoder;
        if (plan.hardware) {
            int error = av_hwdevice_ctx_create(&device, AV_HWDEVICE_TYPE_VAAPI, nullptr, nullptr, 0);
            if (error < 0)
                return QStringLiteral("the graphics card's encoder could not be reached (%1)").arg(saidOf(error));
            cardPictures = av_hwframe_ctx_alloc(device);
            auto *pictures = reinterpret_cast<AVHWFramesContext *>(cardPictures->data);
            pictures->format = AV_PIX_FMT_VAAPI;
            pictures->sw_format = AV_PIX_FMT_NV12;
            pictures->width = plan.width;
            pictures->height = plan.height;
            pictures->initial_pool_size = 16;
            error = av_hwframe_ctx_init(cardPictures);
            if (error < 0)
                return QStringLiteral("the graphics card would not take pictures of %1 by %2 to encode (%3)").arg(plan.width).arg(plan.height).arg(saidOf(error));
            context->pix_fmt = AV_PIX_FMT_VAAPI;
            context->hw_frames_ctx = av_buffer_ref(cardPictures);
            if (plan.bitrate <= 0) {
                av_dict_set(&options, "rc_mode", "CQP", 0);
                av_dict_set_int(&options, "qp", qBound(1, plan.quality, 51), 0);
            }
        } else {
            sideBySide = name != "libx265";
            context->pix_fmt = sideBySide ? AV_PIX_FMT_NV12 : AV_PIX_FMT_YUV420P;
            // One of the computer's threads is left for what draws
            context->thread_count = qBound(1, int(std::thread::hardware_concurrency()) - 1, 8);
            if (name == "libx264") {
                // The usual for a live stream, "veryfast", and nothing held back to look
                // ahead with; on a computer of four threads or fewer the next quicker,
                // which took a quarter less of the processor on the laptop this is made
                // on (a 1920 by 1080 picture all in movement, thirty a second: 64% of one
                // of its four threads against 47%) for a file a fiftieth bigger. (An
                // encoder asked for a whole picture, after a connection is made again,
                // gives one a viewer can start from.)
                av_dict_set(&options, "preset", std::thread::hardware_concurrency() <= 4 ? "superfast" : "veryfast", 0);
                av_dict_set(&options, "tune", "zerolatency", 0);
                av_dict_set(&options, "forced-idr", "1", 0);
                // (Its warnings, and not the page it writes about itself each time it
                // starts and stops)
                av_dict_set(&options, "x264-params", "log=1", 0);
            } else if (name == "libx265") {
                av_dict_set(&options, "preset", "ultrafast", 0);
                av_dict_set(&options, "tune", "zerolatency", 0);
                av_dict_set(&options, "x265-params", "log-level=error", 0);
            }
            if (plan.bitrate <= 0)
                av_dict_set_int(&options, "crf", qBound(1, plan.quality, 51), 0);
        }
        const int error = avcodec_open2(context, codec, &options);
        av_dict_free(&options);
        if (error < 0)
            return QStringLiteral("the encoder %1 would not start (%2)").arg(QString::fromLatin1(name), saidOf(error));
        return {};
    }

    // Sends a picture in as frame `index`. The picture it had before is handed back in
    // `given`, to be used again.
    int send(std::vector<uchar> &given, qint64 index, bool whole)
    {
        picture.swap(given);
        const int width = context->width;
        const int height = context->height;
        uchar *bytes = picture.data();
        plain->width = width;
        plain->height = height;
        plain->data[0] = bytes;
        plain->linesize[0] = width;
        if (sideBySide || onCardWanted()) {
            plain->format = AV_PIX_FMT_NV12;
            plain->data[1] = bytes + size_t(width) * height;
            plain->linesize[1] = width;
            plain->data[2] = nullptr;
            plain->linesize[2] = 0;
        } else {
            const int halfWidth = width / 2;
            const int halfHeight = height / 2;
            apart.resize(size_t(halfWidth) * halfHeight * 2);
            const uchar *both = bytes + size_t(width) * height;
            uchar *first = apart.data();
            uchar *second = apart.data() + size_t(halfWidth) * halfHeight;
            for (size_t at = 0; at < size_t(halfWidth) * halfHeight; ++at) {
                first[at] = both[2 * at];
                second[at] = both[2 * at + 1];
            }
            plain->format = AV_PIX_FMT_YUV420P;
            plain->data[1] = first;
            plain->linesize[1] = halfWidth;
            plain->data[2] = second;
            plain->linesize[2] = halfWidth;
        }
        if (onCardWanted()) {
            AVFrame *fresh = av_frame_alloc();
            int error = av_hwframe_get_buffer(cardPictures, fresh, 0);
            if (error >= 0)
                error = av_hwframe_transfer_data(fresh, plain, 0);
            if (error < 0) {
                av_frame_free(&fresh);
                return error;
            }
            av_frame_free(&onCard);
            onCard = fresh;
        }
        sentOne = true;
        return again(index, whole);
    }

    // Sends the last picture in again, as frame `index`
    int again(qint64 index, bool whole)
    {
        if (!sentOne)
            return 0;
        AVFrame *frame = onCardWanted() ? onCard : plain;
        frame->pts = index;
        frame->pict_type = whole ? AV_PICTURE_TYPE_I : AV_PICTURE_TYPE_NONE;
        return avcodec_send_frame(context, frame);
    }

    bool onCardWanted() const { return cardPictures != nullptr; }
};

// The sound's encoder: AAC, from the mixer's two channels.
struct SoundEncoder
{
    AVCodecContext *context = nullptr;
    AVFrame *frame = av_frame_alloc();
    std::vector<float> mixed;
    // How many frames of sound have gone in
    qint64 produced = 0;
    int stretch = 1024;

    ~SoundEncoder()
    {
        av_frame_free(&frame);
        avcodec_free_context(&context);
    }

    QString open(const Plan &plan)
    {
        const AVCodec *codec = avcodec_find_encoder(AV_CODEC_ID_AAC);
        if (!codec)
            return QStringLiteral("this computer's FFmpeg has no AAC encoder");
        context = avcodec_alloc_context3(codec);
        context->sample_fmt = AV_SAMPLE_FMT_FLTP;
        context->sample_rate = kSoundRate;
        av_channel_layout_default(&context->ch_layout, kSoundChannels);
        context->bit_rate = plan.soundBitrate > 0 ? plan.soundBitrate : 128'000;
        context->time_base = {1, kSoundRate};
        context->flags |= AV_CODEC_FLAG_GLOBAL_HEADER;
        const int error = avcodec_open2(context, codec, nullptr);
        if (error < 0)
            return QStringLiteral("the sound's encoder would not start (%1)").arg(saidOf(error));
        stretch = context->frame_size > 0 ? context->frame_size : 1024;
        frame->format = AV_SAMPLE_FMT_FLTP;
        frame->nb_samples = stretch;
        frame->sample_rate = kSoundRate;
        av_channel_layout_copy(&frame->ch_layout, &context->ch_layout);
        if (av_frame_get_buffer(frame, 0) < 0)
            return QStringLiteral("there was no memory for the sound");
        mixed.assign(size_t(stretch) * kSoundChannels, 0.0f);
        return {};
    }

    // The next stretch of the mixer's sound (or of silence) sent in
    int send(audiomix::Mixer *sound)
    {
        if (av_frame_make_writable(frame) < 0)
            return AVERROR(ENOMEM);
        if (sound)
            sound->mix(mixed.data(), stretch);
        else
            std::fill(mixed.begin(), mixed.end(), 0.0f);
        for (int channel = 0; channel < kSoundChannels; ++channel) {
            auto *out = reinterpret_cast<float *>(frame->data[channel]);
            for (int at = 0; at < stretch; ++at)
                out[at] = mixed[size_t(at) * kSoundChannels + channel];
        }
        frame->pts = produced;
        produced += stretch;
        return avcodec_send_frame(context, frame);
    }
};

// Somewhere the compressed video and sound go together: a file, or a connection.
struct Output
{
    AVFormatContext *context = nullptr;
    AVStream *video = nullptr;
    AVStream *sound = nullptr;
    bool begun = false;
    // When what it is doing is to be given up on (a time by nowMs), or 0 for never: a
    // connection that will not be made, or will not finish
    std::atomic<qint64> *giveUpAt = nullptr;

    static int givenUp(void *opaque)
    {
        const auto *output = static_cast<const Output *>(opaque);
        if (!output->giveUpAt)
            return 0;
        const qint64 at = output->giveUpAt->load(std::memory_order_relaxed);
        return at != 0 && nowMs() > at;
    }

    ~Output() { close(false); }

    QString open(const char *format, const QString &target, const AVCodecParameters *videoParameters, const AVCodecParameters *soundParameters,
                 AVDictionary **connectionOptions, AVDictionary **formatOptions)
    {
        const QByteArray where = target.toUtf8();
        int error = avformat_alloc_output_context2(&context, nullptr, format, where.constData());
        if (error < 0 || !context)
            return saidOf(error);
        context->interrupt_callback = {&Output::givenUp, this};
        video = avformat_new_stream(context, nullptr);
        sound = avformat_new_stream(context, nullptr);
        if (!video || !sound)
            return QStringLiteral("there was no memory for it");
        avcodec_parameters_copy(video->codecpar, videoParameters);
        avcodec_parameters_copy(sound->codecpar, soundParameters);
        // (How the container names each is the container's to say)
        video->codecpar->codec_tag = 0;
        sound->codecpar->codec_tag = 0;
        if (!(context->oformat->flags & AVFMT_NOFILE)) {
            error = avio_open2(&context->pb, where.constData(), AVIO_FLAG_WRITE, &context->interrupt_callback, connectionOptions);
            if (error < 0)
                return saidOf(error);
        }
        error = avformat_write_header(context, formatOptions);
        if (error < 0)
            return saidOf(error);
        begun = true;
        return {};
    }

    // Writes a packet, which is the caller's no longer, whose times are in `from`
    int write(AVPacket *packet, bool isVideo, AVRational from)
    {
        AVStream *stream = isVideo ? video : sound;
        av_packet_rescale_ts(packet, from, stream->time_base);
        packet->stream_index = stream->index;
        const int error = av_interleaved_write_frame(context, packet);
        av_packet_free(&packet);
        return error;
    }

    // How far it has got, in bytes (what it holds to write at once among them)
    qint64 bytes() const { return context && context->pb ? qint64(avio_tell(context->pb)) : 0; }

    // Finished with: completed first, if it is `whole` (a file made an ordinary one, a
    // connection told that this is the end)
    void close(bool whole)
    {
        if (!context)
            return;
        if (begun && whole)
            av_write_trailer(context);
        if (context->pb && !(context->oformat->flags & AVFMT_NOFILE))
            avio_closep(&context->pb);
        avformat_free_context(context);
        context = nullptr;
        begun = false;
    }
};

} // namespace

struct Engine::Private
{
    Plan plan;
    audiomix::Mixer *sound = nullptr;
    std::thread encoderThread;
    std::thread senderThread;
    Clock::time_point began;

    // From the thread that draws to the encoder's
    struct Job
    {
        std::vector<uchar> picture;
        qint64 index = 0;
    };
    std::mutex jobsLock;
    std::condition_variable jobsWake;
    std::deque<Job> jobs;
    std::vector<std::vector<uchar>> spare;
    std::atomic<bool> stopAsked {false};
    std::atomic<bool> everStarted {false};
    std::atomic<bool> done {false};

    // How it is going
    std::atomic<int> state {Status::Idle};
    std::mutex textLock;
    QString problem;
    QString streamProblem;
    QString fileProblem;
    std::atomic<qint64> frames {0};
    std::atomic<qint64> dropped {0};
    std::atomic<qint64> lastDroppedMs {-1};
    std::atomic<qint64> sent {0};
    std::atomic<qint64> written {0};
    std::atomic<qint64> ranMs {0};
    std::atomic<qint64> beganAt {-1};
    std::atomic<bool> running {false};
    std::atomic<bool> connected {false};
    // A whole picture is wanted next, for a connection that is starting again
    std::atomic<bool> wholeWanted {false};

    // From the encoder to the sender
    struct Queued
    {
        AVPacket *packet = nullptr;
        bool video = false;
    };
    std::mutex lineLock;
    std::condition_variable lineWake;
    std::deque<Queued> line;
    std::atomic<bool> senderStop {false};
    // The line was emptied: nothing is sent until the next whole picture
    std::atomic<bool> lineBroken {false};
    std::atomic<qint64> senderGiveUpAt {0};
    AVCodecParameters *videoParameters = nullptr;
    AVCodecParameters *soundParameters = nullptr;
    AVRational videoBase {1, 30};
    AVRational soundBase {1, kSoundRate};

    ~Private()
    {
        avcodec_parameters_free(&videoParameters);
        avcodec_parameters_free(&soundParameters);
        for (Queued &queued : line)
            av_packet_free(&queued.packet);
    }

    void fail(const QString &why)
    {
        {
            std::lock_guard lock(textLock);
            if (problem.isEmpty())
                problem = why;
        }
        state.store(Status::Failed, std::memory_order_relaxed);
    }

    void countDropped(qint64 count)
    {
        if (count <= 0)
            return;
        dropped.fetch_add(count, std::memory_order_relaxed);
        lastDroppedMs.store(nowMs(), std::memory_order_relaxed);
    }

    void recycle(std::vector<uchar> &&picture)
    {
        if (picture.empty())
            return;
        std::lock_guard lock(jobsLock);
        if (spare.size() < 6)
            spare.push_back(std::move(picture));
    }

    // A copy of a compressed packet put in the line for the sender, if there is a
    // connection to send it down
    void toSender(const AVPacket *packet, bool video)
    {
        if (!connected.load(std::memory_order_relaxed))
            return;
        AVPacket *copy = av_packet_clone(packet);
        if (!copy)
            return;
        const double rate = double(plan.rateNumerator) / qMax(1, plan.rateDenominator);
        const size_t most = size_t((rate + double(kSoundRate) / 1024) * kMostQueued);
        std::unique_lock lock(lineLock);
        line.push_back({copy, video});
        if (line.size() > most) {
            qint64 pictures = 0;
            for (Queued &queued : line) {
                pictures += queued.video ? 1 : 0;
                av_packet_free(&queued.packet);
            }
            line.clear();
            lineBroken.store(true, std::memory_order_relaxed);
            wholeWanted.store(true, std::memory_order_relaxed);
            lock.unlock();
            countDropped(pictures);
            return;
        }
        lock.unlock();
        lineWake.notify_one();
    }

    void run();
    void send();
};

// The encoder's thread: see the header.
void Engine::Private::run()
{
    setpriority(PRIO_PROCESS, id_t(syscall(SYS_gettid)), kNice);

    VideoEncoder video;
    SoundEncoder audio;
    Output file;
    AVPacket *packet = av_packet_alloc();
    bool filing = !plan.file.isEmpty();
    const bool streaming = !plan.url.isEmpty();

    QString error = video.open(plan);
    if (error.isEmpty())
        error = audio.open(plan);
    if (error.isEmpty()) {
        videoParameters = avcodec_parameters_alloc();
        soundParameters = avcodec_parameters_alloc();
        avcodec_parameters_from_context(videoParameters, video.context);
        avcodec_parameters_from_context(soundParameters, audio.context);
        videoBase = video.context->time_base;
        soundBase = audio.context->time_base;
    }
    if (error.isEmpty() && filing) {
        // In pieces as it goes, so that what there is of it can be read whatever happens
        // to the app, and made an ordinary file at the end (see the header). An FFmpeg
        // too old to know of that writes pieces and leaves them so.
        QString refused;
        for (const char *flags : {"hybrid_fragmented+frag_keyframe", "frag_keyframe+empty_moov+default_base_moof"}) {
            AVDictionary *options = nullptr;
            av_dict_set(&options, "movflags", flags, 0);
            refused = file.open(plan.container.constData(), plan.file, videoParameters, soundParameters, nullptr, &options);
            av_dict_free(&options);
            if (refused.isEmpty())
                break;
            file.close(false);
        }
        if (!refused.isEmpty())
            error = QStringLiteral("the file could not be started (%1)").arg(refused);
    }
    const bool opened = error.isEmpty();
    if (!opened) {
        filing = false;
        fail(error);
    } else {
        if (streaming)
            senderThread = std::thread([this] { send(); });
        began = Clock::now();
        beganAt.store(std::chrono::duration_cast<std::chrono::nanoseconds>(began.time_since_epoch()).count(), std::memory_order_relaxed);
        running.store(true, std::memory_order_relaxed);
        state.store(Status::Running, std::memory_order_relaxed);
    }

    // What an encoder has ready, to the file and to the sender's line
    const auto drain = [&](AVCodecContext *context, bool isVideo) {
        while (avcodec_receive_packet(context, packet) == 0) {
            // (A picture lasts a frame, which not every encoder says)
            if (isVideo && packet->duration <= 0)
                packet->duration = 1;
            if (filing) {
                AVPacket *copy = av_packet_clone(packet);
                const int refused = copy ? file.write(copy, isVideo, isVideo ? videoBase : soundBase) : AVERROR(ENOMEM);
                written.store(qMax(written.load(std::memory_order_relaxed), file.bytes()), std::memory_order_relaxed);
                if (refused < 0) {
                    filing = false;
                    {
                        std::lock_guard lock(textLock);
                        fileProblem = QStringLiteral("the file could not be written to (%1)").arg(saidOf(refused));
                    }
                    file.close(true);
                    // With nowhere else for it to go, that is the end of it
                    if (!streaming)
                        fail(QStringLiteral("the file could not be written to (%1)").arg(saidOf(refused)));
                }
            }
            if (streaming)
                toSender(packet, isVideo);
            av_packet_unref(packet);
        }
    };

    qint64 lastIndex = -1;
    while (state.load(std::memory_order_relaxed) == Status::Running) {
        std::deque<Job> taken;
        {
            std::unique_lock lock(jobsLock);
            jobsWake.wait_for(lock, std::chrono::milliseconds(5), [this] { return !jobs.empty() || stopAsked.load(std::memory_order_relaxed); });
            taken.swap(jobs);
        }
        const bool stopping = stopAsked.load(std::memory_order_relaxed);
        for (Job &job : taken) {
            if (job.index <= lastIndex) {
                recycle(std::move(job.picture));
                continue;
            }
            const bool whole = wholeWanted.exchange(false, std::memory_order_relaxed);
            int refused = 0;
            if (job.picture.empty()) {
                refused = video.again(job.index, whole);
            } else {
                refused = video.send(job.picture, job.index, whole);
                recycle(std::move(job.picture));
            }
            if (refused < 0) {
                fail(QStringLiteral("the encoder stopped taking pictures (%1)").arg(saidOf(refused)));
                break;
            }
            lastIndex = job.index;
            frames.fetch_add(1, std::memory_order_relaxed);
            drain(video.context, true);
            if (plan.holdUpMs > 0)
                std::this_thread::sleep_for(std::chrono::milliseconds(plan.holdUpMs));
        }
        // The sound that is due: all there has been time for, less how late it is read
        const double elapsed = std::chrono::duration<double>(Clock::now() - began).count();
        ranMs.store(qint64(elapsed * 1000), std::memory_order_relaxed);
        const qint64 due = qint64((elapsed - plan.soundDelay) * kSoundRate);
        while (audio.produced + audio.stretch <= due && state.load(std::memory_order_relaxed) == Status::Running) {
            if (audio.send(sound) < 0) {
                fail(QStringLiteral("the sound's encoder stopped taking sound"));
                break;
            }
            drain(audio.context, false);
        }
        if (stopping)
            break;
    }
    running.store(false, std::memory_order_relaxed);

    // What the encoders still hold, and the end of the file
    if (opened) {
        avcodec_send_frame(video.context, nullptr);
        drain(video.context, true);
        avcodec_send_frame(audio.context, nullptr);
        drain(audio.context, false);
    }
    file.close(true);
    if (opened && !plan.file.isEmpty())
        written.store(QFileInfo(plan.file).size(), std::memory_order_relaxed);
    av_packet_free(&packet);

    if (senderThread.joinable()) {
        senderGiveUpAt.store(nowMs() + kStopPatienceMs, std::memory_order_relaxed);
        senderStop.store(true, std::memory_order_relaxed);
        lineWake.notify_all();
        senderThread.join();
    }
    int was = Status::Running;
    state.compare_exchange_strong(was, Status::Finished, std::memory_order_relaxed);
    done.store(true, std::memory_order_relaxed);
}

// The sender's thread: see the header.
void Engine::Private::send()
{
    qint64 sentBefore = 0;
    const auto waitToRetry = [this] {
        std::unique_lock lock(lineLock);
        lineWake.wait_for(lock, std::chrono::milliseconds(kRetryAfterMs), [this] { return senderStop.load(std::memory_order_relaxed); });
    };
    while (!senderStop.load(std::memory_order_relaxed)) {
        Output out;
        out.giveUpAt = &senderGiveUpAt;
        AVDictionary *options = nullptr;
        av_dict_set_int(&options, "rw_timeout", kWritePatienceUs, 0);
        senderGiveUpAt.store(nowMs() + kConnectPatienceMs, std::memory_order_relaxed);
        // (A connection cannot be gone back along to write its length at its start, as a
        // file's is: FLV is told not to try)
        AVDictionary *formatOptions = nullptr;
        av_dict_set(&formatOptions, "flvflags", "no_duration_filesize", 0);
        const QString refused = out.open("flv", plan.url, videoParameters, soundParameters, &options, &formatOptions);
        av_dict_free(&options);
        av_dict_free(&formatOptions);
        if (!senderStop.load(std::memory_order_relaxed))
            senderGiveUpAt.store(0, std::memory_order_relaxed);
        if (!refused.isEmpty()) {
            {
                std::lock_guard lock(textLock);
                streamProblem = refused;
            }
            out.close(false);
            waitToRetry();
            continue;
        }
        {
            std::lock_guard lock(textLock);
            streamProblem.clear();
        }
        // It starts at a whole picture, which the encoder is asked for now, and its times
        // are counted from that picture.
        bool wholeNeeded = true;
        qint64 startsAt = AV_NOPTS_VALUE;
        lineBroken.store(false, std::memory_order_relaxed);
        wholeWanted.store(true, std::memory_order_relaxed);
        connected.store(true, std::memory_order_relaxed);

        bool lost = false;
        while (!lost) {
            Queued next;
            {
                std::unique_lock lock(lineLock);
                lineWake.wait_for(lock, std::chrono::milliseconds(100),
                                  [this] { return !line.empty() || senderStop.load(std::memory_order_relaxed); });
                if (line.empty()) {
                    if (senderStop.load(std::memory_order_relaxed))
                        break;
                    continue;
                }
                next = line.front();
                line.pop_front();
            }
            if (lineBroken.exchange(false, std::memory_order_relaxed))
                wholeNeeded = true;
            const AVRational base = next.video ? videoBase : soundBase;
            if (wholeNeeded) {
                if (!next.video || !(next.packet->flags & AV_PKT_FLAG_KEY)) {
                    av_packet_free(&next.packet);
                    continue;
                }
                wholeNeeded = false;
                if (startsAt == AV_NOPTS_VALUE)
                    startsAt = av_rescale_q(next.packet->dts, base, AV_TIME_BASE_Q);
            }
            const qint64 shift = av_rescale_q(startsAt, AV_TIME_BASE_Q, base);
            next.packet->pts -= shift;
            next.packet->dts -= shift;
            // (Sound from before the picture it starts at)
            if (next.packet->dts < 0) {
                av_packet_free(&next.packet);
                continue;
            }
            const int error = out.write(next.packet, next.video, base);
            sent.store(sentBefore + out.bytes(), std::memory_order_relaxed);
            if (error < 0) {
                std::lock_guard lock(textLock);
                streamProblem = saidOf(error);
                lost = true;
            }
        }
        connected.store(false, std::memory_order_relaxed);
        sentBefore += out.bytes();
        out.close(!lost);
        {
            // What was waiting for a connection that has gone is not kept for the next
            std::lock_guard lock(lineLock);
            for (Queued &queued : line)
                av_packet_free(&queued.packet);
            line.clear();
        }
        if (lost)
            waitToRetry();
    }
}

Engine::Engine()
    : d(std::make_unique<Private>())
{
}

Engine::~Engine()
{
    stop();
    wait();
}

void Engine::start(const Plan &plan, audiomix::Mixer *sound)
{
    if (d->everStarted.exchange(true))
        return;
    d->plan = plan;
    d->sound = sound;
    // FFmpeg's libraries write what they are doing to the terminal: an encoder's
    // description of itself as it starts, its averages as it stops. Where nobody has
    // asked for more than the usual (as Qt does when it is told to, for its players),
    // only their warnings are wanted from here on.
    if (av_log_get_level() == AV_LOG_INFO)
        av_log_set_level(AV_LOG_WARNING);
    d->state.store(Status::Starting, std::memory_order_relaxed);
    d->encoderThread = std::thread([this] { d->run(); });
}

std::vector<uchar> Engine::take()
{
    const size_t bytes = pictureBytes(d->plan.width, d->plan.height);
    {
        std::lock_guard lock(d->jobsLock);
        if (!d->spare.empty()) {
            std::vector<uchar> picture = std::move(d->spare.back());
            d->spare.pop_back();
            picture.resize(bytes);
            return picture;
        }
    }
    return std::vector<uchar>(bytes);
}

void Engine::push(std::vector<uchar> &&picture, qint64 index)
{
    {
        std::unique_lock lock(d->jobsLock);
        if (d->state.load(std::memory_order_relaxed) == Status::Running && int(d->jobs.size()) < kMostWaiting) {
            d->jobs.push_back({std::move(picture), index});
            lock.unlock();
            d->jobsWake.notify_one();
            return;
        }
        if (d->spare.size() < 6)
            d->spare.push_back(std::move(picture));
    }
    if (d->state.load(std::memory_order_relaxed) == Status::Running)
        d->countDropped(1);
}

void Engine::repeat(qint64 index)
{
    if (d->state.load(std::memory_order_relaxed) != Status::Running)
        return;
    {
        std::unique_lock lock(d->jobsLock);
        if (int(d->jobs.size()) < kMostWaiting) {
            d->jobs.push_back({{}, index});
            lock.unlock();
            d->jobsWake.notify_one();
            return;
        }
    }
    d->countDropped(1);
}

void Engine::stop()
{
    d->stopAsked.store(true, std::memory_order_relaxed);
    d->jobsWake.notify_all();
}

bool Engine::finished() const
{
    return !d->everStarted.load(std::memory_order_relaxed) || d->done.load(std::memory_order_relaxed);
}

void Engine::wait()
{
    if (d->encoderThread.joinable())
        d->encoderThread.join();
}

Status Engine::status() const
{
    Status status;
    status.state = Status::State(d->state.load(std::memory_order_relaxed));
    {
        std::lock_guard lock(d->textLock);
        status.problem = d->problem;
        status.streamProblem = d->streamProblem;
        status.fileProblem = d->fileProblem;
    }
    status.streaming = !d->plan.url.isEmpty();
    status.connected = d->connected.load(std::memory_order_relaxed);
    status.frames = d->frames.load(std::memory_order_relaxed);
    status.dropped = d->dropped.load(std::memory_order_relaxed);
    const qint64 last = d->lastDroppedMs.load(std::memory_order_relaxed);
    status.sinceDropped = last < 0 ? -1 : double(nowMs() - last) / 1000;
    status.seconds = d->running.load(std::memory_order_relaxed) ? std::chrono::duration<double>(Clock::now() - d->began).count()
                                                                : double(d->ranMs.load(std::memory_order_relaxed)) / 1000;
    status.sent = d->sent.load(std::memory_order_relaxed);
    status.written = d->written.load(std::memory_order_relaxed);
    return status;
}

qint64 Engine::beganAt() const
{
    return d->beganAt.load(std::memory_order_relaxed);
}

QStringList probeArguments(const Plan &plan)
{
    return {QStringLiteral("--capture-probe"), QString::fromLatin1(plan.encoder), QString::number(plan.hardware ? 1 : 0), QString::number(plan.width),
            QString::number(plan.height), QString::number(plan.rateNumerator), QString::number(plan.rateDenominator), QString::number(plan.bitrate),
            QString::number(plan.quality)};
}

bool isProbe(int argc, char *argv[])
{
    return argc == 10 && qstrcmp(argv[1], "--capture-probe") == 0;
}

int runProbe(int argc, char *argv[])
{
    if (!isProbe(argc, argv))
        return 2;
    Plan plan;
    plan.encoder = argv[2];
    plan.hardware = qstrcmp(argv[3], "1") == 0;
    plan.width = atoi(argv[4]);
    plan.height = atoi(argv[5]);
    plan.rateNumerator = atoi(argv[6]);
    plan.rateDenominator = atoi(argv[7]);
    plan.bitrate = atoi(argv[8]);
    plan.quality = atoi(argv[9]);
    // (Only what went wrong is wanted of FFmpeg here, and that is said below)
    av_log_set_level(AV_LOG_QUIET);
    QString said;
    const int result = probe(plan, &said);
    fprintf(stdout, "%s\n", qPrintable(said));
    fflush(stdout);
    return result;
}

int probe(const Plan &plan, QString *said)
{
    VideoEncoder video;
    const QString refused = video.open(plan);
    if (!refused.isEmpty()) {
        *said = refused;
        return 1;
    }
    AVPacket *packet = av_packet_alloc();
    int came = 0;
    int error = 0;
    for (int index = 0; index < 3 && error >= 0; ++index) {
        // (A grey picture: every value in the middle)
        std::vector<uchar> picture(pictureBytes(plan.width, plan.height), 128);
        error = video.send(picture, index, false);
        while (error >= 0 && avcodec_receive_packet(video.context, packet) == 0) {
            ++came;
            av_packet_unref(packet);
        }
    }
    if (error >= 0) {
        avcodec_send_frame(video.context, nullptr);
        while (avcodec_receive_packet(video.context, packet) == 0) {
            ++came;
            av_packet_unref(packet);
        }
    }
    av_packet_free(&packet);
    if (error < 0) {
        *said = QStringLiteral("the encoder %1 would not take a picture (%2)").arg(QString::fromLatin1(plan.encoder), saidOf(error));
        return 1;
    }
    if (came == 0) {
        *said = QStringLiteral("the encoder %1 gave nothing back").arg(QString::fromLatin1(plan.encoder));
        return 1;
    }
    *said = QStringLiteral("the encoder %1 works").arg(QString::fromLatin1(plan.encoder));
    return 0;
}

}
