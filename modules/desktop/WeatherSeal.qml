pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Clima "Sello": hermano del reloj Sol. La silueta es sol, luna, nube o copo
// según el tiempo, con la temperatura al medio y los tres días abajo.
Item {
    id: root

    // El WeatherFace que lo carga (sin tipar: se referencian entre sí).
    required property var view

    readonly property string kind: view.kind
    readonly property bool night: !view.current.day
    readonly property bool open: kind === "clear" || kind === "partly"
    readonly property bool cloud: !open && kind !== "snow"
    readonly property bool wet: kind === "rain" || kind === "storm"

    readonly property real size: 240
    readonly property color faceColor: Qt.alpha(Theme.surface, view.card ? 0.4 : 0.55)
    readonly property color edgeColor: Qt.alpha(Theme.primary, 0.55)

    implicitWidth: size
    implicitHeight: 318

    // ── Silueta ───────────────────────────────────────────────────────────
    SunShape {
        // El radio de SunShape es 0.4 del tamaño: se agranda para llenar.
        anchors.centerIn: dial
        width: root.size * 1.12
        height: width
        visible: root.kind === "snow" || (root.open && !root.night)
        rays: root.kind === "snow" ? 6 : 12
        wave: root.kind === "snow" ? 0.045 : 0.03
        fillColor: root.faceColor
        strokeColor: root.edgeColor
    }

    Rectangle {
        anchors.centerIn: dial
        visible: root.open && root.night
        width: 208
        height: width
        radius: width / 2
        color: root.faceColor
        border.width: 2.5
        border.color: root.edgeColor

        CrescentShape { anchors.fill: parent }
    }

    Repeater {
        model: root.open && root.night ? [[224, 34, 8], [234, 62, 5], [10, 30, 6]] : []

        Rectangle {
            required property var modelData
            x: modelData[0] - width / 2
            y: modelData[1] - width / 2
            width: modelData[2]
            height: width
            radius: width / 2
            color: Theme.primary
        }
    }

    CloudShape {
        id: bigCloud
        visible: root.cloud
        x: 8
        y: 32
        width: root.size
        height: implicitHeight
        fillColor: root.faceColor
        strokeColor: root.edgeColor
    }

    // Algo nublado: una nubecita apoyada en el borde.
    CloudShape {
        visible: root.kind === "partly"
        x: 168
        y: 4
        width: 72
        height: implicitHeight
        fillColor: Qt.alpha(Theme.surfaceHigh, 0.95)
        strokeColor: Qt.alpha(Theme.primary, 0.8)
    }

    // ── Lo que cae de la nube ─────────────────────────────────────────────
    Repeater {
        model: root.wet ? [58, 98, 142, 182] : []

        Rectangle {
            id: drop

            required property real modelData
            required property int index
            property real fall: 0.35 + index % 2 * 0.3

            x: modelData - width / 2
            y: bigCloud.y + bigCloud.height + 4 + fall * 20
            width: 5
            height: 14
            radius: 2.5
            color: Theme.primary
            opacity: root.view.animated ? Math.sin(Math.PI * fall) : 0.9

            SequentialAnimation {
                running: root.wet && root.view.animated
                PauseAnimation { duration: drop.index * 310 }
                NumberAnimation { target: drop; property: "fall"; from: 0; to: 1; duration: 1200; loops: Animation.Infinite }
            }
        }
    }

    MaterialIcon {
        visible: root.kind === "storm"
        x: 120 - width / 2
        y: bigCloud.y + bigCloud.height - 2
        text: "bolt"
        font.pixelSize: 36
        color: Theme.warning
        animateChange: false
    }

    Column {
        visible: root.kind === "fog"
        anchors.horizontalCenter: dial.horizontalCenter
        y: bigCloud.y + bigCloud.height + 10
        spacing: 7

        Repeater {
            model: [150, 100]

            Rectangle {
                required property real modelData
                anchors.horizontalCenter: parent?.horizontalCenter
                width: modelData
                height: 4
                radius: 2
                color: Qt.alpha(Theme.primary, 0.7)
            }
        }
    }

    // ── Datos ─────────────────────────────────────────────────────────────
    Item {
        id: dial
        width: root.size
        height: root.size

        Rectangle {
            id: line
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.cloud ? 128 : 119
            width: 116
            height: 2
            radius: 1
            color: Qt.alpha(Theme.text, 0.85)
        }

        StyledText {
            id: temperature
            anchors.horizontalCenter: parent.horizontalCenter
            // El signo de grado no cuenta para centrar el número.
            anchors.horizontalCenterOffset: root.cloud ? 0 : 6
            anchors.bottom: line.top
            anchors.bottomMargin: -2
            text: root.view.degrees(root.view.current.temp)
            font.pixelSize: root.cloud ? 52 : 58
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            animate: true
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: line.bottom
            anchors.topMargin: 5

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Weather.describe(root.view.current.code)
                font.pixelSize: 16
                font.weight: Font.DemiBold
                animate: true
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.view.daily.length > 0
                text: visible ? `${root.view.degrees(root.view.daily[0].max)} / ${root.view.degrees(root.view.daily[0].min)}` : ""
                font.features: { "tnum": 1 }
            }
        }
    }

    // ── Próximos días ─────────────────────────────────────────────────────
    Row {
        anchors.horizontalCenter: dial.horizontalCenter
        anchors.bottom: parent.bottom
        spacing: 28

        Repeater {
            model: root.view.daily.slice(1, 4)

            Column {
                id: day
                required property var modelData
                width: 50

                WeatherGlyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    kind: Weather.kind(day.modelData.code)
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.view.dayName(day.modelData.date)
                    font.pixelSize: Theme.font.small + 1
                    font.weight: Font.Bold
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.view.degrees(day.modelData.max)
                    font.pixelSize: Theme.font.small + 1
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
