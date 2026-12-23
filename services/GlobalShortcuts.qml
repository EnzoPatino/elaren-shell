import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Atajos globales de Elaren: Plasma los gestiona con el portal de Wayland;
// en Hyprland se instalan con `hyprctl` (conf o Lua) y cada tecla
// llama a `call shortcuts activate <id>` (ver scripts/global-shortcuts.py).
Scope {
    id: root

    property bool running: false
    property bool configurePending: false
    property string message: ""
    property var shortcuts: []
    property string capturingId: ""
    property string hyprlandMessage: ""

    // Catálogo de acciones propias de Elaren. Mantener las categorías acá
    // permite que la Configuración no termine como una lista interminable.
    readonly property list<var> catalogGroups: [
        {
            id: "capture", title: "Capturas", icon: "screenshot",
            actions: [
                { id: "screenshot-region", title: "Capturar región", icon: "crop_free", preferredTrigger: "Print" },
                { id: "screenshot-fullscreen", title: "Capturar pantalla completa", icon: "screenshot" },
                { id: "screenshot-window", title: "Capturar ventana activa", icon: "web_asset" },
                { id: "screenshot-monitor", title: "Capturar monitor", icon: "monitor" }
            ]
        },
        {
            id: "panels", title: "Paneles", icon: "dashboard",
            actions: [
                { id: "launcher", title: "Abrir el lanzador", icon: "apps", preferredTrigger: "LOGO+space" },
                { id: "bar-home", title: "Abrir Inicio", icon: "home" },
                { id: "bar-capture", title: "Abrir Captura", icon: "screenshot" },
                { id: "bar-music", title: "Abrir Música", icon: "music_note" },
                { id: "bar-system", title: "Abrir Recursos", icon: "monitoring" },
                { id: "bar-tray", title: "Abrir Bandeja", icon: "apps" },
                { id: "bar-weather", title: "Abrir Clima", icon: "partly_cloudy_day" },
                { id: "bar-calendar", title: "Abrir Calendario", icon: "calendar_month" },
                { id: "wallpapers", title: "Abrir Gestor de wallpapers", icon: "wallpaper", preferredTrigger: "LOGO+w" },
                { id: "settings", title: "Abrir Configuración", icon: "settings", preferredTrigger: "LOGO+comma" },
                { id: "bar-close", title: "Cerrar el panel abierto", icon: "close" }
            ]
        },
        {
            id: "desktop", title: "Escritorio y widgets", icon: "widgets",
            actions: [
                { id: "widgets-edit", title: "Editar widgets", icon: "widgets" },
                { id: "desktop-previous", title: "Escritorio anterior", icon: "arrow_back" },
                { id: "desktop-next", title: "Escritorio siguiente", icon: "arrow_forward" },
                { id: "visualizer-cycle", title: "Cambiar estilo del visualizador", icon: "graphic_eq" },
                { id: "visualizer-place", title: "Acomodar visualizador", icon: "open_with" }
            ]
        },
        {
            id: "media", title: "Audio y multimedia", icon: "volume_up",
            actions: [
                { id: "volume-up", title: "Subir volumen", icon: "volume_up" },
                { id: "volume-down", title: "Bajar volumen", icon: "volume_down" },
                { id: "volume-mute", title: "Silenciar o activar sonido", icon: "volume_off" },
                { id: "brightness-up", title: "Subir brillo", icon: "brightness_high" },
                { id: "brightness-down", title: "Bajar brillo", icon: "brightness_low" },
                { id: "media-toggle", title: "Reproducir o pausar", icon: "play_pause" },
                { id: "media-previous", title: "Pista anterior", icon: "skip_previous" },
                { id: "media-next", title: "Pista siguiente", icon: "skip_next" }
            ]
        },
        {
            id: "session", title: "Sesión", icon: "power_settings_new",
            actions: [
                { id: "gaming", title: "Alternar modo gaming", icon: "sports_esports", preferredTrigger: "LOGO+g" },
                { id: "caffeine", title: "Mantener la pantalla encendida", icon: "coffee" },
                { id: "lock", title: "Bloquear la sesión", icon: "lock" }
            ]
        }
    ]
    readonly property var portalActions: {
        const actions = [];
        for (const group of catalogGroups) {
            for (const action of group.actions) {
                actions.push([action.id, action.portalDescription ?? action.title, action.preferredTrigger ?? ""]);
            }
        }
        return actions;
    }

    function beginCapture(id: string): void {
        capturingId = id;
        hyprlandMessage = "Presioná la combinación (con Super, Ctrl, Alt o Shift; Impr Pant, Pausa y F1–F35 pueden ir solas). Esc cancela.";
    }

    function cancelCapture(): void {
        capturingId = "";
        hyprlandMessage = "";
    }

    function keyName(key: int): string {
        if (key >= Qt.Key_A && key <= Qt.Key_Z) return String.fromCharCode(key);
        if (key >= Qt.Key_0 && key <= Qt.Key_9) return String.fromCharCode(key);
        if (key >= Qt.Key_F1 && key <= Qt.Key_F35) return `F${key - Qt.Key_F1 + 1}`;
        switch (key) {
        case Qt.Key_Space: return "SPACE";
        case Qt.Key_Return: return "RETURN";
        case Qt.Key_Enter: return "KP_ENTER";
        case Qt.Key_Escape: return "ESCAPE";
        case Qt.Key_Tab: return "TAB";
        case Qt.Key_Backspace: return "BACKSPACE";
        case Qt.Key_Delete: return "DELETE";
        case Qt.Key_Insert: return "INSERT";
        case Qt.Key_Home: return "HOME";
        case Qt.Key_End: return "END";
        case Qt.Key_PageUp: return "PAGEUP";
        case Qt.Key_PageDown: return "PAGEDOWN";
        case Qt.Key_Left: return "LEFT";
        case Qt.Key_Right: return "RIGHT";
        case Qt.Key_Up: return "UP";
        case Qt.Key_Down: return "DOWN";
        case Qt.Key_Print: return "PRINT";
        case Qt.Key_Pause: return "PAUSE";
        case Qt.Key_Comma: return "COMMA";
        case Qt.Key_Period: return "PERIOD";
        case Qt.Key_Minus: return "MINUS";
        case Qt.Key_Equal: return "EQUAL";
        case Qt.Key_Slash: return "SLASH";
        default: return "";
        }
    }

    function captureKey(key: int, modifiers: var): void {
        if (!capturingId) return;
        if (key === Qt.Key_Escape) {
            cancelCapture();
            return;
        }
        // Un modificador solo todavía no es la combinación: esperar la tecla.
        if ([Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr, Qt.Key_Meta,
             Qt.Key_Super_L, Qt.Key_Super_R].includes(key)) return;
        const keys = [];
        if (modifiers & Qt.MetaModifier) keys.push("SUPER");
        if (modifiers & Qt.ControlModifier) keys.push("CTRL");
        if (modifiers & Qt.AltModifier) keys.push("ALT");
        if (modifiers & Qt.ShiftModifier) keys.push("SHIFT");
        const pressed = keyName(key);
        if (!pressed) {
            hyprlandMessage = "Esa tecla todavía no se puede asignar.";
            return;
        }
        // Impr Pant, Pausa y las F se pueden usar solas; el resto pisaría la
        // escritura normal.
        if (keys.length === 0 && !/^(PRINT|PAUSE|F\d+)$/.test(pressed)) {
            hyprlandMessage = "Usá al menos una tecla modificadora, como Super o Ctrl (Impr Pant, Pausa y F1–F35 pueden ir solas).";
            return;
        }
        keys.push(pressed);
        assign(capturingId, keys.join("+"));
    }

    function bindingFor(id: string): string {
        return Config.shortcutBindings?.[id] ?? "";
    }

    function assign(id: string, trigger: string): void {
        const bindings = Object.assign({}, Config.shortcutBindings ?? {});
        const duplicate = Object.keys(bindings).find(other => other !== id && bindings[other] === trigger);
        if (duplicate) {
            hyprlandMessage = `Ese atajo ya está asignado a ${actionTitle(duplicate)}.`;
            return;
        }
        bindings[id] = trigger;
        Config.shortcutBindings = bindings;
        capturingId = "";
    }

    function actionTitle(id: string): string {
        for (const group of catalogGroups) {
            const action = group.actions.find(item => item.id === id);
            if (action) return action.title;
        }
        return id;
    }

    function remove(id: string): void {
        const bindings = Object.assign({}, Config.shortcutBindings ?? {});
        delete bindings[id];
        Config.shortcutBindings = bindings;
    }

    // Comando que Hyprland corre con cada atajo (se le suma el id).
    readonly property string hyprlandCommand:
        `qs ipc -p '${Quickshell.shellPath("shell.qml").replace(/'/g, "'\\''")}' call shortcuts activate`

    function applyHyprlandBindings(): void {
        if (!Compositor.hyprland) return;
        if (!running) {
            hyprlandMessage = "Esperando al ayudante de atajos…";
            return;
        }
        const bindings = [];
        const saved = Config.shortcutBindings ?? {};
        for (const id of Object.keys(saved)) {
            if (saved[id]) bindings.push([id, saved[id]]);
        }
        bridge.write(JSON.stringify({ cmd: "apply-hyprland", bindings, command: hyprlandCommand }) + "\n");
    }

    // Recargar la configuración de Hyprland borra los binds puestos por hyprctl.
    Connections {
        target: Compositor
        function onConfigReloaded(): void { root.applyHyprlandBindings(); }
    }
    // Config lee settings.json después de arrancar (y el ayudante puede estar
    // listo antes): aplicar también cuando llegan o cambian las combinaciones,
    // sea desde este panel o editando el archivo.
    Connections {
        target: Config
        function onShortcutBindingsChanged(): void { root.applyHyprlandBindings(); }
    }

    function start(): void {
        bridge.running = true;
    }

    function configure(): void {
        if (!running) {
            configurePending = true;
            start();
        } else {
            bridge.write(JSON.stringify({
                cmd: "configure",
                actions: portalActions,
                registerOnly: Compositor.hyprland
            }) + "\n");
        }
    }

    function handle(data: string): void {
        try {
            const event = JSON.parse(data);
            if (event.type === "ready" || event.type === "changed") {
                running = true;
                shortcuts = event.shortcuts ?? shortcuts;
                message = "";
                restart.stop();
                if (Compositor.hyprland) {
                    configurePending = false;
                    if (event.type === "ready") applyHyprlandBindings();
                    return;
                }
                if (configurePending) {
                    configurePending = false;
                    configure();
                }
            } else if (event.type === "error") {
                message = event.message;
                console.warn("global-shortcuts:", event.message);
            } else if (event.type === "status") {
                message = event.message;
            } else if (event.type === "hyprland-status") {
                hyprlandMessage = event.message;
            } else if (event.type === "activated") {
                trigger(event.id);
            }
        } catch (error) {
            console.warn("global-shortcuts:", error, data);
        }
    }

    function trigger(id: string): void {
        switch (id) {
        case "launcher": AppLauncher.toggle(); break;
        case "wallpapers": WallpaperCarousel.toggle(); break;
        case "screenshot-region": Compositor.screenshot("region"); break;
        case "screenshot-fullscreen": Compositor.screenshot("fullscreen"); break;
        case "screenshot-window": Compositor.screenshot("window"); break;
        case "screenshot-monitor": Compositor.screenshot("monitor"); break;
        case "bar-home": BarControl.openRequested("home", false); break;
        case "bar-capture": BarControl.openRequested("capture", false); break;
        case "bar-music": BarControl.openRequested("music", false); break;
        case "bar-system": BarControl.openRequested("system", false); break;
        case "bar-tray": BarControl.openRequested("tray", false); break;
        case "bar-weather": BarControl.openRequested("weather", false); break;
        case "bar-calendar": BarControl.openRequested("calendar", false); break;
        case "bar-close": BarControl.closeRequested(); break;
        case "widgets-edit": WidgetEditor.toggle(); break;
        case "desktop-previous": Workspaces.cycle(-1); break;
        case "desktop-next": Workspaces.cycle(1); break;
        case "visualizer-cycle": Visualizer.cycleStyle(); break;
        case "visualizer-place":
            if (!Visualizer.placing) Config.visualizerEnabled = true;
            Visualizer.placing = !Visualizer.placing;
            break;
        case "volume-up": Audio.changeVolume(0.05); break;
        case "volume-down": Audio.changeVolume(-0.05); break;
        case "volume-mute": Audio.toggleMute(); break;
        case "brightness-up": Brightness.change(0.05); break;
        case "brightness-down": Brightness.change(-0.05); break;
        case "media-toggle": Media.togglePlaying(); break;
        case "media-previous": Media.previous(); break;
        case "media-next": Media.next(); break;
        case "gaming": GameMode.toggle(); break;
        case "caffeine": Caffeine.toggle(); break;
        case "lock": Power.run("lock"); break;
        case "settings": Settings.toggle(); break;
        default: console.warn("global-shortcuts: acción desconocida", id);
        }
    }

    IpcHandler {
        target: "shortcuts"
        function configure(): void {
            if (Compositor.hyprland) Settings.show("shortcuts");
            else root.configure();
        }
        // Lo llaman los atajos instalados en Hyprland; sirve también a mano:
        //   qs ipc -p <ruta>/shell.qml call shortcuts activate wallpapers
        function activate(id: string): void { root.trigger(id); }
    }

    Process {
        id: bridge
        command: ["python3", Quickshell.shellPath("scripts/global-shortcuts.py")]
        running: true
        stdinEnabled: true
        stdout: SplitParser { onRead: data => root.handle(data) }
        stderr: SplitParser { onRead: data => console.warn("global-shortcuts:", data) }
        onExited: code => {
            root.running = false;
            if (root.message === "") root.message = Compositor.hyprland
                ? "No se pudo iniciar el ayudante de atajos de Hyprland"
                : "No se pudo conectar con el portal de atajos de Wayland";
            console.warn("global-shortcuts: el helper terminó con código", code);
            restart.start();
        }
    }

    Timer {
        id: restart
        interval: 3000
        onTriggered: bridge.running = true
    }
}
