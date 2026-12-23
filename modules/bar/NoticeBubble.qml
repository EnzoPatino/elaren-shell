import QtQuick
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Aviso "Avatar": el personaje en grande con el nivel alrededor y, al lado,
// el dato. La cara cambia con lo que avisa (DrawnAvatar.mood).
Item {
    id: root

    property var notice
    // Hacia dónde va el dato: "left" (barra a la izquierda) lo pone a la derecha…
    property string edge: Config.barPosition
    readonly property bool vertical: edge === "left" || edge === "right"
    readonly property bool hasLevel: notice.value >= 0
    readonly property alias character: avatar

    readonly property int gap: 8
    readonly property real discSize: 112

    implicitWidth: vertical ? discSize + gap + label.width : Math.max(discSize, label.width)
    implicitHeight: vertical ? discSize : discSize + gap + label.height

    Rectangle {
        id: disc
        x: root.edge === "left" ? 0 : root.edge === "right" ? root.width - width : (root.width - width) / 2
        y: root.edge === "bottom" ? root.height - height : 0
        width: root.discSize
        height: width
        radius: width / 2
        color: Qt.alpha(Theme.surface, 0.94)
        border.width: 1
        border.color: Theme.glassBorder

        Ring {
            anchors.fill: parent
            anchors.margins: 5
            visible: root.hasLevel
            value: Math.min(1, root.notice.value)
            thickness: 5
            color: root.notice.kind === "battery" && Battery.low ? Theme.error : Theme.primary
            trackColor: Qt.alpha(Theme.text, 0.14)
        }

        Avatar {
            id: avatar
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -4
            width: 118
            height: 118
            mood: root.notice.mood
            level: Math.max(0, root.notice.value)
            idle: root.notice.kind === "track"
        }
    }

    Rectangle {
        id: label
        x: root.edge === "left" ? disc.width + root.gap : root.edge === "right" ? 0 : (root.width - width) / 2
        y: root.vertical ? (root.height - height) / 2 : root.edge === "bottom" ? 0 : disc.height + root.gap
        width: texts.width + 28
        height: texts.height + 14
        radius: Math.min(height / 2, Theme.radius.large)
        color: Qt.alpha(Theme.surface, 0.94)
        border.width: 1
        border.color: Theme.glassBorder

        Column {
            id: texts
            anchors.centerIn: parent

            StyledText {
                readonly property string percent: root.hasLevel && root.notice.mood !== "mute" ? Math.round(root.notice.value * 100) + "%" : ""
                anchors.horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
                width: Math.min(220, implicitWidth)
                text: [root.notice.title || (percent ? "" : "Silenciado"), percent].filter(t => t).join(" · ")
                elide: Text.ElideRight
                font.pixelSize: Theme.font.large
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
            }
            StyledText {
                anchors.horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
                visible: text !== ""
                width: Math.min(220, implicitWidth)
                text: root.notice.detail
                elide: Text.ElideRight
                color: Theme.textMuted
            }
        }
    }
}
