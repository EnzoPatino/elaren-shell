pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Lo que el lanzador sabe hacer además de abrir apps: ventanas abiertas,
// cuentas, volumen y brillo, acciones y ajustes de Elaren, energía y la web.
// Todo sale como una lista de elementos con la misma forma:
//   { key, name, kind, detail, app | glyph, level, actions }
//   app: nombre del ícono · glyph: ícono de Material · level: 0..1 o -1
//   actions: [{ label, run, confirm, danger, afterClose }] — la primera es la
//   de Enter. `confirm` pide repetirla; `afterClose`: ms a esperar después de cerrar
//   el lanzador.
//   windowId: el detalle es el título de esa ventana (ver `detailOf`).
Singleton {
    id: root

    // Hyprland no enfoca una ventana mientras el lanzador tiene el teclado: se
    // le pide recién cuando lo soltó.
    readonly property int focusDelay: 120
    // Hasta que termina la animación de salida, para no aparecer en la captura.
    readonly property int captureDelay: 350

    function item(fields: var): var {
        return Object.assign({ detail: "", app: "", glyph: "", level: -1, windowId: "", actions: [] }, fields);
    }

    // ── Apps y ventanas ───────────────────────────────────────────────────
    // id del .desktop → sus ventanas
    readonly property var windowsByApp: {
        const map = {};
        for (const w of Compositor.windows) {
            const id = entryOf(w)?.id ?? "";
            if (id) (map[id] = map[id] ?? []).push(w);
        }
        return map;
    }

    function entryOf(window: var): var {
        return (window.appId ? Apps.entry(window.appId) : null) ?? (window.resourceClass ? Apps.entry(window.resourceClass) : null);
    }
    function caption(window: var): string {
        return Compositor.captions[window.id] ?? window.caption ?? "";
    }

    // El título no va en el elemento: hay programas que lo cambian varias veces
    // por segundo, y eso rearmaría la lista entera cada vez.
    function detailOf(entry: var): string {
        if (!entry) return "";
        return entry.windowId ? Compositor.captions[entry.windowId] ?? "" : entry.detail;
    }

    function setPinned(id: string, pinned: bool): void {
        const others = Config.pinnedApps.filter(p => Apps.key(p) !== Apps.key(id));
        Config.pinnedApps = pinned ? [...others, id] : others;
    }

    function appItem(app: var): var {
        const windows = windowsByApp[app.id] ?? [];
        const pinned = Apps.isPinned(app.id);
        const open = { label: windows.length > 0 ? "Abrir otra" : "Abrir", run: () => AppLauncher.launch(app) };
        const pin = { label: pinned ? "Quitar del dock" : "Fijar en el dock", run: () => setPinned(app.id, !pinned) };
        return item({
            key: "app:" + app.id, app: app.icon, name: app.name, kind: windows.length > 0 ? "Abierta" : "App",
            windowId: windows[0]?.id ?? "", detail: app.genericName || app.comment || "",
            actions: windows.length > 0
                ? [{ label: "Ir a la ventana", run: () => Compositor.activate(windows[0].id), afterClose: focusDelay }, open, pin]
                : [open, pin]
        });
    }

    function windowItem(window: var): var {
        const entry = entryOf(window);
        return item({
            key: "window:" + window.id, app: entry?.icon || window.appId, name: entry?.name || window.appId || "Ventana",
            kind: "Ventana", windowId: window.id,
            actions: [
                { label: "Ir a la ventana", run: () => Compositor.activate(window.id), afterClose: focusDelay },
                { label: "Cerrar", run: () => Compositor.close(window.id) }
            ]
        });
    }

    readonly property var windowItems: Compositor.windows.map(windowItem)

    // Para el inicio: las más usadas y, si faltan, las fijadas y el resto.
    readonly property var homeApps: {
        const seen = new Set();
        const pinned = Config.pinnedApps.map(id => Apps.entry(id)).filter(e => e && !e.noDisplay);
        return [...AppLauncher.frequent, ...pinned, ...AppLauncher.apps]
            .filter(app => !seen.has(app.id) && seen.add(app.id)).slice(0, 24).map(appItem);
    }

    // ── Cuentas ───────────────────────────────────────────────────────────
    // Lector propio (nada de eval): + - * / ^, paréntesis, coma o punto
    // decimal y porcentajes ("200+10%" suma el 10 % de 200; "15% de 80").
    // Devuelve null si no es una cuenta.
    function calculate(text: string): var {
        const src = text.toLowerCase().replace(/%\s*de\s+/g, "%*").replace(/[×x]/g, "*").replace(/÷/g, "/")
            .replace(/,/g, ".").replace(/\s+/g, "").replace(/=$/, "");
        if (!/^[\d.+\-*/^()%]+$/.test(src) || !/[\d)%][+\-*/^]/.test(src)) return null;
        let at = 0;
        let percent = false; // el último término fue "N%" suelto
        function fail() { throw new Error("no es una cuenta"); }
        function atom() {
            if (src[at] === "(") {
                at++;
                const v = sum();
                if (src[at++] !== ")") fail();
                return v;
            }
            const m = src.slice(at).match(/^(\d+\.?\d*|\.\d+)/);
            if (!m) fail();
            at += m[0].length;
            return Number(m[0]);
        }
        function postfix() {
            let v = atom();
            percent = false;
            while (src[at] === "%") { at++; v /= 100; percent = true; }
            return v;
        }
        function unary() {
            if (src[at] === "-") { at++; return -unary(); }
            if (src[at] === "+") { at++; return unary(); }
            const v = postfix();
            if (src[at] !== "^") return v;
            at++;
            const e = unary();
            percent = false;
            return Math.pow(v, e);
        }
        function product() {
            let v = unary();
            while (src[at] === "*" || src[at] === "/") {
                const op = src[at++];
                const w = unary();
                v = op === "*" ? v * w : v / w;
                percent = false;
            }
            return v;
        }
        function sum() {
            let v = product();
            while (src[at] === "+" || src[at] === "-") {
                const sign = src[at++] === "+" ? 1 : -1;
                const w = product();
                v += sign * (percent ? v * w : w);
            }
            percent = false;
            return v;
        }
        try {
            const v = sum();
            return at === src.length && Number.isFinite(v) ? v : null;
        } catch (e) {
            return null;
        }
    }

    // Hasta 10 cifras (esconde el ruido de 0,1 + 0,2), con coma decimal.
    function formatNumber(value: real): string {
        return String(Number(value.toPrecision(10))).replace(".", ",");
    }

    // ── Volumen y brillo ──────────────────────────────────────────────────
    function levelItem(query: string): var {
        const m = query.match(/^(volumen|vol|brillo)\s*(\d{1,3})?\s*%?$/);
        if (!m) return null;
        const volume = m[1] !== "brillo";
        if (volume ? !Audio.ready : !Brightness.available) return null;
        const now = volume ? Audio.volume : Brightness.value;
        const value = m[2] === undefined ? now : Math.min(100, Number(m[2])) / 100;
        const mute = { label: Audio.muted ? "Activar el sonido" : "Silenciar", run: () => Audio.toggleMute() };
        const apply = { label: "Aplicar", run: () => volume ? Audio.setVolume(value) : Brightness.setValue(value) };
        return item({
            key: "level:" + m[1], glyph: volume ? "volume_up" : "brightness_6", kind: "Ajuste", level: value,
            name: `${volume ? "Volumen" : "Brillo"}${m[2] === undefined ? "" : " al"} ${Math.round(value * 100)} %`,
            detail: m[2] === undefined ? `Escribí un número: «${m[1]} 40»` : `Ahora está en ${Math.round(now * 100)} %`,
            actions: [...(m[2] !== undefined ? [apply] : []), ...(volume ? [mute] : [])]
        });
    }

    // ── Acciones de Elaren ────────────────────────────────────────────────
    readonly property var actionItems: [
        { name: "Modo gaming", glyph: "sports_esports", detail: "Apaga efectos y animaciones", words: "juegos rendimiento", label: GameMode.active ? "Apagar" : "Activar", run: () => GameMode.toggle() },
        { name: "Cafeína", glyph: "coffee", detail: "Que la pantalla no se apague", words: "despierta encendida suspender", label: Caffeine.enabled ? "Apagar" : "Activar", run: () => Caffeine.toggle() },
        { name: "Captura de pantalla", glyph: "screenshot", detail: "Elegís la zona", words: "screenshot foto recorte", label: "Capturar zona", run: () => Compositor.screenshot("region"), afterClose: captureDelay,
          more: [{ label: "Pantalla completa", run: () => Compositor.screenshot("fullscreen"), afterClose: captureDelay }] },
        { name: "Cambiar el fondo", glyph: "wallpaper", detail: "Abre el gestor de wallpapers", words: "wallpaper imagen", label: "Abrir", run: () => WallpaperCarousel.show() },
        { name: "Editar widgets", glyph: "widgets", detail: "Moverlos, agrandarlos y agregar otros", words: "escritorio", label: "Editar", run: () => WidgetEditor.edit() },
        { name: Audio.muted ? "Activar el sonido" : "Silenciar", glyph: "volume_off", detail: "Parlantes", words: "mute sonido audio", label: "Aplicar", run: () => Audio.toggleMute() },
        { name: Media.playing ? "Pausar la música" : "Seguir con la música", glyph: "play_pause", detail: Media.available ? Media.title : "", words: "reproducir tema play", label: "Aplicar", run: () => Media.togglePlaying(), hidden: !Media.available },
        { name: "Bloquear", glyph: "lock", detail: "Pide la contraseña al volver", words: "sesion", label: "Bloquear", run: () => Power.run("lock") },
        { name: "Suspender", glyph: "bedtime", detail: "La deja en bajo consumo", words: "dormir", label: "Suspender", run: () => Power.run("suspend") },
        { name: "Cerrar sesión", glyph: "logout", detail: "Cierra todas tus apps", words: "salir logout", label: "Cerrar sesión", run: () => Power.run("logout"), confirm: true, danger: true },
        { name: "Reiniciar", glyph: "restart_alt", detail: "Cierra todas tus apps", words: "reboot", label: "Reiniciar", run: () => Power.run("reboot"), confirm: true, danger: true },
        { name: "Apagar", glyph: "power_settings_new", detail: "Cierra todas tus apps", words: "poweroff shutdown", label: "Apagar", run: () => Power.run("poweroff"), confirm: true, danger: true }
    ].filter(a => !a.hidden).map(a => item({
        key: "action:" + a.glyph, name: a.name, glyph: a.glyph, kind: "Acción", detail: a.detail, words: [a.words],
        actions: [{ label: a.label, run: a.run, confirm: a.confirm ?? false, danger: a.danger ?? false, afterClose: a.afterClose ?? 0 }, ...(a.more ?? [])]
    }))

    // ── Configuración ─────────────────────────────────────────────────────
    // Página de Ajustes → lo que hay adentro, para llegar escribiendo el
    // nombre de un ajuste. Los ids son los de `pages` en SettingsWindow.
    readonly property var settingItems: [
        ["", "Configuración de Elaren", "settings", "ajustes preferencias opciones personalizar"],
        ["appearance", "Colores y animaciones", "palette", "apariencia acento tema color velocidad"],
        ["wallpaper", "Fondo de pantalla", "wallpaper", "wallpaper transicion paralaje carpeta imagen"],
        ["widgets", "Widgets", "widgets", "escritorio tarjetas estilo"],
        ["widgets", "Reloj y saludo", "schedule", "hora fecha segundos estilo"],
        ["widgets", "Clima", "partly_cloudy_day", "ciudad temperatura tiempo lluvia estilo"],
        ["widgets", "Monitor del sistema", "monitor_heart", "cpu memoria ram nucleos estilo"],
        ["widgets", "Música y marco de fotos", "music_note", "tapa letra foto imagen"],
        ["widgets", "Visualizador de audio", "graphic_eq", "espectro musica barras"],
        ["bar", "Barra", "toolbar", "posicion ocultar tamaño modulos avatar reloj"],
        ["bar", "Isla: avisos y pestañas", "notifications", "avisos pestañas isla estiron avatar"],
        ["launcher", "Lanzador", "apps", "estilo buscador panel barra gota pildoras apps"],
        ["dock", "Dock", "space_dashboard", "iconos ocultar tamaño"],
        ["lockscreen", "Pantalla de bloqueo", "lock", "contraseña bloqueo"],
        ["gaming", "Ajustes del modo gaming", "sports_esports", "juegos gamemode"],
        ["shortcuts", "Atajos de teclado", "keyboard", "teclas combinaciones"]
    ].map(([page, name, glyph, words]) => item({
        key: "settings:" + name, name, glyph, kind: "Configuración", detail: page === "" ? "Todo lo que se puede cambiar de la shell" : "Configuración de Elaren",
        words: [words], actions: [{ label: "Abrir", run: () => Settings.show(page) }]
    }))

    // ── Web ───────────────────────────────────────────────────────────────
    readonly property var engines: ({
        duckduckgo: { name: "DuckDuckGo", url: "https://duckduckgo.com/?q=" },
        google: { name: "Google", url: "https://www.google.com/search?q=" }
    })

    function webItem(text: string): var {
        const engine = engines[Config.launcherWebSearch] ?? engines.duckduckgo;
        return item({
            key: "web", glyph: "travel_explore", name: `Buscar «${text}» en la web`, kind: "Web", detail: engine.name,
            actions: [{ label: "Buscar", run: () => Quickshell.execDetached(["xdg-open", engine.url + encodeURIComponent(text)]) }]
        });
    }

    // ── Búsqueda ──────────────────────────────────────────────────────────
    function search(text: string): var {
        const raw = text.trim();
        const query = AppLauncher.normalize(raw);
        if (!query) return [];

        const first = [];
        const total = calculate(raw);
        if (total !== null) {
            const shown = formatNumber(total);
            first.push(item({ key: "calc", glyph: "calculate", name: shown, kind: "Cuenta", detail: raw,
                actions: [{ label: "Copiar", run: () => Quickshell.clipboardText = shown }] }));
        }
        const level = levelItem(query);
        if (level) first.push(level);

        const found = AppLauncher.apps.map(app => ({ app, score: AppLauncher.score(app, query) })).filter(r => r.score > 0)
            .sort((a, b) => b.score - a.score || a.app.name.localeCompare(b.app.name)).slice(0, 8)
            .map(r => ({ entry: appItem(r.app), score: r.score }));
        const shownApps = new Set(found.map(r => r.entry.key));
        // Ventanas por su título; si la app ya aparece, alcanza con ella.
        for (const w of Compositor.windows) {
            if (shownApps.has("app:" + (entryOf(w)?.id ?? ""))) continue;
            const score = AppLauncher.textScore(caption(w), [], query);
            if (score > 0) found.push({ entry: windowItem(w), score: score - 5 });
        }
        for (const entry of [...actionItems, ...settingItems]) {
            const score = AppLauncher.textScore(entry.name, entry.words, query);
            if (score > 0) found.push({ entry, score: score - 2 });
        }
        // Las letras sueltas ("ffx") valen solo si no hay nada mejor.
        // El orden original desempata (sort es estable).
        const best = Math.max(0, ...found.map(r => r.score));
        const rest = found.filter(r => r.score >= 20 || best < 30).sort((a, b) => b.score - a.score).slice(0, 7).map(r => r.entry);
        return [...first, ...rest, ...(Config.launcherWeb ? [webItem(raw)] : [])];
    }
}
