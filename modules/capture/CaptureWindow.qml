pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../components"
import "../../services"

// Una pantalla del capturador (services/ScreenCapture.qml). Muestra la
// imagen congelada de su pantalla; en modo región se elige arrastrando, en
// los demás se guarda sola apenas llega la imagen.
//
// La imagen congelada es igual a lo que ya había en pantalla: en los modos
// sin selección la ventana no se nota y no recibe clics.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    readonly property string name: modelData.name
    readonly property bool selecting: ScreenCapture.mode === "region" && ScreenCapture.chosen === ""
    readonly property var shot: ScreenCapture.shotFor(name)
    property bool taking: false

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "elaren-capture"
    WlrLayershell.keyboardFocus: selecting ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Region { id: noInput }
    mask: selecting ? null : noInput

    // ── Imagen congelada y recorte ───────────────────────────────────────
    // Se guarda `shotArea`: recorta a su tamaño la imagen de toda la pantalla.
    Item {
        id: shotArea

        property rect area: Qt.rect(0, 0, root.width, root.height)
        x: area.x
        y: area.y
        width: area.width
        height: area.height
        clip: true

        ScreencopyView {
            id: frame
            x: -shotArea.x
            y: -shotArea.y
            width: root.width
            height: root.height
            captureSource: root.screen
            live: false
            paintCursor: false
        }
    }

    function take(area: var): void {
        if (taking) return;
        taking = true;
        shotArea.area = area
            ? Qt.rect(Math.round(area.x), Math.round(area.y), Math.round(area.width), Math.round(area.height))
            : Qt.rect(0, 0, root.width, root.height);
        grabLater.restart();
    }

    // Se captura sola en cuanto llega la imagen (o al elegir la región).
    function maybeTake(): void {
        if (frame.hasContent && shot !== undefined) take(shot);
    }
    onShotChanged: maybeTake()
    Connections {
        target: frame
        function onHasContentChanged(): void { root.maybeTake(); }
    }

    // Un par de cuadros para que el recorte nuevo ya esté dibujado.
    Timer {
        id: grabLater
        interval: 60
        onTriggered: {
            // Píxeles reales de la pantalla, no los lógicos (escalado).
            const scale = frame.sourceSize.width > 0 ? frame.sourceSize.width / root.width : 1;
            const size = Qt.size(Math.max(1, Math.round(shotArea.width * scale)), Math.max(1, Math.round(shotArea.height * scale)));
            const started = shotArea.grabToImage(result => {
                ScreenCapture.report(root.name, result.saveToFile(ScreenCapture.fileFor(root.name)));
            }, size);
            if (!started) ScreenCapture.report(root.name, false);
        }
    }

    // Si el compositor no entrega la imagen, no dejar una ventana invisible
    // tomando el teclado.
    Timer {
        running: !frame.hasContent
        interval: 3000
        // Con varias pantallas, avisa solo la primera que se rinde.
        onTriggered: if (ScreenCapture.active) ScreenCapture.fail("Hyprland no entregó la imagen de la pantalla")
    }

    // ── Selección de región ──────────────────────────────────────────────
    Item {
        id: picker

        anchors.fill: parent
        visible: root.selecting && frame.hasContent
        focus: true

        property point from: Qt.point(0, 0)
        property point to: Qt.point(0, 0)
        property bool dragging: false
        readonly property rect sel: Qt.rect(Math.min(from.x, to.x), Math.min(from.y, to.y),
            Math.abs(to.x - from.x), Math.abs(to.y - from.y))
        readonly property bool hasSel: dragging && sel.width >= 4 && sel.height >= 4

        Keys.onEscapePressed: ScreenCapture.cancel()

        // Oscurece todo menos la selección.
        readonly property color scrim: Qt.alpha("black", 0.45)
        Rectangle {
            x: 0; y: 0
            width: parent.width
            height: picker.hasSel ? picker.sel.y : parent.height
            color: picker.scrim
        }
        Rectangle {
            visible: picker.hasSel
            x: 0; y: picker.sel.y + picker.sel.height
            width: parent.width
            height: parent.height - y
            color: picker.scrim
        }
        Rectangle {
            visible: picker.hasSel
            x: 0; y: picker.sel.y
            width: picker.sel.x
            height: picker.sel.height
            color: picker.scrim
        }
        Rectangle {
            visible: picker.hasSel
            x: picker.sel.x + picker.sel.width; y: picker.sel.y
            width: parent.width - x
            height: picker.sel.height
            color: picker.scrim
        }

        Rectangle {
            visible: picker.hasSel
            x: picker.sel.x - border.width
            y: picker.sel.y - border.width
            width: picker.sel.width + border.width * 2
            height: picker.sel.height + border.width * 2
            color: "transparent"
            border.width: 2
            border.color: Theme.primary
        }

        // Tamaño en píxeles de la pantalla.
        Rectangle {
            visible: picker.hasSel
            readonly property real scale: frame.sourceSize.width > 0 ? frame.sourceSize.width / root.width : 1
            x: Math.min(picker.sel.x, parent.width - width - Theme.spacing.small)
            y: picker.sel.y + picker.sel.height + height + Theme.spacing.small > parent.height
                ? picker.sel.y - height - Theme.spacing.small
                : picker.sel.y + picker.sel.height + Theme.spacing.small
            width: sizeText.implicitWidth + Theme.spacing.normal * 2
            height: sizeText.implicitHeight + Theme.spacing.small * 2
            radius: Theme.radius.small
            color: Theme.glass

            StyledText {
                id: sizeText
                anchors.centerIn: parent
                text: `${Math.round(picker.sel.width * parent.scale)} × ${Math.round(picker.sel.height * parent.scale)}`
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.small
            }
        }

        // Ayuda arriba, mientras no se arrastra.
        Rectangle {
            visible: !picker.dragging
            anchors.horizontalCenter: parent.horizontalCenter
            y: 48
            width: hint.implicitWidth + Theme.spacing.large * 2
            height: hint.implicitHeight + Theme.spacing.normal * 2
            radius: height / 2
            color: Theme.glass
            border.width: 1
            border.color: Theme.glassBorder

            StyledText {
                id: hint
                anchors.centerIn: parent
                text: "Arrastrá para elegir la región · Esc o clic derecho cancelan"
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.CrossCursor
            hoverEnabled: true
            onEntered: picker.forceActiveFocus()
            onPressed: mouse => {
                if (mouse.button === Qt.RightButton) {
                    ScreenCapture.cancel();
                    return;
                }
                picker.from = Qt.point(mouse.x, mouse.y);
                picker.to = picker.from;
                picker.dragging = true;
            }
            onPositionChanged: mouse => {
                if (picker.dragging) picker.to = Qt.point(mouse.x, mouse.y);
            }
            onReleased: mouse => {
                if (mouse.button !== Qt.LeftButton || !picker.dragging) return;
                const ok = picker.hasSel;
                const area = picker.sel;
                picker.dragging = false;
                // Un clic sin arrastrar no elige nada: se sigue eligiendo.
                if (ok) ScreenCapture.choose(root.name, { x: area.x, y: area.y, width: area.width, height: area.height });
            }
        }
    }
}
