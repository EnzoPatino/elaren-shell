import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../theme"
import "../../components"

// Foto de usuario (~/.face.icon o ~/.face) o, si no hay, un icono.
ClippingRectangle {
    width: 44
    height: 44
    radius: 22
    color: Qt.alpha(Theme.primary, 0.18)

    MaterialIcon {
        anchors.centerIn: parent
        visible: face.status !== Image.Ready
        text: "person"
        font.pixelSize: 24
        color: Theme.primary
        animateChange: false
    }

    Image {
        id: face
        anchors.fill: parent
        source: `file://${Quickshell.env("HOME")}/.face.icon`
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(88, 88)
        asynchronous: true
        visible: status === Image.Ready
        onStatusChanged: if (status === Image.Error && !source.toString().endsWith("/.face")) source = `file://${Quickshell.env("HOME")}/.face`
    }
}
