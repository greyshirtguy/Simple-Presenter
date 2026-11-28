#pragma once

#include <QHash>
#include <QObject>
#include <QPointer>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include "showstate.h"

#include <QVariantMap>
#include <functional>
#include <QtQml/qqmlregistration.h>

// What is live: the one place the app keeps it, and the only way it changes.
//
// The operator window asks for things here (this slide is to go live, that prop is to
// be turned over, clear the media), and reads back from here what is then live, to mark
// it in its lists. The rules themselves are not here but in showstate.h, as plain
// values and functions with nothing of Qt Quick about them, so that they can be tested
// by themselves; this is that, given properties QML can bind to and signals for what a
// change asks of the world outside:
//
//   - the output is told what to show by the signals slideShown, slideCleared,
//     mediaShown and mediaCleared (the operator window passes them on to the output
//     window, which knows nothing of presentations);
//   - what plays the audio (AudioLayer, audiolayer.h) is told by audioStarted,
//     musicCleared and soundsCleared, and tells this when a piece comes to its end;
//   - a timer is worked by timerAction;
//   - a message that is to go by itself after so many seconds is counted here, and
//     taken off when its time is up;
//   - the log is told directly.
//
// What the rules need to know of the workspace (its props, macros and stage layouts,
// which a slide's actions name) the operator window keeps handed in, as `props`,
// `macros`, `stageLayouts` and `stageScreens`.
//
// The slides themselves stay with the operator window, which has the presentation as
// it was read: a slide is handed in as it goes live (with the one after it), and that
// is all of the presentation that is kept here.
//
// It is also where a text box linked to the words of the live slide, or of the next,
// gets them. That is what a stage layout is made of: the people on stage read the
// words from boxes like that, laid out as a slide is (see StageLayouts). Such a box is
// drawn by asking here what the words are now (SlideElement does, as it asks Timers for
// a timer's time). The words of a slide are those of its text boxes that show, one
// after another, in the order the slide has them, with no formatting: the box that
// shows them has its own.
//
// There is one of these, which QML reaches by its name.
class Show : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    // The slide layer: whether the show is at a slide, and of which presentation (the
    // row it was opened from and the playlist that row is in, "" for a library). It
    // stays at its slide while the layer is cleared, so that stepping carries on.
    Q_PROPERTY(bool atSlide READ atSlide NOTIFY slideChanged)
    Q_PROPERTY(int liveIndex READ liveIndex NOTIFY slideChanged)
    Q_PROPERTY(QString liveKey READ liveKey NOTIFY slideChanged)
    Q_PROPERTY(QString livePlaylistId READ livePlaylistId NOTIFY slideChanged)
    // Nothing is on the slide layer; and that is because the slide the show is at took
    // itself off, by an action of its own that clears the slide or everything. Such a
    // slide is still the one to mark as live, which is what cueLive says: the slide
    // the show is at is on the output, or would be had it not taken itself off.
    Q_PROPERTY(bool cleared READ cleared NOTIFY slideChanged)
    Q_PROPERTY(bool clearedByCue READ clearedByCue NOTIFY slideChanged)
    Q_PROPERTY(bool cueLive READ cueLive NOTIFY slideChanged)
    // The announcements layer, which has a place in a presentation of its own (see
    // show::State::announcement): the same things said of it. And whether there is
    // anything on the layer, a slide or media: what its clear button goes by.
    Q_PROPERTY(bool announcementAtSlide READ announcementAtSlide NOTIFY announcementChanged)
    Q_PROPERTY(int announcementIndex READ announcementIndex NOTIFY announcementChanged)
    Q_PROPERTY(QString announcementKey READ announcementKey NOTIFY announcementChanged)
    Q_PROPERTY(QString announcementPlaylistId READ announcementPlaylistId NOTIFY announcementChanged)
    Q_PROPERTY(bool announcementLive READ announcementLive NOTIFY announcementChanged)
    Q_PROPERTY(bool announcementCleared READ announcementCleared NOTIFY announcementChanged)
    // Whether the show is to go on by itself from the slide it is at, by that slide's
    // Go To Next Timer or its presentation's Slide Show, and after how many seconds
    // from when the slide went live; and the same for the announcements
    Q_PROPERTY(bool advanceWaiting READ advanceWaiting NOTIFY advanceChanged)
    Q_PROPERTY(double advanceSeconds READ advanceSeconds NOTIFY advanceChanged)
    Q_PROPERTY(bool announcementAdvanceWaiting READ announcementAdvanceWaiting NOTIFY advanceChanged)
    Q_PROPERTY(double announcementAdvanceSeconds READ announcementAdvanceSeconds NOTIFY advanceChanged)
    Q_PROPERTY(bool announcementsOn READ announcementsOn NOTIFY announcementChanged)
    // The media on the announcements layer, as liveMedia is the media layer's, or null
    Q_PROPERTY(QVariant liveAnnouncementMedia READ liveAnnouncementMedia NOTIFY announcementChanged)
    // What is on the media layer, as a map (see catalog.h), or null; and the media
    // playlist it was triggered from, "" if a slide triggered it.
    Q_PROPERTY(QVariant liveMedia READ liveMedia NOTIFY mediaChanged)
    Q_PROPERTY(QString liveMediaPlaylistId READ liveMediaPlaylistId NOTIFY mediaChanged)
    // The video input layer, under the media: the input on it, by its place in the
    // workspace's list of them (see VideoInputs), -1 for none
    Q_PROPERTY(int liveVideoInput READ liveVideoInput NOTIFY videoInputChanged)
    // The audio layer: the music that is playing, as a row of the audio bin (see
    // playlistfile.h) with the number of this playing of it as `play`, or null; the
    // playlist of the bin it was played from, "" if a slide or a macro played it; and
    // the sound effects that are playing, the same, in the order they were started.
    Q_PROPERTY(QVariant liveMusic READ liveMusic NOTIFY audioChanged)
    Q_PROPERTY(QString liveMusicPlaylistId READ liveMusicPlaylistId NOTIFY audioChanged)
    Q_PROPERTY(QVariantList liveSounds READ liveSounds NOTIFY audioChanged)
    // The props that are on, by id, in the order they were turned on: the last is in front.
    Q_PROPERTY(QStringList liveProps READ liveProps NOTIFY propsChanged)
    // The messages that are shown, on their own layer over the props, the same.
    Q_PROPERTY(QStringList liveMessages READ liveMessages NOTIFY messagesChanged)
    // What the stage is being told, "" for nothing: what a text box linked to the
    // stage message shows. And, for the two seconds after it is shown, a beat that
    // goes on and off four times a second: a box set to flash has its flash colour for
    // its fill while this is on (SlideElement reads it, and only such a box does).
    Q_PROPERTY(QString stageMessage READ stageMessage NOTIFY stageMessageChanged)
    Q_PROPERTY(bool stageFlash READ stageFlash NOTIFY stageFlashChanged)
    // The stage layout each stage screen has, by the ids of both; a screen that is not
    // in it has the plain view. And that of the first stage screen, "" for the plain
    // view: the one meant where only one stage screen is spoken of.
    Q_PROPERTY(QVariantMap screenLayouts READ screenLayouts NOTIFY screenLayoutsChanged)
    Q_PROPERTY(QString stageLayoutId READ stageLayoutId WRITE setStageLayoutId NOTIFY screenLayoutsChanged)

    // The look that is live, by id; "" for none, which is every screen getting everything
    // The saved look that was last made live, by id. Setting it makes that look live
    // (see lookAsked); adoptLook() only says which it was.
    Q_PROPERTY(QString lookId READ lookId WRITE setLookId NOTIFY lookChanged)

    // The workspace's things an action can name, as Props, Macros and StageLayouts list them
    Q_PROPERTY(QVariantList props READ props WRITE setProps NOTIFY workspaceChanged)
    // The workspace's copyright display (see ccli.h, CopyrightDisplay): { enabled,
    // license, display, tokens }; and the line it lays over the live slide now, "" for
    // none (see show::State::copyright)
    Q_PROPERTY(QVariantMap copyright READ copyright WRITE setCopyright NOTIFY workspaceChanged)
    Q_PROPERTY(QString copyrightText READ copyrightText NOTIFY copyrightChanged)
    Q_PROPERTY(QVariantList macros READ macros WRITE setMacros NOTIFY workspaceChanged)
    Q_PROPERTY(QVariantList stageLayouts READ stageLayouts WRITE setStageLayouts NOTIFY workspaceChanged)
    Q_PROPERTY(QVariantList stageScreens READ stageScreens WRITE setStageScreens NOTIFY workspaceChanged)
    Q_PROPERTY(QVariantList looks READ looks WRITE setLooks NOTIFY workspaceChanged)
    // Its clear groups, as ClearGroups lists them: what a group's button, F1 and an
    // action that names a group clear
    Q_PROPERTY(QVariantList clearGroups READ clearGroups WRITE setClearGroups NOTIFY workspaceChanged)
    // Its messages, { id, name, seconds } each, as Messages lists them: what an action
    // that names a message shows, and how long one is shown before it goes by itself
    Q_PROPERTY(QVariantList messages READ messages WRITE setMessages NOTIFY workspaceChanged)
    // The logo Clear to Logo puts up: a picture's or a video's file, "" for none (set on
    // the settings screen, Screens; this computer's, kept in the app's settings, as
    // ProPresenter keeps its own in its settings and not in a workspace). And whether it
    // is up now, on the media layer (see show::State::logo).
    Q_PROPERTY(QString logoFile READ logoFile WRITE setLogoFile NOTIFY workspaceChanged)
    Q_PROPERTY(bool logoLive READ logoLive NOTIFY mediaChanged)
    // The open workspace's lists (a Catalog), which an action that plays a playlist of
    // the media bin or of the audio bin asks for that playlist's rows, when it is run
    // and not before (see show::Workspace::playlist). Given once, by the operator window.
    Q_PROPERTY(QObject *catalog READ catalog WRITE setCatalog NOTIFY catalogChanged)

    // The slide that is live and the one that would come next, as maps (see
    // proconvert), or empty maps for none
    Q_PROPERTY(QVariantMap currentSlide READ currentSlide NOTIFY changed)
    Q_PROPERTY(QVariantMap nextSlide READ nextSlide NOTIFY changed)
    // Goes up whenever either changes: read it in a binding to have the binding follow.
    Q_PROPERTY(int revision READ revision NOTIFY changed)
    // The key the chords of the presentation the show is at are written in, and the
    // key they are to be shown in ("" for as written): see chords.h. The window sets
    // both, from the presentation and from the key picked for it, which is a matter
    // of this sitting and is never written to the file.
    Q_PROPERTY(QString originalKey READ originalKey WRITE setOriginalKey NOTIFY changed)
    Q_PROPERTY(QString chordKey READ chordKey WRITE setChordKey NOTIFY changed)

