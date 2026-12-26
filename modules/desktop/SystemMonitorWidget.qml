import "../../config"
import "../../services"
import QtQuick
import Quickshell

// Monitor del sistema. El estilo (Config.widgetSystemStyle) lo dibuja
// MonitorFace; un clic abre la pestaña Recursos de la isla.
DesktopWidget {
    id: root

    key: "System"
    // Estos estilos traen su propio fondo.
    cardless: ["character", "pulse", "cores"].includes(Config.widgetSystemStyle)

    MonitorFace {
        id: face
        style: Config.widgetSystemStyle

        // En modo edición el clic es para mover el widget.
        MouseArea {
            anchors.fill: parent
            enabled: !root.editing
            cursorShape: Qt.PointingHandCursor
            onClicked: BarControl.request("system", true, root.QsWindow.window?.screen?.name ?? "")
        }
    }
}
