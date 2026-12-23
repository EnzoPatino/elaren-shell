import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Renglón de resultado. `expanded`: el elegido se agranda y muestra sus
// acciones (Barra, Gota y Píldoras).
Item {
    id: root

    required property LauncherState launcher
    property var entry
    property int position: 0
    property bool expanded: false
    // Ancho justo: acciones debajo y sin el tipo.
    property bool narrow: false
    readonly property bool current: launcher.index === position
    readonly property bool large: expanded && current

    signal menuRequested(x: real, y: real)

    implicitHeight: large ? body.y * 2 + body.height : narrow ? 42 : 46

    Rectangle {
        anchors.fill: parent
        radius: root.narrow ? Math.min(height / 2, 26) : 16
        color: Qt.alpha(Theme.primary, root.current ? 0.15 : touch.containsMouse ? 0.06 : 0)
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                root.menuRequested(event.x, event.y);
                return;
            }
            // Lo que pide confirmación se elige primero, para que se vea.
            if (root.entry.actions[0]?.confirm && !root.current) root.launcher.select(root.position);
            root.launcher.run(root.entry, 0);
        }
    }

    ItemIcon {
        id: icon
        x: 12
        y: root.large ? body.y + (root.narrow ? 0 : (body.height - height) / 2) : (root.height - height) / 2
        width: root.large ? 48 : root.narrow ? 26 : 30
        entry: root.entry
    }

    Column {
        id: body
        anchors.left: icon.right
        anchors.leftMargin: 14
        anchors.right: kind.visible ? kind.left : parent.right
        anchors.rightMargin: 12
        y: root.large ? 14 : (root.height - height) / 2
        spacing: 3

        StyledText {
            width: parent.width
            text: root.entry?.name ?? ""
            elide: Text.ElideRight
            font.pixelSize: root.large ? 20 : Theme.font.normal + 1
            font.weight: root.large ? Font.Bold : Font.DemiBold
        }
        StyledText {
            width: parent.width
            visible: root.large && text !== ""
            text: LauncherSearch.detailOf(root.entry)
            elide: Text.ElideRight
            maximumLineCount: 1
            color: Theme.textMuted
        }
        LevelBar {
            width: parent.width
            visible: root.large && (root.entry?.level ?? -1) >= 0
            entry: root.entry
        }
        Item { width: 1; height: 4; visible: root.large }
        Loader {
            width: parent.width
            active: root.large
            visible: active
            sourceComponent: ActionButtons {
                launcher: root.launcher
                entry: root.entry
                limit: root.narrow ? 2 : 4
            }
        }
    }

    StyledText {
        id: kind
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.large && !root.narrow
        text: root.entry?.kind ?? ""
        color: Theme.textMuted
        font.pixelSize: Theme.font.small + 1
    }
}
