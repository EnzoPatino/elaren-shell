pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Control de la isla de la barra desde afuera (atajos del compositor):
//   qs ipc -p <ruta>/shell.qml call bar toggle music
//   qs ipc -p <ruta>/shell.qml call bar open calendar
//   qs ipc -p <ruta>/shell.qml call bar close
// Pestañas: home, capture, music, weather, system, tray, calendar; sin
// nombre, la primera. Hay una
// barra por pantalla: cada una escucha estas señales y solo responde la que
// se llama `screen` (modules/bar/Bar.qml).
Singleton {
    id: root

    // toggle: si la isla ya está abierta en esa pestaña, se cierra.
    signal openRequested(string tab, bool toggle, string screen)
    signal closeRequested()

    // Sin pantalla explícita (atajo o IPC), en la del puntero.
    function request(tab: string, toggle: bool, screen = ""): void {
        if (screen) openRequested(tab, toggle, screen);
        else Compositor.withFocusedScreen(name => root.openRequested(tab, toggle, name));
    }

    IpcHandler {
        target: "bar"

        function open(tab: string): void { root.request(tab, false); }
        function toggle(tab: string): void { root.request(tab, true); }
        function close(): void { root.closeRequested(); }
    }
}
