pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Botones con lo que se puede hacer con un elemento. El marcado es el que
// corre con Enter; Tab pasa al siguiente.
Flow {
    id: root

    required property LauncherState launcher
    property var entry
    // Cuántos mostrar (en lugares angostos, menos)
    property int limit: 4

    spacing: 8

    Repeater {
        model: (root.entry?.actions ?? []).slice(0, root.limit)

        Rectangle {
            id: button

            required property var modelData
            required property int index
            readonly property bool chosen: root.launcher.actionIndex === index
            readonly property bool armed: root.launcher.armed === root.launcher.armKey(root.entry, index)
            readonly property color accent: modelData.danger ? Theme.error : Theme.primary

            width: label.implicitWidth + 28
            height: 34
            radius: 12
            color: chosen ? accent : Qt.alpha(Theme.text, 0.09)

            StyledText {
                id: label
                anchors.centerIn: parent
                text: button.armed ? "¿Seguro? Otra vez" : button.modelData.label + (button.chosen ? "  ↵" : "")
                color: button.chosen ? (button.modelData.danger ? Theme.surface : Theme.textOnPrimary) : Theme.text
                font.weight: Font.DemiBold
            }

            StateLayer {
                onClicked: {
                    root.launcher.actionIndex = button.index;
                    root.launcher.run(root.entry, button.index);
                }
            }
        }
    }
}
