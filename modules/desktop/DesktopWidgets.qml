pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Capa de widgets de escritorio: una sola ventana transparente a pantalla
// completa en la capa "Bottom" (encima del fondo, debajo de las ventanas).
//
// Todos los widgets viven acá adentro, así moverlos es puro QML (sin
// reubicar superficies) y va fluido. Mientras se arrastra uno, la capa
// muestra una grilla tenue y guías de alineación con imán (bordes y centro
// de la pantalla, y bordes/centros de los otros widgets).
//
// Modo edición (WidgetEditor, clic derecho sobre un widget): la capa entera
// toma el ratón, aparece una barra flotante para agregar widgets y salir, y
// cada widget muestra su asa de tamaño y el botón para quitarlo. Esc o un
// clic en el vacío terminan.
PanelWindow {
    id: root

    readonly property bool anyEnabled: Config.widgetClockEnabled || Config.widgetGreetingEnabled
        || (Config.widgetMediaEnabled && Media.available) || Config.widgetSystemEnabled || Config.widgetWeatherEnabled
        || Config.widgetPhotoEnabled
    readonly property bool editing: WidgetEditor.editing
    onEditingChanged: if (editing) canvas.forceActiveFocus()

    // Lo que se puede agregar desde la barra de edición.
    readonly property list<var> catalog: [
        { key: "Clock", name: "Reloj", icon: "schedule" },
        { key: "Greeting", name: "Saludo", icon: "waving_hand" },
        { key: "Media", name: "Música", icon: "album" },
        { key: "Photo", name: "Foto", icon: "photo" },
        { key: "System", name: "Sistema", icon: "monitor_heart" },
        { key: "Weather", name: "Clima", icon: "partly_cloudy_day" },
        { key: "Visualizer", name: "Visualizador", icon: "graphic_eq", setting: "visualizerEnabled" }
    ]
    // Preferencia que lo prende y lo apaga.
    function settingOf(entry: var): string {
        return entry.setting ?? `widget${entry.key}Enabled`;
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: anyEnabled || editing
    // Respeta la zona de la barra sin reservar espacio propio.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    // En edición sube por encima de las ventanas: si no, quedaba tapada.
    WlrLayershell.layer: editing ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.namespace: "elaren-widgets"
    // En edición toma el teclado para que Esc termine.
    WlrLayershell.keyboardFocus: editing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Solo los widgets reciben el ratón: sin máscara, la capa (a pantalla
    // completa) se tragaba todos los clics del escritorio de Plasma (menú
    // contextual, iconos, arrastrar archivos…). Mientras se arrastra uno, la
    // capa entera captura el ratón para que no se "escape" al moverlo rápido.
    mask: Region {
        item: canvas.activeWidget || root.editing ? canvas : null

        Region { item: clock.item as Item }
        Region { item: greeting.item as Item }
        Region { item: media.item as Item }
        Region { item: system.item as Item }
        Region { item: weather.item as Item }
        Region { item: photo.item as Item }
    }

    Item {
        id: canvas

        anchors.fill: parent

        // ── Estado del arrastre ───────────────────────────────────────────
        property Item activeWidget: null
        property list<real> guidesX: []
        property list<real> guidesY: []

        readonly property int margin: 24
        readonly property int threshold: 12
        readonly property int grid: 8

        readonly property list<Item> widgets: [clock.item, greeting.item, media.item, system.item, weather.item, photo.item]
            .filter(w => w !== null && w !== undefined)

        function beginDrag(widget: Item): void {
            activeWidget = widget;
        }

        function endDrag(widget: Item): void {
            if (activeWidget === widget) activeWidget = null;
            guidesX = [];
            guidesY = [];
        }

        // Busca la línea de guía más cercana a alguno de los bordes/centro
        // del widget (offsets) y devuelve el corrimiento necesario.
        function nearest(position: real, size: real, lines: list<real>): var {
            let best = null;
            for (const offset of [0, size / 2, size]) {
                for (const line of lines) {
                    const delta = line - (position + offset);
                    if (Math.abs(delta) <= threshold && (!best || Math.abs(delta) < Math.abs(best.delta)))
                        best = { delta, line };
                }
            }
            return best;
        }

        // Posición propuesta → posición final con imanes, y guías a mostrar.
        // `frame` es para lo que puede salirse de la capa (el visualizador usa
        // la pantalla entera): límites propios, con imán justo en sus bordes.
        function snap(widget: Item, px: real, py: real, frame: var): var {
            const minX = frame?.x ?? 0;
            const minY = frame?.y ?? 0;
            const fullW = frame?.width ?? width;
            const fullH = frame?.height ?? height;
            const maxX = Math.max(minX, minX + fullW - widget.width);
            const maxY = Math.max(minY, minY + fullH - widget.height);
            let x = Math.max(minX, Math.min(maxX, px));
            let y = Math.max(minY, Math.min(maxY, py));

            const inset = frame ? 0 : margin;
            const linesX = [minX + inset, minX + fullW / 2, minX + fullW - inset];
            const linesY = [minY + inset, minY + fullH / 2, minY + fullH - inset];
            for (const other of widgets) {
                if (other === widget) continue;
                linesX.push(other.x, other.x + other.width / 2, other.x + other.width);
                linesY.push(other.y, other.y + other.height / 2, other.y + other.height);
            }

            const bx = nearest(x, widget.width, linesX);
            const by = nearest(y, widget.height, linesY);
            if (bx) x += bx.delta; else x = Math.round(x / grid) * grid;
            if (by) y += by.delta; else y = Math.round(y / grid) * grid;

            guidesX = bx ? [bx.line] : [];
            guidesY = by ? [by.line] : [];
            return { x: Math.max(minX, Math.min(maxX, x)), y: Math.max(minY, Math.min(maxY, y)) };
        }

        focus: root.editing
        Keys.onEscapePressed: WidgetEditor.done()

        // En edición, un clic fuera de los widgets termina.
        MouseArea {
            anchors.fill: parent
            enabled: root.editing
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: WidgetEditor.done()
        }

        // ── Grilla tenue mientras se arrastra ─────────────────────────────
        Canvas {
            id: dots

            anchors.fill: parent
            opacity: canvas.activeWidget ? 0.5 : root.editing ? 0.25 : 0
            visible: opacity > 0.01

            Behavior on opacity { Anim { duration: Theme.anim.normal } }

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onVisibleChanged: if (visible) requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.fillStyle = Qt.alpha(Theme.text, 0.35);
                const step = 32;
                for (let x = step; x < width; x += step)
                    for (let y = step; y < height; y += step)
                        ctx.fillRect(x - 1, y - 1, 2, 2);
            }
        }

        // ── Guías de alineación ───────────────────────────────────────────
        Repeater {
            model: canvas.guidesX

            Rectangle {
                required property real modelData
                x: Math.round(modelData)
                width: 1
                height: canvas.height
                color: Theme.primary

                // Aparece con un fundido corto
                Anim on opacity { from: 0; to: 0.85; duration: Theme.anim.fast }
            }
        }

        Repeater {
            model: canvas.guidesY

            Rectangle {
                required property real modelData
                y: Math.round(modelData)
                width: canvas.width
                height: 1
                color: Theme.primary

                // Aparece con un fundido corto
                Anim on opacity { from: 0; to: 0.85; duration: Theme.anim.fast }
            }
        }

        // ── Visualizador ──────────────────────────────────────────────────
        // Solo en edición, y debajo de los widgets. El resto del tiempo tiene
        // su propia ventana (AudioVisualizer).
        Loader {
            active: root.editing && Config.visualizerEnabled
            sourceComponent: VisualizerEditor {
                area: canvas
                screenW: root.screen?.width ?? canvas.width
                screenH: root.screen?.height ?? canvas.height
                // Lo que la barra le saca a la capa por arriba o por la izquierda.
                originX: Config.barPosition === "left" ? Math.min(Theme.bar.reserve, screenW - canvas.width) : 0
                originY: Config.barPosition === "top" ? Math.min(Theme.bar.reserve, screenH - canvas.height) : 0
            }
        }

        // ── Widgets ───────────────────────────────────────────────────────
        // Loader en vez de crear todos: un widget apagado no consume nada.
        Loader {
            id: clock
            z: (item as DesktopWidget)?.dragging ? 10 : 0
            active: Config.widgetClockEnabled
            sourceComponent: ClockWidget { area: canvas }
        }

        Loader {
            id: greeting
            z: (item as DesktopWidget)?.dragging ? 10 : 0
            active: Config.widgetGreetingEnabled
            sourceComponent: GreetingWidget { area: canvas }
        }

        // La tarjeta de música solo aparece si hay un reproductor abierto.
        Loader {
            id: media
            z: (item as DesktopWidget)?.dragging ? 10 : 0
            active: Config.widgetMediaEnabled && Media.available
            sourceComponent: NowPlayingWidget { area: canvas }
        }

        Loader {
            id: system
            z: (item as DesktopWidget)?.dragging ? 10 : 0
            active: Config.widgetSystemEnabled
            sourceComponent: SystemMonitorWidget { area: canvas }
        }

        Loader {
            id: weather
            z: (item as DesktopWidget)?.dragging ? 10 : 0
            active: Config.widgetWeatherEnabled
            sourceComponent: WeatherWidget { area: canvas }
        }

        Loader {
            id: photo
            z: (item as DesktopWidget)?.dragging ? 10 : 0
            active: Config.widgetPhotoEnabled
            sourceComponent: PhotoWidget { area: canvas }
        }

        // ── Barra de edición ──────────────────────────────────────────────
        Rectangle {
            id: toolbar

            readonly property var missing: root.catalog.filter(w => !Config[root.settingOf(w)])

            anchors.horizontalCenter: parent.horizontalCenter
            y: root.editing ? canvas.margin : -height - canvas.margin
            z: 20
            width: toolbarRow.implicitWidth + 16
            height: 52
            radius: height / 2
            color: Qt.alpha(Theme.surface, 0.92)
            border.width: 1
            border.color: Qt.alpha("white", 0.08)
            opacity: root.editing ? 1 : 0
            visible: opacity > 0.01

            Behavior on y { Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
            Behavior on opacity { Anim {} }
            Behavior on width { Anim { easing.bezierCurve: Theme.anim.expressive } }

            // Que los clics en la barra no la cierren.
            MouseArea { anchors.fill: parent }

            Row {
                id: toolbarRow

                anchors.centerIn: parent
                spacing: 8

                MaterialIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 8
                    text: "edit"
                    color: Theme.primary
                    animateChange: false
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    rightPadding: 6

                    StyledText {
                        text: "Editando el escritorio"
                        font.weight: Font.Bold
                    }
                    StyledText {
                        text: "Arrastrá para mover · tirá de la esquina para el tamaño"
                        color: Theme.textMuted
                        font.pixelSize: 10
                    }
                }

                // Uno por cada widget apagado
                Repeater {
                    model: toolbar.missing

                    ToolbarButton {
                        required property var modelData
                        icon: "add"
                        label: modelData.name
                        onClicked: Config[root.settingOf(modelData)] = true
                    }
                }

                ToolbarButton {
                    icon: "check"
                    label: "Listo"
                    filled: true
                    onClicked: WidgetEditor.done()
                }
            }
        }
    }

    component ToolbarButton: Rectangle {
        id: button

        property string icon
        property string label
        property bool filled: false
        signal clicked()

        anchors.verticalCenter: parent?.verticalCenter
        width: buttonRow.implicitWidth + 24
        height: 36
        radius: 18
        color: filled ? Theme.primary : Qt.alpha(Theme.primary, 0.14)

        Row {
            id: buttonRow
            anchors.centerIn: parent
            spacing: 4

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: button.icon
                font.pixelSize: 16
                color: button.filled ? Theme.textOnPrimary : Theme.primary
                animateChange: false
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: button.label
                font.weight: Font.Bold
                color: button.filled ? Theme.textOnPrimary : Theme.primary
            }
        }

        StateLayer {
            radius: 18
            onClicked: button.clicked()
        }
    }
}
