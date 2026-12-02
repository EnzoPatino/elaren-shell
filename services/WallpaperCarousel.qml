pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Carrusel de fondos: una tira de fondos a pantalla completa para pasar
// rápido de uno a otro, filtrando por carpeta (las mismas raíces que la
// pestaña Fondos de la isla: la de Configuración → Fondo y las de skwd-wall).
//
//   qs ipc -p <ruta>/shell.qml call wallpapers toggle
//
// Usa Wallpaper (roots, kindOf, thumbFor, apply) sin cambiar su estado: no
// llama a Wallpaper.browse(), que movería la carpeta abierta de la isla.
// Lista con un solo `find` todas las raíces al abrirse; cambiar de carpeta
// es filtrar en memoria. Cerrado no corre nada.
Singleton {
    id: root

    // Pedido de abrir/cerrar. `shown` sigue en true mientras dura la
    // animación de salida (lo baja la ventana al terminar).
    property bool open: false
    property bool shown: false
    // Pantalla donde se abrió (la enfocada, si el compositor la informa).
    // Se fija al abrir: no salta de monitor mientras se usa.
    property string screenName: ""

    // Carpetas: { path, name, count }. Con escenas de skwd-wall, una más.
    property var folders: []
    property string folder: ""
    // Todos los fondos: { path, name, kind, folder }
    property var all: []
    readonly property var items: all.filter(w => w.folder === folder)
    property bool scanning: false

    // Se abre en la pantalla enfocada: primero se le pregunta al compositor
    // (en Plasma, a KWin, que tarda unos milisegundos). Si no contesta a
    // tiempo, se abre igual en la primera.
    property bool asking: false

    function show(): void {
        if (open || asking) return;
        asking = true;
        scan();
        answerTimeout.restart();
        Compositor.queryFocusedScreen();
    }
    function reveal(name: string): void {
        if (!asking) return;
        asking = false;
        answerTimeout.stop();
        screenName = name;
        open = true;
        shown = true;
    }
    Connections {
        target: Compositor
        function onFocusedScreenAnswered(name: string) { root.reveal(name); }
    }
    Timer {
        id: answerTimeout
        interval: 400
        onTriggered: root.reveal("")
    }
    function hide(): void {
        asking = false;
        open = false;
    }
    function toggle(): void { open || asking ? hide() : show(); }

    // Carpeta siguiente/anterior (Tab / Shift+Tab).
    function cycleFolder(step: int): void {
        if (folders.length === 0) return;
        const i = folders.findIndex(f => f.path === folder);
        folder = folders[(i + step + folders.length) % folders.length].path;
    }

    function apply(path: string): void {
        Wallpaper.apply(path);
    }

    // Raíz que contiene una ruta ("" si ninguna).
    function rootOf(path: string): string {
        let best = "";
        for (const r of Wallpaper.roots)
            if (path.startsWith(r + "/") && r.length > best.length) best = r;
        return best;
    }

    function scan(): void {
        const roots = Wallpaper.roots.filter(r => r);
        if (roots.length === 0) {
            folders = [];
            all = [];
            return;
        }
        scanning = true;
        lister.roots = roots;
        // Fondos de cada raíz y de sus subcarpetas directas, sin ocultos.
        lister.command = ["find", "-L", ...roots, "-mindepth", "1", "-maxdepth", "2",
            "-name", ".*", "-prune", "-o", "-type", "f", "-print"];
        lister.running = true;
    }

    Process {
        id: lister

        property var roots: []

        stdout: StdioCollector {
            onStreamFinished: {
                const list = [];
                for (const path of text.split("\n")) {
                    if (!path) continue;
                    const kind = Wallpaper.kindOf(path);
                    if (!kind) continue;
                    list.push({ path, name: Wallpaper.baseName(path), kind, folder: root.rootOf(path) });
                }
                for (const p of Wallpaper.skwdScenes)
                    list.push({ path: p, name: Wallpaper.baseName(p), kind: "scene", folder: "@scenes" });
                list.sort((a, b) => a.name.localeCompare(b.name, undefined, { numeric: true }));

                const counts = {};
                for (const w of list) counts[w.folder] = (counts[w.folder] ?? 0) + 1;
                const folders = lister.roots.map(r => ({ path: r, name: Wallpaper.baseName(r), count: counts[r] ?? 0 }));
                if (counts["@scenes"]) folders.push({ path: "@scenes", name: "Escenas", count: counts["@scenes"] });

                root.all = list;
                root.folders = folders;
                // Al abrir: la carpeta del fondo puesto; si no, la que estaba
                // elegida o la primera con fondos.
                const own = root.rootOf(Wallpaper.currentPath);
                if (own && counts[own]) root.folder = own;
                else if (!counts[root.folder]) root.folder = (folders.find(f => f.count > 0) ?? folders[0]).path;
                root.scanning = false;
            }
        }
    }

    IpcHandler {
        target: "wallpapers"

        function toggle(): void { root.toggle(); }
        function open(): void { root.show(); }
        function close(): void { root.hide(); }
    }
}
