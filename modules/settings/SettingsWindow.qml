pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../config"
import "../../components"
import "../../services"
import "../desktop"

// Panel de Configuración de Elaren.
//
// Se abre desde el engranaje del lanzador, con clic derecho en el botón
// "Apps" de la barra, o por IPC (qs ipc -p <ruta>/shell.qml call settings toggle).
// Todo cambio se aplica al instante y se guarda en ~/.config/elaren/settings.json.
PanelWindow {
    id: root

    property var shortcutService
    property real progress: 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: progress > 0.001
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "elaren-settings"
    WlrLayershell.keyboardFocus: Settings.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Sin desenfoque en modo gaming, como la barra y los popups.
    readonly property Region blurArea: Region {
        item: panel
        radius: panel.radius
    }
    BackgroundEffect.blurRegion: Theme.gaming ? null : blurArea

    // Ordenadas por grupo: la barra lateral rotula cada grupo nuevo.
    readonly property list<var> pages: [
        { id: "appearance", group: "Personalización", name: "Apariencia", icon: "palette", description: "Color de acento y animaciones" },
        { id: "wallpaper", group: "Personalización", name: "Fondo", icon: "wallpaper", description: "Gestor de wallpapers, quién dibuja el fondo y su movimiento" },
        { id: "bar", group: "Escritorio", name: "Barra superior", icon: "toolbar", description: "Ubicación, módulos, avatar e isla central" },
        { id: "launcher", group: "Escritorio", name: "Lanzador", icon: "apps", description: "Estilo y qué se puede escribir en el buscador" },
        { id: "dock", group: "Escritorio", name: "Dock", icon: "space_dashboard", description: "Comportamiento y tamaño de los iconos" },
        { id: "widgets", group: "Escritorio", name: "Widgets", icon: "widgets", description: "Reloj, saludo, música, foto, visualizador, sistema y clima" },
        { id: "lockscreen", group: "Sistema", name: "Bloqueo", icon: "lock", description: "Pantalla de bloqueo de Elaren" },
        { id: "gaming", group: "Sistema", name: "Modo gaming", icon: "sports_esports", description: "Qué se apaga mientras jugás y cuándo se activa" },
        { id: "shortcuts", group: "Sistema", name: "Atajos", icon: "keyboard", description: "Combinaciones para las acciones de Elaren" },
        { id: "about", group: "Sistema", name: "Acerca de", icon: "info", description: "Archivo de configuración y restablecer" }
    ]
    // Estilos que muestra el selector (StylePicker). `description` va al pie.
    readonly property list<var> clockStyles: [
        { id: "digital", name: "Digital", hint: "Dígitos que ruedan", description: "La hora grande con dígitos que ruedan al cambiar, y la fecha abajo." },
        { id: "analog", name: "Analógico", hint: "Agujas con tic", description: "Esfera con agujas y un segundero que avanza con un pequeño rebote." },
        { id: "words", name: "En palabras", hint: "Son las diez y cuarto", description: "La hora dicha como la dirías vos, redondeada a cinco minutos." },
        { id: "sun", name: "Sol", hint: "Late con la música", description: "Esfera ondulada con la hora al medio. Mientras suena música, los rayos laten con el audio y el sol gira despacio." }
    ]
    readonly property list<var> weatherStyles: [
        { id: "classic", name: "Clásico", hint: "Ícono y tres días", description: "El ícono con la temperatura, sensación, humedad, viento y los próximos tres días." },
        { id: "seal", name: "Sello", hint: "Cambia de silueta", description: "Hermano del reloj Sol: la silueta pasa a sol, luna, nube o copo según el tiempo, con los próximos tres días abajo." },
        { id: "horizon", name: "Horizonte", hint: "Un paisaje vivo", description: "Un paisaje con los colores del tema: el sol y la luna se mueven con la hora, y llueve o nieva cuando afuera pasa." },
        { id: "curve", name: "Curva", hint: "Próximas horas", description: "La temperatura hora por hora y la chance de lluvia. Muestra las próximas horas en lugar de los tres días." }
    ]
    readonly property list<var> launcherStyles: [
        { id: "panel", name: "Panel", hint: "Con secciones", description: "Grande, con las apps por sección. Al abrir muestra tus ventanas y lo que más usás." },
        { id: "bar", name: "Barra", hint: "Chica y al medio", description: "Un buscador que crece según lo que encuentra y tapa poco lo que estás haciendo." },
        { id: "drawer", name: "Gota", hint: "Sale de la barra", description: "Nace de la barra como la isla, con curvas grandes, del lado donde la tengas." },
        { id: "pills", name: "Píldoras", hint: "Piezas sueltas", description: "Buscador, ventanas y apps en piezas redondas que salen de la barra una atrás de la otra." }
    ]
    readonly property list<var> monitorStyles: [
        { id: "rings", name: "Anillos", hint: "El clásico", description: "Un anillo para CPU, memoria y temperatura." },
        { id: "shapes", name: "Siluetas", hint: "Cambian con el esfuerzo", description: "Redondas en calma, flores cuando la computadora trabaja y estallidos al límite." },
        { id: "character", name: "Personaje", hint: "Tu avatar la vive", description: "Duerme sin carga, se concentra cuando trabaja y transpira al límite (con una foto, la cara no cambia)." },
        { id: "pulse", name: "Pulso", hint: "Qué pasó recién", description: "La curva de los últimos minutos de CPU y memoria." },
        { id: "cores", name: "Núcleos", hint: "Uno por uno", description: "Una columna por núcleo: se ve si un programa satura uno solo." }
    ]
    readonly property list<var> noticeStyles: [
        { id: "stretch", name: "Estirón", hint: "Dentro de la barra", description: "La barra se abre en el medio y el reloj deja lugar al aviso. Al costado muestra el ícono y el nivel, sin textos." },
        { id: "avatar", name: "Avatar", hint: "Se asoma tu personaje", description: "Tu personaje sale de la barra con el nivel alrededor, y pone cara según lo que avisa (con una foto, la cara no cambia)." }
    ]
    readonly property list<var> visualizerStyles: [
        { id: "wave", name: "Onda", hint: "Rellena" },
        { id: "mirror", name: "Espejo", hint: "Onda doble" },
        { id: "silk", name: "Seda", hint: "Cintas que se cruzan" },
        { id: "stems", name: "Tallos", hint: "Líneas con punto" },
        { id: "pills", name: "Píldoras", hint: "Desde el centro" },
        { id: "aurora", name: "Aurora", hint: "Cortinas de luz" },
        { id: "ridges", name: "Cordillera", hint: "Montes que se alejan" },
        { id: "ring", name: "Anillo", hint: "En círculo" }
    ]
    readonly property list<var> lyricsStyles: [
        { id: "column", name: "Columna", hint: "Se desliza", description: "La letra se desliza y el verso que suena se agranda." },
        { id: "karaoke", name: "Karaoke", hint: "Se va rellenando", description: "El verso se llena de color mientras se canta, con el próximo abajo. El ritmo es aproximado." },
        { id: "poster", name: "Cartel", hint: "Bien grande", description: "Un solo verso, lo más grande que entre, con las palabras apareciendo de a una." },
        { id: "typewriter", name: "Máquina", hint: "Letra por letra", description: "El verso se escribe con cursor, y el anterior queda arriba." }
    ]

    readonly property list<var> photoStyles: [
        { id: "rounded", name: "Cuadro", hint: "Esquinas redondeadas", description: "La foto en un cuadro con las esquinas redondeadas." },
        { id: "circle", name: "Círculo", hint: "Recorte redondo", description: "La foto recortada en un círculo." },
        { id: "sun", name: "Sol", hint: "Borde ondulado", description: "La foto dentro de la silueta del sol, con el contorno del color de acento." },
        { id: "polaroid", name: "Instantánea", hint: "Borde blanco", description: "Como una foto instantánea: borde blanco y un poco inclinada." }
    ]

    // Qué muestra y qué guarda el selector según el widget.
    readonly property var pickerKinds: ({
        clock: { title: "Estilo del reloj", options: clockStyles, preview: clockPreview },
        visualizer: { title: "Estilo del visualizador", options: visualizerStyles, preview: spectrumPreview, columns: 4, ratio: 0.8 },
        lyrics: { title: "Estilo de la letra", options: lyricsStyles, preview: lyricsPreview, columns: 2, ratio: 0.42 },
        launcher: { title: "Estilo del lanzador", options: launcherStyles, preview: launcherPreview, columns: 3, ratio: 0.8 },
        monitor: { title: "Estilo del monitor", options: monitorStyles, preview: monitorPreview, columns: 3, ratio: 0.68 },
        notice: { title: "Estilo de los avisos", options: noticeStyles, preview: noticePreview },
        weather: { title: "Estilo del clima", options: weatherStyles, preview: weatherPreview },
        photo: { title: "Estilo del marco", options: photoStyles, preview: photoPreview }
    })

    function pickerCurrent(kind: string): string {
        return kind === "clock" ? Config.widgetClockStyle : kind === "photo" ? Config.widgetPhotoStyle
            : kind === "weather" ? Config.widgetWeatherStyle : kind === "notice" ? Config.barNoticeStyle : kind === "monitor" ? Config.widgetSystemStyle : kind === "launcher" ? Config.launcherStyle : kind === "lyrics" ? Config.widgetLyricsStyle : Visualizer.style;
    }

    function applyPicker(kind: string, id: string): void {
        if (kind === "clock") Config.widgetClockStyle = id;
        else if (kind === "photo") Config.widgetPhotoStyle = id;
        else if (kind === "weather") Config.widgetWeatherStyle = id;
        else if (kind === "notice") Config.barNoticeStyle = id;
        else if (kind === "monitor") Config.widgetSystemStyle = id;
        else if (kind === "launcher") Config.launcherStyle = id;
        else if (kind === "lyrics") Config.widgetLyricsStyle = id;
        else Config.visualizerStyle = id;
    }

    // El diálogo de KDE queda debajo del panel (capa Overlay): se cierra el
    // panel mientras se elige y se vuelve a abrir al terminar.
    function pickPhoto(kind: string): void {
        Settings.hide();
        PhotoFrame.pick(kind);
    }
    Connections {
        target: PhotoFrame
        function onPickFinished() { Settings.show("widgets"); }
    }

    function editDesktop(): void {
        Settings.hide();
        WidgetEditor.edit();
    }

    function openPicker(kind: string): void {
        picker.kind = kind;
        picker.show();
    }

    readonly property var currentPage: pages.find(p => p.id === Settings.page) ?? pages[0]
    property int slideDirection: 1

    function goTo(id: string): void {
        const from = pages.findIndex(p => p.id === Settings.page);
        const to = pages.findIndex(p => p.id === id);
        if (from === to) return;
        slideDirection = to > from ? 1 : -1;
        picker.close();
        Settings.page = id;
        pageSlide.restart();
    }

    Connections {
        target: Settings
        function onOpenChanged() {
            progressAnim.easing.bezierCurve = Settings.open ? Theme.anim.expressive : Theme.anim.emphasizedAccel;
            progressAnim.duration = Settings.open ? Theme.anim.slow : Theme.anim.normal;
            root.progress = Settings.open ? 1 : 0;
            picker.close();
            if (Settings.open) {
                AppLauncher.hide();
                keyCatcher.forceActiveFocus();
            }
        }
    }

    Behavior on progress { Anim { id: progressAnim } }

    // ── Datos de demostración para las vistas previas ─────────────────────
    // Con música sonando se usa el espectro real; si no, una animación.
    readonly property bool liveAudio: Media.playing && Visualizer.display.length > 0
    property list<real> demo: []
    property list<real> demoCaps: []
    property real demoClock: 0

    FrameAnimation {
        running: root.previewing && !root.liveAudio
        onTriggered: {
            root.demoClock += frameTime;
            const n = Visualizer.barCount;
            const t = root.demoClock;
            const beat = 0.65 + 0.35 * Math.pow(Math.abs(Math.sin(t * 2.4)), 3);
            const out = [];
            const caps = [];
            for (let i = 0; i < n; i++) {
                const x = i / (n - 1);
                const shape = 0.25 + 0.75 * Math.pow(Math.sin(Math.PI * (0.12 + 0.88 * x)), 1.4);
                const wave = 0.5 + 0.5 * (0.5 * Math.sin(t * 2.1 + i * 0.35) + 0.3 * Math.sin(t * 3.7 - i * 0.62) + 0.2 * Math.sin(t * 6.3 + i * 1.1));
                const v = Math.min(1, shape * wave * beat * Config.visualizerGain);
                out.push(v);
                const cap = root.demoCaps[i] ?? 0;
                caps.push(v >= cap ? v : Math.max(v, cap - frameTime * 0.35));
            }
            root.demo = out;
            root.demoCaps = caps;
        }
    }

    // Las vistas previas animadas viven en el selector de estilos: con el
    // selector cerrado no reciben datos. Si no, las tarjetas se recalculaban
    // en cada cuadro del espectro aunque nadie las viera (~16 ms por cuadro).
    readonly property bool previewing: visible && picker.visible
    Binding {
        target: Visualizer
        property: "previewActive"
        value: root.previewing && Media.playing
    }
    SystemClock {
        id: previewClock
        enabled: root.previewing
        precision: SystemClock.Seconds
    }
    readonly property list<real> previewValues: !previewing ? [] : liveAudio ? Visualizer.display : demo
    readonly property list<real> previewCaps: !previewing ? [] : liveAudio ? Visualizer.caps : demoCaps
    readonly property color previewColor: Config.visualizerColor === "cover" && Media.available ? Media.accent : Theme.primary
    // Para lo que se mueve solo (la seda ondula).
    readonly property real previewTime: liveAudio ? Visualizer.clock : demoClock

    // Fondo oscurecido; clic fuera cierra.
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.45 * Math.min(1, root.progress)

        MouseArea {
            anchors.fill: parent
            onClicked: Settings.hide()
        }
    }

    // Esc cierra
    Item {
        id: keyCatcher
        focus: true
        Keys.onEscapePressed: picker.open ? picker.close() : Settings.hide()
    }

    Rectangle {
        id: panel

        anchors.centerIn: parent
        width: Math.min(1000, parent.width - 80)
        height: Math.min(680, parent.height - 100)
        radius: 28
        color: Qt.alpha(Theme.surface, 0.95)
        border.color: Qt.alpha("white", 0.08)
        border.width: 1
        clip: true

        opacity: Math.min(1, root.progress)
        scale: 0.92 + 0.08 * root.progress
        transform: Translate { y: 30 * (1 - root.progress) }

        MouseArea { anchors.fill: parent }

        // Resplandor de acento en la esquina
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(Theme.primary, 0.08) }
                GradientStop { position: 0.35; color: "transparent" }
            }
        }

        // ── Barra lateral ─────────────────────────────────────────────────
        Item {
            id: sidebar

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.margins: 18
            width: 220

            Row {
                id: brand
                spacing: 12
                leftPadding: 6

                Rectangle {
                    width: 40
                    height: 40
                    radius: 13
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.primary }
                        GradientStop { position: 1; color: Theme.secondary }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "settings"
                        font.pixelSize: 22
                        color: Theme.textOnPrimary
                        animateChange: false
                        rotation: root.progress * 90
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText {
                        text: "Configuración"
                        font.pixelSize: Theme.font.large + 1
                        font.weight: Font.Bold
                    }
                    StyledText {
                        text: "Elaren"
                        color: Theme.textMuted
                        font.pixelSize: Theme.font.small
                    }
                }
            }

            ListView {
                id: nav

                anchors.top: brand.bottom
                anchors.topMargin: 24
                anchors.bottom: parent.bottom
                width: parent.width
                spacing: 2
                // En pantallas bajas los rótulos de grupo hacen que la lista
                // no entre: ahí se puede desplazar para llegar a todas.
                interactive: contentHeight > height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.pages
                currentIndex: root.pages.findIndex(p => p.id === Settings.page)
                // El resaltado no sigue al ítem, así que hay que mantener
                // visible la página abierta (por ejemplo, al abrirla por IPC).
                onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)

                highlightFollowsCurrentItem: false
                highlight: Rectangle {
                    width: nav.width
                    height: 42
                    radius: Theme.radius.normal + 2
                    color: Qt.alpha(Theme.primary, 0.16)
                    // El rótulo de grupo va arriba del ítem: el resaltado
                    // se alinea con la parte de abajo.
                    y: nav.currentItem ? nav.currentItem.y + nav.currentItem.height - height : 0

                    Behavior on y { Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 18
                        radius: 2
                        color: Theme.primary
                    }
                }

                delegate: Item {
                    id: navItem

                    required property var modelData
                    required property int index
                    readonly property bool active: ListView.isCurrentItem
                    readonly property bool firstOfGroup: index === 0 || root.pages[index - 1].group !== modelData.group

                    width: nav.width
                    height: 42 + (firstOfGroup ? groupLabel.height : 0)

                    StyledText {
                        id: groupLabel
                        visible: navItem.firstOfGroup
                        x: 14
                        height: navItem.index === 0 ? 22 : 34
                        verticalAlignment: Text.AlignBottom
                        bottomPadding: 6
                        text: navItem.modelData.group.toUpperCase()
                        color: Theme.textMuted
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 1.2
                    }

                    Row {
                        anchors.bottom: parent.bottom
                        height: 42
                        x: 14
                        spacing: 12

                        MaterialIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: navItem.modelData.icon
                            color: navItem.active ? Theme.primary : Theme.textMuted
                            animateChange: false
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: navItem.modelData.name
                            color: navItem.active ? Theme.text : Theme.textMuted
                            font.weight: navItem.active ? Font.DemiBold : Font.Normal
                        }
                    }

                    StateLayer {
                        anchors.fill: undefined
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 42
                        radius: Theme.radius.normal + 2
                        onClicked: root.goTo(navItem.modelData.id)
                    }
                }
            }
        }

        Rectangle {
            id: divider
            anchors.left: sidebar.right
            anchors.leftMargin: 14
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 18
            width: 1
            color: Qt.alpha(Theme.outline, 0.6)
        }

        // ── Contenido ─────────────────────────────────────────────────────
        Item {
            id: content

            anchors.left: divider.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 22

            // Encabezado de la página
            Item {
                id: header
                width: parent.width
                height: 54

                Column {
                    spacing: 2
                    StyledText {
                        text: root.currentPage.name
                        font.pixelSize: 24
                        font.weight: Font.Bold
                        animate: true
                    }
                    StyledText {
                        text: root.currentPage.description
                        color: Theme.textMuted
                        animate: true
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    width: 36
                    height: 36
                    radius: 18
                    color: Qt.alpha(Theme.text, 0.06)

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "close"
                        animateChange: false
                    }

                    StateLayer {
                        radius: 18
                        onClicked: Settings.hide()
                    }
                }
            }

            Flickable {
                id: scroller

                anchors.top: header.bottom
                anchors.topMargin: 16
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                contentHeight: pageLoader.height + 16
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Loader {
                    id: pageLoader
                    width: scroller.width - 8
                    sourceComponent: {
                        switch (root.currentPage.id) {
                        case "widgets": return widgetsPage;
                        case "bar": return barPage;
                        case "launcher": return launcherPage;
                        case "dock": return dockPage;
                        case "wallpaper": return wallpaperPage;
                        case "gaming": return gamingPage;
                        case "shortcuts": return shortcutsPage;
                        case "lockscreen": return lockscreenPage;
                        case "about": return aboutPage;
                        default: return appearancePage;
                        }
                    }
                    onLoaded: scroller.contentY = 0
                }
            }

            StylePicker {
                id: picker

                // "clock" | "visualizer" | "photo" | "weather" | "notice" | "monitor" | "launcher" | "lyrics" (ver root.pickerKinds)
                property string kind: "clock"
                readonly property var spec: root.pickerKinds[kind]

                anchors.fill: parent
                z: 10
                title: spec.title
                options: spec.options
                current: root.pickerCurrent(kind)
                preview: spec.preview
                maxColumns: spec.columns ?? 5
                previewRatio: spec.ratio ?? 1
                onApplied: id => root.applyPicker(kind, id)
            }

            ParallelAnimation {
                id: pageSlide
                Anim { target: pageLoader; property: "x"; from: 40 * root.slideDirection; to: 0; duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive }
                Anim { target: pageLoader; property: "opacity"; from: 0; to: 1 }
            }
        }
    }

    // ══ Páginas ═══════════════════════════════════════════════════════════

    // ── Vistas previas del selector de estilos ───────────────────────────
    // El reloj de verdad (ClockFace) achicado para entrar en la tarjeta.
    Component {
        id: clockPreview

        Item {
            id: clockBox
            property string styleId

            ClockFace {
                anchors.centerIn: parent
                style: clockBox.styleId
                now: previewClock.date
                showSeconds: Config.widgetClockSeconds
                card: Config.widgetCards
                sunValues: root.previewValues
                sunTime: root.previewTime
                scale: Math.min(1, clockBox.width / Math.max(1, implicitWidth), clockBox.height / Math.max(1, implicitHeight))
            }
        }
    }

    Component {
        id: spectrumPreview

        Item {
            id: spectrumBox
            property string styleId

            SpectrumView {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: parent.height * (spectrumBox.styleId === "ring" ? 1 : 0.6)
                values: root.previewValues.filter((_, i) => i % 2 === 0)
                caps: root.previewCaps.filter((_, i) => i % 2 === 0)
                style: spectrumBox.styleId
                colorMode: Config.visualizerColor
                color: root.previewColor
                intensity: Config.visualizerIntensity
                barWidth: Config.visualizerBarWidth
                showCaps: Config.visualizerCaps
                time: root.previewTime
                lineWidth: 2
            }
        }
    }

    // Con una letra de ejemplo: la real puede no estar o estar en un silencio.
    Component {
        id: lyricsPreview

        Item {
            id: lyricsBox
            property string styleId

            readonly property real verse: 3.4
            readonly property var sample: ["Se prende la noche en el balcón", "y el barrio respira despacio",
                "bailemos hasta que salga el sol", "que el lunes nos queda lejano"]
                .map((text, i) => ({ time: i * verse, text }))
            readonly property real clock: root.previewTime % (sample.length * verse)

            LyricsFace {
                anchors.centerIn: parent
                style: lyricsBox.styleId
                lines: lyricsBox.sample
                index: Math.floor(lyricsBox.clock / lyricsBox.verse)
                elapsed: lyricsBox.clock % lyricsBox.verse
                duration: lyricsBox.verse
                accent: Media.available ? Media.accent : Theme.primary
                scale: Math.min(1, lyricsBox.width / implicitWidth, lyricsBox.height / implicitHeight)
            }
        }
    }

    // Con el clima real si ya llegó; si no (sin ciudad o sin red), de ejemplo.
    Component {
        id: weatherPreview

        Item {
            id: weatherBox
            property string styleId

            WeatherFace {
                anchors.centerIn: parent
                style: weatherBox.styleId
                now: previewClock.date
                card: Config.widgetCards
                demo: !Weather.current
                scale: Math.min(1, weatherBox.width / Math.max(1, implicitWidth), weatherBox.height / Math.max(1, implicitHeight))
            }
        }
    }

    Component {
        id: launcherPreview
        LauncherPreview {}
    }

    Component {
        id: monitorPreview

        Item {
            id: monitorBox
            property string styleId

            MonitorFace {
                anchors.centerIn: parent
                style: monitorBox.styleId
                scale: Math.min(1, monitorBox.width / Math.max(1, implicitWidth), monitorBox.height / Math.max(1, implicitHeight))
            }
        }
    }

    Component {
        id: noticePreview
        NoticePreview {}
    }

    Component {
        id: photoPreview

        Item {
            id: photoBox
            property string styleId

            PhotoView {
                anchors.centerIn: parent
                style: photoBox.styleId
                source: PhotoFrame.source
                scale: Math.min(1, photoBox.width / Math.max(1, implicitWidth), photoBox.height / Math.max(1, implicitHeight))
            }
        }
    }

    // ── Widgets de escritorio ─────────────────────────────────────────────
    Component {
        id: widgetsPage

        Column {
            spacing: 20

            SettingsCard {
                title: "Reloj y saludo"
                icon: "schedule"

                SwitchRow {
                    icon: "schedule"
                    title: "Reloj"
                    description: "Hora grande sobre el escritorio"
                    checked: Config.widgetClockEnabled
                    onToggled: value => Config.widgetClockEnabled = value
                }
                StyleRow {
                    visible: Config.widgetClockEnabled
                    icon: "style"
                    title: "Estilo del reloj"
                    value: root.clockStyles.find(o => o.id === Config.widgetClockStyle)?.name ?? ""
                    onPick: root.openPicker("clock")
                }
                SwitchRow {
                    visible: Config.widgetClockEnabled && Config.widgetClockStyle === "digital"
                    icon: "timer"
                    title: "Mostrar segundos"
                    checked: Config.widgetClockSeconds
                    onToggled: value => Config.widgetClockSeconds = value
                }
                SwitchRow {
                    icon: "waving_hand"
                    title: "Saludo"
                    description: "Buenos días / tardes / noches, con clima y música"
                    checked: Config.widgetGreetingEnabled
                    onToggled: value => Config.widgetGreetingEnabled = value
                }
            }

            SettingsCard {
                title: "Música"
                icon: "album"

                SwitchRow {
                    icon: "album"
                    title: "Tarjeta de música"
                    description: "Solo aparece con un reproductor abierto"
                    checked: Config.widgetMediaEnabled
                    onToggled: value => Config.widgetMediaEnabled = value
                }
                ChoiceRow {
                    visible: Config.widgetMediaEnabled
                    icon: "lyrics"
                    title: "Qué muestra"
                    description: Config.widgetMediaMode === "lyrics"
                        ? "La letra en tiempo real (LRCLIB). Si no hay letra sincronizada, la tarjeta normal"
                        : "Portada, progreso y controles"
                    current: Config.widgetMediaMode
                    options: [
                        { value: "player", label: "Reproductor", icon: "music_note" },
                        { value: "lyrics", label: "Letra", icon: "lyrics" }
                    ]
                    onChosen: value => Config.widgetMediaMode = value
                }
                StyleRow {
                    visible: Config.widgetMediaEnabled && Config.widgetMediaMode === "lyrics"
                    icon: "style"
                    title: "Estilo de la letra"
                    value: root.lyricsStyles.find(o => o.id === Config.widgetLyricsStyle)?.name ?? ""
                    onPick: root.openPicker("lyrics")
                }
            }

            SettingsCard {
                title: "Foto"
                icon: "photo"

                SwitchRow {
                    icon: "photo"
                    title: "Marco de fotos"
                    description: "Una foto fija, o una carpeta que va cambiando al azar"
                    checked: Config.widgetPhotoEnabled
                    onToggled: value => Config.widgetPhotoEnabled = value
                }
                StyleRow {
                    visible: Config.widgetPhotoEnabled
                    icon: "style"
                    title: "Estilo del marco"
                    value: root.photoStyles.find(o => o.id === Config.widgetPhotoStyle)?.name ?? ""
                    onPick: root.openPicker("photo")
                }
                TextFieldRow {
                    visible: Config.widgetPhotoEnabled
                    icon: "folder_open"
                    title: "Foto o carpeta"
                    description: !Config.widgetPhotoPath ? "Pegá la ruta de una imagen o de una carpeta"
                        : PhotoFrame.isFolder ? (PhotoFrame.photos.length === 1 ? "1 foto en la carpeta" : `${PhotoFrame.photos.length} fotos en la carpeta`)
                        : "Una sola foto, fija"
                    text: Config.widgetPhotoPath
                    placeholder: "Ej.: ~/Imágenes/Viajes"
                    onCommitted: value => Config.widgetPhotoPath = value.trim()
                }
                RowBase {
                    visible: Config.widgetPhotoEnabled && PhotoFrame.canPick
                    icon: "image_search"
                    title: "Buscar en el explorador"

                    Row {
                        spacing: 8

                        ActionButton {
                            label: "Foto"
                            onClicked: root.pickPhoto("file")
                        }
                        ActionButton {
                            label: "Carpeta"
                            onClicked: root.pickPhoto("folder")
                        }
                    }
                }
                ChoiceRow {
                    visible: Config.widgetPhotoEnabled && PhotoFrame.isFolder
                    icon: "shuffle"
                    title: "Cambiar de foto"
                    description: "Elige otra de la carpeta, al azar"
                    current: Config.widgetPhotoInterval
                    options: [
                        { value: 0, label: "Nunca" },
                        { value: 5, label: "5 min" },
                        { value: 30, label: "30 min" },
                        { value: 60, label: "1 h" }
                    ]
                    onChosen: value => Config.widgetPhotoInterval = value
                }
            }

            SettingsCard {
                title: "Visualizador"
                icon: "graphic_eq"

                SwitchRow {
                    icon: "visibility"
                    title: "Mostrar visualizador"
                    description: "El espectro del audio sobre el fondo mientras suena música"
                    checked: Config.visualizerEnabled
                    onToggled: value => Config.visualizerEnabled = value
                }
                StyleRow {
                    visible: Config.visualizerEnabled
                    icon: "auto_awesome"
                    title: "Estilo del visualizador"
                    value: root.visualizerStyles.find(o => o.id === Visualizer.style)?.name ?? ""
                    onPick: root.openPicker("visualizer")
                }
                ChoiceRow {
                    visible: Config.visualizerEnabled
                    icon: "colorize"
                    title: "Color"
                    description: "De dónde sale el color del espectro"
                    current: Config.visualizerColor
                    options: [
                        { value: "cover", label: "Portada", icon: "album" },
                        { value: "accent", label: "Tema", icon: "palette" },
                        { value: "rainbow", label: "Arcoíris", icon: "gradient" }
                    ]
                    onChosen: value => Config.visualizerColor = value
                }
                SliderRow {
                    visible: Config.visualizerEnabled
                    icon: "contrast"
                    title: "Intensidad"
                    description: "Qué tan fuerte y lleno se ve el color"
                    value: Config.visualizerIntensity
                    from: 0
                    to: 1
                    stepSize: 0.05
                    display: v => Math.round(v * 100) + "%"
                    onMoved: value => Config.visualizerIntensity = value
                }
                SwitchRow {
                    icon: "vertical_align_top"
                    // Solo los tallos tienen tapitas: el punto queda arriba y cae despacio.
                    visible: Config.visualizerEnabled && Visualizer.style === "stems"
                    title: "Tapitas"
                    description: "El punto de cada tallo queda arriba y cae despacio"
                    checked: Config.visualizerCaps
                    onToggled: value => Config.visualizerCaps = value
                }
                SliderRow {
                    visible: Config.visualizerEnabled
                    icon: "view_week"
                    title: "Detalle"
                    description: "Cuántas frecuencias se dibujan"
                    value: Config.visualizerBars
                    from: 16
                    to: 96
                    stepSize: 8
                    display: v => Math.round(v)
                    onMoved: value => Config.visualizerBars = Math.round(value)
                }
                SliderRow {
                    icon: "width"
                    visible: Config.visualizerEnabled && Visualizer.style === "pills"
                    title: "Grosor de las píldoras"
                    value: Config.visualizerBarWidth
                    from: 0.2
                    to: 0.95
                    stepSize: 0.05
                    display: v => Math.round(v * 100) + "%"
                    onMoved: value => Config.visualizerBarWidth = value
                }
                SliderRow {
                    visible: Config.visualizerEnabled
                    icon: "height"
                    title: Visualizer.round ? "Tamaño" : "Altura"
                    description: Visualizer.round ? "De lado a lado del anillo" : "Hasta dónde llega el espectro"
                    value: Config.visualizerHeight
                    from: 80
                    to: 480
                    stepSize: 10
                    display: v => (Visualizer.round ? Visualizer.ringSize : Math.round(v)) + " px"
                    onMoved: value => Config.visualizerHeight = Math.round(value)
                }
                SliderRow {
                    visible: Config.visualizerEnabled
                    icon: "opacity"
                    title: "Opacidad"
                    value: Config.visualizerOpacity
                    from: 0.2
                    to: 1
                    stepSize: 0.05
                    display: v => Math.round(v * 100) + "%"
                    onMoved: value => Config.visualizerOpacity = value
                }
                SliderRow {
                    visible: Config.visualizerEnabled
                    icon: "speed"
                    title: "Sensibilidad"
                    description: "Cuánto saltan las barras con el volumen"
                    value: Config.visualizerGain
                    from: 0.5
                    to: 2.5
                    stepSize: 0.1
                    display: v => "×" + v.toFixed(1)
                    onMoved: value => Config.visualizerGain = value
                }
            }

            SettingsCard {
                visible: Config.visualizerEnabled
                title: "Ubicación del visualizador"
                icon: "open_with"

                RowBase {
                    icon: "drag_pan"
                    title: "Acomodar con el ratón"
                    description: `Arrastralo a cualquier lugar; rueda: ${Visualizer.round ? "tamaño" : "largo"}, clic derecho: girar`

                    ActionButton {
                        label: "Mover"
                        onClicked: {
                            Config.visualizerEnabled = true;
                            Settings.hide();
                            Visualizer.placing = true;
                        }
                    }
                }
                ChoiceRow {
                    icon: "place_item"
                    title: "Lugar"
                    description: "Atajos: cada uno ya mira hacia el centro"
                    current: {
                        const x = Config.visualizerX, y = Config.visualizerY, d = Config.visualizerDirection;
                        const near = (a, b) => Math.abs(a - b) < 0.02;
                        if (near(x, 0.5) && near(y, 1) && d === "up") return "bottom";
                        if (near(x, 0.5) && near(y, 0) && d === "down") return "top";
                        if (near(x, 0) && near(y, 0.5) && d === "right") return "left";
                        if (near(x, 1) && near(y, 0.5) && d === "left") return "right";
                        if (near(x, 0.5) && near(y, 0.5)) return "center";
                        return "";
                    }
                    options: [
                        { value: "bottom", label: "Abajo" },
                        { value: "top", label: "Arriba" },
                        { value: "left", label: "Izq." },
                        { value: "right", label: "Der." },
                        { value: "center", label: "Centro" }
                    ]
                    onChosen: value => {
                        const presets = {
                            bottom: { x: 0.5, y: 1, d: "up" },
                            top: { x: 0.5, y: 0, d: "down" },
                            left: { x: 0, y: 0.5, d: "right" },
                            right: { x: 1, y: 0.5, d: "left" },
                            center: { x: 0.5, y: 0.5, d: Config.visualizerDirection }
                        };
                        const p = presets[value];
                        Config.visualizerX = p.x;
                        Config.visualizerY = p.y;
                        Config.visualizerDirection = p.d;
                    }
                }
                ChoiceRow {
                    icon: "explore"
                    title: "Dirección"
                    description: "Hacia dónde crecen las barras"
                    current: Config.visualizerDirection
                    options: [
                        { value: "up", label: "", icon: "arrow_upward" },
                        { value: "down", label: "", icon: "arrow_downward" },
                        { value: "left", label: "", icon: "arrow_back" },
                        { value: "right", label: "", icon: "arrow_forward" }
                    ]
                    onChosen: value => Config.visualizerDirection = value
                }
                SliderRow {
                    icon: "straighten"
                    title: "Largo"
                    description: "Qué parte del borde de la pantalla ocupa"
                    value: Config.visualizerLength
                    from: 0.15
                    to: 1
                    stepSize: 0.01
                    display: v => Math.round(v * 100) + "%"
                    onMoved: value => Config.visualizerLength = value
                }
            }

            SettingsCard {
                title: "Información"
                icon: "info"

                SwitchRow {
                    icon: "monitor_heart"
                    title: "Monitor del sistema"
                    description: "CPU, memoria, temperatura y red"
                    checked: Config.widgetSystemEnabled
                    onToggled: value => Config.widgetSystemEnabled = value
                }
                StyleRow {
                    visible: Config.widgetSystemEnabled
                    icon: "style"
                    title: "Estilo del monitor"
                    value: root.monitorStyles.find(o => o.id === Config.widgetSystemStyle)?.name ?? ""
                    onPick: root.openPicker("monitor")
                }
                SwitchRow {
                    visible: Config.widgetSystemEnabled
                    icon: "swap_vert"
                    title: "Red en el monitor"
                    description: "Bajada y subida"
                    checked: Config.widgetSystemNet
                    onToggled: value => Config.widgetSystemNet = value
                }
                SwitchRow {
                    visible: Config.widgetSystemEnabled
                    icon: "schedule"
                    title: "Tiempo encendida"
                    description: "Cuánto hace que prendiste la computadora"
                    checked: Config.widgetSystemUptime
                    onToggled: value => Config.widgetSystemUptime = value
                }
                SwitchRow {
                    visible: Config.widgetSystemEnabled
                    icon: "local_fire_department"
                    title: "Qué está consumiendo"
                    description: "Con mucha carga, el programa que más usa la CPU"
                    checked: Config.widgetSystemProcess
                    onToggled: value => Config.widgetSystemProcess = value
                }
                SwitchRow {
                    icon: "partly_cloudy_day"
                    title: "Clima"
                    description: "Actual y pronóstico (Open-Meteo)"
                    checked: Config.widgetWeatherEnabled
                    onToggled: value => Config.widgetWeatherEnabled = value
                }
                StyleRow {
                    visible: Config.widgetWeatherEnabled
                    icon: "style"
                    title: "Estilo del clima"
                    value: root.weatherStyles.find(o => o.id === Config.widgetWeatherStyle)?.name ?? ""
                    onPick: root.openPicker("weather")
                }
                TextFieldRow {
                    visible: Config.widgetWeatherEnabled || Config.barTabWeather
                    icon: "location_on"
                    title: "Ciudad del clima"
                    description: "Para el widget y la isla. Solo se envía el nombre de la ciudad a Open-Meteo"
                    text: Config.weatherCity
                    placeholder: "Ej.: Buenos Aires"
                    onCommitted: value => Config.weatherCity = value.trim()
                }
            }

            SettingsCard {
                title: "Aspecto y posición"
                icon: "tune"

                RowBase {
                    icon: "edit"
                    title: "Editar en el escritorio"
                    description: "Mover, cambiar el tamaño de cada uno, agregar y quitar. También con clic derecho sobre un widget"

                    ActionButton {
                        label: "Editar"
                        onClicked: root.editDesktop()
                    }
                }

                SwitchRow {
                    icon: "crop_square"
                    title: "Tarjetas de vidrio"
                    description: "Si se apaga, solo texto con sombra"
                    checked: Config.widgetCards
                    onToggled: value => Config.widgetCards = value
                }
                SliderRow {
                    icon: "aspect_ratio"
                    title: "Tamaño de todos"
                    description: "Cada uno, además, tiene su tamaño propio en el modo edición"
                    value: Config.widgetScale
                    from: 0.6
                    to: 1.6
                    stepSize: 0.05
                    display: v => Math.round(v * 100) + "%"
                    onMoved: value => Config.widgetScale = value
                }
            }

            ResetButton { section: "widget|weatherCity|visualizer" }

            StyledText {
                width: parent.width
                visible: Config.visualizerEnabled && !Visualizer.available
                wrapMode: Text.Wrap
                color: Theme.textMuted
                font.pixelSize: Theme.font.small
                text: "Consejo: instalá cava (sudo apt install cava) para ver el espectro real de la música. Sin cava, las barras siguen el volumen real pero el reparto entre graves y agudos es aproximado."
            }
        }
    }

    // ── Apariencia ────────────────────────────────────────────────────────
    Component {
        id: appearancePage

        Column {
            spacing: 20

            SettingsCard {
                title: "Color de acento"
                icon: "palette"

                SwitchRow {
                    icon: "wallpaper"
                    title: "Colores del fondo"
                    description: !Config.themeFromWallpaper ? "Toda la shell toma los colores del fondo de pantalla, también de videos y fondos animados"
                        : WallpaperColors.ready ? "Siguiendo el fondo de pantalla; cambian solos con él"
                        : "Todavía no pude leer el fondo; mientras, uso el acento elegido"
                    checked: Config.themeFromWallpaper
                    onToggled: value => Config.themeFromWallpaper = value
                }

                Flow {
                    // Con los colores del fondo, el acento elegido queda de respaldo.
                    opacity: Config.themeFromWallpaper ? 0.45 : 1
                    Behavior on opacity { Anim {} }
                    width: parent.width
                    spacing: 10
                    padding: 12

                    Repeater {
                        model: Theme.accentPresets

                        Column {
                            id: swatch
                            required property var modelData
                            readonly property bool selected: Config.accent === modelData.id
                            spacing: 6

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 52
                                height: 52
                                radius: 26
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: swatch.modelData.primary }
                                    GradientStop { position: 1; color: swatch.modelData.secondary }
                                }
                                border.width: swatch.selected ? 3 : 0
                                border.color: Theme.text
                                scale: swatchTouch.pressed ? 0.9 : swatchTouch.containsMouse ? 1.08 : 1

                                Behavior on scale { Anim { duration: Theme.anim.fast; easing.bezierCurve: Theme.anim.expressiveFast } }

                                MaterialIcon {
                                    anchors.centerIn: parent
                                    text: "check"
                                    color: swatch.modelData.on
                                    scale: swatch.selected ? 1 : 0
                                    animateChange: false

                                    Behavior on scale { Anim { easing.bezierCurve: Theme.anim.expressiveFast } }
                                }

                                MouseArea {
                                    id: swatchTouch
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Config.accent = swatch.modelData.id
                                }
                            }

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: swatch.modelData.name
                                font.pixelSize: Theme.font.small
                                color: swatch.selected ? Theme.text : Theme.textMuted
                            }
                        }
                    }
                }
            }

            SettingsCard {
                title: "Movimiento"
                icon: "animation"

                SliderRow {
                    icon: "slow_motion_video"
                    title: "Velocidad de las animaciones"
                    description: "0 las desactiva; más de 1 las hace más lentas"
                    value: Config.animationScale
                    from: 0
                    to: 2
                    stepSize: 0.1
                    display: v => v === 0 ? "No" : "×" + v.toFixed(1)
                    onMoved: value => Config.animationScale = value
                }
            }

            ResetButton { section: "accent|themeFromWallpaper|animationScale" }
        }
    }

    // ── Barra superior ────────────────────────────────────────────────────
    Component {
        id: barPage

        Column {
            spacing: 20

            SettingsCard {
                title: "Ubicación"
                icon: "dock_to_bottom"

                ChoiceRow {
                    icon: "toolbar"
                    title: "Posición de la barra"
                    description: "Elegí el borde donde querés tenerla"
                    current: Config.barPosition
                    options: [
                        { value: "top", label: "Arriba", icon: "vertical_align_top" },
                        { value: "bottom", label: "Abajo", icon: "vertical_align_bottom" },
                        { value: "left", label: "Izquierda", icon: "align_horizontal_left" },
                        { value: "right", label: "Derecha", icon: "align_horizontal_right" }
                    ]
                    onChosen: value => Config.barPosition = value
                }
                SwitchRow {
                    icon: "dock_to_bottom"
                    title: "Unir al borde de la pantalla"
                    description: "La barra queda pegada al borde, sin margen ni esquinas redondeadas de ese lado"
                    checked: Config.barDocked
                    onToggled: value => Config.barDocked = value
                }
                SliderRow {
                    icon: "format_size"
                    title: "Tamaño de la barra"
                    description: "Agranda la barra con sus íconos y textos"
                    value: Config.barScale
                    from: 0.85
                    to: 1.5
                    stepSize: 0.05
                    display: v => Math.round(v * 100) + "%"
                    onMoved: value => Config.barScale = Math.round(value * 20) / 20
                }
                SwitchRow {
                    icon: "visibility_off"
                    title: "Ocultar sola"
                    description: "Se esconde cuando no la usás; aparece al llevar el ratón al borde"
                    checked: Config.barAutoHide
                    onToggled: value => Config.barAutoHide = value
                }
                ChoiceRow {
                    icon: "align_horizontal_center"
                    title: "Qué va en el medio"
                    description: "La barra entera, o el avatar con el reloj"
                    current: Config.barAlignment
                    options: [
                        { value: "center", label: "Barra" },
                        { value: "clock", label: "Reloj" }
                    ]
                    onChosen: value => Config.barAlignment = value
                }

                Item {
                    width: parent.width
                    height: 84

                    Rectangle {
                        anchors.centerIn: parent
                        width: 150
                        height: 72
                        radius: Theme.radius.normal
                        color: Theme.surfaceContainer
                        border.width: 1
                        border.color: Theme.outline

                        Rectangle {
                            x: Config.barPosition === "left" ? 5 : Config.barPosition === "right" ? parent.width - width - 5 : 13
                            y: Config.barPosition === "top" ? 5 : Config.barPosition === "bottom" ? parent.height - height - 5 : 13
                            width: Config.barPosition === "left" || Config.barPosition === "right" ? 5 : parent.width - 26
                            height: Config.barPosition === "left" || Config.barPosition === "right" ? parent.height - 26 : 5
                            radius: 3
                            color: Theme.primary

                            Behavior on x { Anim { duration: Theme.anim.normal } }
                            Behavior on y { Anim { duration: Theme.anim.normal } }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 34
                            height: 24
                            radius: 5
                            color: Qt.alpha(Theme.text, 0.08)
                            border.width: 1
                            border.color: Qt.alpha(Theme.text, 0.1)
                        }
                    }

                    StyledText {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "VISTA PREVIA"
                        color: Theme.textMuted
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 1.1
                    }
                }
            }

            SettingsCard {
                title: "Módulos (izquierda)"
                icon: "view_module"

                SwitchRow {
                    icon: "workspaces"
                    title: "Escritorios"
                    checked: Config.barShowWorkspaces
                    onToggled: value => Config.barShowWorkspaces = value
                }
                ChoiceRow {
                    visible: Config.barShowWorkspaces
                    icon: "format_list_numbered"
                    title: "Estilo de escritorios"
                    description: "Cómo se ve cada escritorio en la barra"
                    current: ["numbers", "pills", "orbit", "apps"].includes(Config.barWorkspaceStyle)
                        ? Config.barWorkspaceStyle
                        : ["dots", "pacman"].includes(Config.barWorkspaceStyle) ? "pills" : "numbers"
                    options: [
                        { value: "numbers", label: "Números", icon: "looks_one" },
                        { value: "pills", label: "Píldoras", icon: "more_horiz" },
                        { value: "orbit", label: "Órbita", icon: "commit" },
                        { value: "apps", label: "Apps", icon: "apps" }
                    ]
                    onChosen: value => Config.barWorkspaceStyle = value
                }
                SliderRow {
                    visible: Compositor.hyprland && Config.barShowWorkspaces
                    icon: "grid_view"
                    title: "Espacios de trabajo"
                    description: "Cuántos se muestran aunque estén vacíos"
                    value: Config.hyprlandWorkspaces
                    from: 1
                    to: 10
                    stepSize: 1
                    display: v => Math.round(v)
                    onMoved: value => Config.hyprlandWorkspaces = Math.round(value)
                }
                SwitchRow {
                    icon: "web_asset"
                    title: "Ventana activa"
                    description: "Icono y título de la ventana enfocada"
                    checked: Config.barShowActiveWindow
                    onToggled: value => Config.barShowActiveWindow = value
                }
            }

            SettingsCard {
                title: "Estado (derecha)"
                icon: "tune"

                SwitchRow {
                    icon: "sports_esports"
                    title: "Modo gaming"
                    description: "Botón para prenderlo; clic derecho abre sus ajustes"
                    checked: Config.barShowGameMode
                    onToggled: value => Config.barShowGameMode = value
                }
                SwitchRow {
                    icon: "coffee"
                    title: "Cafeína"
                    description: "Evitar que la pantalla se apague"
                    checked: Config.barShowCaffeine
                    onToggled: value => Config.barShowCaffeine = value
                }
                SwitchRow {
                    icon: "speed"
                    title: "Perfil de energía"
                    description: "Ahorro, Equilibrado o Rendimiento; clic para cambiarlo"
                    checked: Config.barShowPowerProfile
                    onToggled: value => Config.barShowPowerProfile = value
                }
                SwitchRow {
                    icon: "wifi"
                    title: "Red"
                    checked: Config.barShowNetwork
                    onToggled: value => Config.barShowNetwork = value
                }
                SwitchRow {
                    icon: "bluetooth"
                    title: "Bluetooth"
                    description: "Clic para prenderlo o apagarlo; clic derecho abre los dispositivos"
                    checked: Config.barShowBluetooth
                    onToggled: value => Config.barShowBluetooth = value
                }
                SwitchRow {
                    icon: "brightness_6"
                    title: "Brillo"
                    checked: Config.barShowBrightness
                    onToggled: value => Config.barShowBrightness = value
                }
                SwitchRow {
                    icon: "volume_up"
                    title: "Volumen"
                    checked: Config.barShowVolume
                    onToggled: value => Config.barShowVolume = value
                }
                SwitchRow {
                    icon: "battery_full"
                    title: "Batería"
                    checked: Config.barShowBattery
                    onToggled: value => Config.barShowBattery = value
                }
            }

            SettingsCard {
                title: "Avatar"
                icon: "face"

                SwitchRow {
                    icon: "account_circle"
                    title: "Mostrar avatar"
                    description: "Junto al reloj de la isla central"
                    checked: Config.barShowAvatar
                    onToggled: value => Config.barShowAvatar = value
                }
                // Un personaje dibujado por la shell; sus ojos siguen al cursor.
                DrawnAvatarPicker {
                    visible: Config.barShowAvatar
                }

                ChoiceRow {
                    visible: Config.barShowAvatar
                    icon: "interests"
                    title: "Forma"
                    current: Config.barAvatarShape
                    options: [
                        { value: "circle", label: "Círculo" },
                        { value: "squircle", label: "Squircle" },
                        { value: "flower", label: "Flor" },
                        { value: "hexagon", label: "Hexágono" }
                    ]
                    onChosen: value => Config.barAvatarShape = value
                }
                SwitchRow {
                    visible: Config.barShowAvatar
                    icon: "ads_click"
                    title: "Sigue al cursor"
                    checked: Config.barAvatarFollow
                    onToggled: value => Config.barAvatarFollow = value
                }
            }

            SettingsCard {
                title: "Isla central"
                icon: "tab"

                SwitchRow {
                    icon: "history"
                    title: "Recordar la última pestaña"
                    description: "Si está apagado, la isla siempre abre en la primera"
                    checked: Config.barIslandRemember
                    onToggled: value => Config.barIslandRemember = value
                }
            }

            SettingsCard {
                title: "Avisos de la isla"
                icon: "notifications"

                SwitchRow {
                    icon: "notifications_active"
                    title: "Mostrar avisos"
                    description: "La isla se abre un momento cuando algo cambia"
                    checked: Config.barNotices
                    onToggled: value => Config.barNotices = value
                }
                StyleRow {
                    visible: Config.barNotices
                    icon: "style"
                    title: "Estilo de los avisos"
                    value: root.noticeStyles.find(o => o.id === Config.barNoticeStyle)?.name ?? ""
                    onPick: root.openPicker("notice")
                }
                SwitchRow {
                    visible: Config.barNotices
                    icon: "volume_up"
                    title: "Volumen"
                    description: "Al subirlo, bajarlo o silenciarlo"
                    checked: Config.barNoticeVolume
                    onToggled: value => Config.barNoticeVolume = value
                }
                SwitchRow {
                    visible: Config.barNotices
                    icon: "mic"
                    title: "Micrófono"
                    description: "Al silenciarlo o activarlo"
                    checked: Config.barNoticeMic
                    onToggled: value => Config.barNoticeMic = value
                }
                SwitchRow {
                    visible: Config.barNotices
                    icon: "brightness_6"
                    title: "Brillo"
                    checked: Config.barNoticeBrightness
                    onToggled: value => Config.barNoticeBrightness = value
                }
                SwitchRow {
                    visible: Config.barNotices
                    icon: "album"
                    title: "Cambio de tema"
                    description: "Cuando empieza otra canción"
                    checked: Config.barNoticeTrack
                    onToggled: value => Config.barNoticeTrack = value
                }
                SwitchRow {
                    visible: Config.barNotices
                    icon: "battery_full"
                    title: "Batería"
                    description: "Al enchufar, desenchufar y cuando queda poca"
                    checked: Config.barNoticeBattery
                    onToggled: value => Config.barNoticeBattery = value
                }
                SwitchRow {
                    visible: Config.barNotices
                    icon: "tune"
                    title: "Modos"
                    description: "Cafeína, modo gaming y perfil de energía"
                    checked: Config.barNoticeModes
                    onToggled: value => Config.barNoticeModes = value
                }
            }

            SettingsCard {
                title: "Pestañas de la isla · arrastrá para ordenar"
                icon: "swap_vert"

                IslandTabsEditor {}
            }

            ResetButton { section: "bar|hyprlandWorkspaces" }
        }
    }

    // ── Dock ──────────────────────────────────────────────────────────────
    Component {
        id: launcherPage

        Column {
            spacing: 20

            SettingsCard {
                title: "Lanzador"
                icon: "apps"

                StyleRow {
                    icon: "style"
                    title: "Estilo del lanzador"
                    value: root.launcherStyles.find(o => o.id === Config.launcherStyle)?.name ?? ""
                    onPick: root.openPicker("launcher")
                }
                SwitchRow {
                    icon: "travel_explore"
                    title: "Buscar en la web"
                    description: "Al final de los resultados; solo se envía si la elegís"
                    checked: Config.launcherWeb
                    onToggled: value => Config.launcherWeb = value
                }
                ChoiceRow {
                    visible: Config.launcherWeb
                    icon: "language"
                    title: "Buscador"
                    current: Config.launcherWebSearch
                    options: [
                        { value: "duckduckgo", label: "DuckDuckGo" },
                        { value: "google", label: "Google" }
                    ]
                    onChosen: value => Config.launcherWebSearch = value
                }
            }

            SettingsCard {
                title: "Qué podés escribir"
                icon: "lightbulb"

                Repeater {
                    model: [
                        ["apps", "obsidian", "Abre la app, o va a su ventana si ya está abierta"],
                        ["calculate", "120*1,21 · 15% de 80", "Hace la cuenta y copia el resultado"],
                        ["volume_up", "volumen 40 · brillo 70", "Lo deja en ese nivel"],
                        ["bolt", "cafeína · captura · apagar", "Acciones de Elaren y de la sesión"],
                        ["settings", "reloj · atajos · dock", "Abre esa parte de la configuración"]
                    ]
                    RowBase {
                        required property var modelData
                        icon: modelData[0]
                        title: modelData[1]
                        description: modelData[2]
                    }
                }
            }

            ResetButton { section: "launcher" }
        }
    }

    Component {
        id: dockPage

        Column {
            spacing: 20

            SettingsCard {
                title: "Comportamiento"
                icon: "space_dashboard"

                SwitchRow {
                    icon: "visibility"
                    title: "Mostrar dock"
                    checked: Config.dockEnabled
                    onToggled: value => Config.dockEnabled = value
                }
                SwitchRow {
                    icon: "unfold_less"
                    title: "Ocultar automáticamente"
                    description: "Aparece al llevar el ratón al borde inferior"
                    checked: Config.dockAutoHide
                    onToggled: value => Config.dockAutoHide = value
                }
                SwitchRow {
                    icon: "zoom_in"
                    title: "Ampliar al pasar el ratón"
                    checked: Config.dockMagnification
                    onToggled: value => Config.dockMagnification = value
                }
                SliderRow {
                    icon: "photo_size_select_large"
                    title: "Tamaño de los iconos"
                    value: Config.dockIconSize
                    from: 32
                    to: 72
                    stepSize: 2
                    display: v => Math.round(v) + " px"
                    onMoved: value => Config.dockIconSize = Math.round(value)
                }
            }

            ResetButton { section: "dock" }
        }
    }

    // ── Fondo ─────────────────────────────────────────────────────────────
    Component {
        id: wallpaperPage

        Column {
            spacing: 20

            SettingsCard {
                title: "Fondo de pantalla"
                icon: "wallpaper"

                RowBase {
                    icon: "view_carousel"
                    title: "Gestor de wallpapers"
                    description: "Recorré tus carpetas con vista previa. Para un atajo (p. ej. Super+W): call wallpapers toggle"

                    ActionButton {
                        label: "Abrir"
                        onClicked: {
                            Settings.hide();
                            WallpaperCarousel.show();
                        }
                    }
                }
                ChoiceRow {
                    icon: "brush"
                    title: "Quién dibuja el fondo"
                    description: "Auto usa skwd-wall si su daemon está en modo standalone"
                    current: Config.wallpaperProviderSetting
                    options: [
                        { value: "auto", label: "Auto" },
                        { value: "elaren", label: "Elaren" },
                        { value: "skwd", label: "skwd-wall" }
                    ]
                    onChosen: value => Config.wallpaperProviderSetting = value
                }
                ChoiceRow {
                    icon: "animation"
                    title: "Transición"
                    description: "Cómo entra un fondo nuevo cuando lo dibuja Elaren"
                    current: Config.wallpaperTransition
                    options: [
                        { value: "fade", label: "Fundido" },
                        { value: "zoom", label: "Zoom" },
                        { value: "slide", label: "Deslizar" },
                        { value: "wipe", label: "Barrido" },
                        { value: "circle", label: "Círculo" },
                        { value: "random", label: "Al azar" }
                    ]
                    onChosen: value => Config.wallpaperTransition = value
                }
                SliderRow {
                    icon: "swap_horiz"
                    title: "Paralaje"
                    description: "Cuánto se desliza el fondo al cambiar de escritorio"
                    value: Config.wallpaperParallax
                    from: 0
                    to: 80
                    stepSize: 4
                    display: v => Math.round(v) + " px"
                    onMoved: value => Config.wallpaperParallax = Math.round(value)
                }
                TextFieldRow {
                    icon: "folder"
                    title: "Carpeta de fondos"
                    description: "La que muestra el gestor de wallpapers"
                    text: Config.wallpaperDir
                    placeholder: Wallpaper.picturesDir + "/Wallpapers"
                    onCommitted: value => Config.wallpaperDir = value.trim().replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
                }
            }

            ResetButton { section: "wallpaper" }
        }
    }

    // ── Modo gaming ───────────────────────────────────────────────────────
    Component {
        id: gamingPage

        Column {
            spacing: 20

            SettingsCard {
                title: "Modo gaming"
                icon: "sports_esports"

                SwitchRow {
                    icon: "bolt"
                    title: "Activado"
                    description: GameMode.autoActive && !GameMode.manual
                        ? "Lo activó un juego con GameMode; apagarlo lo deja apagado hasta el próximo"
                        : "Solo por esta sesión. También: qs ipc call gamemode toggle"
                    checked: GameMode.active
                    onToggled: value => value ? GameMode.enable() : GameMode.disable()
                }
                SwitchRow {
                    icon: "smart_toy"
                    title: "Activar con Feral GameMode"
                    description: !Config.gameModeAuto
                        ? "Mientras un juego corra con gamemoderun (p. ej. en Steam: gamemoderun %command%)"
                        : GameMode.feralAvailable
                            ? (GameMode.gameCount > 0 ? `Detectado: ${GameMode.gameCount} juego(s) usando GameMode` : "gamemoded disponible, sin juegos ahora")
                            : "No encuentro gamemoded: instalá el paquete gamemode"
                    checked: Config.gameModeAuto
                    onToggled: value => Config.gameModeAuto = value
                }
            }

            SettingsCard {
                title: "Mientras está activo"
                icon: "tune"

                SwitchRow {
                    icon: "visibility_lock"
                    title: "Mantener la pantalla encendida"
                    description: "No se apaga ni se bloquea por inactividad (útil con mando)"
                    checked: Config.gameModeInhibitIdle
                    onToggled: value => Config.gameModeInhibitIdle = value
                }
                RowBase {
                    icon: "power_settings_new"
                    title: "Siempre se apagan"
                    description: "Visualizador y widgets se apagan; el dock se oculta y aparece al acercar el cursor. Métricas cada 10 s."
                }
            }

            ResetButton { section: "gameMode" }
        }
    }

    // ── Atajos globales ──────────────────────────────────────────────────
    Component {
        id: shortcutsPage

        Column {
            id: shortcutPageContent
            spacing: 20
            property string query: ""
            readonly property list<var> visibleGroups: {
                const q = query.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
                return root.shortcutService.catalogGroups.map(group => {
                    const groupName = group.title.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
                    const actions = group.actions.filter(action => {
                        const title = action.title.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
                        return !q || groupName.includes(q) || title.includes(q);
                    });
                    return { id: group.id, title: group.title, icon: group.icon, actions };
                }).filter(group => group.actions.length > 0);
            }

            SettingsCard {
                title: "Atajos de Elaren"
                icon: "keyboard"

                RowBase {
                    visible: !Compositor.hyprland
                    icon: "keyboard_alt"
                    title: "Configurar combinaciones"
                    description: "Se abre el configurador de Wayland. Ahí elegís las teclas y el entorno de escritorio las guarda para Elaren."

                    ActionButton {
                        label: "Configurar"
                        onClicked: root.shortcutService.configure()
                    }
                }
                RowBase {
                    visible: Compositor.hyprland
                    icon: "keyboard_alt"
                    title: "Atajos de Hyprland"
                    description: root.shortcutService.hyprlandMessage || root.shortcutService.message
                        || "Elegí Asignar junto a una acción. Elaren guarda la combinación y la registra en Hyprland. Si la combinación ya está en hyprland.conf o hyprland.lua, Hyprland la usa antes: sacala de ahí primero."
                }
                RowBase {
                    visible: !Compositor.hyprland
                    icon: root.shortcutService.message ? "error" : root.shortcutService.running ? "info" : "sync"
                    title: root.shortcutService.message ? "Estado del portal"
                        : root.shortcutService.running ? "Acciones disponibles" : "Conectando con Wayland…"
                    description: root.shortcutService.message || (root.shortcutService.running
                        ? "Capturas, paneles, escritorio, multimedia y sesión."
                        : "El portal todavía no confirmó el registro de Elaren.")
                }
            }

            TextFieldRow {
                icon: "search"
                title: "Buscar una acción"
                description: "Escribí y confirmá con Enter o al salir del campo. Dejalo vacío para ver todas."
                text: shortcutPageContent.query
                placeholder: "Captura, volumen, widgets…"
                onCommitted: value => shortcutPageContent.query = value.trim()
            }

            SettingsCard {
                title: "Acciones disponibles"
                icon: "keyboard_command_key"

                Column {
                    width: parent.width
                    spacing: 10

                    Repeater {
                        model: shortcutPageContent.visibleGroups

                        delegate: SettingsCard {
                            required property var modelData
                            property bool expanded: modelData.id === "capture" || shortcutPageContent.query !== ""

                            title: modelData.title
                            icon: modelData.icon

                            Item {
                                width: parent.width
                                height: groupToggle.implicitHeight

                                RowBase {
                                    id: groupToggle
                                    width: parent.width
                                    icon: expanded ? "expand_less" : "expand_more"
                                    title: `${modelData.actions.length} acciones`
                                    description: expanded ? "Ocultar acciones" : "Ver combinaciones asignadas"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: expanded = !expanded
                                }
                            }

                            Column {
                                width: parent.width - 8
                                x: 4
                                visible: expanded

                                Repeater {
                                    model: modelData.actions

                                    delegate: RowBase {
                                        id: shortcutActionRow
                                        required property var modelData
                                        focus: Compositor.hyprland
                                            && root.shortcutService.capturingId === modelData.id
                                        Keys.onPressed: event => {
                                            if (!Compositor.hyprland || !root.shortcutService.capturingId) return;
                                            event.accepted = true;
                                            root.shortcutService.captureKey(event.key, event.modifiers);
                                        }

                                        icon: modelData.icon
                                        title: modelData.title
                                        description: {
                                            if (Compositor.hyprland) {
                                                return root.shortcutService.capturingId === modelData.id
                                                    ? "Presioná la combinación. Esc cancela."
                                                    : root.shortcutService.bindingFor(modelData.id) || "Sin asignar";
                                            }
                                            const shortcut = root.shortcutService.shortcuts.find(s => s[0] === modelData.id);
                                            return shortcut?.[1]?.trigger_description || "Sin asignar";
                                        }

                                        Row {
                                            width: implicitWidth
                                            height: implicitHeight
                                            spacing: 8

                                            ActionButton {
                                                visible: Compositor.hyprland
                                                label: root.shortcutService.capturingId === shortcutActionRow.modelData.id
                                                    ? "Escuchando…"
                                                    : root.shortcutService.bindingFor(shortcutActionRow.modelData.id) ? "Cambiar" : "Asignar"
                                                onClicked: {
                                                    root.shortcutService.beginCapture(shortcutActionRow.modelData.id);
                                                    shortcutActionRow.forceActiveFocus();
                                                }
                                            }
                                            ActionButton {
                                                visible: Compositor.hyprland
                                                    && root.shortcutService.bindingFor(shortcutActionRow.modelData.id) !== ""
                                                label: "Quitar"
                                                onClicked: root.shortcutService.remove(shortcutActionRow.modelData.id)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                StyledText {
                    visible: shortcutPageContent.visibleGroups.length === 0
                    width: parent.width - 24
                    x: 12
                    text: "No encontré acciones con ese nombre."
                    color: Theme.textMuted
                    wrapMode: Text.WordWrap
                }
            }

            StyledText {
                width: parent.width - 32
                x: 16
                text: Compositor.hyprland
                    ? "En Hyprland, Elaren registra y guarda sus combinaciones con el IPC de Hyprland; no escribe en hyprland.conf."
                    : "En Plasma, las combinaciones se asignan desde el portal de Wayland. Elaren no modifica archivos del compositor."
                color: Theme.textMuted
                font.pixelSize: Theme.font.small
                wrapMode: Text.WordWrap
            }
        }
    }

    // ── Pantalla de bloqueo ───────────────────────────────────────────────
    Component {
        id: lockscreenPage

        Column {
            spacing: 20

            Component.onCompleted: LockScreen.refresh()

            SettingsCard {
                title: "Pantalla de bloqueo"
                icon: "lock"

                // Hyprland: bloquea Elaren mismo (services/SessionLock.qml).
                RowBase {
                    visible: SessionLock.supported
                    icon: SessionLock.available ? "verified_user" : "error"
                    title: SessionLock.available ? "La usa Elaren" : "No disponible"
                    description: SessionLock.available
                        ? "Bloquea la sesión con el protocolo seguro de Wayland y verifica tu contraseña con PAM. Con hypridle, usá loginctl lock-session en on-timeout y before_sleep_cmd, sin lock_cmd (ver README)."
                        : "No se pudo cargar el bloqueo: Quickshell necesita sus módulos de PAM y de bloqueo de sesión. Mientras tanto se usa loginctl lock-session."
                }

                // Plasma: interfaz para kscreenlocker
                SwitchRow {
                    visible: !SessionLock.supported
                    icon: "lock_person"
                    title: "Usar la pantalla de Elaren"
                    description: {
                        if (LockScreen.busy) return "Aplicando…";
                        switch (LockScreen.state) {
                        case "active": return "En uso. La seguridad sigue a cargo del bloqueador de KDE.";
                        case "pending": return "Instalada: se usa desde el próximo inicio de sesión";
                        case "blocked": return "Instalada, pero no se usa: plasmashellrc fija [Shell] ShellPackage";
                        case "unsupported": return "Instalada, pero no se usa: esta sesión no inicia KWin con systemd";
                        default: return "Reemplaza la interfaz de kscreenlocker (no cambia cómo se autentica)";
                        }
                    }
                    checked: LockScreen.installed
                    onToggled: value => value ? LockScreen.install() : LockScreen.uninstall()
                }
                RowBase {
                    visible: !SessionLock.supported
                    icon: "preview"
                    title: "Probarla"
                    description: "Se abre sin bloquear la sesión; se cierra con tu contraseña"

                    ActionButton {
                        label: "Probar"
                        onClicked: LockScreen.test()
                    }
                }
                RowBase {
                    icon: "lock_clock"
                    title: "Bloquear ahora"

                    ActionButton {
                        label: "Bloquear"
                        onClicked: {
                            Settings.hide();
                            Power.run("lock");
                        }
                    }
                }
                RowBase {
                    visible: !SessionLock.supported && LockScreen.message !== ""
                    icon: "info"
                    title: "Último mensaje"
                    description: LockScreen.message
                }
            }

            SettingsCard {
                title: "Aspecto"
                icon: "palette"

                SwitchRow {
                    icon: "blur_on"
                    title: "Desenfocar el fondo"
                    checked: Config.lockscreenBlur
                    onToggled: value => Config.lockscreenBlur = value
                }
                SwitchRow {
                    icon: "timer"
                    title: "Mostrar segundos"
                    checked: Config.lockscreenClockSeconds
                    onToggled: value => Config.lockscreenClockSeconds = value
                }
                // Todavía solo en la pantalla de Plasma
                SwitchRow {
                    visible: !SessionLock.supported
                    icon: "music_note"
                    title: "Controles de música"
                    checked: Config.lockscreenShowMedia
                    onToggled: value => Config.lockscreenShowMedia = value
                }
                RowBase {
                    visible: !SessionLock.supported
                    icon: "sync"
                    title: "Se copian solos"
                    description: "El acento, la forma del avatar y la velocidad de las animaciones. Con avatar dibujado se usa la foto de tu cuenta."
                }
            }

            ResetButton { section: "lockscreen" }
        }
    }

    // ── Acerca de ─────────────────────────────────────────────────────────
    Component {
        id: aboutPage

        Column {
            spacing: 20

            SettingsCard {
                title: "Archivo de configuración"
                icon: "description"

                RowBase {
                    icon: "folder_open"
                    title: "settings.json"
                    description: Config.file

                    ActionButton {
                        label: "Abrir"
                        onClicked: Quickshell.execDetached(["xdg-open", Config.file])
                    }
                }
            }

            SettingsCard {
                title: "Restablecer"
                icon: "restart_alt"

                RowBase {
                    icon: "warning"
                    title: "Volver todo a los valores por defecto"
                    description: "Afecta a todas las secciones. Pide confirmación."

                    ActionButton {
                        id: resetAll
                        property bool armed: false
                        label: armed ? "¿Seguro?" : "Restablecer"
                        danger: armed
                        onClicked: {
                            if (!armed) {
                                armed = true;
                                disarm.restart();
                                return;
                            }
                            armed = false;
                            Config.reset("");
                        }

                        Timer {
                            id: disarm
                            interval: 3000
                            onTriggered: resetAll.armed = false
                        }
                    }
                }
            }
        }
    }

    // ── Piezas internas ───────────────────────────────────────────────────
    component ActionButton: Rectangle {
        id: action

        property string label
        property bool danger: false
        signal clicked()

        width: actionLabel.implicitWidth + 28
        height: 32
        radius: 16
        color: danger ? Theme.error : Qt.alpha(Theme.primary, 0.18)

        Behavior on width { Anim { easing.bezierCurve: Theme.anim.expressive } }
        Behavior on color { CAnim {} }

        StyledText {
            id: actionLabel
            anchors.centerIn: parent
            text: action.label
            font.weight: Font.Bold
            color: action.danger ? Theme.surface : Theme.primary
        }

        StateLayer {
            radius: 16
            onClicked: action.clicked()
        }
    }

    // Fila que muestra el estilo en uso y abre el selector con vistas previas.
    component StyleRow: RowBase {
        id: styleRow

        property string value
        signal pick()

        Row {
            spacing: 12

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: styleRow.value
                color: Theme.textMuted
                animate: true
            }
            ActionButton {
                anchors.verticalCenter: parent.verticalCenter
                label: "Elegir"
                onClicked: styleRow.pick()
            }
        }
    }

    // Restablece las claves de una sección (prefijos separados por "|").
    component ResetButton: Item {
        id: reset

        property string section

        width: parent?.width ?? 0
        height: 36

        ActionButton {
            anchors.right: parent.right
            label: "Restablecer esta sección"
            onClicked: {
                for (const prefix of reset.section.split("|")) Config.reset(prefix);
            }
        }
    }
}
