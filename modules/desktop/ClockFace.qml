pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"

// Lo que se ve del reloj de escritorio, sin posición ni arrastre. Lo usan el
// widget (ClockWidget) y las vistas previas de Configuración. Estilos:
//   "digital" — hora grande con dígitos que ruedan + fecha
//   "analog"  — agujas con segundero de "tic" elástico
//   "words"   — la hora en palabras ("Son las diez y cuarto")
//   "sun"     — esfera ondulada con la hora al medio; los rayos laten con la música
//
// No lleva reloj propio: recibe `now` (con segundos si el estilo los muestra).
Item {
    id: root

    property string style: "digital"
    property date now: new Date()
    property bool showSeconds: false
    // Sobre tarjeta de vidrio las esferas van más transparentes.
    property bool card: true
    // Espectro (0..1) y segundos para el Sol; sin valores queda quieto.
    property var sunValues: []
    property real sunTime: 0

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight

    function capitalize(s: string): string {
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    // ── Hora en palabras (español rioplatense) ────────────────────────────
    readonly property var words: {
        const names = ["doce", "una", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "once"];
        const h = now.getHours();
        const m = Math.round(now.getMinutes() / 5) * 5;
        let hour = h % 12;
        let middle;
        if (m === 0 || m === 60) {
            if (m === 60) hour = (hour + 1) % 12;
            middle = `${names[hour]} en punto`;
        } else if (m <= 30) {
            const parts = { 5: "y cinco", 10: "y diez", 15: "y cuarto", 20: "y veinte", 25: "y veinticinco", 30: "y media" };
            middle = `${names[hour]} ${parts[m]}`;
        } else {
            hour = (hour + 1) % 12;
            const parts = { 35: "menos veinticinco", 40: "menos veinte", 45: "menos cuarto", 50: "menos diez", 55: "menos cinco" };
            middle = `${names[hour]} ${parts[m]}`;
        }
        const effectiveHour = m > 30 ? (h + 1) % 24 : h;
        const period = effectiveHour < 6 ? "de la madrugada" : effectiveHour < 13 ? "de la mañana" : effectiveHour < 20 ? "de la tarde" : "de la noche";
        return { prefix: hour === 1 ? "Es la" : "Son las", middle, period };
    }

    Loader {
        id: face
        sourceComponent: root.style === "analog" ? analog : root.style === "words" ? wordsView : root.style === "sun" ? sun : digital
    }

    // ── Digital ───────────────────────────────────────────────────────────
    Component {
        id: digital

        Column {
            spacing: 2

            Row {
                spacing: 4

                RollingText {
                    text: Qt.formatTime(root.now, "HH:mm")
                    color: Theme.text
                    font.family: Theme.font.family
                    font.pixelSize: 96
                    font.weight: Font.Bold
                    font.features: { "tnum": 1 }
                }

                RollingText {
                    visible: root.showSeconds
                    anchors.baseline: parent.children[0].bottom
                    anchors.baselineOffset: -18
                    text: Qt.formatTime(root.now, "ss")
                    color: Theme.primary
                    font.family: Theme.font.family
                    font.pixelSize: 32
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }
            }

            StyledText {
                leftPadding: 6
                text: root.capitalize(Qt.locale().toString(root.now, "dddd d MMMM"))
                color: Theme.primary
                font.pixelSize: 22
                font.weight: Font.DemiBold
                animate: true
            }
        }
    }

    // ── Analógico ─────────────────────────────────────────────────────────
    Component {
        id: analog

        Item {
            readonly property real size: 210

            implicitWidth: size
            implicitHeight: size + 34

            AnalogClock {
                id: dial
                width: parent.size
                height: parent.size
                now: root.now
                faceColor: Qt.alpha(Theme.surface, root.card ? 0.4 : 0.55)
            }

            StyledText {
                anchors.top: dial.bottom
                anchors.topMargin: 10
                anchors.horizontalCenter: dial.horizontalCenter
                text: root.capitalize(Qt.locale().toString(root.now, "ddd d MMM"))
                color: Theme.primary
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
        }
    }

    // ── Sol ───────────────────────────────────────────────────────────────
    Component {
        id: sun

        Item {
            readonly property real size: 220

            implicitWidth: size
            implicitHeight: size + 34

            SunClock {
                id: sunDial
                width: parent.size
                height: parent.size
                now: root.now
                values: root.sunValues
                time: root.sunTime
                faceColor: Qt.alpha(Theme.surface, root.card ? 0.4 : 0.55)
            }

            StyledText {
                anchors.top: sunDial.bottom
                anchors.topMargin: 10
                anchors.horizontalCenter: sunDial.horizontalCenter
                text: root.capitalize(Qt.locale().toString(root.now, "ddd d MMM"))
                color: Theme.primary
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
        }
    }

    // ── En palabras ───────────────────────────────────────────────────────
    Component {
        id: wordsView

        Column {
            spacing: 0

            StyledText {
                text: root.words.prefix
                color: Theme.textMuted
                font.pixelSize: 30
                font.weight: Font.Medium
                animate: true
            }
            StyledText {
                text: root.words.middle
                color: Theme.primary
                font.pixelSize: 58
                font.weight: Font.Bold
                animate: true
            }
            StyledText {
                text: root.words.period
                color: Theme.text
                font.pixelSize: 30
                font.weight: Font.Medium
                animate: true
            }
        }
    }
}
