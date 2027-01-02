pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Letra del tema actual (LRCLIB, vía scripts/lyrics.py, con caché local).
//
// Se busca solo cuando alguien la pide, para no hacer consultas por cada
// tema que suena con los paneles cerrados: la pestaña Letra de la isla
// (`popupWanted`, ver setPopup) o el widget de escritorio en modo letra.
Singleton {
    id: root

    // Vistas de la pestaña Letra abiertas (una isla por pantalla): ver
    // Visualizer.popupViews.
    property var popupViews: []
    readonly property bool popupWanted: popupViews.length > 0
    function setPopup(view: var, wanted: bool): void {
        const next = popupViews.filter(v => v !== view);
        if (wanted) next.push(view);
        popupViews = next;
    }
    readonly property bool desktopWanted: Config.widgetMediaEnabled && Config.widgetMediaMode === "lyrics"
        && !GameMode.active
    // Estos estilos avanzan dentro del verso: necesitan la posición más seguido.
    readonly property bool smooth: desktopWanted && ["karaoke", "typewriter"].includes(Config.widgetLyricsStyle)
    readonly property bool wanted: popupWanted || desktopWanted

    // "idle" | "loading" | "found" | "none" | "error" (red o servidor)
    property string status: "idle"
    property bool synced: false
    property list<var> lines: []

    readonly property string trackKey: Media.available ? `${Media.title}|${Media.artist}` : ""
    property string loadedKey: ""

    // Posición interpolada: MPRIS publica la posición a saltos; entre medio
    // se avanza con el reloj para que la línea activa cambie a tiempo.
    property real basePosition: 0
    property real baseTime: 0
    property real now: 0
    readonly property real position: Media.playing ? basePosition + (now - baseTime) / 1000 : basePosition

    Connections {
        target: Media
        function onPositionChanged() {
            root.basePosition = Media.position;
            root.baseTime = Date.now();
            root.now = root.baseTime;
        }
    }

    Timer {
        interval: root.smooth ? 33 : 100
        repeat: true
        running: root.wanted && root.synced && Media.playing
        onTriggered: root.now = Date.now()
    }

    // Cada línea entra un poquito antes, para leerla a tiempo.
    readonly property real lead: 0.15

    // Índice de la línea que está sonando (-1 antes de la primera).
    readonly property int currentIndex: {
        if (!synced) return -1;
        let index = -1;
        for (let i = 0; i < lines.length; i++) {
            if (lines[i].time <= position + lead) index = i;
            else break;
        }
        return index;
    }

    // Segundos que lleva la línea que suena, y los que faltan desde que empezó
    // hasta la siguiente (o hasta el final del tema).
    readonly property real lineElapsed: currentIndex < 0 ? 0 : Math.max(0, position + lead - lines[currentIndex].time)
    readonly property real lineDuration: {
        if (currentIndex < 0) return 0;
        const end = lines[currentIndex + 1]?.time ?? Media.duration;
        return Math.max(0.1, end - lines[currentIndex].time);
    }

    // Tema de la búsqueda en curso. Cambiar de tema mientras corre no la
    // corta: su resultado se descarta al llegar y recién entonces se busca
    // el tema pendiente, así una respuesta tardía no pisa la letra actual.
    property string fetchKey: ""
    property bool fetching: false
    property bool fetchOutputDone: false
    property bool fetchExited: false

    function load(): void {
        // Tras un error se vuelve a buscar aunque sea el mismo tema.
        if (!wanted || !trackKey || (trackKey === loadedKey && status !== "error")) return;
        loadedKey = trackKey;
        status = "loading";
        lines = [];
        synced = false;
        if (!fetching) start();
    }

    function start(): void {
        // El pedido pendiente pudo quedar viejo mientras esperaba.
        if (!wanted || !loadedKey || loadedKey !== trackKey) {
            loadedKey = "";
            fetching = false;
            return;
        }
        fetching = true;
        fetchKey = loadedKey;
        fetchOutputDone = false;
        fetchExited = false;
        fetcher.command = ["python3", Quickshell.shellPath("scripts/lyrics.py"),
            Media.title, Media.artist, Media.album, String(Math.round(Media.duration))];
        fetcher.running = true;
    }

    // Se espera la salida y el fin del proceso (en cualquier orden) antes de
    // lanzar otra búsqueda, para no mezclar la salida de dos procesos.
    function finish(): void {
        if (!fetchOutputDone || !fetchExited) return;
        if (loadedKey && loadedKey !== fetchKey) Qt.callLater(start);
        else fetching = false;
    }

    onWantedChanged: load()
    onTrackKeyChanged: {
        retries = 0;
        load();
    }

    // Reintento del tema actual mientras alguna vista lo pida. Se llama a
    // start() y no a load() para no parpadear con "Buscando la letra…".
    // Cada vez más espaciado (20 s, 1 min y después cada 5 min), para no
    // insistir sin conexión.
    readonly property list<int> retryDelays: [20000, 60000, 300000]
    property int retries: 0

    Timer {
        interval: root.retryDelays[Math.min(root.retries, root.retryDelays.length - 1)]
        repeat: true
        running: root.wanted && root.status === "error" && !root.fetching
            && root.trackKey !== "" && root.loadedKey === root.trackKey
        onTriggered: {
            root.retries++;
            root.start();
        }
    }

    Process {
        id: fetcher

        stdout: StdioCollector {
            onStreamFinished: {
                if (root.fetchKey === root.loadedKey) {
                    try {
                        const result = JSON.parse(text);
                        root.synced = result.synced;
                        root.lines = result.lines;
                        root.status = result.lines.length > 0 ? "found" : result.error ? "error" : "none";
                        if (root.status !== "error") root.retries = 0;
                    } catch (e) {
                        root.status = "error";
                    }
                }
                root.fetchOutputDone = true;
                root.finish();
            }
        }

        onExited: code => {
            if (code !== 0 && root.fetchKey === root.loadedKey) {
                root.status = "error";
            }
            root.fetchExited = true;
            root.finish();
        }
    }
}
