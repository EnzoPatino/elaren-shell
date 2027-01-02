pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Tokens de diseño de Elaren: colores, formas, tipografía y movimiento.
QtObject {
    id: root

    // ── Paleta ────────────────────────────────────────────────────────────
    // Colores de siempre. Con Configuración → Apariencia → "Colores del fondo"
    // los reemplaza la paleta sacada del wallpaper (ver wallpaperPalette).
    readonly property var basePalette: ({
        surface: "#1e1e2e",
        surfaceContainer: "#282839",
        surfaceHigh: "#33334a",
        outline: "#45455e",
        text: "#e6e1e5",
        textMuted: "#a9a4bb",
        group: "#4a4a6a"
    })
    // Paleta en uso, con transición suave entre fondos (la fija
    // services/WallpaperColors.qml). Sin ese servicio, null: valen las de arriba.
    property var wallpaperPalette: null

    readonly property color surface: wallpaperPalette?.surface ?? basePalette.surface
    readonly property color surfaceContainer: wallpaperPalette?.surfaceContainer ?? basePalette.surfaceContainer
    readonly property color surfaceHigh: wallpaperPalette?.surfaceHigh ?? basePalette.surfaceHigh
    readonly property color outline: wallpaperPalette?.outline ?? basePalette.outline
    readonly property color text: wallpaperPalette?.text ?? basePalette.text
    readonly property color textMuted: wallpaperPalette?.textMuted ?? basePalette.textMuted
    // Acento elegido en Configuración → Apariencia
    readonly property var accentPresets: [
        { id: "blue", name: "Azul", primary: "#a6c8ff", secondary: "#cdb4ff", on: "#0b2a52" },
        { id: "lavender", name: "Lavanda", primary: "#cdb4ff", secondary: "#f5c2e7", on: "#2a1452" },
        { id: "pink", name: "Rosa", primary: "#f5a9c9", secondary: "#fab387", on: "#4a1030" },
        { id: "mint", name: "Menta", primary: "#a6e3c4", secondary: "#89dceb", on: "#0d3a26" },
        { id: "peach", name: "Durazno", primary: "#fab387", secondary: "#f9e2af", on: "#4a2208" },
        { id: "sun", name: "Sol", primary: "#f9e2af", secondary: "#a6e3c4", on: "#3d3008" },
        { id: "red", name: "Rubí", primary: "#f38ba8", secondary: "#cdb4ff", on: "#4a0b1c" }
    ]
    readonly property var accentPreset: accentPresets.find(p => p.id === Config.accent) ?? accentPresets[0]

    readonly property color primary: wallpaperPalette?.primary ?? accentPreset.primary
    readonly property color textOnPrimary: wallpaperPalette?.textOnPrimary ?? accentPreset.on
    readonly property color secondary: wallpaperPalette?.secondary ?? accentPreset.secondary
    readonly property color success: "#a6e3a1"
    readonly property color warning: "#f9e2af"
    readonly property color error: "#f38ba8"

    // Modo gaming activo (lo fija services/GameMode.qml): sin desenfoque de
    // KWin ni animaciones, así que el vidrio pasa a ser casi opaco.
    property bool gaming: false

    // Superficies translúcidas (sobre desenfoque de KWin)
    readonly property color glass: Qt.alpha(surface, gaming ? 0.95 : 0.78)
    readonly property color glassBorder: Qt.alpha("white", 0.08)
    readonly property color glassHighlight: Qt.alpha("white", 0.05)
    readonly property color group: Qt.alpha(wallpaperPalette?.group ?? basePalette.group, 0.32)
    readonly property color groupActive: Qt.alpha(primary, 0.2)

    // ── Forma y espacio ───────────────────────────────────────────────────
    component Radii: QtObject {
        readonly property int small: 8
        readonly property int normal: 12
        readonly property int large: 18
        readonly property int full: 999
    }
    readonly property Radii radius: Radii {}

    component Spacings: QtObject {
        readonly property int small: 4
        readonly property int normal: 8
        readonly property int large: 12
    }
    readonly property Spacings spacing: Spacings {}

    // `height` ya incluye el tamaño elegido (Config.barScale). El contenido de
    // la barra se arma a escala 1 con `itemHeight` y Bar.qml lo agranda entero,
    // así íconos, texto y espacios crecen en proporción.
    component BarMetrics: QtObject {
        readonly property real scale: Math.max(0.8, Math.min(1.6, Config.barScale || 1))
        readonly property int height: Math.round(44 * scale)
        readonly property int margin: 6
        readonly property int itemHeight: 28
        // Barra en un costado: la composición va girada 90° y cada ícono o
        // texto se gira `upright` grados para quedar derecho.
        readonly property bool vertical: Config.barPosition === "left" || Config.barPosition === "right"
        readonly property real upright: vertical ? -90 : 0
        // Lugar que les saca a las ventanas (ver BarReserve).
        readonly property Spacings space: Spacings {}
        readonly property int reserve: vertical
            ? height + (Config.barDocked ? 0 : 2 * space.large)
            : height + (Config.barDocked ? space.large - 2 * space.small : space.large)
    }
    readonly property BarMetrics bar: BarMetrics {}

    component DockMetrics: QtObject {
        readonly property int padding: 8
        readonly property int indicatorSpace: 4 // aire extra bajo los íconos para los puntos
        readonly property int bottomGap: 8
        property bool autoHide: false
        // Lugar que les saca a las ventanas cuando no se oculta (ver DockReserve).
        readonly property int reserve: Config.dockIconSize + 2 * padding + indicatorSpace + bottomGap
    }
    readonly property DockMetrics dock: DockMetrics { autoHide: root.gaming || Config.dockAutoHide }

    // ── Tipografía ────────────────────────────────────────────────────────
    component Fonts: QtObject {
        readonly property string family: "Inter, Noto Sans, sans-serif"
        readonly property string mono: "JetBrainsMono Nerd Font"
        readonly property string icons: "Material Symbols Rounded"
        readonly property int small: 11
        readonly property int normal: 13
        readonly property int large: 15
        readonly property int icon: 18
    }
    readonly property Fonts font: Fonts {}

    // ── Movimiento ────────────────────────────────────────────────────────
    // Configuración → Apariencia, o ELAREN_ANIM_SCALE (0 = sin animaciones, 2 = el doble de lentas).
    component Motion: QtObject {
        property bool off: false
        readonly property real scale: {
            if (off) return 0;
            const v = parseFloat(Quickshell.env("ELAREN_ANIM_SCALE"));
            if (!isNaN(v) && v >= 0) return v;
            return Math.max(0, Config.animationScale);
        }
        readonly property int fast: 150 * scale
        readonly property int normal: 280 * scale
        readonly property int slow: 450 * scale
        readonly property int extraSlow: 700 * scale

        // Curvas Material 3 (bezierCurve de QtQuick: x1,y1,x2,y2,1,1)
        readonly property list<real> standard: [0.2, 0, 0, 1, 1, 1]
        readonly property list<real> emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
        readonly property list<real> emphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]
        // Con rebote: para cosas que "aparecen" o se desplazan
        readonly property list<real> expressive: [0.38, 1.21, 0.22, 1, 1, 1]
        readonly property list<real> expressiveFast: [0.42, 1.67, 0.21, 0.9, 1, 1]
    }
    readonly property Motion anim: Motion { off: root.gaming }
    // La elegida por la persona, sin el modo gaming: la usa la pantalla de
    // bloqueo (services/LockScreen.qml), que no depende de ese modo.
    readonly property Motion userAnim: Motion {}
}
