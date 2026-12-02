pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Carrusel de fondos (WallpaperCarousel). Una tira abajo con el fondo
// elegido de vista previa a pantalla completa; arriba, las carpetas.
//   ← → / rueda: recorrer · Tab: otra carpeta · Enter o clic: ponerlo ·
//   Esc o clic afuera: salir sin cambiar nada.
//
// Rendimiento: solo existe abierto (LazyLoader en shell.qml). PathView crea
// únicamente las tarjetas visibles; cada miniatura se decodifica chica y la
// vista previa grande se carga recién cuando la selección se queda quieta.
// Los videos se muestran con su miniatura: se reproducen al ponerlos.
PanelWindow {
    id: root

    property real progress: 0
    Behavior on progress { Anim { id: progressAnim } }
    Component.onCompleted: {
        progressAnim.easing.bezierCurve = Theme.anim.expressive;
        progressAnim.duration = Theme.anim.slow;
        progress = 1;
        keys.forceActiveFocus();
    }

    Connections {
        target: WallpaperCarousel
        function onOpenChanged() {
            if (WallpaperCarousel.open) return;
            progressAnim.easing.bezierCurve = Theme.anim.emphasizedAccel;
            progressAnim.duration = Theme.anim.normal;
            root.progress = 0;
        }
    }
    onProgressChanged: if (progress < 0.001 && !WallpaperCarousel.open) WallpaperCarousel.shown = false

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "elaren-wallpapers"
    WlrLayershell.keyboardFocus: WallpaperCarousel.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var items: WallpaperCarousel.items
    readonly property var focused: items[carousel.currentIndex] ?? null

    function urlFor(path: string): string {
        if (!path) return "";
        if (Wallpaper.thumbsFailed[path]) return "";
        const url = Wallpaper.toUrl(path);
        return path.startsWith(Wallpaper.thumbDir) ? `${url}?v=${Wallpaper.thumbsVersion}` : url;
    }

    // Miniatura (chica) y vista previa (grande: la imagen misma o, para
    // videos y escenas, la vista previa de skwd-wall o la miniatura).
    function thumbOf(w: var): string {
        Wallpaper.thumbsVersion;
        return w ? urlFor(Wallpaper.thumbFor(w.path)) : "";
    }
    function previewOf(w: var): string {
        if (!w) return "";
        if (w.kind === "image") return urlFor(w.path);
        return urlFor(Wallpaper.skwdIndex[w.path]?.preview || Wallpaper.thumbFor(w.path));
    }

    function choose(): void {
        if (!focused) return;
        WallpaperCarousel.apply(focused.path);
        WallpaperCarousel.hide();
    }

    // Al cambiar de carpeta (o al terminar de listar), el fondo puesto queda
    // al frente si está en la lista.
    function centerOnCurrent(): void {
        const i = items.findIndex(w => w.path === Wallpaper.currentPath);
        carousel.positionViewAtIndex(Math.max(0, i), PathView.Center);
        carousel.currentIndex = Math.max(0, i);
    }
    onItemsChanged: Qt.callLater(centerOnCurrent)

    // ── Teclado ───────────────────────────────────────────────────────────
    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: WallpaperCarousel.hide()
        Keys.onLeftPressed: carousel.decrementCurrentIndex()
        Keys.onRightPressed: carousel.incrementCurrentIndex()
        Keys.onReturnPressed: root.choose()
        Keys.onEnterPressed: root.choose()
        Keys.onTabPressed: WallpaperCarousel.cycleFolder(1)
        Keys.onBacktabPressed: WallpaperCarousel.cycleFolder(-1)
    }

    // ── Vista previa a pantalla completa ──────────────────────────────────
    Item {
        id: preview

        anchors.fill: parent
        opacity: root.progress

        // Se pide recién cuando la selección queda quieta: recorrer rápido
        // no decodifica cada fondo a pantalla completa. Si la vista previa
        // no abre (skwd-wall puede listar una que ya no está en su caché),
        // queda la miniatura.
        property string wanted: ""
        property string fallback: ""
        Timer {
            id: settle
            interval: 140
            onTriggered: {
                preview.fallback = root.thumbOf(root.focused);
                preview.wanted = root.previewOf(root.focused);
            }
        }
        Connections {
            target: root
            function onFocusedChanged() { settle.restart(); }
        }

        property Image front: shotA

        function present(): void {
            const back = front === shotA ? shotB : shotA;
            if (back.source.toString() === wanted && back.status === Image.Ready) {
                front = back;
                return;
            }
            back.source = wanted;
        }
        onWantedChanged: present()

        // Tapa las ventanas aunque todavía no haya vista previa.
        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: 0.85
        }

        component Shot: Image {
            id: shot
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: Qt.size(root.width, root.height)
            opacity: preview.front === shot ? 1 : 0
            Behavior on opacity { Anim { duration: Theme.anim.slow } }
            onStatusChanged: {
                if (source.toString() !== preview.wanted) return;
                if (status === Image.Ready) preview.front = shot;
                else if (status === Image.Error && preview.fallback && preview.wanted !== preview.fallback)
                    preview.wanted = preview.fallback;
            }
        }
        Shot { id: shotA }
        Shot { id: shotB }

        // Abajo se oscurece para que la tira y los textos se lean.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.35; color: "transparent" }
                GradientStop { position: 1; color: Qt.alpha("black", 0.8) }
            }
        }
    }

    // Clic afuera de todo: salir.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: WallpaperCarousel.hide()
    }

    // La rueda recorre la tira desde cualquier parte de la pantalla, también
    // con el puntero sobre las tarjetas. Los touchpads mandan pasos chicos:
    // se acumulan hasta un "clic" de rueda (120).
    WheelHandler {
        property real rest: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            rest += event.angleDelta.y !== 0 ? event.angleDelta.y : -event.angleDelta.x;
            while (Math.abs(rest) >= 120) {
                if (rest > 0) carousel.decrementCurrentIndex();
                else carousel.incrementCurrentIndex();
                rest -= Math.sign(rest) * 120;
            }
        }
    }

    // ── Carpetas ──────────────────────────────────────────────────────────
    Row {
        id: chips

        anchors.horizontalCenter: parent.horizontalCenter
        y: 48 + (1 - root.progress) * -30
        spacing: 8
        opacity: root.progress

        Repeater {
            model: WallpaperCarousel.folders

            Rectangle {
                id: chip

                required property var modelData
                readonly property bool selected: WallpaperCarousel.folder === modelData.path

                width: chipRow.implicitWidth + 28
                height: 38
                radius: 19
                color: selected ? Theme.primary : Qt.alpha(Theme.surface, 0.7)
                border.width: 1
                border.color: Qt.alpha("white", selected ? 0 : 0.08)

                Behavior on color { CAnim {} }

                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 8

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.path === "@scenes" ? "auto_awesome" : "folder"
                        font.pixelSize: 17
                        color: chip.selected ? Theme.textOnPrimary : Theme.primary
                        animateChange: false
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.name
                        font.weight: Font.Bold
                        color: chip.selected ? Theme.textOnPrimary : Theme.text
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.count
                        color: chip.selected ? Qt.alpha(Theme.textOnPrimary, 0.7) : Theme.textMuted
                    }
                }

                StateLayer {
                    radius: 19
                    onClicked: WallpaperCarousel.folder = chip.modelData.path
                }
            }
        }
    }

    // ── Tira de fondos ────────────────────────────────────────────────────
    PathView {
        id: carousel

        readonly property real cardWidth: Math.round(Math.min(root.width * 0.2, 440))
        readonly property real cardHeight: Math.round(cardWidth * 9 / 16)

        anchors.left: parent.left
        anchors.right: parent.right
        y: root.height - height - 130 + (1 - root.progress) * 60
        height: cardHeight * 1.3
        opacity: root.progress

        model: root.items
        pathItemCount: Math.min(9, Math.max(1, root.items.length))
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        highlightMoveDuration: Theme.anim.normal
        snapMode: PathView.SnapToItem
        // Se recorre con teclado y rueda; arrastrar competía con el clic.
        interactive: false
        cacheItemCount: 2

        path: Path {
            startX: carousel.width / 2 - carousel.cardWidth * 4.2
            startY: carousel.height / 2
            PathAttribute { name: "cardScale"; value: 0.62 }
            PathAttribute { name: "cardAngle"; value: 38 }
            PathAttribute { name: "cardZ"; value: 0 }
            PathLine { x: carousel.width / 2; y: carousel.height / 2 }
            PathAttribute { name: "cardScale"; value: 1.12 }
            PathAttribute { name: "cardAngle"; value: 0 }
            PathAttribute { name: "cardZ"; value: 10 }
            PathLine { x: carousel.width / 2 + carousel.cardWidth * 4.2; y: carousel.height / 2 }
            PathAttribute { name: "cardScale"; value: 0.62 }
            PathAttribute { name: "cardAngle"; value: -38 }
            PathAttribute { name: "cardZ"; value: 0 }
        }

        delegate: Item {
            id: card

            required property var modelData
            required property int index
            readonly property bool isCurrent: PathView.isCurrentItem
            readonly property bool applied: modelData.path === Wallpaper.currentPath

            width: carousel.cardWidth
            height: carousel.cardHeight
            z: PathView.cardZ ?? 0
            scale: PathView.cardScale ?? 1
            opacity: 0.35 + 0.65 * (((PathView.cardScale ?? 0.62) - 0.62) / 0.5)

            transform: Rotation {
                origin.x: card.width / 2
                origin.y: card.height / 2
                axis { x: 0; y: 1; z: 0 }
                angle: card.PathView.cardAngle ?? 0
            }

            ClippingRectangle {
                anchors.fill: parent
                radius: Theme.radius.large
                color: Theme.surfaceContainer

                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(Math.ceil(carousel.cardWidth * 1.2), Math.ceil(carousel.cardHeight * 1.2))
                    source: root.thumbOf(card.modelData)
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !root.thumbOf(card.modelData)
                    text: card.modelData.kind === "image" ? "image" : "movie"
                    font.pixelSize: 36
                    color: Theme.textMuted
                    animateChange: false
                }
            }

            // Borde del elegido
            Rectangle {
                anchors.fill: parent
                anchors.margins: -4
                radius: Theme.radius.large + 4
                color: "transparent"
                border.width: 3
                border.color: Theme.primary
                opacity: card.isCurrent ? 1 : 0
                Behavior on opacity { Anim { duration: Theme.anim.fast } }
            }

            // Animado / puesto
            Row {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 10
                spacing: 6

                Badge {
                    visible: card.applied
                    icon: "check"
                    label: "Puesto"
                    accent: true
                }
                Badge {
                    visible: card.modelData.kind !== "image"
                    icon: card.modelData.kind === "scene" ? "auto_awesome" : "play_circle"
                    label: card.modelData.kind === "scene" ? "Escena" : "Animado"
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                // Clic en uno de costado lo trae al frente; en el del frente, lo pone.
                onClicked: card.isCurrent ? root.choose() : carousel.currentIndex = card.index
            }
        }
    }

    // ── Nombre y ayuda ────────────────────────────────────────────────────
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 34
        spacing: 6
        opacity: root.progress

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: WallpaperCarousel.scanning && root.items.length === 0 ? "Buscando fondos…"
                : root.items.length === 0 ? "Esta carpeta no tiene fondos que se puedan poner"
                : root.focused?.name ?? ""
            font.pixelSize: 20
            font.weight: Font.Bold
            animate: true
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.items.length > 0
            text: `${carousel.currentIndex + 1} de ${root.items.length}   ·   ← → o rueda para recorrer, Tab cambia de carpeta, Enter lo pone, Esc sale`
            color: Theme.textMuted
            font.pixelSize: Theme.font.small
        }
    }

    component Badge: Rectangle {
        id: badge

        property string icon
        property string label
        property bool accent: false

        width: badgeRow.implicitWidth + 14
        height: 24
        radius: 12
        color: accent ? Theme.primary : Qt.alpha("black", 0.55)

        Row {
            id: badgeRow
            anchors.centerIn: parent
            spacing: 4

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: badge.icon
                font.pixelSize: 14
                color: badge.accent ? Theme.textOnPrimary : "white"
                animateChange: false
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: badge.label
                font.pixelSize: 11
                font.weight: Font.Bold
                color: badge.accent ? Theme.textOnPrimary : "white"
            }
        }
    }
}
