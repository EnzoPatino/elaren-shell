pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../services"

// Dibuja el monitor del sistema con el estilo pedido. Lo usan el widget y las
// vistas previas del selector de estilos.
//   rings: Anillos · shapes: Siluetas · character: Personaje
//   pulse: Pulso · cores: Núcleos
Item {
    id: root

    property string style: "rings"

    readonly property real temp: SystemStats.cpuTemp
    readonly property real tempLevel: Math.max(0, Math.min(1, temp / 100))
    readonly property string tempText: temp > 0 ? Math.round(temp) + "°" : "—"

    function levelColor(value: real, calm = Theme.primary): color {
        return value >= 0.9 ? Theme.error : value >= 0.75 ? Theme.warning : calm;
    }
    function percent(value: real): string {
        return Math.round(value * 100) + "%";
    }

    implicitWidth: loader.implicitWidth
    implicitHeight: loader.implicitHeight
    width: implicitWidth
    height: implicitHeight

    // Los núcleos y el programa que más consume se miden solo si alguien los ve.
    Component.onCompleted: SystemStats.detailViewers++
    Component.onDestruction: SystemStats.detailViewers--

    Loader {
        id: loader
        sourceComponent: ({ shapes: shapes, character: character, pulse: pulse, cores: cores })[root.style] ?? rings
    }

    Component { id: rings; MonitorRings { view: root } }
    Component { id: shapes; MonitorShapes { view: root } }
    Component { id: character; MonitorCharacter { view: root } }
    Component { id: pulse; MonitorPulse { view: root } }
    Component { id: cores; MonitorCores { view: root } }
}
