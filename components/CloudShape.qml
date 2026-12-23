import QtQuick
import QtQuick.Shapes
import "../theme"

// Silueta de nube, hermana de SunShape. La altura sale del ancho.
Item {
    id: root

    property color fillColor: Qt.alpha(Theme.surface, 0.55)
    property color strokeColor: Qt.alpha(Theme.primary, 0.55)
    property real strokeWidth: Math.max(1.5, width / 90)

    implicitWidth: 236
    implicitHeight: width * 0.64

    // Dibujada sobre 236 de ancho y llevada al tamaño pedido.
    readonly property string outline: {
        const k = width / 236;
        const p = (...n) => n.map(v => (v * k).toFixed(2)).join(" ");
        const arc = (r, x, y) => `a ${p(r, r)} 0 0 1 ${p(x, y)}`;
        return `M ${p(47, 150)} ${arc(43.1, -4, -86)} ${arc(66, 124, -20)} ${arc(54, 14, 106)} Z`;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.fillColor
            strokeColor: root.strokeColor
            strokeWidth: root.strokeWidth
            joinStyle: ShapePath.RoundJoin

            PathSvg { path: root.outline }
        }
    }
}
