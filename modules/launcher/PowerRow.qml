pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Bloquear, cerrar sesión, reiniciar y apagar. Las acciones destructivas
// piden un segundo clic de confirmación.
Row {
    id: powerRow

    property string armed: ""

    spacing: 6

    Timer {
        id: disarm
        interval: 3000
        onTriggered: powerRow.armed = ""
    }

    Repeater {
        model: [
            { id: "lock", icon: "lock", label: "Bloquear", confirm: false },
            { id: "logout", icon: "logout", label: "¿Salir?", confirm: true },
            { id: "reboot", icon: "restart_alt", label: "¿Reiniciar?", confirm: true },
            { id: "poweroff", icon: "power_settings_new", label: "¿Apagar?", confirm: true }
        ]

        Rectangle {
            id: powerButton

            required property var modelData
            readonly property bool isArmed: powerRow.armed === modelData.id

            height: 40
            width: isArmed ? powerRow.width - 3 * (40 + powerRow.spacing) : 40
            radius: 20
            color: isArmed ? Theme.error : Qt.alpha(Theme.surfaceHigh, 0.8)
            clip: true

            Behavior on width { Anim { easing.bezierCurve: Theme.anim.expressive } }
            Behavior on color { CAnim {} }

            Row {
                anchors.centerIn: parent
                spacing: 6

                MaterialIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: powerButton.modelData.icon
                    color: powerButton.isArmed ? Theme.surface : Theme.textMuted
                    animateChange: false
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: powerButton.isArmed
                    text: powerButton.modelData.label
                    color: Theme.surface
                    font.weight: Font.Bold
                    font.pixelSize: Theme.font.small
                }
            }

            StateLayer {
                onClicked: {
                    const action = powerButton.modelData;
                    if (action.confirm && !powerButton.isArmed) {
                        powerRow.armed = action.id;
                        disarm.restart();
                        return;
                    }
                    powerRow.armed = "";
                    AppLauncher.hide();
                    // Con animación previa (ver services/Power.qml)
                    Power.run(action.id);
                }
            }
        }
    }
}
