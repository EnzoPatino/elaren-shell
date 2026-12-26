import QtQuick
import "../theme"

// Anillo: el espectro en círculo, con un aro fino adentro que respira con el
// volumen. Es uno de los estilos de SpectrumView; ocupa el cuadrado más grande
// que entra en su lugar.
Item {
    id: root

    property var values: []
    property color color: Theme.primary
    property var colorAt: () => root.color
    // 0 suave … 1 fuerte (ver SpectrumView); el color ya llega con ella aplicada.
    property real intensity: 0

    readonly property real radius: Math.min(width, height) / 2
    // Promedio del espectro: hace latir el anillo entero.
    readonly property real level: {
        const v = Array.from(values ?? []);
        return v.length > 0 ? Math.min(1, v.reduce((a, b) => a + b, 0) / v.length * 1.6) : 0;
    }

    Rectangle {
        anchors.centerIn: parent
        width: spectrum.innerRadius * 1.8
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1.5
        border.color: Qt.alpha(root.colorAt(0.5), Math.min(1, 0.2 + root.level * 0.4 + root.intensity * 0.4))
    }

    RadialSpectrum {
        id: spectrum

        anchors.centerIn: parent
        width: root.radius * 2
        height: width
        count: 72
        values: root.values
        // El grosor no late: solo el radio.
        thickness: Math.max(2, root.radius * 0.018)
        innerRadius: root.radius * (0.5 + root.level * 0.06)
        reach: Math.max(0, root.radius - innerRadius - thickness)
        colorAt: root.colorAt
        restOpacity: 0.35 + 0.5 * root.intensity
    }
}
