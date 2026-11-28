#pragma once

#include "action.pb.h"

#include <QString>
#include <QVariantMap>

// The actions of a slide's cue and of a macro: what else happens when it is triggered.
//
// What an action is. In ProPresenter's files a cue is a list of actions, and showing a
// slide is one kind of them; so is triggering media. The rest are things done
// alongside: start a timer, clear a layer, give a stage screen a layout, turn a prop
// on or off, run a macro, and a good many more. A macro is nothing but a named list of
// such actions.
//
// What is done with them here. Some kinds are understood, which is to say shown, made,
// changed and run: those to do with timers, clearing (a layer, or a clear group), the
// stage, props, looks and macros, those that play a piece of audio, a picture or a video
// of the media bin (in a macro), or a playlist of the media bin or of the audio bin
// (playlistactions.h), those that show a message, and those that tell a communication
// device something (communications.h).
// Every other kind is shown for what it is and left alone. This is the one place that
// turns an action into the plain map QML works with, and such a map back into an
// action, for a slide's cue and for a macro alike.
//
// The map has, for every action:
//   id, kind ("timer", "clear", "clearGroup", "stage", "prop", "look", "macro",
//   "audio", "media", "mediaPlaylist", "audioPlaylist", "message", "communication" or
//   "other"),
//   title (a few words saying what it does: "Run the macro “Opening”", for the log and
//   the line at the top of the action's own menu),
//   label (what it is called, for a row of a menu, which has the action's picture
//   beside it: "Opening", and no more, as the maintainer asked on 2026-11-09 ("the name
//   and the icon are enough"). Where the same name can be done more than one way, the
//   way is said after it, so that two actions on one slide do not read the same:
//   "Countdown (Start)", "Logo (Clear)". A clear has no name, and is its title.
//   A video input's is the operator window's to say, as its title is: see
//   Main.actionLabel),
//   done (whether this app runs it), and picture:
//   which of ProPresenter's own pictures stands for it, by name (see iconprovider.h),
//   where that is more than its kind says. An action that clears the media has the
//   picture of clearing the media, one that clears the announcements that of clearing
//   those, whether or not this app does it; "" is the picture of its kind, or none.
// and for each kind:
//   timer:  action (a Timers::Action), timerId, timerName, amount (the seconds an
//           Increment adds), and, if the action also sets the timer up, set (true),
//           configuration (that part of the file, in base 64, as Timers::act takes
//           it), and setKind, setDuration, setTimeOfDay, setStartTime, setEndTime,
//           setHasEndTime, setOverrun (as a timer's own are, see Timers)
//   clear:  layer (as the file numbers the layers: 0 everything, 1 the audio, 2 the
//           media behind the slides, 4 the props, 5 the slide, 8 the audio effects)
//   clearGroup: groupId, groupName: the clear group it clears, which is one of the
//           workspace's (see clearfile.h)
//   stage:  assignments, a list of { screenId, screenName, layoutId, layoutName }, the
//           layout's two empty for a screen that is left as it is
//   prop:   propId, propName, collectionId, collectionName, clear (whether it takes
//           the prop off, where otherwise it puts it on)
//   macro:  macroId, macroName, collectionId, collectionName
//   audio:  audio (the piece of audio, as a row of the audio bin is: see
//           playlistfile.h), and playback ("stop" or "loop") and effect (whether it is
//           a sound effect and not music) beside it. To make one, `item` is the id of
//           the row of the audio bin it is to be a copy of (see audiocue.h)
//   media:  media (the picture or the video, as a row of the media bin is: see
//           playlistfile.h), for a macro: a slide's own media is not one of the
//           actions it lists (see listed()). To make one, `item` is the id of the row
//           of the media bin it is to be a copy of (see PlaylistFile::mediaAction)
//   mediaPlaylist, audioPlaylist: playlistId, playlistName, itemId, itemName, selects,
//           retrigger (Always Retrigger): see playlistactions::describe
//   message: messageId, messageName, and values, a list of { tokenId, name, kind,
//           value }: what the action says the message's tokens are given (see
//           messagefile::actionValues). To make one or change one, only the text
//           tokens' are taken.
//   communication: deviceId, deviceName, and command ("midi", "words", "http" or
//           "other") with what it says to send (see communications::describe)
//   capture: stop (whether it stops the capture, or starts it), and for one that
//           starts it presetId and presetName, of the capture's preset it is started
//           as, empty for as it is set (see captureaction::describe)
namespace actions {

// Whether an action is one of those a cue has beside its slide and its media, which
// are listed with it.
bool listed(const rv::data::Action &action);

QVariantMap describe(const rv::data::Action &action);

// Makes an action what the map says, of the kinds this app runs: a new one, given an
// id, or one that is there, whose id and whatever else it holds are kept. Returns an
// error message, empty on success.
QString build(const QVariantMap &wanted, rv::data::Action *action);

} // namespace actions
