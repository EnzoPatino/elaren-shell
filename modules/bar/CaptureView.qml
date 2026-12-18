pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Acciones de captura disponibles desde la isla de la barra.
InlineCard {
    id: root

    cardWidth: 420
    padding: Theme.spacing.large

    readonly property list<var> modes: [
        { mode: "region", label: "Región", icon: "crop_free" },
        { mode: "fullscreen", label: "Pantalla completa", icon: "fullscreen" },
        { mode: "window", label: "Ventana activa", icon: "web_asset" },
        { mode: "monitor", label: "Monitor", icon: "desktop_windows" }
    ]

    component CaptureOption: Rectangle {
        id: option

        required property var modelData

        width: (root.cardWidth - root.padding * 2 - Theme.spacing.normal) / 2
        height: 56
        radius: Theme.radius.normal
        color: Theme.surfaceContainer

        Row {
            anchors.left: parent.left
            anchors.leftMargin: Theme.spacing.normal
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing.normal

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: option.modelData.icon
                color: Theme.primary
                animateChange: false
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: option.modelData.label
                font.weight: Font.Medium
            }
        }

        StateLayer {
            radius: parent.radius
            onClicked: Compositor.screenshot(option.modelData.mode)
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacing.normal

        Column {
            spacing: 4

            StyledText {
                text: "Capturar pantalla"
                font.pixelSize: Theme.font.large
                font.weight: Font.Bold
            }
            StyledText {
                text: "Elegí qué querés guardar"
                color: Theme.textMuted
                font.pixelSize: Theme.font.small
            }
        }

        Grid {
            columns: 2
            spacing: Theme.spacing.normal

            Repeater {
                model: root.modes
                CaptureOption {}
            }
        }
    }
}
