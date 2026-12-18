pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Modo edición de los widgets de escritorio: mientras dura, todos se
// arrastran (aunque estén bloqueados), cada uno tiene un asa en la esquina
// para cambiar su tamaño y un botón para quitarlo, y una barra flotante
// permite agregar los que faltan.
//
// Se entra con clic derecho sobre cualquier widget, desde Configuración →
// Widgets o por IPC:
//   qs ipc -p <ruta>/shell.qml call widgets edit
Singleton {
    id: root

    property bool editing: false

    function edit(): void { editing = true; }
    function done(): void { editing = false; }
    function toggle(): void { editing = !editing; }

    IpcHandler {
        target: "widgets"

        function edit(): void { root.edit(); }
        function done(): void { root.done(); }
        function toggle(): void { root.toggle(); }
    }
}
