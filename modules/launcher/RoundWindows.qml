pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Ventanas abiertas, en píldoras.
Column {
    id: root

    required property LauncherState launcher
    signal menuRequested(entry: var, source: Item, x: real, y: real)

    visible: launcher.home && launcher.windows.length > 0
    spacing: 6

    GroupLabel {
        x: 14
        text: "Ventanas abiertas"
    }
    Repeater {
        model: root.launcher.windows
        WindowChip {
            id: chip
            required property var modelData
            required property int index
            launcher: root.launcher
            entry: modelData
            position: index
            round: true
            width: root.width
            height: 50
            onMenuRequested: (x, y) => root.menuRequested(modelData, chip, x, y)
        }
    }
}
