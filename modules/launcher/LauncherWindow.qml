pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Lanzador en los estilos Panel y Barra (Config.launcherStyle). Gota y
// Píldoras los muestra la barra (modules/bar/Bar.qml). Qué se puede escribir:
// services/LauncherSearch.qml; teclas y selección: LauncherState.
PanelWindow {
    id: root

    readonly property alias state: launcher
    // Los otros dos estilos salen de la barra (modules/bar/Bar.qml).
    readonly property bool ownStyle: ["panel", "bar"].includes(Config.launcherStyle)
    readonly property bool wanted: AppLauncher.open && ownStyle
    property real progress: 0

    screen: Quickshell.screens.find(s => s.name === AppLauncher.screenName) ?? Quickshell.screens[0]
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: progress > 0.001 || wanted
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "elaren-launcher"
    WlrLayershell.keyboardFocus: wanted ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property Region blurArea: Region {
        item: view
        radius: 28
    }
    BackgroundEffect.blurRegion: Theme.gaming ? null : blurArea

    onWantedChanged: {
        progressAnim.easing.bezierCurve = wanted ? Theme.anim.expressive : Theme.anim.emphasizedAccel;
        progressAnim.duration = wanted ? Theme.anim.slow : Theme.anim.normal;
        progress = wanted ? 1 : 0;
        if (!wanted) return;
        launcher.reset();
        (view.item as PanelView)?.grab();
        (view.item as SpotlightView)?.grab();
    }

    Behavior on progress { Anim { id: progressAnim } }

    LauncherState {
        id: launcher
        onCloseRequested: AppLauncher.hide()
    }

    // Fondo oscurecido; clic fuera cierra.
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.4 * Math.min(1, root.progress)

        MouseArea {
            anchors.fill: parent
            onClicked: AppLauncher.hide()
        }
    }

    Loader {
        id: view

        readonly property bool compact: Config.launcherStyle === "bar"

        // Existe solo mientras se ve.
        active: root.visible && root.ownStyle
        sourceComponent: compact ? spotlight : panel
        width: Math.min(item?.implicitWidth ?? 0, root.width - 80)
        height: Math.min(item?.implicitHeight ?? 0, root.height - 120)
        anchors.horizontalCenter: parent.horizontalCenter
        // La Barra queda fija de arriba: al crecer no se mueve lo que escribís.
        y: compact ? root.height * 0.2 : (root.height - height) / 2
        opacity: Math.min(1, root.progress)
        scale: 0.9 + 0.1 * root.progress
        transform: Translate { y: 40 * (1 - root.progress) }

        onLoaded: Qt.callLater(() => {
            (item as PanelView)?.grab();
            (item as SpotlightView)?.grab();
        })
    }

    Component { id: panel; PanelView { launcher: root.state } }
    Component { id: spotlight; SpotlightView { launcher: root.state } }
}
