pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Monitor "Núcleos": una columna por núcleo, y la memoria acostada abajo.
Rectangle {
    id: root

    required property var view

    // Con muchos núcleos se agrupan (se ve el más cargado de cada grupo) para
    // que las columnas no queden como hilos.
    readonly property int total: SystemStats.cores.length
    readonly property int groupSize: Math.max(1, Math.ceil(total / 16))
    readonly property int columns: Math.ceil(total / groupSize)
    readonly property real columnWidth: columns > 8 ? 9 : 20

    function load(column: int): real {
        return Math.max(0, ...SystemStats.cores.slice(column * groupSize, (column + 1) * groupSize));
    }

    implicitWidth: 456
    implicitHeight: extras.visible ? 252 : 220
    radius: 32
    color: Qt.alpha(Theme.surface, 0.94)

    StyledText {
        x: 30
        y: 22
        text: root.view.percent(SystemStats.cpu)
        font.pixelSize: 48
        font.weight: Font.ExtraBold
        font.features: { "tnum": 1 }
    }
    StyledText {
        x: 31
        y: 82
        text: root.total > 0 ? `CPU · ${root.total} núcleos` : "CPU"
        color: Theme.textMuted
        font.weight: Font.Bold
    }
    Row {
        x: 30
        y: 114
        spacing: 8
        StyledText {
            id: degrees
            text: root.view.tempText
            color: root.view.levelColor(root.view.tempLevel, Theme.text)
            font.pixelSize: 22
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
        }
        StyledText {
            anchors.baseline: degrees.baseline
            text: "TEMP"
            color: Theme.textMuted
            font.pixelSize: 12
            font.weight: Font.Bold
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 30
        y: 28
        spacing: root.columns > 8 ? 5 : 8

        Repeater {
            model: root.columns

            Rectangle {
                id: core
                required property int index
                readonly property real value: root.load(index)
                // En pasos de 1 %, y solo los saltos grandes se animan: cada
                // cuadro animado redibuja toda la capa de widgets.
                readonly property real target: Math.round(value * 100) / 100
                property real shown: 0
                property bool animate: false
                onTargetChanged: {
                    animate = Math.abs(target - shown) >= 0.05;
                    shown = target;
                }
                Component.onCompleted: shown = target
                width: root.columnWidth
                height: 128
                radius: width / 2
                color: Qt.alpha(Theme.text, 0.13)

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(width, parent.height * core.shown)
                    radius: width / 2
                    color: root.view.levelColor(core.value)

                    Behavior on height { enabled: core.animate; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.emphasizedDecel } }
                    Behavior on color { CAnim { duration: Theme.anim.slow } }
                }
            }
        }
    }

    StyledText {
        x: 31
        anchors.verticalCenter: bar.verticalCenter
        text: "RAM"
        color: Theme.textMuted
        font.pixelSize: 12
        font.weight: Font.Bold
    }
    Rectangle {
        id: bar
        x: 70
        y: 178
        width: root.width - 160
        height: 16
        radius: 8
        color: Qt.alpha(Theme.text, 0.13)

        Rectangle {
            id: ram
            readonly property real target: Math.round(SystemStats.memory * 100) / 100
            property real shown: 0
            property bool animate: false
            onTargetChanged: {
                animate = Math.abs(target - shown) >= 0.05;
                shown = target;
            }
            Component.onCompleted: shown = target
            width: Math.max(height, parent.width * shown)
            height: parent.height
            radius: 8
            color: root.view.levelColor(SystemStats.memory, Theme.secondary)

            Behavior on width { enabled: ram.animate; Anim { duration: Theme.anim.slow } }
        }
    }
    StyledText {
        anchors.right: parent.right
        anchors.rightMargin: 30
        anchors.verticalCenter: bar.verticalCenter
        text: root.view.percent(SystemStats.memory)
        font.pixelSize: 17
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
    }

    MonitorExtras {
        id: extras
        anchors.horizontalCenter: parent.horizontalCenter
        y: 212
    }
}
