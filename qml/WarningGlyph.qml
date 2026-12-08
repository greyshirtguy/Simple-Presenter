import QtQuick
import QtQuick.Shapes

// A yellow warning sign: what ProPresenter shows where something is not as it should be
// (its help, "Warning Signs in ProPresenter": a yellow exclamation mark), such as a
// presentation whose size is none of the screens' (see slidesize.h). This app's own
// drawing, ProPresenter's pack having no picture of it (see icons/README.md): a yellow
// triangle with a dark mark in it, sixteen across, and any other size by `scale`. How
// ProPresenter's own looks is A GUESS, from its help's words.
Item {
    id: glyph

    implicitWidth: 16
    implicitHeight: 16

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // The triangle, its corners rounded
        ShapePath {
            fillColor: "#f2c230"
            strokeColor: "#f2c230"
            strokeWidth: 2
            joinStyle: ShapePath.RoundJoin

            startX: 8
            startY: 1.5
            PathLine { x: 15; y: 14.5 }
            PathLine { x: 1; y: 14.5 }
            PathLine { x: 8; y: 1.5 }
        }

        // The mark: a stroke and a dot under it
        ShapePath {
            fillColor: "#1d1e22"
            strokeColor: "transparent"

            startX: 7.1
            startY: 5.6
            PathLine { x: 8.9; y: 5.6 }
            PathLine { x: 8.6; y: 10.2 }
            PathLine { x: 7.4; y: 10.2 }
            PathLine { x: 7.1; y: 5.6 }
            PathMove { x: 7.1; y: 11.4 }
            PathLine { x: 8.9; y: 11.4 }
            PathLine { x: 8.9; y: 13.1 }
            PathLine { x: 7.1; y: 13.1 }
            PathLine { x: 7.1; y: 11.4 }
        }
    }
}
