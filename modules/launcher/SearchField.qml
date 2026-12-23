import QtQuick
import "../../theme"
import "../../components"

// Buscador del lanzador: lupa y texto. Las teclas las resuelve LauncherState.
Item {
    id: root

    required property LauncherState launcher
    property int size: 18

    implicitHeight: size * 1.6

    function grab(): void { input.forceActiveFocus(); }

    MaterialIcon {
        id: lens
        anchors.verticalCenter: parent.verticalCenter
        text: "search"
        font.pixelSize: root.size * 1.3
        color: Theme.primary
        animateChange: false
    }

    TextInput {
        id: input

        anchors.left: lens.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.text
        selectionColor: Qt.alpha(Theme.primary, 0.4)
        selectedTextColor: Theme.text
        font.family: Theme.font.family
        font.pixelSize: root.size
        clip: true

        onTextChanged: root.launcher.query = text
        Connections {
            target: root.launcher
            function onQueryChanged(): void { if (input.text !== root.launcher.query) input.text = root.launcher.query; }
        }
        Keys.onPressed: event => event.accepted = root.launcher.handleKey(event)

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            visible: input.text === ""
            text: "¿Qué querés hacer?"
            elide: Text.ElideRight
            color: Theme.textMuted
            font.pixelSize: root.size
        }
    }
}
