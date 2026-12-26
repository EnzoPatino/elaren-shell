pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Preferencias de usuario de Elaren.
//
// Se guardan en ~/.config/elaren/settings.json y se editan desde el panel de
// Configuración (o a mano: el archivo se recarga solo al guardarlo). Cada
// propiedad tiene su valor por defecto en `store`; los nombres son los que
// usa el resto de la shell.
Singleton {
    id: root

    readonly property string directory: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/elaren`
    readonly property string file: `${directory}/settings.json`

    // ── Visualizador de escritorio ────────────────────────────────────────
    // Barras/onda sobre el fondo (debajo de las ventanas) mientras suena música.
    property alias visualizerEnabled: store.visualizerEnabled
    // "wave" | "mirror" | "silk" | "stems" | "pills" | "aurora"
    // | "ridges" | "ring" (ver SpectrumView)
    property alias visualizerStyle: store.visualizerStyle
    property alias visualizerHeight: store.visualizerHeight
    property alias visualizerOpacity: store.visualizerOpacity
    // Fuerza del color: 0 suave y translúcido … 1 saturado y casi macizo
    property alias visualizerIntensity: store.visualizerIntensity
    property alias visualizerBars: store.visualizerBars
    // "cover" (color de la portada) | "accent" (color del tema) | "rainbow"
    property alias visualizerColor: store.visualizerColor
    property alias visualizerCaps: store.visualizerCaps
    // Ancho de cada barra respecto de su hueco (0.2 finas … 0.95 juntas)
    property alias visualizerBarWidth: store.visualizerBarWidth
    // Multiplicador de sensibilidad (cuánto "saltan")
    property alias visualizerGain: store.visualizerGain
    // Ubicación: posición (fracción del espacio libre, 0..1, como los
    // widgets), largo (fracción del borde de la pantalla a lo largo de las
    // barras) y hacia dónde crecen las barras: "up" | "down" | "left" | "right".
    // Se acomoda con el ratón: Configuración → Visualizador → "Mover", o
    // qs ipc -p <ruta>/shell.qml call visualizer place
    property alias visualizerX: store.visualizerX
    property alias visualizerY: store.visualizerY
    property alias visualizerLength: store.visualizerLength
    property alias visualizerDirection: store.visualizerDirection

    // ── Apariencia ────────────────────────────────────────────────────────
    // Ver Theme.accentPresets
    property alias accent: store.accent
    // Colores de toda la shell sacados del fondo de pantalla (imagen, video o
    // escena de skwd-wall); el acento elegido queda de respaldo.
    property alias themeFromWallpaper: store.themeFromWallpaper
    // Velocidad de las animaciones (0 = sin animaciones). ELAREN_ANIM_SCALE manda.
    property alias animationScale: store.animationScale

    // ── Widgets de escritorio ─────────────────────────────────────────────
    // Cada widget: activado + posición (fracción del espacio libre, 0..1).
    // Solo se reubican y escalan en el modo edición.
    property alias widgetScale: store.widgetScale
    // Tarjeta de vidrio detrás de cada widget (si no, solo texto con sombra)
    property alias widgetCards: store.widgetCards
    // "digital" | "analog" | "words" | "sun"
    property alias widgetClockStyle: store.widgetClockStyle
    property alias widgetClockSeconds: store.widgetClockSeconds
    // "classic" | "seal" | "horizon" | "curve"
    property alias widgetWeatherStyle: store.widgetWeatherStyle
    // Ciudad para el clima (Open-Meteo). Vacío = sin clima.
    property alias weatherCity: store.weatherCity
    property alias widgetClockEnabled: store.widgetClockEnabled
    property alias widgetClockX: store.widgetClockX
    property alias widgetClockY: store.widgetClockY
    property alias widgetGreetingEnabled: store.widgetGreetingEnabled
    property alias widgetGreetingX: store.widgetGreetingX
    property alias widgetGreetingY: store.widgetGreetingY
    property alias widgetMediaEnabled: store.widgetMediaEnabled
    property alias widgetMediaX: store.widgetMediaX
    property alias widgetMediaY: store.widgetMediaY
    // Qué muestra la tarjeta de música: "player" (portada y controles) |
    // "lyrics" (solo la letra sincronizada, si LRCLIB la tiene)
    property alias widgetMediaMode: store.widgetMediaMode
    // Cómo se ve la letra: "column" | "karaoke" | "poster" | "typewriter"
    property alias widgetLyricsStyle: store.widgetLyricsStyle
    // "rings" | "shapes" | "character" | "pulse" | "cores"
    property alias widgetSystemStyle: store.widgetSystemStyle
    property alias widgetSystemNet: store.widgetSystemNet
    property alias widgetSystemUptime: store.widgetSystemUptime
    property alias widgetSystemProcess: store.widgetSystemProcess
    property alias widgetSystemEnabled: store.widgetSystemEnabled
    property alias widgetSystemX: store.widgetSystemX
    property alias widgetSystemY: store.widgetSystemY
    property alias widgetWeatherEnabled: store.widgetWeatherEnabled
    property alias widgetWeatherX: store.widgetWeatherX
    property alias widgetWeatherY: store.widgetWeatherY
    // Marco de fotos: una imagen o una carpeta (rota al azar cada
    // `widgetPhotoInterval` minutos; 0 = queda fija).
    // Estilo: "rounded" | "circle" | "sun" | "polaroid"
    property alias widgetPhotoEnabled: store.widgetPhotoEnabled
    property alias widgetPhotoX: store.widgetPhotoX
    property alias widgetPhotoY: store.widgetPhotoY
    property alias widgetPhotoPath: store.widgetPhotoPath
    property alias widgetPhotoStyle: store.widgetPhotoStyle
    property alias widgetPhotoInterval: store.widgetPhotoInterval
    // Tamaño propio de cada widget (se multiplica por `widgetScale`). Se
    // cambia tirando de la esquina en el modo edición del escritorio.
    property alias widgetClockScale: store.widgetClockScale
    property alias widgetGreetingScale: store.widgetGreetingScale
    property alias widgetMediaScale: store.widgetMediaScale
    property alias widgetSystemScale: store.widgetSystemScale
    property alias widgetWeatherScale: store.widgetWeatherScale
    property alias widgetPhotoScale: store.widgetPhotoScale

    // ── Barra superior ────────────────────────────────────────────────────
    // Borde de la pantalla: "top" | "bottom" | "left" | "right".
    property alias barPosition: store.barPosition
    // Se esconde cuando no se usa; aparece al llevar el ratón al borde.
    property alias barAutoHide: store.barAutoHide
    // Pegada al borde de la pantalla, sin aspecto flotante.
    property alias barDocked: store.barDocked
    // Tamaño de la barra y su contenido (1 = el tamaño compacto original).
    property alias barScale: store.barScale
    property alias barShowWorkspaces: store.barShowWorkspaces
    // Cómo se ven los escritorios: "numbers" | "pills" | "orbit" | "apps"
    property alias barWorkspaceStyle: store.barWorkspaceStyle
    // Hyprland crea los espacios al usarlos: cuántos se muestran siempre.
    property alias hyprlandWorkspaces: store.hyprlandWorkspaces
    property alias barShowActiveWindow: store.barShowActiveWindow
    property alias barShowCaffeine: store.barShowCaffeine
    property alias barShowGameMode: store.barShowGameMode
    property alias barShowNetwork: store.barShowNetwork
    property alias barShowBluetooth: store.barShowBluetooth
    property alias barShowPowerProfile: store.barShowPowerProfile
    property alias barShowBrightness: store.barShowBrightness
    property alias barShowVolume: store.barShowVolume
    property alias barShowBattery: store.barShowBattery
    // Forma del avatar de la isla central: "circle" | "squircle" | "flower" | "hexagon"
    property alias barAvatarShape: store.barAvatarShape
    // Semilla del avatar dibujado: el mismo texto siempre da el mismo personaje
    property alias barAvatarSeed: store.barAvatarSeed
    // Qué queda en el medio de la pantalla: "center" (la barra entera) | "clock" (avatar y reloj)
    property alias barAlignment: store.barAlignment
    property alias barShowAvatar: store.barShowAvatar
    property alias barAvatarFollow: store.barAvatarFollow
    // Al abrir la isla: volver a la última pestaña en vez de Inicio
    property alias barIslandRemember: store.barIslandRemember
    // Avisos de la isla (services/IslandNotices). Estilo: "stretch" | "avatar"
    property alias barNotices: store.barNotices
    property alias barNoticeStyle: store.barNoticeStyle
    property alias barNoticeVolume: store.barNoticeVolume
    property alias barNoticeMic: store.barNoticeMic
    property alias barNoticeBrightness: store.barNoticeBrightness
    property alias barNoticeTrack: store.barNoticeTrack
    property alias barNoticeBattery: store.barNoticeBattery
    property alias barNoticeModes: store.barNoticeModes
    // Orden de las pestañas (ids de services/IslandTabs). Vacío = el de fábrica.
    property alias barTabOrder: store.barTabOrder
    property alias barTabHome: store.barTabHome
    property alias barTabCapture: store.barTabCapture
    property alias barTabWeather: store.barTabWeather
    property alias barTabMusic: store.barTabMusic
    property alias barTabSystem: store.barTabSystem
    property alias barTabTray: store.barTabTray
    property alias barTabCalendar: store.barTabCalendar

    // ── Dock ──────────────────────────────────────────────────────────────
    // Lanzador: "panel" | "bar" (compacta, al medio) | "drawer" (Gota, sale de
    // la barra) | "pills" (piezas sueltas al lado de la barra)
    property alias launcherStyle: store.launcherStyle
    property alias launcherWeb: store.launcherWeb
    property alias launcherWebSearch: store.launcherWebSearch
    property alias dockEnabled: store.dockEnabled
    // Se esconde cuando el ratón no está encima; aparece al tocar el borde inferior.
    property alias dockAutoHide: store.dockAutoHide
    property alias dockIconSize: store.dockIconSize
    property alias dockMagnification: store.dockMagnification
    // Ids de los .desktop fijados (sin la extensión).
    property alias pinnedApps: store.pinnedApps

    // ── Modo gaming ───────────────────────────────────────────────────────
    // El modo en sí no se guarda (es de la sesión, ver services/GameMode.qml);
    // estas son sus preferencias.
    // Activarlo solo mientras un juego use Feral GameMode (gamemoderun).
    property alias gameModeAuto: store.gameModeAuto
    // Que la pantalla no se apague ni se bloquee mientras dura.
    property alias gameModeInhibitIdle: store.gameModeInhibitIdle
    // Combinaciones de teclado propias de Elaren cuando corre en Hyprland.
    property alias shortcutBindings: store.shortcutBindings

    // ── Pantalla de bloqueo ───────────────────────────────────────────────
    // La dibuja kscreenlocker con lockscreen/org.elaren.lockscreen; estas
    // opciones (y el acento, el avatar y la velocidad de las animaciones) se
    // le copian solas (ver services/LockScreen.qml).
    property alias lockscreenBlur: store.lockscreenBlur
    property alias lockscreenShowMedia: store.lockscreenShowMedia
    property alias lockscreenClockSeconds: store.lockscreenClockSeconds

    // ── Fondo ─────────────────────────────────────────────────────────────
    // Quién dibuja el fondo: "auto" (skwd-wall si su daemon corre en modo
    // standalone, si no Elaren) | "elaren" | "skwd". ELAREN_WALLPAPER_PROVIDER manda.
    readonly property string wallpaperProvider: Quickshell.env("ELAREN_WALLPAPER_PROVIDER") || store.wallpaperProvider
    property alias wallpaperProviderSetting: store.wallpaperProvider
    // Ruta a una imagen. Vacío = usar el wallpaper de Plasma. ELAREN_WALLPAPER manda.
    readonly property string wallpaper: Quickshell.env("ELAREN_WALLPAPER") || store.wallpaper
    property alias wallpaperSetting: store.wallpaper
    // Desplazamiento lateral del fondo al cambiar de escritorio (px por escritorio).
    property alias wallpaperParallax: store.wallpaperParallax
    // Transición entre fondos cuando los dibuja Elaren:
    // "fade" | "zoom" | "slide" | "wipe" | "circle" | "random".
    property alias wallpaperTransition: store.wallpaperTransition
    // Carpeta que muestra el gestor de wallpapers. Vacío = <Imágenes>/Wallpapers.
    property alias wallpaperDir: store.wallpaperDir

    // Vuelve una sección (o todo, con "") a sus valores por defecto.
    function reset(prefix: string): void {
        for (const key of Object.keys(defaults)) {
            if (!prefix || key.startsWith(prefix)) store[key] = defaults[key];
        }
    }

    readonly property var defaults: ({
        visualizerEnabled: true,
        visualizerStyle: "wave",
        visualizerHeight: 220,
        visualizerOpacity: 0.75,
        visualizerIntensity: 0,
        visualizerBars: 48,
        visualizerColor: "cover",
        visualizerCaps: true,
        visualizerBarWidth: 0.62,
        visualizerGain: 1.0,
        visualizerX: 0.5,
        visualizerY: 1.0,
        visualizerLength: 0.92,
        visualizerDirection: "up",
        accent: "blue",
        themeFromWallpaper: false,
        animationScale: 1.0,
        barShowWorkspaces: true,
        barPosition: "top",
        barAutoHide: false,
        barDocked: false,
        barScale: 1.15,
        barWorkspaceStyle: "numbers",
        hyprlandWorkspaces: 5,
        barShowActiveWindow: true,
        barShowCaffeine: true,
        barShowGameMode: true,
        barShowNetwork: true,
        barShowBluetooth: true,
        barShowPowerProfile: true,
        barShowBrightness: true,
        barShowVolume: true,
        barShowBattery: true,
        barAvatarShape: "squircle",
        barAvatarSeed: "elaren",
        barAlignment: "center",
        barShowAvatar: true,
        barAvatarFollow: true,
        barIslandRemember: false,
        barNotices: true,
        barNoticeStyle: "stretch",
        barNoticeVolume: true,
        barNoticeMic: true,
        barNoticeBrightness: true,
        barNoticeTrack: true,
        barNoticeBattery: true,
        barNoticeModes: true,
        barTabOrder: [],
        barTabHome: true,
        barTabCapture: true,
        barTabWeather: true,
        barTabMusic: true,
        barTabSystem: true,
        barTabTray: true,
        barTabCalendar: true,
        widgetScale: 1.0,
        widgetCards: true,
        widgetClockStyle: "digital",
        widgetClockSeconds: false,
        widgetClockEnabled: true,
        widgetClockX: 0.03,
        widgetClockY: 0.05,
        widgetGreetingEnabled: true,
        widgetGreetingX: 0.03,
        widgetGreetingY: 0.42,
        widgetMediaEnabled: true,
        widgetMediaX: 0.03,
        widgetMediaY: 0.72,
        widgetMediaMode: "player",
        widgetLyricsStyle: "column",
        widgetSystemStyle: "rings",
        widgetSystemNet: true,
        widgetSystemUptime: true,
        widgetSystemProcess: true,
        widgetSystemEnabled: false,
        widgetSystemX: 0.97,
        widgetSystemY: 0.45,
        widgetWeatherEnabled: false,
        widgetWeatherX: 0.97,
        widgetWeatherY: 0.05,
        widgetWeatherStyle: "classic",
        widgetPhotoEnabled: false,
        widgetPhotoX: 0.5,
        widgetPhotoY: 0.3,
        widgetPhotoPath: "",
        widgetPhotoStyle: "rounded",
        widgetPhotoInterval: 0,
        widgetClockScale: 1.0,
        widgetGreetingScale: 1.0,
        widgetMediaScale: 1.0,
        widgetSystemScale: 1.0,
        widgetWeatherScale: 1.0,
        widgetPhotoScale: 1.0,
        weatherCity: "",
        launcherStyle: "panel",
        launcherWeb: true,
        launcherWebSearch: "duckduckgo",
        dockEnabled: true,
        dockAutoHide: true,
        dockIconSize: 44,
        dockMagnification: true,
        gameModeAuto: false,
        gameModeInhibitIdle: true,
        shortcutBindings: ({}),
        lockscreenBlur: true,
        lockscreenShowMedia: true,
        lockscreenClockSeconds: false,
        wallpaperProvider: "auto",
        wallpaper: "",
        wallpaperParallax: 24,
        wallpaperTransition: "fade",
        wallpaperDir: ""
    })

    Process {
        running: true
        command: ["mkdir", "-p", root.directory]
        onExited: settingsFile.path = root.file
    }

    Timer {
        id: saver
        interval: 60
        onTriggered: settingsFile.writeAdapter()
    }

    FileView {
        id: settingsFile

        printErrors: false
        watchChanges: true
        // Con un guardado pendiente, lo del disco es más viejo que lo que hay
        // en memoria: releerlo desharía el cambio.
        onFileChanged: if (!saver.running) reload()
        // Los cambios que llegan juntos ("Restablecer", por ejemplo) se
        // escriben una sola vez.
        onAdapterUpdated: saver.restart()
        // Primera vez: crea el archivo con los valores por defecto.
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter(); }

        JsonAdapter {
            id: store

            property bool visualizerEnabled: true
            property string visualizerStyle: "wave"
            property int visualizerHeight: 220
            property real visualizerOpacity: 0.75
            property real visualizerIntensity: 0
            property int visualizerBars: 48
            property string visualizerColor: "cover"
            property bool visualizerCaps: true
            property real visualizerBarWidth: 0.62
            property real visualizerGain: 1.0
            property real visualizerX: 0.5
            property real visualizerY: 1.0
            property real visualizerLength: 0.92
            property string visualizerDirection: "up"

            property string accent: "blue"
            property bool themeFromWallpaper: false
            property real animationScale: 1.0

            property bool barShowWorkspaces: true
            property string barPosition: "top"
            property bool barAutoHide: false
            property bool barDocked: false
            property real barScale: 1.15
            property string barWorkspaceStyle: "numbers"
            property int hyprlandWorkspaces: 5
            property bool barShowActiveWindow: true
            property bool barShowCaffeine: true
            property bool barShowGameMode: true
            property bool barShowNetwork: true
            property bool barShowBluetooth: true
            property bool barShowPowerProfile: true
            property bool barShowBrightness: true
            property bool barShowVolume: true
            property bool barShowBattery: true
            property string barAvatarShape: "squircle"
            property string barAvatarSeed: "elaren"
            property string barAlignment: "center"
            property bool barShowAvatar: true
            property bool barAvatarFollow: true
            property bool barIslandRemember: false
            property bool barNotices: true
            property string barNoticeStyle: "stretch"
            property bool barNoticeVolume: true
            property bool barNoticeMic: true
            property bool barNoticeBrightness: true
            property bool barNoticeTrack: true
            property bool barNoticeBattery: true
            property bool barNoticeModes: true
            property list<string> barTabOrder: []
            property bool barTabHome: true
            property bool barTabCapture: true
            property bool barTabWeather: true
            property bool barTabMusic: true
            property bool barTabSystem: true
            property bool barTabTray: true
            property bool barTabCalendar: true

            property real widgetScale: 1.0
            property bool widgetCards: true
            property string widgetClockStyle: "digital"
            property bool widgetClockSeconds: false
            property string weatherCity: ""
            property bool widgetClockEnabled: true
            property real widgetClockX: 0.03
            property real widgetClockY: 0.05
            property bool widgetGreetingEnabled: true
            property real widgetGreetingX: 0.03
            property real widgetGreetingY: 0.42
            property bool widgetMediaEnabled: true
            property real widgetMediaX: 0.03
            property real widgetMediaY: 0.72
            property string widgetMediaMode: "player"
            property string widgetLyricsStyle: "column"
            property string widgetSystemStyle: "rings"
            property bool widgetSystemNet: true
            property bool widgetSystemUptime: true
            property bool widgetSystemProcess: true
            property bool widgetSystemEnabled: false
            property real widgetSystemX: 0.97
            property real widgetSystemY: 0.45
            property bool widgetWeatherEnabled: false
            property real widgetWeatherX: 0.97
            property real widgetWeatherY: 0.05
            property string widgetWeatherStyle: "classic"
            property bool widgetPhotoEnabled: false
            property real widgetPhotoX: 0.5
            property real widgetPhotoY: 0.3
            property string widgetPhotoPath: ""
            property string widgetPhotoStyle: "rounded"
            property int widgetPhotoInterval: 0
            property real widgetClockScale: 1.0
            property real widgetGreetingScale: 1.0
            property real widgetMediaScale: 1.0
            property real widgetSystemScale: 1.0
            property real widgetWeatherScale: 1.0
            property real widgetPhotoScale: 1.0

            property string launcherStyle: "panel"
            property bool launcherWeb: true
            property string launcherWebSearch: "duckduckgo"
            property bool dockEnabled: true
            property bool dockAutoHide: true
            property int dockIconSize: 44
            property bool dockMagnification: true
            property list<string> pinnedApps: [
                "org.kde.dolphin",
                "app.zen_browser.zen",
                "Alacritty",
                "org.kde.discover",
                "systemsettings"
            ]

            property bool gameModeAuto: false
            property bool gameModeInhibitIdle: true
            property var shortcutBindings: ({})

            property bool lockscreenBlur: true
            property bool lockscreenShowMedia: true
            property bool lockscreenClockSeconds: false

            property string wallpaperProvider: "auto"
            property string wallpaper: ""
            property int wallpaperParallax: 24
            property string wallpaperTransition: "fade"
            property string wallpaperDir: ""
        }
    }
}
