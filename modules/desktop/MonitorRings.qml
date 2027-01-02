pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Monitor "Anillos": un anillo por métrica.
Item {
    id: root

    // El MonitorFace que lo carga (sin tipar: se referencian entre sí).
    required property var view

    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight

    Column {
        id: column
        spacing: 14

        Row {
            spacing: 22

            Repeater {
                model: [
                    { label: "CPU", value: () => SystemStats.cpu, text: () => Math.round(SystemStats.cpu * 100) + "%" },
                    { label: "RAM", value: () => SystemStats.memory, text: () => Math.round(SystemStats.memory * 100) + "%" },
                    { label: "TEMP", value: () => Math.max(0, SystemStats.cpuTemp) / 100, text: () => SystemStats.cpuTemp > 0 ? Math.round(SystemStats.cpuTemp) + "°" : "—" }
                ]

                Column {
                    id: gauge
                    required property var modelData
                    readonly property real value: modelData.value()
                    spacing: 6

                    Item {
                        width: 88
                        height: 88

                        Ring {
                            anchors.fill: parent
                            value: gauge.value
                            minAnimated: 0.05
                            thickness: 8
                            color: root.view.levelColor(gauge.value)
                            trackColor: Qt.alpha(Theme.text, 0.12)
                        }

                        StyledText {
                            anchors.centerIn: parent
                            text: gauge.modelData.text()
                            font.pixelSize: 20
                            font.weight: Font.Bold
                            font.features: { "tnum": 1 }
                        }
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: gauge.modelData.label
                        color: Theme.textMuted
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 1.4
                    }
                }
            }
        }

        MonitorExtras { anchors.horizontalCenter: parent.horizontalCenter }
    }
}
