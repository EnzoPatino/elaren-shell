pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"

// La letra sincronizada, sin posición ni arrastre. La usan el widget de música
// (NowPlayingWidget) y las vistas previas de Configuración. Estilos:
//   "column"     — toda la letra se desliza y el verso que suena se agranda
//   "karaoke"    — el verso se va rellenando de color, con el próximo abajo
//   "poster"     — un solo verso enorme, con las palabras entrando de a una
//   "typewriter" — se escribe letra por letra, con cursor
//
// Los versos traen solo el momento en que empiezan: el avance dentro de cada
// uno (karaoke y máquina) es aproximado.
Item {
    id: root

    property string style: "column"
    property var lines: []          // [{ time, text }]
    property int index: -1          // verso que suena (-1 antes del primero)
    property real elapsed: 0        // segundos desde que empezó el verso
    property real duration: 0       // segundos hasta el siguiente
    property color accent: Theme.primary
    property bool playing: true

    readonly property string text: textAt(index)
    readonly property string previousText: index > 0 ? textAt(index - 1) : ""
    readonly property string nextText: index + 1 < lines.length ? textAt(index + 1) : ""

    // Los silencios vienen como versos vacíos.
    function textAt(i: int): string {
        return lines[i]?.text?.trim() || "♪";
    }

    implicitWidth: 560
    implicitHeight: 190

    Loader {
        anchors.fill: parent
        sourceComponent: root.style === "karaoke" ? karaoke
            : root.style === "poster" ? poster
            : root.style === "typewriter" ? typewriter
            : column
    }

    Component { id: column; LyricsColumn { face: root } }
    Component { id: karaoke; LyricsKaraoke { face: root } }
    Component { id: poster; LyricsPoster { face: root } }
    Component { id: typewriter; LyricsTypewriter { face: root } }
}
