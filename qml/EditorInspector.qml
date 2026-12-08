import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
import SimplePresenterApp

// The properties of the element picked in the editor, in two parts as ProPresenter has
// them: its shape (where it is, its fill, stroke and shadow, and when it shows) and its
// text (font, colour, alignment, outline, shadow, and where the text comes from). And,
// for a presentation's slides and a theme's, a third, Build: the element's builds, or
// with nothing picked the slide's (EditorBuilds, which is made only while the tab is
// chosen).
// Nothing here changes anything itself: each control reports what it was set to through
// setProperties or setFormat. Sliders and colours being dragged report as they go, with
// `interim` set, and settle() when they stop.
Rectangle {
    id: inspector

    // The picked element, a map as proconvert describes, or null; and all the elements
    // of its slide, which are what it can be linked to
    property var element: null
    property var elements: []
    // The format of the text being worked on: a map as RichText::formatAt gives, or null
    property var format: null
    // Whether that is a selection in text being edited, rather than all of the text
    property bool selection: false
    // The installed font families
    property var families: []
    property var setProperties: (changes, interim) => {}
    // Shows a menu (see PopupMenu) by an item, at a place in it
    property var showMenu: (items, item, x, y) => {}
    // Asks for a media file to fill the element with
    property var chooseMedia: () => {}
    // Brings up the Media Inspector on the picked element's media
    property var inspectMedia: () => {}
    // The same for a media fill of its words: a file to fill them with, and the Media
    // Inspector on the one they have
    property var chooseTextMedia: () => {}
    property var inspectTextMedia: () => {}
    // Shows a file in the file manager, picked (Catalog.showInFolder)
    property var showInFolder: (path) => {}
    property var setFormat: (format, interim) => {}
    property var settle: () => {}
    // The Color Triggers kept as the default ([{ time, color }]), in the app's own
    // settings, and how one is kept (Main.qml)
    property var colorTriggerDefault: []
    property var saveColorTriggerDefault: (list) => {}
    property string tab: "shape"
    // Whether the slides have builds here (a presentation's and a theme's do), and
    // whether they can have a transition of their own (a presentation's can); and, while
    // the Build tab is chosen, what EditorBuilds is handed: the slide's builds, its own
    // transition and its presentation's, and the calls that change them
    property bool buildable: false
    // Whether what is open is a presentation, which has a fourth tab, Presentation: the
    // size of its slides (see slidesize.h: { width, height, uniform }, as the editor has
    // it) and how they are made another size, and its copyright details (see ccli.h),
    // what they are, and how one is changed (each an error message back, "" when kept)
    property bool hasPresentationTab: false
    property var slideSize: ({})
    property var setSlideSize: (width, height) => ""
    property var copyright: ({})
    property var setCopyright: (changes) => ""
    property bool ownTransition: true
    property var builds: []
    property var slideTransition: undefined
    property var presentationTransition: ({})
    property var addBuild: (element, out, transition) => ""
    property var removeBuild: (id) => {}
    property var changeBuild: (id, changes) => {}
    property var moveBuild: (id, index) => {}
    property var setSlideTransition: (transition) => {}
    property var pickElement: (id) => {}

    // A value was typed in; whoever had the keyboard can have it back.
    signal finished

    readonly property var others: element ? elements.filter(e => e.id !== element.id) : []
    // Their names, as a list that only changes when a name does, so that the drop-downs
    // listing them are not rebuilt by every other change to the slide. (An element may
    // have no name, so whether there are any is counted and not read off the names.)
    readonly property int otherCount: others.length
    readonly property string otherNamesJoined: others.map(e => inspector.oneLine(e.name)).join("\n")
    readonly property var otherNames: otherCount === 0 ? [] : otherNamesJoined.split("\n")
    readonly property var transforms: ["As it is", "On one line", "A word to a line", "A letter to a line"]
    // The workspace's timers, which are the other thing an element's text can be linked
    // to, and their names as a list that only changes when a name does
    readonly property var timers: Timers.timers
    readonly property string timerNamesJoined: timers.map(t => inspector.oneLine(t.name)).join("\n")
    readonly property var timerNames: timers.length === 0 ? [] : timerNamesJoined.split("\n")
    // How a part of a timer's time can be written, in the order ProPresenter offers
    // them, and the style each is in the file (Timers.Style)
    readonly property var timerStyleNames: ["Hidden", "Two digits", "One digit", "Two digits, hidden at 0",
                                            "One digit, hidden at 0"]
    readonly property var timerStyles: [Timers.None, Timers.Long, Timers.Short, Timers.RemoveLong, Timers.RemoveShort]
    // The five ways a clock's date or time can be written, in the file's order (see
    // clocktext.h), by ProPresenter's names for them
    readonly property var clockStyles: ["None", "Short", "Medium", "Long", "Full"]
    // The four parts, with the key each is under in an element and how a newly linked
    // box has it: hours when there are any, then minutes and seconds
    readonly property var timerParts: [
        { caption: "Hours", key: "linkTimerHours", usual: Timers.RemoveShort },
        { caption: "Minutes", key: "linkTimerMinutes", usual: Timers.Long },
        { caption: "Seconds", key: "linkTimerSeconds", usual: Timers.Long },
        { caption: "Hundredths", key: "linkTimerHundredths", usual: Timers.None }
    ]

    function oneLine(name) {
        return name.replace(/\s+/g, " ").trim()
    }

    // The amount of a blur of what is behind already on the slide, of words or of a box,
    // which a new one shares, as ProPresenter shares it; or 0.5 (A GUESS at where
    // ProPresenter's starts, from its picture, its slider halfway)
    function slideBlur() {
        for (const element of elements) {
            const ones = (element.fills?.text ?? []).concat(element.boxFill ? [element.boxFill] : [])
            const blur = ones.find(one => one.kind === "blur")
            if (blur)
                return blur.amount
        }
        return 0.5
    }

    color: "#2b2d31"

    component Caption: Text {
        width: 72
        color: "#9a9da3"
        font.pixelSize: 11
        font.capitalization: Font.AllUppercase
        elide: Text.ElideRight
    }

    // A caption with controls after it, or with no caption, controls from the edge
    component Line: Item {
        property alias caption: label.text
        default property alias controls: row.data

        width: parent.width
        height: Math.max(30, row.height + 4)

        Caption {
            id: label

            anchors.verticalCenter: parent.verticalCenter
        }

        Row {
            id: row

            x: label.text === "" ? 0 : 78
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
        }
    }

    // The same with a tick box for a caption
    component CheckLine: Item {
        property alias text: check.text
        property alias checked: check.checked
        default property alias controls: row.data

        signal toggled(bool checked)

        width: parent.width
        height: 30

        AppCheck {
            id: check

            width: 76
            anchors.verticalCenter: parent.verticalCenter
            onToggled: (checked) => parent.toggled(checked)
        }

        Row {
            id: row

            x: 78
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
        }
    }

    // A drop-down that shows `choice` and reports another with chosen(). A ComboBox
    // goes back to its first entry whenever its list changes, and the lists here change
    // with the slide, so this puts it back.
    component Choice: AppComboBox {
        property int choice: 0

        signal chosen(int index)

        height: 28
        font.pixelSize: 13
        onChoiceChanged: currentIndex = choice
        onModelChanged: currentIndex = choice
        Component.onCompleted: currentIndex = choice
        // Put back first: reporting the choice may rebuild whatever this is part of.
        onActivated: (index) => {
            currentIndex = choice
            chosen(index)
        }
    }

    // A small caption in front of a control, within a Line
    component Tag: Text {
        anchors.verticalCenter: parent.verticalCenter
        color: "#9a9da3"
        font.pixelSize: 12
    }

    component Heading: Item {
        property alias text: title.text

        width: parent.width
        height: 34

        Rectangle {
            y: 8
            width: parent.width
            height: 1
            color: "#3f4248"
        }

        Text {
            id: title

            y: 15
            color: "#e6e6e6"
            font.pixelSize: 12
            font.bold: true
        }
    }

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        color: "#9a9da3"
        font.pixelSize: 12
    }

    // Angle, offset and blur of a shadow whose keys start with `which`
    component ShadowLine: Line {
        property string which

        Tag {
            text: "Angle"
        }

        NumberField {
            width: 44
            from: 0
            to: 360
            step: 5
            value: inspector.element ? inspector.element[which + "Angle"] : 0
            onEdited: (value) => inspector.setProperties({ [which + "Angle"]: value }, false)
            onFinished: inspector.finished()
        }

        Tag {
            text: "Offset"
        }

        NumberField {
            width: 40
            from: 0
            to: 500
            value: inspector.element ? inspector.element[which + "Offset"] : 0
            onEdited: (value) => inspector.setProperties({ [which + "Offset"]: value }, false)
            onFinished: inspector.finished()
        }

        Tag {
            text: "Blur"
        }

        NumberField {
            width: 40
            from: 0
            to: 500
            value: inspector.element ? inspector.element[which + "Radius"] : 0
            onEdited: (value) => inspector.setProperties({ [which + "Radius"]: value }, false)
            onFinished: inspector.finished()
        }
    }

    onBuildableChanged: {
        if (!buildable && tab === "build")
            tab = "shape"
    }
    onHasPresentationTabChanged: {
        if (!hasPresentationTab && tab === "presentation")
            tab = "shape"
    }

    // Shape and Text, and Build
    Row {
        id: tabs

        // (And a presentation's Presentation tab: what is the whole presentation's. That
        // ProPresenter's editor has a Presentation tab, with the presentation's size in
        // it and a warning sign where that is no screen's, is KNOWN, from its help
        // ("Warning Signs in ProPresenter"); and its help on the editor says that the
        // panel shows the presentation's size, its transition and its copyright
        // details. Its copyright details are there here too, as they were in a tab of
        // their own, Copyright, until the size came; the transition is in Build. What
        // else is in ProPresenter's tab, and how it is laid out, is A GUESS.)
        readonly property var shown: [{ name: "Shape", tab: "shape" }, { name: "Text", tab: "text" }]
                                     .concat(inspector.buildable ? [{ name: "Build", tab: "build" }] : [])
                                     .concat(inspector.hasPresentationTab ? [{ name: "Presentation", tab: "presentation", share: 1.6 }] : [])
        // The tabs share the width equally, but for a longer name, which has more of it
        readonly property real shares: shown.reduce((sum, each) => sum + (each.share ?? 1), 0)

        x: 12
        y: 10
        spacing: 6

        Repeater {
            model: tabs.shown

            delegate: Rectangle {
                required property var modelData

                objectName: "tab" + modelData.name
                width: (inspector.width - 24 - 6 * (tabs.shown.length - 1)) * (modelData.share ?? 1) / tabs.shares
                height: 28
                radius: 6
                color: inspector.tab === modelData.tab ? "#ff8a1f" : tabMouse.containsMouse ? "#45484e" : "#3a3c42"

                Text {
                    anchors.centerIn: parent
                    color: inspector.tab === parent.modelData.tab ? "black" : "#e6e6e6"
                    font.pixelSize: 13
                    font.bold: inspector.tab === parent.modelData.tab
                    text: parent.modelData.name
                }

                MouseArea {
                    id: tabMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: inspector.tab = parent.modelData.tab
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        width: parent.width - 48
        visible: inspector.element === null && inspector.tab !== "build" && inspector.tab !== "presentation"
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: "#9a9da3"
        font.pixelSize: 13
        text: "Click an element on the slide, or in the list, to change it."
    }

    Flickable {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: tabs.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: 8
        contentHeight: (inspector.tab === "shape" ? shapeTab.height : inspector.tab === "build" ? buildTab.height
                        : inspector.tab === "presentation" ? presentationTab.height : textTab.height) + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        visible: inspector.element !== null || inspector.tab === "build" || inspector.tab === "presentation"

        ScrollBar.vertical: ScrollBar {}

        KineticWheel {}

        // The shape
        Column {
            id: shapeTab

            x: 12
            width: parent.width - 26
            visible: inspector.tab === "shape"

            Line {
                caption: "Name"

                AppTextField {
                    id: nameField

                    function show() {
                        text = inspector.element ? inspector.element.name : ""
                    }

                    width: shapeTab.width - 78
                    height: 26
                    font.pixelSize: 12
                    onEditingFinished: {
                        const name = text.trim()
                        if (inspector.element && name !== "" && name !== inspector.element.name)
                            inspector.setProperties({ name: name }, false)
                        show()
                    }
                    onAccepted: inspector.finished()
                    Keys.onEscapePressed: {
                        show()
                        inspector.finished()
                    }
                    Component.onCompleted: show()

                    Connections {
                        target: inspector

                        function onElementChanged() {
                            if (!nameField.activeFocus)
                                nameField.show()
                        }
                    }
                }
            }

            Line {
                caption: "Position"

                Tag {
                    text: "X"
                }

                NumberField {
                    decimals: 1
                    value: inspector.element ? inspector.element.x : 0
                    onEdited: (value) => inspector.setProperties({ x: value }, false)
                    onFinished: inspector.finished()
                }

                Tag {
                    text: "Y"
                }

                NumberField {
                    decimals: 1
                    value: inspector.element ? inspector.element.y : 0
                    onEdited: (value) => inspector.setProperties({ y: value }, false)
                    onFinished: inspector.finished()
                }
            }

            Line {
                caption: "Size"

                Tag {
                    text: "W"
                }

                NumberField {
                    decimals: 1
                    from: 1
                    value: inspector.element ? inspector.element.width : 0
                    onEdited: (value) => inspector.setProperties({ width: value }, false)
                    onFinished: inspector.finished()
                }

                Tag {
                    text: "H"
                }

                NumberField {
                    decimals: 1
                    from: 1
                    value: inspector.element ? inspector.element.height : 0
                    onEdited: (value) => inspector.setProperties({ height: value }, false)
                    onFinished: inspector.finished()
                }
            }

            // How far it is turned, clockwise about its middle. (Dragging a corner
            // handle with Ctrl held turns it too.)
            Line {
                caption: "Rotation"

                NumberField {
                    id: turnField

                    objectName: "rotation"
                    decimals: 1
                    from: -360
                    to: 360
                    suffix: "°"
                    // ProPresenter writes a whole turn for none
                    value: inspector.element ? (inspector.element.rotation % 360 + 360) % 360 : 0
                    onEdited: (value) => inspector.setProperties({ rotation: value }, false)
                    onFinished: inspector.finished()
                }

                IconButton {
                    width: 26
                    text: "−"
                    onClicked: inspector.setProperties({ rotation: Math.round(turnField.value) - 1 }, false)
                }

                IconButton {
                    width: 26
                    text: "+"
                    onClicked: inspector.setProperties({ rotation: Math.round(turnField.value) + 1 }, false)
                }
            }

            Line {
                caption: "Opacity"

                AppSlider {
                    width: shapeTab.width - 78 - 60
                    anchors.verticalCenter: parent.verticalCenter
                    from: 0
                    to: 1
                    value: inspector.element ? inspector.element.opacity : 1
                    onMoved: inspector.setProperties({ opacity: Math.round(value * 100) / 100 }, true)
                    onPressedChanged: {
                        if (!pressed)
                            inspector.settle()
                    }
                }

                NumberField {
                    width: 52
                    from: 0
                    to: 100
                    step: 5
                    suffix: "%"
                    value: inspector.element ? Math.round(inspector.element.opacity * 100) : 100
                    onEdited: (value) => inspector.setProperties({ opacity: value / 100 }, false)
                    onFinished: inspector.finished()
                }
            }

            Heading {
                text: "Fill"
            }

            // What it is filled with: a colour, a gradient from one colour to another, a
            // picture, a Screen Preview, which is what one of the workspace's screens is
            // showing (see ScreenPicture), a picture of the slide that is live or of the
            // next (SlidePicture: ProPresenter's stage layouts' Current Slide and Next
            // Slide), one of the workspace's video inputs, live (see VideoInputs), or a
            // blur or an invert of what is behind the box (TextFills), as ProPresenter's
            // fill menu has them. Choosing a kind turns the fill on. A Screen Preview
            // starts as the first audience screen, a slide's picture as the live slide's, a
            // video input as the first input, a blur at the amount of one already on the
            // slide. (Where Slide Image, Video Input, Background Blur and Background Invert
            // are in the menu, and the first's name, are GUESSES at ProPresenter's, whose
            // stage editor adds a slide's picture as a thing of its own; the last two are
            // its Text tab's names, and have its Text tab's controls, as the maintainer
            // says ProPresenter's Shape tab has.)
            CheckLine {
                id: fillLine

                readonly property string kind: inspector.element ? inspector.element.fillKind : "none"

                text: "Fill"
                checked: inspector.element ? inspector.element.fillOn : false
                onToggled: (checked) => inspector.setProperties({ fillOn: checked }, false)

                Choice {
                    objectName: "fillKind"
                    width: shapeTab.width - 78
                    model: ["Colour", "Gradient", "Media", "Screen Preview", "Slide Image", "Video Input", "Background Blur", "Background Invert"]
                    choice: fillLine.kind === "gradient" ? 1 : fillLine.kind === "media" ? 2 : fillLine.kind === "screen" ? 3
                          : fillLine.kind === "slideImage" ? 4 : fillLine.kind === "input" ? 5 : fillLine.kind === "blur" ? 6
                          : fillLine.kind === "invert" ? 7 : 0
                    onChosen: (index) => {
                        if (index === 6) {
                            if (fillLine.kind !== "blur")
                                inspector.setProperties({ fillKind: "blur", fillBlurAmount: inspector.slideBlur(), fillOn: true }, false)
                        } else if (index === 7) {
                            if (fillLine.kind !== "invert")
                                inspector.setProperties({ fillKind: "invert", fillOn: true }, false)
                        } else if (index === 2) {
                            inspector.chooseMedia()
                        } else if (index === 5) {
                            if (fillLine.kind !== "input")
                                inspector.setProperties({ fillKind: "input", fillInputIndex: 0, fillOn: true }, false)
                        } else if (index === 4) {
                            if (fillLine.kind !== "slideImage")
                                inspector.setProperties({ fillKind: "slideImage", fillSlideNext: false, fillOn: true }, false)
                        } else if (index === 3) {
                            if (fillLine.kind !== "screen") {
                                const first = Screens.audience[0] ?? Screens.screens[0]
                                inspector.setProperties({ fillKind: "screen", fillScreenId: first ? first.id : "",
                                                          fillScreenName: first ? first.name : "", fillOn: true }, false)
                            }
                        } else {
                            inspector.setProperties({ fillKind: index === 1 ? "gradient" : "color", fillOn: true }, false)
                        }
                    }
                }
            }

            Line {
                caption: "Colour"
                visible: fillLine.kind !== "gradient" && fillLine.kind !== "media" && fillLine.kind !== "screen" && fillLine.kind !== "input"
                         && fillLine.kind !== "blur" && fillLine.kind !== "invert" && fillLine.kind !== "slideImage"

                // Picking a colour turns the fill on, and makes it a plain colour.
                ColorButton {
                    value: inspector.element ? inspector.element.fillColor : "black"
                    onChanging: (value) => inspector.setProperties({ fillColor: value, fillOn: true }, true)
                    onPicked: (value) => inspector.setProperties({ fillColor: value, fillOn: true }, false)
                    onClosed: inspector.finished()
                }
            }

            // A blur of what is behind: as the Text tab's (see there), made only for a box
            // with one
            Loader {
                width: parent.width
                // (Its content's height, and none once it is unloaded, which a Loader does not
                // go back to by itself)
                height: item ? item.implicitHeight : 0
                active: fillLine.kind === "blur"

                sourceComponent: Column {
                    id: boxBlur

                    readonly property var blur: inspector.element && inspector.element.boxFill ? inspector.element.boxFill : ({})

                    Line {
                        caption: "Saturation"

                        AppSlider {
                            objectName: "boxBlurSaturation"
                            width: shapeTab.width - 78
                            anchors.verticalCenter: parent.verticalCenter
                            from: 0
                            to: 2
                            value: boxBlur.blur.saturation ?? 1
                            onMoved: inspector.setProperties({ fillBlurSaturation: Math.round(value * 100) / 100 }, true)
                            onPressedChanged: {
                                if (!pressed)
                                    inspector.settle()
                            }
                        }
                    }

                    Line {
                        caption: "Blur"

                        AppSlider {
                            objectName: "boxBlurAmount"
                            width: shapeTab.width - 78
                            anchors.verticalCenter: parent.verticalCenter
                            from: 0
                            to: 1
                            value: boxBlur.blur.amount ?? 0.5
                            onMoved: inspector.setProperties({ fillBlurAmount: Math.round(value * 1000) / 1000 }, true)
                            onPressedChanged: {
                                if (!pressed)
                                    inspector.settle()
                            }
                        }
                    }

                    Note {
                        text: "Blur percentage is shared among all objects on a slide."
                    }
                }
            }

            // From the first colour to the second, along the angle: 0 is to the right
            // and the angle turns anticlockwise, so 270 is downwards.
            Line {
                caption: "Colours"
                visible: fillLine.kind === "gradient"

                ColorButton {
                    objectName: "gradientFrom"
                    value: inspector.element ? inspector.element.fillGradientFrom : "white"
                    onChanging: (value) => inspector.setProperties({ fillGradientFrom: value }, true)
                    onPicked: (value) => inspector.setProperties({ fillGradientFrom: value }, false)
                    onClosed: inspector.finished()
                }

                ColorButton {
                    objectName: "gradientTo"
                    value: inspector.element ? inspector.element.fillGradientTo : "black"
                    onChanging: (value) => inspector.setProperties({ fillGradientTo: value }, true)
                    onPicked: (value) => inspector.setProperties({ fillGradientTo: value }, false)
                    onClosed: inspector.finished()
                }

                Tag {
                    text: "Angle"
                }

                NumberField {
                    objectName: "gradientAngle"
                    width: 52
                    from: 0
                    to: 359
                    step: 15
                    suffix: "°"
                    value: inspector.element ? Math.round(inspector.element.fillGradientAngle) : 0
                    onEdited: (value) => inspector.setProperties({ fillGradientAngle: value }, false)
                    onFinished: inspector.finished()
                }
            }

            Line {
                caption: "File"
                visible: fillLine.kind === "media"

                Text {
                    width: shapeTab.width - 78 - 90
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideMiddle
                    color: inspector.element && inspector.element.fillMediaPath === "" ? "#d07070" : "#e6e6e6"
                    font.pixelSize: 12
                    text: inspector.element ? inspector.element.fillMediaName : ""
                }

                AppButton {
                    width: 84
                    height: 26
                    font.pixelSize: 12
                    text: "Choose…"
                    onClicked: inspector.chooseMedia()
                }
            }

            // All that can be set about the media, ProPresenter's Media Inspector
            // (MediaInspector.qml), of which the scale below is one
            Line {
                caption: "Media"
                visible: fillLine.kind === "media"

                AppButton {
                    objectName: "fillInspector"
                    height: 26
                    font.pixelSize: 12
                    text: "Inspector…"
                    enabled: inspector.element !== null && inspector.element.fillMediaPath !== ""
                    opacity: enabled ? 1 : 0.45
                    onClicked: inspector.inspectMedia()
                }
            }

            // Which of the workspace's video inputs, by its place in the list, as the file
            // names it: one past the end of the list is shown as its number, and draws
            // nothing until there is an input there.
            Line {
                caption: "Input"
                visible: fillLine.kind === "input"

                Choice {
                    readonly property var inputs: VideoInputs.inputs
                    readonly property int index: inspector.element ? inspector.element.fillInputIndex ?? 0 : 0

                    objectName: "fillInput"
                    width: shapeTab.width - 78
                    model: index < inputs.length ? inputs.map(input => input.name) : inputs.map(input => input.name).concat(["Video input " + (index + 1) + " (none here)"])
                    choice: Math.min(index, inputs.length)
                    onChosen: (chosen) => {
                        if (chosen < inputs.length && chosen !== index)
                            inspector.setProperties({ fillInputIndex: chosen }, false)
                    }
                }
            }

            Line {
                caption: "Scale"
                visible: fillLine.kind === "media" || fillLine.kind === "input"

                Choice {
                    objectName: "mediaScale"
                    width: shapeTab.width - 78
                    model: ["Scale to Fit", "Scale to Fill", "Stretch to Fill"]
                    choice: inspector.element ? inspector.element.fillMediaScale : 0
                    onChosen: (index) => inspector.setProperties({ fillMediaScale: index }, false)
                }
            }

            // Which slide a slide's picture is of: the one that is live, or the next
            Line {
                caption: "Slide"
                visible: fillLine.kind === "slideImage"

                Choice {
                    objectName: "fillSlide"
                    width: shapeTab.width - 78
                    model: ["Current Slide", "Next Slide"]
                    choice: inspector.element && inspector.element.fillSlideNext === true ? 1 : 0
                    onChosen: (index) => {
                        if ((index === 1) !== (inspector.element.fillSlideNext === true))
                            inspector.setProperties({ fillSlideNext: index === 1 }, false)
                    }
                }
            }

            // Which screen a Screen Preview is of: any of the workspace's, audience or
            // stage, by name. One the link names that this workspace does not have is
            // shown as the link names it, and nothing is drawn for it.
            Line {
                caption: "Screen"
                visible: fillLine.kind === "screen"

                Choice {
                    id: screenChoice

                    readonly property var screens: Screens.screens
                    readonly property int found: {
                        const element = inspector.element
                        if (!element || element.fillKind !== "screen")
                            return -1
                        const byId = screens.findIndex(screen => screen.id === element.fillScreenId)
                        return byId >= 0 ? byId : screens.findIndex(screen => screen.name === element.fillScreenName)
                    }

                    objectName: "fillScreen"
                    width: shapeTab.width - 78
                    model: found >= 0 || !inspector.element ? screens.map(screen => screen.name)
                                                            : screens.map(screen => screen.name).concat([inspector.element.fillScreenName + " (not here)"])
                    choice: found >= 0 ? found : screens.length
                    onChosen: (index) => {
                        if (index < screens.length && index !== found)
                            inspector.setProperties({ fillScreenId: screens[index].id, fillScreenName: screens[index].name }, false)
                    }
                }
            }

            AppCheck {
                width: parent.width
                visible: fillLine.kind !== "gradient" && fillLine.kind !== "media" && fillLine.kind !== "screen" && fillLine.kind !== "input"
                         && fillLine.kind !== "slideImage"
                text: "Only behind the lines of text"
                checked: inspector.element ? inspector.element.fillLinesOnly : false
                onToggled: (checked) => inspector.setProperties({ fillLinesOnly: checked }, false)
            }

            Note {
                topPadding: 4
                visible: inspector.element !== null && (fillLine.kind === "other"
                         || (fillLine.kind === "media" && (inspector.element.fillMediaVideo || inspector.element.fillMediaPath === "")))
                text: fillLine.kind === "other"
                      ? "This element is filled with something that is not drawn here yet. It is kept as it is unless another fill is chosen, which replaces it."
                      : inspector.element && inspector.element.fillMediaPath === ""
                        ? "That file is not in this workspace or where it was when it was chosen, so nothing is drawn for it."
                        : "A video as a fill is kept in the file but not drawn here yet: only pictures are."
            }

            // The corners of a rounded rectangle, which the handle on its top edge also sets
            Line {
                caption: "Corners"
                visible: inspector.element !== null && inspector.element.shape === "roundedRectangle"

                AppSlider {
                    objectName: "roundness"
                    width: shapeTab.width - 78
                    anchors.verticalCenter: parent.verticalCenter
                    from: 0
                    to: 0.5
                    value: inspector.element ? inspector.element.roundness : 0
                    onMoved: inspector.setProperties({ roundness: Math.round(value * 1000) / 1000 }, true)
                    onPressedChanged: {
                        if (!pressed)
                            inspector.settle()
                    }
                }
            }

            // Edges that fade out, for a rectangle, a rounded one or an ellipse
            CheckLine {
                text: "Feather"
                visible: inspector.element !== null && inspector.element.shape !== "arrow" && inspector.element.shape !== "other"
                checked: inspector.element ? inspector.element.featherOn : false
                onToggled: (checked) => inspector.setProperties({ featherOn: checked }, false)

                AppSlider {
                    objectName: "feather"
                    width: shapeTab.width - 78
                    anchors.verticalCenter: parent.verticalCenter
                    from: 0
                    to: 0.5
                    value: inspector.element ? inspector.element.featherRadius : 0
                    onMoved: inspector.setProperties({ featherRadius: Math.round(value * 1000) / 1000, featherOn: true }, true)
                    onPressedChanged: {
                        if (!pressed)
                            inspector.settle()
                    }
                }
            }

            Heading {
                text: "Stroke"
            }

            CheckLine {
                text: "Stroke"
                checked: inspector.element ? inspector.element.strokeOn : false
                onToggled: (checked) => inspector.setProperties({ strokeOn: checked }, false)

                ColorButton {
                    value: inspector.element ? inspector.element.strokeColor : "white"
                    onChanging: (value) => inspector.setProperties({ strokeColor: value, strokeOn: true }, true)
                    onPicked: (value) => inspector.setProperties({ strokeColor: value, strokeOn: true }, false)
                    onClosed: inspector.finished()
                }

                Tag {
                    text: "Width"
                }

                NumberField {
                    width: 46
                    decimals: 1
                    from: 0
                    to: 200
                    value: inspector.element ? inspector.element.strokeWidth : 0
                    onEdited: (value) => inspector.setProperties({ strokeWidth: value }, false)
                    onFinished: inspector.finished()
                }
            }

            Heading {
                text: "Shadow"
            }

            CheckLine {
                text: "Shadow"
                checked: inspector.element ? inspector.element.shadowEnabled : false
                onToggled: (checked) => inspector.setProperties({ shadowEnabled: checked }, false)

                ColorButton {
                    value: inspector.element ? inspector.element.shadowColor : "black"
                    onChanging: (value) => inspector.setProperties({ shadowColor: value, shadowEnabled: true }, true)
                    onPicked: (value) => inspector.setProperties({ shadowColor: value, shadowEnabled: true }, false)
                    onClosed: inspector.finished()
                }
            }

            ShadowLine {
                which: "shadow"
            }

            Heading {
                text: "Visibility"
            }

            AppCheck {
                width: parent.width
                text: "Show only when…"
                checked: inspector.element ? inspector.element.visibilityRules : false
                onToggled: (checked) => {
                    // Starts with one condition, on the first other element, if there is one.
                    if (checked && inspector.others.length > 0)
                        inspector.setProperties({
                            visibilityRules: true,
                            visibilityCriterion: 0,
                            visibilityConditions: [{ kind: "element", elementId: inspector.others[0].id, hasText: true }]
                        }, false)
                    else
                        inspector.setProperties({ visibilityRules: checked }, false)
                }
            }

            Column {
                id: rules

                readonly property var conditions: inspector.element ? inspector.element.visibilityConditions : []

                // The conditions with one of them changed, or with `change` null removed.
                function edited(index, change) {
                    const list = []
                    for (let i = 0; i < conditions.length; ++i) {
                        if (i !== index)
                            list.push(conditions[i])
                        else if (change !== null)
                            list.push(Object.assign({}, conditions[i], change))
                    }
                    return list
                }

                width: parent.width
                spacing: 6
                topPadding: 4
                visible: inspector.element !== null && inspector.element.visibilityRules

                Choice {
                    width: parent.width
                    model: ["all of these are so", "any of these is so", "none of these is so"]
                    choice: inspector.element ? inspector.element.visibilityCriterion : 0
                    onChosen: (index) => inspector.setProperties({ visibilityCriterion: index }, false)
                }

                Repeater {
                    model: rules.conditions

                    delegate: Row {
                        id: condition

                        required property var modelData
                        required property int index
                        readonly property bool known: modelData.kind === "element"
                        // The element it is about may have gone from the slide.
                        readonly property int place: known ? inspector.others.findIndex(e => e.id === modelData.elementId) : -1

                        spacing: 6

                        Choice {
                            width: rules.width - 110 - 26 - 12
                            visible: condition.known
                            model: (condition.place < 0 && condition.known ? ["“" + condition.modelData.elementName + "” (gone)"] : [])
                                   .concat(inspector.otherNames.map(name => name !== "" ? name : "(unnamed)"))
                            choice: Math.max(0, condition.place)
                            onChosen: (index) => {
                                const other = inspector.others[index - (condition.place < 0 ? 1 : 0)]
                                if (other)
                                    inspector.setProperties({ visibilityConditions: rules.edited(condition.index, { elementId: other.id }) }, false)
                            }
                        }

                        Choice {
                            width: 110
                            visible: condition.known
                            model: ["has text", "is empty"]
                            choice: condition.modelData.hasText ? 0 : 1
                            onChosen: (index) => inspector.setProperties(
                                { visibilityConditions: rules.edited(condition.index, { hasText: index === 0 }) }, false)
                        }

                        // A condition on something only ProPresenter tracks
                        Text {
                            width: rules.width - 26 - 6
                            height: 28
                            visible: !condition.known
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            color: "#9a9da3"
                            font.pixelSize: 12
                            text: condition.known ? "" : condition.modelData.label + " (set up in ProPresenter)"
                        }

                        IconButton {
                            width: 26
                            height: 28
                            text: "✕"
                            onClicked: inspector.setProperties({ visibilityConditions: rules.edited(condition.index, null) }, false)
                        }
                    }
                }

                AppButton {
                    height: 28
                    font.pixelSize: 13
                    text: "Add a condition"
                    enabled: inspector.others.length > 0
                    onClicked: inspector.setProperties({
                        visibilityConditions: rules.conditions.concat([{ kind: "element", elementId: inspector.others[0].id, hasText: true }])
                    }, false)
                }

                Note {
                    text: "Conditions are checked when the slide is shown. Here the element stays in view so that it can be worked on."
                }
            }
        }

        // The whole presentation's, made while the tab is chosen: the size of its slides,
        // and its copyright details, which are what the workspace's copyright display
        // (Settings → Copyright) shows of it
        Loader {
            id: presentationTab

            x: 12
            width: parent.width - 26
            active: inspector.tab === "presentation" && inspector.hasPresentationTab
            visible: active

            sourceComponent: Column {
                id: presentationColumn

                // The audience screens, whose sizes are offered (a stage screen shows no
                // presentation's slides as they are: A GUESS that ProPresenter's warning
                // goes by its audience screens alone), and the one that is the size, or -1
                readonly property var screens: Screens.audience
                readonly property real slideWidth: inspector.slideSize.width ?? 1920
                readonly property real slideHeight: inspector.slideSize.height ?? 1080
                readonly property int matching: screens.findIndex(s => s.width === slideWidth && s.height === slideHeight)

                spacing: 6

                // The size, typed. A box takes what is typed when Enter is pressed or it
                // is left; it does not step (each step would make every slide another
                // size, and leave a step to undo).
                Line {
                    caption: "Size"

                    NumberField {
                        objectName: "slideWidth"
                        width: 70
                        from: 16
                        to: 16384
                        step: 0
                        value: presentationColumn.slideWidth
                        onEdited: (value) => inspector.setSlideSize(value, presentationColumn.slideHeight)
                        onFinished: inspector.finished()
                    }

                    Tag {
                        text: "×"
                    }

                    NumberField {
                        objectName: "slideHeight"
                        width: 70
                        from: 16
                        to: 16384
                        step: 0
                        value: presentationColumn.slideHeight
                        onEdited: (value) => inspector.setSlideSize(presentationColumn.slideWidth, value)
                        onFinished: inspector.finished()
                    }
                }

                // Or picked: the screens by name, with their sizes, and Custom for any
                // other size. (ProPresenter's help says the size is set to match one of
                // the screens; that any other can be typed is this app's.)
                Line {
                    caption: "Screen"

                    Choice {
                        objectName: "slideSizeChoice"
                        width: presentationTab.width - 78
                        model: presentationColumn.screens.map(s => inspector.oneLine(s.name) + " (" + s.width + " × " + s.height + ")")
                               .concat(["Custom"])
                        choice: presentationColumn.matching >= 0 ? presentationColumn.matching : presentationColumn.screens.length
                        onChosen: (index) => {
                            const screen = presentationColumn.screens[index]
                            if (screen)
                                inspector.setSlideSize(screen.width, screen.height)
                        }
                    }
                }

                // ProPresenter's warning sign, where the size is none of the screens'
                Item {
                    objectName: "editorSizeWarning"
                    width: parent.width
                    height: warningWords.implicitHeight + 4
                    visible: presentationColumn.matching < 0

                    WarningGlyph {
                        y: 1
                    }

                    Note {
                        id: warningWords

                        x: 24
                        width: parent.width - 24
                        text: "No audience screen is this size. Pick one above to fit the slides to it."
                    }
                }

                Note {
                    visible: inspector.slideSize.uniform === false
                    text: "Its slides are not all this size, which is its first slide's. A size set here is given to all of them."
                }

                // (slidesize.h has the rule, and what of it is a guess)
                Note {
                    text: "Each slide is made the size, and what is on it is moved and sized with it, across and down. "
                          + "The words grow or shrink with the height alone."
                }

                Heading {
                    text: "Copyright"
                }

                Repeater {
                    model: [["title", "Title"], ["artist", "Artist"], ["author", "Author"], ["publisher", "Publisher"],
                            ["year", "Year"], ["songNumber", "Song #"], ["album", "Album"]]

                    delegate: Line {
                        id: detailLine

                        required property var modelData
                        readonly property bool number: modelData[0] === "year" || modelData[0] === "songNumber"
                        readonly property var value: inspector.copyright[modelData[0]]

                        caption: modelData[1]

                        AppTextField {
                            objectName: "copyright-" + detailLine.modelData[0]
                            width: presentationTab.width - 78
                            height: 28
                            font.pixelSize: 13
                            validator: detailLine.number ? digits : null
                            text: detailLine.number ? (detailLine.value > 0 ? String(detailLine.value) : "") : detailLine.value ?? ""
                            onEditingFinished: {
                                const wanted = detailLine.number ? Number(text.trim() === "" ? 0 : text) : text
                                if (wanted !== (detailLine.number ? detailLine.value ?? 0 : detailLine.value ?? ""))
                                    inspector.setCopyright({ [detailLine.modelData[0]]: wanted })
                            }
                        }
                    }
                }

                AppCheck {
                    objectName: "copyrightShown"
                    width: parent.width
                    text: "Display Copyright"
                    checked: inspector.copyright.display === true
                    onToggled: (checked) => inspector.setCopyright({ display: checked })
                }

                Note {
                    width: parent.width
                    text: "Shown over the slides on the audience screens where the copyright display is enabled, on the slides "
                          + "it is set to, in Settings → Copyright. Songs from SongSelect come with these."
                }

                IntValidator {
                    id: digits

                    bottom: 0
                }
            }
        }

        // The builds (EditorBuilds), made while the tab is chosen
        Loader {
            id: buildTab

            x: 12
            width: parent.width - 26
            active: inspector.tab === "build"
            visible: active

            sourceComponent: EditorBuilds {
                width: buildTab.width
                element: inspector.element
                elements: inspector.elements
                buildList: inspector.builds
                slideTransition: inspector.slideTransition
                presentationTransition: inspector.presentationTransition
                ownTransition: inspector.ownTransition
                showMenu: inspector.showMenu
                addBuild: inspector.addBuild
                removeBuild: inspector.removeBuild
                changeBuild: inspector.changeBuild
                moveBuild: inspector.moveBuild
                setSlideTransition: inspector.setSlideTransition
                pickElement: inspector.pickElement
                onFinished: inspector.finished()
            }
        }

        // The text
        Column {
            id: textTab

            x: 12
            width: parent.width - 26
            visible: inspector.tab === "text" && inspector.format !== null

            Note {
                bottomPadding: 6
                text: inspector.selection ? "Changes apply to the selected text." : "Changes apply to all of the text."
            }

            Line {
                caption: "Font"

                FontPicker {
                    objectName: "fontPicker"
                    width: textTab.width - 78
                    family: inspector.format ? inspector.format.family : ""
                    families: inspector.families
                    onPicked: (family) => inspector.setFormat({ family: family }, false)
                    onClosed: inspector.finished()
                }
            }

            Line {
                caption: "Size"

                NumberField {
                    id: sizeField

                    width: 52
                    from: 1
                    to: 2000
                    value: inspector.format ? inspector.format.size : 0
                    onEdited: (value) => inspector.setFormat({ size: value }, false)
                    onFinished: inspector.finished()
                }

                IconButton {
                    width: 26
                    text: "−"
                    onClicked: inspector.setFormat({ size: Math.max(1, Math.round(sizeField.value) - 2) }, false)
                }

                IconButton {
                    width: 26
                    text: "+"
                    onClicked: inspector.setFormat({ size: Math.round(sizeField.value) + 2 }, false)
                }
            }

            Line {
                caption: "Style"

                Repeater {
                    model: [{ kind: "bold", key: "bold" }, { kind: "italic", key: "italic" },
                            { kind: "underline", key: "underline" }, { kind: "strike", key: "strikethrough" }]

                    delegate: IconButton {
                        required property var modelData

                        kind: modelData.kind
                        on: inspector.format ? inspector.format[modelData.key] === true : false
                        onClicked: inspector.setFormat({ [modelData.key]: !on }, false)
                    }
                }
            }

            Line {
                caption: "Align"

                Repeater {
                    model: [{ kind: "alignLeft", flag: Qt.AlignLeft }, { kind: "alignCenter", flag: Qt.AlignHCenter },
                            { kind: "alignRight", flag: Qt.AlignRight }, { kind: "alignJustify", flag: Qt.AlignJustify }]

                    delegate: IconButton {
                        required property var modelData

                        kind: modelData.kind
                        on: inspector.format ? (inspector.format.alignment & modelData.flag) !== 0 : false
                        onClicked: inspector.setFormat({ alignment: modelData.flag }, false)
                    }
                }
            }

            Line {
                caption: "In the box"

                Repeater {
                    model: [{ kind: "alignTop", flag: Qt.AlignTop }, { kind: "alignMiddle", flag: Qt.AlignVCenter },
                            { kind: "alignBottom", flag: Qt.AlignBottom }]

                    delegate: IconButton {
                        required property var modelData

                        kind: modelData.kind
                        on: inspector.element ? (inspector.element.verticalAlignment & modelData.flag) !== 0 : false
                        onClicked: inspector.setProperties({ verticalAlignment: modelData.flag }, false)
                    }
                }
            }

            // Whether the text's size is changed to suit the box, in ProPresenter's
            // words for it. (ProPresenter can also have the box's height suit the text,
            // which this app does not do: a box set that way is listed as it is, and
            // drawn at the size the text has.)
            Line {
                id: scaleLine

                readonly property int scale: inspector.element ? inspector.element.textScale : 0
                readonly property var values: scale === 1 ? [0, 1, 2, 3, 4] : [0, 2, 3, 4]
                readonly property var names: ["None", "Adjust Container Height", "Scale Font Down", "Scale Font Up", "Scale Font Up/Down"]

                caption: "Scale"

                Choice {
                    width: textTab.width - 78
                    model: scaleLine.values.map(value => scaleLine.names[value])
                    choice: Math.max(0, scaleLine.values.indexOf(scaleLine.scale))
                    onChosen: (index) => inspector.setProperties({ textScale: scaleLine.values[index] }, false)
                }
            }

            Line {
                caption: "Capitals"

                Choice {
                    width: textTab.width - 78
                    model: ["As typed", "ALL CAPITALS", "Small capitals", "Title Case", "Start case"]
                    choice: inspector.format ? inspector.format.capitalization : 0
                    onChosen: (index) => inspector.setFormat({ capitalization: index }, false)
                }
            }

            // What fills the letters, as ProPresenter's Text tab has it (KNOWN, from its
            // pictures, the maintainer's of 2026-10-30): a menu of Text Color, Text Gradient,
            // Text Cut Out, Media Fill, Background Invert and Background Blur, where its
            // colour was, each with its own controls: Text Color its colour; Text Gradient
            // its two colours, a button between them that swaps them, its angle, and "Use
            // object bounds for gradient" (the file's stretch_to_document_bounds); Media Fill
            // its file, with a gear for another and a magnifier to show it in the file
            // manager, the Media Inspector and how it is scaled; Background Blur its
            // saturation and its blur, with ProPresenter's own note under them. (The order of
            // the menu is A GUESS, the order the pictures were taken in. ProPresenter's angle
            // has a dial too, which is not here.) Each sets the fill of the selected words, or
            // of all of them (RichText's `fill`, textfills.h); a blur's amount is set for
            // every blur on the slide, as ProPresenter's note says.
            Line {
                id: textFill

                readonly property var fill: inspector.format && inspector.format.fill ? inspector.format.fill : ({ kind: "color" })
                readonly property string kind: fill.kind ?? "color"
                readonly property var kinds: ["color", "gradient", "cutOut", "media", "invert", "blur"]
                readonly property var stops: kind === "gradient" ? (fill.stops ?? []) : []

                // The fill, with these changed
                function changed(changes) {
                    return Object.assign({}, fill, changes)
                }

                // A fill of a kind, as it starts: a gradient from the words' colour to that
                // colour darker, upwards, as a shape's gradient starts (A GUESS); a picture,
                // by its file, asked for
                function choose(kind) {
                    if (kind === textFill.kind)
                        return
                    const color = inspector.format ? inspector.format.color : Qt.color("white")
                    if (kind === "media")
                        inspector.chooseTextMedia()
                    else if (kind === "gradient")
                        inspector.setFormat({ fill: { kind: "gradient", angle: 270, radial: false, stretch: false,
                                                      stops: [{ color: color, position: 0 }, { color: Qt.darker(color, 3), position: 1 }] } }, false)
                    else if (kind === "blur")
                        inspector.setFormat({ fill: { kind: "blur", amount: inspector.slideBlur(), saturation: 1 } }, false)
                    else
                        inspector.setFormat({ fill: { kind: kind } }, false)
                }

                caption: "Fill"

                Choice {
                    objectName: "textFillKind"
                    width: textTab.width - 78 - (textFill.kind === "color" ? 34 : 0)
                    model: ["Text Color", "Text Gradient", "Text Cut Out", "Media Fill", "Background Invert", "Background Blur"]
                    choice: Math.max(0, textFill.kinds.indexOf(textFill.kind))
                    onChosen: (index) => textFill.choose(textFill.kinds[index])
                }

                ColorButton {
                    objectName: "textColor"
                    visible: textFill.kind === "color"
                    value: inspector.format ? inspector.format.color : "white"
                    onChanging: (value) => inspector.setFormat({ color: value }, true)
                    onPicked: (value) => inspector.setFormat({ color: value }, false)
                    onClosed: inspector.finished()
                }
            }

            // The controls of a fill other than a colour, made only while the words have one
            // that has some: made always, two more colour pickers, two sliders and the rest
            // cost every start of the app over 3 MB (the benchmark, 2026-10-30), for what most
            // never open
            Loader {
                width: parent.width
                // (Its content's height, and none once it is unloaded, which a Loader does not
                // go back to by itself)
                height: item ? item.implicitHeight : 0
                active: textFill.kind === "gradient" || textFill.kind === "media" || textFill.kind === "blur"

                sourceComponent: Column {
                    // A gradient's colours, the first and the last, and the swap between them
                    Line {
                        visible: textFill.kind === "gradient" && textFill.stops.length >= 2

                        ColorButton {
                            objectName: "textGradientFrom"
                            value: textFill.stops.length >= 2 ? textFill.stops[0].color : "white"
                            onChanging: (value) => inspector.setFormat({ fill: textFill.changed({ stops: textGradient.recoloured(0, value) }) }, true)
                            onPicked: (value) => inspector.setFormat({ fill: textFill.changed({ stops: textGradient.recoloured(0, value) }) }, false)
                            onClosed: inspector.finished()
                        }

                        IconButton {
                            id: textGradient

                            // The stops with one's colour changed
                            function recoloured(at, color) {
                                return textFill.stops.map((stop, index) => index === at ? Object.assign({}, stop, { color: color }) : stop)
                            }

                            objectName: "textGradientSwap"
                            width: 30
                            text: "⇄"
                            onClicked: {
                                const stops = textFill.stops
                                const last = stops.length - 1
                                inspector.setFormat({ fill: textFill.changed({ stops: stops.map((stop, index) =>
                                    Object.assign({}, stop, { color: stops[index === 0 ? last : index === last ? 0 : index].color })) }) }, false)
                            }
                        }

                        ColorButton {
                            objectName: "textGradientTo"
                            value: textFill.stops.length >= 2 ? textFill.stops[textFill.stops.length - 1].color : "black"
                            onChanging: (value) => inspector.setFormat({ fill: textFill.changed({ stops: textGradient.recoloured(textFill.stops.length - 1, value) }) }, true)
                            onPicked: (value) => inspector.setFormat({ fill: textFill.changed({ stops: textGradient.recoloured(textFill.stops.length - 1, value) }) }, false)
                            onClosed: inspector.finished()
                        }
                    }

                    Line {
                        caption: "Angle"
                        visible: textFill.kind === "gradient"

                        NumberField {
                            objectName: "textGradientAngle"
                            width: 52
                            from: 0
                            to: 359
                            step: 15
                            suffix: "°"
                            value: textFill.kind === "gradient" ? Math.round(textFill.fill.angle) : 0
                            onEdited: (value) => inspector.setFormat({ fill: textFill.changed({ angle: ((value % 360) + 360) % 360 }) }, false)
                            onFinished: inspector.finished()
                        }
                    }

                    // (ProPresenter's words, too long for a CheckLine's tick box)
                    Item {
                        width: parent.width
                        height: 30
                        visible: textFill.kind === "gradient"

                        AppCheck {
                            objectName: "textGradientBounds"
                            width: parent.width
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Use object bounds for gradient"
                            checked: textFill.kind === "gradient" && textFill.fill.stretch === true
                            onToggled: (checked) => inspector.setFormat({ fill: textFill.changed({ stretch: checked }) }, false)
                        }
                    }

                    // A media fill's file, the Media Inspector on it, and how it is scaled
                    Line {
                        caption: "File"
                        visible: textFill.kind === "media"

                        Text {
                            id: textMediaName

                            readonly property string path: textFill.kind === "media" && textFill.fill.source
                                                           ? decodeURIComponent(String(textFill.fill.source).replace(/^file:\/\//, "")) : ""

                            width: textTab.width - 78 - 2 * 28 - 12
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideMiddle
                            color: path === "" ? "#d07070" : "#e6e6e6"
                            font.pixelSize: 12
                            text: path === "" ? "Not found" : path.split("/").pop()
                        }

                        // ProPresenter's gear, for another file (KNOWN, the maintainer: it opens a
                        // file browser to replace the media), and its magnifier, which shows the
                        // file in the file manager, picked (KNOWN, the same: on the Mac it shows
                        // it in Finder). Drawn here, ProPresenter's pack having neither picture,
                        // in these two buttons alone, and not among IconButton's own, which every
                        // button carries.
                        IconButton {
                            id: textMediaChoose

                            objectName: "textFillChoose"
                            onClicked: inspector.chooseTextMedia()

                            // A gear: a ring, its hole, and eight teeth
                            Shape {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    fillColor: "transparent"
                                    strokeColor: textMediaChoose.ink
                                    strokeWidth: 1.7
                                    capStyle: ShapePath.RoundCap

                                    PathAngleArc { centerX: 8; centerY: 8; radiusX: 4.4; radiusY: 4.4; startAngle: 0; sweepAngle: 360 }
                                    PathMove { x: 9.6; y: 8 }
                                    PathAngleArc { centerX: 8; centerY: 8; radiusX: 1.6; radiusY: 1.6; startAngle: 0; sweepAngle: 360 }
                                    PathMove { x: 13.40; y: 8.00 }
                                    PathLine { x: 15.30; y: 8.00 }
                                    PathMove { x: 11.82; y: 11.82 }
                                    PathLine { x: 13.16; y: 13.16 }
                                    PathMove { x: 8.00; y: 13.40 }
                                    PathLine { x: 8.00; y: 15.30 }
                                    PathMove { x: 4.18; y: 11.82 }
                                    PathLine { x: 2.84; y: 13.16 }
                                    PathMove { x: 2.60; y: 8.00 }
                                    PathLine { x: 0.70; y: 8.00 }
                                    PathMove { x: 4.18; y: 4.18 }
                                    PathLine { x: 2.84; y: 2.84 }
                                    PathMove { x: 8.00; y: 2.60 }
                                    PathLine { x: 8.00; y: 0.70 }
                                    PathMove { x: 11.82; y: 4.18 }
                                    PathLine { x: 13.16; y: 2.84 }
                                }
                            }
                        }

                        IconButton {
                            id: textMediaShow

                            objectName: "textFillShow"
                            available: textMediaName.path !== ""
                            onClicked: {
                                if (available)
                                    inspector.showInFolder(textMediaName.path)
                            }

                            // A magnifying glass, as the toolbar's Search has
                            Shape {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    fillColor: "transparent"
                                    strokeColor: textMediaShow.ink
                                    strokeWidth: 1.7
                                    capStyle: ShapePath.RoundCap

                                    PathAngleArc { centerX: 7; centerY: 7; radiusX: 4.6; radiusY: 4.6; startAngle: 0; sweepAngle: 360 }
                                    PathMove { x: 10.5; y: 10.5 }
                                    PathLine { x: 14.3; y: 14.3 }
                                }
                            }
                        }
                    }

                    Line {
                        caption: "Media"
                        visible: textFill.kind === "media"

                        AppButton {
                            objectName: "textFillInspector"
                            height: 26
                            font.pixelSize: 12
                            text: "Inspector…"
                            enabled: textFill.kind === "media" && !!textFill.fill.source
                            opacity: enabled ? 1 : 0.45
                            onClicked: inspector.inspectTextMedia()
                        }
                    }

                    // (On a line of its own, as the shape's media fill has it here: ProPresenter has
                    // it beside the Inspector, in a wider panel)
                    Line {
                        caption: "Scale"
                        visible: textFill.kind === "media"

                        Choice {
                            objectName: "textFillScale"
                            width: textTab.width - 78
                            model: ["Scale to Fit", "Scale to Fill", "Stretch to Fill"]
                            choice: textFill.kind === "media" ? (textFill.fill.scale ?? 0) : 0
                            onChosen: (index) => inspector.setFormat({ fill: textFill.changed({ scale: index }) }, false)
                        }
                    }

                    // A blur of what is behind: its saturation (0 grey, 1 the colours as they are, 2
                    // twice as strong: A GUESS at the range of ProPresenter's slider, whose middle
                    // its picture showed for a blur with none set) and its blur, ProPresenter's
                    // amount, 0 to 1
                    Line {
                        caption: "Saturation"
                        visible: textFill.kind === "blur"

                        AppSlider {
                            objectName: "textBlurSaturation"
                            width: textTab.width - 78
                            anchors.verticalCenter: parent.verticalCenter
                            from: 0
                            to: 2
                            value: textFill.kind === "blur" ? textFill.fill.saturation : 1
                            onMoved: inspector.setFormat({ fill: textFill.changed({ saturation: Math.round(value * 100) / 100 }) }, true)
                            onPressedChanged: {
                                if (!pressed)
                                    inspector.settle()
                            }
                        }
                    }

                    Line {
                        caption: "Blur"
                        visible: textFill.kind === "blur"

                        AppSlider {
                            objectName: "textBlurAmount"
                            width: textTab.width - 78
                            anchors.verticalCenter: parent.verticalCenter
                            from: 0
                            to: 1
                            value: textFill.kind === "blur" ? textFill.fill.amount : 0.5
                            onMoved: inspector.setFormat({ fill: textFill.changed({ amount: Math.round(value * 1000) / 1000 }) }, true)
                            onPressedChanged: {
                                if (!pressed)
                                    inspector.settle()
                            }
                        }
                    }

                    Note {
                        visible: textFill.kind === "blur"
                        text: "Blur percentage is shared among all objects on a slide."
                    }
                }
            }

            Line {
                caption: "Spacing"

                NumberField {
                    width: 52
                    decimals: 1
                    from: -100
                    to: 500
                    value: inspector.format ? inspector.format.kerning : 0
                    onEdited: (value) => inspector.setFormat({ kerning: value }, false)
                    onFinished: inspector.finished()
                }

                Tag {
                    text: "between letters"
                }
            }

            Heading {
                text: "Outline"
            }

            CheckLine {
                text: "Outline"
                checked: inspector.format ? inspector.format.strokeWidth > 0 : false
                // Turned on, it is three hundredths of the text's size, as a start.
                onToggled: (checked) => inspector.setFormat(
                    { strokeWidth: checked ? Math.max(1, Math.round(inspector.format.size * 0.03)) : 0 }, false)

                ColorButton {
                    value: inspector.format ? inspector.format.strokeColor : "black"
                    onChanging: (value) => inspector.setFormat({ strokeColor: value }, true)
                    onPicked: (value) => inspector.setFormat(inspector.format.strokeWidth > 0
                        ? { strokeColor: value }
                        : { strokeColor: value, strokeWidth: Math.max(1, Math.round(inspector.format.size * 0.03)) }, false)
                    onClosed: inspector.finished()
                }

                Tag {
                    text: "Width"
                }

                NumberField {
                    width: 46
                    decimals: 1
                    from: 0
                    to: 200
                    value: inspector.format ? inspector.format.strokeWidth : 0
                    onEdited: (value) => inspector.setFormat({ strokeWidth: value }, false)
                    onFinished: inspector.finished()
                }
            }

            Heading {
                text: "Shadow"
            }

            CheckLine {
                text: "Shadow"
                checked: inspector.element ? inspector.element.textShadowEnabled : false
                onToggled: (checked) => inspector.setProperties({ textShadowEnabled: checked }, false)

                ColorButton {
                    value: inspector.element ? inspector.element.textShadowColor : "black"
                    onChanging: (value) => inspector.setProperties({ textShadowColor: value, textShadowEnabled: true }, true)
                    onPicked: (value) => inspector.setProperties({ textShadowColor: value, textShadowEnabled: true }, false)
                    onClosed: inspector.finished()
                }
            }

            ShadowLine {
                which: "textShadow"
            }

            Heading {
                text: "Margins"
            }

            Line {
                Repeater {
                    model: [{ tag: "L", key: "marginLeft" }, { tag: "T", key: "marginTop" },
                            { tag: "R", key: "marginRight" }, { tag: "B", key: "marginBottom" }]

                    delegate: Row {
                        required property var modelData

                        spacing: 4

                        Tag {
                            text: parent.modelData.tag
                        }

                        NumberField {
                            width: 44
                            from: 0
                            to: 2000
                            value: inspector.element ? inspector.element[parent.modelData.key] : 0
                            onEdited: (value) => inspector.setProperties({ [parent.modelData.key]: value }, false)
                            onFinished: inspector.finished()
                        }
                    }
                }
            }

            // Scrolling Text (ScrollingText, src/textscroller.h), as ProPresenter's Text tab
            // has it: "Scrolling", and with it the way the words go, where they start
            // (Automatic, where they are; or Off-Screen), how fast, the feathering at the
            // two ends (locked together, or each its own), and whether they go again and
            // how far after. The sliders are ProPresenter's own, 0 to 1. (A GUESS at the
            // order and the words of the controls, from ProPresenter's help.)
            Heading {
                text: "Scrolling"
            }

            CheckLine {
                objectName: "scrollingOn"
                text: "Scrolling"
                checked: inspector.element ? inspector.element.scroll !== undefined : false
                onToggled: (checked) => inspector.setProperties({ scrollOn: checked }, false)
            }

            // (Made only for a box that scrolls: the inspector's controls are told of every change
            // to the element, at every step of a drag, and these are not wanted for any other box)
            Loader {
                width: parent.width
                active: inspector.element !== null && inspector.element.scroll !== undefined

                sourceComponent: Column {
                    id: scrolling

                    readonly property var settings: inspector.element && inspector.element.scroll !== undefined ? inspector.element.scroll : null
                    property bool locked: true

                    spacing: 6

                    Line {
                        caption: "Direction"

                        Repeater {
                            model: [["left", "←"], ["right", "→"], ["up", "↑"], ["down", "↓"]]

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool chosen: scrolling.settings !== null && scrolling.settings.direction === modelData[0]

                                objectName: "scrollDirection:" + modelData[0]
                                width: 36
                                height: 26
                                radius: 5
                                color: chosen ? "#ff8a1f" : arrowMouse.containsMouse ? "#45484e" : "#3a3c42"

                                Text {
                                    anchors.centerIn: parent
                                    color: parent.chosen ? "black" : "#e6e6e6"
                                    font.pixelSize: 15
                                    text: parent.modelData[1]
                                }

                                MouseArea {
                                    id: arrowMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: inspector.setProperties({ scrollDirection: parent.modelData[0] }, false)
                                }
                            }
                        }
                    }

                    Line {
                        caption: "Start"

                        AppComboBox {
                            objectName: "scrollStart"
                            width: textTab.width - 78
                            model: ["Automatic", "Off-Screen"]
                            currentIndex: scrolling.settings !== null && scrolling.settings.offScreen ? 1 : 0
                            onActivated: (index) => inspector.setProperties({ scrollOffScreen: index === 1 }, false)
                        }
                    }

                    Line {
                        caption: "Speed"

                        AppSlider {
                            objectName: "scrollSpeed"
                            width: textTab.width - 78
                            from: 0
                            to: 1
                            value: scrolling.settings !== null ? scrolling.settings.rate : 0.5
                            onMoved: inspector.setProperties({ scrollRate: Math.round(value * 1000) / 1000 }, true)
                            onPressedChanged: {
                                if (!pressed)
                                    inspector.settle()
                            }
                        }
                    }

                    // The feathering at the start and the end of the box, which move together
                    // while the lock is on
                    Line {
                        caption: "Feather"

                        AppSlider {
                            objectName: "scrollFadeLeft"
                            width: (textTab.width - 78 - 30) / 2
                            from: 0
                            to: 0.5
                            value: scrolling.settings !== null ? scrolling.settings.fadeLeft : 0
                            onMoved: {
                                const v = Math.round(value * 1000) / 1000
                                inspector.setProperties(scrolling.locked ? { scrollFadeLeft: v, scrollFadeRight: v } : { scrollFadeLeft: v }, true)
                            }
                            onPressedChanged: {
                                if (!pressed)
                                    inspector.settle()
                            }
                        }

                        Rectangle {
                            objectName: "scrollFadeLock"
                            width: 22
                            height: 22
                            radius: 5
                            anchors.verticalCenter: parent.verticalCenter
                            color: scrolling.locked ? "#ff8a1f" : lockMouse.containsMouse ? "#45484e" : "#3a3c42"

                            Text {
                                anchors.centerIn: parent
                                color: scrolling.locked ? "black" : "#e6e6e6"
                                font.pixelSize: 11
                                font.bold: true
                                text: "="
                            }

                            MouseArea {
                                id: lockMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: scrolling.locked = !scrolling.locked
                            }
                        }

                        AppSlider {
                            objectName: "scrollFadeRight"
                            width: (textTab.width - 78 - 30) / 2
                            from: 0
                            to: 0.5
                            value: scrolling.settings !== null ? scrolling.settings.fadeRight : 0
                            onMoved: {
                                const v = Math.round(value * 1000) / 1000
                                inspector.setProperties(scrolling.locked ? { scrollFadeLeft: v, scrollFadeRight: v } : { scrollFadeRight: v }, true)
                            }
                            onPressedChanged: {
                                if (!pressed)
                                    inspector.settle()
                            }
                        }
                    }

                    CheckLine {
                        objectName: "scrollRepeat"
                        text: "Repeat"
                        checked: scrolling.settings !== null && scrolling.settings.repeat

                        onToggled: (checked) => inspector.setProperties({ scrollRepeat: checked }, false)

                        AppSlider {
                            objectName: "scrollDistance"
                            width: textTab.width - 78
                            anchors.verticalCenter: parent.verticalCenter
                            enabled: scrolling.settings !== null && scrolling.settings.repeat
                            opacity: enabled ? 1 : 0.45
                            from: 0
                            to: 1
                            value: scrolling.settings !== null ? scrolling.settings.distance : 0.05
                            onMoved: inspector.setProperties({ scrollDistance: Math.round(value * 1000) / 1000 }, true)
                            onPressedChanged: {
                                if (!pressed)
                                    inspector.settle()
                            }
                        }
                    }
                }
            }

            Heading {
                text: "Linked text"
            }

            // What this element shows in place of text of its own, in its own style:
            // the text of another element of the slide, the words or the notes of the
            // slide that is live or of the one after it, the time of a timer, the
            // time of day, how long the video that is playing has left, or what the
            // stage is being told (the stage message).
            //
            // It is picked as ProPresenter has it picked: one button that says what
            // the element shows, and opens a menu of what it can show. Where there
            // are several of a thing (the slide's other elements, the workspace's
            // timers) its row leads to a menu of them; where a thing has more to be
            // said about it (which of a slide's text, how a clock is written) that is
            // set under the button once the thing is picked.
            //
            // A GUESS at ProPresenter, whose own menu was described and not looked at:
            // the order of the rows and what each is called.
            Column {
                width: parent.width
                spacing: 6
                visible: inspector.element !== null && inspector.element.linkKind !== "other"

                Line {
                    id: linkLine

                    readonly property string kind: inspector.element !== null ? inspector.element.linkKind : "none"
                    // The element it is linked to may have gone from the slide, and the
                    // timer may not be one of this workspace's. A timer is found by its
                    // id or, failing that, by its name; reading the tick has this
                    // looked up again when the timers change.
                    readonly property int place: kind === "element"
                        ? inspector.others.findIndex(e => e.id === inspector.element.linkElementId) : -1
                    readonly property string timerId: kind === "timer" && Timers.tick >= 0
                        ? Timers.linkedTimer(inspector.element.linkTimerId, inspector.element.linkTimerName) : ""
                    readonly property int timerPlace: inspector.timers.findIndex(t => t.id === timerId)
                    readonly property bool elementGone: kind === "element" && place < 0
                    readonly property bool timerGone: kind === "timer" && timerPlace < 0
                    // Which of a slide's text it shows, where it shows a slide's
                    readonly property int slideSource: kind === "slideText" ? inspector.element.linkSlideSource : Show.Words
                    readonly property bool notes: kind === "slideText" && slideSource === Show.Notes
                    // What it shows, in a few words, for the button
                    readonly property string shown: kind === "element"
                            ? (elementGone ? "“" + inspector.oneLine(inspector.element.linkElementName) + "” (gone)"
                               : "Element: " + (inspector.otherNames[place] !== "" ? inspector.otherNames[place] : "unnamed"))
                        : kind === "timer"
                            ? (timerGone ? "Timer: " + inspector.oneLine(inspector.element.linkTimerName) + " (not here)"
                               : "Timer: " + (inspector.timerNames[timerPlace] !== "" ? inspector.timerNames[timerPlace] : "unnamed"))
                        : kind === "slideText" ? (inspector.element.linkSlideNext ? "Next Slide" : "Current Slide")
                        : kind === "clock" ? "System Clock"
                        : kind === "videoCountdown" ? "Video Countdown"
                        : kind === "marker" ? (inspector.element.linkMarkerTime ? "Time to Marker" : "Marker Name")
                        : kind === "copyright" ? "Copyright"
                        : kind === "stageMessage" ? "Stage Message"
                        : kind === "timecode" ? "Timecode"
                        : kind === "timecodeStatus" ? "Timecode Status"
                        : "Its Own Text"

                    // The rows of the menu the button opens
                    function choices() {
                        const element = inspector.element
                        // A slide's text: all of its words, as it was last set if it
                        // was set to show a slide's already
                        const slide = (next) => {
                            const changes = { linkKind: "slideText", linkSlideNext: next }
                            if (linkLine.kind !== "slideText")
                                changes.linkSlideSource = Show.Words
                            inspector.setProperties(changes, false)
                        }
                        const timer = (which) => {
                            // The first time, it is written the usual way; after
                            // that, the way it was set to be.
                            const changes = { linkKind: "timer", linkTimerId: which.id, linkTimerName: which.name }
                            if (linkLine.kind !== "timer")
                                inspector.timerParts.forEach(part => changes[part.key] = part.usual)
                            inspector.setProperties(changes, false)
                        }
                        const others = inspector.others.map((other, index) => ({
                            label: inspector.otherNames[index] !== "" ? inspector.otherNames[index] : "An unnamed element",
                            current: linkLine.kind === "element" && linkLine.place === index,
                            run: () => inspector.setProperties({ linkKind: "element", linkElementId: other.id }, false) }))
                        const timers = inspector.timers.map((which, index) => ({
                            label: inspector.timerNames[index] !== "" ? inspector.timerNames[index] : "An unnamed timer",
                            current: linkLine.kind === "timer" && linkLine.timerPlace === index,
                            run: () => timer(which) }))
                        return [
                            { header: "Shows" },
                            { label: "Its Own Text", current: linkLine.kind === "none", run: () => inspector.setProperties({ linkKind: "none" }, false) },
                            { divider: true },
                            { label: "Another Element", current: linkLine.kind === "element", disabled: others.length === 0,
                              items: [{ header: "Another Element" }].concat(others) },
                            { label: "Current Slide", current: linkLine.kind === "slideText" && !element.linkSlideNext, run: () => slide(false) },
                            { label: "Next Slide", current: linkLine.kind === "slideText" && element.linkSlideNext, run: () => slide(true) },
                            { label: "Timer", current: linkLine.kind === "timer", disabled: timers.length === 0,
                              items: [{ header: "Timer" }].concat(timers) },
                            { label: "System Clock", current: linkLine.kind === "clock", run: () => {
                                // The first time, the time alone, the short way: as
                                // ProPresenter's own stage layouts have a clock.
                                const changes = { linkKind: "clock" }
                                if (linkLine.kind !== "clock")
                                    Object.assign(changes, { linkClockDate: 0, linkClockTime: 1, linkClock24: false })
                                inspector.setProperties(changes, false)
                            } },
                            { label: "Video Countdown", current: linkLine.kind === "videoCountdown", run: () => {
                                // The first time, minutes and seconds: likewise.
                                const changes = { linkKind: "videoCountdown" }
                                if (linkLine.kind !== "videoCountdown")
                                    Object.assign(changes, { linkTimerHours: Timers.None, linkTimerMinutes: Timers.Long, linkTimerSeconds: Timers.Long,
                                                             linkTimerHundredths: Timers.None, linkVideoIgnoreLooping: false })
                                inspector.setProperties(changes, false)
                            } },
                            // A playback marker's name, or the time to it (see Clocks.markerText): as
                            // ProPresenter's Linked Text has "Playback Marker", then what it shows.
                            // The first time, the presentation's next marker, the time in minutes
                            // and seconds.
                            { label: "Playback Marker", current: linkLine.kind === "marker", items: [{ header: "Playback Marker" }].concat(
                                [["Marker Name", false], ["Time to Marker", true]].map(choice => ({
                                    label: choice[0], current: linkLine.kind === "marker" && element.linkMarkerTime === choice[1],
                                    run: () => {
                                        const changes = { linkKind: "marker", linkMarkerTime: choice[1] }
                                        if (linkLine.kind !== "marker")
                                            Object.assign(changes, { linkMarkerDestination: 0, linkMarkerWhich: 2, linkMarkerName: "", linkMarkerColor: false })
                                        if (choice[1] && !(linkLine.kind === "marker" && element.linkMarkerTime))
                                            Object.assign(changes, { linkTimerHours: Timers.None, linkTimerMinutes: Timers.Long, linkTimerSeconds: Timers.Long,
                                                                     linkTimerHundredths: Timers.None })
                                        inspector.setProperties(changes, false)
                                    } }))) },
                            // The live presentation's copyright, as the workspace's copyright display
                            // has it (see Settings → Copyright): what its template's box shows
                            { label: "Copyright", current: linkLine.kind === "copyright", run: () => inspector.setProperties({ linkKind: "copyright" }, false) },
                            { label: "Stage Message", current: linkLine.kind === "stageMessage", run: () => {
                                // The first time, set to flash, in the red the boxes
                                // of ProPresenter's own stage layouts flash.
                                const changes = { linkKind: "stageMessage" }
                                if (linkLine.kind !== "stageMessage")
                                    Object.assign(changes, { linkFlash: true, linkFlashColor: "#ff2d21" })
                                inspector.setProperties(changes, false)
                            } },
                            // The timecode coming in, and whether it is playing (see Timecode): ProPresenter's
                            // Timecode and Timecode Status. (Where they stand in its menu is A GUESS.)
                            { label: "Timecode", current: linkLine.kind === "timecode", run: () => inspector.setProperties({ linkKind: "timecode" }, false) },
                            { label: "Timecode Status", current: linkLine.kind === "timecodeStatus",
                              run: () => inspector.setProperties({ linkKind: "timecodeStatus" }, false) }
                        ]
                    }

                    caption: "Shows"

                    // The button: what the element shows, and a mark that it opens
                    Rectangle {
                        id: linkButton

                        objectName: "linkChoice"
                        readonly property string shown: linkLine.shown
                        width: textTab.width - 78
                        height: 28
                        radius: 6
                        color: linkMouse.pressed ? "#50535a" : linkMouse.containsMouse ? "#45484e" : "#3a3c42"

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 24
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            color: "#e6e6e6"
                            font.pixelSize: 13
                            text: linkLine.shown
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 9
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#9a9da3"
                            font.pixelSize: 10
                            text: "▾"
                        }

                        MouseArea {
                            id: linkMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: inspector.showMenu(linkLine.choices(), linkButton, 0, linkButton.height + 2)
                        }
                    }
                }

                // What there is to set about the thing picked. It is made only for a box
                // that shows something other than its own text: the drop-downs are dear to
                // make, the editor is made as the app starts, and most boxes show their own.
                Loader {
                    objectName: "linkSettings"
                    width: parent.width
                    active: linkLine.kind !== "none"
                    visible: active

                    sourceComponent: Column {
                        spacing: 6

                        // A slide's text: which of it. All its words; its notes; or the words
                        // of its elements of some name, which is how a stage layout shows a
                        // song's words and leaves out whatever else is on the slide.
                        Line {
                            caption: "Source"
                            visible: linkLine.kind === "slideText"

                            Choice {
                                objectName: "linkSlideSource"
                                width: textTab.width - 78
                                model: ["Text", "Notes", "Match Element Name"]
                                choice: linkLine.slideSource
                                onChosen: (index) => inspector.setProperties({ linkSlideSource: index }, false)
                            }
                        }

                        Line {
                            caption: "Name"
                            visible: linkLine.kind === "slideText" && linkLine.slideSource === Show.ElementNamed

                            AppTextField {
                                id: matchField

                                function show() {
                                    text = inspector.element ? inspector.element.linkSlideName : ""
                                }

                                objectName: "linkSlideName"
                                width: textTab.width - 78
                                height: 26
                                font.pixelSize: 12
                                placeholderText: "An element's name"
                                placeholderTextColor: "#7d8088"
                                onEditingFinished: {
                                    if (inspector.element && linkLine.kind === "slideText" && text.trim() !== inspector.element.linkSlideName)
                                        inspector.setProperties({ linkSlideName: text.trim() }, false)
                                }
                                onAccepted: inspector.finished()
                                Keys.onEscapePressed: {
                                    show()
                                    inspector.finished()
                                }
                                Component.onCompleted: show()

                                Connections {
                                    target: inspector

                                    function onElementChanged() {
                                        if (!matchField.activeFocus)
                                            matchField.show()
                                    }
                                }
                            }
                        }

                        // A slide's notes: as they were written, in their own fonts, sizes and
                        // colours, or as words in this element's style.
                        AppCheck {
                            objectName: "linkSlidePreserve"
                            width: parent.width
                            visible: linkLine.notes
                            text: "Preserve the notes' text formatting"
                            checked: inspector.element !== null && inspector.element.linkSlidePreserve === true
                            onToggled: (checked) => inspector.setProperties({ linkSlidePreserve: checked }, false)
                        }

                        Line {
                            caption: "Set"
                            visible: linkLine.kind === "element"
                                     || (linkLine.kind === "slideText" && !(linkLine.notes && inspector.element.linkSlidePreserve === true))

                            Choice {
                                width: textTab.width - 78
                                model: inspector.transforms
                                choice: inspector.element ? inspector.element.linkTransform : 0
                                onChosen: (index) => inspector.setProperties({ linkTransform: index }, false)
                            }
                        }

                        // Chords, for a text box that shows a slide's words: whether the song's
                        // chords are drawn over them, in what colour, and how they are written.
                        // They are ProPresenter's own three settings, with its names for the
                        // four ways of writing a chord; it is on a stage layout that they are
                        // wanted. (How they are drawn is ChordedText.qml's business. Notes
                        // have no chords.)
                        Line {
                            caption: "Chords"
                            visible: linkLine.kind === "slideText" && !linkLine.notes

                            AppCheck {
                                objectName: "chordsCheck"
                                width: 76
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Show"
                                checked: inspector.element !== null && inspector.element.chordsOn === true
                                onToggled: (checked) => inspector.setProperties({ chordsOn: checked }, false)
                            }

                            ColorButton {
                                objectName: "chordColor"
                                hasAlpha: false
                                value: inspector.element ? inspector.element.chordColor : "white"
                                onChanging: (value) => inspector.setProperties({ chordColor: value }, true)
                                onPicked: (value) => inspector.setProperties({ chordColor: value }, false)
                                onClosed: inspector.finished()
                            }
                        }

                        Line {
                            caption: "As"
                            visible: linkLine.kind === "slideText" && !linkLine.notes && inspector.element !== null && inspector.element.chordsOn === true

                            Choice {
                                objectName: "chordNotation"
                                width: textTab.width - 78
                                model: ["Chords", "Numbers", "Numerals", "Do Re Mi"]
                                choice: inspector.element ? inspector.element.chordNotation : 0
                                onChosen: (index) => inspector.setProperties({ chordNotation: index }, false)
                            }
                        }

                        Note {
                            visible: linkLine.kind === "slideText" && !linkLine.notes && inspector.element !== null && inspector.element.chordsOn === true
                            text: "A song's chords are drawn over its words, in the key picked for it over its slides. So that each chord"
                                  + " stays over its word, a line is never broken: text too wide for the box is made smaller instead."
                        }

                        // A playback marker's: which layer's media, which of its markers (the
                        // name typed, for one by name), and whether drawn in its colour
                        Line {
                            caption: "Of"
                            visible: linkLine.kind === "marker"

                            Choice {
                                objectName: "linkMarkerDestination"
                                width: textTab.width - 78
                                model: ["Presentation", "Announcements", "Audio"]
                                choice: inspector.element !== null ? inspector.element.linkMarkerDestination ?? 0 : 0
                                onChosen: (index) => inspector.setProperties({ linkMarkerDestination: index }, false)
                            }
                        }

                        Line {
                            caption: "Marker"
                            visible: linkLine.kind === "marker"

                            Choice {
                                objectName: "linkMarkerWhich"
                                width: textTab.width - 78
                                model: ["First", "Previous", "Next", "Last", "By Name"]
                                choice: inspector.element !== null ? inspector.element.linkMarkerWhich ?? 2 : 2
                                onChosen: (index) => inspector.setProperties({ linkMarkerWhich: index }, false)
                            }
                        }

                        Line {
                            caption: "Named"
                            visible: linkLine.kind === "marker" && inspector.element.linkMarkerWhich === 4

                            AppTextField {
                                objectName: "linkMarkerName"
                                width: textTab.width - 78
                                height: 28
                                font.pixelSize: 13
                                text: inspector.element !== null ? inspector.element.linkMarkerName ?? "" : ""
                                onEditingFinished: {
                                    if (inspector.element !== null && text !== (inspector.element.linkMarkerName ?? ""))
                                        inspector.setProperties({ linkMarkerName: text }, false)
                                }
                            }
                        }

                        AppCheck {
                            objectName: "linkMarkerColor"
                            width: parent.width
                            visible: linkLine.kind === "marker"
                            text: "In the marker's colour"
                            checked: inspector.element !== null && inspector.element.linkMarkerColor === true
                            onToggled: (checked) => inspector.setProperties({ linkMarkerColor: checked }, false)
                        }

                        // How each part of a time is written, as ProPresenter has it: a
                        // drop-down for each of the four. A timer's time, and a video's.
                        Repeater {
                            model: linkLine.kind === "timer" || linkLine.kind === "videoCountdown"
                                   || (linkLine.kind === "marker" && inspector.element.linkMarkerTime) ? inspector.timerParts : []

                            delegate: Line {
                                id: partLine

                                required property var modelData

                                caption: modelData.caption

                                Choice {
                                    width: textTab.width - 78
                                    model: inspector.timerStyleNames
                                    choice: inspector.element !== null
                                            ? Math.max(0, inspector.timerStyles.indexOf(inspector.element[partLine.modelData.key])) : 0
                                    onChosen: (index) => inspector.setProperties({ [partLine.modelData.key]: inspector.timerStyles[index] }, false)
                                }
                            }
                        }

                        AppCheck {
                            objectName: "linkVideoIgnoreLooping"
                            width: parent.width
                            visible: linkLine.kind === "videoCountdown"
                            text: "Ignore videos that loop"
                            checked: inspector.element !== null && inspector.element.linkVideoIgnoreLooping === true
                            onToggled: (checked) => inspector.setProperties({ linkVideoIgnoreLooping: checked }, false)
                        }

                        // ProPresenter's Color Triggers, of a timer's time and of a video's:
                        // times at which the words change to a colour (src/colortriggers.h
                        // says when each is in force). Each has its time, typed as
                        // ProPresenter writes it, and its colour; + adds one, × takes one
                        // away, and the handle at a row's left drags it to another place in
                        // the list, which ProPresenter cannot do (the maintainer asked for
                        // it, 2026-10-15). A list can be kept as the default, in the app's
                        // own settings, and put on another box with Recall Default.
                        Item {
                            id: triggerHead

                            readonly property bool shown: linkLine.kind === "timer" || linkLine.kind === "videoCountdown"
                            readonly property var triggers: inspector.element && inspector.element.linkColorTriggers
                                                            ? inspector.element.linkColorTriggers : []

                            // The list with one trigger changed, taken out or moved
                            function changed(index, change) {
                                return triggers.map((t, i) => i === index ? Object.assign({ time: t.time, color: t.color }, change)
                                                                          : { time: t.time, color: t.color })
                            }

                            function set(list, interim) {
                                inspector.setProperties({ linkColorTriggers: list }, interim)
                            }

                            visible: shown
                            width: parent.width
                            height: 30

                            Caption {
                                width: 150
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Color Triggers"
                            }

                            Row {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4

                                AppButton {
                                    id: triggerDefaults

                                    objectName: "triggerDefaults"
                                    width: 30
                                    height: 26
                                    leftPadding: 0
                                    rightPadding: 0
                                    font.pixelSize: 13
                                    text: "⋯"
                                    onClicked: inspector.showMenu([
                                        { label: "Save as Default", disabled: triggerHead.triggers.length === 0,
                                          run: () => inspector.saveColorTriggerDefault(triggerHead.triggers.map(t => ({ time: t.time, color: String(t.color) }))) },
                                        { label: "Recall Default", disabled: inspector.colorTriggerDefault.length === 0,
                                          run: () => triggerHead.set(inspector.colorTriggerDefault.map(t => ({ time: t.time, color: t.color })), false) },
                                        { divider: true },
                                        { note: inspector.colorTriggerDefault.length === 0 ? "No default is kept yet."
                                              : "The default: " + inspector.colorTriggerDefault.map(t => Timers.triggerTime(t.time)).join(", ") + "." }
                                    ], triggerDefaults, 0, triggerDefaults.height)
                                }

                                AppButton {
                                    objectName: "addTrigger"
                                    width: 30
                                    height: 26
                                    leftPadding: 0
                                    rightPadding: 0
                                    font.pixelSize: 15
                                    text: "+"
                                    // The first at nothing, in ProPresenter's red (its own stage
                                    // layouts have that one); each after it half a minute
                                    // before the latest so far, in yellow. (My choice: what
                                    // ProPresenter's + adds is not known here.)
                                    onClicked: {
                                        const list = triggerHead.changed(-1, {})
                                        const latest = list.reduce((most, t) => Math.max(most, t.time), -30)
                                        list.push(list.length === 0 ? { time: 0, color: "#ff2d21" } : { time: latest + 30, color: "#ffcc00" })
                                        triggerHead.set(list, false)
                                    }
                                }
                            }
                        }

                        Item {
                            id: triggerRows

                            readonly property real rowHeight: 32
                            // The row being dragged, and where it would land: its place
                            // among the others, the list without it
                            property int dragging: -1
                            property int landing: -1

                            // Where a row dragged to `y` lands among the others: after each
                            // whose middle its middle has passed
                            function landingAt(y) {
                                const middle = y + rowHeight / 2
                                let count = 0
                                for (let j = 0; j < triggerHead.triggers.length; ++j) {
                                    if (j !== dragging && (j + 0.5) * rowHeight < middle)
                                        ++count
                                }
                                return count
                            }

                            visible: triggerHead.shown && triggerHead.triggers.length > 0
                            width: parent.width
                            height: triggerHead.triggers.length * rowHeight

                            // Where a line shows the dragged row would land, between the
                            // others as they stand
                            Rectangle {
                                visible: triggerRows.dragging >= 0 && triggerRows.landing !== triggerRows.dragging
                                y: (triggerRows.landing < triggerRows.dragging ? triggerRows.landing : triggerRows.landing + 1) * triggerRows.rowHeight - 1
                                width: parent.width
                                height: 2
                                color: "#4da3ff"
                            }

                            Repeater {
                                model: triggerHead.triggers

                                delegate: Item {
                                    id: triggerRow

                                    required property var modelData
                                    required property int index

                                    objectName: "trigger:" + index
                                    width: triggerRows.width
                                    height: triggerRows.rowHeight
                                    // In its place, but while it is dragged, where it is held
                                    // (the drag sets it, and it is put back when let go)
                                    y: index * triggerRows.rowHeight
                                    z: grip.drag.active ? 2 : 0

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 4
                                        visible: grip.drag.active
                                        color: "#3a3c42"
                                    }

                                    // The handle
                                    Text {
                                        id: handle

                                        x: 2
                                        width: 18
                                        anchors.verticalCenter: parent.verticalCenter
                                        horizontalAlignment: Text.AlignHCenter
                                        color: grip.containsMouse || grip.drag.active ? "#e6e6e6" : "#7d8088"
                                        font.pixelSize: 15
                                        text: "≡"

                                        MouseArea {
                                            id: grip

                                            objectName: "triggerGrip:" + triggerRow.index
                                            anchors.fill: parent
                                            anchors.margins: -4
                                            hoverEnabled: true
                                            // (The inspector scrolls: without this, its scrolling
                                            // would take an up-and-down drag for its own.)
                                            preventStealing: true
                                            cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                            drag.target: triggerRow
                                            drag.axis: Drag.YAxis
                                            drag.minimumY: -triggerRows.rowHeight / 2
                                            drag.maximumY: (triggerHead.triggers.length - 0.5) * triggerRows.rowHeight
                                            onPressed: {
                                                triggerRows.dragging = triggerRow.index
                                                triggerRows.landing = triggerRow.index
                                            }
                                            onPositionChanged: {
                                                if (drag.active)
                                                    triggerRows.landing = triggerRows.landingAt(triggerRow.y)
                                            }
                                            onReleased: {
                                                const from = triggerRows.dragging
                                                const to = triggerRows.landing
                                                triggerRows.dragging = -1
                                                triggerRows.landing = -1
                                                triggerRow.y = Qt.binding(() => triggerRow.index * triggerRows.rowHeight)
                                                if (from < 0 || to < 0 || to === from)
                                                    return
                                                const list = triggerHead.changed(-1, {})
                                                const moved = list.splice(from, 1)[0]
                                                list.splice(to, 0, moved)
                                                triggerHead.set(list, false)
                                            }
                                        }
                                    }

                                    AppTextField {
                                        id: timeField

                                        objectName: "triggerTime:" + triggerRow.index
                                        x: 24
                                        width: 104
                                        height: 26
                                        anchors.verticalCenter: parent.verticalCenter
                                        font.pixelSize: 13
                                        text: Timers.triggerTime(triggerRow.modelData.time)
                                        // Kept when it is a time, put back when it is not
                                        function keep() {
                                            const seconds = Timers.triggerSeconds(text)
                                            if (seconds < 0) {
                                                text = Timers.triggerTime(triggerRow.modelData.time)
                                                return
                                            }
                                            if (Math.abs(seconds - triggerRow.modelData.time) > 1e-9)
                                                triggerHead.set(triggerHead.changed(triggerRow.index, { time: seconds }), false)
                                            else
                                                text = Timers.triggerTime(seconds)
                                        }
                                        // (The inspector held first: keeping the time makes the
                                        // list anew, this row with it.)
                                        Keys.onReturnPressed: { const held = inspector; keep(); held.finished() }
                                        Keys.onEnterPressed: { const held = inspector; keep(); held.finished() }
                                        Keys.onEscapePressed: { text = Timers.triggerTime(triggerRow.modelData.time); inspector.finished() }
                                        onActiveFocusChanged: if (!activeFocus) keep()
                                    }

                                    ColorButton {
                                        objectName: "triggerColor:" + triggerRow.index
                                        x: timeField.x + timeField.width + 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        hasAlpha: false
                                        value: triggerRow.modelData.color
                                        onChanging: (value) => triggerHead.set(triggerHead.changed(triggerRow.index, { color: value }), true)
                                        onPicked: (value) => triggerHead.set(triggerHead.changed(triggerRow.index, { color: value }), false)
                                        onClosed: inspector.finished()
                                    }

                                    AppButton {
                                        objectName: "removeTrigger:" + triggerRow.index
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 28
                                        height: 26
                                        leftPadding: 0
                                        rightPadding: 0
                                        font.pixelSize: 13
                                        text: "×"
                                        onClicked: triggerHead.set(triggerHead.triggers.filter((t, i) => i !== triggerRow.index)
                                                                   .map(t => ({ time: t.time, color: t.color })), false)
                                    }
                                }
                            }
                        }

                        Note {
                            visible: triggerHead.shown
                            text: triggerHead.triggers.length === 0
                                  ? "None. With + a time's words can be made to change colour as it comes to a time: a countdown as it comes down to it,"
                                    + " and on through an overrun, an elapsed time as it goes up past it."
                                  : "The words take a trigger's colour when the time comes down to it (or up to it, for an elapsed time), and keep it"
                                    + " through an overrun. Times are minutes:seconds.hundredths, with hours before them if wanted."
                        }

                        // The clock: how the date is written and how the time is, each one of
                        // five ways (see clocktext.h), and which clock the time is on
                        Line {
                            caption: "Date"
                            visible: linkLine.kind === "clock"

                            Choice {
                                objectName: "linkClockDate"
                                width: textTab.width - 78
                                model: inspector.clockStyles
                                choice: inspector.element ? inspector.element.linkClockDate ?? 0 : 0
                                onChosen: (index) => inspector.setProperties({ linkClockDate: index }, false)
                            }
                        }

                        Line {
                            caption: "Time"
                            visible: linkLine.kind === "clock"

                            Choice {
                                objectName: "linkClockTime"
                                width: textTab.width - 78
                                model: inspector.clockStyles
                                choice: inspector.element ? inspector.element.linkClockTime ?? 0 : 0
                                onChosen: (index) => inspector.setProperties({ linkClockTime: index }, false)
                            }
                        }

                        AppCheck {
                            objectName: "linkClock24"
                            width: parent.width
                            visible: linkLine.kind === "clock"
                            text: "24 hour time"
                            checked: inspector.element !== null && inspector.element.linkClock24 === true
                            onToggled: (checked) => inspector.setProperties({ linkClock24: checked }, false)
                        }

                        // The stage message: whether the box flashes when a message is
                        // shown, and the colour its fill flashes
                        Line {
                            caption: "Flash"
                            visible: linkLine.kind === "stageMessage"

                            AppCheck {
                                objectName: "linkFlash"
                                width: 150
                                anchors.verticalCenter: parent.verticalCenter
                                text: "When it is shown"
                                checked: inspector.element !== null && inspector.element.linkFlash === true
                                onToggled: (checked) => inspector.setProperties({ linkFlash: checked }, false)
                            }

                            ColorButton {
                                objectName: "linkFlashColor"
                                hasAlpha: false
                                enabled: inspector.element !== null && inspector.element.linkFlash === true
                                opacity: enabled ? 1 : 0.4
                                value: inspector.element && inspector.element.linkFlashColor !== undefined ? inspector.element.linkFlashColor : "#ff2d21"
                                onChanging: (value) => inspector.setProperties({ linkFlashColor: value }, true)
                                onPicked: (value) => inspector.setProperties({ linkFlashColor: value }, false)
                                onClosed: inspector.finished()
                            }
                        }

                        Note {
                            visible: linkLine.kind === "stageMessage"
                            text: "What the stage is being told: the stage message, which is typed and shown from the Stage tab of the show controls."
                                  + " Until one is shown, the element shows nothing. Set to flash, the element has that colour for its"
                                  + " fill, on and off, for two seconds each time a message is shown."
                        }

                        Note {
                            visible: linkLine.kind === "element"
                            text: linkLine.elementGone ? "The element this showed the text of is no longer on the slide, so it shows nothing. Choose another."
                                : "The text is the other element's; the font, colour and everything else here are this one's."
                        }

                        Note {
                            visible: linkLine.kind === "slideText"
                            text: linkLine.notes
                                  ? "The notes are those of the slide that is " + (inspector.element !== null && inspector.element.linkSlideNext
                                                                                  ? "to come next" : "live")
                                    + " while this is shown" + (inspector.element !== null && inspector.element.linkSlidePreserve === true
                                      ? ", as they were written: in their own fonts, sizes and colours, and not this element's."
                                      : ": their words, in this element's font and colour.")
                                    + " A slide's notes are written under the slide, in this editor. Until a slide is live, the element's own text stands in for them here."
                                  : "The words are those of the slide that is " + (inspector.element !== null && inspector.element.linkSlideNext
                                                                                  ? "to come next" : "live")
                                    + " while this is shown" + (linkLine.slideSource === Show.ElementNamed ? ", from its elements of that name" : "")
                                    + ", without their formatting: the font, colour and everything else here"
                                    + " are this element's. Until a slide is live, the element's own text stands in for them here."
                        }

                        Note {
                            visible: linkLine.kind === "timer"
                            text: linkLine.timerGone
                                  ? "This workspace has no timer of that name, so the time stays at nothing. Add one called “"
                                    + (inspector.element ? inspector.element.linkTimerName : "") + "” to the timers, or choose another."
                                  : "The time is the timer's; the font, colour and everything else here are this element's."
                                    + " A part that is hidden is counted in the next one shown, so seconds alone count past"
                                    + " sixty. Timers are set up and run from the show controls of the main window."
                        }

                        Note {
                            visible: linkLine.kind === "clock"
                            text: "The date and the time are this computer's, in the words and the order its settings have them."
                                  + " The font, colour and everything else here are this element's."
                        }

                        Note {
                            visible: linkLine.kind === "videoCountdown"
                            text: "How long the video that is playing on the output has left. With none playing, the time is at nothing."
                                  + " A video that loops is counted to the end of each time round, unless it is ignored."
                        }
                    }
                }
            }

            Note {
                visible: inspector.element !== null && inspector.element.linkKind === "other"
                text: !inspector.element ? ""
                      : "In ProPresenter this element shows something this app does not: " + inspector.element.linkLabel.toLowerCase()
                        + ". The link is kept. Shown, the element has nothing in it; here it has "
                        + (inspector.element.linkPicture ? "the fill" : "the text") + " it was left with, to place it and set its look by."
            }
        }
    }
}
