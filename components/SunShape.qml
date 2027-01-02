pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "../theme"

// Silueta de sol: círculo con el borde ondulado. Con `values` (espectro
// 0..1, ya suavizado) las crestas crecen con el audio y la forma gira con
// `time`; sin valores queda quieta y el contorno no se recalcula.
// La usan el reloj "Sol", el marco de fotos (como máscara) y el clima.
Item {
    id: root

    property var values: []
    property real time: 0
    property int rays: 12
    // Alto de la onda fija, como fracción del tamaño
    property real wave: 0.03
    property color fillColor: Qt.alpha(Theme.surface, 0.55)
    property color strokeColor: Qt.alpha(Theme.primary, 0.55)
    property real strokeWidth: Math.max(1.5, size / 90)

    readonly property real size: Math.min(width, height)
    readonly property bool moving: (values?.length ?? 0) > 0

    // Fase de giro: avanza solo con música y queda donde estaba al parar.
    property real spin: 0
    onTimeChanged: if (moving) spin = time * 0.35

    // Radio base + onda fija + empuje del audio en las crestas. El espectro
    // va espejado (graves arriba, agudos abajo) como en RadialSpectrum, así
    // no hay salto donde se juntan los extremos.
    // No es un binding: `values` y `time` cambian juntos en cada cuadro y se
    // calcularía dos veces. Qt.callLater junta los avisos en un solo cálculo.
    property var outline: [Qt.point(0, 0)]
    onValuesChanged: Qt.callLater(rebuild)
    onSpinChanged: Qt.callLater(rebuild)
    onWidthChanged: Qt.callLater(rebuild)
    onHeightChanged: Qt.callLater(rebuild)
    onRaysChanged: Qt.callLater(rebuild)
    onWaveChanged: Qt.callLater(rebuild)
    Component.onCompleted: rebuild()

    function rebuild(): void {
        const s = size, cx = width / 2, cy = height / 2;
        const base = s * 0.4, crestSize = s * root.wave, push = s * 0.065;
        const samples = Array.from(values ?? []);
        const n = samples.length;
        const steps = 240;
        const points = new Array(steps + 1);
        for (let i = 0; i <= steps; i++) {
            const a = i / steps * 2 * Math.PI;
            const crest = 0.5 + 0.5 * Math.cos(rays * a + spin);
            let v = 0;
            if (n > 1) {
                // Ángulo medido desde arriba; 0 arriba y 1 abajo, a los dos lados.
                const fold = 1 - Math.abs(1 - 2 * (((a + Math.PI / 2) / (2 * Math.PI)) % 1));
                const f = fold * (n - 1);
                const k = Math.floor(f);
                const t = f - k;
                v = Math.min(1, (samples[k] ?? 0) * (1 - t) + (samples[Math.min(n - 1, k + 1)] ?? 0) * t);
            }
            const r = base + crestSize * (2 * crest - 1) + push * v * crest;
            points[i] = Qt.point(cx + r * Math.cos(a), cy + r * Math.sin(a));
        }
        outline = points;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.fillColor
            strokeColor: root.strokeColor
            strokeWidth: root.strokeWidth
            joinStyle: ShapePath.RoundJoin

            PathPolyline { path: root.outline }
        }
    }
}
