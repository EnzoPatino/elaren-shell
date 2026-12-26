pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Toda la letra en una columna que se desliza para dejar la línea que suena a
// la altura de `focusY`. Las demás se achican y se desvanecen según lo lejos
// que estén, así el salto entre líneas es un desplazamiento suave y no un
// cambio de texto seco.
Item {
    id: root

    // La LyricsFace que lo carga (como Item: con su tipo habría un ciclo).
    required property Item face

    readonly property int focusY: 78
    readonly property Item focused: {
        repeater.count;
        return repeater.itemAt(Math.max(0, face.index));
    }

    clip: true

    Column {
        id: lines

        width: parent.width
        spacing: 6
        y: root.focused ? root.focusY - root.focused.y - root.focused.height / 2 : 0

        Behavior on y { Anim { duration: Theme.anim.extraSlow; easing.bezierCurve: Theme.anim.expressive } }

        Repeater {
            id: repeater
            model: root.face.lines

            // El alto sigue a la escala: al crecer la línea que suena,
            // empuja a las demás de a poco en vez de dejar huecos.
            Item {
                id: line

                required property var modelData
                required property int index
                readonly property bool current: index === root.face.index
                readonly property int distance: Math.abs(index - Math.max(0, root.face.index))

                width: lines.width
                height: label.implicitHeight * label.scale
                opacity: current ? 1
                    : distance === 1 ? (index < root.face.index ? 0.35 : 0.6)
                    : distance === 2 ? 0.18
                    : 0

                Behavior on opacity { Anim { duration: Theme.anim.slow } }

                StyledText {
                    id: label

                    width: parent.width / scale
                    transformOrigin: Item.TopLeft
                    text: line.modelData.text || "♪"
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.pixelSize: 26
                    font.weight: Font.Bold
                    color: line.current ? root.face.accent : Theme.text
                    scale: line.current ? 1 : 0.62

                    Behavior on scale { Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
                }
            }
        }
    }
}
