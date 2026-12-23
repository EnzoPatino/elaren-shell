import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Ventana abierta: ícono, app y título.
Rectangle {
    id: root

    required property LauncherState launcher
    property var entry
    property int position: 0
    // Píldora, con el ícono en un círculo.
    property bool round: false
    readonly property bool current: launcher.index === position

    signal menuRequested(x: real, y: real)

    implicitHeight: 52
    radius: round ? height / 2 : 14
    color: current ? Qt.alpha(Theme.primary, 0.15) : Qt.alpha(Theme.text, 0.06)
    border.width: 1
    border.color: Qt.alpha(Theme.primary, current ? 0.4 : 0)

    Rectangle {
        visible: root.round
        anchors.centerIn: icon
        width: 38
        height: 38
        radius: 19
        color: Qt.alpha(Theme.text, 0.09)
    }
    ItemIcon {
        id: icon
        x: root.round ? 13 : 12
        anchors.verticalCenter: parent.verticalCenter
        width: root.round ? 24 : 30
        entry: root.entry
    }

    Column {
        anchors.left: icon.right
        anchors.leftMargin: root.round ? 17 : 10
        anchors.right: parent.right
        anchors.rightMargin: root.round ? 20 : 12
        anchors.verticalCenter: parent.verticalCenter

        StyledText {
            width: parent.width
            text: root.entry?.name ?? ""
            elide: Text.ElideRight
            font.weight: Font.DemiBold
        }
        StyledText {
            width: parent.width
            text: LauncherSearch.detailOf(root.entry)
            elide: Text.ElideRight
            maximumLineCount: 1
            color: Theme.textMuted
            font.pixelSize: Theme.font.small + 1
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: if (!root.current) root.launcher.select(root.position)
        onClicked: event => {
            root.launcher.select(root.position);
            if (event.button === Qt.RightButton) root.menuRequested(event.x, event.y);
            else root.launcher.run(root.entry, 0);
        }
    }
}
