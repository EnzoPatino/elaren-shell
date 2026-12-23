pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Buscador y engranaje de los estilos que salen de la barra (Gota y Píldoras).
Item {
    id: root

    required property LauncherState launcher

    height: 46

    function grab(): void { search.grab(); }

    Rectangle {
        width: parent.width - gear.width - 8
        height: parent.height
        radius: height / 2
        color: Qt.alpha(Theme.surfaceHigh, 0.7)

        SearchField {
            id: search
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
            launcher: root.launcher
            size: 15
        }
    }
    SettingsButton {
        id: gear
        anchors.right: parent.right
        width: parent.height
        height: width
        radius: width / 2
    }
}
