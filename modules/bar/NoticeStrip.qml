import QtQuick
import Quickshell.Widgets
import "../../theme"
import "../../components"
import "../../services"

// Aviso "Estirón": ocupa el lugar del reloj dentro de la barra. Se arma
// acostado, como toda la barra; con la barra en un costado (`vertical`, girada
// 90°) cada pieza se endereza y el nivel se llena de abajo hacia arriba.
Row {
    id: root

    property var notice
    property bool vertical: Theme.bar.vertical
    readonly property real upright: vertical ? -90 : 0
    readonly property bool track: notice.kind === "track"
    readonly property bool hasLevel: notice.value >= 0
    // Al costado no entra texto largo: alcanza con el ícono y el nivel.
    readonly property bool hasText: !vertical && notice.title !== ""

    spacing: 8
    leftPadding: 6
    rightPadding: 6

    // Texto enderezado: a lo largo de la barra ocupa su alto.
    component Label: Item {
        id: label
        property alias text: words.text
        property alias font: words.font
        property alias color: words.color
        property real minimum: 0
        property real maximum: 1000

        anchors.verticalCenter: parent?.verticalCenter
        implicitWidth: root.vertical ? words.implicitHeight : words.width
        implicitHeight: root.vertical ? words.width : words.implicitHeight

        StyledText {
            id: words
            anchors.centerIn: parent
            width: Math.max(label.minimum, Math.min(label.maximum, implicitWidth))
            horizontalAlignment: root.vertical ? Text.AlignHCenter : Text.AlignLeft
            elide: Text.ElideRight
            rotation: root.upright
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
        }
    }

    ClippingRectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.track && art.status === Image.Ready
        width: 22
        height: 22
        radius: 6
        rotation: root.upright
        color: Qt.alpha(Theme.text, 0.1)

        Image {
            id: art
            anchors.fill: parent
            source: root.track ? Media.artUrl : ""
            sourceSize: Qt.size(64, 64)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: root.notice.icon
        rotation: root.upright
        color: Theme.primary
        animateChange: false
    }

    Label {
        visible: root.hasText
        text: root.notice.title
        maximum: 220
    }
    Label {
        visible: root.hasText && root.notice.detail !== ""
        text: root.notice.detail
        color: Theme.textMuted
        font.weight: Font.Medium
        maximum: 140
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hasLevel && !root.hasText
        width: 88
        height: 6
        radius: 3
        color: Qt.alpha(Theme.text, 0.18)

        Rectangle {
            x: root.vertical ? parent.width - width : 0
            width: Math.max(parent.height, parent.width * Math.min(1, root.notice.value))
            height: parent.height
            radius: 3
            color: Theme.primary
            opacity: root.notice.value > 0 ? 1 : 0.35

            Behavior on width { Anim { duration: Theme.anim.fast; easing.bezierCurve: Theme.anim.emphasizedDecel } }
        }
    }

    Label {
        visible: root.hasLevel && root.notice.mood !== "mute"
        text: Math.round(root.notice.value * 100) + "%"
        minimum: 36
        font.pixelSize: root.vertical ? Theme.font.small : Theme.font.normal
    }

    // Prendido o apagado, donde no entra el texto.
    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.vertical && root.notice.on !== null
        text: root.notice.on ? "check" : "close"
        rotation: root.upright
        font.pixelSize: 16
        color: root.notice.on ? Theme.primary : Theme.textMuted
        animateChange: false
    }
}
