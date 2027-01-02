pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Estado y lógica del lanzador de aplicaciones: catálogo agrupado en secciones,
// búsqueda con ranking y registro de las apps más usadas.
//
// Abrir/cerrar desde fuera (p. ej. un atajo de teclado):
//   qs ipc -p <ruta>/shell.qml call launcher toggle
Singleton {
    id: root

    property bool open: false

    // Pantalla donde se abrió. Se fija al abrir: no salta de monitor mientras
    // se usa.
    property string screenName: ""

    // Sin pantalla explícita (atajo o IPC) se abre en la del puntero: primero
    // se le pregunta al compositor (en Plasma, a KWin, que tarda unos
    // milisegundos). Si no contesta a tiempo, se abre igual en la primera.
    property bool asking: false

    function toggle(screen = ""): void { open || asking ? hide() : show(screen); }
    function show(screen = ""): void {
        if (open || asking) return;
        asking = true;
        if (screen) {
            reveal(screen);
            return;
        }
        answerTimeout.restart();
        Compositor.queryFocusedScreen();
    }
    function reveal(name: string): void {
        if (!asking) return;
        asking = false;
        answerTimeout.stop();
        const target = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
        screenName = target?.name ?? "";
        open = true;
    }
    function hide(): void {
        asking = false;
        answerTimeout.stop();
        open = false;
    }

    Connections {
        target: Compositor
        function onFocusedScreenAnswered(name: string): void { root.reveal(name); }
    }
    Timer {
        id: answerTimeout
        interval: 400
        onTriggered: root.reveal("")
    }

    IpcHandler {
        target: "launcher"

        // (no se llaman show/hide porque chocan con subcomandos de `qs ipc`)
        function toggle(): void { root.toggle(); }
        function open(): void { root.show(); }
        function close(): void { root.hide(); }
    }

    // ── Secciones ─────────────────────────────────────────────────────────
    // `categories`: categorías freedesktop que caen en la sección (la primera
    // sección que coincide gana, por eso Juegos va antes que el resto).
    readonly property list<var> sectionDefs: [
        { id: "all", name: "Todas", icon: "apps" },
        { id: "frequent", name: "Frecuentes", icon: "history" },
        { id: "games", name: "Juegos", icon: "sports_esports", categories: ["Game"] },
        { id: "internet", name: "Internet", icon: "language", categories: ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging"] },
        { id: "media", name: "Multimedia", icon: "play_circle", categories: ["AudioVideo", "Audio", "Video", "Player", "Music"] },
        { id: "graphics", name: "Gráficos", icon: "palette", categories: ["Graphics", "Photography", "2DGraphics", "3DGraphics", "RasterGraphics", "VectorGraphics"] },
        { id: "dev", name: "Desarrollo", icon: "code", categories: ["Development", "IDE", "TextEditor"] },
        { id: "office", name: "Oficina", icon: "description", categories: ["Office", "Education", "Science", "Documentation"] },
        { id: "system", name: "Sistema", icon: "tune", categories: ["System", "Settings", "TerminalEmulator", "Monitor", "PackageManager"] },
        { id: "utilities", name: "Utilidades", icon: "construction", categories: ["Utility", "Accessories", "FileManager", "Archiving", "Viewer"] },
        { id: "other", name: "Otras", icon: "category" }
    ]

    readonly property list<var> apps: [...DesktopEntries.applications.values]
        .filter(app => !app.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    function sectionOf(app: var): string {
        const cats = app.categories ?? [];
        for (const section of sectionDefs) {
            if (section.categories && section.categories.some(c => cats.includes(c))) return section.id;
        }
        return "other";
    }

    // Mapa id de sección → apps, recalculado solo cuando cambia el catálogo.
    readonly property var bySection: {
        const map = {};
        for (const section of sectionDefs) map[section.id] = [];
        map.all = apps;
        for (const app of apps) map[sectionOf(app)].push(app);
        return map;
    }

    readonly property list<var> frequent: apps
        .filter(app => launchCount(app) > 0)
        .sort((a, b) => launchCount(b) - launchCount(a))
        .slice(0, 18)

    // Secciones con contenido (para la barra lateral).
    readonly property list<var> sections: sectionDefs
        .map(s => ({ id: s.id, name: s.name, icon: s.icon, count: appsIn(s.id).length }))
        .filter(s => s.id === "all" || s.count > 0)

    function appsIn(sectionId: string): list<var> {
        if (sectionId === "frequent") return frequent;
        return bySection[sectionId] ?? [];
    }

    // ── Búsqueda ──────────────────────────────────────────────────────────
    function normalize(text: string): string {
        return (text ?? "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
    }

    // ¿Las letras de `query` aparecen en orden dentro de `text`? (p. ej. "ffx" → "Firefox")
    function isSubsequence(query: string, text: string): bool {
        let i = 0;
        for (const ch of text) {
            if (ch === query[i]) i++;
            if (i === query.length) return true;
        }
        return false;
    }

    // Un texto listo para buscar: sin tildes y partido en palabras. `extra`:
    // otras palabras por las que también se lo puede encontrar.
    function prepare(text: string, extra: var): var {
        const name = normalize(text);
        const others = extra.map(normalize);
        return { name, words: name.split(/[\s\-_.]+/), others, otherWords: [].concat(...others.map(t => t.split(/[\s\-_.;,]+/))) };
    }

    // Cuánto coincide un texto ya preparado con la búsqueda (0 = nada).
    function matchScore(text: var, query: string): real {
        if (text.name === query) return 100;
        if (text.name.startsWith(query)) return 80;
        if (text.words.some(w => w.startsWith(query))) return 65;
        if (text.name.includes(query)) return 50;
        if (text.otherWords.some(w => w.startsWith(query))) return 35;
        if (query.length >= 4 && text.others.some(t => t.includes(query))) return 25;
        return 0;
    }

    function textScore(text: string, extra: var, query: string): real {
        return matchScore(prepare(text, extra), query);
    }

    function prepareApp(app: var): var {
        return prepare(app.name, [app.genericName, app.comment, app.id, ...(app.keywords ?? [])]);
    }

    // id → textos de cada app, preparados una vez y no en cada tecla.
    readonly property var preparedApps: new Map(apps.map(app => [app.id, prepareApp(app)]))

    function score(app: var, query: string): real {
        const text = preparedApps.get(app.id) ?? prepareApp(app);
        let best = matchScore(text, query);
        if (best === 0 && query.length >= 2 && isSubsequence(query, text.name)) best = 15;
        // Las apps que más usás suben un poco en el ranking.
        return best > 0 ? best + Math.min(10, launchCount(app)) : 0;
    }

    function search(query: string): list<var> {
        const q = normalize(query.trim());
        if (!q) return apps;
        return apps
            .map(app => ({ app, score: score(app, q) }))
            .filter(r => r.score > 0)
            .sort((a, b) => b.score - a.score || a.app.name.localeCompare(b.app.name))
            .map(r => r.app);
    }

    // ── Lanzar y recordar ─────────────────────────────────────────────────
    function launchCount(app: var): int {
        return store.launches[app.id] ?? 0;
    }

    function launch(app: var): void {
        if (!app) return;
        const counts = Object.assign({}, store.launches);
        counts[app.id] = (counts[app.id] ?? 0) + 1;
        store.launches = counts;
        app.execute();
        hide();
    }

    readonly property string stateDir: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/elaren`

    Process {
        running: true
        command: ["mkdir", "-p", root.stateDir]
        onExited: storeFile.path = `${root.stateDir}/launcher.json`
    }

    // Se asigna la ruta recién cuando existe la carpeta; si el archivo no
    // existe todavía, se crea vacío.
    FileView {
        id: storeFile
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter(); }

        JsonAdapter {
            id: store
            property var launches: ({})
        }
    }
}
