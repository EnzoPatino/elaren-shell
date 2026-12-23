pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../../theme"
import "../../components"
import "../../services"

// Clima "Horizonte": un paisaje con los colores del tema. El sol (o la luna)
// recorre el cielo según la hora y la salida y puesta del sol de la ciudad.
// La lluvia y la nieve son dos capas que se deslizan enteras: dos
// animaciones en total, no una por gota.
ClippingRectangle {
    id: root

    // El WeatherFace que lo carga (sin tipar: se referencian entre sí).
    required property var view

    readonly property string kind: view.kind
    readonly property bool night: !view.current.day
    readonly property bool open: kind === "clear" || kind === "partly"
    readonly property bool wet: kind === "rain" || kind === "storm"
    readonly property bool snow: kind === "snow"

    implicitWidth: 380
    implicitHeight: 290
    radius: 26
    color: Theme.surface

    // Recorrido del astro: 0 al salir, 1 al ponerse.
    readonly property real travel: {
        const c = view.current;
        const daylight = Math.max(1, c.sunset - c.sunrise);
        const t = view.nowSeconds;
        if (!night) return Math.max(0, Math.min(1, (t - c.sunrise) / daylight));
        const dark = Math.max(1, 24 * 3600 - daylight);
        return Math.max(0, Math.min(1, t < c.sunrise ? 1 - (c.sunrise - t) / dark : (t - c.sunset) / dark));
    }

    // ── Colores: mezclas de los tokens del tema ───────────────────────────
    function mix(a: color, b: color, t: real): color {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }
    readonly property var sky: {
        const s = Theme.surface, p = Theme.primary, q = Theme.secondary, m = Theme.textMuted;
        if (night) return open ? [mix(s, "black", 0.35), mix(s, p, 0.14), mix(s, p, 0.34)] : [mix(s, "black", 0.2), mix(s, m, 0.14), mix(s, m, 0.28)];
        if (open) return [mix(s, p, 0.5), mix(s, q, 0.78), mix(q, Theme.warning, 0.55)];
        if (snow) return [mix(s, m, 0.4), mix(s, m, 0.6), mix(s, m, 0.85)];
        return [mix(s, m, 0.2), mix(s, m, 0.36), mix(s, m, 0.52)];
    }
    readonly property var hills: {
        const s = Theme.surface, tint = open ? Theme.primary : Theme.textMuted;
        if (night) return [mix(s, tint, 0.2), mix(s, tint, 0.1), mix(s, "black", 0.2)];
        return snow ? [mix(s, tint, 0.75), mix(s, tint, 0.5), mix(s, tint, 0.24)]
            : open ? [mix(s, tint, 0.5), mix(s, tint, 0.3), mix(s, tint, 0.1)]
            : [mix(s, tint, 0.3), mix(s, tint, 0.17), mix(s, tint, 0.04)];
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: root.sky[0] }
            GradientStop { position: 0.55; color: root.sky[1] }
            GradientStop { position: 0.85; color: root.sky[2] }
        }
    }

    // ── Cielo ─────────────────────────────────────────────────────────────
    Repeater {
        model: root.open && root.night ? [[176, 38, 4], [214, 70, 3], [252, 26, 3], [300, 48, 4], [342, 30, 3], [350, 92, 4], [158, 92, 3]] : []

        Rectangle {
            required property var modelData
            x: modelData[0]
            y: modelData[1]
            width: modelData[2]
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.text, 0.8)
        }
    }

    // Camino del astro, a la derecha para no pisar la temperatura.
    Shape {
        anchors.fill: parent
        visible: root.open
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(Theme.text, root.night ? 0.18 : 0.4)
            strokeWidth: 1.5
            strokeStyle: ShapePath.DashLine
            dashPattern: [1, 5]
            capStyle: ShapePath.RoundCap
            startX: 150
            startY: 184
            PathQuad { x: 366; y: 184; controlX: 258; controlY: -64 }
        }
    }

    Item {
        id: star

        readonly property real t: root.travel
        visible: root.open
        width: 60
        height: 60
        x: 150 + 216 * t - width / 2
        y: 184 * (1 - t) * (1 - t) - 64 * 2 * t * (1 - t) + 184 * t * t - height / 2

        SunShape {
            anchors.centerIn: parent
            visible: !root.night
            width: 68
            height: 68
            fillColor: root.mix(Theme.warning, Theme.text, 0.5)
            strokeColor: "transparent"
        }
        CrescentShape {
            // La creciente llena media caja: se corre para quedar centrada.
            x: 14
            y: 6
            width: 48
            height: 48
            visible: root.night
            rotation: -24
            fillColor: root.mix(Theme.primary, Theme.text, 0.6)
        }
    }

    CloudShape {
        visible: root.kind !== "clear"
        x: root.open ? 262 : 196
        y: root.open ? 74 : 30
        width: root.open ? 84 : 128
        height: implicitHeight
        fillColor: Qt.alpha(Theme.text, root.night ? 0.28 : root.open ? 0.6 : 0.42)
        strokeColor: "transparent"
    }
    CloudShape {
        visible: !root.open
        x: 280
        y: 56
        width: 82
        height: implicitHeight
        fillColor: Qt.alpha(Theme.text, root.night ? 0.16 : 0.26)
        strokeColor: "transparent"
    }

    // ── Sierras ───────────────────────────────────────────────────────────
    component Hill: Shape {
        id: hill
        property color tint
        property string outline

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: hill.tint
            strokeColor: "transparent"
            PathSvg { path: hill.outline }
        }
    }

    Hill { tint: root.hills[0]; outline: "M 0 176 Q 70 120 150 168 T 290 150 T 380 168 V 290 H 0 Z" }
    Hill { tint: root.hills[1]; outline: "M 0 206 Q 90 162 190 200 T 380 186 V 290 H 0 Z" }

    // Niebla: bancos sobre las sierras
    Repeater {
        model: root.kind === "fog" ? [[-20, 132, 250], [150, 158, 260], [-30, 186, 300], [210, 206, 200]] : []

        Rectangle {
            required property var modelData
            x: modelData[0]
            y: modelData[1]
            width: modelData[2]
            height: 14
            radius: 7
            color: Qt.alpha(Theme.text, 0.2)
        }
    }

    // ── Lluvia y nieve ────────────────────────────────────────────────────
    // Cada capa mide dos veces el alto y repite el dibujo: al bajar un alto
    // entero vuelve al comienzo sin que se note.
    component Falling: Item {
        id: layer

        property int count: 24
        property int seed: 0
        property int period: 1000

        width: root.width
        height: root.height
        visible: root.wet || root.snow
        y: 0

        NumberAnimation on y {
            running: layer.visible && root.view.animated
            from: 0
            to: root.height
            duration: layer.period
            loops: Animation.Infinite
        }

        Repeater {
            model: layer.visible ? layer.count * 2 : 0

            Rectangle {
                required property int index
                readonly property int n: index % layer.count

                x: (n * 83 + layer.seed) % root.width
                y: (n * 131 + layer.seed * 3) % root.height - (index >= layer.count ? root.height : 0)
                width: root.snow ? 3 + n % 3 : 2
                height: root.snow ? width : 14
                radius: width / 2
                rotation: root.snow ? 0 : 10
                antialiasing: true
                color: Qt.alpha(Theme.text, root.snow ? 0.85 : 0.5)
            }
        }
    }

    Item {
        // Cae desde las nubes: no pasa por encima de la temperatura.
        anchors.fill: parent
        anchors.topMargin: 112
        clip: true

        Falling { period: root.snow ? 9000 : 900 }
        Falling { seed: 47; count: 17; period: root.snow ? 13000 : 1200; opacity: 0.6 }
    }

    MaterialIcon {
        visible: root.kind === "storm"
        x: 238
        y: 104
        text: "bolt"
        font.pixelSize: 44
        color: Theme.warning
        animateChange: false
    }

    Hill { tint: root.hills[2]; outline: "M 0 232 Q 120 200 220 226 T 380 218 V 290 H 0 Z" }

    // ── Datos ─────────────────────────────────────────────────────────────
    Column {
        x: 24
        y: 14

        StyledText {
            text: root.view.degrees(root.view.current.temp)
            font.pixelSize: 56
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            animate: true
        }
        StyledText {
            leftPadding: 2
            text: Weather.describe(root.view.current.code)
            font.pixelSize: Theme.font.large
            font.weight: Font.DemiBold
            animate: true
        }
    }

    Row {
        x: 24
        y: 250
        width: parent.width - 48

        Repeater {
            model: root.view.daily.slice(1, 4)

            Row {
                id: day
                required property var modelData
                width: (root.width - 48) / 3
                spacing: 5

                StyledText {
                    text: root.view.dayName(day.modelData.date)
                    font.pixelSize: Theme.font.small + 1
                    font.weight: Font.Bold
                }
                StyledText {
                    text: `${root.view.degrees(day.modelData.max)} / ${root.view.degrees(day.modelData.min)}`
                    font.pixelSize: Theme.font.small + 1
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
