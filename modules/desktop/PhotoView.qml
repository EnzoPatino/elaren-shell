pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import "../../theme"
import "../../components"

// Lo que se ve del marco de fotos, sin posición ni arrastre. Lo usan el
// widget (PhotoWidget) y las vistas previas de Configuración. Estilos:
//   "rounded"  — cuadro con esquinas redondeadas
//   "circle"   — círculo
//   "sun"      — silueta de sol con el borde ondulado
//   "polaroid" — foto instantánea con borde blanco, un poco inclinada
//
// Al cambiar de foto, la nueva se carga detrás y aparece con un fundido.
Item {
    id: root

    property string style: "rounded"
    property string source: ""
    property real size: 240
    // Escala con la que se ve (la del widget): la foto se decodifica a esa
    // resolución, redondeada a pasos de 0.5 para no recargar con cada cambio.
    property real pixelScale: 1
    readonly property int decodeSize: Math.ceil(size * Math.max(1, Math.ceil(pixelScale * 2) / 2) * 2)

    readonly property bool polaroid: style === "polaroid"
    // Hay ruta pero ninguna de las dos fotos cargó (y no hay una cargando).
    readonly property bool failed: source !== "" && front.status !== Image.Ready
        && photoA.status !== Image.Loading && photoB.status !== Image.Loading
    readonly property bool empty: source === "" || failed

    implicitWidth: size
    implicitHeight: polaroid ? size * 1.18 : size

    // ── Fotos con fundido ─────────────────────────────────────────────────
    property Image front: photoA

    function present(): void {
        // Sin foto: se vacían las dos para que no quede la anterior.
        if (!source) {
            photoA.source = "";
            photoB.source = "";
            return;
        }
        if (front.requestedSource === source && front.status === Image.Ready) return;
        const back = front === photoA ? photoB : photoA;
        if (back.requestedSource === source && back.status === Image.Ready) {
            front = back;
            return;
        }
        // Se vacía antes: si había quedado en error con esta misma ruta, no
        // volvería a intentarlo.
        back.source = "";
        back.requestedSource = source;
        back.source = source;
    }
    onSourceChanged: present()
    Component.onCompleted: present()

    component Photo: Image {
        id: photo

        property string requestedSource: ""

        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(root.decodeSize, root.decodeSize)
        opacity: root.front === photo ? 1 : 0

        Behavior on opacity { Anim { duration: Theme.anim.extraSlow } }

        onStatusChanged: if (status === Image.Ready && requestedSource === root.source) root.front = photo
    }

    // Marco blanco de la instantánea
    Rectangle {
        anchors.fill: parent
        visible: root.polaroid
        rotation: -2.5
        antialiasing: true
        radius: 6
        color: "#f4f1ea"
    }

    // Zona de la foto
    Item {
        id: window

        readonly property real inset: root.polaroid ? root.size * 0.06 : 0

        x: inset
        y: inset
        width: root.size - inset * 2
        height: width
        rotation: root.polaroid ? -2.5 : 0
        transformOrigin: Item.Center

        // Las dos fotos juntas, como textura para el recorte.
        Item {
            id: art
            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Theme.surface, 0.6)
            }
            Photo { id: photoA }
            Photo { id: photoB }
        }

        // Forma del recorte (invisible: solo la usa el efecto).
        Item {
            id: mask
            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                anchors.fill: parent
                visible: root.style !== "sun"
                radius: root.style === "circle" ? width / 2 : root.polaroid ? 3 : Theme.radius.large
                color: "black"
            }
            SunShape {
                anchors.fill: parent
                visible: root.style === "sun"
                fillColor: "black"
                strokeColor: "transparent"
            }
        }

        MultiEffect {
            anchors.fill: parent
            source: art
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        // Contorno del sol encima de la foto
        SunShape {
            anchors.fill: parent
            visible: root.style === "sun"
            fillColor: "transparent"
            strokeColor: Qt.alpha(Theme.primary, 0.7)
        }

        // Sin foto elegida
        Column {
            anchors.centerIn: parent
            visible: root.empty
            spacing: 6

            MaterialIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.failed ? "broken_image" : "add_photo_alternate"
                font.pixelSize: root.size * 0.16
                color: Theme.primary
                animateChange: false
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                width: window.width * 0.7
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: root.failed ? "No pude abrir la foto" : "Elegí una foto o una carpeta en Configuración → Widgets"
                color: Theme.textMuted
                font.pixelSize: Math.max(10, root.size * 0.05)
            }
        }
    }
}
