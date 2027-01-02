import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../../config"
import ".."

// Ventanas y espacios de trabajo de Hyprland, con la misma forma que los de
// services/KWin.qml. No es un singleton a propósito: services/Compositor.qml
// lo crea solo en Hyprland, así en Plasma no hace falta que Quickshell traiga
// el módulo Quickshell.Hyprland.
//
// Hyprland no tiene "minimizar": se imita mandando la ventana al espacio
// especial `special:minimized`, como hacen otras barras.
Scope {
    id: root

    readonly property string minimizedWorkspace: "special:minimized"

    readonly property bool connected: true

    // Hyprland crea y destruye los espacios a medida que se usan. Para que la
    // barra y el paralaje del fondo no salten, se muestran siempre del 1 al
    // Config.hyprlandWorkspaces, más los que existan por encima de ese
    // número, sin rellenar los huecos (un espacio 99 no agrega 90 vacíos).
    readonly property var existing: {
        const byId = {};
        for (const w of Hyprland.workspaces.values) if (w.id > 0) byId[w.id] = w.name;
        return byId;
    }
    readonly property list<var> desktops: {
        const count = Math.max(1, Config.hyprlandWorkspaces);
        const ids = [];
        for (let id = 1; id <= count; id++) ids.push(id);
        for (const id of Object.keys(existing).map(Number).sort((a, b) => a - b))
            if (id > count) ids.push(id);
        return ids.map(id => ({ id: String(id), name: existing[id] ?? String(id) }));
    }

    // Los espacios especiales tienen id negativo y se abren encima de uno
    // normal: el escritorio actual sigue siendo el normal del monitor enfocado
    // (y, si no se sabe, el último normal).
    readonly property int normalWorkspace: {
        const focused = Hyprland.focusedWorkspace?.id ?? 0;
        if (focused > 0) return focused;
        const active = Hyprland.focusedMonitor?.activeWorkspace?.id ?? 0;
        return active > 0 ? active : 0;
    }
    property int lastNormalWorkspace: 0
    onNormalWorkspaceChanged: if (normalWorkspace > 0) lastNormalWorkspace = normalWorkspace
    readonly property string currentDesktop: {
        const id = normalWorkspace > 0 ? normalWorkspace : lastNormalWorkspace;
        return id > 0 ? String(id) : "";
    }
    readonly property string focusedScreen: Hyprland.focusedMonitor?.name ?? ""
    readonly property string activeWindow: Hyprland.activeToplevel?.address ?? ""

    // Sin el título: cambia muy seguido y va aparte en `captions`, igual que
    // en el backend de KWin, para no recalcular el dock en cada cambio.
    // `fresh` se recalcula con cada evento; `windows` solo se reemplaza si
    // cambió algo de verdad (refreshToplevels toca todas las ventanas).
    readonly property var fresh: Hyprland.toplevels.values
        .filter(t => t.address !== "")
        .map(t => {
            const ipc = t.lastIpcObject ?? {};
            const appId = t.wayland?.appId || ipc.class || "";
            const workspace = t.workspace;
            return {
                id: t.address,
                appId,
                resourceClass: ipc.class || appId,
                minimized: workspace?.name === root.minimizedWorkspace,
                fullScreen: root.isFullScreen(ipc),
                screen: t.monitor?.name ?? "",
                onAllDesktops: ipc.pinned === true,
                desktops: workspace ? [String(workspace.id)] : []
            };
        })
    // Desde Hyprland 0.42 `fullscreen` es un número (1 = maximizada, 2 =
    // pantalla completa, 3 = las dos); antes, un booleano con `fullscreenMode`
    // (0 = pantalla completa). Maximizada no cuenta; sin el dato, tampoco.
    function isFullScreen(ipc: var): bool {
        if (typeof ipc.fullscreen === "number") return (ipc.fullscreen & 2) !== 0;
        return ipc.fullscreen === true && ipc.fullscreenMode === 0;
    }

    // Espacio que se ve en esa pantalla (cada monitor tiene el suyo).
    function desktopOn(screen: string): string {
        const monitor = Hyprland.monitors.values.find(m => m.name === screen);
        return String(monitor?.activeWorkspace?.id ?? "");
    }

    property list<var> windows: []
    property string lastWindows: ""
    onFreshChanged: updateWindows()
    function updateWindows(): void {
        const json = JSON.stringify(fresh);
        if (json === lastWindows) return;
        lastWindows = json;
        windows = fresh;
    }

    readonly property var captions: {
        const titles = {};
        for (const t of Hyprland.toplevels.values) titles[t.address] = t.title;
        return titles;
    }

    // Los popups se ocultan mientras dura la captura (ScreenCapture).
    readonly property bool screenshotOverlay: false
    // Terminó la captura (guardada, cancelada o con error).
    signal screenshotSettled()
    // Se recargó hyprland.conf (ver Compositor.configReloaded).
    signal configReloaded()

    function target(id: string): string {
        return "address:" + (id.startsWith("0x") ? id : "0x" + id);
    }

    // Con hyprland.lua (Hyprland 0.55+) `dispatch` recibe Lua (`hl.dsp…`) y
    // rechaza la sintaxis de siempre. `usingLua` no existe en Quickshell
    // viejos: ahí queda en false, que es lo correcto para esas versiones.
    readonly property bool lua: Hyprland.usingLua === true

    function dispatch(legacy: string, luaCode: string): void {
        Hyprland.dispatch(lua ? luaCode : legacy);
    }

    function find(id: string): var {
        return windows.find(w => w.id === id) ?? null;
    }

    function activate(id: string): void {
        const w = find(id);
        // Volver del espacio de "minimizadas" al espacio normal del monitor
        // enfocado (aunque haya uno especial abierto encima) antes de enfocarla.
        if (w?.minimized) {
            const workspace = Hyprland.focusedMonitor?.activeWorkspace?.id ?? Number(currentDesktop);
            const to = workspace > 0 ? workspace : 1;
            dispatch(`movetoworkspace ${to},${target(id)}`,
                `hl.dsp.window.move({ workspace = "${to}", window = "${target(id)}" })`);
        }
        dispatch(`focuswindow ${target(id)}`, `hl.dsp.focus({ window = "${target(id)}" })`);
    }

    // Una ventana ya minimizada puede seguir figurando como activa (si no
    // quedó otra para enfocar): en ese caso se restaura.
    function toggle(id: string): void {
        const w = find(id);
        if (id === activeWindow && !w?.minimized)
            dispatch(`movetoworkspacesilent ${minimizedWorkspace},${target(id)}`,
                `hl.dsp.window.move({ workspace = "${minimizedWorkspace}", window = "${target(id)}", follow = false })`);
        else activate(id);
    }

    function close(id: string): void {
        dispatch(`closewindow ${target(id)}`, `hl.dsp.window.close({ window = "${target(id)}" })`);
    }

    function switchDesktop(id: string): void {
        dispatch(`workspace ${id}`, `hl.dsp.focus({ workspace = "${id}" })`);
    }

    function stepDesktop(step: int): void {
        const index = desktops.findIndex(d => d.id === currentDesktop);
        // Sin escritorio actual conocido: ir al primero o al último.
        const next = index < 0 ? (step > 0 ? 0 : desktops.length - 1)
            : (index + step + desktops.length) % desktops.length;
        switchDesktop(desktops[next].id);
    }

    // Modos: region, fullscreen, window, monitor (ver services/ScreenCapture.qml).
    function screenshot(mode: string): void {
        if (ScreenCapture.busy || activeWindowProbe.running) return;
        if (mode === "window") activeWindowProbe.running = true;
        else ScreenCapture.start(mode, focusedScreen, null);
    }

    Connections {
        target: ScreenCapture
        function onFinished(): void { root.screenshotSettled(); }
    }

    // Posición de la ventana activa en el momento (lastIpcObject puede estar
    // viejo), pasada a coordenadas de su monitor.
    Process {
        id: activeWindowProbe
        command: ["hyprctl", "-j", "activewindow"]
        stdout: StdioCollector {
            onStreamFinished: {
                let target = null;
                try {
                    const w = JSON.parse(text);
                    const monitor = Hyprland.monitors.values.find(m => m.id === w.monitor);
                    if (monitor && w.at && w.size)
                        target = { screen: monitor.name, x: w.at[0] - monitor.x, y: w.at[1] - monitor.y,
                            width: w.size[0], height: w.size[1] };
                } catch (e) {}
                ScreenCapture.start("window", root.focusedScreen, target);
            }
        }
    }

    // `class`, `pinned` y `fullscreen` vienen de lastIpcObject, que se llena al
    // refrescar.
    Connections {
        target: Hyprland

        function onRawEvent(event): void {
            if (event.name === "configreloaded") root.configReloaded();
            else if (["openwindow", "pin", "fullscreen"].includes(event.name)) Hyprland.refreshToplevels();
            // Algunas apps definen su clase después de abrir la ventana: mientras
            // haya alguna sin appId, volver a preguntar al cambiar el foco.
            else if (event.name === "activewindowv2" && root.windows.some(w => w.appId === ""))
                Hyprland.refreshToplevels();
        }
    }

    Component.onCompleted: {
        // onFreshChanged no corre con el primer valor: copiar el actual (lo
        // mismo con el espacio).
        updateWindows();
        if (normalWorkspace > 0) lastNormalWorkspace = normalWorkspace;
        Hyprland.refreshToplevels();
    }
}
