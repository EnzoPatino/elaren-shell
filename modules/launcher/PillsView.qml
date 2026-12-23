pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Lanzador "Píldoras": piezas de vidrio sueltas que salen de la barra una
// atrás de la otra: buscador, ventanas y apps; al buscar, los resultados.
Item {
    id: root

    required property LauncherState launcher
    // 0 = cerrado, 1 = abierto (puede pasarse un poco, por el rebote)
    property real progress: 1
    // Hacia dónde está la barra: de ahí salen las piezas.
    property point from: Qt.point(-1, 0)
    // Con la barra abajo el buscador va último, pegado a ella, y no se mueve
    // cuando cambia la cantidad de resultados.
    property bool searchLast: false

    readonly property int gap: 10
    readonly property int pad: 10
    // Para el desenfoque de la ventana.
    readonly property list<Item> cards: [searchCard, windowsCard, mainCard]

    implicitWidth: 380
    implicitHeight: searchCard.height + gap + mainCard.height + (windowsCard.visible ? windowsCard.height + gap : 0)

    function grab(): void { search.grab(); }

    Binding { target: root.launcher; property: "hasSections"; value: false }
    Binding { target: root.launcher; property: "maxWindows"; value: 3 }
    Binding { target: root.launcher; property: "windowColumns"; value: 1 }
    Binding { target: root.launcher; property: "appColumns"; value: 4 }
    Binding { target: root.launcher; property: "maxApps"; value: 12 }

    component Card: Rectangle {
        // Lugar en la salida: 0 sale primero.
        property int order: 0
        readonly property real shown: Math.max(0, (root.progress - order * 0.15) / (1 - order * 0.15))

        width: root.width
        radius: 36
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder
        opacity: Math.min(1, shown * shown)
        transform: Translate {
            x: root.from.x * 48 * (1 - shown)
            y: root.from.y * 48 * (1 - shown)
        }
    }

    Card {
        id: searchCard
        y: root.searchLast ? root.height - height : 0
        height: search.height + 2 * root.pad
        radius: height / 2

        RoundSearch {
            id: search
            x: root.pad
            y: root.pad
            width: parent.width - 2 * root.pad
            launcher: root.launcher
        }
    }

    Card {
        id: windowsCard
        order: 1
        y: root.searchLast ? 0 : searchCard.height + root.gap
        height: windows.height + 2 * root.pad + 4
        visible: root.launcher.home && root.launcher.windows.length > 0

        RoundWindows {
            id: windows
            x: root.pad
            y: root.pad + 4
            width: parent.width - 2 * root.pad
            launcher: root.launcher
            onMenuRequested: (entry, source, x, y) => menu.popup(entry, source, x, y)
        }
    }

    // Apps o resultados
    Card {
        id: mainCard
        order: 2
        y: (root.searchLast ? 0 : searchCard.height + root.gap) + (windowsCard.visible ? windowsCard.height + root.gap : 0)
        height: (root.launcher.searching ? results.height : apps.height + 6) + 2 * root.pad

        RoundApps {
            id: apps
            x: root.pad
            y: root.pad + 4
            width: parent.width - 2 * root.pad
            launcher: root.launcher
            onMenuRequested: (entry, source, x, y) => menu.popup(entry, source, x, y)
        }
        RoundResults {
            id: results
            x: root.pad
            y: root.pad
            width: parent.width - 2 * root.pad
            launcher: root.launcher
            onMenuRequested: (entry, source, x, y) => menu.popup(entry, source, x, y)
        }
    }

    ItemMenu { id: menu; launcher: root.launcher }
}
