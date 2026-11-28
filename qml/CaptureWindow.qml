import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Window
import SimplePresenterApp

// ProPresenter's Capture Settings window: what is captured, where it goes, and how
// (Capture has what a capture is; src/capturesettings.h what is chosen here, and what of
// it is a guess).
//
// The rows are ProPresenter's, in its order, as its help's pictures show them: a Preset;
// the Source, which is one of the screens, and the Destination, a file ("Disk") or a
// server ("RTMP"); then for a server its Address, its Key, an Encoding (a size, a rate
// and megabits a second in one) and Save Local Copy, and for a file Save To, a Codec, a
// Resolution and a Frame Rate; Audio, which opens the routing of the app's channels to
// the capture's left and right; and under a line the one button, which starts the
// capture and, while one runs, stops it. Above the button, while one runs or when one
// has stopped for a reason of its own, is how it is going.
//
// What is this app's own here: the line that says which encoder is making the capture;
// for a stream, Graphics Card, which lets the graphics card's encoder make it even where
// it cannot hold the bitrate (this computer's, kept in the app's settings: see Capture);
// a preset can be removed (ProPresenter's help has only "Save As"); and a key is shown
// as dots except while it is being typed, since this window may be on a screen that
// others can see.
//
// The settings are the workspace's and are written as they are changed. None but the
// sound's routing can be changed while a capture runs.
Window {
    id: captureWindow

    required property var owner
    // What went wrong with the last change made here, if anything did
    property string refused: ""
    // Whether a preset is being named, and whether the sound's routing is open
    property bool naming: false
    readonly property var settings: Capture.settings
    readonly property bool toServer: settings.destination === "rtmp"
    readonly property bool toFile: settings.destination === "disk" || (toServer && settings.saveLocal)
    readonly property bool held: Capture.busy

    function change(changes) {
        refused = Capture.set(changes)
    }

    title: "Capture Settings"
    visible: owner.captureOpen
    onClosing: owner.captureOpen = false
    // As tall as its rows, which come and go with the destination, and no other size
    readonly property int tall: rows.height + 28
    width: 520
    height: tall
    minimumWidth: 520
    maximumWidth: 520
    minimumHeight: tall
    maximumHeight: tall
    color: "#1e1f23"
    flags: Qt.Window
    transientParent: owner

    component Named: Text {
        width: 138
        height: 30
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        color: "#c9ccd2"
        font.pixelSize: 13
    }

    component Line: Rectangle {
        width: rows.width
        height: 1
        color: "#3a3c42"
    }

    Column {
        id: rows

        x: 18
        y: 14
        width: captureWindow.width - 36
        spacing: 8

        readonly property real fieldWidth: width - 146

        // ---- Preset
        Row {
            spacing: 8

            Named { text: "Preset:" }

            AppComboBox {
                id: presetBox

                objectName: "capturePreset"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                // The presets by name, with ProPresenter's "No Preset" before them and
                // its "Save As" after; and, with one chosen, the way to remove it
                readonly property var removable: Capture.presets.find(preset => preset.id === Capture.activePreset) ?? null
                model: ["No Preset"].concat(Capture.presets.map(preset => preset.name)).concat(["Save As…"])
                    .concat(removable ? ["Remove “" + removable.name + "”"] : [])
                currentIndex: Capture.presets.findIndex(preset => preset.id === Capture.activePreset) + 1
                onActivated: (index) => {
                    const presets = Capture.presets
                    if (index >= 1 && index <= presets.length) {
                        captureWindow.refused = Capture.choosePreset(presets[index - 1].id)
                    } else if (index === presets.length + 1) {
                        captureWindow.naming = true
                        presetName.text = ""
                        presetName.forceActiveFocus()
                    } else if (index === presets.length + 2 && removable) {
                        captureWindow.refused = Capture.removePreset(removable.id)
                    }
                    // (What it shows is what is so, not what was clicked)
                    currentIndex = Qt.binding(() => Capture.presets.findIndex(preset => preset.id === Capture.activePreset) + 1)
                }
            }
        }

        Row {
            visible: captureWindow.naming
            spacing: 8

            Named { text: "Save As:" }

            AppTextField {
                id: presetName

                objectName: "capturePresetName"
                width: rows.fieldWidth - 148
                height: 30
                placeholderText: "The preset's name"
                onAccepted: saveNamed.clicked()
                Keys.onEscapePressed: captureWindow.naming = false
            }

            AppButton {
                id: saveNamed

                objectName: "capturePresetSave"
                width: 66
                height: 30
                font.pixelSize: 13
                text: "Save"
                onClicked: {
                    captureWindow.refused = Capture.savePreset(presetName.text)
                    if (captureWindow.refused === "")
                        captureWindow.naming = false
                }
            }

            AppButton {
                width: 66
                height: 30
                font.pixelSize: 13
                text: "Cancel"
                onClicked: captureWindow.naming = false
            }
        }

        Line {}

        // ---- Source, and Destination
        Row {
            spacing: 8

            Named { text: "Source:" }

            AppComboBox {
                objectName: "captureSource"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                model: Capture.screens.map(screen => screen.name)
                currentIndex: Capture.screens.findIndex(screen => screen.id === Capture.source.id)
                onActivated: (index) => captureWindow.change({ screenId: Capture.screens[index].id })
            }
        }

        Row {
            spacing: 8

            Named { text: "Destination:" }

            AppComboBox {
                objectName: "captureDestination"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                // (A workspace ProPresenter has set to Resi says so here, until another is
                // chosen: it is not something this app can send to)
                model: captureWindow.settings.destination === "resi" ? ["Disk", "RTMP", "Resi (not in this app)"] : ["Disk", "RTMP"]
                currentIndex: ["disk", "rtmp", "resi"].indexOf(captureWindow.settings.destination)
                onActivated: (index) => {
                    if (index < 2)
                        captureWindow.change({ destination: index === 1 ? "rtmp" : "disk" })
                }
            }
        }

        Line {}

        // ---- To a server
        Row {
            visible: captureWindow.toServer
            spacing: 8

            Named { text: "Address:" }

            AppTextField {
                objectName: "captureAddress"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                placeholderText: "rtmps://example.com/live"
                text: captureWindow.settings.address
                onEditingFinished: if (text !== captureWindow.settings.address) captureWindow.change({ address: text })
            }
        }

        Row {
            visible: captureWindow.toServer
            spacing: 8

            Named { text: "Key:" }

            AppTextField {
                objectName: "captureKey"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                // (Dots, except while it is being typed: see the top of this file)
                echoMode: activeFocus ? TextInput.Normal : TextInput.Password
                text: captureWindow.settings.key
                onEditingFinished: if (text !== captureWindow.settings.key) captureWindow.change({ key: text })
            }
        }

        Row {
            visible: captureWindow.toServer
            spacing: 8

            Named { text: "Encoding:" }

            AppComboBox {
                objectName: "captureEncoding"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                model: Capture.encodings
                currentIndex: Capture.encodings.indexOf(captureWindow.settings.encoding)
                onActivated: (index) => captureWindow.change({ encoding: Capture.encodings[index] })
            }
        }

        Row {
            visible: captureWindow.toServer
            spacing: 8

            Named { text: "Save Local Copy:" }

            AppCheck {
                objectName: "captureSaveLocal"
                height: 30
                available: !captureWindow.held
                checked: captureWindow.settings.saveLocal
                onToggled: (checked) => {
                    if (available)
                        captureWindow.change({ saveLocal: checked })
                }
            }
        }

        // This app's own, and this computer's (kept in the app's settings): whether a
        // stream may be made by the graphics card's encoder run at a quality, where the
        // graphics card's driver cannot hold it to the Encoding's bits a second. Without
        // it such a stream is made by the processor, which holds to them and costs a
        // good part of a processor.
        Row {
            visible: captureWindow.toServer
            spacing: 8

            Named { text: "Graphics Card:" }

            AppCheck {
                objectName: "captureCardAtQuality"
                height: 30
                available: !captureWindow.held
                text: "even if it cannot hold the bitrate"
                checked: Capture.cardAtQuality
                onToggled: (checked) => {
                    if (available)
                        Capture.cardAtQuality = checked
                }
            }
        }

        // ---- To a file
        Row {
            visible: captureWindow.toFile
            spacing: 8

            Named { text: "Save To:" }

            AppComboBox {
                id: saveTo

                objectName: "captureSaveTo"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                // The three folders ProPresenter offers by name, another if one has been
                // chosen, and the way to choose one
                readonly property bool other: captureWindow.settings.folderKind === "other"
                model: ["Desktop", "Documents", "Videos"].concat(other ? [captureWindow.settings.folderName] : []).concat(["Other…"])
                currentIndex: other ? 3 : captureWindow.settings.folderKind === "desktop" ? 0 : captureWindow.settings.folderKind === "documents" ? 1 : 2
                onActivated: (index) => {
                    if (index < 3) {
                        captureWindow.change({ folderKind: ["desktop", "documents", "videos"][index] })
                    } else if (index === count - 1) {
                        folderLoader.active = true
                        folderLoader.item.currentFolder = "file://" + captureWindow.settings.folderPath
                        folderLoader.item.open()
                    }
                    currentIndex = Qt.binding(() => saveTo.other ? 3 : captureWindow.settings.folderKind === "desktop" ? 0
                                                  : captureWindow.settings.folderKind === "documents" ? 1 : 2)
                }
            }
        }

        Row {
            visible: !captureWindow.toServer
            spacing: 8

            Named { text: "Codec:" }

            AppComboBox {
                objectName: "captureCodec"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                // (A codec of ProPresenter's that this app does not make is named, so that
                // it is seen why the capture will not start, until another is chosen)
                readonly property bool foreign: !captureWindow.settings.codecMade
                model: Capture.codecs.map(codec => codec.name).concat(foreign ? [captureWindow.settings.codecName + " (not in this app)"] : [])
                currentIndex: foreign ? Capture.codecs.length : Capture.codecs.findIndex(codec => codec.codec === captureWindow.settings.codec)
                onActivated: (index) => {
                    if (index < Capture.codecs.length)
                        captureWindow.change({ codec: Capture.codecs[index].codec })
                }
            }
        }

        Row {
            visible: !captureWindow.toServer
            spacing: 8

            Named { text: "Resolution:" }

            AppComboBox {
                id: resolution

                objectName: "captureResolution"
                width: custom ? 150 : rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                // ProPresenter's two, and a size of one's own
                property bool customAsked: false
                readonly property int usual: captureWindow.settings.width === 1920 && captureWindow.settings.height === 1080 ? 0
                                             : captureWindow.settings.width === 1280 && captureWindow.settings.height === 720 ? 1 : 2
                readonly property bool custom: usual === 2 || customAsked
                model: ["1920 x 1080", "1280 x 720", "Custom"]
                currentIndex: custom ? 2 : usual
                onActivated: (index) => {
                    customAsked = index === 2
                    if (index < 2)
                        captureWindow.change(index === 0 ? { width: 1920, height: 1080 } : { width: 1280, height: 720 })
                    currentIndex = Qt.binding(() => resolution.custom ? 2 : resolution.usual)
                }
            }

            NumberField {
                objectName: "captureWidth"
                visible: resolution.custom
                width: 76
                height: 30
                enabled: !captureWindow.held
                from: 64
                to: 3840
                value: captureWindow.settings.width
                onEdited: (value) => captureWindow.change({ width: Math.round(value) })
            }

            Text {
                visible: resolution.custom
                height: 30
                verticalAlignment: Text.AlignVCenter
                color: "#8d9097"
                font.pixelSize: 13
                text: "x"
            }

            NumberField {
                objectName: "captureHeight"
                visible: resolution.custom
                width: 76
                height: 30
                enabled: !captureWindow.held
                from: 64
                to: 2160
                value: captureWindow.settings.height
                onEdited: (value) => captureWindow.change({ height: Math.round(value) })
            }
        }

        Row {
            visible: !captureWindow.toServer
            spacing: 8

            Named { text: "Frame Rate:" }

            AppComboBox {
                objectName: "captureRate"
                width: rows.fieldWidth
                height: 30
                enabled: !captureWindow.held
                model: Capture.rates.map(rate => rate.name + " fps")
                currentIndex: Capture.rates.findIndex(rate => rate.rate === captureWindow.settings.rate)
                onActivated: (index) => captureWindow.change({ rate: Capture.rates[index].rate })
            }
        }

        // ---- Audio
        Row {
            spacing: 8

            Named { text: "Audio:" }

            AppButton {
                objectName: "captureRoutingButton"
                width: rows.fieldWidth
                height: 30
                font.pixelSize: 13
                text: "Routing…"
                onClicked: routing.open()
            }
        }

        Text {
            objectName: "captureRefused"
            visible: text !== ""
            width: rows.width
            wrapMode: Text.Wrap
            color: "#ff8a80"
            font.pixelSize: 13
            text: captureWindow.refused
        }

        Line {}

        // ---- How it is going, and the button
        Row {
            visible: Capture.state !== "inactive"
            spacing: 8

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 12
                height: 12
                radius: 6
                color: captureWindow.owner.captureColour
            }

            Text {
                objectName: "captureStatus"
                width: rows.width - 20
                wrapMode: Text.Wrap
                color: Capture.state === "error" ? "#ff9a8a" : "#c9ccd2"
                font.pixelSize: 13
                text: (Capture.busy ? Capture.clock + "   " : "") + Capture.statusText
                    + (Capture.busy && Capture.madeBy !== "" ? "\nMade by " + Capture.madeBy : "")
            }
        }

        Text {
            objectName: "captureProblem"
            visible: Capture.state === "inactive" && Capture.problem !== ""
            width: rows.width
            wrapMode: Text.Wrap
            color: "#ff8a80"
            font.pixelSize: 13
            text: Capture.problem
        }

        // The one button, as blue as ProPresenter's while it would start a capture
        Rectangle {
            id: startStop

            objectName: "captureStartStop"
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property string words: Capture.busy ? "Stop Capture" : captureWindow.toServer ? "Start Stream" : "Start Capture"
            width: 200
            height: 32
            radius: 6
            color: Capture.busy ? (startMouse.containsMouse ? "#5a5d65" : "#4a4d55") : startMouse.containsMouse ? "#4b93ff" : "#3478f6"

            Text {
                anchors.centerIn: parent
                color: "white"
                font.pixelSize: 14
                text: startStop.words
            }

            MouseArea {
                id: startMouse

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    captureWindow.refused = ""
                    if (Capture.busy)
                        captureWindow.owner.stopCapture("the Capture Settings window")
                    else
                        captureWindow.owner.startCapture("the Capture Settings window")
                }
            }
        }
    }

    // Where a file is saved, when it is none of the three folders (made when first asked
    // for: a dialog made with the window costs every opening of it)
    Loader {
        id: folderLoader

        active: false
        sourceComponent: FolderDialog {
            title: "Save captures to"
            onAccepted: captureWindow.change({ folderKind: "other", folderPath: String(selectedFolder).replace(/^file:\/\//, "") })
        }
    }

    // ProPresenter's Routing: which of the app's channels go to the capture's left and to
    // its right. As in the settings' Channel Routing, a cell is clicked to send a channel
    // there or not, and Mapping has Auto (the first channel to the left and the second to
    // the right) and Clear.
    Popup {
        id: routing

        modal: true
        focus: true
        padding: 16
        anchors.centerIn: Overlay.overlay
        width: 360
        height: Math.min(captureWindow.height - 24, matrix.height + 2 * padding)

        background: Rectangle {
            radius: 10
            color: "#232428"
            border.width: 1
            border.color: "#45484e"
        }

        contentItem: Flickable {
            clip: true
            contentHeight: matrix.height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: matrix

                objectName: "captureRouting"
                width: parent.width
                spacing: 6

                Row {
                    spacing: 8

                    Text {
                        width: 150
                        height: 28
                        verticalAlignment: Text.AlignVCenter
                        color: "#f0f0f0"
                        font.pixelSize: 14
                        font.bold: true
                        text: "Routing"
                    }

                    AppComboBox {
                        objectName: "captureMapping"
                        width: 110
                        height: 28
                        model: ["Auto", "Clear"]
                        currentIndex: -1
                        displayText: "Mapping"
                        onActivated: (index) => {
                            captureWindow.refused = index === 0 ? Capture.autoSound() : Capture.clearSound()
                            currentIndex = -1
                        }
                    }
                }

                Row {
                    spacing: 8

                    Item { width: 150; height: 20 }

                    Repeater {
                        model: ["Left", "Right"]

                        Text {
                            required property string modelData
                            width: 50
                            height: 20
                            horizontalAlignment: Text.AlignHCenter
                            color: "#c9ccd2"
                            font.pixelSize: 12
                            text: modelData
                        }
                    }
                }

                Repeater {
                    model: AudioMixer.channels

                    Row {
                        id: channelRow

                        required property var modelData
                        required property int index
                        spacing: 8

                        Text {
                            width: 150
                            height: 26
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            color: "#c9ccd2"
                            font.pixelSize: 13
                            text: channelRow.modelData.name
                        }

                        Repeater {
                            model: 2

                            Rectangle {
                                id: cell

                                required property int index
                                readonly property bool on: (Capture.soundRoutes[channelRow.index] ?? []).includes(index)
                                objectName: "captureRoute:" + channelRow.index + ":" + index
                                width: 50
                                height: 26
                                radius: 4
                                color: on ? "#ff8a1f" : cellMouse.containsMouse ? "#3a3c42" : "#2a2c31"
                                border.width: 1
                                border.color: "#45484e"

                                MouseArea {
                                    id: cellMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: captureWindow.refused = Capture.toggleSoundRoute(channelRow.index, cell.index)
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    wrapMode: Text.Wrap
                    color: "#9a9da3"
                    font.pixelSize: 12
                    text: Capture.soundRoutesOwn ? "The capture's own routing." : "Auto: the first channel to the left, the second to the right."
                }

                AppButton {
                    anchors.right: parent.right
                    width: 70
                    height: 28
                    font.pixelSize: 13
                    text: "Done"
                    onClicked: routing.close()
                }
            }
        }
    }
}
