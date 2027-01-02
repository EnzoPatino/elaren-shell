pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Monitor "Siluetas": cada forma pasa de círculo a flor y a estallido según
// el esfuerzo. Giran un poco con cada muestra (más, con más carga) y quedan
// quietas entre medio: un monitor no debería gastar por moverse.
Item {
    id: root

    required property var view

    implicitWidth: 431
    implicitHeight: field.height + (extras.visible ? extras.height + 8 : 0)

    Item {
        id: field
        width: parent.width
        height: 256

        Repeater {
            model: [
                { label: "CPU", size: 194, x: 0, y: 14, turn: 1 },
                { label: "RAM", size: 158, x: 183, y: 96, turn: -1 },
                { label: "TEMP", size: 142, x: 289, y: 0, turn: 1 }
            ]

            Item {
                id: blob
                required property var modelData
                required property int index

                // Nivel (color) y esfuerzo (forma): 30° ya es reposo.
                readonly property real level: index === 0 ? SystemStats.cpu : index === 1 ? SystemStats.memory : root.view.tempLevel
                readonly property real load: index === 2 ? Math.max(0, Math.min(1, (root.view.temp - 30) / 65)) : level
                readonly property color fill: root.view.levelColor(level, [Theme.primary, Theme.secondary, Theme.success][index])
                property real angle: 0

                x: modelData.x
                y: modelData.y
                width: modelData.size
                height: width

                BurstShape {
                    id: burst
                    anchors.fill: parent
                    // De a pasos: los cambios mínimos no rehacen el contorno, y
                    // solo los saltos grandes se animan.
                    readonly property real target: Math.round(blob.load * 50) / 50
                    property bool animate: false
                    onTargetChanged: {
                        animate = Math.abs(target - load) >= 0.05;
                        load = target;
                    }
                    Component.onCompleted: load = target
                    color: blob.fill
                    rotation: blob.angle

                    Behavior on load { enabled: burst.animate; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
                    Behavior on color { CAnim { duration: Theme.anim.slow } }
                    Behavior on rotation { Anim { duration: Theme.anim.extraSlow; easing.bezierCurve: Theme.anim.emphasizedDecel } }
                }

                Connections {
                    target: SystemStats
                    function onCpuHistoryChanged(): void {
                        if (blob.load > 0.15) blob.angle += blob.modelData.turn * blob.load * 24;
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: -4

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: blob.index === 2 ? root.view.tempText : root.view.percent(blob.level)
                        color: Theme.surface
                        font.pixelSize: blob.modelData.size * 0.27
                        font.weight: Font.ExtraBold
                        font.features: { "tnum": 1 }
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: blob.modelData.label
                        color: Theme.surface
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }

    MonitorExtras {
        id: extras
        plate: true
        anchors.horizontalCenter: parent.horizontalCenter
        y: field.height + 8
    }
}
