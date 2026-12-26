import QtQuick
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// El espectro con su resplandor, girado según la dirección elegida. Se centra
// en su padre, que tiene que medir lo que dice `geometry`.
//
// El suavizado y las "tapitas" se calculan en el servicio: un FrameAnimation
// dentro de una ventana de fondo depende de que el compositor le pida cuadros,
// y en la capa "Bottom" casi no lo hace.
Item {
    id: root

    required property VisualizerGeometry geometry
    // 0..1: aparece con la música y se desvanece al pausar.
    property real amount: 1
    // Animar el giro (solo mientras se acomoda).
    property bool animated: false

    readonly property color accent: Config.visualizerColor === "cover" ? Media.accent : Theme.primary

    // Contenido "hacia arriba" del largo del espectro. Gira sobre su centro,
    // así cabe justo en el lugar.
    anchors.centerIn: parent
    width: geometry.horizontal ? parent.width : parent.height
    height: geometry.horizontal ? parent.height : parent.width
    rotation: geometry.angle
    opacity: amount * Config.visualizerOpacity

    Behavior on rotation { enabled: root.animated; Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }

    // Resplandor de color al pie, que sube con el volumen
    Rectangle {
        visible: !root.geometry.round
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 1.05
        height: root.geometry.reach * (0.35 + Visualizer.level * 0.5)
        opacity: 0.35
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: Qt.alpha(spectrum.tint, 0.45) }
        }
    }

    SpectrumView {
        id: spectrum

        anchors.fill: parent
        anchors.bottomMargin: 4
        values: Visualizer.display.map(v => v * root.amount)
        caps: Visualizer.caps.map(v => v * root.amount)
        style: Visualizer.style
        colorMode: Config.visualizerColor
        color: root.accent
        intensity: Config.visualizerIntensity
        maxHeight: root.geometry.reach
        barWidth: Config.visualizerBarWidth
        showCaps: Config.visualizerCaps
        time: Visualizer.clock
    }
}
