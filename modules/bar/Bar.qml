import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../config"
import "../../components"
import "../../services"
import "../launcher"

// Barra de escritorio compacta con isla central.
//
// La ventana no reserva espacio (de eso se encarga BarReserve), así la isla
// puede crecer desde la barra sin empujar ventanas. Con la isla cerrada la
// ventana es solo la franja del borde: una superficie a pantalla completa
// obligaría a Qt y a KWin a redibujar y componer 1920×1080 en cada tic del
// reloj. Al abrir la isla pasa a cubrir toda la pantalla (transparente) para
// que un clic afuera la cierre, y vuelve a la franja al terminar de cerrarse.
// Puede ocultarse sola cuando no se usa (ver "Ocultar sola").
//
// Barra e isla se dibujan como UNA forma de vidrio. La geometría se calcula en
// un marco "canónico" (X a lo largo de la barra, Y hacia el interior de la
// pantalla) y una matriz la lleva al borde elegido. El contenido nunca se
// dibuja en ese marco: la barra conserva su rotación de siempre y la isla se
// muestra derecha.
PanelWindow {
    id: root

    readonly property string edge: Config.barPosition
    readonly property bool vertical: edge === "left" || edge === "right"

    // Abierta (o animando el cierre): pantalla completa. Cerrada: la franja.
    readonly property bool expanded: islandOpen || islandShown

    anchors {
        top: edge === "top" || vertical || expanded
        bottom: edge === "bottom" || vertical || expanded
        left: edge === "left" || !vertical || expanded
        right: edge === "right" || !vertical || expanded
    }
    implicitWidth: vertical ? thickness + 2 * inset : 0
    implicitHeight: vertical ? 0 : thickness + 2 * inset
    color: "transparent"
    // El aviso de volumen o brillo se ve también sobre una pantalla completa.
    // El lanzador en la barra, igual que los otros estilos, va encima de todo.
    WlrLayershell.layer: drawer || noticeStretch && ["volume", "mic", "brightness"].includes(IslandNotices.current.kind) ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "elaren-bar"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    // Teclado solo con la isla abierta (para Escape).
    WlrLayershell.keyboardFocus: islandOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    mask: Region {
        item: root.islandShown ? catcher : barArea

        Region { item: edgeZone }
    }

    // Desenfoque real (KWin) detrás de la barra y de la isla. En modo
    // gaming se apaga: KWin lo recalcularía en cada cuadro del juego.
    readonly property Region blurArea: Region {
        item: barArea
        radius: root.barRadius

        Region { item: root.pills ? null : islandBox; radius: root.islandRadius }
        Region { item: islandJoint }
        // Píldoras: una región por pieza, cuando ya se ve.
        Region { item: root.pillCard(0); radius: 33 }
        Region { item: root.pillCard(1); radius: 36 }
        Region { item: root.pillCard(2); radius: 36 }
    }
    function pillCard(i: int): Item {
        const card = (drawerLoader.item as PillsView)?.cards[i] ?? null;
        return card?.visible && p > 0.6 ? card : null;
    }
    BackgroundEffect.blurRegion: Theme.gaming ? null : blurArea

    property bool revealed: false

    // Cafeína (o modo gaming, si así se eligió): mientras está activa, la
    // sesión no se suspende ni se bloquea.
    IdleInhibitor {
        window: root
        enabled: Caffeine.enabled || (GameMode.active && Config.gameModeInhibitIdle)
    }

    // ── Estado ────────────────────────────────────────────────────────────
    // Todo lo que antes eran popups o grupos de la barra (música, calendario,
    // recursos, bandeja) vive ahora en las pestañas de la isla: hay una sola superficie abierta a la vez.
    property bool islandOpen: false
    readonly property bool islandShown: openness > 0.001

    function toggleIsland(tab: string): void {
        if (drawer) {
            leaveDrawer();
        } else if (islandOpen && island.tab === tab) {
            islandOpen = false;
            return;
        }
        island.tab = tab;
        islandOpen = true;
    }

    // ── Lanzador en la barra (Config.launcherStyle "drawer" y "pills") ────
    // El lanzador sale de la barra con el mismo mecanismo que la isla: misma
    // forma de vidrio y misma animación, con otro contenido y naciendo del
    // lado del botón de apps. En Píldoras no hay forma común: son piezas sueltas
    // al lado de la barra (PillsView) y acá solo se les da el lugar.
    readonly property bool drawerWanted: AppLauncher.open && ["drawer", "pills"].includes(Config.launcherStyle) && screen?.name === AppLauncher.screenName
    property bool drawer: false
    readonly property bool pills: drawer && Config.launcherStyle === "pills"

    onDrawerWantedChanged: {
        if (drawerWanted) {
            drawer = true;
            launcherState.reset();
            islandOpen = true;
            (drawerLoader.item as DrawerView)?.grab();
            (drawerLoader.item as PillsView)?.grab();
        } else if (drawer) {
            islandOpen = false;
        }
    }
    Connections {
        target: AppLauncher
        function onOpenChanged(): void { if (AppLauncher.open && !root.drawerWanted) root.islandOpen = false; }
    }
    // El contenido sigue hasta que termina de cerrarse.
    onIslandShownChanged: if (!islandShown && !islandOpen) drawer = false

    // Pasar del lanzador a la isla sin cerrar en el medio.
    function leaveDrawer(): void {
        if (!drawer) return;
        drawer = false;
        AppLauncher.hide();
    }

    readonly property alias launcher: launcherState
    LauncherState {
        id: launcherState
        onCloseRequested: AppLauncher.hide()
    }

    // ── Avisos (services/IslandNotices) ───────────────────────────────────
    // Solo en la pantalla del puntero, y no si ya estás usando la barra o la
    // isla: ahí el cambio se ve en el propio control.
    property bool noticeOn: false
    readonly property bool noticeStretch: noticeOn && Config.barNoticeStyle !== "avatar"
    readonly property bool noticeAvatar: noticeOn && Config.barNoticeStyle === "avatar"

    function setNotice(on: bool): void {
        if (noticeOn === on) return;
        noticeOn = on;
        const name = screen?.name ?? "";
        if (on) IslandNotices.shownOn = name;
        else if (IslandNotices.shownOn === name) IslandNotices.shownOn = "";
    }

    Connections {
        target: IslandNotices
        function onShowingChanged(): void { root.refreshNotice(); }
        function onScreenNameChanged(): void { root.refreshNotice(); }
        // Otro aviso mientras seguía en curso uno que acá no se mostró.
        function onCurrentChanged(): void { if (!root.noticeOn && IslandNotices.showing) root.refreshNotice(); }
    }

    function refreshNotice(): void {
        setNotice(IslandNotices.showing && screen?.name === IslandNotices.screenName && !islandOpen && !hovering);
    }

    LazyLoader {
        id: noticeLoader
        // Sigue vivo hasta que termina de esconderse.
        property bool leaving: false
        active: root.noticeAvatar || leaving

        NoticeWindow {
            screen: root.screen
            edge: root.edge
            shown: root.noticeAvatar
            center: root.clockCenter
            clearance: root.autoHidden ? 0 : root.barBottom
            onFinished: noticeLoader.leaving = false
        }
    }
    onNoticeAvatarChanged: noticeLoader.leaving = !noticeAvatar

    // Abre con rebote y cierra acelerando, como los popups.
    property real openness: 0
    onIslandOpenChanged: {
        opennessAnim.easing.bezierCurve = islandOpen ? Theme.anim.expressive : Theme.anim.emphasizedAccel;
        opennessAnim.duration = islandOpen ? Theme.anim.slow : Theme.anim.normal;
        openness = islandOpen ? 1 : 0;
        if (islandOpen) {
            setNotice(false);
            islandBox.forceActiveFocus();
            // La isla y el lanzador no conviven: los dos toman el teclado.
            if (!drawer) AppLauncher.hide();
        } else if (drawer) {
            AppLauncher.hide();
        }
    }
    Behavior on openness { Anim { id: opennessAnim } }

    // Atajo de teclado (`qs ipc … call bar toggle <pestaña>`): solo responde
    // la barra de la pantalla pedida (BarControl: la del puntero).
    Connections {
        target: BarControl
        function onOpenRequested(tab: string, toggle: bool, screen: string): void {
            // La isla de otra pantalla se cierra: si no, conserva el teclado
            // exclusivo y las teclas no llegan a la que se abre.
            if (root.screen?.name !== screen) {
                root.islandOpen = false;
                return;
            }
            if (!tab) tab = island.tabs[0].id;
            // Solo pestañas que existen y están encendidas en Configuración.
            if (!island.tabs.some(t => t.id === tab)) {
                console.warn("bar: pestaña no disponible:", tab);
                return;
            }
            if (toggle) root.toggleIsland(tab);
            else {
                root.leaveDrawer();
                island.tab = tab;
                root.islandOpen = true;
            }
        }
        function onCloseRequested(): void {
            root.islandOpen = false;
        }
    }

    // Durante una captura de pantalla la isla se cierra.
    Connections {
        target: Compositor
        function onScreenshotActiveChanged(): void {
            if (Compositor.screenshotActive) root.islandOpen = false;
        }
    }

    // Un tic de retardo para que los Behavior ya estén activos.
    Timer {
        interval: 60
        running: true
        onTriggered: root.revealed = true
    }

    // ── Geometría canónica ────────────────────────────────────────────────
    readonly property real lengthExtent: vertical ? height : width
    readonly property real thickness: vertical ? Theme.bar.height : Theme.bar.height + Theme.spacing.large - 2 * Theme.spacing.small
    readonly property real inset: Config.barDocked ? 0 : (vertical ? Theme.spacing.large : Theme.spacing.small)
    readonly property real barRadius: Math.min(Theme.radius.large, thickness / 2)

    // ── Ocultar sola ──────────────────────────────────────────────────────
    // Con Configuración → Barra → "Ocultar sola", la barra se va cuando el
    // ratón no está encima y vuelve al tocar el borde de la pantalla. Se queda
    // mientras la isla está abierta y se muestra un momento al arrancar.
    readonly property bool hovering: pointer.hovered
    property bool lingering: false
    property bool peeking: true
    readonly property bool autoHidden: Config.barAutoHide && !islandOpen && !islandShown
        && !hovering && !lingering && !peeking && !noticeStretch
    readonly property bool shown: revealed && !autoHidden

    onHoveringChanged: {
        if (hovering) {
            lingerTimer.stop();
        } else {
            lingering = true;
            lingerTimer.restart();
        }
    }

    Timer {
        id: lingerTimer
        interval: 600
        onTriggered: root.lingering = false
    }

    Timer {
        interval: 2500
        running: Config.barAutoHide
        onTriggered: root.peeking = false
    }

    // Entra con rebote (también al arrancar, desde afuera de la pantalla) y
    // sale acelerando.
    property real slide: 1
    onShownChanged: {
        slideAnim.easing.bezierCurve = shown ? Theme.anim.expressive : Theme.anim.emphasizedAccel;
        slideAnim.duration = shown ? Theme.anim.extraSlow : Theme.anim.normal;
        slide = shown ? 0 : 1;
    }
    Behavior on slide { Anim { id: slideAnim } }

    // El contenido se arma a escala 1 y se agranda entero (Config.barScale).
    readonly property real contentScale: Theme.bar.scale
    readonly property real contentLength: (mainRow.implicitWidth + 2 * (Theme.spacing.small + 1)) * contentScale

    // Tamaño natural de la isla en el marco canónico (suavizado al cambiar
    // de pestaña).
    readonly property real naturalWidth: drawer ? (drawerLoader.item?.implicitWidth ?? 0) : island.implicitWidth
    readonly property real naturalHeight: drawer ? Math.min(drawerLoader.item?.implicitHeight ?? 0, (screen?.height ?? 0) - 120) : island.implicitHeight
    property real islandAlong: vertical ? naturalHeight : naturalWidth
    property real islandAcross: vertical ? naturalWidth : naturalHeight
    Behavior on islandAlong { enabled: root.islandShown; Anim { duration: Theme.anim.normal; easing.bezierCurve: Theme.anim.emphasizedDecel } }
    Behavior on islandAcross { enabled: root.islandShown; Anim { duration: Theme.anim.normal; easing.bezierCurve: Theme.anim.emphasizedDecel } }

    readonly property real p: Math.max(0, openness)
    readonly property real clockWidth: clock.width * contentScale
    readonly property real islandW: pills ? islandAlong : clockWidth + (islandAlong - clockWidth) * Math.min(1, p)
    readonly property real islandH: pills ? islandAcross : islandAcross * p
    // La Gota es la misma forma con las curvas más grandes.
    readonly property real filletRadius: Math.min(drawer ? 32 : Theme.radius.normal, islandH / 2)
    readonly property real islandRadius: drawer ? 48 : Theme.radius.large

    readonly property real barTop: inset - slide * (thickness + inset + 4)
    readonly property real barBottom: barTop + thickness

    // El avatar con el reloj queda justo en el medio de la pantalla y la
    // barra se extiende hacia cada lado lo que ocupe su contenido (sin
    // relleno: si un lado tiene menos cosas, la barra es más corta de ese
    // lado). A la izquierda la composición está girada -90°, así que el
    // orden va de abajo hacia arriba.
    // Configuración → Barra elige qué queda en el medio: la barra entera
    // ("center") o el avatar con el reloj ("clock").
    readonly property bool clockCentered: Config.barAlignment === "clock"
    readonly property real clockOffset: (mainRow.x + clock.x + clock.width / 2) * contentScale
    readonly property real contentStart: !clockCentered ? (lengthExtent - contentLength) / 2
        : lengthExtent / 2 - clockOffset
    readonly property real clockCenter: contentStart + clockOffset

    // La isla nace del reloj, sin salirse de la pantalla. La Gota, lo más
    // cerca que puede del botón de apps sin estirar la barra; si no entra, al
    // medio. Las Píldoras arrancan donde la barra.
    readonly property real islandMargin: barRadius + filletRadius + Theme.spacing.large
    readonly property real islandStart: {
        if (pills) return Math.max(Theme.spacing.large, Math.min(contentStart, lengthExtent - Theme.spacing.large - islandW));
        const wanted = drawer
            ? Math.min(contentStart + islandMargin - Theme.spacing.large, contentStart + (contentLength - islandW) / 2)
            : clockCenter - islandW / 2;
        return Math.max(islandMargin, Math.min(wanted, lengthExtent - islandMargin - islandW));
    }
    // Espacio entre la barra y las Píldoras.
    readonly property real islandGap: pills ? Theme.spacing.large : 0
    readonly property bool barHugs: islandShown && !pills

    // Si la isla abierta es más ancha que la barra, la barra se estira para
    // abrazarla (con lugar para las curvas de la unión).
    readonly property real barStart: Math.max(Theme.spacing.large, Math.min(contentStart, barHugs ? islandStart - islandMargin + Theme.spacing.large : contentStart))
    readonly property real barLength: Math.min(lengthExtent - Theme.spacing.large,
        Math.max(contentStart + contentLength, barHugs ? islandStart + islandW + islandMargin - Theme.spacing.large : 0)) - barStart

    // Rectángulo canónico → pantalla.
    function toScreen(x0: real, y0: real, x1: real, y1: real): rect {
        switch (edge) {
        case "bottom": return Qt.rect(x0, height - y1, x1 - x0, y1 - y0);
        case "left": return Qt.rect(y0, x0, y1 - y0, x1 - x0);
        case "right": return Qt.rect(width - y1, x0, y1 - y0, x1 - x0);
        default: return Qt.rect(x0, y0, x1 - x0, y1 - y0);
        }
    }

    readonly property rect barRect: toScreen(barStart, barTop, barStart + barLength, barBottom)
    readonly property rect islandRect: toScreen(islandStart, barBottom + islandGap, islandStart + islandW, barBottom + islandGap + islandH)
    // Franja del borde que despierta a la barra oculta. Visible, cubre también
    // el hueco entre el borde y la barra para que el ratón no "caiga" ahí.
    readonly property rect edgeRect: Config.barAutoHide
        ? toScreen(barStart, 0, barStart + barLength, autoHidden ? 2 : Math.max(2, barTop + 1))
        : Qt.rect(0, 0, 0, 0)
    readonly property rect jointRect: toScreen(islandStart, barBottom - 1, islandStart + islandW, barBottom + Math.min(islandH, islandRadius))

    // Contorno de barra + isla con empalmes cóncavos donde se unen.
    readonly property string outline: {
        const r = barRadius;
        const x0 = barStart, x1 = barStart + barLength, y0 = barTop, y1 = barBottom;
        const top = Config.barDocked
            ? `M ${x0} ${y0} H ${x1} V ${y1 - r} A ${r} ${r} 0 0 1 ${x1 - r} ${y1}`
            : `M ${x0 + r} ${y0} H ${x1 - r} A ${r} ${r} 0 0 1 ${x1} ${y0 + r} V ${y1 - r} A ${r} ${r} 0 0 1 ${x1 - r} ${y1}`;
        const close = Config.barDocked
            ? `H ${x0 + r} A ${r} ${r} 0 0 1 ${x0} ${y1 - r} V ${y0} Z`
            : `H ${x0 + r} A ${r} ${r} 0 0 1 ${x0} ${y1 - r} V ${y0 + r} A ${r} ${r} 0 0 1 ${x0 + r} ${y0} Z`;
        if (islandH < 1 || pills) return top + " " + close;

        const f = filletRadius;
        const R = Math.min(islandRadius, islandH / 2, islandW / 2);
        const ix0 = islandStart, ix1 = islandStart + islandW, iy1 = y1 + islandH;
        const island = `H ${ix1 + f} A ${f} ${f} 0 0 0 ${ix1} ${y1 + f} V ${iy1 - R} A ${R} ${R} 0 0 1 ${ix1 - R} ${iy1}`
            + ` H ${ix0 + R} A ${R} ${R} 0 0 1 ${ix0} ${iy1 - R} V ${y1 + f} A ${f} ${f} 0 0 0 ${ix0 - f} ${y1}`;
        return top + " " + island + " " + close;
    }

    Item {
        id: edgeZone
        x: root.edgeRect.x
        y: root.edgeRect.y
        width: root.edgeRect.width
        height: root.edgeRect.height
    }

    // ── Clic afuera ───────────────────────────────────────────────────────
    MouseArea {
        id: catcher
        anchors.fill: parent
        enabled: root.islandOpen
        acceptedButtons: Qt.AllButtons
        onPressed: root.islandOpen = false
    }

    // El avatar sigue al cursor mientras está sobre la barra o la isla.
    HoverHandler { id: pointer }

    readonly property point avatarLook: {
        if (!Config.barAvatarFollow || !pointer.hovered) return Qt.point(0, 0);
        const c = toScreen(clockCenter, barTop, clockCenter, barBottom);
        const dx = Math.max(-1, Math.min(1, (pointer.point.position.x - (c.x + c.width / 2)) / 160));
        const dy = Math.max(-1, Math.min(1, (pointer.point.position.y - (c.y + c.height / 2)) / 160));
        return Qt.point(dx, dy);
    }
    // En los costados el avatar va contra-girado (derecho): mira igual que en pantalla.
    readonly property point barLook: avatarLook

    // ── Vidrio ────────────────────────────────────────────────────────────
    Item {
        id: canon

        width: root.lengthExtent
        height: root.vertical ? root.width : root.height
        transform: Matrix4x4 {
            matrix: root.edge === "bottom" ? Qt.matrix4x4(1, 0, 0, 0, 0, -1, 0, root.height, 0, 0, 1, 0, 0, 0, 0, 1)
                : root.edge === "left" ? Qt.matrix4x4(0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                : root.edge === "right" ? Qt.matrix4x4(0, -1, 0, root.width, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                : Qt.matrix4x4()
        }

        Shape {
            anchors.fill: parent
            // Sin `asynchronous`: la forma cambia en cada cuadro de la animación.
            preferredRendererType: Shape.CurveRenderer
            opacity: root.revealed ? 1 : 0
            Behavior on opacity { Anim { duration: Theme.anim.slow } }

            ShapePath {
                fillColor: Theme.glass
                strokeColor: Theme.glassBorder
                strokeWidth: 1
                PathSvg { path: root.outline }
            }
        }
    }

    // ── Barra ─────────────────────────────────────────────────────────────
    Item {
        id: barArea

        x: root.barRect.x
        y: root.barRect.y
        width: root.barRect.width
        height: root.barRect.height
        opacity: root.revealed ? 1 : 0
        Behavior on opacity { Anim { duration: Theme.anim.slow } }

        // Clic derecho en cualquier parte libre: Configuración.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: Settings.show("bar")
        }

        // Brillo y tono de la música: solo sobre la barra, se apagan al
        // abrir la isla para que no se note la unión.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: root.barRadius - 1
            opacity: 1 - Math.min(1, root.p)
            // Brillo hacia el lado interior de la pantalla.
            gradient: Gradient {
                orientation: root.vertical ? Gradient.Horizontal : Gradient.Vertical
                GradientStop { position: root.edge === "right" ? 0.6 : 0.4; color: "transparent" }
                GradientStop { position: root.edge === "right" ? 0 : 1; color: Theme.glassHighlight }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: root.barRadius - 1
            opacity: Media.available ? 1 - Math.min(1, root.p) : 0
            // Tono de la música a lo largo de la barra (de arriba abajo en los costados).
            gradient: Gradient {
                orientation: root.vertical ? Gradient.Vertical : Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(Media.accent, 0.19) }
                GradientStop { position: 0.48; color: Qt.alpha(Media.accent, 0.035) }
                GradientStop { position: 1; color: Qt.alpha(Theme.secondary, 0.12) }
            }
            Behavior on opacity { Anim { duration: Theme.anim.slow } }
        }

        // En los laterales se gira la composición completa para conservar el
        // orden y el tamaño de los controles de la barra horizontal.
        Item {
            id: content

            // Centro del contenido medido desde el comienzo de la barra.
            readonly property real along: root.contentStart + root.contentLength / 2 - root.barStart

            x: (root.vertical ? parent.width / 2 : along) - width / 2
            y: (root.vertical ? along : parent.height / 2) - height / 2
            width: root.contentLength / root.contentScale
            height: root.thickness / root.contentScale
            scale: root.contentScale
            // A los dos costados gira igual: el comienzo (lanzador) queda arriba.
            rotation: root.vertical ? 90 : 0

            Row {
                id: mainRow

                x: Theme.spacing.small + 1
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacing.large

                // ── Izquierda ─────────────────────────────────────────────
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacing.normal

                    LauncherButton {
                        anchors.verticalCenter: parent.verticalCenter
                        revealed: root.revealed
                        screenName: root.screen?.name ?? ""
                    }

                    Reveal {
                        anchors.verticalCenter: parent.verticalCenter
                        shown: Workspaces.list.length > 0 && Config.barShowWorkspaces

                        BarGroup {
                            padding: 3
                            revealed: root.revealed
                            revealDelay: 120

                            WorkspacesWidget {
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }

                    ActiveWindow {
                        anchors.verticalCenter: parent.verticalCenter
                        revealed: root.revealed && Config.barShowActiveWindow
                        revealDelay: 160
                        // En los costados, solo el ícono.
                        maxWidth: root.vertical ? 0 : Math.min(260, root.lengthExtent * 0.14)
                    }
                }

                // ── Centro: avatar + reloj ────────────────────────────────
                Clock {
                    id: clock
                    anchors.verticalCenter: parent.verticalCenter
                    revealed: root.revealed
                    revealDelay: 200
                    open: root.islandOpen && !root.drawer
                    lookX: root.barLook.x
                    lookY: root.barLook.y
                    notice: root.noticeStretch ? IslandNotices.current : null
                    avatarAway: root.noticeAvatar
                    onClicked: root.islandOpen ? root.islandOpen = false : root.toggleIsland(Config.barIslandRemember ? island.tab : island.tabs[0].id)
                }

                // ── Derecha ───────────────────────────────────────────────
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacing.normal

                    // Modo gaming (ver services/GameMode.qml)
                    GameModeButton {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Config.barShowGameMode
                        revealed: root.revealed
                        revealDelay: 340
                    }

                    BarGroup {
                        revealed: root.revealed
                        revealDelay: 380

                        CaffeineButton {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: Config.barShowCaffeine
                        }

                        PowerProfileWidget {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: PowerProfile.available && Config.barShowPowerProfile
                        }

                        NetworkWidget {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: Programs.nmcli && Config.barShowNetwork
                        }

                        BluetoothWidget {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: Bluetooth.available && Config.barShowBluetooth
                        }

                        BrightnessWidget {
                            anchors.verticalCenter: parent.verticalCenter
                            shown: Brightness.available && Config.barShowBrightness
                        }

                        VolumeWidget {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: Config.barShowVolume
                        }

                        BatteryWidget {
                            anchors.verticalCenter: parent.verticalCenter
                            shown: Battery.available && Config.barShowBattery
                        }
                    }
                }
            }
        }
    }

    // ── Isla ──────────────────────────────────────────────────────────────
    // Franja de la unión con la barra, solo para el desenfoque.
    Item {
        id: islandJoint
        x: root.jointRect.x
        y: root.jointRect.y
        width: root.barHugs ? root.jointRect.width : 0
        height: root.barHugs ? root.jointRect.height : 0
    }

    Item {
        id: islandBox

        x: root.islandRect.x
        y: root.islandRect.y
        width: root.islandRect.width
        height: root.islandRect.height
        visible: root.islandShown
        clip: !root.pills
        focus: root.islandOpen

        Keys.onEscapePressed: root.islandOpen = false

        // Los clics dentro de la isla no llegan al "clic afuera".
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Island {
            id: island

            width: implicitWidth
            height: implicitHeight
            // Pegada al lado de la barra, centrada en el otro eje.
            x: root.edge === "left" ? 0 : root.edge === "right" ? parent.width - width : (parent.width - width) / 2
            y: root.edge === "top" ? 0 : root.edge === "bottom" ? parent.height - height : (parent.height - height) / 2
            opacity: Math.min(1, root.p * root.p)
            visible: !root.drawer
            active: root.islandShown && !root.drawer
            barWindow: root
            lookX: root.avatarLook.x
            lookY: root.avatarLook.y
            onCloseRequested: root.islandOpen = false
        }

        Loader {
            id: drawerLoader

            active: root.drawer
            width: root.naturalWidth
            height: root.naturalHeight
            // Pegado a la barra y, en el otro eje, al lado del que nace.
            x: root.edge === "right" ? parent.width - width : 0
            y: root.edge === "bottom" ? parent.height - height : 0
            opacity: root.pills ? 1 : Math.min(1, root.p * root.p)
            sourceComponent: root.pills ? pillsView : drawerView
        }
        Component { id: drawerView; DrawerView { launcher: root.launcher } }
        Component {
            id: pillsView
            PillsView {
                launcher: root.launcher
                progress: root.p
                from: root.edge === "left" ? Qt.point(-1, 0) : root.edge === "right" ? Qt.point(1, 0) : Qt.point(0, root.edge === "top" ? -1 : 1)
                searchLast: root.edge === "bottom"
            }
        }
    }
}
