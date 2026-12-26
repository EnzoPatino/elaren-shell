pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Avisos de la isla: volumen, micrófono, brillo, cambio de tema, batería y modos. Acá se
// decide qué avisar y cuándo; lo muestra cada barra (modules/bar/Bar.qml) con
// el estilo de Config.barNoticeStyle.
//
// `current`: { kind, icon, title, detail, value, on, mood }
//   value: 0..1 (puede pasar de 1 si el volumen está amplificado), -1 = sin nivel
//   on: true / false para lo que se prende y se apaga; null = no aplica
//   mood: gesto del avatar (ver components/DrawnAvatar.qml)
Singleton {
    id: root

    property bool showing: false
    property var current: ({ kind: "", icon: "", title: "", detail: "", value: -1, on: null, mood: "" })
    // Pantalla donde va el aviso: la del puntero.
    property string screenName: ""
    // Pantalla de la barra que lo está mostrando, "" si ninguna (los widgets
    // de la barra no lo repiten).
    property string shownOn: ""
    readonly property bool onScreen: shownOn !== ""

    function push(notice: var): void {
        if (!Config.barNotices || SessionLock.locked) return;
        current = Object.assign({ kind: "", icon: "", title: "", detail: "", value: -1, on: null, mood: "" }, notice);
        hideTimer.interval = notice.time ?? 2000;
        if (showing) hideTimer.restart();
        locate();
    }

    // Averigua dónde mostrarlo y recién ahí lo muestra. Si ya está a la vista
    // vuelve a preguntar, por si el puntero cambió de monitor, pero no en cada
    // paso del volumen con la tecla apretada.
    property bool locating: false
    property real locatedAt: 0
    function locate(): void {
        if (locating || showing && Date.now() - locatedAt < 300) return;
        locating = true;
        Compositor.withFocusedScreen(name => {
            locating = false;
            locatedAt = Date.now();
            screenName = name;
            showing = true;
            hideTimer.restart();
        });
    }

    Timer {
        id: hideTimer
        onTriggered: root.showing = false
    }

    // Al arrancar los servicios informan sus valores iniciales: no son avisos.
    property bool primed: false
    Timer {
        interval: 4000
        running: true
        onTriggered: {
            root.lastTrack = root.trackKey;
            root.rememberBattery();
            root.checkVolume();
            root.checkMic();
            root.checkBrightness();
            root.primed = true;
        }
    }

    // ── Volumen ───────────────────────────────────────────────────────────
    property var lastSink: null
    property int lastVolume: -1
    property bool lastMuted: false

    function checkVolume(): void {
        if (!Audio.ready) {
            lastSink = null;
            return;
        }
        const percent = Math.round(Audio.volume * 100);
        const changed = percent !== lastVolume || Audio.muted !== lastMuted;
        // Otra salida de audio trae su propio volumen: no lo cambió nadie.
        const sameSink = lastSink === Audio.sink;
        lastSink = Audio.sink;
        lastVolume = percent;
        lastMuted = Audio.muted;
        if (!changed || !sameSink || !primed || !Config.barNoticeVolume) return;
        const silent = Audio.muted || percent === 0;
        push({ kind: "volume", icon: Audio.icon, value: Audio.muted ? 0 : Audio.volume,
               title: Audio.muted ? "Silenciado" : "", mood: silent ? "mute" : "volume" });
    }
    // `callLater`: junta volumen y silencio en un solo aviso, y espera a que se
    // actualice lo que depende de ellos (el ícono).
    Connections {
        target: Audio
        function onVolumeChanged(): void { Qt.callLater(root.checkVolume); }
        function onMutedChanged(): void { Qt.callLater(root.checkVolume); }
        function onReadyChanged(): void { Qt.callLater(root.checkVolume); }
        function onSinkChanged(): void { Qt.callLater(root.checkVolume); }
    }

    // ── Micrófono ─────────────────────────────────────────────────────────
    // Solo al silenciarlo o activarlo: el nivel lo mueven solas las apps de
    // llamadas, y sería un aviso tras otro.
    property var lastSource: null
    property bool lastMicMuted: false

    function checkMic(): void {
        if (!Audio.sourceReady) {
            lastSource = null;
            return;
        }
        const muted = Audio.sourceMuted;
        const changed = muted !== lastMicMuted && lastSource === Audio.source;
        lastSource = Audio.source;
        lastMicMuted = muted;
        if (!changed || !primed || !Config.barNoticeMic) return;
        push({ kind: "mic", icon: muted ? "mic_off" : "mic", title: muted ? "Micrófono silenciado" : "Micrófono activado",
               on: !muted, mood: muted ? "mute" : "happy" });
    }
    Connections {
        target: Audio
        function onSourceMutedChanged(): void { Qt.callLater(root.checkMic); }
        function onSourceReadyChanged(): void { Qt.callLater(root.checkMic); }
        function onSourceChanged(): void { Qt.callLater(root.checkMic); }
    }

    // ── Brillo ────────────────────────────────────────────────────────────
    property int lastBrightness: -1

    function checkBrightness(): void {
        if (!Brightness.available) return;
        const percent = Math.round(Brightness.value * 100);
        const changed = lastBrightness >= 0 && percent !== lastBrightness;
        lastBrightness = percent;
        if (changed && primed && Config.barNoticeBrightness)
            push({ kind: "brightness", icon: Brightness.icon, value: Brightness.value, mood: "brightness" });
    }
    Connections {
        target: Brightness
        function onValueChanged(): void { Qt.callLater(root.checkBrightness); }
    }

    // ── Cambio de tema ────────────────────────────────────────────────────
    // El título y el artista llegan por separado: se espera a que se queden
    // quietos. Pausar y seguir con el mismo tema no avisa.
    readonly property string trackKey: Media.active?.trackTitle ? `${Media.active.trackTitle}\n${Media.artist}` : ""
    property string lastTrack: ""

    onTrackKeyChanged: trackSettle.restart()
    Connections {
        target: Media
        function onPlayingChanged(): void { trackSettle.restart(); }
    }
    Timer {
        id: trackSettle
        interval: 450
        onTriggered: {
            if (!root.primed || !Media.playing || !root.trackKey || root.trackKey === root.lastTrack) return;
            root.lastTrack = root.trackKey;
            if (Config.barNoticeTrack)
                root.push({ kind: "track", icon: "music_note", title: Media.title, detail: Media.artist, mood: "music", time: 3500 });
        }
    }

    // ── Batería ───────────────────────────────────────────────────────────
    readonly property bool plugged: Battery.charging || Battery.full
    property bool lastPlugged: false
    property bool lastLow: false
    property bool lastCritical: false
    property real batteryAt: 0

    function rememberBattery(): void {
        lastPlugged = plugged;
        lastLow = Battery.low;
        lastCritical = Battery.critical;
    }

    // UPower pasa por estados intermedios al enchufar: se mira al asentarse.
    onPluggedChanged: batterySettle.restart()
    Connections {
        target: Battery
        function onLowChanged(): void { batterySettle.restart(); }
        function onCriticalChanged(): void { batterySettle.restart(); }
    }
    Timer {
        id: batterySettle
        interval: 700
        onTriggered: {
            if (!root.primed || !Battery.available) return;
            const notice = { kind: "battery", icon: Battery.icon, value: Battery.level };
            let title = "";
            if (Battery.critical && !root.lastCritical) title = "Batería muy baja";
            else if (Battery.low && !root.lastLow) title = "Batería baja";
            else if (root.plugged !== root.lastPlugged) title = root.plugged ? "Cargando" : "Con batería";
            root.rememberBattery();
            if (!title || !Config.barNoticeBattery) return;
            root.batteryAt = Date.now();
            root.push(Object.assign(notice, { title, mood: root.plugged ? "happy" : Battery.low ? "tired" : "", time: Battery.low ? 4500 : 2500 }));
        }
    }

    // ── Modos ─────────────────────────────────────────────────────────────
    function pushMode(notice: var): void {
        // Al enchufar, el perfil de energía cambia solo: alcanza con el aviso
        // de la batería.
        if (primed && Config.barNoticeModes && Date.now() - batteryAt > 3000) push(Object.assign({ kind: "mode" }, notice));
    }
    Connections {
        target: Caffeine
        function onEnabledChanged(): void {
            root.pushMode({ icon: "coffee", title: Caffeine.enabled ? "Cafeína activada" : "Cafeína apagada", on: Caffeine.enabled, mood: Caffeine.enabled ? "happy" : "tired" });
        }
    }
    Connections {
        target: GameMode
        function onActiveChanged(): void {
            root.pushMode({ icon: "sports_esports", title: GameMode.active ? "Modo gaming activado" : "Modo gaming apagado", on: GameMode.active, mood: "happy" });
        }
    }
    Connections {
        target: PowerProfile
        function onCurrentChanged(): void {
            if (PowerProfile.available) root.pushMode({ icon: PowerProfile.iconFor(PowerProfile.current), title: PowerProfile.label(PowerProfile.current), mood: PowerProfile.current === "saver" ? "tired" : "happy" });
        }
    }
}
