import QtQuick
import QtQuick.Shapes
import QtQuick.Window

// The toolbar across the top of the operator window, which stands in for the title bar
// the window does not have: drag it to move the window, double-click it to maximise.
// On the left it holds what decides what is being worked on: the workspace picker, and
// the button into the editor and back out. Then the name of what is open. On the right,
// the buttons that switch things on and off (Simple View, which has the slides take
// the whole window, this bar included; the media bin; the look; Live, which is the
// capture; the output and stage windows, which are a pair and are drawn as one; the
// settings screen), and the window's own buttons. What works the show itself is not
// here but beside what it works: the transition under the slides, the clears, the
// transport and the timers under the previews.
Rectangle {
    id: toolbar

    // The operator window: what this shows is its state, and what the controls here do is
    // call its functions.
    required property var win
    // Where the middle of the button for Simple View is, from the left of the bar: the
    // button that leaves that view is put in the same place (see SimpleViewToggle).
    readonly property real simpleViewCentre: toolbarControls.x + simpleViewButton.x + simpleViewButton.width / 2

    component WindowButton: AppButton {
        width: 34
        leftPadding: 0
        rightPadding: 0
        font.pixelSize: 15
    }

    height: 48
    color: "#15161a"

    DragHandler {
        target: null
        onActiveChanged: if (active) toolbar.win.startSystemMove()
    }

    TapHandler {
        onDoubleTapped: toolbar.win.visibility = toolbar.win.visibility === Window.Maximized ? Window.Windowed : Window.Maximized
    }

    // The workspace: the folder everything shown comes from. Picking another
    // reloads the app from that one.
    Rectangle {
        id: workspacePicker

        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: workspaceRow.width + 14
        height: 38
        radius: 8
        color: "#23252b"
        border.width: 1
        border.color: "#3a3c42"

        Row {
            id: workspaceRow

            anchors.centerIn: parent
            spacing: 8

            // A folder, which is what a workspace is
            Item {
                objectName: "workspaceIcon"
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 16

                Shape {
                    x: 5
                    y: 1
                    width: 18
                    height: 14
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeColor: "#c8cacf"
                        strokeWidth: 1.5
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin

                        PathSvg {
                            path: "M 1 3 Q 1 1.5 2.5 1.5 H 6.5 L 8.5 3.5 H 15.5 Q 17 3.5 17 5 V 11.5 Q 17 13 15.5 13 H 2.5 Q 1 13 1 11.5 Z"
                        }
                    }
                }
            }

            AppComboBox {
                anchors.verticalCenter: parent.verticalCenter
                // Narrower in a narrow window, which leaves the title some room. (A button
                // narrower than it was, since the Text button came beside Search, so that
                // what comes after them is where it was.)
                width: toolbar.width < 1100 ? 78 : 134
                height: 28
                font.pixelSize: 13
                // Not while a presentation of this one is being edited
                enabled: !toolbar.win.editing
                opacity: enabled ? 1 : 0.5
                model: toolbar.win.catalog.workspaces.map(w => w.name)
                currentIndex: toolbar.win.catalog.workspaces.findIndex(w => w.path === toolbar.win.catalog.workspacePath)
                onActivated: (index) => toolbar.win.switchWorkspace(toolbar.win.catalog.workspaces[index].path)
            }
        }
    }

    // Show mode and edit mode, side by side, the one the window is in lit. Show comes
    // out of whichever editor is up; Edit goes into the editor for the presentation
    // being viewed (and, clicked again, comes back out).
    // Search, the text, and the themes: finding a presentation, changing the look of its
    // words, and giving slides a look
    ToolbarIcon {
        id: searchButton

        objectName: "searchButton"
        anchors.left: workspacePicker.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        kind: "search"
        label: "Search"
        on: toolbar.win.searchOpen
        onClicked: toolbar.win.openSearch()
    }

    // ProPresenter's Text button, after Search as in its toolbar: a popover of formats
    // for the text of the slides being shown (TextFormatPanel). While showing.
    ToolbarIcon {
        id: textButton

        objectName: "textButton"
        anchors.left: searchButton.right
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        kind: "text"
        label: "Text"
        on: toolbar.win.textFormatOpen
        onClicked: toolbar.win.textFormatOpen ? toolbar.win.closeTextFormat() : toolbar.win.openTextFormat(textButton)
    }

    ToolbarIcon {
        id: themesButton

        objectName: "themesButton"
        anchors.left: textButton.right
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        kind: "themes"
        label: "Themes"
        on: toolbar.win.themesOpen
        onClicked: toolbar.win.themesOpen ? toolbar.win.closeThemes() : toolbar.win.openThemes()
    }

    ToolbarIcon {
        id: showButton

        objectName: "showButton"
        anchors.left: themesButton.right
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        kind: "show"
        label: "Show"
        on: !toolbar.win.editing && !toolbar.win.bibleMode
        onClicked: toolbar.win.showMode()
    }

    ToolbarIcon {
        id: editButton

        objectName: "editButton"
        anchors.left: showButton.right
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        kind: "edit"
        label: "Edit"
        on: toolbar.win.editing && !toolbar.win.reflowing
        opacity: toolbar.win.editing || toolbar.win.editTarget() !== undefined ? 1 : 0.4
        // (From the reflow editor it leads to the editor proper, on the same
        // presentation; from the editor proper, back to the show.)
        onClicked: {
            if (toolbar.win.reflowing)
                toolbar.win.editMode()
            else if (toolbar.win.editing)
                toolbar.win.stopEditing()
            else
                toolbar.win.startEditing(toolbar.win.editTarget())
        }
    }

    // The reflow editor: the words of the presentation's slides as a table, for moving
    // them between slides (see ReflowEditor.qml). It is the editor in another of its
    // ways of working, so the button leads into it from the show and from the editor
    // proper alike, and out of it to the show. For a presentation only: dimmed while
    // there is none, and while the props, the stage layouts or a theme are edited.
    ToolbarIcon {
        id: reflowButton

        objectName: "reflowButton"
        readonly property bool available: toolbar.win.reflowing || toolbar.win.canReflow

        anchors.left: editButton.right
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        kind: "reflow"
        label: "Reflow"
        on: toolbar.win.reflowing
        opacity: available ? 1 : 0.4
        onClicked: {
            if (toolbar.win.reflowing)
                toolbar.win.stopEditing()
            else
                toolbar.win.reflowMode()
        }
    }

    // Bible mode (BiblePanel.qml): ProPresenter's Bibles, beside its Show and Edit
    ToolbarIcon {
        id: bibleButton

        objectName: "bibleButton"
        anchors.left: reflowButton.right
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        kind: "bible"
        label: "Bible"
        on: toolbar.win.bibleMode
        onClicked: toolbar.win.bibleModeToggle()
    }

    // The Calendar (CalendarWindow.qml): events that run actions at their times, in a
    // window of its own, as ProPresenter's is; lit while it is open
    ToolbarIcon {
        id: calendarButton

        objectName: "calendarButton"
        anchors.left: bibleButton.right
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        kind: "calendar"
        label: "Calendar"
        on: toolbar.win.calendarOpen
        onClicked: toolbar.win.toggleCalendar()
    }

    // What is open, and the app: in the middle of the window where there is room for it
    // there, and otherwise in what room there is between the Calendar button and the buttons
    // on the right; where that is too little to say anything in, it is left out
    Text {
        readonly property real from: calendarButton.x + calendarButton.width + 14
        readonly property real to: toolbarControls.x - 16

        x: Math.max(from, Math.min((parent.width - width) / 2, to - width))
        anchors.verticalCenter: parent.verticalCenter
        visible: to - from >= 90
        width: Math.max(0, Math.min(implicitWidth, to - from))
        elide: Text.ElideRight
        color: toolbar.win.textColor
        font.pixelSize: 15
        text: toolbar.win.title
    }

    Row {
        id: toolbarControls

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        // The slides and nothing else: see Simple View in Main.qml. Not while the editor
        // is up, which has the window to itself.
        ToolbarIcon {
            id: simpleViewButton

            objectName: "simpleViewButton"
            anchors.verticalCenter: parent.verticalCenter
            width: 64
            kind: "expand"
            label: "Simple View"
            on: toolbar.win.simpleView
            progress: toolbar.win.holdProgress
            opacity: toolbar.win.editing ? 0.4 : 1
            onClicked: {
                if (!toolbar.win.editing)
                    toolbar.win.setSimpleView(!toolbar.win.simpleView, "its button in the toolbar")
            }
        }

        ToolbarIcon {
            anchors.verticalCenter: parent.verticalCenter
            kind: "bin"
            label: "Media"
            on: toolbar.win.mediaBinVisible
            onClicked: toolbar.win.mediaBinVisible = !toolbar.win.mediaBinVisible
        }

        // The look that is live, by name, as ProPresenter's toolbar has it: a click gives
        // the saved looks to make one of them live, and the way to the Looks window.
        ToolbarIcon {
            id: looksButton

            objectName: "looksButton"
            anchors.verticalCenter: parent.verticalCenter
            kind: "looks"
            label: toolbar.win.lookName
            captionWidth: 96
            on: toolbar.win.looksOpen
            opacity: toolbar.win.editing ? 0.4 : 1
            onClicked: {
                if (toolbar.win.looksOpen)
                    toolbar.win.closeLooks()
                else if (!toolbar.win.editing)
                    toolbar.win.showLooksMenu(this)
            }
        }

        // ProPresenter's Live button, where its toolbar has it: after the look, before the
        // switches for the audience and stage screens, with ProPresenter's own picture of
        // a capture (a dot in its rings). With no capture under way it says Live and
        // opens the Capture Settings window. While one runs its picture and its caption,
        // which is then how long the capture has run, are green, yellow or red as the
        // capture is going (see Capture), and it is clicked for how it is going and to
        // stop it. (How ProPresenter 22 draws its button while a capture runs has not
        // been seen: the pictures in its help are of an older one, a green box with the
        // time in it over the preview. The colours are from those; that they are given
        // to the picture and the caption, as this toolbar's other buttons are lit, is a
        // GUESS.)
        ToolbarIcon {
            id: live

            objectName: "liveButton"
            anchors.verticalCenter: parent.verticalCenter
            kind: "live"
            label: on ? Capture.clock : "Live"
            on: Capture.state !== "inactive"
            onInk: toolbar.win.captureColour
            onClicked: {
                if (on)
                    toolbar.win.showMenu(toolbar.win.captureMenuItems(), live, 0, live.height + 4)
                else
                    toolbar.win.toggleCapture()
            }
        }

        // The two windows the show goes out through, each switched on and off by its
        // half: one control, with a line down the middle
        Rectangle {
            objectName: "outputToggles"
            anchors.verticalCenter: parent.verticalCenter
            width: outputToggles.width + 2
            height: 40
            radius: 8
            color: "#23252b"
            border.width: 1
            border.color: "#3a3c42"

            Row {
                id: outputToggles

                anchors.centerIn: parent

                ToolbarIcon {
                    objectName: "outputToggle"
                    height: 38
                    kind: "screens"
                    label: "Output"
                    on: toolbar.win.outputEnabled
                    onClicked: toolbar.win.outputEnabled = !toolbar.win.outputEnabled
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 26
                    color: "#3a3c42"
                }

                ToolbarIcon {
                    objectName: "stageToggle"
                    height: 38
                    kind: "stage"
                    label: "Stage"
                    on: toolbar.win.stageEnabled
                    onClicked: toolbar.win.stageEnabled = !toolbar.win.stageEnabled
                }
            }
        }

        ToolbarIcon {
            anchors.verticalCenter: parent.verticalCenter
            kind: "settings"
            label: "Settings"
            onClicked: toolbar.win.settingsOpen = true
        }

        // The guide (GuideWindow.qml): what is this app's own, what it does not do, its keys.
        // Small, being seldom wanted; lit while it is open.
        AppButton {
            objectName: "guideButton"
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            leftPadding: 0
            rightPadding: 0
            font.pixelSize: 13
            font.bold: true
            text: "?"
            highlighted: toolbar.win.guideOpen
            onClicked: toolbar.win.toggleGuide()
        }

        // Sets the switches apart from the window's own buttons
        Item {
            width: 8
            height: 1
        }

        WindowButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "–"
            onClicked: toolbar.win.showMinimized()
        }

        WindowButton {
            anchors.verticalCenter: parent.verticalCenter
            text: toolbar.win.visibility === Window.Maximized ? "❐" : "□"
            onClicked: toolbar.win.visibility = toolbar.win.visibility === Window.Maximized ? Window.Windowed : Window.Maximized
        }

        WindowButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "✕"
            onClicked: toolbar.win.close()
        }
    }
}
