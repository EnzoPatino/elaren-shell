pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Lista de las pestañas de la isla: el interruptor las agrega o las quita y
// la manija de la izquierda las arrastra a otro lugar.
Column {
    id: root

    width: parent?.width ?? 0

    DragOrder {
        id: order
        onMoved: (from, to) => IslandTabs.move(IslandTabs.ordered[from].id, IslandTabs.ordered[to].id)
    }

    Repeater {
        id: rows
        model: IslandTabs.ordered

        Item {
            id: entry

            required property var modelData
            required property int index
            readonly property bool held: order.from === index

            width: root.width
            height: row.implicitHeight
            z: held ? 1 : 0

            transform: Translate {
                y: order.shift(entry.index)
                // Los demás se corren con animación; el que llevás sigue al
                // ratón. Al soltar se rearma la lista: ahí no se anima.
                Behavior on y { enabled: order.dragging && !entry.held; Anim { duration: Theme.anim.fast } }
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius.normal
                color: Theme.surfaceHigh
                border.width: 1
                border.color: Qt.alpha(Theme.primary, 0.55)
                visible: entry.held
            }

            MaterialIcon {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "drag_indicator"
                font.pixelSize: 20
                color: handle.containsMouse || entry.held ? Theme.primary : Theme.textMuted
                animateChange: false
            }

            SwitchRow {
                id: row
                x: 28
                width: parent.width - x
                icon: entry.modelData.icon
                title: entry.modelData.label
                description: entry.modelData.description
                checked: Config[entry.modelData.key]
                onToggled: value => Config[entry.modelData.key] = value
            }

            MouseArea {
                id: handle

                property real grabY: 0

                width: 34
                height: parent.height
                hoverEnabled: true
                // Si no, la página se desplaza en vez de mover la fila.
                preventStealing: true
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                onPressed: event => {
                    grabY = mapToItem(root, event.x, event.y).y;
                    const slots = [];
                    for (let i = 0; i < rows.count; i++) slots.push({ start: rows.itemAt(i).y, size: rows.itemAt(i).height });
                    order.begin(entry.index, slots);
                }
                onPositionChanged: event => {
                    if (!entry.held) return;
                    const wanted = mapToItem(root, event.x, event.y).y - grabY;
                    order.offset = Math.max(-entry.y, Math.min(root.height - entry.height - entry.y, wanted));
                }
                onReleased: order.end()
                onCanceled: order.cancel()
            }
        }
    }
}
