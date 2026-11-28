#include "actions.h"

#include "audiocue.h"
#include "captureaction.h"
#include "communications.h"
#include "mediasettings.h"
#include "messagefile.h"
#include "playbackmarkers.h"
#include "playlistactions.h"
#include "videoinputfile.h"
#include "playlistfile.h"
#include "timers.pb.h"
#include "workspacefiles.h"

#include <QFileInfo>
#include <QUrl>
#include <QVariantList>

namespace actions {

namespace {

using Action = rv::data::Action;
using Configuration = rv::data::Timer::Configuration;
using Identification = rv::data::CollectionElementType;

QString text(const std::string &value)
{
    return QString::fromStdString(value);
}

QString quoted(const QString &name)
{
    return name.isEmpty() ? QStringLiteral("(unnamed)") : QStringLiteral("“%1”").arg(name);
}

// A name as a row of a menu has it (an action's label): as it is, without the quotes
QString named(const QString &name)
{
    return name.isEmpty() ? QStringLiteral("(unnamed)") : name;
}

void identify(Identification *identification, const QString &id, const QString &name)
{
    if (id.isEmpty())
        identification->clear_parameter_uuid();
    else
        identification->mutable_parameter_uuid()->set_string(id.toStdString());
    identification->set_parameter_name(name.toStdString());
}

// Says which collection a prop or a macro is in, if that is known.
void identifyCollection(Identification *of, const QVariantMap &wanted)
{
    const QString id = wanted.value("collectionId").toString();
    const QString name = wanted.value("collectionName").toString();
    if (id.isEmpty() && name.isEmpty())
        of->clear_parent_collection();
    else
        identify(of->mutable_parent_collection(), id, name);
}

// A kind of action as words, from its name in the file: "ACTION_TYPE_AUDIENCE_LOOK"
// is "Audience look".
QString typeWords(Action::ActionType type)
{
    QString words = text(Action::ActionType_Name(type)).mid(int(qstrlen("ACTION_TYPE_"))).toLower().replace('_', ' ');
    if (!words.isEmpty())
        words[0] = words.at(0).toUpper();
    return words.isEmpty() ? QStringLiteral("Action") : words;
}

// What an action of a kind not understood here is to do with, if it says: the name
// of the look, the message, the clear group or the playlist.
QString subject(const Action &action)
{
    if (action.has_audience_look())
        return text(action.audience_look().identification().parameter_name());
    if (action.has_message())
        return text(action.message().message_identificaton().parameter_name());
    if (action.has_clear_group())
        return text(action.clear_group().identification().parameter_name());
    if (action.has_playlist_item())
        return text(action.playlist_item().playlist_name());
    return text(action.name());
}

void describeTimer(const Action::TimerType &timer, QVariantMap *map)
{
    static const char *const verbs[] = {"Start", "Stop", "Reset", "Reset and start", "Stop and reset", "Add time to"};
    const int action = int(timer.action_type());
    const QString name = text(timer.timer_identification().parameter_name());
    map->insert("action", action);
    map->insert("timerId", text(timer.timer_identification().parameter_uuid().string()));
    map->insert("timerName", name);
    map->insert("amount", timer.increment_amount());
    map->insert("set", timer.has_timer_configuration());
    if (timer.has_timer_configuration()) {
        const Configuration &configuration = timer.timer_configuration();
        map->insert("configuration", QString::fromLatin1(QByteArray::fromStdString(configuration.SerializeAsString()).toBase64()));
        map->insert("setKind", configuration.has_countdown_to_time() ? QStringLiteral("countdownTo")
                                 : configuration.has_elapsed_time() ? QStringLiteral("elapsed") : QStringLiteral("countdown"));
        map->insert("setDuration", configuration.countdown().duration());
        map->insert("setTimeOfDay", configuration.countdown_to_time().time_of_day());
        map->insert("setStartTime", configuration.elapsed_time().start_time());
        map->insert("setEndTime", configuration.elapsed_time().end_time());
        map->insert("setHasEndTime", configuration.elapsed_time().has_end_time());
        map->insert("setOverrun", configuration.allows_overrun());
    }
    map->insert("title", QStringLiteral("%1 the timer %2%3").arg(QLatin1String(action >= 0 && action <= 5 ? verbs[action] : "Do something to"),
                                                               quoted(name), timer.has_timer_configuration() ? QStringLiteral(", set anew")
                                                                                                             : QString()));
    // (The way after the name, in the words of the timer panel's buttons)
    static const char *const ways[] = {"Start", "Stop", "Reset", "Reset and Start", "Stop and Reset", "Add Time"};
    map->insert("label", QStringLiteral("%1 (%2)").arg(named(name), QLatin1String(action >= 0 && action <= 5 ? ways[action] : "Other")));
}

void buildTimer(const QVariantMap &wanted, Action::TimerType *timer)
{
    timer->set_action_type(Action::TimerType::TimerAction(qBound(0, wanted.value("action").toInt(), 5)));
    identify(timer->mutable_timer_identification(), wanted.value("timerId").toString(), wanted.value("timerName").toString());
    timer->set_increment_amount(wanted.value("amount").toDouble());
    if (!wanted.value("set").toBool()) {
        timer->clear_timer_configuration();
        return;
    }
    // Setting one kind up takes the others' settings away, as it does for a timer.
    Configuration *configuration = timer->mutable_timer_configuration();
    const QString kind = wanted.value("setKind").toString();
    if (kind == QLatin1String("countdownTo")) {
        configuration->mutable_countdown_to_time()->set_time_of_day(qBound(0.0, wanted.value("setTimeOfDay").toDouble(), 86399.0));
        configuration->mutable_countdown_to_time()->set_period(Configuration::TimerTypeCountdownToTime::TIME_PERIOD_24);
    } else if (kind == QLatin1String("elapsed")) {
        configuration->mutable_elapsed_time()->set_start_time(qMax(0.0, wanted.value("setStartTime").toDouble()));
        configuration->mutable_elapsed_time()->set_end_time(qMax(0.0, wanted.value("setEndTime").toDouble()));
        configuration->mutable_elapsed_time()->set_has_end_time(wanted.value("setHasEndTime").toBool());
    } else {
        configuration->mutable_countdown()->set_duration(qMax(0.0, wanted.value("setDuration").toDouble()));
    }
    configuration->set_allows_overrun(wanted.value("setOverrun").toBool());
}

// The layers there are to clear, as words; and whether clearing that one is done here.
// ProPresenter's own picture of clearing what a clear action clears, by name. It has
// one for each layer but the logo and the audio effects, which get the plain one.
QString clearPicture(const Action::ClearType &clear)
{
    using Clear = Action::ClearType;
    if (clear.content_destination() == Action::CONTENT_DESTINATION_ANNOUNCEMENTS)
        return QStringLiteral("ClearAnnouncements");
    switch (clear.target_layer()) {
    case Clear::CLEAR_TARGET_LAYER_BACKGROUND:
        return QStringLiteral("ClearMedia");
    case Clear::CLEAR_TARGET_LAYER_PROP:
        return QStringLiteral("ClearProps");
    case Clear::CLEAR_TARGET_LAYER_SLIDE:
        return QStringLiteral("ClearPresentation");
    case Clear::CLEAR_TARGET_LAYER_AUDIO:
        return QStringLiteral("ClearAudio");
    case Clear::CLEAR_TARGET_LAYER_LIVE_VIDEO:
        return QStringLiteral("ClearVideoInput");
    case Clear::CLEAR_TARGET_LAYER_MESSAGES:
        return QStringLiteral("ClearMessages");
    default:
        return QStringLiteral("Clear");
    }
}

QString layerWords(const Action::ClearType &clear, bool *done)
{
    using Clear = Action::ClearType;
    *done = false;
    if (clear.content_destination() == Action::CONTENT_DESTINATION_ANNOUNCEMENTS) {
        *done = true;
        return QStringLiteral("Clear the announcements");
    }
    switch (clear.target_layer()) {
    case Clear::CLEAR_TARGET_LAYER_ALL:
        *done = true;
        return QStringLiteral("Clear everything");
    case Clear::CLEAR_TARGET_LAYER_BACKGROUND:
        *done = true;
        return QStringLiteral("Clear the media");
    case Clear::CLEAR_TARGET_LAYER_PROP:
        *done = true;
        return QStringLiteral("Clear the props");
    case Clear::CLEAR_TARGET_LAYER_SLIDE:
        *done = true;
        return QStringLiteral("Clear the slide");
    case Clear::CLEAR_TARGET_LAYER_AUDIO:
        *done = true;
        return QStringLiteral("Clear the audio");
    case Clear::CLEAR_TARGET_LAYER_LIVE_VIDEO:
        *done = true;
        return QStringLiteral("Clear the video input");
    case Clear::CLEAR_TARGET_LAYER_LOGO:
        // (Done since 2026-11-12: everything cleared, and the logo the settings give put
        // up; see show::State::clearToLogo)
        *done = true;
        return QStringLiteral("Clear to the logo");
    case Clear::CLEAR_TARGET_LAYER_MESSAGES:
        *done = true;
        return QStringLiteral("Clear the messages");
    case Clear::CLEAR_TARGET_LAYER_AUDIO_EFFECTS:
        *done = true;
        return QStringLiteral("Clear the audio effects");
    default:
        return QStringLiteral("Clear a layer");
    }
}

} // namespace

bool listed(const rv::data::Action &action)
{
    const bool slide = action.has_slide();
    const bool visualMedia = action.has_media() && (action.media().element().has_video() || action.media().element().has_image());
    return !slide && !visualMedia;
}

QVariantMap describe(const rv::data::Action &action)
{
    QVariantMap map {{"id", text(action.uuid().string())}, {"done", true}};
    if (action.has_timer()) {
        map.insert("kind", QStringLiteral("timer"));
        describeTimer(action.timer(), &map);
    } else if (action.has_clear()) {
        bool done = false;
        map.insert("kind", QStringLiteral("clear"));
        map.insert("layer", int(action.clear().target_layer()));
        // (The announcements are not one of the file's layers to clear but a
        // "destination" a clear is sent to: said beside the layer, and gone by first.)
        if (action.clear().content_destination() == Action::CONTENT_DESTINATION_ANNOUNCEMENTS)
            map.insert("announcements", true);
        map.insert("picture", clearPicture(action.clear()));
        map.insert("title", layerWords(action.clear(), &done));
        map.insert("label", map.value("title"));
        map.insert("done", done);
    } else if (action.has_stage()) {
        QVariantList assignments;
        QStringList layouts;
        QStringList names;
        for (const rv::data::Stage::ScreenAssignment &assignment : action.stage().stage_screen_assignments()) {
            const QString layout = text(assignment.layout().parameter_name());
            assignments.append(QVariantMap {
                {"screenId", text(assignment.screen().parameter_uuid().string())},
                {"screenName", text(assignment.screen().parameter_name())},
                {"layoutId", text(assignment.layout().parameter_uuid().string())},
                {"layoutName", layout},
            });
            if (!layout.isEmpty()) {
                layouts.append(quoted(layout));
                names.append(layout);
            }
        }
        map.insert("kind", QStringLiteral("stage"));
        map.insert("assignments", assignments);
        map.insert("title", layouts.isEmpty() ? QStringLiteral("Stage: no change")
                                              : QStringLiteral("Give the stage the layout %1").arg(layouts.join(QStringLiteral(", "))));
        map.insert("label", names.isEmpty() ? QStringLiteral("No change") : names.join(QStringLiteral(", ")));
    } else if (action.has_prop()) {
        const Identification &prop = action.prop().identification();
        map.insert("kind", QStringLiteral("prop"));
        map.insert("propId", text(prop.parameter_uuid().string()));
        map.insert("propName", text(prop.parameter_name()));
        map.insert("collectionId", text(prop.parent_collection().parameter_uuid().string()));
        map.insert("collectionName", text(prop.parent_collection().parameter_name()));
        map.insert("clear", action.prop().has_clear());
        map.insert("title", QStringLiteral("%1 the prop %2").arg(action.prop().has_clear() ? QStringLiteral("Clear") : QStringLiteral("Show"),
                                                               quoted(text(prop.parameter_name()))));
        map.insert("label", named(text(prop.parameter_name())) + (action.prop().has_clear() ? QStringLiteral(" (Clear)") : QString()));
    } else if (captureaction::isCapture(action)) {
        // ProPresenter's Capture: its own rules say what it is (see captureaction.h)
        map.insert(captureaction::describe(action));
    } else if (action.has_audience_look()) {
        const Identification &look = action.audience_look().identification();
        map.insert("kind", QStringLiteral("look"));
        map.insert("lookId", text(look.parameter_uuid().string()));
        map.insert("lookName", text(look.parameter_name()));
        map.insert("title", QStringLiteral("Go over to the look %1").arg(quoted(text(look.parameter_name()))));
        map.insert("label", named(text(look.parameter_name())));
    } else if (action.has_macro()) {
        const Identification &macro = action.macro().identification();
        map.insert("kind", QStringLiteral("macro"));
        map.insert("macroId", text(macro.parameter_uuid().string()));
        map.insert("macroName", text(macro.parameter_name()));
        map.insert("collectionId", text(macro.parent_collection().parameter_uuid().string()));
        map.insert("collectionName", text(macro.parent_collection().parameter_name()));
        map.insert("title", QStringLiteral("Run the macro %1").arg(quoted(text(macro.parameter_name()))));
        map.insert("label", named(text(macro.parameter_name())));
    } else if (audiocue::isAudio(action)) {
        // A piece of audio: what a row of the audio bin is, by itself. What it is to
        // play is found on this computer as a row's is; and it is called what the
        // action is called, or failing that what its file is.
        const rv::data::Media &media = action.media().element();
        const QString file = workspace::findMediaFile(media.url());
        QString name = text(action.name());
        if (name.isEmpty())
            name = file.isEmpty() ? QFileInfo(QUrl(text(media.url().absolute_string())).path()).completeBaseName()
                                  : QFileInfo(file).completeBaseName();
        QVariantMap audio {
            {"id", text(action.uuid().string())},
            {"name", name},
            {"path", file},
            {"source", file.isEmpty() ? QUrl() : QUrl::fromLocalFile(file)},
            {"missing", file.isEmpty()},
        };
        const audiocue::Behaviour behaviour = audiocue::read(action, nullptr);
        behaviour.describe(&audio);
        map.insert("kind", QStringLiteral("audio"));
        // (Its picture is one of this app's own drawings, and "SoundEffect" is the
        // name of no picture of ProPresenter's: see ActionGlyph.qml.)
        if (behaviour.effect)
            map.insert("picture", QStringLiteral("SoundEffect"));
        map.insert("audio", audio);
        map.insert("playback", behaviour.playback);
        map.insert("effect", behaviour.effect);
        map.insert("title", QStringLiteral("Play the %1 %2%3").arg(behaviour.effect ? QStringLiteral("sound effect") : QStringLiteral("music"), quoted(name),
                                                                    behaviour.playback == QLatin1String("loop") ? QStringLiteral(", looping") : QString()));
        map.insert("label", named(name));
    } else if (action.has_clear_group()) {
        // (Which layers that is, is the group's to say when the action is run: see
        // show::State. Its picture here is the plain one of clearing.)
        const Identification &group = action.clear_group().identification();
        map.insert("kind", QStringLiteral("clearGroup"));
        map.insert("groupId", text(group.parameter_uuid().string()));
        map.insert("groupName", text(group.parameter_name()));
        map.insert("picture", QStringLiteral("Clear"));
        map.insert("title", QStringLiteral("Clear the group %1").arg(quoted(text(group.parameter_name()))));
        map.insert("label", named(text(group.parameter_name())));
    } else if (action.has_communication()) {
        // Something to tell a device: a MIDI note, a Custom Control to a Ross switcher,
        // or an HTTP request (see communications.h)
        map.insert(communications::describe(action));
        map.insert("id", text(action.uuid().string()));
    } else if (action.has_message()) {
        // A message of the workspace's, to be shown: found by its id, or failing that
        // by its name, when the action is run (see show::State). And what the action
        // says its tokens are given, { tokenId, name, kind, value } each (see
        // messagefile::actionValues), which it is shown with: a text token the action
        // says nothing of shows what it was last given on the messages' tab.
        const Identification &message = action.message().message_identificaton();
        QVariantList values;
        for (const messagefile::ActionValue &value : messagefile::actionValues(action))
            values.append(QVariantMap {{"tokenId", value.tokenId}, {"name", value.name}, {"kind", value.kind}, {"value", value.value}});
        map.insert("kind", QStringLiteral("message"));
        map.insert("messageId", text(message.parameter_uuid().string()));
        map.insert("messageName", text(message.parameter_name()));
        map.insert("values", values);
        map.insert("picture", QStringLiteral("Message"));
        map.insert("title", QStringLiteral("Show the message %1").arg(quoted(text(message.parameter_name()))));
        map.insert("label", named(text(message.parameter_name())));
    } else if (videoinputfile::isAction(action)) {
        // A video input, put on the video input layer, by its place in the workspace's
        // list of them (see videoinputfile.h). Its name is the list's to say, which this
        // has not to hand: the operator window says it where it shows the action.
        const int index = videoinputfile::actionInput(action);
        map.insert("kind", QStringLiteral("videoInput"));
        map.insert("inputIndex", index);
        map.insert("picture", QStringLiteral("VideoInput"));
        map.insert("title", QStringLiteral("Show video input %1").arg(index + 1));
        map.insert("label", QStringLiteral("Video Input %1").arg(index + 1));
    } else if (playlistactions::isPlaylist(action)) {
        // A playlist of the media bin or of the audio bin, to be played from its start
        // (see playlistactions.h)
        map.insert(playlistactions::describe(action));
    } else if (action.has_media() && (action.media().element().has_video() || action.media().element().has_image())) {
        // A picture or a video, to be put on the media layer: what a row of the media
        // bin is, by itself, as a macro has one (a slide's own media is not one of its
        // listed actions: see listed()). `media` is what a row of the bin is to whatever
        // shows it (see PlaylistFile), so that it is played as the row would be; its id
        // is the action's. It is called what the action is called, or failing that what
        // its file is, as a piece of audio is.
        const rv::data::Media &element = action.media().element();
        const QString file = workspace::findMediaFile(element.url());
        const QString fileName = file.isEmpty() ? QFileInfo(QUrl(text(element.url().absolute_string())).path()).fileName()
                                                : QFileInfo(file).fileName();
        QVariantMap media {
            {"id", text(action.uuid().string())},
            {"name", fileName},
            {"path", file},
            {"source", file.isEmpty() ? QUrl() : QUrl::fromLocalFile(file)},
            {"video", element.has_video()},
            {"missing", file.isEmpty()},
        };
        if (mediasettings::isSet(element))
            media.insert("settings", mediasettings::describe(element));
        workspace::mediaBehaviour(action).describe(&media);
        const QVariantList markers = playbackmarkers::describe(action, describe);
        if (!markers.isEmpty())
            media.insert("markers", markers);
        QString name = text(action.name());
        if (name.isEmpty())
            name = QFileInfo(fileName).completeBaseName();
        map.insert("kind", QStringLiteral("media"));
        map.insert("media", media);
        map.insert("title", QStringLiteral("Show the %1 %2").arg(element.has_video() ? QStringLiteral("video") : QStringLiteral("picture"), quoted(name)));
        map.insert("label", named(name));
    } else {
        const QString about = subject(action);
        map.insert("kind", QStringLiteral("other"));
        map.insert("title", typeWords(action.type()) + (about.isEmpty() ? QString() : QStringLiteral(": ") + about));
        map.insert("label", about.isEmpty() ? typeWords(action.type()) : about);
        map.insert("done", false);
    }
    return map;
}

QString build(const QVariantMap &wanted, rv::data::Action *action)
{
    const QString kind = wanted.value("kind").toString();
    // A new one is given an id and is enabled. One that is there keeps both: whether
    // ProPresenter has it enabled is not what a change of what it does is about.
    if (action->uuid().string().empty()) {
        action->mutable_uuid()->set_string(workspace::newUuid());
        action->set_isenabled(true);
    }
    if (kind == QLatin1String("timer")) {
        action->set_type(Action::ACTION_TYPE_TIMER);
        buildTimer(wanted, action->mutable_timer());
    } else if (kind == QLatin1String("clear")) {
        action->set_type(Action::ACTION_TYPE_CLEAR);
        action->mutable_clear()->set_target_layer(Action::ClearType::ClearTargetLayer(qBound(0, wanted.value("layer").toInt(), 8)));
        // The announcements: every layer, of that destination, which is how the
        // workspace's own clear groups name them (see clearfile.cpp).
        if (wanted.value("announcements").toBool()) {
            action->mutable_clear()->set_target_layer(Action::ClearType::CLEAR_TARGET_LAYER_ALL);
            action->mutable_clear()->set_content_destination(Action::CONTENT_DESTINATION_ANNOUNCEMENTS);
        } else {
            // (One that cleared the announcements and is changed to clear a layer: of the
            // show again, which is what a clear with nothing said of it is)
            action->mutable_clear()->set_content_destination(Action::CONTENT_DESTINATION_GLOBAL);
        }
    } else if (kind == QLatin1String("clearGroup")) {
        // As ProPresenter writes one (seen in a presentation of its own): the group by
        // the id it has in the workspace's list of clear groups, and its name.
        action->set_type(Action::ACTION_TYPE_CLEAR_GROUP);
        identify(action->mutable_clear_group()->mutable_identification(), wanted.value("groupId").toString(), wanted.value("groupName").toString());
    } else if (kind == QLatin1String("stage")) {
        action->set_type(Action::ACTION_TYPE_STAGE_LAYOUT);
        // ProPresenter gives these this name, and no other kind one.
        action->set_name("Stage");
        Action::StageLayoutType *stage = action->mutable_stage();
        stage->clear_stage_screen_assignments();
        const QVariantList assignments = wanted.value("assignments").toList();
        for (const QVariant &entry : assignments) {
            const QVariantMap assignment = entry.toMap();
            rv::data::Stage::ScreenAssignment *made = stage->add_stage_screen_assignments();
            identify(made->mutable_screen(), assignment.value("screenId").toString(), assignment.value("screenName").toString());
            // A screen that is left as it is has a layout with nothing in it.
            made->mutable_layout();
            if (!assignment.value("layoutId").toString().isEmpty() || !assignment.value("layoutName").toString().isEmpty())
                identify(made->mutable_layout(), assignment.value("layoutId").toString(), assignment.value("layoutName").toString());
        }
    } else if (kind == QLatin1String("look")) {
        action->set_type(Action::ACTION_TYPE_AUDIENCE_LOOK);
        identify(action->mutable_audience_look()->mutable_identification(), wanted.value("lookId").toString(), wanted.value("lookName").toString());
    } else if (kind == QLatin1String("prop")) {
        action->set_type(Action::ACTION_TYPE_PROP);
        Identification *prop = action->mutable_prop()->mutable_identification();
        identify(prop, wanted.value("propId").toString(), wanted.value("propName").toString());
        identifyCollection(prop, wanted);
        if (wanted.value("clear").toBool())
            action->mutable_prop()->mutable_clear();
        else if (!action->prop().has_trigger())
            action->mutable_prop()->mutable_trigger();
    } else if (kind == QLatin1String("capture")) {
        return captureaction::build(wanted, action);
    } else if (kind == QLatin1String("macro")) {
        action->set_type(Action::ACTION_TYPE_MACRO);
        Identification *macro = action->mutable_macro()->mutable_identification();
        identify(macro, wanted.value("macroId").toString(), wanted.value("macroName").toString());
        identifyCollection(macro, wanted);
    } else if (kind == QLatin1String("audio")) {
        // A new one is a copy of the action of a row of the audio bin, `item`, as the
        // bin's file has it: which file, how loud, and everything else ProPresenter
        // keeps with a piece of audio, of which this app knows only a part. One that
        // is there is given what the map says of how it plays, and is otherwise left
        // as it is.
        if (!audiocue::isAudio(*action)) {
            const std::string id = action->uuid().string();
            const QString error = PlaylistFile::audioAction(workspace::openWorkspace(), wanted.value("item").toString(), action);
            if (!error.isEmpty())
                return error;
            action->mutable_uuid()->set_string(id);
            // (A row that goes on to the next of its playlist has no playlist here.)
        }
        if (wanted.contains("playback") && !audiocue::setPlayback(action, nullptr, wanted.value("playback").toString()))
            return QStringLiteral("That is not a way audio can be played");
        if (wanted.contains("effect"))
            audiocue::setEffect(action, wanted.value("effect").toBool());
    } else if (kind == QLatin1String("media")) {
        // A new one is a copy of the media action of a row of the media bin, `item`, as
        // audio's is of a row of the audio bin (above). One that is there is left as it
        // is: there is nothing of it to change here yet.
        if (!(action->has_media() && (action->media().element().has_video() || action->media().element().has_image()))) {
            const std::string id = action->uuid().string();
            const QString error = PlaylistFile::mediaAction(workspace::openWorkspace(), wanted.value("item").toString(), action);
            if (!error.isEmpty())
                return error;
            action->mutable_uuid()->set_string(id);
        }
    } else if (kind == QLatin1String("communication")) {
        return communications::build(wanted, action);
    } else if (kind == QLatin1String("mediaPlaylist") || kind == QLatin1String("audioPlaylist")) {
        return playlistactions::build(wanted, action);
    } else if (kind == QLatin1String("videoInput")) {
        // As ProPresenter writes one (see videoinputfile.h)
        videoinputfile::buildAction(qMax(0, wanted.value("inputIndex").toInt()), action);
    } else if (kind == QLatin1String("message")) {
        // As ProPresenter writes one: the message by its id and its name, and what its
        // text tokens are given, which `values` has ({ tokenId, name, kind, value }
        // each, as describe() puts them). What the action already says of its other
        // tokens is kept (see messagefile::setActionValues).
        action->set_type(Action::ACTION_TYPE_MESSAGE);
        identify(action->mutable_message()->mutable_message_identificaton(), wanted.value("messageId").toString(), wanted.value("messageName").toString());
        QList<messagefile::ActionValue> values;
        for (const QVariant &entry : wanted.value("values").toList()) {
            const QVariantMap value = entry.toMap();
            values.append({value.value("tokenId").toString(), value.value("name").toString(), value.value("kind").toString(), value.value("value").toString()});
        }
        messagefile::setActionValues(action, values);
    } else {
        return QStringLiteral("That kind of action cannot be made here");
    }
    return {};
}

} // namespace actions
