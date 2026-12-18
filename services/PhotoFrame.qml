pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Fotos del widget de marco (Config.widgetPhotoPath).
//
// La ruta puede ser una imagen (queda fija) o una carpeta: se listan sus
// imágenes (hasta dos niveles) y se elige una al azar, que cambia cada
// Config.widgetPhotoInterval minutos (0 = no cambia). Solo trabaja con el
// widget encendido.
Singleton {
    id: root

    readonly property var imageExt: /\.(jpe?g|png|webp|bmp|gif|avif|jxl)$/i
    readonly property bool active: Config.widgetPhotoEnabled
    readonly property string path: Config.widgetPhotoPath.trim().replace(/^file:\/\//, "").replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
    readonly property bool isFolder: folderPath(path)

    function folderPath(p: string): bool {
        return p !== "" && !imageExt.test(p);
    }

    property list<string> photos: []
    property string current: ""
    readonly property string source: current
        ? "file://" + encodeURI(current).replace(/#/g, "%23").replace(/\?/g, "%3F")
        : ""

    // Diálogo para elegir: kdialog (Plasma) o zenity (lo habitual en
    // Hyprland). Los dos son opcionales: sin ninguno, la ruta se escribe a mano.
    property string dialog: ""
    readonly property bool canPick: dialog !== ""

    function next(): void {
        if (!folderPath(path)) {
            current = path;
            return;
        }
        if (photos.length === 0) {
            current = "";
            return;
        }
        if (photos.length === 1) {
            current = photos[0];
            return;
        }
        let pick = current;
        while (pick === current) pick = photos[Math.floor(Math.random() * photos.length)];
        current = pick;
    }

    // Se llama desde onPathChanged/onActiveChanged: ahí `isFolder` todavía
    // puede tener el valor de la ruta anterior, por eso se decide con
    // folderPath(). Con callLater, varios cambios juntos hacen una sola pasada.
    function rescan(): void {
        lister.running = false;
        photos = [];
        if (!active || !path) {
            current = "";
            return;
        }
        if (!folderPath(path)) {
            current = path;
            return;
        }
        lister.forPath = path;
        lister.command = ["find", "-L", path, "-maxdepth", "2", "-type", "f"];
        lister.running = true;
    }

    onActiveChanged: Qt.callLater(rescan)
    onPathChanged: Qt.callLater(rescan)
    Component.onCompleted: Qt.callLater(rescan)

    Process {
        id: lister
        // Carpeta pedida: si la ruta cambió mientras corría, se descarta.
        property string forPath: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (lister.forPath !== root.path) return;
                root.photos = text.split("\n").filter(line => root.imageExt.test(line)).sort();
                root.next();
            }
        }
    }

    Timer {
        running: root.active && root.isFolder && root.photos.length > 1 && Config.widgetPhotoInterval > 0
        interval: Math.max(1, Config.widgetPhotoInterval) * 60 * 1000
        repeat: true
        onTriggered: root.next()
    }

    // ── Elegir con un diálogo del sistema ─────────────────────────────────
    Process {
        running: true
        command: ["sh", "-c", "command -v kdialog || command -v zenity"]
        stdout: StdioCollector {
            onStreamFinished: root.dialog = text.trim().replace(/^.*\//, "")
        }
    }

    // Avisa al terminar (elegido o cancelado), para volver a abrir el panel.
    signal pickFinished()

    // kind: "file" | "folder"
    function pick(kind: string): void {
        const start = isFolder ? path : path ? path.replace(/\/[^/]*$/, "") : Quickshell.env("HOME");
        const folder = kind === "folder";
        if (dialog === "kdialog")
            picker.command = folder
                ? ["kdialog", "--title", "Carpeta de fotos", "--getexistingdirectory", start]
                : ["kdialog", "--title", "Foto", "--getopenfilename", start, "image/jpeg image/png image/webp image/gif image/bmp image/avif"];
        else if (dialog === "zenity")
            picker.command = folder
                ? ["zenity", "--file-selection", "--directory", "--title=Carpeta de fotos", `--filename=${start}/`]
                : ["zenity", "--file-selection", "--title=Foto", `--filename=${start}/`,
                   "--file-filter=Imágenes | *.jpg *.jpeg *.png *.webp *.gif *.bmp *.avif *.jxl"];
        else return;
        picker.running = true;
    }

    Process {
        id: picker
        stdout: StdioCollector {
            onStreamFinished: {
                const chosen = text.trim();
                if (chosen) Config.widgetPhotoPath = chosen;
            }
        }
        onExited: root.pickFinished()
    }
}
