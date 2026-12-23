import QtQuick
import "../../theme"
import "../../components"

// App en una grilla: ícono y nombre, con un punto si está abierta.
Item {
    id: root

    required property LauncherState launcher
    property var entry
    property int position: 0
    property int iconSize: 52
    // Ícono dentro de un círculo, que es lo que se marca al elegirla.
    property bool round: false
    readonly property bool current: launcher.index === position

    signal menuRequested(x: real, y: real)

    Rectangle {
        visible: !root.round
        anchors.fill: parent
        anchors.margins: 3
        radius: 18
        color: Qt.alpha(Theme.primary, root.current ? 0.15 : 0)
        border.width: 1
        border.color: Qt.alpha(Theme.primary, root.current ? 0.4 : 0)
    }

    Rectangle {
        visible: root.round
        anchors.centerIn: icon
        width: 56
        height: 56
        radius: 28
        scale: icon.scale
        color: root.current ? Qt.alpha(Theme.primary, 0.3) : Qt.alpha(Theme.text, 0.07)
        border.width: root.current ? 2 : 0
        border.color: Theme.primary
    }

    ItemIcon {
        id: icon
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.round ? 13 : (root.height - height - 24) / 2
        width: root.iconSize
        entry: root.entry
        scale: touch.pressed ? 0.88 : touch.containsMouse ? 1.08 : 1

        Behavior on scale { Anim { easing.bezierCurve: Theme.anim.expressiveFast } }

        Rectangle {
            visible: root.entry?.kind === "Abierta"
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: root.round ? -7 : 0
            width: 12
            height: 12
            radius: 6
            color: Theme.primary
            border.width: 2
            border.color: Theme.surface
        }
    }

    StyledText {
        anchors.top: icon.bottom
        anchors.topMargin: root.round ? 14 : 6
        x: 8
        width: parent.width - 16
        horizontalAlignment: Text.AlignHCenter
        text: root.entry?.name ?? ""
        font.pixelSize: Theme.font.small + 1
        elide: Text.ElideRight
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        // Al moverse, no al aparecer debajo del cursor: si no, abrir el
        // lanzador cambiaría lo que está elegido.
        onPositionChanged: if (!root.current) root.launcher.select(root.position)
        onClicked: event => {
            root.launcher.select(root.position);
            if (event.button === Qt.RightButton) root.menuRequested(event.x, event.y);
            else root.launcher.run(root.entry, 0);
        }
    }
}
