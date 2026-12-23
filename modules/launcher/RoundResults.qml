pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Resultados de la búsqueda: el elegido se agranda.
Column {
    id: root

    required property LauncherState launcher
    signal menuRequested(entry: var, source: Item, x: real, y: real)

    visible: launcher.searching
    spacing: 2

    Repeater {
        model: root.launcher.results
        ResultRow {
            id: resultRow
            required property var modelData
            required property int index
            launcher: root.launcher
            entry: modelData
            position: index
            expanded: true
            narrow: true
            width: root.width
            onMenuRequested: (x, y) => root.menuRequested(modelData, resultRow, x, y)
        }
    }
    NoResults { launcher: root.launcher; width: root.width; wrapMode: Text.Wrap; padding: 14 }
}
