pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Visualizador de escritorio: barras estilo cava u ondas sobre el fondo de
// pantalla, debajo de las ventanas, mientras suena música.
//
// - Va en cualquier lugar de la pantalla y en cualquier dirección (las barras
//   crecen hacia arriba, abajo, izquierda o derecha): Config.visualizerX/Y,
//   visualizerLength y visualizerDirection.
// - Modo "acomodar" (Visualizer.placing): se arrastra con el ratón (con imán
//   a bordes y centro), la rueda cambia el largo y el clic derecho lo gira.
//   Esc o "Listo" termina. Entrada: Configuración → Visualizador → Mover, o
//   qs ipc -p <ruta>/shell.qml call visualizer place
// - Fuera de ese modo es una ventana del tamaño justo en la capa "Bottom",
//   que no recibe clics: el escritorio sigue usable.
// - Toma el color de la portada del tema que suena.
// - Aparece al reproducir y se desvanece al pausar; sin música no trabaja.
PanelWindow {
    id: root

    readonly property bool placing: Visualizer.placing
    readonly property real screenW: screen?.width ?? 1920
    readonly property real screenH: screen?.height ?? 1080

    VisualizerGeometry {
        id: geometry
        screenW: root.screenW
        screenH: root.screenH
    }

    // Acomodando: pantalla completa por encima de las ventanas (para poder
    // arrastrarlo a cualquier lado). Si no: ventana del tamaño del espectro,
    // ubicada con márgenes, debajo de las ventanas.
    anchors {
        top: true
        left: true
        bottom: placing
        right: placing
    }
    margins {
        left: placing ? 0 : geometry.x
        top: placing ? 0 : geometry.y
    }
    implicitWidth: placing ? screenW : geometry.width
    implicitHeight: placing ? screenH : geometry.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: placing ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.namespace: "elaren-visualizer"
    WlrLayershell.keyboardFocus: placing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Región de entrada vacía: los clics pasan al escritorio (salvo acomodando).
    Region { id: noInput }
    mask: placing ? null : noInput

    // Aparece con la música; al pausar espera un poco antes de irse.
    property real amount: 0
    // Visible solo si suena algo de verdad: con el audio silenciado o en un
    // silencio largo se oculta (si no, quedaba una línea plana en pantalla).
    readonly property bool active: (Media.playing && audible) || placing
    property bool audible: true
    readonly property bool hearing: Visualizer.level > 0.02
    onHearingChanged: {
        if (hearing) {
            silence.stop();
            audible = true;
        } else {
            silence.restart();
        }
    }
    Timer {
        id: silence
        interval: 2500
        onTriggered: root.audible = false
    }
    onActiveChanged: {
        fade.duration = active ? 700 : 1600;
        amount = active ? 1 : 0;
    }
    Component.onCompleted: amount = active ? 1 : 0
    Behavior on amount { NumberAnimation { id: fade; easing.type: Easing.InOutQuad } }

    // En el modo edición del escritorio lo dibuja VisualizerEditor.
    visible: (amount > 0.001 || placing) && !WidgetEditor.editing

    // ── Modo acomodar: fondo atenuado y guías ─────────────────────────────
    Rectangle {
        anchors.fill: parent
        visible: root.placing
        color: Qt.alpha("black", 0.35)

        Anim on opacity { running: root.placing; from: 0; to: 1; duration: Theme.anim.normal }
    }

    // Guías de imán (centro y bordes de la pantalla)
    Rectangle {
        visible: root.placing && drag.snapX !== null
        x: Math.round(drag.snapX ?? 0)
        width: 1
        height: parent.height
        color: Theme.primary
        opacity: 0.85
    }
    Rectangle {
        visible: root.placing && drag.snapY !== null
        y: Math.round(drag.snapY ?? 0)
        width: parent.width
        height: 1
        color: Theme.primary
        opacity: 0.85
    }

    // ── El espectro ───────────────────────────────────────────────────────
    Item {
        id: stage

        x: !root.placing ? 0 : drag.dragging ? drag.dragX : geometry.x
        y: !root.placing ? 0 : drag.dragging ? drag.dragY : geometry.y
        width: geometry.width
        height: geometry.height

        // Al acomodar, los cambios de tamaño y de lugar se animan.
        Behavior on x { enabled: root.placing && !drag.dragging; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
        Behavior on y { enabled: root.placing && !drag.dragging; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
        Behavior on width { enabled: root.placing; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
        Behavior on height { enabled: root.placing; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }

        // Marco mientras se acomoda
        Rectangle {
            anchors.fill: parent
            anchors.margins: -6
            visible: root.placing
            radius: 18
            color: Qt.alpha(Theme.primary, drag.dragging ? 0.12 : 0.06)
            border.width: 2
            border.color: Qt.alpha(Theme.primary, drag.dragging || drag.containsMouse ? 0.95 : 0.6)

            Behavior on color { CAnim {} }
            Behavior on border.color { CAnim {} }

            // Flecha que indica hacia dónde crecen las barras
            Rectangle {
                anchors.centerIn: parent
                width: 44
                height: 44
                radius: 22
                color: Theme.primary
                rotation: geometry.angle

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "arrow_upward"
                    color: Theme.textOnPrimary
                    font.pixelSize: 24
                    animateChange: false
                }
            }
        }

        VisualizerContent {
            geometry: geometry
            amount: root.amount
            animated: root.placing
        }

        // Arrastrar = mover · rueda = largo · clic derecho = girar
        MouseArea {
            id: drag

            property bool dragging: false
            property real grabX: 0
            property real grabY: 0
            property real dragX: 0
            property real dragY: 0
            property var snapX: null
            property var snapY: null

            anchors.fill: parent
            enabled: root.placing
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor

            // Busca un imán (borde o centro de la pantalla) para el
            // escenario en `pos` con tamaño `size`; devuelve la posición.
            function snap(pos: real, size: real, total: real, axis: string): real {
                const lines = [0, total / 2, total];
                let best = null;
                for (const offset of [0, size / 2, size]) {
                    for (const line of lines) {
                        const delta = line - (pos + offset);
                        if (Math.abs(delta) <= 14 && (!best || Math.abs(delta) < Math.abs(best.delta)))
                            best = { delta, line };
                    }
                }
                if (axis === "x") snapX = best ? best.line : null;
                else snapY = best ? best.line : null;
                return Math.max(0, Math.min(total - size, pos + (best ? best.delta : 0)));
            }

            onPressed: event => {
                if (event.button === Qt.RightButton) {
                    geometry.rotate(1);
                    return;
                }
                grabX = event.x;
                grabY = event.y;
                dragX = stage.x;
                dragY = stage.y;
                dragging = true;
            }
            onPositionChanged: event => {
                if (!dragging) return;
                const p = mapToItem(null, event.x, event.y);
                dragX = snap(p.x - grabX, stage.width, root.screenW, "x");
                dragY = snap(p.y - grabY, stage.height, root.screenH, "y");
            }
            onReleased: finish()
            onCanceled: finish()
            onWheel: event => {
                geometry.resize(event.angleDelta.y > 0 ? 0.04 : -0.04);
            }

            function finish(): void {
                if (!dragging) return;
                geometry.place(dragX, dragY);
                dragging = false;
                snapX = null;
                snapY = null;
            }
        }
    }

    // ── Barra de herramientas del modo acomodar ───────────────────────────
    component ToolButton: Rectangle {
        id: tool

        property string icon
        property string label
        property bool primary: false
        signal clicked()

        width: label ? toolRow.implicitWidth + 24 : 36
        height: 36
        radius: 18
        color: primary ? Theme.primary : Qt.alpha(Theme.text, 0.08)

        Row {
            id: toolRow
            anchors.centerIn: parent
            spacing: 6

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: tool.icon
                font.pixelSize: 20
                color: tool.primary ? Theme.textOnPrimary : Theme.text
                animateChange: false
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: tool.label !== ""
                text: tool.label
                font.weight: Font.Bold
                color: tool.primary ? Theme.textOnPrimary : Theme.text
            }
        }

        StateLayer {
            radius: 18
            onClicked: tool.clicked()
        }
    }

    Rectangle {
        id: toolbar

        visible: root.placing
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.placing ? Theme.bar.height + 24 : -height
        width: tools.implicitWidth + 20
        height: 56
        radius: 28
        color: Qt.alpha(Theme.surface, 0.96)
        border.color: Theme.glassBorder
        border.width: 1

        Behavior on y { Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }

        Row {
            id: tools
            anchors.centerIn: parent
            spacing: 8

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 6
                rightPadding: 6
                text: `Arrastrá para mover · rueda: ${geometry.round ? "tamaño" : "largo"} · clic derecho: girar`
                color: Theme.textMuted
                font.pixelSize: Theme.font.small
            }

            ToolButton { anchors.verticalCenter: parent.verticalCenter; icon: "rotate_left"; onClicked: geometry.rotate(-1) }
            ToolButton { anchors.verticalCenter: parent.verticalCenter; icon: "rotate_right"; onClicked: geometry.rotate(1) }
            ToolButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "remove"
                onClicked: geometry.resize(-0.1)
            }
            ToolButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "add"
                onClicked: geometry.resize(0.1)
            }
            ToolButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "check"
                label: "Listo"
                primary: true
                onClicked: Visualizer.placing = false
            }
        }
    }

    // Esc termina
    Item {
        focus: root.placing
        Keys.onEscapePressed: Visualizer.placing = false
        Keys.onReturnPressed: Visualizer.placing = false
    }
}
