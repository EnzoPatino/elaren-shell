pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Máquina: el verso se escribe letra por letra, con cursor, y el anterior
// queda arriba más tenue.
Item {
    id: root

    // La LyricsFace que lo carga (como Item: con su tipo habría un ciclo).
    required property Item face

    readonly property int fontSize: 24
    readonly property string text: face.text
    readonly property var rows: wrap(text)

    // Segundos por letra. En los versos cortos se apura para llegar.
    readonly property real pace: Math.max(0.005, Math.min(0.055, face.duration * 0.6 / Math.max(1, text.length)))
    readonly property int typed: Math.min(text.length, Math.ceil(face.elapsed / pace))
    readonly property bool done: typed >= text.length

    FontMetrics {
        id: metrics
        font.family: Theme.font.mono
        font.pixelSize: root.fontSize
    }

    // Los renglones se cortan de antemano: si los cortara el texto a medida que
    // se escribe, las palabras saltarían de renglón por la mitad.
    function wrap(text: string): var {
        const columns = Math.max(8, Math.floor((width - fontSize) / Math.max(1, metrics.advanceWidth("0"))));
        const rows = [];
        let start = 0;
        while (text.length - start > columns) {
            const space = text.lastIndexOf(" ", start + columns);
            const end = space > start ? space : start + columns;
            rows.push({ text: text.slice(start, end), start });
            start = space > start ? end + 1 : end;
        }
        rows.push({ text: text.slice(start), start });
        return rows;
    }

    // Mientras escribe, el cursor queda fijo; al terminar, titila.
    Timer {
        id: blink
        property bool on: true
        interval: 530
        repeat: true
        running: root.done && root.face.playing
        onTriggered: on = !on
        onRunningChanged: on = true
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        spacing: 4

        StyledText {
            width: parent.width
            text: root.face.previousText
            elide: Text.ElideRight
            font.family: Theme.font.mono
            font.pixelSize: 15
            opacity: 0.45
        }

        Item { width: 1; height: 4 }

        Repeater {
            model: root.rows

            Item {
                id: row

                required property var modelData
                required property int index
                readonly property int count: Math.max(0, Math.min(modelData.text.length, root.typed - modelData.start))
                readonly property string shown: modelData.text.slice(0, count)
                // El cursor está en el último renglón que ya empezó.
                readonly property bool active: root.typed >= modelData.start
                    && (index === root.rows.length - 1 || root.typed < root.rows[index + 1].start)

                width: parent.width
                height: Math.ceil(metrics.height)

                StyledText {
                    text: row.shown
                    font.family: Theme.font.mono
                    font.pixelSize: root.fontSize
                }
                Rectangle {
                    x: Math.round(metrics.advanceWidth(row.shown)) + 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(root.fontSize * 0.5)
                    height: root.fontSize
                    radius: 2
                    color: root.face.accent
                    visible: row.active && blink.on
                }
            }
        }
    }
}
