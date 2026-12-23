pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Apps más usadas, con los íconos en círculos.
Column {
    id: root

    required property LauncherState launcher
    signal menuRequested(entry: var, source: Item, x: real, y: real)

    visible: launcher.home
    spacing: 6

    GroupLabel {
        x: 14
        text: "Las que más usás"
    }
    Grid {
        columns: 4

        Repeater {
            model: root.launcher.home ? root.launcher.apps : []
            AppTile {
                id: tile
                required property var modelData
                required property int index
                launcher: root.launcher
                entry: modelData
                position: root.launcher.windows.length + index
                round: true
                iconSize: 34
                width: root.width / 4
                height: 86
                onMenuRequested: (x, y) => root.menuRequested(modelData, tile, x, y)
            }
        }
    }
}
