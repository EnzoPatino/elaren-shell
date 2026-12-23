import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../components"
import "../../services"

// Ventana del aviso "Avatar": se asoma desde la barra o, si está escondida,
// desde el borde de la pantalla. No recibe clics y existe solo mientras avisa.
PanelWindow {
    id: root

    property string edge: "top"
    property bool shown: false
    // Centro del reloj a lo largo del borde y distancia libre desde el borde.
    property real center: 0
    property real clearance: 0
    readonly property bool vertical: edge === "left" || edge === "right"

    signal finished()

    anchors {
        top: edge === "top" || vertical
        bottom: edge === "bottom"
        left: edge === "left" || !vertical
        right: edge === "right"
    }
    margins {
        top: vertical ? Math.round(center - implicitHeight / 2) : 0
        left: vertical ? 0 : Math.round(center - implicitWidth / 2)
    }
    implicitWidth: vertical ? 480 : 340
    implicitHeight: vertical ? 160 : 280
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // Encima de todo: el volumen también se cambia en pantalla completa.
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "elaren-notice"
    mask: Region {}

    property real progress: 0
    onShownChanged: slide()
    Component.onCompleted: slide()
    function slide(): void {
        progressAnim.easing.bezierCurve = shown ? Theme.anim.expressive : Theme.anim.emphasizedAccel;
        progressAnim.duration = shown ? Theme.anim.slow : Theme.anim.normal;
        progress = shown ? 1 : 0;
        if (shown) greet.restart();
        // Sin animaciones no hay final que esperar.
        if (!shown && Theme.anim.scale === 0) finished();
    }
    Behavior on progress {
        Anim {
            id: progressAnim
            onRunningChanged: if (!running && !root.shown) root.finished()
        }
    }

    Timer {
        id: greet
        interval: 120
        onTriggered: bubble.character.play(IslandNotices.current.kind === "track" ? "nod" : "bounce")
    }

    NoticeBubble {
        id: bubble

        // Escondida del todo → a `clearance` + un respiro del borde.
        readonly property real inside: (root.vertical ? width : height) * (root.progress - 1) + (root.clearance + 8) * root.progress

        notice: IslandNotices.current
        edge: root.edge
        x: root.edge === "left" ? inside : root.edge === "right" ? root.width - width - inside : (root.width - width) / 2
        // Al costado, el disco queda centrado en el reloj; arriba y abajo también.
        y: root.edge === "top" ? inside : root.edge === "bottom" ? root.height - height - inside : (root.height - height) / 2
        opacity: Math.min(1, root.progress * 2)
    }
}
