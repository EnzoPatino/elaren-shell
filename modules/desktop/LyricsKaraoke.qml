pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Karaoke: el verso se rellena de color mientras se canta, con el próximo
// abajo. Los versos largos van en dos renglones, que se llenan uno después del
// otro.
Item {
    id: root

    // La LyricsFace que lo carga (como Item: con su tipo habría un ciclo).
    required property Item face

    readonly property int fontSize: 34
    readonly property var rows: split(face.text)

    // Cuánto dura cantarlo: por su largo, sin pasarse del verso siguiente. Así
    // no se arrastra cuando después viene un silencio.
    readonly property real singing: Math.max(0.3, Math.min(face.duration * 0.92, 0.8 + face.text.length * 0.12))
    readonly property real sung: Math.min(1, face.elapsed / singing) * face.text.length

    // Corta en el espacio más cercano a la mitad.
    function split(text: string): var {
        if (text.length <= 32) return [{ text, start: 0 }];
        const middle = text.length / 2;
        let cut = -1;
        for (let i = text.indexOf(" "); i >= 0; i = text.indexOf(" ", i + 1))
            if (cut < 0 || Math.abs(i - middle) < Math.abs(cut - middle)) cut = i;
        if (cut < 0) return [{ text, start: 0 }];
        return [{ text: text.slice(0, cut), start: 0 }, { text: text.slice(cut + 1), start: cut + 1 }];
    }

    FontMetrics {
        id: metrics
        font.family: Theme.font.family
        font.pixelSize: root.fontSize
        font.weight: Font.Bold
    }

    // Los dos renglones con el mismo tamaño: el que hace entrar al más largo.
    readonly property int fitted: {
        const widest = Math.max(1, ...rows.map(r => metrics.advanceWidth(r.text)));
        return Math.max(14, Math.min(fontSize, Math.floor(fontSize * (width - 4) / widest)));
    }

    Connections {
        target: root.face
        function onIndexChanged() { enter.restart(); }
    }
    ParallelAnimation {
        id: enter
        Anim { target: verse; property: "opacity"; from: 0; to: 1; duration: Theme.anim.normal }
        Anim { target: rise; property: "y"; from: 14; to: 0; duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive }
    }

    Column {
        id: verse

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        spacing: 2
        transform: Translate { id: rise }

        Repeater {
            model: root.rows

            Item {
                id: row

                required property var modelData
                readonly property real fill: Math.max(0, Math.min(1, (root.sung - modelData.start) / modelData.text.length))

                width: verse.width
                height: base.implicitHeight

                RowText {
                    id: base
                    text: row.modelData.text
                    opacity: 0.4
                }
                // El mismo texto, en color, recortado hasta donde se cantó.
                Item {
                    id: window
                    x: Math.floor((row.width - base.contentWidth) / 2)
                    width: Math.ceil(base.contentWidth) * row.fill
                    height: parent.height
                    clip: true

                    RowText {
                        x: -window.x
                        text: row.modelData.text
                        color: root.face.accent
                    }
                }
            }
        }

        Item { width: 1; height: 10 }

        StyledText {
            width: parent.width
            text: root.face.nextText
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            font.pixelSize: 17
            opacity: 0.55
        }
    }

    component RowText: StyledText {
        width: verse.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        font.pixelSize: root.fitted
        font.weight: Font.Bold
    }
}
