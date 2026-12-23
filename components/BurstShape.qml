pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "../theme"

// Silueta que cuenta un esfuerzo (`load`, 0..1): redonda en calma, flor
// cuando trabaja y estallido de puntas al límite. Quieta no se recalcula.
Item {
    id: root

    property real load: 0
    property color color: Theme.primary

    readonly property var outline: {
        const flower = Math.max(0, Math.min(1, (load - 0.12) / 0.45));
        const burst = Math.max(0, Math.min(1, (load - 0.68) / 0.27));
        const size = Math.min(width, height) / 2 - 3, steps = 240, points = [];
        for (let i = 0; i <= steps; i++) {
            const a = i / steps * 2 * Math.PI;
            const petal = 0.93 + 0.07 * Math.cos(8 * a);
            const spike = 0.78 + 0.22 * Math.abs((i / steps * 12) % 1 - 0.5) * 2;
            const soft = 0.94 + (petal - 0.94) * flower;
            const r = size * (soft + (spike - soft) * burst);
            points.push(Qt.point(width / 2 + r * Math.cos(a), height / 2 + r * Math.sin(a)));
        }
        return points;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.color
            strokeColor: root.color
            strokeWidth: 5
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: root.outline }
        }
    }
}
