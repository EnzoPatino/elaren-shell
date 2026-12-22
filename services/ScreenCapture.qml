pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Capturador de pantalla propio (Hyprland; en Plasma captura Spectacle).
// Cada pantalla que interviene abre una ventana encima de todo con la imagen
// congelada (ScreencopyView, sin grim ni slurp) y guarda el recorte con
// grabToImage: modules/capture/CaptureWindow.qml. Lo llama
// services/backends/HyprlandBackend.qml.
//
// Modos:
//   region     elegís con el mouse en cualquier pantalla (Esc cancela)
//   fullscreen todas las pantallas (un archivo por pantalla si hay varias)
//   window     la ventana activa
//   monitor    la pantalla enfocada
//
// Guarda en <Imágenes>/Capturas. Si están instalados, copia la imagen con
// wl-copy y avisa con notify-send.
Singleton {
    id: root

    // Hay ventanas de captura abiertas.
    property bool active: false
    property string mode: ""
    // Pantallas con ventana de captura.
    property list<var> screens: []
    // Pantallas que se capturan solas: nombre → recorte en px lógicos de esa
    // pantalla ({ x, y, width, height }) o null para la pantalla entera.
    // En modo región está vacío hasta que se elige.
    property var shots: ({})
    // Modo región: pantalla donde se eligió ("" mientras se elige).
    property string chosen: ""

    property string dir: ""
    property string stamp: ""
    property string focused: ""
    property int pending: 0
    property list<string> saved: []

    // Terminó (guardada, cancelada o con error).
    signal finished()

    readonly property bool busy: active || prepare.running || post.running

    function start(newMode: string, focusedScreen: string, window: var): void {
        if (busy) return;
        // Copia como arreglo: la lista de Quickshell no sirve de modelo así.
        const all = [];
        for (let i = 0; i < Quickshell.screens.length; i++) all.push(Quickshell.screens[i]);
        const target = all.find(s => s.name === focusedScreen) ?? all[0];
        if (!target) {
            fail("No hay pantallas para capturar");
            return;
        }
        const plan = {};
        let list = [];
        if (newMode === "region") {
            list = all;
        } else if (newMode === "fullscreen") {
            list = all;
            for (const s of all) plan[s.name] = null;
        } else if (newMode === "window") {
            const screen = all.find(s => s.name === window?.screen);
            if (!screen || !(window.width > 0) || !(window.height > 0)) {
                fail("No hay una ventana activa para capturar");
                return;
            }
            list = [screen];
            plan[screen.name] = { x: window.x, y: window.y, width: window.width, height: window.height };
        } else if (newMode === "monitor") {
            list = [target];
            plan[target.name] = null;
        } else {
            console.warn("captura: modo desconocido", newMode);
            return;
        }
        mode = newMode;
        focused = target.name;
        shots = plan;
        screens = list;
        chosen = "";
        saved = [];
        pending = Object.keys(plan).length;
        stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss");
        prepare.running = true;
    }

    // La pantalla `name` se captura sola (o ya se eligió su región).
    function shotFor(name: string): var {
        return name in shots ? shots[name] : undefined;
    }

    // Modo región: se eligió `area` en la pantalla `name`.
    function choose(name: string, area: var): void {
        if (!active || mode !== "region" || chosen) return;
        chosen = name;
        const plan = {};
        plan[name] = area;
        shots = plan;
        pending = 1;
    }

    function fileFor(name: string): string {
        const base = `${dir}/Captura ${stamp}`;
        return Object.keys(shots).length > 1 ? `${base} (${name}).png` : `${base}.png`;
    }

    // Una ventana terminó de guardar (o no pudo).
    function report(name: string, ok: bool): void {
        if (!active || !(name in shots)) return;
        if (ok) saved = [...saved, fileFor(name)];
        else console.warn("captura: no se pudo guardar", fileFor(name));
        pending--;
        if (pending > 0) return;
        active = false;
        if (saved.length === 0) {
            fail("No se pudo guardar la captura");
            return;
        }
        // Se copia la de la pantalla enfocada si hay varias.
        const file = saved.find(f => f.endsWith(`(${focused}).png`)) ?? saved[0];
        const home = Quickshell.env("HOME");
        const where = saved.length > 1 ? `${saved.length} capturas en ${dir.replace(home, "~")}` : file.replace(home, "~");
        post.command = ["sh", "-c", `
            command -v wl-copy >/dev/null 2>&1 && wl-copy --type image/png <"$1" >/dev/null 2>&1
            command -v notify-send >/dev/null 2>&1 && notify-send -a Elaren -i "$1" "Captura guardada" "$2"
            exit 0`, "sh", file, where];
        post.running = true;
    }

    function cancel(): void {
        if (!active) return;
        active = false;
        finished();
    }

    function fail(message: string): void {
        console.warn("captura:", message);
        active = false;
        notifier.command = ["sh", "-c",
            'command -v notify-send >/dev/null 2>&1 && notify-send -a Elaren "No se pudo capturar" "$1"; exit 0',
            "sh", message];
        notifier.running = true;
        finished();
    }

    // Carpeta de destino: <Imágenes>/Capturas (xdg-user-dir, así vale con la
    // carpeta en español o en inglés).
    Process {
        id: prepare
        command: ["sh", "-c", `
            pictures=$(xdg-user-dir PICTURES 2>/dev/null)
            [ -n "$pictures" ] && [ "$pictures" != "$HOME" ] || pictures="$HOME/Imágenes"
            mkdir -p "$pictures/Capturas" && printf %s "$pictures/Capturas"`]
        stdout: StdioCollector {
            onStreamFinished: {
                root.dir = text.trim();
                if (root.dir) root.active = true;
                else root.fail("No se pudo crear la carpeta de capturas");
            }
        }
    }

    Process {
        id: post
        onExited: root.finished()
    }

    Process { id: notifier }
}
