//@ pragma UseQApplication
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import "modules/background"
import "modules/bar"
import "modules/capture"
import "modules/desktop"
import "modules/dock"
import "modules/launcher"
import "modules/power"
import "modules/settings"
import "modules/wallpaper"
import "config"
import "services"
import "theme"

// Elaren — punto de entrada. Fondo, barra y dock en cada pantalla.
ShellRoot {
    // Instancia concreta para que el proceso del portal viva junto con Elaren.
    GlobalShortcuts { id: globalShortcuts }

    // Un único lanzador; se abre en la pantalla del puntero (AppLauncher).
    LauncherWindow {}

    // Panel de Configuración (engranaje del lanzador o clic derecho en "Apps")
    SettingsWindow {
        shortcutService: globalShortcuts
    }

    // Servicios con IPC propio que ningún módulo visible instancia de
    // entrada: se crean acá para que `qs ipc call gamemode …` y
    // `… lockscreen …`, `… bar …` y `… caffeine …` respondan desde el arranque, para mantener
    // sincronizada la pantalla de bloqueo y para que los colores sigan al
    // fondo de pantalla (Configuración → Apariencia).
    readonly property list<QtObject> eagerServices: [GameMode, LockScreen, SessionLock, BarControl, WallpaperColors, Caffeine]

    // Capturador de pantalla de Hyprland (services/ScreenCapture.qml): una
    // ventana por pantalla que interviene, solo mientras se captura.
    Variants {
        model: ScreenCapture.active ? ScreenCapture.screens : []

        CaptureWindow {}
    }

    // Carrusel de fondos (call wallpapers toggle): solo existe abierto. Va en
    // la pantalla enfocada si el compositor la informa (Hyprland); si no, en
    // la primera.
    LazyLoader {
        active: WallpaperCarousel.shown

        WallpaperCarouselWindow {
            screen: Quickshell.screens.find(s => s.name === WallpaperCarousel.screenName) ?? Quickshell.screens[0]
        }
    }

    // Bloqueo de sesión propio (Hyprland; en Plasma bloquea kscreenlocker).
    // Se carga por ruta para que, donde no hace falta, Quickshell no tenga
    // que traer sus módulos de PAM y de bloqueo.
    LazyLoader {
        active: SessionLock.supported
        source: SessionLock.supported ? Qt.resolvedUrl("modules/lock/SessionLockScreen.qml") : ""
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen

            required property var modelData

            // Widgets de escritorio en cada pantalla conectada. Comparten
            // las posiciones relativas guardadas en Configuración → Widgets.
            // El modo gaming los descarga.
            LazyLoader {
                active: !GameMode.active

                DesktopWidgets {
                    screen: perScreen.modelData
                }
            }

            LazyLoader {
                active: Wallpaper.drawsOwn

                Background {
                    screen: perScreen.modelData
                }
            }

            // Barras/ondas sobre el fondo mientras suena música
            LazyLoader {
                active: Config.visualizerEnabled && !GameMode.active

                AudioVisualizer {
                    screen: perScreen.modelData
                }
            }

            // La barra se dibuja a pantalla completa (para que la isla crezca
            // libre); BarReserve es la que reserva su lugar a las ventanas.
            BarReserve {
                screen: perScreen.modelData
            }

            Bar {
                screen: perScreen.modelData
            }

            // Animaciones de bloquear / suspender / salir / reiniciar / apagar
            PowerOverlay {
                screen: perScreen.modelData
            }

            // El lugar del dock, aparte de su ventana (ver DockReserve).
            LazyLoader {
                active: Config.dockEnabled && !Theme.dock.autoHide

                DockReserve {
                    screen: perScreen.modelData
                }
            }

            LazyLoader {
                active: Config.dockEnabled

                Dock {
                    screen: perScreen.modelData
                }
            }
        }
    }
}
