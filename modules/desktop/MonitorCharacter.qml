pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "../../theme"
import "../../components"
import "../../services"

// Monitor "Personaje": tu avatar vive la computadora. Duerme sin carga, se
// concentra cuando trabaja y transpira al límite, con los tres niveles
// alrededor.
Item {
    id: root

    required property var view

    // 0 dormido · 1 tranquilo · 2 concentrado · 3 acalorado. Mira el promedio
    // de unos 10 s, y para bajar pide un margen: no salta con cada pico.
    property int stage: 1
    readonly property var bounds: [0.12, 0.35, 0.85]

    function update(): void {
        const recent = SystemStats.cpuHistory.slice(-5);
        if (recent.length === 0) return;
        const load = recent.reduce((a, b) => a + b, 0) / recent.length;
        const margin = i => stage > i ? 0.04 : 0;
        let next = bounds.filter((b, i) => load >= b - margin(i)).length;
        if (view.temp >= (stage === 3 ? 83 : 88)) next = 3;
        if (next === stage) return;
        if (next > stage) avatar.play(next === 3 ? "bounce" : "nod");
        stage = next;
    }

    Component.onCompleted: update()
    Connections {
        target: SystemStats
        function onCpuHistoryChanged(): void {
            root.update();
            if (root.stage === 3) sweat.restart();
        }
    }

    readonly property var rows: [
        { label: "CPU", value: SystemStats.cpu, text: view.percent(SystemStats.cpu), color: view.levelColor(SystemStats.cpu) },
        { label: "RAM", value: SystemStats.memory, text: view.percent(SystemStats.memory), color: view.levelColor(SystemStats.memory, Theme.secondary) },
        { label: "TEMP", value: view.tempLevel, text: view.tempText, color: view.levelColor(view.tempLevel, Theme.success) }
    ]

    implicitWidth: 396
    implicitHeight: 224 + (extras.visible ? extras.height + 10 : 0)

    Rectangle {
        id: disc
        width: 224
        height: 224
        radius: 112
        color: Qt.alpha(Theme.surface, 0.94)

        Repeater {
            model: 3

            Shape {
                id: arc
                required property int index
                readonly property real start: -90 + index * 120 + 7
                // En pasos de 1 %, igual que el número: sin cambio visible no
                // se redibuja. Solo los saltos grandes se animan: cada cuadro
                // animado redibuja toda la capa de widgets.
                readonly property real target: Math.round(root.rows[index].value * 100) / 100
                property real value: 0
                property bool animate: false
                onTargetChanged: {
                    animate = Math.abs(target - value) >= 0.05;
                    value = target;
                }
                Component.onCompleted: value = target

                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                Behavior on value { enabled: arc.animate; Anim { duration: Theme.anim.slow } }

                component Track: ShapePath {
                    id: track
                    property real sweep
                    fillColor: "transparent"
                    strokeWidth: 10
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 112; centerY: 112
                        radiusX: 100; radiusY: 100
                        startAngle: arc.start
                        sweepAngle: track.sweep
                    }
                }
                Track { strokeColor: Qt.alpha(Theme.text, 0.16); sweep: 106 }
                Track { strokeColor: root.rows[arc.index].color; sweep: 106 * Math.max(0.02, Math.min(1, arc.value)) }
            }
        }

        Avatar {
            id: avatar
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -8
            width: 214
            height: 214
            scale: drawn ? 1 : 0.72
            mood: ["sleep", "", "focus", "hot"][root.stage]
        }

        // Zzz
        Repeater {
            model: root.stage === 0 ? 3 : 0
            StyledText {
                required property int index
                x: 150 + index * 9
                y: 58 - index * 15
                text: "z"
                opacity: 1 - index * 0.25
                font.pixelSize: 15 + index * 4
                font.weight: Font.Bold
            }
        }

        // Gotas: una caída por muestra
        Item {
            id: drops
            property real fall: 0.25
            anchors.fill: parent
            visible: root.stage === 3

            NumberAnimation {
                id: sweat
                target: drops
                property: "fall"
                from: 0; to: 1
                duration: 1100 * Theme.anim.scale
                easing.type: Easing.InQuad
            }

            Repeater {
                model: [50, 164]
                Rectangle {
                    required property int modelData
                    x: modelData
                    y: 62 + 60 * drops.fall
                    width: 10
                    height: 10
                    topLeftRadius: 0
                    topRightRadius: 5
                    bottomLeftRadius: 5
                    bottomRightRadius: 5
                    rotation: 45
                    opacity: 1 - drops.fall * 0.9
                    color: "#89dceb"
                }
            }
        }
    }

    Column {
        x: 236
        anchors.verticalCenter: disc.verticalCenter
        spacing: 10

        Repeater {
            model: 3

            Rectangle {
                id: chip
                required property int index
                readonly property var info: root.rows[index]
                width: 160
                height: 46
                radius: 23
                color: Qt.alpha(Theme.surface, 0.94)

                Rectangle {
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: 12
                    height: 12
                    radius: 6
                    color: chip.info.color
                }
                StyledText {
                    x: 40
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.info.label
                    color: Theme.textMuted
                    font.weight: Font.Bold
                }
                StyledText {
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.info.text
                    font.pixelSize: 20
                    font.weight: Font.ExtraBold
                    font.features: { "tnum": 1 }
                }
            }
        }
    }

    MonitorExtras {
        id: extras
        plate: true
        anchors.horizontalCenter: parent.horizontalCenter
        y: 234
    }
}
