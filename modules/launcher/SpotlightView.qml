pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Lanzador "Barra": un buscador chico que crece según lo que encuentra.
Rectangle {
    id: root

    required property LauncherState launcher

    implicitWidth: 620
    implicitHeight: content.height
    radius: 28
    color: Qt.alpha(Theme.surface, 0.94)
    border.color: Theme.glassBorder
    border.width: 1
    clip: true

    function grab(): void { search.grab(); }

    Binding { target: root.launcher; property: "hasSections"; value: false }
    Binding { target: root.launcher; property: "maxWindows"; value: 0 }
    Binding { target: root.launcher; property: "appColumns"; value: 7 }
    Binding { target: root.launcher; property: "maxApps"; value: 7 }

    MouseArea { anchors.fill: parent }

    Column {
        id: content
        width: parent.width

        Item {
            width: parent.width
            height: 68

            SearchField {
                id: search
                anchors { left: parent.left; leftMargin: 24; right: gear.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                launcher: root.launcher
                size: 21
            }
            SettingsButton {
                id: gear
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            }
        }
        Rectangle {
            width: parent.width
            height: 1
            color: Qt.alpha(Theme.text, 0.07)
        }

        Row {
            visible: root.launcher.home
            padding: 10

            Repeater {
                model: root.launcher.home ? root.launcher.apps : []
                AppTile {
                    id: tile
                    required property var modelData
                    required property int index
                    launcher: root.launcher
                    entry: modelData
                    position: index
                    iconSize: 44
                    width: (root.width - 20) / 7
                    height: 96
                    onMenuRequested: (x, y) => menu.popup(modelData, tile, x, y)
                }
            }
        }

        Column {
            visible: root.launcher.searching
            padding: 10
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
                    width: root.width - 20
                    onMenuRequested: (x, y) => menu.popup(modelData, resultRow, x, y)
                }
            }
            NoResults { launcher: root.launcher; height: 46; leftPadding: 14 }
        }
    }

    ItemMenu { id: menu; launcher: root.launcher }
}
