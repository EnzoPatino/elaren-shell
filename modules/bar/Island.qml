pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../config"
import "../../services"

// Contenido de la isla desplegada: pestañas arriba y la vista elegida abajo.
// La forma de vidrio la dibuja la barra; esto es solo lo de adentro.
//
// Las vistas viven en un Loader que solo está activo mientras la isla se ve:
// cerrada, no queda ni el visualizador ni la búsqueda de letra trabajando.
Item {
    id: root

    property bool active: false
    // "home" | "capture" | "music" | "weather" | "system" | "tray" | "calendar"
    property string tab: "home"
    // Ventana de la barra: los menús de la bandeja se abren sobre ella.
    property var barWindow
    property real lookX: 0
    property real lookY: 0

    signal closeRequested()

    // Cuáles y en qué orden: Configuración → Barra, o arrastrándolas acá.
    readonly property var tabs: IslandTabs.visibleTabs

    readonly property bool mediaTab: tab === "music"

    // Si la pestaña elegida deja de estar (se apagó, o se cerró el
    // reproductor), se vuelve a la primera: nunca queda una vista vacía.
    function ensureTab(): void {
        if (!tabs.some(t => t.id === tab)) tab = tabs[0].id;
    }
    onTabsChanged: {
        order.cancel();
        ensureTab();
    }
    onTabChanged: ensureTab()

    implicitWidth: Math.max(tabRow.implicitWidth + closeButton.width * 2 + Theme.spacing.small + Theme.spacing.normal, view.implicitWidth) + Theme.spacing.large * 2
    implicitHeight: Theme.spacing.large + tabRow.height + Theme.spacing.normal + view.implicitHeight + Theme.spacing.large

    // ── Pestañas ──────────────────────────────────────────────────────────
    // Clic: abrir · Arrastrar: cambiar de lugar · Clic derecho: agregar o
    // quitar (Configuración → Barra).
    DragOrder {
        id: order
        spacing: tabRow.spacing
        onMoved: (from, to) => IslandTabs.move(root.tabs[from].id, root.tabs[to].id)
    }

    Row {
        id: tabRow

        x: Theme.spacing.large
        y: Theme.spacing.large
        height: 32
        spacing: Theme.spacing.small

        Repeater {
            id: tabButtons
            model: root.tabs

            Rectangle {
                id: tabButton

                required property var modelData
                required property int index
                readonly property bool held: order.from === index
                readonly property bool current: root.tab === modelData.id

                width: tabContent.implicitWidth + 24
                height: 32
                radius: Theme.radius.full
                // Opaca mientras la llevás: pasa por encima de las otras.
                color: held ? Theme.surfaceHigh : current ? Qt.alpha(Theme.primary, 0.2) : Qt.alpha(Theme.text, 0.05)
                border.width: 1
                border.color: current || held ? Qt.alpha(Theme.primary, 0.45) : "transparent"
                z: held ? 1 : 0
                scale: held ? 1.05 : 1

                transform: Translate {
                    x: order.shift(tabButton.index)
                    // Las demás se corren con animación; la que llevás sigue
                    // al ratón. Al soltar se rearma la fila: ahí no se anima.
                    Behavior on x { enabled: order.dragging && !tabButton.held; Anim { duration: Theme.anim.fast } }
                }

                Behavior on scale { Anim { duration: Theme.anim.fast } }
                Behavior on color { CAnim {} }
                Behavior on border.color { CAnim {} }

                Row {
                    id: tabContent
                    anchors.centerIn: parent
                    spacing: 6

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tabButton.modelData.icon
                        font.pixelSize: 16
                        color: tabButton.current ? Theme.primary : Theme.textMuted
                        animateChange: false
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tabButton.modelData.label
                        color: tabButton.current ? Theme.text : Theme.textMuted
                        font.weight: tabButton.current ? Font.DemiBold : Font.Medium
                    }
                }

                StateLayer {
                    radius: Theme.radius.full
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    preventStealing: true

                    property real grabX: 0
                    // Hubo arrastre: soltar no cuenta como clic.
                    property bool dragged: false

                    onPressed: event => {
                        grabX = mapToItem(tabRow, event.x, event.y).x;
                        dragged = false;
                    }
                    onPositionChanged: event => {
                        if (!(pressedButtons & Qt.LeftButton)) return;
                        const wanted = mapToItem(tabRow, event.x, event.y).x - grabX;
                        if (!dragged) {
                            if (Math.abs(wanted) < Qt.styleHints.startDragDistance) return;
                            dragged = true;
                            const slots = [];
                            for (let i = 0; i < tabButtons.count; i++) slots.push({ start: tabButtons.itemAt(i).x, size: tabButtons.itemAt(i).width });
                            order.begin(tabButton.index, slots);
                        }
                        if (tabButton.held) order.offset = Math.max(-tabButton.x, Math.min(tabRow.width - tabButton.width - tabButton.x, wanted));
                    }
                    onClicked: event => {
                        if (dragged) return;
                        if (event.button === Qt.RightButton) {
                            root.closeRequested();
                            Settings.show("bar");
                            return;
                        }
                        root.tab = tabButton.modelData.id;
                    }
                    onReleased: if (dragged) Qt.callLater(order.end)
                    onCanceled: order.cancel()
                }
            }
        }
    }

    // Configuración: siempre a mano, en cualquier pestaña.
    Rectangle {
        anchors.right: closeButton.left
        anchors.rightMargin: Theme.spacing.small
        y: Theme.spacing.large
        width: 32
        height: 32
        radius: 16
        color: Qt.alpha(Theme.text, 0.05)

        MaterialIcon {
            anchors.centerIn: parent
            text: "settings"
            font.pixelSize: 18
            color: Theme.textMuted
            animateChange: false
        }

        StateLayer {
            radius: 16
            onClicked: {
                root.closeRequested();
                Settings.show("");
            }
        }
    }

    // Volver a la barra
    Rectangle {
        id: closeButton

        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing.large
        y: Theme.spacing.large
        width: 32
        height: 32
        radius: 16
        color: Qt.alpha(Theme.text, 0.05)

        MaterialIcon {
            anchors.centerIn: parent
            text: "expand_less"
            font.pixelSize: 20
            color: Theme.textMuted
            animateChange: false
        }

        StateLayer {
            radius: 16
            onClicked: root.closeRequested()
        }
    }

    // ── Vista ─────────────────────────────────────────────────────────────
    Loader {
        id: view

        x: (root.width - width) / 2
        y: tabRow.y + tabRow.height + Theme.spacing.normal
        active: root.active
        sourceComponent: root.tab === "capture" ? captureView : root.tab === "calendar" ? calendarView : root.tab === "weather" ? weatherView : root.tab === "system" ? systemView : root.tab === "tray" ? trayView : root.mediaTab ? musicView : homeView

        // Cambio de vista: entra con un leve fundido.
        onLoaded: if (item) fadeIn.restart()
        NumberAnimation { id: fadeIn; target: view; property: "opacity"; from: 0; to: 1; duration: Theme.anim.normal }
    }

    Component {
        id: homeView
        HomeView {
            lookX: root.lookX
            lookY: root.lookY
        }
    }

    Component {
        id: musicView
        NowPlayingView {
            onDismissed: root.closeRequested()
        }
    }

    Component {
        id: captureView
        CaptureView {}
    }

    Component {
        id: calendarView
        CalendarView {}
    }

    Component {
        id: weatherView
        WeatherView {}
    }

    Component {
        id: trayView
        TrayView {
            barWindow: root.barWindow
        }
    }

    Component {
        id: systemView
        SystemView {
            onDismissed: root.closeRequested()
        }
    }
}
