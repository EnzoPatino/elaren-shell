pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// El visualizador dentro del modo edición del escritorio. Mientras dura, la
// ventana de siempre (AudioVisualizer) se esconde y se lo dibuja acá, debajo
// de los widgets: así se acomoda igual que ellos y no les tapa los clics.
//
// Se arrastra para moverlo, la rueda cambia el largo, la esquina el tamaño, y
// en el centro están los botones para girarlo y quitarlo.
Item {
    id: root

    // Capa contenedora (el lienzo de DesktopWidgets)
    required property var area
    required property real screenW
    required property real screenH
    // Dónde empieza la capa en la pantalla: los widgets respetan el lugar de la
    // barra, pero el visualizador puede ir en cualquier lado.
    required property real originX
    required property real originY

    property bool dragging: false
    property bool resizing: false
    property real dragX: 0
    property real dragY: 0

    // El asa va en la esquina que mira al centro de la pantalla, para que haya
    // lugar hacia donde agrandarlo; la opuesta queda quieta.
    property bool handleLeft: false
    property bool handleTop: false
    property real fixedX: 0
    property real fixedY: 0

    function pickCorner(): void {
        handleLeft = x + width / 2 > area.width / 2 + 1;
        handleTop = y + height / 2 > area.height / 2 + 1;
    }

    // Lo que se ve dentro de la capa, para no perder los controles afuera.
    readonly property real visibleLeft: Math.max(0, -x)
    readonly property real visibleTop: Math.max(0, -y)
    readonly property real visibleRight: Math.min(width, area.width - x)
    readonly property real visibleBottom: Math.min(height, area.height - y)

    x: dragging ? dragX : resizing ? (handleLeft ? fixedX - width : fixedX) : geometry.x - originX
    y: dragging ? dragY : resizing ? (handleTop ? fixedY - height : fixedY) : geometry.y - originY
    width: geometry.width
    height: geometry.height
    opacity: area.activeWidget && area.activeWidget !== root ? 0.5 : 1

    readonly property bool animated: settled && !dragging && !resizing
    // Recién creado aparece en su lugar, sin entrar volando.
    property bool settled: false
    Timer {
        interval: 100
        running: true
        onTriggered: root.settled = true
    }
    Behavior on x { enabled: root.animated; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
    Behavior on y { enabled: root.animated; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
    Behavior on width { enabled: root.animated; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
    Behavior on height { enabled: root.animated; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
    Behavior on opacity { Anim {} }

    VisualizerGeometry {
        id: geometry
        screenW: root.screenW
        screenH: root.screenH
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.large
        color: Qt.alpha(Theme.primary, root.dragging ? 0.12 : 0.05)
        border.width: root.dragging || root.resizing ? 2 : 1.5
        border.color: Qt.alpha(Theme.primary, root.dragging || root.resizing ? 0.9 : 0.55)

        Behavior on color { CAnim {} }
        Behavior on border.color { CAnim {} }
    }

    VisualizerContent {
        geometry: geometry
        animated: root.animated
    }

    MouseArea {
        id: drag

        property real grabX: 0
        property real grabY: 0

        anchors.fill: parent
        preventStealing: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onPressed: event => {
            // Como en los widgets: el clic derecho termina la edición.
            if (event.button === Qt.RightButton) {
                WidgetEditor.done();
                return;
            }
            grabX = event.x;
            grabY = event.y;
            root.dragX = root.x;
            root.dragY = root.y;
            root.dragging = true;
            root.area.beginDrag(root);
        }
        onPositionChanged: event => {
            if (!root.dragging) return;
            const p = mapToItem(root.area, event.x, event.y);
            const snapped = root.area.snap(root, p.x - grabX, p.y - grabY,
                Qt.rect(-root.originX, -root.originY, root.screenW, root.screenH));
            root.dragX = snapped.x;
            root.dragY = snapped.y;
        }
        onReleased: finish()
        onCanceled: finish()
        onWheel: event => geometry.resize(event.angleDelta.y > 0 ? 0.04 : -0.04)

        function finish(): void {
            if (!root.dragging) return;
            geometry.place(root.dragX + root.originX, root.dragY + root.originY);
            root.dragging = false;
            root.area.endDrag(root);
        }
    }

    // Girar y quitar, en el centro de lo que se ve
    Row {
        x: (root.visibleLeft + root.visibleRight - width) / 2
        y: (root.visibleTop + root.visibleBottom - height) / 2
        spacing: Theme.spacing.normal
        opacity: root.dragging || root.resizing ? 0 : 1
        visible: opacity > 0.01

        Behavior on opacity { Anim { duration: Theme.anim.fast } }

        EditButton {
            objectName: "rotate"
            icon: "rotate_right"

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: geometry.rotate(1)
            }
        }
        EditButton {
            objectName: "remove"
            icon: "close"
            danger: true

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Config.visualizerEnabled = false
            }
        }
    }

    // Asa de tamaño
    EditButton {
        id: handle

        readonly property bool atLeft: root.resizing ? root.handleLeft : root.x + root.width / 2 > root.area.width / 2 + 1
        readonly property bool atTop: root.resizing ? root.handleTop : root.y + root.height / 2 > root.area.height / 2 + 1

        objectName: "handle"
        x: atLeft ? root.visibleLeft : root.visibleRight - width
        y: atTop ? root.visibleTop : root.visibleBottom - height
        icon: "open_in_full"
        // El ícono apunta de arriba a la derecha a abajo a la izquierda.
        iconRotation: atLeft === atTop ? 90 : 0
        opacity: root.dragging ? 0 : 1

        MouseArea {
            id: resizer

            // Del puntero a la esquina, para que no salte al agarrarla.
            property real gapX: 0
            property real gapY: 0

            anchors.fill: parent
            enabled: !root.dragging
            preventStealing: true
            cursorShape: handle.atLeft === handle.atTop ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor

            onPressed: event => {
                const p = mapToItem(root.area, event.x, event.y);
                root.pickCorner();
                gapX = (root.handleLeft ? root.x : root.x + root.width) - p.x;
                gapY = (root.handleTop ? root.y : root.y + root.height) - p.y;
                root.fixedX = root.handleLeft ? root.x + root.width : root.x;
                root.fixedY = root.handleTop ? root.y + root.height : root.y;
                geometry.liveLength = geometry.length;
                geometry.liveReach = geometry.reach;
                root.resizing = true;
                root.area.beginDrag(root);
            }
            onPositionChanged: event => {
                if (!root.resizing) return;
                const p = mapToItem(root.area, event.x, event.y);
                const w = Math.abs(p.x + gapX - root.fixedX);
                const h = Math.abs(p.y + gapY - root.fixedY);
                if (geometry.round) {
                    geometry.liveReach = geometry.clampReach(Math.max(w, h) / Visualizer.ringRatio);
                    return;
                }
                const along = geometry.horizontal ? w / root.screenW : h / root.screenH;
                geometry.liveLength = geometry.clampLength(along);
                geometry.liveReach = geometry.clampReach((geometry.horizontal ? h : w) - geometry.headroom);
            }
            onReleased: finish()
            onCanceled: finish()

            function finish(): void {
                if (!root.resizing) return;
                // El tamaño ya es el final: se guarda todo junto y no salta.
                geometry.place(root.x + root.originX, root.y + root.originY);
                Config.visualizerHeight = geometry.liveReach;
                if (!geometry.round) Config.visualizerLength = geometry.liveLength;
                geometry.liveLength = -1;
                geometry.liveReach = -1;
                root.resizing = false;
                root.area.endDrag(root);
            }
        }
    }

    component EditButton: Rectangle {
        id: button

        property string icon
        property bool danger: false
        property real iconRotation: 0

        width: 30
        height: 30
        radius: 15
        color: danger ? Theme.error : Theme.primary
        border.width: 2
        border.color: Theme.surface

        MaterialIcon {
            anchors.centerIn: parent
            rotation: button.iconRotation
            text: button.icon
            font.pixelSize: 16
            color: button.danger ? Theme.surface : Theme.textOnPrimary
            animateChange: false
        }
    }
}
