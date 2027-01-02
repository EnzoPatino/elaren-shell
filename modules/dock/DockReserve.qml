import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme"

// Reserva invisible del espacio del dock, como BarReserve. Va aparte porque la
// ventana del dock se estira a toda la pantalla mientras está abierto su menú y
// ahí no puede reservar nada: las ventanas se reacomodarían. Solo existe cuando
// el dock no se oculta solo (ver shell.qml).
PanelWindow {
    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: Theme.dock.reserve
    color: "transparent"
    exclusionMode: ExclusionMode.Auto
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "elaren-dock-reserve"
}
