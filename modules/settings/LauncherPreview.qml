import QtQuick
import "../../theme"
import "../../components"
import "../launcher"

// Vista previa de un estilo del lanzador para el selector.
Item {
    id: root

    property string styleId

    // Es una muestra: que un clic no abra nada.
    enabled: false

    readonly property alias state: launcher
    LauncherState { id: launcher }

    Item {
        anchors.centerIn: parent
        width: loader.item?.implicitWidth ?? 1
        height: loader.item?.implicitHeight ?? 1
        scale: Math.min(1, root.width / width, root.height / height)

        Rectangle {
            anchors.fill: parent
            visible: root.styleId === "drawer"
            radius: 48
            color: Theme.surface
            border.width: 1
            border.color: Theme.glassBorder
        }
        Loader {
            id: loader
            anchors.fill: parent
            sourceComponent: root.styleId === "drawer" ? drawer : root.styleId === "pills" ? pills : root.styleId === "bar" ? spotlight : root.styleId === "panel" ? panel : null
        }
    }

    Component { id: panel; PanelView { launcher: root.state } }
    Component { id: spotlight; SpotlightView { launcher: root.state } }
    Component { id: pills; PillsView { launcher: root.state } }
    Component { id: drawer; DrawerView { launcher: root.state } }
}
