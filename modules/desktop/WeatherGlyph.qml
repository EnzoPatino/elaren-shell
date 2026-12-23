pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Tiempo de un día en chiquito, con las mismas siluetas del Sello.
Item {
    id: root

    property string kind: "clear"

    readonly property bool sunny: kind === "clear" || kind === "partly"
    readonly property bool cloudy: !sunny && kind !== "snow"
    readonly property color fill: Qt.alpha(Theme.primary, 0.22)

    implicitWidth: 42
    implicitHeight: 42

    SunShape {
        anchors.fill: parent
        visible: !root.cloudy
        rays: root.kind === "snow" ? 6 : 10
        wave: root.kind === "snow" ? 0.075 : 0.04
        fillColor: root.fill
        strokeColor: Theme.primary
    }

    CloudShape {
        id: cloud
        visible: root.cloudy || root.kind === "partly"
        width: root.width * (root.cloudy ? 0.86 : 0.5)
        height: implicitHeight
        x: root.cloudy ? (root.width - width) / 2 : root.width * 0.52
        y: root.cloudy ? root.height * 0.12 : root.height * 0.56
        // La nubecita tapa el sol; la grande es translúcida como el resto.
        fillColor: root.cloudy ? root.fill : Theme.surfaceHigh
        strokeColor: Theme.primary
    }

    Row {
        visible: root.kind === "rain" || root.kind === "fog"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: cloud.bottom
        anchors.topMargin: 3
        spacing: 5

        Repeater {
            model: root.kind === "fog" ? 2 : 3

            Rectangle {
                width: root.kind === "fog" ? 11 : 2
                height: root.kind === "fog" ? 2 : 6
                radius: 1
                color: Theme.primary
            }
        }
    }

    MaterialIcon {
        visible: root.kind === "storm"
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.54
        text: "bolt"
        font.pixelSize: 17
        color: Theme.primary
        animateChange: false
    }
}
