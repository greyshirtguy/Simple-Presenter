#include "capturefile.h"

#include "proworkspace.pb.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUrl>
#include <QUuid>

#include <algorithm>
#include <functional>

namespace capturefile {

namespace {

using capturesettings::Folder;
using capturesettings::Settings;
using Stream = rv::data::Recording::Stream;
using Root = rv::data::URL::LocalRelativePath;

QString pathOf(const QString &workspace)
{
    return workspace + QStringLiteral("/Configuration/Workspace");
}

QString load(const QString &workspace, rv::data::ProPresenterWorkspace *document)
{
    document->Clear();
    QFile file(pathOf(workspace));
    if (!file.exists())
        return {};
    if (!file.open(QIODevice::ReadOnly))
        return QStringLiteral("The workspace's set-up file could not be read: %1").arg(file.errorString());
    const QByteArray bytes = file.readAll();
    if (!document->ParseFromArray(bytes.constData(), int(bytes.size()))) {
        document->Clear();
        return QStringLiteral("The workspace's set-up file is not one this app can read, so it is left alone");
    }
    return {};
}

QString save(const QString &workspace, const rv::data::ProPresenterWorkspace &document)
{
    if (!QDir().mkpath(workspace + QStringLiteral("/Configuration")))
        return QStringLiteral("The workspace's Configuration folder could not be made");
    // Written beside the file and then put in its place, so that the file is never half
    // of one.
    QSaveFile file(pathOf(workspace));
    const std::string bytes = document.SerializeAsString();
    if (!file.open(QIODevice::WriteOnly) || file.write(bytes.data(), qint64(bytes.size())) != qint64(bytes.size()) || !file.commit())
        return QStringLiteral("The workspace's set-up file could not be written: %1").arg(file.errorString());
    return {};
}

// An id as ProPresenter writes them
std::string newId()
{
    return QUuid::createUuid().toString(QUuid::WithoutBraces).toUpper().toStdString();
}

// The folder ProPresenter's reference to one is to, on this computer: one of those it
// offers by name, another that is here, or (a folder of another computer's, or none)
// nowhere said
Folder folderOf(const rv::data::URL &location)
{
    if (location.has_local()) {
        const QString path = QString::fromStdString(location.local().path());
        QStandardPaths::StandardLocation standard = QStandardPaths::HomeLocation;
        QString kind;
        bool known = true;
        switch (location.local().root()) {
        case Root::ROOT_USER_DESKTOP:
            standard = QStandardPaths::DesktopLocation;
            kind = QStringLiteral("desktop");
            break;
        case Root::ROOT_USER_DOCUMENTS:
            standard = QStandardPaths::DocumentsLocation;
            kind = QStringLiteral("documents");
            break;
        case Root::ROOT_USER_VIDEOS:
            standard = QStandardPaths::MoviesLocation;
            kind = QStringLiteral("videos");
            break;
        case Root::ROOT_USER_HOME:
            break;
        case Root::ROOT_USER_DOWNLOADS:
            standard = QStandardPaths::DownloadLocation;
            break;
        case Root::ROOT_USER_MUSIC:
            standard = QStandardPaths::MusicLocation;
            break;
        case Root::ROOT_USER_PICTURES:
            standard = QStandardPaths::PicturesLocation;
            break;
        default:
            known = false;
        }
        if (known) {
            if (path.isEmpty() && !kind.isEmpty())
                return {kind, {}};
            return {QStringLiteral("other"), QDir::cleanPath(QDir(QStandardPaths::writableLocation(standard)).filePath(path))};
        }
    }
    const QString absolute = QUrl(QString::fromStdString(location.absolute_string())).toLocalFile();
    if (!absolute.isEmpty() && QFileInfo(absolute).isDir())
        return {QStringLiteral("other"), QDir::cleanPath(absolute)};
    return {};
}

void setFolder(rv::data::URL *location, const Folder &folder)
{
    location->Clear();
    if (folder.kind.isEmpty())
        return;
    const QString path = capturesettings::folderPath(folder);
    location->set_absolute_string(QUrl::fromLocalFile(path + u'/').toString(QUrl::FullyEncoded).toStdString());
    if (folder.kind == QLatin1String("desktop")) {
        location->mutable_local()->set_root(Root::ROOT_USER_DESKTOP);
    } else if (folder.kind == QLatin1String("documents")) {
        location->mutable_local()->set_root(Root::ROOT_USER_DOCUMENTS);
    } else if (folder.kind == QLatin1String("videos")) {
        location->mutable_local()->set_root(Root::ROOT_USER_VIDEOS);
    } else {
        // Another folder: by where it is from the person's own folder, if it is in it
        const QString relative = QDir(QDir::homePath()).relativeFilePath(path);
        if (!relative.startsWith(QLatin1String(".."))) {
            location->mutable_local()->set_root(Root::ROOT_USER_HOME);
            location->mutable_local()->set_path(relative.toStdString());
        }
    }
}

// Where the app's channels go, as the app has it (for each of its channels, the
// capture's), from the file's list (for each of the capture's channels, the app's)
audiorouting::Routes routesOf(const Stream &stream)
{
    audiorouting::Routes routes;
    for (const auto &map : stream.audio_map()) {
        const int channel = int(map.channel_index());
        if (channel < 0 || channel >= capturesettings::kSoundChannels)
            continue;
        for (const uint32_t bus : map.mapped_indices()) {
            if (int(bus) >= audiorouting::kMostChannels)
                continue;
            while (routes.size() <= int(bus))
                routes.append(QList<int>());
            if (!routes[int(bus)].contains(channel))
                routes[int(bus)].append(channel);
        }
    }
    for (QList<int> &channels : routes)
        std::sort(channels.begin(), channels.end());
    return routes;
}

// The same routing, whatever empty lists either ends with
audiorouting::Routes trimmed(audiorouting::Routes routes)
{
    for (QList<int> &channels : routes)
        std::sort(channels.begin(), channels.end());
    while (!routes.isEmpty() && routes.last().isEmpty())
        routes.removeLast();
    return routes;
}

Settings settingsOf(const Stream &stream)
{
    Settings settings;
    settings.screenId = QString::fromStdString(stream.output_screen().screen_id().string());
    settings.screenName = QString::fromStdString(stream.output_screen().screen_name());
    if (stream.has_encoder()) {
        const auto &encoder = stream.encoder();
        settings.encoder.codec = int(encoder.codec());
        settings.encoder.width = int(encoder.video_width());
        settings.encoder.height = int(encoder.video_height());
        settings.encoder.rate = int(encoder.framerate());
        settings.encoder.videoBitrate = int(encoder.video_bitrate());
        settings.encoder.soundBitrate = int(encoder.audio_bitrate());
    }
    const Stream::Destination *server = nullptr;
    const Stream::Destination *file = nullptr;
    bool resi = false;
    for (const auto &destination : stream.destinations()) {
        if (destination.has_rtmp() && !server)
            server = &destination;
        else if (destination.has_disk() && !file)
            file = &destination;
        else if (destination.has_resi())
            resi = true;
    }
    if (server) {
        settings.destination = capturesettings::Rtmp;
        settings.address = QString::fromStdString(server->rtmp().address());
        settings.key = QString::fromStdString(server->rtmp().key());
        settings.saveLocal = file != nullptr;
    } else if (file || !resi) {
        settings.destination = capturesettings::Disk;
    } else {
        settings.destination = capturesettings::Resi;
    }
    if (file) {
        settings.folder = folderOf(file->disk().location());
        if (file->disk().container() != Stream::CONTAINER_UNKNOWN)
            settings.container = int(file->disk().container());
    }
    settings.soundCustom = stream.isaudiocustommapped();
    settings.soundRoutes = trimmed(routesOf(stream));
    return settings;
}

// A stream made to say what `wanted` says, altering only what differs (see the header)
void apply(Stream *stream, const Settings &wanted)
{
    const Settings had = settingsOf(*stream);
    if (stream->id().string().empty())
        stream->mutable_id()->set_string(newId());
    if (had.screenId != wanted.screenId || had.screenName != wanted.screenName || !stream->has_output_screen()) {
        stream->mutable_output_screen()->mutable_screen_id()->set_string(wanted.screenId.toStdString());
        stream->mutable_output_screen()->set_screen_name(wanted.screenName.toStdString());
    }
    if (!(had.encoder == wanted.encoder) || !stream->has_encoder()) {
        auto *encoder = stream->mutable_encoder();
        encoder->set_codec(Stream::Codec(wanted.encoder.codec));
        encoder->set_video_width(uint32_t(wanted.encoder.width));
        encoder->set_video_height(uint32_t(wanted.encoder.height));
        encoder->set_framerate(Stream::FrameRate(wanted.encoder.rate));
        encoder->set_video_bitrate(uint32_t(wanted.encoder.videoBitrate));
        encoder->set_audio_bitrate(uint32_t(wanted.encoder.soundBitrate));
    }

    // The destinations: those wanted kept where they stand, the rest taken out, and any
    // that is missing put after them, a server before a file
    if (wanted.destination == capturesettings::Disk || wanted.destination == capturesettings::Rtmp) {
        const bool server = capturesettings::streams(wanted);
        const bool file = capturesettings::files(wanted);
        google::protobuf::RepeatedPtrField<Stream::Destination> kept;
        bool hasServer = false;
        bool hasFile = false;
        for (const auto &destination : stream->destinations()) {
            if (destination.has_rtmp() && server && !hasServer) {
                hasServer = true;
                kept.Add()->CopyFrom(destination);
            } else if (destination.has_disk() && file && !hasFile) {
                hasFile = true;
                kept.Add()->CopyFrom(destination);
            }
        }
        if (server && !hasServer)
            kept.Add()->mutable_rtmp();
        if (file && !hasFile)
            kept.Add()->mutable_disk()->set_container(Stream::Container(wanted.container));
        for (auto &destination : kept) {
            if (destination.has_rtmp()) {
                if (destination.rtmp().address() != wanted.address.toStdString())
                    destination.mutable_rtmp()->set_address(wanted.address.toStdString());
                if (destination.rtmp().key() != wanted.key.toStdString())
                    destination.mutable_rtmp()->set_key(wanted.key.toStdString());
            } else if (destination.has_disk()) {
                if (int(destination.disk().container()) != wanted.container)
                    destination.mutable_disk()->set_container(Stream::Container(wanted.container));
                if (!(folderOf(destination.disk().location()) == wanted.folder))
                    setFolder(destination.mutable_disk()->mutable_location(), wanted.folder);
            }
        }
        stream->mutable_destinations()->Swap(&kept);
    }

    // The sound's routing, if it has come to differ: whether it is the capture's own,
    // and, when it is, which of the app's channels each of the capture's is sent. Each
    // of the capture's channels is altered where the file has it, and one the file has
    // not is put after them, so that a routing changed and changed back leaves the file
    // as it was. (A routing given up for Auto is left in the file, which says that it
    // is not in use.)
    const audiorouting::Routes routes = trimmed(wanted.soundRoutes);
    if (had.soundCustom != wanted.soundCustom)
        stream->set_isaudiocustommapped(wanted.soundCustom);
    if (wanted.soundCustom && had.soundRoutes != routes) {
        const auto sent = [&routes](rv::data::DigitalAudio::Device::Map *map) {
            map->clear_mapped_indices();
            for (int bus = 0; bus < routes.size(); ++bus) {
                if (routes[bus].contains(int(map->channel_index())))
                    map->add_mapped_indices(uint32_t(bus));
            }
        };
        QList<int> there;
        for (auto &map : *stream->mutable_audio_map()) {
            const int channel = int(map.channel_index());
            if (channel >= capturesettings::kSoundChannels || there.contains(channel))
                continue;
            there.append(channel);
            sent(&map);
        }
        for (int channel = 0; channel < capturesettings::kSoundChannels; ++channel) {
            if (there.contains(channel))
                continue;
            auto *map = stream->add_audio_map();
            map->set_channel_index(uint32_t(channel));
            sent(map);
        }
    }
}

// A change to how a capture is set: the file read whole, `change` made to its recording
// settings, and the file written back
QString change(const QString &workspace, const std::function<QString(rv::data::Recording::SettingsDocument *)> &change)
{
    rv::data::ProPresenterWorkspace document;
    const QString error = load(workspace, &document);
    if (!error.isEmpty())
        return error;
    const QString refused = change(document.mutable_record_settings());
    if (!refused.isEmpty())
        return refused;
    return save(workspace, document);
}

// The active preset made "No Preset": the copy of the stream that ProPresenter keeps
// there, under no name
void activeIsNone(rv::data::Recording::SettingsDocument *settings)
{
    auto *active = settings->mutable_active_preset();
    if (!active->name().empty() || active->id().string().empty()) {
        active->clear_name();
        active->mutable_id()->set_string(newId());
    }
    active->mutable_streams()->CopyFrom(settings->streams());
}

}

Document read(const QString &workspace)
{
    Document read;
    rv::data::ProPresenterWorkspace document;
    read.error = load(workspace, &document);
    const auto &settings = document.record_settings();
    read.fromFile = settings.streams_size() > 0;
    if (read.fromFile)
        read.settings = settingsOf(settings.streams(0));
    for (const auto &preset : settings.presets()) {
        if (preset.streams_size() == 0)
            continue;
        read.presets.append({QString::fromStdString(preset.id().string()), QString::fromStdString(preset.name()), settingsOf(preset.streams(0))});
    }
    const QString active = QString::fromStdString(settings.active_preset().id().string());
    if (!settings.active_preset().name().empty()
        && std::any_of(read.presets.begin(), read.presets.end(), [&active](const Preset &preset) { return preset.id == active; }))
        read.activePreset = active;
    return read;
}

QString write(const QString &workspace, const capturesettings::Settings &settings)
{
    const Document had = read(workspace);
    if (!had.error.isEmpty())
        return had.error;
    // (Where the sound goes when it is not by Auto is the same however its list ends;
    // and when it is by Auto, the list is whatever the file has)
    Settings wanted = settings;
    wanted.soundRoutes = !wanted.soundCustom && !had.settings.soundCustom ? had.settings.soundRoutes : trimmed(wanted.soundRoutes);
    // Nothing to change, nothing written: a preset that is active stays so
    if (had.fromFile && had.settings == wanted)
        return {};
    return change(workspace, [&wanted](rv::data::Recording::SettingsDocument *document) {
        Stream *stream = document->streams_size() > 0 ? document->mutable_streams(0) : document->add_streams();
        apply(stream, wanted);
        activeIsNone(document);
        return QString();
    });
}

QString savePreset(const QString &workspace, const QString &name)
{
    const QString trimmed = name.trimmed();
    if (trimmed.isEmpty())
        return QStringLiteral("A preset needs a name");
    return change(workspace, [&trimmed](rv::data::Recording::SettingsDocument *document) {
        // (A workspace whose file says nothing of a capture yet: its settings as they
        // start are what is saved)
        if (document->streams_size() == 0)
            apply(document->add_streams(), Settings());
        rv::data::Recording::Preset *preset = nullptr;
        for (auto &candidate : *document->mutable_presets()) {
            if (QString::fromStdString(candidate.name()) == trimmed)
                preset = &candidate;
        }
        if (!preset) {
            preset = document->add_presets();
            preset->mutable_id()->set_string(newId());
            preset->set_name(trimmed.toStdString());
        }
        preset->mutable_streams()->CopyFrom(document->streams());
        document->mutable_active_preset()->CopyFrom(*preset);
        return QString();
    });
}

QString choosePreset(const QString &workspace, const QString &id)
{
    return change(workspace, [&id](rv::data::Recording::SettingsDocument *document) {
        for (const auto &preset : document->presets()) {
            if (QString::fromStdString(preset.id().string()) != id)
                continue;
            if (preset.streams_size() == 0)
                return QStringLiteral("That preset has nothing in it");
            document->mutable_streams()->CopyFrom(preset.streams());
            document->mutable_active_preset()->CopyFrom(preset);
            return QString();
        }
        return QStringLiteral("There is no such preset");
    });
}

QString removePreset(const QString &workspace, const QString &id)
{
    return change(workspace, [&id](rv::data::Recording::SettingsDocument *document) {
        auto *presets = document->mutable_presets();
        for (int index = 0; index < presets->size(); ++index) {
            if (QString::fromStdString(presets->Get(index).id().string()) != id)
                continue;
            presets->DeleteSubrange(index, 1);
            if (QString::fromStdString(document->active_preset().id().string()) == id)
                activeIsNone(document);
            return QString();
        }
        return QStringLiteral("There is no such preset");
    });
}

}
