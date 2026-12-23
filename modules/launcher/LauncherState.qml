import QtQuick
import "../../services"

// Estado del lanzador, igual para todos los estilos: qué se busca, qué se
// muestra, qué está elegido y qué hace cada tecla. La vista dice cuántas
// columnas usa y cuánto le entra en el inicio.
Item {
    id: root

    property string query: ""
    property string section: "home"
    readonly property bool searching: query.trim() !== ""
    readonly property bool home: !searching && section === "home"

    // Los fija la vista
    property int maxWindows: 4
    property int maxApps: 10
    property int windowColumns: 2
    property int appColumns: 5
    property bool hasSections: false

    readonly property var windows: home ? LauncherSearch.windowItems.slice(0, maxWindows) : []
    readonly property var apps: searching ? [] : home ? LauncherSearch.homeApps.slice(0, maxApps) : AppLauncher.appsIn(section).map(LauncherSearch.appItem)
    // Se calculan al escribir y no con un binding: si algo cambia mientras los
    // mirás (un título, un tema), la lista no se mueve abajo del cursor.
    property var results: []
    readonly property var items: searching ? results : [...windows, ...apps]
    readonly property var groups: searching ? [{ count: results.length, columns: 1 }]
        : [{ count: windows.length, columns: windowColumns }, { count: apps.length, columns: appColumns }].filter(g => g.count > 0)

    // En el inicio arranca en la primera app: con una ventana elegida, abrir
    // y dar Enter llevaría a donde ya estás.
    property int index: 0
    property int actionIndex: 0
    readonly property var current: items[Math.min(index, items.length - 1)] ?? null

    // Acción peligrosa a la espera de que la repitan.
    property string armed: ""

    signal closeRequested()

    onQueryChanged: {
        results = LauncherSearch.search(query);
        selectFirst();
    }
    onSectionChanged: selectFirst()
    onMaxWindowsChanged: selectFirst()

    function reset(): void {
        query = "";
        section = "home";
        selectFirst();
    }

    // Se calcula acá y no con `home`: al cambiar la búsqueda, ese binding
    // puede no haberse actualizado todavía.
    function selectFirst(): void {
        const atHome = query.trim() === "" && section === "home";
        select(atHome ? Math.min(maxWindows, LauncherSearch.windowItems.length) : 0);
    }

    function select(i: int): void {
        index = i;
        actionIndex = 0;
        armed = "";
    }

    function openSection(id: string): void {
        query = "";
        section = id;
    }

    function stepSection(step: int): void {
        const ids = ["home", ...AppLauncher.sections.map(s => s.id).filter(id => id !== "frequent")];
        openSection(ids[(ids.indexOf(section) + step + ids.length) % ids.length]);
    }

    // Flechas: dentro de un grupo por filas y columnas; al salir por arriba o
    // por abajo, al grupo de al lado en la misma altura del ancho.
    function move(dx: int, dy: int): void {
        if (items.length === 0) return;
        if (dx !== 0) return select((Math.min(index, items.length - 1) + dx + items.length) % items.length);
        let start = 0, g = 0;
        while (g < groups.length - 1 && index >= start + groups[g].count) start += groups[g++].count;
        const { count, columns } = groups[g];
        const local = Math.min(index - start, count - 1), column = local % columns, row = Math.floor(local / columns);
        const lastRow = Math.floor((count - 1) / columns);
        if (row + dy >= 0 && row + dy <= lastRow) return select(start + Math.min(count - 1, local + dy * columns));
        const next = (g + dy + groups.length) % groups.length, to = groups[next];
        let base = 0;
        for (let i = 0; i < next; i++) base += groups[i].count;
        const target = Math.min(to.columns - 1, Math.floor((column + 0.5) / columns * to.columns));
        const targetRow = dy > 0 ? 0 : Math.floor((to.count - 1) / to.columns);
        select(base + Math.min(to.count - 1, targetRow * to.columns + target));
    }

    function armKey(entry: var, i: int): string { return `${entry.key}#${i}`; }

    function run(entry: var, i: int): void {
        const action = entry?.actions[i];
        if (!action) return;
        if (action.confirm && armed !== armKey(entry, i)) {
            armed = armKey(entry, i);
            disarm.restart();
            return;
        }
        armed = "";
        if (action.afterClose) {
            later.action = action.run;
            later.interval = action.afterClose;
            closeRequested();
            later.restart();
            return;
        }
        // Antes de cerrar: el portapapeles necesita que la ventana tenga el foco.
        action.run();
        closeRequested();
    }

    Timer {
        id: disarm
        interval: 4000
        onTriggered: root.armed = ""
    }
    Timer {
        id: later
        property var action
        onTriggered: action()
    }

    // Teclas del buscador. Devuelve si la usó.
    function handleKey(event: var): bool {
        switch (event.key) {
        case Qt.Key_Escape:
            if (query !== "") query = "";
            else closeRequested();
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            run(current, actionIndex);
            return true;
        case Qt.Key_Up: move(0, -1); return true;
        case Qt.Key_Down: move(0, 1); return true;
        // Escribiendo, izquierda y derecha mueven el cursor del texto.
        case Qt.Key_Left: if (query !== "") return false; move(-1, 0); return true;
        case Qt.Key_Right: if (query !== "") return false; move(1, 0); return true;
        // Con resultados, Tab recorre las acciones; si no, las secciones.
        case Qt.Key_Tab:
        case Qt.Key_Backtab: {
            const step = event.key === Qt.Key_Tab ? 1 : -1;
            const n = current?.actions.length ?? 0;
            if (searching && n > 0) {
                actionIndex = (actionIndex + step + n) % n;
                armed = "";
            } else if (!searching && hasSections) stepSection(step);
            return true;
        }
        }
        return false;
    }
}
