pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Modelo del dock: apps fijadas + apps con ventanas abiertas, agrupadas.
// `dockIds` es una lista de strings estable (el appId de cada icono), así los
// delegados no se recrean cuando solo cambia, p. ej., el título de una ventana.
Singleton {
    id: root

    readonly property string separator: "__separator__"

    readonly property list<string> dockIds: {
        // Las fijadas que no están instaladas no se muestran (salvo que tengan
        // ventanas: entran con las abiertas). La lista guardada no se toca.
        const ids = Config.pinnedApps.filter(id => installedEntry(id) !== null);
        const known = new Set(ids.map(id => key(id)));
        const extra = [];
        for (const w of Compositor.windows) {
            const k = key(w.appId);
            if (!known.has(k) && !known.has(key(entryKey(w.appId)))) {
                known.add(k);
                extra.push(w.appId);
            }
        }
        return ids.length > 0 && extra.length > 0 ? [...ids, separator, ...extra] : [...ids, ...extra];
    }

    function key(id: string): string {
        return (id ?? "").toLowerCase().replace(/\.desktop$/, "");
    }

    // appId → app (o null). Buscarla no es gratis y se pide en cada cambio de
    // ventanas. byId no avisa los cambios: leer la lista arma un caché nuevo
    // (y recalcula a quien use `entry`) cuando cargan, se instalan o se sacan
    // aplicaciones.
    readonly property var entryCache: {
        DesktopEntries.applications.values;
        return new Map();
    }

    function entry(appId: string): DesktopEntry {
        const cache = entryCache;
        let found = cache.get(appId);
        if (found === undefined) {
            found = DesktopEntries.byId(appId) ?? DesktopEntries.heuristicLookup(appId) ?? null;
            cache.set(appId, found);
        }
        return found;
    }

    // El .desktop de una app fijada, o null si no está instalada. La búsqueda
    // aproximada solo vale si es la misma app con otro nombre ("firefox" →
    // "org.mozilla.firefox"); si no, puede devolver una distinta.
    function installedEntry(id: string): DesktopEntry {
        const found = entry(id);
        return found && (key(found.id) === key(id) || key(found.id).endsWith("." + key(id))) ? found : null;
    }

    // Id con el que está fijada la app de un icono del dock ("" si no está).
    function pinnedId(appId: string): string {
        const windows = windowsFor(appId);
        return Config.pinnedApps.find(id => key(id) === key(appId))
            ?? Config.pinnedApps.find(id => windows.some(w => matches(id, w))) ?? "";
    }

    // Id del .desktop que corresponde a un appId de ventana (si se encuentra).
    function entryKey(appId: string): string {
        return entry(appId)?.id ?? appId;
    }

    function matches(appId: string, window: var): bool {
        const k = key(appId);
        if (key(window.appId) === k || key(window.resourceClass) === k) return true;
        const e = entry(appId);
        return !!e && (key(e.startupClass) === key(window.resourceClass) || key(e.id) === key(window.appId));
    }

    function windowsFor(appId: string): list<var> {
        return Compositor.windows.filter(w => matches(appId, w));
    }

    function name(appId: string): string {
        return entry(appId)?.name || appId;
    }

    function icon(appId: string): string {
        return Icons.source(entry(appId)?.icon || appId);
    }

    function isPinned(appId: string): bool {
        return Config.pinnedApps.some(id => key(id) === key(appId));
    }

    function setPinned(appId: string, pinned: bool): void {
        const others = Config.pinnedApps.filter(id => key(id) !== key(appId));
        Config.pinnedApps = pinned ? [...others, appId] : others;
    }

    function launch(appId: string): void {
        const e = entry(appId);
        if (e) e.execute();
        else Quickshell.execDetached(["gtk-launch", appId]);
    }

    // Clic en un icono: abre la app, alterna su ventana o rota entre varias.
    function activate(appId: string): bool {
        const windows = windowsFor(appId);
        if (windows.length === 0) {
            launch(appId);
            return true; // se lanzó
        }
        if (windows.length === 1) {
            Compositor.toggle(windows[0].id);
            return false;
        }
        const current = windows.findIndex(w => w.id === Compositor.activeWindow);
        Compositor.activate(windows[(current + 1) % windows.length].id);
        return false;
    }
}
