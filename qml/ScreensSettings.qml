import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import SimplePresenterApp

// The Screens section of the settings: the workspace's screens, of both kinds, and what
// each is sent out through on this computer (see Screens).
//
// A line for each screen: its name, where it goes (a window, one of the displays, NDI,
// an output of a Blackmagic card, or nowhere), and for NDI what the source is called,
// how large it is and how many frames a second it has. The list is the workspace's and
// is written to its file as it is changed; where a screen goes is this computer's, and
// is kept in the app's settings.
//
// Where a screen goes is chosen from a menu, as in ProPresenter: each of a Blackmagic
// card's outputs, as Desktop Video Setup names and arranges them, is a menu of the
// formats it can send, and choosing one is choosing the output (see DeckLink). An
// output that can key, which a pair of connectors linked there for fill and key is, has
// ProPresenter's alpha settings under it: the alpha type (none, premultiplied or
// straight), internal or external keying, and the blend.
//
// An audience screen can be several outputs drawn as one, as ProPresenter's combined
// arrangement is (see Screens): its Arrangement, Single or Combined (two outputs side by
// side; one ProPresenter made of more is shown as it is), and under the screen's line a
// line for each other output, where it goes, as for a screen. (Those names are GUESSES at
// ProPresenter's.)
//
// Under the screens, once a card's outputs have been found, its Clock Source: Automatic,
// or one of the outputs, whose own frames the screens going out through a card are then
// drawn by (see decklinkformats.h). ProPresenter has one, kept with its preferences;
// what it calls it on its settings is not known here, and the name is its field's.
//
// After the statistics, the logo ProPresenter's Clear to Logo puts up (F12): a picture or a
// video file, chosen here. ProPresenter has its own in its settings (General), kept with
// its preferences on that computer and not in a workspace; so this is this computer's too,
// kept in the app's settings (Main's logoFile).
Flickable {
    id: section

    // What sends each screen that goes over NDI or through a card, by the screen's id (see
    // NdiScreen, DeckLinkScreen): to say how that is going. And what each audience screen is
    // drawn with (an OutputScene, or the window it is in), for how long its frames are.
    property var senders: ({})
    property var scenes: ({})
    // The logo's file, "" for none, and the media files it can be (a file dialog's filter)
    property string logoFile: ""
    property string logoFilter: ""

    // Something went wrong changing the list
    signal failed(string text)
    // A screen has been set to NDI and NDI's library is not here: how to get it is wanted
    signal ndiWanted
    // Another logo was chosen, or none ("")
    signal logoFileEdited(string file)
    // The menu of where a screen can go is to be shown (by the operator window, whose
    // menus can have menus in them), under an item
    signal menuWanted(var rows, var item, real x, real y)

    readonly property var sizes: [[1280, 720], [1920, 1080], [2560, 1440], [3840, 2160]]

    function say(error) {
        if (error !== "")
            failed(error)
    }

    // The menu of what the screens going out through a card are drawn by: Automatic, the
    // app's own clock, or one of the card's outputs, by its frames
    function clockRows() {
        const rows = [{ label: "Automatic", current: DeckLink.clockSource === "", run: () => DeckLink.setClockSource("", "") }]
        for (const card of DeckLink.outputs) {
            const id = card.id
            const name = card.name
            rows.push({ label: name, current: DeckLink.clockSource === id, run: () => DeckLink.setClockSource(id, name) })
        }
        if (DeckLink.clockSource !== "" && !DeckLink.outputs.some(card => card.id === DeckLink.clockSource))
            rows.push({ label: DeckLink.clockSourceName + " (not here)", current: true, run: () => {} })
        return rows
    }

    // The screens going out through a card that are drawn by the chosen output's frames now
    readonly property var keptToClock: Object.values(senders).filter(sender => sender && sender.clock !== undefined && sender.clock !== ""
                                                                               && !sender.clockShared)
    // The outputs of a screen of several outputs going out through a card, which are kept
    // to the frames of one of themselves whatever the Clock Source is (see DeckLinkScreen)
    readonly property var keptTogether: Object.values(senders).filter(sender => sender && sender.clockShared === true)

    contentHeight: column.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    component ScreenRow: Rectangle {
        id: row

        // The screen, and which of its outputs this line is for: 0 for the screen's own, the
        // others' for a screen of several (see Screens' `parts`). (Set by the list, and not
        // required: the list of a screen's lines counts its parts.)
        property var modelData: ({})
        property int part: 0
        readonly property var screen: part === 0 ? modelData : Object.assign({}, modelData, (modelData.parts ?? [])[part] ?? {})
        readonly property var sender: section.senders[screen.key ?? screen.id] ?? null
        // The card output it goes to, as found now, or null
        readonly property var card: screen.output === "decklink" ? DeckLink.outputs.find(output => output.id === screen.decklinkOutput) ?? null : null
        readonly property bool keys: card !== null && (card.internal || card.external)
        readonly property bool keyed: screen.decklinkAlpha !== "none"
        // Where it goes, in a few words
        readonly property string outputLabel: {
            switch (screen.output) {
            case "window":
                return "A window of its own"
            case "display": {
                const display = Screens.displays.find(candidate => candidate.name === screen.display)
                return "Display: " + (display ? display.label : screen.display + " (not plugged in)")
            }
            case "ndi":
                return "NDI"
            case "decklink":
                return (screen.decklinkName !== "" ? screen.decklinkName : "Blackmagic") + " · " + screen.decklinkFormat
            default:
                return "Nothing"
            }
        }

        // ProPresenter's arrangements of a screen's outputs, as far as they are drawn here: one,
        // or two side by side combined into one screen (one ProPresenter made of more is
        // shown as it is, and drawn so)
        function arrangementRows() {
            const id = screen.id
            const now = screen
            const settings = section
            const arrange = (columns, rows) => settings.say(Screens.setArrangement(id, columns, rows))
            const rows = [{ label: "Single", current: now.columns * now.rows === 1, run: () => arrange(1, 1) },
                          { label: "Combined: two outputs side by side", current: now.columns === 2 && now.rows === 1, run: () => arrange(2, 1) }]
            if (now.columns * now.rows > 1 && !(now.columns === 2 && now.rows === 1))
                rows.push({ label: "Combined: " + now.columns + " across, " + now.rows + " down", current: true, run: () => {} })
            return rows
        }

        // The menu of where it can go: a window, each display, NDI, each card output with
        // its formats, nothing. (What each does is worked out from values of its own:
        // changing a screen makes the list anew, and this line of it with it.)
        function outputRows() {
            const id = screen.id
            const part = row.part
            const now = screen
            const settings = section
            const choose = (changes, ask) => {
                Screens.setPartOutput(id, part, changes)
                if (ask)
                    settings.ndiWanted()
            }
            const rows = [{ label: "A window of its own", current: now.output === "window", run: () => choose({ output: "window", display: "" }) }]
            for (const display of Screens.displays)
                rows.push({ label: "Display: " + display.label, current: now.output === "display" && now.display === display.name,
                            run: () => choose({ output: "display", display: display.name }) })
            if (now.output === "display" && !now.displayThere)
                rows.push({ label: "Display: " + now.display + " (not plugged in)", current: true, run: () => {} })
            rows.push({ label: "NDI", current: now.output === "ndi", run: () => choose({ output: "ndi", display: "" }, !Ndi.available) })
            const cards = DeckLink.outputs
            if (cards.length > 0 || now.output === "decklink")
                rows.push({ header: "Blackmagic" })
            for (const card of cards) {
                const here = now.output === "decklink" && now.decklinkOutput === card.id
                rows.push({ label: card.name, current: here, items: [{ header: card.name }].concat(card.formats.map(format => ({
                    label: format, current: here && now.decklinkFormat === format,
                    // (An output that cannot key sends the screen as it is: the alpha
                    // settings are not open for it.)
                    run: () => choose({ output: "decklink", display: "", decklinkOutput: card.id, decklinkName: card.name, decklinkFormat: format,
                                        decklinkAlpha: card.internal || card.external ? now.decklinkAlpha : "none" })
                }))) })
            }
            if (now.output === "decklink" && !cards.some(card => card.id === now.decklinkOutput))
                rows.push({ label: now.decklinkName + " (not here)", current: true, run: () => {} })
            rows.push({ label: "Nothing", current: now.output === "none", run: () => choose({ output: "none", display: "" }) })
            return rows
        }

        objectName: "screenRow"
        width: parent ? parent.width : 0
        height: body.height + 16
        radius: 6
        color: "#2b2d31"

        Column {
            id: body

            x: 10
            y: 8
            width: parent.width - 20
            spacing: 8

            Row {
                spacing: 8

                // (A part of a screen of several outputs is named by its place; the screen's
                // name is on its first line)
                Text {
                    visible: row.part > 0
                    width: 200
                    height: 28
                    verticalAlignment: Text.AlignVCenter
                    color: "#c9cbd0"
                    font.pixelSize: 13
                    text: "Output " + (row.part + 1)
                }

                AppTextField {
                    objectName: "screenName"
                    visible: row.part === 0
                    width: 200
                    height: 28
                    font.pixelSize: 13
                    text: row.screen.name
                    onEditingFinished: {
                        const typed = text.trim()
                        const settings = section
                        const id = row.screen.id
                        const changed = typed !== row.screen.name
                        text = Qt.binding(() => row.screen.name)
                        if (changed)
                            settings.say(Screens.rename(id, typed))
                    }
                }

                AppButton {
                    id: outputButton

                    objectName: "screenOutput"
                    width: Math.min(400, body.width - 200 - remove.width - 16)
                    height: 28
                    font.pixelSize: 13
                    text: row.outputLabel + "  ▾"
                    // (The card outputs are looked for again each time: Desktop Video
                    // Setup may have arranged them otherwise since.)
                    onClicked: {
                        DeckLink.refresh()
                        section.menuWanted(row.outputRows(), outputButton, 0, outputButton.height)
                    }
                }

                // Remove
                AppButton {
                    id: remove

                    objectName: "screenRemove"
                    visible: row.part === 0
                    height: 28
                    leftPadding: 10
                    rightPadding: 10
                    font.pixelSize: 12
                    text: "Remove"
                    onClicked: section.say(Screens.remove(row.screen.id))
                }
            }

            // An audience screen's arrangement: its outputs, one or combined (on its first line)
            Row {
                spacing: 8
                visible: row.part === 0 && row.screen.kind === "audience"

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#9a9da3"
                    font.pixelSize: 12
                    text: "Arrangement"
                }

                AppButton {
                    id: arrangementButton

                    objectName: "screenArrangement"
                    height: 26
                    leftPadding: 10
                    rightPadding: 10
                    font.pixelSize: 12
                    text: (row.screen.columns * row.screen.rows === 1 ? "Single"
                           : row.screen.columns === 2 && row.screen.rows === 1 ? "Combined: two outputs side by side"
                           : "Combined: " + row.screen.columns + " across, " + row.screen.rows + " down") + "  ▾"
                    onClicked: section.menuWanted(row.arrangementRows(), arrangementButton, 0, arrangementButton.height)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.screen.columns * row.screen.rows > 1
                    color: "#9a9da3"
                    font.pixelSize: 12
                    text: "One picture of " + row.screen.width + " × " + row.screen.height + ", each output a part of it."
                }
            }

            // What an NDI source is called, its size and its rate
            Row {
                spacing: 8
                visible: row.screen.output === "ndi"

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#9a9da3"
                    font.pixelSize: 12
                    text: "Called"
                }

                AppTextField {
                    objectName: "screenNdiName"
                    width: 200
                    height: 26
                    font.pixelSize: 12
                    text: row.screen.ndiName
                    onEditingFinished: {
                        const typed = text.trim()
                        const id = row.screen.id
                        const part = row.part
                        const changed = typed !== "" && typed !== row.screen.ndiName
                        text = Qt.binding(() => row.screen.ndiName)
                        if (changed)
                            Screens.setPartOutput(id, part, { ndiName: typed })
                    }
                }

                AppComboBox {
                    id: sizeChoice

                    // The usual sizes, and the screen's own if it is none of them
                    readonly property var choices: {
                        const all = section.sizes.slice()
                        for (const own of [[row.screen.width, row.screen.height], [row.screen.ndiWidth, row.screen.ndiHeight]]) {
                            if (!all.some(size => size[0] === own[0] && size[1] === own[1]))
                                all.push(own)
                        }
                        return all
                    }

                    objectName: "screenNdiSize"
                    width: 130
                    height: 26
                    font.pixelSize: 12
                    model: choices.map(size => size[0] + " × " + size[1])
                    currentIndex: Math.max(0, choices.findIndex(size => size[0] === row.screen.ndiWidth && size[1] === row.screen.ndiHeight))
                    onActivated: (index) => Screens.setPartOutput(row.screen.id, row.part, { ndiWidth: choices[index][0], ndiHeight: choices[index][1] })
                }

                AppComboBox {
                    objectName: "screenNdiRate"
                    width: 110
                    height: 26
                    font.pixelSize: 12
                    model: Screens.rates.map(rate => rate + " fps")
                    currentIndex: Math.max(0, Screens.rates.indexOf(row.screen.ndiRate))
                    onActivated: (index) => Screens.setPartOutput(row.screen.id, row.part, { ndiRate: Screens.rates[index] })
                }
            }

            // A Blackmagic output's keying, as ProPresenter's Alpha settings have it: for an
            // output that can key (a linked pair), and not otherwise. Made only for a screen
            // that goes to a Blackmagic output: the settings are made at start, and these
            // controls on every screen's line would be work at every start for nothing.
            Loader {
                active: row.screen.output === "decklink"
                visible: active

                sourceComponent: Row {
                    spacing: 8
                    enabled: row.keys

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#9a9da3"
                        font.pixelSize: 12
                        text: "Alpha"
                    }

                    AppComboBox {
                        readonly property var values: ["none", "premultiplied", "straight"]

                        objectName: "screenDeckLinkAlpha"
                        width: 140
                        height: 26
                        font.pixelSize: 12
                        model: ["None", "Premultiplied", "Straight"]
                        currentIndex: Math.max(0, values.indexOf(row.screen.decklinkAlpha))
                        onActivated: (index) => Screens.setPartOutput(row.screen.id, row.part, { decklinkAlpha: values[index] })
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#9a9da3"
                        font.pixelSize: 12
                        text: "Key"
                    }

                    AppComboBox {
                        readonly property var values: ["internal", "external"]

                        objectName: "screenDeckLinkKey"
                        width: 110
                        height: 26
                        font.pixelSize: 12
                        enabled: row.keyed
                        model: ["Internal", "External"]
                        currentIndex: Math.max(0, values.indexOf(row.screen.decklinkKey))
                        onActivated: (index) => Screens.setPartOutput(row.screen.id, row.part, { decklinkKey: values[index] })
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#9a9da3"
                        font.pixelSize: 12
                        text: "Blend"
                    }

                    NumberField {
                        objectName: "screenDeckLinkBlend"
                        width: 64
                        from: 0
                        to: 100
                        step: 5
                        suffix: "%"
                        enabled: row.keyed
                        value: row.screen.decklinkBlend
                        onEdited: (value) => Screens.setPartOutput(row.screen.id, row.part, { decklinkBlend: Math.round(value) })
                    }
                }
            }

            // Its video delay, as ProPresenter's outputs have one: all of the screen shown so
            // many of its frames late, to be level with sound heard late, or with a screen
            // whose picture is late for what it goes through (see OutputScene). An audience
            // screen's alone, for now: a stage screen is drawn as it is.
            Row {
                spacing: 8
                visible: row.screen.kind === "audience" && row.screen.output !== "none"

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#9a9da3"
                    font.pixelSize: 12
                    text: "Video Delay"
                }

                NumberField {
                    objectName: "screenVideoDelay"
                    width: 56
                    from: 0
                    to: Screens.mostVideoDelay
                    enabled: Screens.videoDelayPossible
                    value: row.screen.videoDelay
                    // (Kept once the field has done with the edit: keeping it makes the list of
                    // screens again, and this row with it)
                    onEdited: (value) => {
                        const id = row.screen.id
                        const part = row.part
                        Qt.callLater(() => Screens.setPartOutput(id, part, { videoDelay: Math.round(value) }))
                    }
                }

                Text {
                    objectName: "screenVideoDelayWords"
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#9a9da3"
                    font.pixelSize: 12
                    // (By the frames the screen is drawn at, as its scene has them: a window's
                    // are those of the display it is on, which only the window knows)
                    readonly property var scene: section.scenes[row.screen.key ?? row.screen.id] ?? null
                    readonly property real frame: scene !== null && scene.frameInterval > 0 ? scene.frameInterval : Screens.frameIntervalOf(row.screen)
                    text: !Screens.videoDelayPossible ? "The app is not drawing with OpenGL here, which a delay needs."
                        : (row.screen.videoDelay === 1 ? "frame" : "frames")
                          + (row.screen.videoDelay > 0 ? ", " + Math.round(row.screen.videoDelay * frame) + " ms" : "")
                }
            }

            // How it is going
            Text {
                objectName: "screenStatus"
                width: parent.width
                wrapMode: Text.Wrap
                font.pixelSize: 12
                readonly property bool wrong: (row.screen.output === "ndi" && row.sender !== null && row.sender.problem !== "")
                                              || (row.screen.output === "ndi" && !Ndi.available)
                                              || (row.screen.output === "display" && !row.screen.displayThere)
                                              || (row.screen.output === "decklink" && ((row.sender !== null && row.sender.problem !== "")
                                                                                       || (DeckLink.looked && !DeckLink.available)))
                color: wrong ? "#ff9a8a" : "#9a9da3"
                text: row.screen.output === "none" ? "Not drawn. Things that name this screen still find it."
                    : row.screen.output === "display" ? (row.screen.displayThere ? "Fills that display." : "That display is not plugged in, so this screen is not shown.")
                    : row.screen.output === "window" ? "A small window that floats over this one. Double-click its title bar to fill the display it is on."
                    : row.screen.output === "decklink" ? (DeckLink.looked && !DeckLink.available ? DeckLink.problem
                        : row.sender === null ? ""
                        : row.sender.problem !== "" ? row.sender.problem
                        : !row.sender.sending ? "Switched off with the " + (row.screen.kind === "stage" ? "stage" : "audience") + " screens, on the toolbar."
                        : "Going out through " + row.screen.decklinkName + " as " + row.screen.decklinkFormat
                          + (row.keyed ? ", keyed " + row.screen.decklinkKey + "ly, " + row.screen.decklinkAlpha + ", at " + row.screen.decklinkBlend + "%." : ".")
                          + (row.sender.clock === "" ? ""
                             : !row.sender.clockShared ? " Drawn in time with the frames of " + row.sender.clock + "."
                             : " Drawn in time with the frames of " + row.sender.clock + ", as this screen's other output is"
                               + (row.sender.apart >= 0 ? ": by the card's clocks their frames begin " + row.sender.apart.toFixed(1) + " ms apart" : "")
                               + (row.sender.reference === 1 ? ", and the card says it is locked to a reference signal."
                                  : row.sender.reference === 0 ? ", and the card says it has no reference signal." : "."))
                          + (row.card === null && DeckLink.looked ? " (It is not among the outputs found now.)" : ""))
                    : !Ndi.available ? "NDI's library is not on this computer yet, so this screen is not being sent."
                    : row.sender === null ? ""
                    : row.sender.problem !== "" ? row.sender.problem
                    : !row.sender.sending ? "Switched off with the " + (row.screen.kind === "stage" ? "stage" : "audience") + " screens, on the toolbar."
                    : "On the network, " + row.sender.width + " × " + row.sender.height + ". "
                      + (row.sender.receivers === 0 ? "Nothing is taking it yet." : row.sender.receivers === 1 ? "One thing is taking it."
                                                                                                                 : row.sender.receivers + " things are taking it.")
            }

            AppButton {
                id: getNdi

                objectName: "screenGetNdi"
                height: 26
                leftPadding: 10
                rightPadding: 10
                font.pixelSize: 12
                visible: row.screen.output === "ndi" && !Ndi.available
                text: "Get NDI's Library…"
                onClicked: section.ndiWanted()
            }
        }
    }

    Column {
        id: column

        width: section.width
        spacing: 12

        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            color: "#b0b3b8"
            font.pixelSize: 13
            text: "A screen is somewhere the show is drawn for. An audience screen gets the slides, the media and the props; "
                + "a stage screen gets a stage layout. The screens are the workspace's, and are the ones ProPresenter has for it. "
                + "What each is sent out through is this computer's. The two buttons at the right of the toolbar switch all the "
                + "screens of a kind on and off together."
        }

        Repeater {
            model: [{ kind: "audience", title: "Audience screens", list: Screens.audience }, { kind: "stage", title: "Stage screens", list: Screens.stage }]

            Column {
                id: group

                required property var modelData

                width: column.width
                spacing: 8

                Row {
                    spacing: 10

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#e6e6e6"
                        font.pixelSize: 15
                        font.bold: true
                        text: group.modelData.title
                    }

                    AppButton {
                        objectName: group.modelData.kind === "stage" ? "addStageScreen" : "addAudienceScreen"
                        height: 26
                        leftPadding: 10
                        rightPadding: 10
                        font.pixelSize: 12
                        text: "+ Add"
                        enabled: Screens.screens.length < Screens.limit
                        onClicked: section.say(Screens.add(group.modelData.kind))
                    }
                }

                Repeater {
                    model: group.modelData.list

                    // A screen's line, and a line for each of its other outputs, for a
                    // screen of several (see Screens' `parts`)
                    Column {
                        id: screenLines

                        required property var modelData

                        width: column.width
                        spacing: 4

                        Repeater {
                            model: screenLines.modelData.parts ? screenLines.modelData.parts.length : 1

                            ScreenRow {
                                required property int index

                                modelData: screenLines.modelData
                                part: index
                                x: index > 0 ? 24 : 0
                                width: screenLines.width - x
                            }
                        }
                    }
                }

                Text {
                    visible: group.modelData.list.length === 0
                    color: "#9a9da3"
                    font.pixelSize: 12
                    text: "None."
                }
            }
        }

        Text {
            objectName: "screenCount"
            color: "#9a9da3"
            font.pixelSize: 12
            text: Screens.screens.length + " of the " + Screens.limit + " screens a workspace can have."
        }

        // As ProPresenter's Screens settings have it, in its words (see OutputScene)
        AppCheck {
            objectName: "showStatistics"
            text: "Show Performance Statistics On Screen"
            checked: Screens.showStatistics
            onToggled: (checked) => Screens.showStatistics = checked
        }

        // The logo: its file's name, Choose… and, while one is set, None
        Row {
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: "#9a9da3"
                font.pixelSize: 12
                text: "Logo"
            }

            Text {
                objectName: "logoFileName"
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 320)
                elide: Text.ElideMiddle
                color: section.logoFile === "" ? "#7d8088" : "#e6e6e6"
                font.pixelSize: 13
                text: section.logoFile === "" ? "None" : section.logoFile.replace(/^.*\//, "")
            }

            AppButton {
                objectName: "chooseLogo"
                height: 28
                font.pixelSize: 13
                text: "Choose…"
                onClicked: {
                    logoDialog.active = true
                    logoDialog.item.open()
                }
            }

            AppButton {
                objectName: "noLogo"
                height: 28
                font.pixelSize: 13
                visible: section.logoFile !== ""
                text: "None"
                onClicked: section.logoFileEdited("")
            }
        }

        Text {
            width: parent.width
            wrapMode: Text.Wrap
            color: "#9a9da3"
            font.pixelSize: 12
            text: "Clear to Logo (F12, and in the menu of the clear buttons) clears everything and puts this up, as media is put up, "
                + "until anything else comes on: a slide, media, a prop, a message, an announcement, a video input or audio."
        }

        // (Made when it is first wanted: a dialog made with the window is a cost at every start)
        Loader {
            id: logoDialog

            active: false

            sourceComponent: FileDialog {
                title: "Choose the Logo"
                nameFilters: [section.logoFilter, "All files (*)"]
                onAccepted: section.logoFileEdited(decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
            }
        }

        // The clock: once there are card outputs to choose from, or one has been chosen
        Column {
            width: parent.width
            spacing: 4
            visible: (DeckLink.looked && DeckLink.available && DeckLink.outputs.length > 0) || DeckLink.clockSource !== ""

            Row {
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#9a9da3"
                    font.pixelSize: 12
                    text: "Clock Source"
                }

                AppButton {
                    id: clockButton

                    objectName: "clockSource"
                    height: 28
                    font.pixelSize: 13
                    text: (DeckLink.clockSource === "" ? "Automatic" : DeckLink.clockSourceName) + "  ▾"
                    onClicked: {
                        DeckLink.refresh()
                        section.menuWanted(section.clockRows(), clockButton, 0, clockButton.height)
                    }
                }
            }

            Text {
                objectName: "clockSourceStatus"
                width: parent.width
                wrapMode: Text.Wrap
                color: "#9a9da3"
                font.pixelSize: 12
                text: (DeckLink.clockSource === ""
                       ? "Each display is drawn at its own refreshes, and each screen going out through a card by the app's own clock, at its "
                         + "format's rate. A card goes by a clock of its own, and the two drift apart a little at every frame."
                       : section.keptToClock.length === 0
                       ? DeckLink.clockSourceName + " is not going out now, so the screens going out through a card are drawn by the app's own "
                         + "clock, until it is."
                       : "The screens going out through a card at the rate of " + DeckLink.clockSourceName + " are drawn in time with its frames, "
                         + "each a little before one begins. A screen at another rate, and every display, keeps its own.")
                      + (section.keptTogether.length > 0
                         ? " The card outputs of a screen of several outputs are drawn in time with the frames of one of themselves, whatever "
                           + "this is set to, so that they are handed their parts of the picture between the same two frames"
                           + (DeckLink.clockSource === "" ? "; and by Automatic, so is any other screen going out through a card at their rate."
                                                          : ".")
                         : "")
            }
        }

        Text {
            objectName: "deckLinkNote"
            width: parent.width
            wrapMode: Text.Wrap
            color: "#9a9da3"
            font.pixelSize: 12
            text: "Blackmagic: " + (!DeckLink.looked ? "its cards are looked for when a screen's menu of where it goes is opened."
                  : !DeckLink.available ? DeckLink.problem
                  : "Desktop Video " + DeckLink.version + ", " + (DeckLink.outputs.length === 0 ? "with no outputs." : DeckLink.outputs.length === 1 ? "one output." : DeckLink.outputs.length + " outputs."))
                + " The outputs are as Blackmagic's Desktop Video Setup names and arranges them: a pair of connectors linked there for fill "
                + "and key is one output, which can key. Video only, for now. DeckLink is Blackmagic Design's."
        }

        Text {
            objectName: "ndiNote"
            width: parent.width
            wrapMode: Text.Wrap
            color: "#9a9da3"
            font.pixelSize: 12
            textFormat: Text.StyledText
            linkColor: "#6fb3ff"
            onLinkActivated: (link) => Qt.openUrlExternally(link)
            text: (Ndi.available ? "NDI: " + Ndi.version + ". " : "")
                + "NDI sends a screen over the local network to anything that takes it: a vision mixer, OBS, a monitor on another computer. "
                + "It is drawn and compressed on this computer, which is work: 1920 × 1080 at 30 frames a second is a fair place to start. "
                + "NDI® is a registered trademark of Vizrt NDI AB: <a href=\"https://ndi.video\">ndi.video</a>."
        }
    }
}
