import QtQuick
import "../../theme"
import "../../config"
import "../../components"
import "../../services"
import "../bar"

// Vista previa de los avisos de la isla para el selector de estilos, con un
// volumen de ejemplo que sube y baja.
Item {
    id: root

    property string styleId
    property real level: 0.35
    readonly property bool vertical: Theme.bar.vertical
    readonly property var notice: ({ kind: "volume", icon: level < 0.67 ? "volume_down" : "volume_up", title: "", detail: "", value: level, on: null, mood: "volume" })

    SequentialAnimation on level {
        running: root.visible && Theme.anim.scale > 0
        loops: Animation.Infinite
        NumberAnimation { to: 0.95; duration: 1800; easing.type: Easing.InOutSine }
        PauseAnimation { duration: 500 }
        NumberAnimation { to: 0.2; duration: 1800; easing.type: Easing.InOutSine }
        PauseAnimation { duration: 500 }
    }

    // Pedazo de barra, girado como la de verdad.
    Rectangle {
        anchors.centerIn: parent
        visible: root.styleId === "stretch"
        width: parts.width + 14
        height: 38
        radius: Theme.radius.large
        rotation: root.vertical ? 90 : 0
        scale: Math.min(1, root.width / width)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.glassBorder

        Row {
            id: parts
            anchors.centerIn: parent

            Avatar {
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                rotation: root.vertical ? -90 : 0
            }
            NoticeStrip {
                anchors.verticalCenter: parent.verticalCenter
                notice: root.notice
            }
        }
    }

    NoticeBubble {
        anchors.centerIn: parent
        visible: root.styleId === "avatar"
        notice: root.notice
        scale: Math.min(1, root.width / Math.max(1, implicitWidth), root.height / Math.max(1, implicitHeight))
    }
}
