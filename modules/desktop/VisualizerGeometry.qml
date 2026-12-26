import QtQuick
import "../../config"
import "../../services"

// Tamaño, lugar y giro del visualizador en una pantalla, a partir de lo
// guardado en Config. Lo comparten la ventana de siempre (AudioVisualizer) y
// el modo edición del escritorio (VisualizerEditor).
QtObject {
    id: root

    required property real screenW
    required property real screenH

    // Mientras se tira de la esquina valen estos; se guardan al soltar.
    property real liveLength: -1
    property int liveReach: -1

    readonly property string direction: ["up", "down", "left", "right"].includes(Config.visualizerDirection)
        ? Config.visualizerDirection : "up"
    readonly property bool horizontal: direction === "up" || direction === "down"
    // El anillo no tiene largo: es un cuadrado.
    readonly property bool round: Visualizer.round

    // Largo, en fracción de la pantalla, y hasta dónde llegan las barras.
    readonly property real length: Math.max(0.1, Math.min(1, liveLength > 0 ? liveLength : Config.visualizerLength))
    readonly property int reach: liveReach > 0 ? liveReach : Config.visualizerHeight
    // Un poco de aire por encima de las barras más altas.
    readonly property int headroom: 24

    readonly property int side: Math.min(Math.round(reach * Visualizer.ringRatio), screenW, screenH)
    readonly property int width: round ? side : horizontal ? Math.round(length * screenW) : reach + headroom
    readonly property int height: round ? side : horizontal ? reach + headroom : Math.round(length * screenH)
    readonly property int x: Math.round(Math.max(0, Math.min(1, Config.visualizerX)) * Math.max(0, screenW - width))
    readonly property int y: Math.round(Math.max(0, Math.min(1, Config.visualizerY)) * Math.max(0, screenH - height))

    // Ángulo acumulado (gira siempre por el camino corto, sin dar la vuelta)
    readonly property real baseAngle: ({ up: 0, right: 90, down: 180, left: 270 })[direction]
    property real angle: baseAngle
    onBaseAngleChanged: {
        let a = baseAngle;
        while (a - angle > 180) a -= 360;
        while (a - angle < -180) a += 360;
        angle = a;
    }

    function clampLength(value: real): real {
        return Math.round(Math.max(0.15, Math.min(1, value)) * 1000) / 1000;
    }
    function clampReach(value: real): int {
        return Math.round(Math.max(80, Math.min(480, value)));
    }

    // Cambia el largo (en fracción de la pantalla); en el anillo, el tamaño.
    function resize(step: real): void {
        if (round) Config.visualizerHeight = clampReach(reach + Math.round(step * 50) * 10);
        else Config.visualizerLength = clampLength(length + step);
    }

    // Gira el visualizador 90° (1 = horario, -1 = antihorario).
    function rotate(step: int): void {
        const order = ["up", "right", "down", "left"];
        Config.visualizerDirection = order[(order.indexOf(direction) + step + 4) % 4];
    }

    // Guarda la posición a partir de la esquina superior izquierda.
    function place(px: real, py: real): void {
        const freeW = screenW - width;
        const freeH = screenH - height;
        Config.visualizerX = freeW > 0 ? Math.max(0, Math.min(1, px / freeW)) : 0.5;
        Config.visualizerY = freeH > 0 ? Math.max(0, Math.min(1, py / freeH)) : 0.5;
    }
}
