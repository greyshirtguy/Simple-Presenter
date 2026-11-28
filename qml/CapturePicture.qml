import QtQuick

// What a CaptureScreen draws (src/capturescreen.h): the screen's scene, which is what is
// put inside this, turned into the bytes a video encoder takes.
//
// The scene is drawn at the capture's size into a picture of its own, and not shown; what
// is shown, and so what the CaptureScreen reads back, is that picture put through
// shaders/capture.frag, which makes of it a picture a quarter as wide and half as tall
// again holding the encoder's picture four bytes to a pixel. This is that picture's size
// (the CaptureScreen makes it so); the scene inside is the capture's.
//
//     CaptureScreen { id: screen; … CapturePicture { pictureWidth: screen.width; pictureHeight: screen.height; OutputScene { anchors.fill: parent; … } } }
Item {
    id: picture

    // The size of the capture's picture, in pixels
    required property int pictureWidth
    required property int pictureHeight
    default property alias scene: holder.data

    Item {
        id: holder
        width: picture.pictureWidth
        height: picture.pictureHeight
    }

    // The scene as a picture, at exactly its own size, drawn again only when it changes
    ShaderEffectSource {
        id: seen
        width: picture.pictureWidth
        height: picture.pictureHeight
        sourceItem: holder
        hideSource: true
        live: true
        smooth: false
        textureSize: Qt.size(picture.pictureWidth, picture.pictureHeight)
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent
        // (Each pixel's four bytes are four of the encoder's: none of them is how much
        // of the others shows)
        blending: false
        property var source: seen
        property size size: Qt.size(picture.pictureWidth, picture.pictureHeight)
        fragmentShader: "qrc:/shaders/capture.frag.qsb"
    }
}
