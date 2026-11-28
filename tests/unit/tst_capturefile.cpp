// A workspace's capture settings in ProPresenter's set-up file (src/capturefile.h): a
// file as ProPresenter 7 writes it read (the shape of the maintainer's own: one stream
// to a file, the active preset an unnamed copy of it, the sound routed by two entries);
// a workspace whose file says nothing of a capture; each kind of change, with everything
// the change is not about still there exactly as it was, and a change that changes
// nothing writing nothing; the destinations kept, taken out and put in; where a file is
// saved; the sound's routing changed and changed back; presets saved, chosen, replaced
// and removed; and a file that cannot be read left alone.

#include "capturefile.h"

#include "proworkspace.pb.h"

#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QTest>

using namespace capturefile;
using capturesettings::Settings;
using Stream = rv::data::Recording::Stream;

namespace {

rv::data::ProPresenterWorkspace fileOf(const QString &workspace)
{
    rv::data::ProPresenterWorkspace document;
    QFile file(workspace + QStringLiteral("/Configuration/Workspace"));
    if (file.open(QIODevice::ReadOnly)) {
        const QByteArray bytes = file.readAll();
        document.ParseFromArray(bytes.constData(), int(bytes.size()));
    }
    return document;
}

QByteArray bytesOf(const QString &workspace)
{
    QFile file(workspace + QStringLiteral("/Configuration/Workspace"));
    return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
}

void put(const QString &workspace, const rv::data::ProPresenterWorkspace &document)
{
    QDir().mkpath(workspace + QStringLiteral("/Configuration"));
    QFile file(workspace + QStringLiteral("/Configuration/Workspace"));
    QVERIFY(file.open(QIODevice::WriteOnly));
    const std::string bytes = document.SerializeAsString();
    file.write(bytes.data(), qint64(bytes.size()));
}

// A set-up file as ProPresenter might have written it: a good deal that is nothing to
// do with a capture, and the capture's settings as the header describes them
rv::data::ProPresenterWorkspace proPresenters()
{
    rv::data::ProPresenterWorkspace document;
    auto *sound = document.mutable_digital_audio_setup();
    for (int bus = 1; bus <= 4; ++bus)
        sound->add_buses()->set_name("Pro Channel " + std::to_string(bus));
    auto *screen = document.add_pro_screens();
    screen->set_name("Main Hall");
    screen->mutable_uuid()->set_string("AAAA");
    document.set_selected_library_name("Songs");
    document.set_audio_input_transition_time(1);

    auto *settings = document.mutable_record_settings();
    auto *stream = settings->add_streams();
    stream->mutable_id()->set_string("STREAM-1");
    stream->mutable_output_screen();
    auto *encoder = stream->mutable_encoder();
    encoder->set_codec(Stream::CODEC_H264);
    encoder->set_video_width(1920);
    encoder->set_video_height(1080);
    encoder->set_framerate(Stream::FRAME_RATE_60);
    encoder->set_video_bitrate(10'000'000);
    encoder->set_audio_bitrate(128'000);
    auto *disk = stream->add_destinations()->mutable_disk();
    disk->mutable_location()->set_platform(rv::data::URL::PLATFORM_MACOS);
    disk->set_container(Stream::CONTAINER_MP4);
    // (The second of the capture's channels first, as that file has them)
    auto *right = stream->add_audio_map();
    right->set_channel_index(1);
    right->add_mapped_indices(1);
    auto *left = stream->add_audio_map();
    left->add_mapped_indices(0);
    stream->set_isaudiocustommapped(true);
    auto *active = settings->mutable_active_preset();
    active->mutable_id()->set_string("ACTIVE-1");
    active->add_streams()->CopyFrom(*stream);
    return document;
}

// Everything of a set-up file but its capture settings
std::string restOf(rv::data::ProPresenterWorkspace document)
{
    document.clear_record_settings();
    return document.SerializeAsString();
}

}

class CaptureFileTest : public QObject
{
    Q_OBJECT

private slots:
    void aFileThatSaysNothingOfACapture()
    {
        QTemporaryDir folder;
        const Document read = capturefile::read(folder.path());
        QCOMPARE(read.error, QString());
        QVERIFY(!read.fromFile);
        QVERIFY(read.settings == Settings());
        QVERIFY(read.presets.isEmpty());
        // ProPresenter's own starting ones, as the maintainer's file has them
        QCOMPARE(read.settings.destination, int(capturesettings::Disk));
        QCOMPARE(capturesettings::encodingName(read.settings.encoder), QStringLiteral("1080p60 (10 Mbps)"));
        QCOMPARE(read.settings.container, int(capturesettings::Mp4));
        // Nothing was written by reading
        QVERIFY(!QFile::exists(folder.filePath(QStringLiteral("Configuration/Workspace"))));
    }

