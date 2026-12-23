pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../../theme"
import "../../components"
import "../../services"

// Monitor "Pulso": la curva reciente de CPU, con la memoria en una línea más
// fina. Se redibuja solo con cada muestra.
ClippingRectangle {
    id: root

    required property var view

    readonly property color ink: view.levelColor(SystemStats.cpu)
    readonly property real chartTop: 100
    readonly property real chartFloor: height - (extras.visible ? 60 : 34)
    readonly property real chartRight: width - 26
    readonly property int minutes: Math.max(1, Math.round(SystemStats.historyLength * SystemStats.historyInterval / 60000))

    implicitWidth: 420
    implicitHeight: extras.visible ? 276 : 250
    radius: 30
    color: Qt.alpha(Theme.surface, 0.94)

    function py(value: real): real { return chartFloor - (chartFloor - chartTop) * Math.max(0, Math.min(1, value)); }

    // Curva suave por los puntos, pegada a la derecha ("ahora").
    function curve(history: var): string {
        const n = history.length;
        if (n < 2) return "";
        const step = chartRight / (SystemStats.historyLength - 1);
        const px = i => chartRight - (n - 1 - i) * step;
        let d = `M ${px(0)} ${py(history[0])}`;
        for (let i = 1; i < n; i++) {
            const middle = (px(i - 1) + px(i)) / 2;
            d += ` C ${middle} ${py(history[i - 1])} ${middle} ${py(history[i])} ${px(i)} ${py(history[i])}`;
        }
        return d;
    }

    readonly property string cpuLine: curve(SystemStats.cpuHistory)
    readonly property string memoryLine: curve(SystemStats.memoryHistory)
    readonly property real startX: chartRight * (1 - (SystemStats.cpuHistory.length - 1) / (SystemStats.historyLength - 1))

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.alpha(root.ink, 0.26)
            PathSvg { path: root.cpuLine ? `${root.cpuLine} H ${root.width} V ${root.height} H ${root.startX} Z` : "" }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(Theme.secondary, 0.8)
            strokeWidth: 2
            capStyle: ShapePath.RoundCap
            PathSvg { path: root.memoryLine }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.ink
            strokeWidth: 4
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.cpuLine }
        }
    }

    Rectangle {
        x: root.chartRight - width / 2
        y: root.py(SystemStats.cpu) - height / 2
        width: 16
        height: 16
        radius: 8
        color: root.ink
        border.width: 3
        border.color: Theme.surface
    }

    StyledText {
        x: 26
        y: 10
        text: root.view.percent(SystemStats.cpu)
        font.pixelSize: 46
        font.weight: Font.ExtraBold
        font.features: { "tnum": 1 }
    }
    StyledText {
        x: 27
        y: 66
        text: "CPU"
        color: root.ink
        font.weight: Font.Bold
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 26
        y: 22
        spacing: 22

        Repeater {
            model: ["RAM", "TEMP"]
            Column {
                id: side
                required property string modelData
                readonly property bool memory: modelData === "RAM"
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: side.memory ? root.view.percent(SystemStats.memory) : root.view.tempText
                    font.pixelSize: 20
                    font.weight: Font.Bold
                    font.features: { "tnum": 1 }
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: side.modelData
                    color: side.memory ? Theme.secondary : root.view.levelColor(root.view.tempLevel, Theme.textMuted)
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }
        }
    }

    StyledText {
        x: 26
        y: root.chartFloor + 8
        text: `hace ${root.minutes} min`
        font.pixelSize: Theme.font.small + 1
    }
    MonitorExtras {
        id: extras
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.chartFloor + 31
    }
    StyledText {
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: root.chartFloor + 8
        text: "ahora"
        font.pixelSize: Theme.font.small + 1
    }
}
