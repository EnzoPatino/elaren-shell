pragma ComponentBehavior: Bound
import QtQuick
import "../theme"

// Reloj "Sol": una esfera con borde ondulado, agujas cortas y la hora grande
// en el medio (horas arriba, minutos abajo). Con música, los rayos laten con
// el espectro y el sol gira despacio.
//
// Como AnalogClock, no lleva reloj propio: recibe `now`. Tampoco calcula el
// audio: recibe `values` (0..1, ya suavizados) y `time` en segundos, que
// pasan a la silueta (SunShape).
Item {
    id: root

    property date now: new Date()
    property var values: []
    property real time: 0
    property color faceColor: Qt.alpha(Theme.surface, 0.55)
    property color accent: Theme.primary
    property int rays: 12

    readonly property real size: Math.min(width, height)

    SunShape {
        anchors.fill: parent
        values: root.values
        time: root.time
        rays: root.rays
        fillColor: root.faceColor
        strokeColor: Qt.alpha(root.accent, 0.55)
    }

    // Agujas cortas detrás de los números, como en el boceto.
    component Hand: Item {
        property real angle: 0
        property real length: 40
        property real thickness: 4

        anchors.centerIn: parent
        width: root.size
        height: root.size
        rotation: angle

        Behavior on rotation { RotationAnimation { direction: RotationAnimation.Clockwise; duration: Theme.anim.slow; easing.type: Easing.OutBack } }

        Rectangle {
            x: parent.width / 2 - width / 2
            y: parent.height / 2 - parent.length
            width: parent.thickness
            height: parent.length + parent.thickness / 2
            radius: width / 2
            color: Qt.alpha(root.accent, 0.7)
        }
    }

    Hand {
        thickness: root.size * 0.028
        length: root.size * 0.2
        angle: (root.now.getHours() % 12) * 30 + root.now.getMinutes() * 0.5
    }
    Hand {
        thickness: root.size * 0.02
        length: root.size * 0.3
        angle: root.now.getMinutes() * 6
    }

    // Línea que separa horas y minutos
    Rectangle {
        anchors.centerIn: parent
        width: root.size * 0.5
        height: Math.max(1.5, root.size / 110)
        radius: height / 2
        color: Qt.alpha(Theme.text, 0.85)
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.size * 0.05
        height: width
        radius: width / 2
        color: root.accent
        border.width: Math.max(1, root.size / 105)
        border.color: Theme.surface
    }

    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.verticalCenter
        anchors.bottomMargin: root.size * 0.01
        text: Qt.formatTime(root.now, "HH")
        color: Theme.text
        font.pixelSize: root.size * 0.24
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
    }

    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.verticalCenter
        anchors.topMargin: root.size * 0.01
        text: Qt.formatTime(root.now, "mm")
        color: Theme.text
        font.pixelSize: root.size * 0.24
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
    }
}
