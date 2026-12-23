import QtQuick
import QtQuick.Shapes
import "../theme"

// Luna creciente: la mitad izquierda de un círculo con el borde interno
// curvo. Llena la mitad izquierda del cuadrado que ocupa.
Item {
    id: root

    property color fillColor: Qt.alpha(Theme.primary, 0.28)

    readonly property string outline: {
        const r = Math.min(width, height) / 2;
        return `M ${r} 0 A ${r} ${r} 0 0 0 ${r} ${2 * r} A ${r * 1.23} ${r * 1.23} 0 0 1 ${r} 0 Z`;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.fillColor
            strokeColor: "transparent"

            PathSvg { path: root.outline }
        }
    }
}
