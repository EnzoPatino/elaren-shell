pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Cartel: un solo verso, en mayúsculas y lo más grande que entre, con las
// palabras apareciendo de a una y la última en color.
Item {
    id: root

    // La LyricsFace que lo carga (como Item: con su tipo habría un ciclo).
    required property Item face

    readonly property string text: face.text.toLocaleUpperCase()
    readonly property var words: text.split(/\s+/)
    // Milisegundos entre palabra y palabra. En los versos cortos se apuran.
    readonly property real stagger: Theme.anim.scale > 0 ? Math.min(110, face.duration * 450 / words.length) : 0

    clip: true

    // No se ve: mide a qué tamaño entra el verso completo.
    StyledText {
        id: probe
        visible: false
        width: parent.width
        height: parent.height
        text: root.text
        wrapMode: Text.WordWrap
        fontSizeMode: Text.Fit
        minimumPixelSize: 18
        font.pixelSize: 84
        font.weight: Font.Black
    }
    // Un poco menos que lo medido: las palabras sueltas redondean distinto.
    readonly property int fitted: Math.floor(probe.fontInfo.pixelSize * 0.94)

    Flow {
        id: flow

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        spacing: 0

        Repeater {
            model: root.words

            Item {
                id: word

                required property string modelData
                required property int index

                width: label.implicitWidth + root.fitted * 0.24
                height: Math.round(root.fitted * 1.08)

                StyledText {
                    id: label

                    anchors.verticalCenter: parent.verticalCenter
                    text: word.modelData
                    font.pixelSize: root.fitted
                    font.weight: Font.Black
                    color: word.index === root.words.length - 1 ? root.face.accent : Theme.text
                    opacity: 0
                    transform: Translate { id: rise; y: root.fitted * 0.4 }
                }

                SequentialAnimation {
                    running: true
                    PauseAnimation { duration: word.index * root.stagger }
                    ParallelAnimation {
                        Anim { target: label; property: "opacity"; to: 1; duration: Theme.anim.fast }
                        Anim { target: label; property: "scale"; from: 0.8; to: 1; duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressiveFast }
                        Anim { target: rise; property: "y"; to: 0; duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive }
                    }
                }
            }
        }
    }
}
