pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../config"

// Espectro de audio en tiempo real con cava (si está instalado).
//
// Solo corre mientras alguna vista lo pide (`users`), así no gasta CPU con
// los paneles cerrados. Sin cava, `available` es false y la interfaz usa el
// nivel de pico de PipeWire como respaldo.
Singleton {
    id: root

    readonly property int barCount: Math.max(8, Math.min(128, Config.visualizerBars))
    property bool available: false
    // Las listas del espectro son arrays de JS (`var`): se leen en cada cuadro
    // y una `list<real>` se copia entera en cada acceso. Se reemplazan, nunca
    // se modifican en el lugar.
    property var bars: []

    // Quién necesita datos ahora. La pestaña Música se destruye al cerrar la
    // isla y hay una isla por pantalla, así que cada vista abierta se anota en
    // una lista (no en un contador: las recargas en caliente destruyen las
    // vistas viejas después de crear el servicio nuevo y desarmaban la cuenta;
    // sacar de la lista algo que no está no hace nada).
    property var popupViews: []
    readonly property bool popupActive: popupViews.length > 0
    function setPopup(view: var, wanted: bool): void {
        const next = popupViews.filter(v => v !== view);
        if (wanted) next.push(view);
        popupViews = next;
    }
    // Pantalla de bloqueo de Hyprland: despierta y con música sonando.
    property bool lockActive: false
    // El visualizador de escritorio solo se muestra con música sonando (o
    // mientras se lo acomoda con el ratón, con un espectro de demostración).
    // Con la sesión bloqueada el escritorio no se ve: no lo cuenta.
    readonly property bool desktopActive: Config.visualizerEnabled && !GameMode.active && !SessionLock.locked
        && (Media.playing || arranging)

    // Modo "acomodar": el visualizador se puede arrastrar, estirar y girar.
    property bool placing: false
    onPlacingChanged: if (placing) WidgetEditor.done()
    Connections {
        target: WidgetEditor
        function onEditingChanged() { if (WidgetEditor.editing) root.placing = false; }
    }
    // Acomodándolo solo a él o junto con los widgets.
    readonly property bool arranging: placing || WidgetEditor.editing
    // Sin música, mientras se lo acomoda se muestra una animación de demo.
    readonly property bool demo: arranging && !Media.playing
    // Reloj "Sol" del escritorio: sus rayos laten con la música. Se calcula
    // acá porque el widget se destruye al apagarlo o al entrar en modo gaming.
    readonly property bool clockActive: Config.widgetClockEnabled && Config.widgetClockStyle === "sun"
        && Media.playing && !SessionLock.locked && !GameMode.active
    // Vistas previas del selector de estilos de Configuración, con música.
    property bool previewActive: false
    // Pestaña Música abierta con la música en pausa, sin nadie más mirando:
    // las barras caen (`fade` de 1 a 0) y recién entonces se frena todo.
    readonly property bool windingDown: popupActive && !Media.playing
        && !(desktopActive || lockActive || clockActive || previewActive)
    property real fade: 1
    property bool settled: false
    onWindingDownChanged: if (!windingDown) {
        settled = false;
        fade = 1;
    }
    readonly property bool users: (popupActive && !settled) || desktopActive || lockActive || clockActive || previewActive

    // ── Espectro para cualquier vista ─────────────────────────────────────
    // Barras reales de cava; sin cava, barras sintetizadas a partir del nivel
    // de pico real de la salida (en silencio quedan en cero).
    readonly property bool realSpectrum: available && bars.length === barCount && !demo
    readonly property var spectrum: realSpectrum ? bars : synthetic
    property var synthetic: []
    // Nivel general suavizado (0..1), útil para halos y opacidades.
    property real level: 0

    // Estilo del visualizador de escritorio (ver SpectrumView).
    // Se puede cambiar en caliente: qs ipc -p <ruta>/shell.qml call visualizer cycle
    readonly property list<string> styles: ["wave", "mirror", "silk", "stems", "pills", "aurora", "ridges", "ring"]
    // Un estilo que ya no existe (barras, bloques, línea) pasa a la onda.
    readonly property string style: styles.includes(Config.visualizerStyle) ? Config.visualizerStyle : "wave"
    // El anillo ocupa un cuadrado: su tamaño sale de la altura elegida, no del
    // largo, así volver a otro estilo lo deja como estaba.
    readonly property bool round: style === "ring"
    readonly property real ringRatio: 1.6
    readonly property int ringSize: Math.round(Config.visualizerHeight * ringRatio)

    function cycleStyle(): void {
        Config.visualizerStyle = styles[(styles.indexOf(style) + 1) % styles.length];
    }

    IpcHandler {
        target: "visualizer"

        // Se guarda en la configuración (persiste).
        function cycle(): void { root.cycleStyle(); }
        function setStyle(style: string): void {
            if (root.styles.includes(style)) Config.visualizerStyle = style;
        }
        // Acomodar con el ratón (arrastrar, rueda = largo, clic derecho = girar)
        function place(): void {
            Config.visualizerEnabled = true;
            root.placing = true;
        }
        function done(): void { root.placing = false; }
        // "up" | "down" | "left" | "right"
        function setDirection(direction: string): void {
            if (["up", "down", "left", "right"].includes(direction)) Config.visualizerDirection = direction;
        }
    }

    PwNodePeakMonitor {
        id: peaks
        node: Pipewire.defaultAudioSink
        enabled: root.users
    }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    // Espectro suavizado para dibujar (ataque rápido, caída suave) y
    // "tapitas" que caen despacio, como en los visualizadores clásicos.
    property var display: []
    property var caps: []

    // Cuánto avanzar en `dt` segundos un suavizado que a 60 cuadros por
    // segundo avanza `factor` por cuadro.
    function ease(factor: real, dt: real): real {
        return 1 - Math.pow(1 - factor, dt * 60);
    }

    function smooth(dt: real): void {
        const target = spectrum;
        const prev = display;
        const prevCaps = caps;
        const attack = ease(0.55, dt);
        const release = ease(0.18, dt);
        const gain = Config.visualizerGain;
        const n = barCount;
        const fall = dt * 0.35;
        const next = new Array(n);
        const nextCaps = new Array(n);
        for (let i = 0; i < n; i++) {
            const t = Math.min(1, (target[i] ?? 0) * gain) * fade;
            const v = prev[i] ?? 0;
            const value = v + (t - v) * (t > v ? attack : release);
            next[i] = value;
            const cap = prevCaps[i] ?? 0;
            nextCaps[i] = value >= cap ? value : Math.max(value, cap - fall);
        }
        display = next;
        caps = nextCaps;
    }

    function settle(): void {
        const zeros = new Array(barCount).fill(0);
        display = zeros;
        caps = zeros;
        synthetic = zeros;
        level = 0;
        settled = true;
    }

    property real clock: 0
    FrameAnimation {
        // En monitores de más de 60 Hz se calcula igual 60 veces por segundo.
        property real due: 0
        property real elapsed: 0

        running: root.users
        onRunningChanged: {
            due = 0;
            elapsed = 0;
        }
        onTriggered: {
            due += frameTime;
            elapsed += frameTime;
            // El margen evita saltear cuadros a 60 Hz por su irregularidad.
            if (due < 1 / 60 - 0.002) return;
            due = Math.min(due - 1 / 60, 1 / 60);
            const dt = elapsed;
            elapsed = 0;
            root.clock += dt;
            if (root.windingDown) root.fade = Math.max(0, root.fade - dt / 0.4);
            root.smooth(dt);
            const peak = root.demo ? 0.6 : Math.min(1, peaks.peak * 1.4) * root.fade;
            root.level += (peak - root.level) * root.ease(peak > root.level ? 0.45 : 0.07, dt);
            if (root.windingDown && root.fade === 0
                    && Math.max(root.level, ...root.display, ...root.caps) < 0.005) {
                root.settle();
                return;
            }
            if (root.realSpectrum) return;
            const n = root.barCount;
            const t = root.clock;
            const level = root.demo ? 0.55 + 0.25 * Math.abs(Math.sin(t * 1.7)) : root.level;
            const out = new Array(n);
            for (let i = 0; i < n; i++) {
                // Forma de "montaña" (graves y medios más altos) modulada por
                // ondas de distinta frecuencia para que no se vea estático.
                const x = i / (n - 1);
                const shape = 0.3 + 0.7 * Math.pow(Math.sin(Math.PI * (0.15 + 0.85 * x)), 1.5);
                // Suma de ondas lentas con fase continua: barras vecinas se
                // parecen (como en un espectro real) y el conjunto "viaja".
                const wave = 0.55 + 0.45 * (0.5 * Math.sin(t * 2.1 + i * 0.35)
                    + 0.3 * Math.sin(t * 3.7 - i * 0.62)
                    + 0.2 * Math.sin(t * 6.3 + i * 1.1));
                out[i] = level * shape * wave;
            }
            root.synthetic = out;
        }
    }

    readonly property string config: `
[general]
bars = ${barCount}
framerate = 60
autosens = 1

[input]
method = pipewire
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
bar_delimiter = 59
frame_delimiter = 10

[smoothing]
noise_reduction = 0.7
`

    Process {
        running: true
        command: ["sh", "-c", "command -v cava"]
        onExited: code => root.available = code === 0
    }

    // cava lee la configuración al arrancar: si cambia (p. ej. la cantidad de
    // barras), se reinicia.
    onConfigChanged: if (cava.running) {
        cavaPaused = true;
        cavaRestart.restart();
    }
    property bool cavaPaused: false
    Timer {
        id: cavaRestart
        interval: 150
        onTriggered: root.cavaPaused = false
    }

    Process {
        id: cava

        running: root.available && root.users && !root.cavaPaused
        command: ["sh", "-c",
            'conf="${XDG_RUNTIME_DIR:-/tmp}/elaren-cava.conf"; printf "%s" "$1" > "$conf"; exec cava -p "$conf"',
            "sh", root.config]

        stdout: SplitParser {
            onRead: line => {
                const values = line.split(";");
                const out = [];
                for (let i = 0; i < root.barCount; i++) out.push((parseInt(values[i]) || 0) / 1000 * root.fade);
                root.bars = out;
            }
        }

        onRunningChanged: if (!running) root.bars = []
    }
}
