pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Selector de estilo con vistas previas en vivo, para cualquier widget.
// Se despliega sobre el contenido del panel: tocar una tarjeta solo la
// marca; "Aplicar" guarda (señal `applied`) y "Volver" sale sin cambiar nada.
//
// `preview` es un Component con `property string styleId`: se crea una vez
// por tarjeta y dibuja ese estilo.
Item {
    id: root

    property bool open: false
    property string title
    property string icon: "style"
    property list<var> options: []      // [{ id, name, hint }]
    property string current
    property Component preview
    // Para vistas anchas: menos columnas y tarjetas más bajas que un cuadrado.
    property int maxColumns: 5
    property real previewRatio: 1

    property string choice
    readonly property var chosen: options.find(o => o.id === choice) ?? null

    signal applied(string id)

    function show(): void {
        choice = current;
        open = true;
    }
    function close(): void { open = false; }

    property real progress: open ? 1 : 0
    Behavior on progress { Anim { duration: Theme.anim.normal; easing.bezierCurve: root.open ? Theme.anim.expressive : Theme.anim.emphasizedAccel } }

    visible: progress > 0.001
    opacity: Math.min(1, progress)

    // Tapa la página de abajo y se traga los clics.
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.large
        color: Theme.surface

        MouseArea { anchors.fill: parent }
    }

    Item {
        anchors.fill: parent
        transform: Translate { y: 24 * (1 - root.progress) }

        // Encabezado
        Row {
            id: heading
            spacing: 12

            Rectangle {
                width: 36
                height: 36
                radius: 18
                color: Qt.alpha(Theme.text, 0.06)

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "arrow_back"
                    animateChange: false
                }

                StateLayer {
                    radius: 18
                    onClicked: root.close()
                }
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                font.pixelSize: 18
                font.weight: Font.Bold
            }
        }

        // Tarjetas
        Grid {
            id: grid

            anchors.top: heading.bottom
            anchors.topMargin: 18
            width: parent.width
            columns: Math.max(1, Math.min(root.maxColumns, root.options.length))
            spacing: 12

            readonly property real cardWidth: (width - spacing * (columns - 1)) / columns

            Repeater {
                model: root.options

                Rectangle {
                    id: card

                    required property var modelData
                    readonly property bool selected: root.choice === modelData.id
                    readonly property bool applied: root.current === modelData.id

                    width: grid.cardWidth
                    height: (width - 24) * root.previewRatio + 76
                    radius: Theme.radius.large
                    color: selected ? Qt.alpha(Theme.primary, 0.14) : Qt.alpha("black", 0.2)
                    border.width: selected ? 2 : 1
                    border.color: selected ? Theme.primary : Qt.alpha("white", 0.06)
                    scale: touch.pressed ? 0.96 : touch.containsMouse ? 1.02 : 1

                    Behavior on color { CAnim {} }
                    Behavior on scale { Anim { duration: Theme.anim.fast; easing.bezierCurve: Theme.anim.expressiveFast } }

                    Loader {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 12
                        height: (card.width - 24) * root.previewRatio
                        active: root.visible
                        sourceComponent: root.preview
                        onLoaded: item.styleId = card.modelData.id
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: 12
                        spacing: 0

                        StyledText {
                            text: card.modelData.name
                            font.weight: Font.Bold
                            color: card.selected ? Theme.primary : Theme.text
                        }
                        StyledText {
                            text: card.applied ? "En uso" : card.modelData.hint
                            color: Theme.textMuted
                            font.pixelSize: 10
                        }
                    }

                    // Tilde de elegido
                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 12
                        width: 20
                        height: 20
                        radius: 10
                        color: Theme.primary
                        scale: card.selected ? 1 : 0

                        Behavior on scale { Anim { easing.bezierCurve: Theme.anim.expressiveFast } }

                        MaterialIcon {
                            anchors.centerIn: parent
                            text: "check"
                            font.pixelSize: 14
                            color: Theme.textOnPrimary
                            animateChange: false
                        }
                    }

                    MouseArea {
                        id: touch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.choice = card.modelData.id
                        onDoubleClicked: {
                            root.applied(card.modelData.id);
                            root.close();
                        }
                    }
                }
            }
        }

        // Pie: qué hace el elegido y los botones
        Item {
            anchors.top: grid.bottom
            anchors.topMargin: 18
            width: parent.width
            height: 40

            StyledText {
                anchors.left: parent.left
                anchors.right: buttons.left
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: root.chosen ? (root.chosen.description ?? root.chosen.hint) : ""
                color: Theme.textMuted
                wrapMode: Text.Wrap
                animate: true
            }

            Row {
                id: buttons
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                PickerButton {
                    label: "Volver"
                    onClicked: root.close()
                }
                PickerButton {
                    label: "Aplicar"
                    filled: true
                    enabled: root.choice !== root.current
                    onClicked: {
                        root.applied(root.choice);
                        root.close();
                    }
                }
            }
        }
    }

    component PickerButton: Rectangle {
        id: button

        property string label
        property bool filled: false
        signal clicked()

        width: buttonLabel.implicitWidth + 32
        height: 36
        radius: 18
        color: filled ? Theme.primary : Qt.alpha(Theme.primary, 0.14)
        opacity: enabled ? 1 : 0.4

        Behavior on opacity { Anim {} }

        StyledText {
            id: buttonLabel
            anchors.centerIn: parent
            text: button.label
            font.weight: Font.Bold
            color: button.filled ? Theme.textOnPrimary : Theme.primary
        }

        StateLayer {
            radius: 18
            enabled: button.enabled
            onClicked: button.clicked()
        }
    }
}
