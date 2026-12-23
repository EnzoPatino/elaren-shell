import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Engranaje: está en todos los estilos del lanzador, al lado del buscador.
Rectangle {
    id: root

    width: 36
    height: 36
    radius: 18
    color: Qt.alpha(Theme.text, 0.06)

    MaterialIcon {
        anchors.centerIn: parent
        text: "settings"
        color: touch.containsMouse ? Theme.primary : Theme.textMuted
        animateChange: false
        rotation: touch.containsMouse ? 90 : 0

        Behavior on rotation { Anim { duration: Theme.anim.slow; easing.bezierCurve: Theme.anim.expressive } }
    }

    StateLayer {
        id: touch
        onClicked: Settings.show("")
    }
}
