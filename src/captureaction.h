#pragma once

#include "action.pb.h"

#include <QString>
#include <QVariantMap>

// ProPresenter's Capture action (type 25 in its file): a slide, a macro, a cue of a
// timeline or an event of the calendar that starts the capture, or stops it. Plain
// rules on the action as ProPresenter's file has it, with nothing of the windows in
// them (tests/unit/tst_captureaction.cpp); what has the capture carries it out
// (Capture, and Main.qml's runCaptureAction).
//
// What the file holds: one of two things. A start, which may name one of the capture's
// presets (by its id and its name, as an action names a macro or a prop); or a stop,
// with whether ProPresenter is to ask before stopping. None of the maintainer's files
// has one, so that this is how ProPresenter writes them is A GUESS from the file format.
//
// What is done with them here: a start that names a preset makes that preset the
// active one and then starts the capture, and one that names none starts it as it is
// set (a GUESS at what a start with no preset means). A stop stops it, and does not
// ask: an action is not something to be answered. Whether ProPresenter was to ask is
// kept as the file has it.
namespace captureaction {

// Whether an action is one.
bool isCapture(const rv::data::Action &action);

// What such an action is, as a map for the rest of the app (see actions.h):
//   { kind: "capture", stop, presetId, presetName, title, label }
// `title` says it in words and `label` is what a row of a menu has, as every action's
// map has them. An action that is not one is an empty map.
QVariantMap describe(const rv::data::Action &action);

// Makes `action` the one `wanted` describes, as describe() puts it: kind, stop, and for
// a start presetId and presetName (empty for none). An action that stops already keeps
// what its stop holds. Returns an error message, empty on success.
QString build(const QVariantMap &wanted, rv::data::Action *action);

} // namespace captureaction