public:
    // Which of a slide's text a link asks for, as ProPresenter's files have it: all of
    // its words; its notes; or the words of its elements of a given name
    enum Source { Words = 0, Notes = 1, ElementNamed = 2 };
    Q_ENUM(Source)
    // How a slide is shown, as slideShown says it: by itself, the media layer left
    // alone; over the media that is playing, which plays on; with media started under it
    enum Showing { Alone = 0, OverMedia = 1, WithMedia = 2 };
    Q_ENUM(Showing)

    using QObject::QObject;

    bool atSlide() const { return m_state.atSlide; }
    int liveIndex() const { return m_state.index; }
    QString liveKey() const { return m_state.key; }
    QString livePlaylistId() const { return m_state.playlistId; }
    bool cleared() const { return m_state.cleared; }
    bool clearedByCue() const { return m_state.clearedByCue; }
    bool cueLive() const { return m_state.cueLive(); }
    bool announcementAtSlide() const { return m_state.announcement.atSlide; }
    int announcementIndex() const { return m_state.announcement.index; }
    QString announcementKey() const { return m_state.announcement.key; }
    QString announcementPlaylistId() const { return m_state.announcement.playlistId; }
    bool announcementLive() const { return m_state.announcementLive(); }
    bool announcementCleared() const { return m_state.announcement.cleared; }
    bool advanceWaiting() const { return m_state.advance.waiting; }
    double advanceSeconds() const { return m_state.advance.seconds; }
    bool announcementAdvanceWaiting() const { return m_state.announcementAdvance.waiting; }
    double announcementAdvanceSeconds() const { return m_state.announcementAdvance.seconds; }
    bool announcementsOn() const { return !m_state.announcement.cleared || m_state.announcementHasMedia; }
    QVariant liveMedia() const;
    QString liveMediaPlaylistId() const { return m_state.mediaPlaylistId; }
    int liveVideoInput() const { return m_state.videoInput; }
    QVariant liveMusic() const;
    QVariant liveAnnouncementMedia() const;
    QString liveMusicPlaylistId() const { return m_state.musicPlaylistId; }
    QVariantList liveSounds() const { return m_state.sounds; }
    QStringList liveProps() const { return m_state.props; }
    QStringList liveMessages() const { return m_state.messages; }
    QString stageMessage() const { return m_state.stageMessage; }
    bool stageFlash() const { return m_stageFlash; }
    QVariantMap screenLayouts() const;
    QString stageLayoutId() const;
    void setStageLayoutId(const QString &id);

    QVariantList props() const { return m_workspace.props; }
    void setProps(const QVariantList &props);
    QVariantMap copyright() const { return m_workspace.copyright; }
    void setCopyright(const QVariantMap &copyright);
    QString copyrightText() const { return m_state.copyright; }
    QVariantList macros() const { return m_workspace.macros; }
    void setMacros(const QVariantList &macros);
    QVariantList stageLayouts() const { return m_workspace.stageLayouts; }
    void setStageLayouts(const QVariantList &layouts);
    QVariantList stageScreens() const { return m_workspace.stageScreens; }
    void setStageScreens(const QVariantList &screens);
    QVariantList looks() const { return m_workspace.looks; }
    void setLooks(const QVariantList &looks);
    QVariantList clearGroups() const { return m_workspace.clearGroups; }
    void setClearGroups(const QVariantList &groups);
    QVariantList messages() const { return m_workspace.messages; }
    void setMessages(const QVariantList &messages);
    QString logoFile() const { return m_workspace.logo.value("path").toString(); }
    void setLogoFile(const QString &file);
    bool logoLive() const { return m_state.logo; }
    QObject *catalog() const { return m_catalog; }
    void setCatalog(QObject *catalog);
    QString lookId() const { return m_state.lookId; }
    void setLookId(const QString &id);

    QVariantMap currentSlide() const { return m_state.cleared ? QVariantMap() : m_state.slide; }
    QVariantMap nextSlide() const { return m_state.next; }
    int revision() const { return m_revision; }
    QString originalKey() const { return m_originalKey; }
    void setOriginalKey(const QString &key);
    QString chordKey() const { return m_chordKey; }
    void setChordKey(const QString &key);

    // A slide goes live: it is shown, with the media it brings, and then its actions
    // are done, in their order. `cue` says which slide and what it is:
    // { key, playlistId, presentation, index, count, slide, next } (see show::Cue).
    // With `withoutMedia`, the slide and its actions and not its media.
    // (`byTimer`: by a Go To Next Timer or a Slide Show running out, see advanceDue.)
    Q_INVOKABLE void goLive(const QVariantMap &cue, bool withoutMedia = false, bool byTimer = false);
    // Where a step of `delta` slides takes the show, for whoever is looking at that
    // presentation (see show::State::stepTarget).
    Q_INVOKABLE int stepTarget(const QString &key, const QString &playlistId, int delta, bool announcements = false,
                               const QVariantList &disabled = {}, int count = -1) const;
    // The places of the slides most likely to go live after the one at `live` (-1 for
    // none of it) of a presentation of `count` slides, best first, by the places that are
    // disabled and those that begin a group (see show::State::likelyNext)
    Q_INVOKABLE QVariantList likelyNext(int live, int count, const QVariantList &disabled, const QVariantList &groupStarts) const;
    // The first place from `from` by `step` of `count` slides that is not disabled, -1 for
    // none (see show::State::enabledFrom): the next slide, as what goes on by itself has it
    Q_INVOKABLE int enabledFrom(int from, int step, int count, const QVariantList &disabled) const;
    // Runs the next On Click build of the slide on show, if Next (`index` -1) or a click
    // on slide `index` of that presentation is to: true if it did (see State::stepBuild).
    Q_INVOKABLE bool stepBuild(const QString &key, const QString &playlistId, int index);
    // The presentation the show is at was read again or put in another order: `cue` is
    // the slide it is at now. Nothing on the output changes.
    Q_INVOKABLE void follow(const QVariantMap &cue);
    // Where the slide at `index` is in a presentation that has been read again, going
    // by the ids of its slides before and after; -1 if it is not there any more.
    Q_INVOKABLE int placeAfterReload(const QStringList &before, int index, const QStringList &after) const;
    // A presentation's file was given another name: a show that is at its row in a
    // library is at the row of the new name (see show::State::renamed).
    Q_INVOKABLE void renamed(const QString &from, const QString &to);
    // The show is at no presentation any more (the workspace was changed).
    Q_INVOKABLE void leavePresentation();

    // Puts media on the media layer; `playlist` is the media playlist it was picked
    // from, if it was. A background that is playing already is left to play on.
    Q_INVOKABLE void showMedia(const QVariantMap &media, const QString &playlist = QString());
    Q_INVOKABLE bool alreadyPlaying(const QVariantMap &media) const;

    // Plays a piece of audio, a row of the audio bin; `playlist` is the playlist of
    // the bin it was picked from, if it was. Music takes the place of the music that
    // is playing, and a sound effect plays over whatever is.
    Q_INVOKABLE void playAudio(const QVariantMap &audio, const QString &playlist = QString());
    // A piece of audio has come to its end, by the number of that playing of it. If it
    // was music that the next of its playlist follows, `rows` being that playlist's
    // rows as they are now, the next is played (see show::State::audioFinished).
    Q_INVOKABLE void audioFinished(int play, const QVariantList &rows);
    // The video on the media layer has played to its end, by its row's id. If it was
    // played from a media playlist whose `rows` (as they are now) say a row follows it,
    // that row is put on the media layer (see show::State::mediaFinished).
    Q_INVOKABLE void mediaFinished(const QString &id, const QVariantList &rows);

    Q_INVOKABLE void clearSlide();
    Q_INVOKABLE void clearMedia();
    // A video input put on its layer, by its place, as a click on it in the media bin
    // does; and the layer cleared
    Q_INVOKABLE void showVideoInput(int index);
    Q_INVOKABLE void clearVideoInput();
    Q_INVOKABLE void clearAnnouncements();
    Q_INVOKABLE void clearProps();
    // The audio layer, which is the music and the sound effects; and the sound
    // effects alone.
    Q_INVOKABLE void clearAudio();
    Q_INVOKABLE void clearAudioEffects();
    Q_INVOKABLE void clearMessages();
    Q_INVOKABLE void clearAll();
    // ProPresenter's Clear to Logo (F12): everything cleared, and the logo put up on the
    // media layer until anything else comes on (see show::State::clearToLogo)
    Q_INVOKABLE void clearToLogo();
    // Clears what a clear group of the workspace clears, by the group's id (see
    // show::State::clearGroup).
    Q_INVOKABLE void clearGroup(const QString &id);

    // Turns a prop on, in front of the others, or off if it is on; or puts it one way.
    Q_INVOKABLE void toggleProp(const QString &id);
    Q_INVOKABLE void setProp(const QString &id, bool on);

    // Shows a message, in front of the others, or hides it if it is shown; or puts it
    // one way. Shown while it is shown, it is shown again: in front, its time started
    // again (see show::State::setMessage).
    Q_INVOKABLE void toggleMessage(const QString &id);
    Q_INVOKABLE void setMessage(const QString &id, bool on);

    // Tells the stage something, which every text box linked to the stage message then
    // shows, those set to flash flashing for two seconds; or stops telling it.
    Q_INVOKABLE void showStageMessage(const QString &text);
    Q_INVOKABLE void hideStageMessage();

    // Runs a macro by hand.
    Q_INVOKABLE void runMacro(const QString &id);
    // A playback marker reached by what plays it, or picked from the transport's Marker
    // menu: its actions are run (see show::State::runMarker). `media` is what it is on,
    // in a few words, for the log.
    Q_INVOKABLE void runMarker(const QVariantMap &marker, const QString &media);
    // A timeline's action cue has come due, `offset` seconds into it (see
    // show::State::runTimelineAction); and a timeline has been paused, the music among
    // its pieces of audio (by their ids) to stop (show::State::stopMusicOf)
    Q_INVOKABLE void runTimelineAction(const QVariantMap &action, double offset, const QString &name, bool entered);
    Q_INVOKABLE void stopMusicOf(const QStringList &ids);
    // Where the markers of a layer's media are kept ("media", "announcements" or "audio":
    // see show::State::placeOf), for the transport to change them; empty for none
    Q_INVOKABLE QVariantMap livePlace(const QString &layer) const { return m_state.placeOf(layer); }
    // The markers kept at `place` have been changed: the layers playing that media go by
    // `markers` from now (see show::State::setMarkers). Returns the layers changed.
    Q_INVOKABLE QStringList setLiveMarkers(const QVariantMap &place, const QVariantList &markers);
    // The volume of the media the slide at `place` brings has been changed: the layers
    // playing that media (or the same `file`, brought by another slide) are played at
    // `volume` from now (see show::State::setVolume). Returns the layers changed.
    Q_INVOKABLE QStringList setLiveVolume(const QVariantMap &place, const QString &file, double volume);

    // Says which saved look the live look came from, without making anything live: what
    // is known from the workspace's file when it is opened (see show::State::adoptLook).
    Q_INVOKABLE void adoptLook(const QString &id);

    // Gives a stage screen a layout, by the ids of both ("" for the plain view).
    Q_INVOKABLE void setStageLayout(const QString &screenId, const QString &layoutId);

    // What an action names, in this workspace (see showstate.h): the prop a prop action
    // is for and the layout a stage action gives this app's stage screen, each as a map
    // or null; that screen; which of a stage action's screens it is; and a stage
    // action's list of screens with this app's given `layout` (null for none), keeping
    // what `existing` (an action, or null for a new one) says of the others.
    Q_INVOKABLE QVariant propOf(const QVariantMap &action) const;
    Q_INVOKABLE QVariant stageLayoutOf(const QVariantMap &action) const;
    Q_INVOKABLE QVariantMap stageScreen() const;
    Q_INVOKABLE int stageAssignmentOf(const QVariantMap &action) const;
    Q_INVOKABLE QVariantList stageAssignments(const QVariant &existing, const QVariant &layout) const;
    // The same for every stage screen at once: the layout an action gives each, as a
    // map from a screen's id to the layout or to null; and an action's list of screens
    // with each screen `layouts` has an entry for given that layout (null to leave it
    // as it is).
    Q_INVOKABLE QVariantMap stageLayoutsOf(const QVariantMap &action) const;
    Q_INVOKABLE QVariantList stageAssignmentsFor(const QVariant &existing, const QVariantMap &layouts) const;

    // What a text box linked to a slide's text shows: of the live slide, or with `next`
    // of the one after it; `source` is a Source and `name` the element name it goes by,
    // if it goes by one; `transform` is what is done to the text on the way, as for
    // text linked from another element (see proconvert). For a slide's notes, their
    // words.
    Q_INVOKABLE QString slideText(bool next, int source, const QString &name, int transform) const;
    // The notes of the live slide, or of the one after it, as the text they are, with
    // their own fonts, sizes and colours (a RichText): what a text box that shows a
    // slide's notes and keeps their formatting draws. Nothing, for a slide with none.
    Q_INVOKABLE QVariant slideNotes(bool next) const;
    // The same words line by line with their chords, for a text box set to draw them:
    // a list of { text, chords: [{ at, name }] }, each chord's place counted along its
    // line and its name already in the key being shown and in `notation` (a
    // chords::Notation). Text that has been transformed on the way has no chords:
    // their places are places in the words as they were written.
    Q_INVOKABLE QVariantList chordLines(bool next, int source, const QString &name, int transform, int notation) const;

