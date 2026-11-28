#pragma once

#include "capturesettings.h"

#include <QList>
#include <QString>

// A workspace's capture settings, as ProPresenter's file of how the workspace is set up
// has them (Configuration/Workspace: its `record_settings`, a Recording.SettingsDocument).
//
// What the file holds, as the maintainer's own (written by ProPresenter 7) shows it: one
// stream, which is the capture as it is set (its source screen, its encoder, a list of
// destinations, and where ProPresenter's channels go among the capture's); the presets
// that have been saved, each a name and a copy of such a stream; and the active preset,
// which in that file has an id, no name and a copy of the stream, and is what the
// window shows as "No Preset".
//
// What is read and written, and how:
//
//   - The settings are the first stream. A file with none (a workspace ProPresenter has
//     never opened its Capture Settings in, or a new one) has ProPresenter's own
//     starting ones (capturesettings::Settings as it is made), and nothing is written
//     until something is first changed.
//   - A destination is one entry of the stream's list: a file ("disk": where it is
//     saved, and its container) or a server ("rtmp": its address and key). A GUESS, from
//     the list being a list: that a stream with ProPresenter's Save Local Copy ticked
//     has both, the server and then the file. A destination this app cannot use (Resi)
//     is read as what it is and kept until another is chosen.
//   - A change writes only what it changes. The entry of a destination that is kept is
//     altered where it stands (where a file is saved is ProPresenter's own reference to
//     a folder, left exactly as it was until another folder is chosen); one no longer
//     wanted is taken out, since ProPresenter would send to it; the sound's routing is
//     rewritten only if it has come to differ from what the file has, so that a cell
//     clicked and clicked again leaves the file as it was.
//   - The active preset is kept the copy of the stream that ProPresenter keeps it. A
//     setting changed while a named preset is active makes it "No Preset" again (the
//     active preset loses its name and takes a new id; the preset that was saved is not
//     altered). A GUESS: ProPresenter may alter the preset instead.
//   - Presets: saved under a name (a name there already is has its preset replaced),
//     chosen (the stream becomes a copy of the preset's), and removed. Removing one is
//     this app's own: ProPresenter's help speaks only of "Save As".
//
// The file holds a great deal more (screens, looks, masks, sound). As everywhere, a
// change is made by reading the whole file, altering what the change is about and
// writing the whole back, so the rest goes back as it came. These are plain functions
// on a workspace folder (tests/unit/tst_capturefile.cpp).
namespace capturefile {

struct Preset
{
    QString id;
    QString name;
    capturesettings::Settings settings;
};

struct Document
{
    capturesettings::Settings settings;
    QList<Preset> presets;
    // The id of the preset that is active, if it is one of `presets`; or nothing
    QString activePreset;
    // Whether the file says how a capture is set
    bool fromFile = false;
    // What went wrong reading the file, if anything did
    QString error;
};

Document read(const QString &workspace);

// Each of these changes the file and answers with what went wrong, or nothing.
//
// The settings as given
QString write(const QString &workspace, const capturesettings::Settings &settings);
// The settings as they are, saved as a preset of this name, which becomes the active one
QString savePreset(const QString &workspace, const QString &name);
// A preset's settings made the settings, and it the active one
QString choosePreset(const QString &workspace, const QString &id);
QString removePreset(const QString &workspace, const QString &id);

}
