pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Lanzador "Gota": el contenido. La forma de vidrio, que nace de la barra
// como la isla pero con curvas más grandes, la dibuja modules/bar/Bar.qml.
Item {
    id: root

    required property LauncherState launcher
    readonly property int margin: 18

    implicitWidth: 380
    // El alto justo del inicio. Al buscar se mantiene, para que el buscador
    // no se mueva mientras escribís (con la barra abajo crece hacia arriba).
    property real homeHeight: 0
    implicitHeight: body.y + Math.max(homeHeight, launcher.searching ? results.height : 0) + margin

    Binding {
        target: root
        property: "homeHeight"
        value: home.height
        when: root.launcher.home && home.height > 0
        restoreMode: Binding.RestoreNone
    }

    function grab(): void { search.grab(); }

    Binding { target: root.launcher; property: "hasSections"; value: false }
    Binding { target: root.launcher; property: "maxWindows"; value: 3 }
    Binding { target: root.launcher; property: "windowColumns"; value: 1 }
    Binding { target: root.launcher; property: "appColumns"; value: 4 }
    // Menos que en Píldoras: así entra a lo largo de la barra sin estirarla.
    Binding { target: root.launcher; property: "maxApps"; value: root.launcher.windows.length > 0 ? 8 : 12 }

    RoundSearch {
        id: search
        x: root.margin
        y: root.margin
        width: parent.width - 2 * root.margin
        launcher: root.launcher
    }

    Item {
        id: body
        anchors { top: search.bottom; topMargin: 12; bottom: parent.bottom; bottomMargin: root.margin }
        x: root.margin
        width: search.width
        clip: true

        Column {
            id: home
            width: parent.width
            visible: root.launcher.home
            spacing: 10

            RoundWindows {
                width: parent.width
                launcher: root.launcher
                onMenuRequested: (entry, source, x, y) => menu.popup(entry, source, x, y)
            }
            RoundApps {
                width: parent.width
                launcher: root.launcher
                onMenuRequested: (entry, source, x, y) => menu.popup(entry, source, x, y)
            }
        }
        RoundResults {
            id: results
            width: parent.width
            launcher: root.launcher
            onMenuRequested: (entry, source, x, y) => menu.popup(entry, source, x, y)
        }
    }

    ItemMenu { id: menu; launcher: root.launcher }
}