signals:
    void copyrightChanged();
    void slideChanged();
    void announcementChanged();
    void mediaChanged();
    void videoInputChanged();
    void audioChanged();
    void propsChanged();
    void messagesChanged();
    // A message has been shown, or shown again while it was shown: what it says and
    // how it looks are to be taken as they are now. (What is drawn of a message is
    // what it was when it was last shown, and not what has been typed into it since.)
    // `values` are the words an action that showed it gives its text tokens, by the
    // token's id, which it is shown with in place of theirs; empty when it was shown
    // from its tab.
    void messageShown(const QString &id, const QVariantMap &values);
    void catalogChanged();
    void stageMessageChanged();
    void stageFlashChanged();
    void screenLayoutsChanged();
    void lookChanged();
    // A saved look is to be made the live one, by hand or by an action: whoever keeps
    // the looks (Looks, by way of the operator window) copies it into the live look.
    void lookAsked(const QString &id);
    void workspaceChanged();
    void changed();

    // What a change asks of the world outside, in the order it is to happen. The slide
    // to show is the one the show is at; `showing` is a Showing, and `media` what is to
    // be started under the slide, for WithMedia.
    void slideShown(int showing, const QVariantMap &media);
    void slideCleared();
    // The slide on show has run another of its On Click builds: `step` is how many it
    // has run (see State::buildStep)
    void buildStepped(int step);
    // A communication device is to be told what `action` says (see Devices)
    void communicate(const QVariantMap &action);
    // The capture is to be started or stopped, as `action` says (see Capture)
    void captureAsked(const QVariantMap &action);
    void mediaShown(const QVariantMap &media);
    void mediaCleared();
    // The same for the announcements layer: the slide the announcements are at is to
    // be shown there, `showing` a Showing and `media` what is to be started under it
    // for WithMedia (nothing, where media that was there is to go and the slide stay);
    // and the layer is to be taken off, slide and media.
    void announcementShown(int showing, const QVariantMap &media);
    void announcementsCleared();
    void advanceChanged();
    // The time is up of a slide that goes on by itself: the slide at `index` of the
    // presentation the show is at (or, with `announcements`, the one the announcements
    // are at) is to go live, which the window does, saying it is by the timer.
    void advanceDue(bool announcements, int index);
    // A piece of audio is to be started (music in place of the music that is playing,
    // a sound effect over what is); the music is to stop; every sound effect is.
    void audioStarted(const QVariantMap &audio);
    void musicCleared();
    void soundsCleared();
    void timerAction(const QVariantMap &action);
    // The timeline of `which` is to stop: "presentation" or "announcements" (a clear
    // group's Stop Timeline, or everything cleared)
    void timelineStopped(const QString &which);
    // The video that is playing on the media layer is to be sent to `seconds` into it
    // and play on from there: a timeline put somewhere in it (show::Effect::MediaSeek)
    void mediaSought(double seconds);

private:
    // Does one thing to the show: says what of it has changed, and then carries out
    // what the change asks of the world outside.
    void change(const std::function<show::Effects()> &what);

    // Counts a message's time, or stops counting it (0 seconds)
    void timeMessage(const QString &id, double seconds);
    // Starts the flashing that follows a stage message being shown, or ends it
    void flashStage(bool start);

    QTimer *advanceTimer(bool announcements);

    show::State m_state;
    show::Workspace m_workspace;
    QPointer<QObject> m_catalog;
    // What counts the time before the show, and the announcements, go on by themselves
    QTimer *m_advance = nullptr;
    QTimer *m_announcementAdvance = nullptr;
    // What counts the time of each message that is to go by itself, by the message's id
    QHash<QString, QTimer *> m_messageTimes;
    // The flashing: its beat, how many more times it is to change, and whether it is on
    QTimer m_flash;
    int m_flashesLeft = 0;
    bool m_stageFlash = false;
    int m_revision = 0;
    QString m_originalKey;
    QString m_chordKey;
};
