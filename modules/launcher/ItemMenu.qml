pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Menú de clic derecho: las acciones de un elemento. Cubre la vista para que
// un clic afuera lo cierre.
Item {
    id: root

    required property LauncherState launcher
    property var entry: null

    anchors.fill: parent
    visible: entry !== null
    z: 20

    function popup(target: var, source: Item, x: real, y: real): void {
        const p = source.mapToItem(root, x, y);
        box.x = Math.max(8, Math.min(width - box.width - 8, p.x));
        box.y = Math.max(8, Math.min(height - target.actions.length * 36 - 20, p.y));
        entry = target;
    }

    Connections {
        target: root.launcher
        function onItemsChanged(): void { root.entry = null; }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.entry = null
    }

    Rectangle {
        id: box
        width: 200
        height: column.height + 12
        radius: 16
        color: Theme.surfaceHigh
        border.width: 1
        border.color: Theme.glassBorder

        Column {
            id: column
            x: 6
            y: 6
            width: parent.width - 12

            Repeater {
                model: root.entry?.actions ?? []

                Rectangle {
                    id: line
                    required property var modelData
                    required property int index
                    width: column.width
                    height: 36
                    radius: 11
                    color: "transparent"

                    StyledText {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.launcher.armed === root.launcher.armKey(root.entry, line.index) ? "¿Seguro? Otra vez" : line.modelData.label
                        color: line.modelData.danger ? Theme.error : Theme.text
                    }
                    StateLayer {
                        onClicked: root.launcher.run(root.entry, line.index)
                    }
                }
            }
        }
    }
}
