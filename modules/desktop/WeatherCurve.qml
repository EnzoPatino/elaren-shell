pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "../../theme"
import "../../components"
import "../../services"

// Clima "Curva": la temperatura hora por hora (tres que pasaron y las que
// vienen), con la chance de lluvia en barras.
Item {
    id: root

    // El WeatherFace que lo carga (sin tipar: se referencian entre sí).
    required property var view

    readonly property var hours: view.hourly
    readonly property int count: hours.length
    // Última hora ya empezada.
    readonly property int nowIndex: Math.max(0, hours.filter(h => h.time <= view.nowSeconds).length - 1)
    readonly property real low: Math.min(...hours.map(h => h.temp))
    readonly property real high: Math.max(...hours.map(h => h.temp))
    readonly property int peak: hours.findIndex(h => h.temp === high)
    readonly property bool rainy: hours.some(h => h.rain >= 10)

    readonly property real chartTop: 108
    readonly property real chartFloor: 222
    readonly property real inset: 14
    readonly property real step: count > 1 ? (width - inset * 2) / (count - 1) : 0

    implicitWidth: 380
    implicitHeight: count > 1 ? (rainy ? 268 : 248) : 76

    function px(i: int): real { return inset + i * step; }
    // Con menos de 4° de diferencia no se estira: si no, una noche pareja
    // parecería una montaña rusa.
    function py(i: int): real {
        const span = Math.max(4, high - low);
        return chartTop + (1 - (hours[i].temp - low) / span) * 72;
    }

    readonly property string line: {
        if (count < 2) return "";
        let d = `M ${px(0)} ${py(0)}`;
        for (let i = 0; i < count - 1; i++) {
            const before = Math.max(0, i - 1), after = Math.min(count - 1, i + 2);
            const y1 = py(i) + (py(i + 1) - py(before)) / 6;
            const y2 = py(i + 1) - (py(after) - py(i)) / 6;
            d += ` C ${px(i) + step / 3} ${y1} ${px(i + 1) - step / 3} ${y2} ${px(i + 1)} ${py(i + 1)}`;
        }
        return d;
    }

    // ── Ahora ─────────────────────────────────────────────────────────────
    StyledText {
        y: -8
        text: root.view.degrees(root.view.current.temp)
        font.pixelSize: 60
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
        animate: true
    }

    Column {
        anchors.right: parent.right
        y: 10
        spacing: 2

        StyledText {
            anchors.right: parent.right
            text: Weather.describe(root.view.current.code)
            color: Theme.primary
            font.pixelSize: 17
            font.weight: Font.DemiBold
            animate: true
        }
        StyledText {
            anchors.right: parent.right
            text: `sensación ${root.view.degrees(root.view.current.feels)}`
        }
    }

    // ── Curva ─────────────────────────────────────────────────────────────
    Item {
        anchors.fill: parent
        visible: root.count > 1

        Repeater {
            model: root.hours

            Rectangle {
                required property var modelData
                required property int index
                visible: modelData.rain > 0
                width: 10
                height: Math.max(3, modelData.rain * 0.34)
                x: root.px(index) - width / 2
                y: root.chartFloor - height
                radius: 4
                color: Qt.alpha(Theme.secondary, 0.75)
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0; y1: root.chartTop
                    x2: 0; y2: root.chartFloor
                    GradientStop { position: 0; color: Qt.alpha(Theme.primary, 0.42) }
                    GradientStop { position: 1; color: Qt.alpha(Theme.primary, 0) }
                }
                PathSvg { path: root.line ? `${root.line} V ${root.chartFloor} H ${root.inset} Z` : "" }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Theme.primary
                strokeWidth: 4
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root.line }
            }
        }

        StyledText {
            visible: root.count > 1 && root.peak !== root.nowIndex
            text: root.count > 1 ? root.view.degrees(root.high) : ""
            x: Math.max(0, Math.min(root.width - width, root.px(root.peak) - width / 2))
            y: root.chartTop - height - 7
            font.weight: Font.Bold
        }

        // Hora actual
        Rectangle {
            x: root.px(root.nowIndex) - width / 2
            y: marker.y + marker.height
            width: 1.5
            height: Math.max(0, root.chartFloor - y)
            color: Qt.alpha(Theme.text, 0.4)
        }
        Rectangle {
            id: marker
            x: root.px(root.nowIndex) - width / 2
            y: root.count > 1 ? root.py(root.nowIndex) - height / 2 : 0
            width: 18
            height: 18
            radius: 9
            color: Theme.text
            border.width: 3
            border.color: Theme.surface
        }

        Repeater {
            model: root.hours

            StyledText {
                required property var modelData
                required property int index
                readonly property bool isNow: index === root.nowIndex
                visible: (index - root.nowIndex) % 3 === 0
                text: isNow ? "ahora" : modelData.hour
                x: Math.max(0, Math.min(root.width - width, root.px(index) - width / 2))
                y: root.chartFloor + 7
                font.pixelSize: Theme.font.small + 1
                font.weight: isNow ? Font.Bold : Font.Normal
                font.features: { "tnum": 1 }
            }
        }

        StyledText {
            anchors.right: parent.right
            y: root.chartFloor + 27
            visible: root.rainy
            text: `barras: chance de ${root.view.kind === "snow" ? "nieve" : "lluvia"}`
            color: Theme.secondary
            font.pixelSize: Theme.font.small + 1
        }
    }
}
