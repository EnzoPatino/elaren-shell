pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Programas opcionales del sistema. Se miran una sola vez, al arrancar; hasta
// que responde, se dan por ausentes (así nada aparece y después desaparece).
Singleton {
    id: root

    property var found: []

    // Módulos de configuración de Plasma
    readonly property bool kcmshell: found.includes("kcmshell6")
    readonly property bool systemMonitor: found.includes("plasma-systemmonitor")
    // NetworkManager
    readonly property bool nmcli: found.includes("nmcli")

    Process {
        running: true
        command: ["sh", "-c",
            'for p in kcmshell6 plasma-systemmonitor nmcli; do command -v "$p" >/dev/null && echo "$p"; done; true']
        stdout: StdioCollector {
            onStreamFinished: root.found = text.split("\n").filter(p => p !== "")
        }
    }
}
