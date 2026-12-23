pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../../theme"
import "../../components"
import "../../services"

// Lanzador "Panel": secciones al costado. El inicio muestra las ventanas
// abiertas y las apps más usadas; al buscar, el elegido se ve en grande y el
// resto en una lista.
Rectangle {
    id: root

    required property LauncherState launcher

    implicitWidth: 1000
    implicitHeight: 660
    radius: 28
    color: Qt.alpha(Theme.surface, 0.94)
    border.color: Theme.glassBorder
    border.width: 1
    clip: true

    function grab(): void { search.grab(); }

    Binding { target: root.launcher; property: "hasSections"; value: true }
    Binding { target: root.launcher; property: "maxWindows"; value: 6 }
    Binding { target: root.launcher; property: "windowColumns"; value: 3 }
    Binding { target: root.launcher; property: "appColumns"; value: 6 }
    Binding { target: root.launcher; property: "maxApps"; value: root.launcher.windows.length > 3 ? 18 : 24 }

    // Que un clic en el panel no llegue al fondo y lo cierre.
    MouseArea { anchors.fill: parent }

    // ── Secciones ─────────────────────────────────────────────────────────
    Item {
        id: sidebar
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left; margins: 18 }
        width: 200

        Row {
            id: user
            spacing: 12

            UserPhoto { anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                StyledText {
                    width: 140
                    text: `Hola, ${Quickshell.env("USER")}`
                    elide: Text.ElideRight
                    font.pixelSize: Theme.font.large
                    font.weight: Font.DemiBold
                }
                StyledText {
                    text: `${AppLauncher.apps.length} aplicaciones`
                    color: Theme.textMuted
                    font.pixelSize: Theme.font.small
                }
            }
        }

        ListView {
            id: sectionList
            anchors { top: user.bottom; topMargin: 18; bottom: power.top; bottomMargin: 12 }
            width: parent.width
            clip: true
            interactive: contentHeight > height
            model: [{ id: "home", name: "Inicio", icon: "home", count: "" }, ...AppLauncher.sections.filter(s => s.id !== "frequent")]

            delegate: Rectangle {
                id: sectionItem
                required property var modelData
                readonly property bool active: !root.launcher.searching && root.launcher.section === modelData.id

                width: sectionList.width
                height: 40
                radius: 14
                color: Qt.alpha(Theme.primary, active ? 0.16 : 0)

                MaterialIcon {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: sectionItem.modelData.icon
                    color: sectionItem.active ? Theme.primary : Theme.textMuted
                    animateChange: false
                }
                StyledText {
                    x: 44
                    anchors.verticalCenter: parent.verticalCenter
                    text: sectionItem.modelData.name
                    color: sectionItem.active ? Theme.text : Theme.textMuted
                    font.weight: sectionItem.active ? Font.DemiBold : Font.Normal
                }
                StyledText {
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: sectionItem.modelData.count
                    color: Theme.textMuted
                    font.pixelSize: Theme.font.small
                }
                StateLayer {
                    onClicked: {
                        root.launcher.openSection(sectionItem.modelData.id);
                        root.grab();
                    }
                }
            }
        }

        PowerRow {
            id: power
            anchors.bottom: parent.bottom
            width: parent.width
        }
    }

    Rectangle {
        id: divider
        anchors { left: sidebar.right; leftMargin: 14; top: parent.top; bottom: parent.bottom; topMargin: 18; bottomMargin: 18 }
        width: 1
        color: Qt.alpha(Theme.outline, 0.6)
    }

    // ── Contenido ─────────────────────────────────────────────────────────
    Item {
        id: main
        anchors { left: divider.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 18 }

        Rectangle {
            id: box
            width: parent.width - gear.width - 12
            height: 48
            radius: 24
            color: Qt.alpha(Theme.surfaceHigh, 0.7)
            border.width: 2
            border.color: Qt.alpha(Theme.primary, 0.6)

            SearchField {
                id: search
                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                launcher: root.launcher
                size: 16
            }
        }
        SettingsButton {
            id: gear
            anchors.right: parent.right
            anchors.verticalCenter: box.verticalCenter
            width: 48
            height: 48
            radius: 24
        }

        // Inicio
        Column {
            anchors { top: box.bottom; topMargin: 18; left: parent.left; right: parent.right }
            visible: root.launcher.home
            spacing: 8

            GroupLabel {
                x: 6
                visible: root.launcher.windows.length > 0
                text: "Ventanas abiertas"
            }
            Grid {
                id: windowGrid
                visible: root.launcher.windows.length > 0
                width: parent.width
                columns: 3
                spacing: 8
                bottomPadding: 8

                Repeater {
                    model: root.launcher.windows
                    WindowChip {
                        id: chip
                        required property var modelData
                        required property int index
                        launcher: root.launcher
                        entry: modelData
                        position: index
                        width: (windowGrid.width - 16) / 3
                        onMenuRequested: (x, y) => menu.popup(modelData, chip, x, y)
                    }
                }
            }
            GroupLabel {
                x: 6
                text: "Las que más usás"
            }
            Grid {
                id: homeGrid
                width: parent.width
                columns: root.launcher.appColumns

                Repeater {
                    model: root.launcher.home ? root.launcher.apps : []
                    AppTile {
                        id: homeTile
                        required property var modelData
                        required property int index
                        launcher: root.launcher
                        entry: modelData
                        position: root.launcher.windows.length + index
                        width: homeGrid.width / homeGrid.columns
                        height: 108
                        onMenuRequested: (x, y) => menu.popup(modelData, homeTile, x, y)
                    }
                }
            }
        }

        // Una sección. Sin transiciones add/remove/displaced a propósito: si se
        // interrumpen dejan apps encimadas (siempre en modo gaming, con
        // animaciones de duración 0).
        GridView {
            id: grid
            anchors { top: box.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: parent.bottom }
            visible: !root.launcher.home && !root.launcher.searching
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: Math.floor(width / 6)
            cellHeight: 112
            model: visible ? root.launcher.apps : []
            currentIndex: visible ? root.launcher.index : -1
            highlightMoveDuration: Theme.anim.fast

            delegate: AppTile {
                id: sectionTile
                required property var modelData
                required property int index
                launcher: root.launcher
                entry: modelData
                position: index
                width: grid.cellWidth
                height: grid.cellHeight
                onMenuRequested: (x, y) => menu.popup(modelData, sectionTile, x, y)
            }
        }

        // Resultados: el elegido en grande y todos en la lista.
        Rectangle {
            id: hero
            readonly property var entry: root.launcher.searching ? root.launcher.current : null
            anchors { top: box.bottom; topMargin: 18; left: parent.left; bottom: parent.bottom }
            width: (parent.width - 18) / 2
            visible: entry !== null
            radius: 22
            color: Qt.alpha(Theme.primary, 0.09)

            Column {
                anchors { left: parent.left; right: parent.right; margins: 26; verticalCenter: parent.verticalCenter }
                spacing: 12

                ItemIcon { width: 88; entry: hero.entry }
                StyledText {
                    width: parent.width
                    text: hero.entry?.name ?? ""
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    font.pixelSize: 28
                    font.weight: Font.Bold
                }
                StyledText {
                    width: parent.width
                    visible: text !== ""
                    text: LauncherSearch.detailOf(hero.entry)
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: Theme.textMuted
                }
                LevelBar { width: parent.width; entry: hero.entry }
                ActionButtons { width: parent.width; launcher: root.launcher; entry: hero.entry }
            }
        }
        Column {
            anchors { top: hero.top; left: hero.right; leftMargin: 18; right: parent.right }
            visible: root.launcher.searching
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
                    width: parent.width
                    onMenuRequested: (x, y) => menu.popup(modelData, resultRow, x, y)
                }
            }
        }
        NoResults { launcher: root.launcher; anchors.centerIn: parent }
    }

    ItemMenu { id: menu; launcher: root.launcher }
}
