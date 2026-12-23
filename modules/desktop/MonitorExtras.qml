pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Datos chicos del monitor: red y tiempo encendida. Con mucha carga, el
// programa que más usa la CPU ocupa el lugar del tiempo: así el widget no
// cambia de tamaño. Con `plate` lleva su propio fondo.
Item {
    id: root

    property bool plate: false
    readonly property bool busy: Config.widgetSystemProcess && SystemStats.topProcess !== ""
    readonly property var entries: [
        ...(Config.widgetSystemNet ? ["down", "up"] : []),
        ...(busy ? ["process"] : Config.widgetSystemUptime ? ["uptime"] : [])
    ]

    visible: entries.length > 0
    implicitWidth: 308
    implicitHeight: visible ? (plate ? 36 : 22) : 0

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width, row.width + 32)
        height: parent.height
        visible: root.plate
        radius: height / 2
        color: Qt.alpha(Theme.surface, 0.92)
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 14

        Repeater {
            model: root.entries

            Row {
                id: stat
                required property string modelData
                spacing: 4

                MaterialIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ({ down: "arrow_downward", up: "arrow_upward", uptime: "schedule", process: "local_fire_department" })[stat.modelData]
                    font.pixelSize: 15
                    color: stat.modelData === "process" ? Theme.warning : Theme.primary
                    animateChange: false
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(128, implicitWidth)
                    text: stat.modelData === "down" ? SystemStats.formatBytes(SystemStats.netDown) + "/s"
                        : stat.modelData === "up" ? SystemStats.formatBytes(SystemStats.netUp) + "/s"
                        : stat.modelData === "uptime" ? SystemStats.formatDuration(SystemStats.uptime)
                        : `${SystemStats.topProcess} ${Math.round(SystemStats.topShare * 100)}%`
                    elide: Text.ElideRight
                    color: Theme.textMuted
                    font.pixelSize: Theme.font.small + 1
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
