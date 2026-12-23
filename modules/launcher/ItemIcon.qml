import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Ícono de un elemento del lanzador: el de la app, o uno de Material sobre
// una ficha de color para lo que hace Elaren.
Item {
    id: root

    property var entry
    readonly property bool isApp: (entry?.glyph ?? "") === ""
    readonly property bool danger: entry?.actions[0]?.danger ?? false

    width: 32
    height: width

    Image {
        anchors.fill: parent
        visible: root.isApp
        source: root.isApp && root.entry ? Icons.source(root.entry.app) : ""
        sourceSize: Qt.size(Math.ceil(root.width * 2), Math.ceil(root.width * 2))
        smooth: true
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.isApp
        radius: width * 0.28
        color: Qt.alpha(root.danger ? Theme.error : Theme.primary, 0.18)

        MaterialIcon {
            anchors.centerIn: parent
            text: root.entry?.glyph ?? ""
            font.pixelSize: root.width * 0.56
            color: root.danger ? Theme.error : Theme.primary
            animateChange: false
        }
    }
}
