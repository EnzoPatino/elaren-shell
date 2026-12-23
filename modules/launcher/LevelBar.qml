import QtQuick
import "../../theme"

// Nivel que va a quedar (volumen o brillo).
Rectangle {
    property var entry

    visible: (entry?.level ?? -1) >= 0
    height: 8
    radius: 4
    color: Qt.alpha(Theme.text, 0.16)

    Rectangle {
        width: Math.max(height, parent.width * Math.min(1, parent.entry?.level ?? 0))
        height: parent.height
        radius: 4
        color: Theme.primary
    }
}