    void proPresentersIsRead()
    {
        QTemporaryDir folder;
        put(folder.path(), proPresenters());
        const Document read = capturefile::read(folder.path());
        QCOMPARE(read.error, QString());
        QVERIFY(read.fromFile);
        const Settings &settings = read.settings;
        QCOMPARE(settings.screenId, QString());
        QCOMPARE(settings.destination, int(capturesettings::Disk));
        QVERIFY(!settings.saveLocal);
        QCOMPARE(settings.container, int(capturesettings::Mp4));
        // A folder of a Mac's, which says nowhere: nowhere said
        QVERIFY(settings.folder == capturesettings::Folder());
        QCOMPARE(settings.encoder.codec, int(capturesettings::H264));
        QCOMPARE(settings.encoder.width, 1920);
        QCOMPARE(settings.encoder.height, 1080);
        QCOMPARE(settings.encoder.rate, 7);
        QCOMPARE(settings.encoder.videoBitrate, 10'000'000);
        QCOMPARE(settings.encoder.soundBitrate, 128'000);
        QVERIFY(settings.soundCustom);
        QCOMPARE(settings.soundRoutes, (audiorouting::Routes {{0}, {1}}));
        QVERIFY(read.presets.isEmpty());
        // The active preset has no name: "No Preset"
        QCOMPARE(read.activePreset, QString());
    }

    // What is written is what was changed, and the rest of the file is as it was
    void aChangeChangesOnlyWhatItIsAbout()
    {
        QTemporaryDir folder;
        put(folder.path(), proPresenters());
        const QByteArray before = bytesOf(folder.path());

        // The same settings: nothing is written at all
        Settings settings = capturefile::read(folder.path()).settings;
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        QCOMPARE(bytesOf(folder.path()), before);

        // The source, and the encoder
        settings.screenId = QStringLiteral("AAAA");
        settings.screenName = QStringLiteral("Main Hall");
        settings.encoder.height = 720;
        settings.encoder.width = 1280;
        settings.encoder.rate = 4;
        settings.encoder.videoBitrate = 4'000'000;
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        QVERIFY(capturefile::read(folder.path()).settings == settings);

        rv::data::ProPresenterWorkspace wanted = proPresenters();
        auto *stream = wanted.mutable_record_settings()->mutable_streams(0);
        stream->mutable_output_screen()->mutable_screen_id()->set_string("AAAA");
        stream->mutable_output_screen()->set_screen_name("Main Hall");
        stream->mutable_encoder()->set_video_width(1280);
        stream->mutable_encoder()->set_video_height(720);
        stream->mutable_encoder()->set_framerate(Stream::FRAME_RATE_30);
        stream->mutable_encoder()->set_video_bitrate(4'000'000);
        // (The active preset is ProPresenter's copy of the stream, under the id it had)
        wanted.mutable_record_settings()->mutable_active_preset()->mutable_streams(0)->CopyFrom(*stream);
        QCOMPARE(fileOf(folder.path()).SerializeAsString(), wanted.SerializeAsString());
    }

    void destinations()
    {
        QTemporaryDir folder;
        put(folder.path(), proPresenters());
        Settings settings = capturefile::read(folder.path()).settings;

        // To a server: the file's entry is taken out, since ProPresenter would write to it
        settings.destination = capturesettings::Rtmp;
        settings.address = QStringLiteral("rtmp://a.example.com/live2");
        settings.key = QStringLiteral("abcd-1234");
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &stream = file.record_settings().streams(0);
            QCOMPARE(stream.destinations_size(), 1);
            QVERIFY(stream.destinations(0).has_rtmp());
            QCOMPARE(stream.destinations(0).rtmp().address(), std::string("rtmp://a.example.com/live2"));
            QCOMPARE(stream.destinations(0).rtmp().key(), std::string("abcd-1234"));
            QVERIFY(capturefile::read(folder.path()).settings == settings);
        }
        // A copy saved as well: a file's entry after the server's
        settings.saveLocal = true;
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &stream = file.record_settings().streams(0);
            QCOMPARE(stream.destinations_size(), 2);
            QVERIFY(stream.destinations(0).has_rtmp());
            QVERIFY(stream.destinations(1).has_disk());
            QCOMPARE(stream.destinations(1).disk().container(), Stream::CONTAINER_MP4);
            QVERIFY(capturefile::read(folder.path()).settings == settings);
        }
        // Back to a file alone: the server's entry is taken out, the file's kept
        settings.destination = capturesettings::Disk;
        settings.container = capturesettings::Mov;
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &stream = file.record_settings().streams(0);
            QCOMPARE(stream.destinations_size(), 1);
            QVERIFY(stream.destinations(0).has_disk());
            QCOMPARE(stream.destinations(0).disk().container(), Stream::CONTAINER_MOV);
            const Settings back = capturefile::read(folder.path()).settings;
            QCOMPARE(back.destination, int(capturesettings::Disk));
            QCOMPARE(back.address, QString());
            QCOMPARE(back.key, QString());
        }
        // Whatever else the file holds is as it was through all of that
        QCOMPARE(restOf(fileOf(folder.path())), restOf(proPresenters()));
    }

    // A file's entry that is kept keeps ProPresenter's own reference to its folder until
    // another folder is chosen
    void whereAFileIsSaved()
    {
        QTemporaryDir folder;
        put(folder.path(), proPresenters());
        Settings settings = capturefile::read(folder.path()).settings;
        settings.container = capturesettings::Mov;
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &disk = file.record_settings().streams(0).destinations(0).disk();
            QCOMPARE(disk.location().platform(), rv::data::URL::PLATFORM_MACOS);
            QVERIFY(!disk.location().has_local());
        }
        settings.folder = {QStringLiteral("documents"), {}};
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &disk = file.record_settings().streams(0).destinations(0).disk();
            QCOMPARE(disk.location().local().root(), rv::data::URL::LocalRelativePath::ROOT_USER_DOCUMENTS);
            QCOMPARE(disk.location().local().path(), std::string());
            QVERIFY(capturefile::read(folder.path()).settings.folder == settings.folder);
        }
        // Another folder, which is here
        QTemporaryDir other;
        settings.folder = {QStringLiteral("other"), QDir::cleanPath(other.path())};
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        QVERIFY(capturefile::read(folder.path()).settings.folder == settings.folder);
        for (const char *kind : {"desktop", "videos"}) {
            settings.folder = {QString::fromLatin1(kind), {}};
            QCOMPARE(capturefile::write(folder.path(), settings), QString());
            QVERIFY(capturefile::read(folder.path()).settings.folder == settings.folder);
        }
    }

    // The sound's routing: changed, it is written where the file has each channel; and
    // changed back, the file is byte for byte what it was
    void theSoundsRouting()
    {
        QTemporaryDir folder;
        put(folder.path(), proPresenters());
        const QByteArray before = bytesOf(folder.path());
        Settings settings = capturefile::read(folder.path()).settings;
        const Settings original = settings;

        // The app's third and fourth channels to both of the capture's as well
        settings.soundRoutes = {{0}, {1}, {0, 1}, {0, 1}};
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &stream = file.record_settings().streams(0);
            QCOMPARE(stream.audio_map_size(), 2);
            QCOMPARE(stream.audio_map(0).channel_index(), 1u);
            QCOMPARE(stream.audio_map(0).mapped_indices_size(), 3);
            QCOMPARE(stream.audio_map(0).mapped_indices(0), 1u);
            QCOMPARE(stream.audio_map(0).mapped_indices(1), 2u);
            QCOMPARE(stream.audio_map(0).mapped_indices(2), 3u);
            QCOMPARE(stream.audio_map(1).channel_index(), 0u);
            QCOMPARE(stream.audio_map(1).mapped_indices_size(), 3);
            QVERIFY(capturefile::read(folder.path()).settings == settings);
        }
        // (The same routing with an empty end to its list is the same routing)
        settings.soundRoutes = {{0}, {1}, {0, 1}, {0, 1}, {}, {}};
        const QByteArray changed = bytesOf(folder.path());
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        QCOMPARE(bytesOf(folder.path()), changed);

        QCOMPARE(capturefile::write(folder.path(), original), QString());
        QCOMPARE(bytesOf(folder.path()), before);

        // Auto: the file says the routing is not its own, and keeps what it had
        settings = original;
        settings.soundCustom = false;
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &stream = file.record_settings().streams(0);
            QVERIFY(!stream.isaudiocustommapped());
            QCOMPARE(stream.audio_map_size(), 2);
            QVERIFY(!capturefile::read(folder.path()).settings.soundCustom);
        }
        // A capture with no routing in its file at all, given one
        rv::data::ProPresenterWorkspace bare = proPresenters();
        bare.mutable_record_settings()->mutable_streams(0)->clear_audio_map();
        bare.mutable_record_settings()->mutable_streams(0)->set_isaudiocustommapped(false);
        put(folder.path(), bare);
        settings = capturefile::read(folder.path()).settings;
        QVERIFY(!settings.soundCustom);
        settings.soundCustom = true;
        settings.soundRoutes = {{1}, {0}};
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &stream = file.record_settings().streams(0);
            QVERIFY(stream.isaudiocustommapped());
            QCOMPARE(stream.audio_map_size(), 2);
            QCOMPARE(stream.audio_map(0).channel_index(), 0u);
            QCOMPARE(stream.audio_map(0).mapped_indices(0), 1u);
            QCOMPARE(stream.audio_map(1).channel_index(), 1u);
            QCOMPARE(stream.audio_map(1).mapped_indices(0), 0u);
        }
    }

    void presets()
    {
        QTemporaryDir folder;
        put(folder.path(), proPresenters());
        QVERIFY(!capturefile::savePreset(folder.path(), QStringLiteral("   ")).isEmpty());
        QVERIFY(!capturefile::choosePreset(folder.path(), QStringLiteral("no such")).isEmpty());
        QVERIFY(!capturefile::removePreset(folder.path(), QStringLiteral("no such")).isEmpty());

        // Saved as it is: a preset of that name, a copy of the stream, and the active one
        QCOMPARE(capturefile::savePreset(folder.path(), QStringLiteral(" To a file ")), QString());
        Document read = capturefile::read(folder.path());
        QCOMPARE(read.presets.size(), 1);
        QCOMPARE(read.presets[0].name, QStringLiteral("To a file"));
        QVERIFY(!read.presets[0].id.isEmpty());
        QVERIFY(read.presets[0].settings == read.settings);
        QCOMPARE(read.activePreset, read.presets[0].id);
        const QString toFile = read.presets[0].id;
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &settings = file.record_settings();
            QCOMPARE(settings.active_preset().name(), std::string("To a file"));
            QCOMPARE(settings.presets(0).streams(0).SerializeAsString(), settings.streams(0).SerializeAsString());
        }

        // A setting changed: "No Preset" again, and the preset as it was saved
        Settings stream = read.settings;
        stream.destination = capturesettings::Rtmp;
        stream.address = QStringLiteral("rtmps://live.example.com/app");
        stream.key = QStringLiteral("k-1");
        QCOMPARE(capturefile::write(folder.path(), stream), QString());
        read = capturefile::read(folder.path());
        QCOMPARE(read.activePreset, QString());
        QCOMPARE(read.presets.size(), 1);
        QCOMPARE(read.presets[0].settings.destination, int(capturesettings::Disk));
        {
            const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
            const auto &settings = file.record_settings();
            QCOMPARE(settings.active_preset().name(), std::string());
            QVERIFY(settings.active_preset().id().string() != toFile.toStdString());
            QCOMPARE(settings.active_preset().streams(0).SerializeAsString(), settings.streams(0).SerializeAsString());
        }
        QCOMPARE(capturefile::savePreset(folder.path(), QStringLiteral("To the stream")), QString());
        read = capturefile::read(folder.path());
        QCOMPARE(read.presets.size(), 2);
        const QString toStream = read.presets[1].id;
        QCOMPARE(read.activePreset, toStream);

        // The first chosen: its settings are the settings
        QCOMPARE(capturefile::choosePreset(folder.path(), toFile), QString());
        read = capturefile::read(folder.path());
        QCOMPARE(read.activePreset, toFile);
        QCOMPARE(read.settings.destination, int(capturesettings::Disk));
        QCOMPARE(read.settings.address, QString());
        // A name there already is: that preset is replaced, and keeps its id
        QCOMPARE(capturefile::savePreset(folder.path(), QStringLiteral("To the stream")), QString());
        read = capturefile::read(folder.path());
        QCOMPARE(read.presets.size(), 2);
        QCOMPARE(read.presets[1].id, toStream);
        QCOMPARE(read.presets[1].settings.destination, int(capturesettings::Disk));
        QCOMPARE(read.activePreset, toStream);

        // The active one removed: gone, "No Preset", and the settings stay
        QCOMPARE(capturefile::removePreset(folder.path(), toStream), QString());
        read = capturefile::read(folder.path());
        QCOMPARE(read.presets.size(), 1);
        QCOMPARE(read.presets[0].id, toFile);
        QCOMPARE(read.activePreset, QString());
        QCOMPARE(read.settings.destination, int(capturesettings::Disk));
        // One that is not the active one removed: the active one stays
        QCOMPARE(capturefile::choosePreset(folder.path(), toFile), QString());
        QCOMPARE(capturefile::savePreset(folder.path(), QStringLiteral("Another")), QString());
        QCOMPARE(capturefile::removePreset(folder.path(), toFile), QString());
        read = capturefile::read(folder.path());
        QCOMPARE(read.presets.size(), 1);
        QCOMPARE(read.presets[0].name, QStringLiteral("Another"));
        QCOMPARE(read.activePreset, read.presets[0].id);

        QCOMPARE(restOf(fileOf(folder.path())), restOf(proPresenters()));
    }

    // A workspace with no file of how it is set up: the first change makes one
    void aWorkspaceWithNoFile()
    {
        QTemporaryDir folder;
        Settings settings;
        settings.screenId = QStringLiteral("BBBB");
        settings.screenName = QStringLiteral("Stream");
        settings.destination = capturesettings::Rtmp;
        settings.address = QStringLiteral("rtmp://a.example.com/live2");
        settings.key = QStringLiteral("abcd");
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        const Document read = capturefile::read(folder.path());
        QVERIFY(read.fromFile);
        QVERIFY(read.settings == settings);
        const rv::data::ProPresenterWorkspace file = fileOf(folder.path());
        const auto &written = file.record_settings();
        QVERIFY(!written.streams(0).id().string().empty());
        // As ProPresenter keeps it: the active preset an unnamed copy of the stream
        QVERIFY(!written.active_preset().id().string().empty());
        QCOMPARE(written.active_preset().name(), std::string());
        QCOMPARE(written.active_preset().streams(0).SerializeAsString(), written.streams(0).SerializeAsString());
        // And a preset can be saved in a workspace that has never had a capture set
        QTemporaryDir fresh;
        QCOMPARE(capturefile::savePreset(fresh.path(), QStringLiteral("First")), QString());
        QCOMPARE(capturefile::read(fresh.path()).presets.size(), 1);
        QVERIFY(capturefile::read(fresh.path()).settings == Settings());
    }

    // A destination this app cannot use is read as what it is, and kept until another is
    // chosen
    void resiIsKeptUntilAnotherIsChosen()
    {
        QTemporaryDir folder;
        rv::data::ProPresenterWorkspace document = proPresenters();
        auto *stream = document.mutable_record_settings()->mutable_streams(0);
        stream->clear_destinations();
        stream->add_destinations()->mutable_resi()->mutable_destination_group_id()->set_string("GROUP");
        put(folder.path(), document);
        Settings settings = capturefile::read(folder.path()).settings;
        QCOMPARE(settings.destination, int(capturesettings::Resi));
        settings.encoder.rate = 4;
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        QVERIFY(fileOf(folder.path()).record_settings().streams(0).destinations(0).has_resi());
        settings.destination = capturesettings::Disk;
        QCOMPARE(capturefile::write(folder.path(), settings), QString());
        QCOMPARE(fileOf(folder.path()).record_settings().streams(0).destinations_size(), 1);
        QVERIFY(fileOf(folder.path()).record_settings().streams(0).destinations(0).has_disk());
    }

    void notOneThisAppCanRead()
    {
        QTemporaryDir folder;
        QDir().mkpath(folder.filePath(QStringLiteral("Configuration")));
        QFile file(folder.filePath(QStringLiteral("Configuration/Workspace")));
        QVERIFY(file.open(QIODevice::WriteOnly));
        // (A field that ends before it says it will)
        const QByteArray nonsense("\x0a\x7f only a little");
        file.write(nonsense);
        file.close();
        const Document read = capturefile::read(folder.path());
        QVERIFY(!read.error.isEmpty());
        QVERIFY(!read.fromFile);
        QVERIFY(!capturefile::write(folder.path(), Settings()).isEmpty());
        Settings other;
        other.encoder.rate = 4;
        QVERIFY(!capturefile::write(folder.path(), other).isEmpty());
        QVERIFY(!capturefile::savePreset(folder.path(), QStringLiteral("One")).isEmpty());
        QCOMPARE(bytesOf(folder.path()), nonsense);
    }
};

QTEST_GUILESS_MAIN(CaptureFileTest)
#include "tst_capturefile.moc"
