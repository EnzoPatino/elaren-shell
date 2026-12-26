pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "../theme"

// Cordillera: cinco siluetas superpuestas. La de adelante sigue el espectro y
// cada una de las de atrás lo repite un poco más tarde, así los golpes de la
// música se alejan de monte en monte. Es uno de los estilos de SpectrumView.
Item {
    id: root

    property var values: []
    property color color: Theme.primary
    // Color para una fracción (0..1); lo define SpectrumView.
    property var colorAt: () => root.color
    // 0 suave … 1 fuerte (ver SpectrumView); el color ya llega con ella aplicada.
    property real intensity: 0
    property real maxHeight: height
    property real time: 0

    readonly property int ridges: 5
    readonly property int samples: 64
    // Segundos de retraso entre una silueta y la de atrás.
    readonly property real delay: 0.15

    // Últimos cuadros del espectro, del más nuevo al más viejo. Se modifica en
    // el lugar (sin copiarlo en cada cuadro) y `tick` avisa que cambió.
    property var history: []
    property int tick: 0

    onValuesChanged: {
        // El reloj puede volver atrás al pasar de la demostración a la música.
        if (history.length > 0 && time < history[0].time) history = [];
        history.unshift({ time, values: Array.from(values ?? []) });
        while (history.length > 1 && history[history.length - 1].time < time - ridges * delay) history.pop();
        tick++;
    }

    function past(age: real): var {
        return (history.find(h => h.time <= time - age) ?? history[history.length - 1])?.values ?? [];
    }

    // Color `front` (con su opacidad, que sube con la intensidad) apoyado sobre un velo del color de fondo,
    // para que cada silueta tape a la de atrás.
    function over(front: color, base: real): color {
        const alpha = base + (1 - base) * 0.5 * intensity;
        const veil = 0.5 * (1 - alpha);
        const total = alpha + veil;
        const mix = (a, b) => (a * alpha + b * veil) / total;
        return Qt.rgba(mix(front.r, Theme.surface.r), mix(front.g, Theme.surface.g), mix(front.b, Theme.surface.b), total);
    }

    Repeater {
        model: root.ridges

        // Sin `asynchronous`, por lo mismo que en SpectrumView.
        Shape {
            id: ridge

            required property int index
            // 0 = la de adelante. El Repeater dibuja primero la del fondo.
            readonly property int depth: root.ridges - 1 - index
            // Con intensidad casi no hay transparencia que las separe: las de
            // atrás se oscurecen.
            readonly property color tint: Qt.darker(root.colorAt(depth / (root.ridges - 1)), 1 + depth * 0.22 * root.intensity)
            readonly property real near: 1 - depth / root.ridges

            anchors.fill: parent

            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0
                    y1: ridge.height - root.maxHeight * (0.45 + ridge.depth * 0.11)
                    x2: 0
                    y2: ridge.height
                    GradientStop { position: 0; color: root.over(ridge.tint, 0.3 + ridge.near * 0.6) }
                    GradientStop { position: 1; color: root.over(ridge.tint, 0.06 + ridge.near * 0.14) }
                }

                PathPolyline {
                    path: {
                        root.tick;
                        const w = ridge.width;
                        const h = ridge.height;
                        const values = root.past(ridge.depth * root.delay);
                        const last = values.length - 1;
                        const points = [Qt.point(0, h)];
                        for (let k = 0; k <= root.samples && last > 0; k++) {
                            const x = k / root.samples;
                            // Cada silueta lee el espectro corrida (y rebota en
                            // el final), para que no se repita la misma forma.
                            const at = (1 - Math.abs(1 - x - ridge.depth * 0.13)) * last;
                            const i = Math.min(last - 1, Math.floor(at));
                            const t = at - i;
                            const blend = t * t * (3 - 2 * t);
                            const v = Math.min(1, values[i] * (1 - blend) + values[i + 1] * blend);
                            // Los extremos bajan hasta el piso.
                            const edge = Math.pow(Math.max(0, Math.sin(Math.PI * x)), 0.7);
                            points.push(Qt.point(x * w, h - root.maxHeight * edge * (0.03 + ridge.depth * 0.11 + v * 0.52)));
                        }
                        points.push(Qt.point(w, h));
                        return points;
                    }
                }
            }
        }
    }
}
