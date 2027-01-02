pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// "Cafeína": mientras está activa la pantalla no se apaga ni se bloquea.
// La inhibición la hace un IdleInhibitor ligado a la ventana de la barra
// (ver modules/bar/Bar.qml).
Singleton {
    id: root

    property bool enabled: false

    function toggle(): void {
        enabled = !enabled;
    }

    IpcHandler {
        target: "caffeine"

        function toggle(): void { root.toggle(); }
        function on(): void { root.enabled = true; }
        function off(): void { root.enabled = false; }
        function status(): string { return root.enabled ? "on" : "off"; }
    }
}
