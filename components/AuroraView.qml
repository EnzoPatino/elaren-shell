import QtQuick

// Aurora: tres cortinas de luz difusa que ondulan y se estiran con el espectro.
// Es uno de los estilos de SpectrumView, que le pasa los valores ya suavizados.
//
// Se pinta en un lienzo chico que se agranda con filtrado: la luz es difusa,
// así que no se nota, y cada cuadro cuesta poco aunque ocupe todo el ancho de
// la pantalla.
Item {
    id: root

    property var values: []
    // Color para una fracción (0..1) del ancho; `rainbow` avisa si varía.
    property color color: "white"
    property bool rainbow: false
    // 0 suave … 1 fuerte (ver SpectrumView); el color ya llega con ella aplicada.
    property real intensity: 0
    property var colorAt: () => root.color
    property real maxHeight: height
    property real time: 0

    onValuesChanged: canvas.requestPaint()
    onTimeChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
    onRainbowChanged: canvas.requestPaint()
    onIntensityChanged: canvas.requestPaint()

    Canvas {
        id: canvas

        // Una franja por píxel del lienzo.
        width: 120
        height: 72
        y: root.height - root.maxHeight
        transform: Scale {
            xScale: root.width / canvas.width
            yScale: root.maxHeight / canvas.height
        }

        readonly property int curtains: 3
        // Atenuación de cada franja: la cortina nace y muere suave en los extremos.
        readonly property var edges: Array.from({ length: width }, (_, x) =>
            Math.pow(Math.max(0, Math.sin(Math.PI * x / (width - 1))), 0.6))

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.reset();

            const values = Array.from(root.values ?? []);
            const last = values.length - 1;
            if (last < 1) return;

            // Las cortinas se pintan en blanco, con un degradado de alto 1 que
            // se estira a cada franja, y se tiñen todas juntas al final.
            const ramp = ctx.createLinearGradient(0, 0, 0, 1);
            ramp.addColorStop(0, "#00ffffff");
            ramp.addColorStop(0.75, "#ffffffff");
            ramp.addColorStop(1, "#00ffffff");
            ctx.fillStyle = ramp;
            ctx.globalCompositeOperation = "lighter";

            const fade = edges;
            const t = root.time;
            const strength = 1 + 1.2 * root.intensity;
            for (let layer = 0; layer < curtains; layer++) {
                for (let x = 0; x < w; x++) {
                    const edge = fade[x];
                    if (edge < 0.01) continue;
                    const f = x / (w - 1);
                    const sway = Math.sin(f * 7 + t * (0.5 + layer * 0.2) + layer * 2);

                    // El vaivén también corre la lectura del espectro, así los
                    // picos se mecen con la cortina.
                    const at = Math.max(0, Math.min(1, f + sway * 0.04)) * last;
                    const i = Math.min(last - 1, Math.floor(at));
                    const k = at - i;
                    const blend = k * k * (3 - 2 * k);
                    const v = Math.min(1, values[i] * (1 - blend) + values[i + 1] * blend) * edge;

                    const foot = h * (0.93 - layer * 0.08 + sway * 0.06);
                    const length = h * (0.2 + v * 0.68) * (1 - layer * 0.14);
                    const pleat = 0.72 + 0.28 * Math.sin(f * 38 + t * 1.4 + layer * 3);

                    ctx.setTransform(1, 0, 0, length, x, foot - length);
                    ctx.globalAlpha = Math.min(1, (0.1 + v * 0.5) * strength) * edge * pleat;
                    ctx.fillRect(0, 0, 1, 1);
                }
            }

            ctx.setTransform(1, 0, 0, 1, 0, 0);
            ctx.globalAlpha = 1;
            ctx.globalCompositeOperation = "source-in";
            if (root.rainbow) {
                const tint = ctx.createLinearGradient(0, 0, w, 0);
                for (let s = 0; s <= 6; s++) tint.addColorStop(s / 6, root.colorAt(s / 6));
                ctx.fillStyle = tint;
            } else {
                ctx.fillStyle = root.color;
            }
            ctx.fillRect(0, 0, w, h);
        }
    }
}
