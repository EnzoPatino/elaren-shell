pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Clima "Clásico": ícono con la temperatura, detalle y tarjetas de 3 días.
Column {
    id: root

    // El WeatherFace que lo carga (sin tipar: se referencian entre sí).
    required property var view

    spacing: 12

    Row {
        spacing: 14

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: Weather.icon(root.view.current.code, root.view.current.day)
            font.pixelSize: 64
            color: Theme.primary

            SequentialAnimation on rotation {
                running: Theme.anim.scale > 0 && root.view.current.code === 0 && root.view.current.day === true
                loops: Animation.Infinite
                NumberAnimation { from: 0; to: 360; duration: 40000 }
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                text: `${Math.round(root.view.current.temp)}°`
                font.pixelSize: 52
                font.weight: Font.Bold
                animate: true
            }
            StyledText {
                text: Weather.describe(root.view.current.code)
                color: Theme.primary
                font.weight: Font.DemiBold
            }
            StyledText {
                text: root.view.place
                width: Math.min(implicitWidth, 170)
                elide: Text.ElideRight
                color: Theme.textMuted
                font.pixelSize: Theme.font.small
            }
        }
    }

    // Detalle: sensación, humedad, viento
    Row {
        spacing: 14

        Repeater {
            model: [
                { icon: "thermostat", text: `${Math.round(root.view.current.feels)}°` },
                { icon: "water_drop", text: `${root.view.current.humidity}%` },
                { icon: "air", text: `${Math.round(root.view.current.wind)} km/h` }
            ]

            Row {
                id: detail
                required property var modelData
                spacing: 4

                MaterialIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: detail.modelData.icon
                    font.pixelSize: 15
                    color: Theme.primary
                    animateChange: false
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: detail.modelData.text
                    color: Theme.textMuted
                    font.pixelSize: Theme.font.small + 1
                }
            }
        }
    }

    // Próximos días
    Row {
        visible: root.view.daily.length > 1
        spacing: 10

        Repeater {
            model: root.view.daily.slice(1, 4)

            Rectangle {
                id: day
                required property var modelData
                width: 76
                height: 86
                radius: 14
                color: Qt.alpha(Theme.text, 0.06)

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.view.dayName(day.modelData.date)
                        color: Theme.textMuted
                        font.pixelSize: Theme.font.small
                        font.weight: Font.Bold
                    }
                    MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Weather.icon(day.modelData.code, true)
                        font.pixelSize: 24
                        color: Theme.primary
                        animateChange: false
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: `${Math.round(day.modelData.max)}° / ${Math.round(day.modelData.min)}°`
                        font.pixelSize: Theme.font.small
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }
    }
}
