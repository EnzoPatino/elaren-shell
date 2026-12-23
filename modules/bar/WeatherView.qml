pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../desktop"

// Vista "Clima" de la isla: la curva de las próximas horas a la izquierda
// (la misma del widget de escritorio) y los próximos días a la derecha.
InlineCard {
    id: root

    readonly property bool ready: Weather.current !== null

    cardWidth: ready ? 640 : 320
    padding: 18

    Row {
        spacing: 28

        WeatherFace {
            id: face
            style: "curve"
            now: Time.date
        }

        Rectangle {
            visible: root.ready
            width: 1
            height: parent.height
            color: Qt.alpha(Theme.text, 0.08)
        }

        Column {
            visible: root.ready
            width: 167
            spacing: 10

            StyledText {
                width: parent.width
                text: Weather.place
                color: Theme.primary
                font.pixelSize: Theme.font.large
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            Repeater {
                model: root.ready ? Weather.daily.slice(1, 4) : []

                Item {
                    id: day
                    required property var modelData
                    width: parent?.width ?? 0
                    height: 44

                    WeatherGlyph {
                        id: glyph
                        anchors.verticalCenter: parent.verticalCenter
                        kind: Weather.kind(day.modelData.code)
                    }
                    StyledText {
                        anchors.left: glyph.right
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: face.dayName(day.modelData.date)
                        font.weight: Font.DemiBold
                    }
                    StyledText {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${face.degrees(day.modelData.max)} / ${face.degrees(day.modelData.min)}`
                        color: Theme.textMuted
                        font.features: { "tnum": 1 }
                    }
                }
            }

            Row {
                spacing: 16

                Repeater {
                    model: root.ready ? [
                        { icon: "water_drop", text: `${Weather.current.humidity}%` },
                        { icon: "air", text: `${Math.round(Weather.current.wind)} km/h` }
                    ] : []

                    Row {
                        id: detail
                        required property var modelData
                        spacing: 5

                        MaterialIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: detail.modelData.icon
                            font.pixelSize: 16
                            color: Theme.primary
                            animateChange: false
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: detail.modelData.text
                            color: Theme.textMuted
                        }
                    }
                }
            }
        }
    }
}
