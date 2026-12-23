pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Lo que se ve del clima, sin posición ni arrastre. Lo usan el widget
// (WeatherWidget) y las vistas previas de Configuración. Estilos:
//   "classic" — ícono, detalle y tres días
//   "seal"    — silueta que cambia con el tiempo, hermana del reloj Sol
//   "horizon" — paisaje con el sol o la luna según la hora
//   "curve"   — temperatura y chance de lluvia hora por hora
//
// Con `demo` muestra datos de ejemplo en vez de los de services/Weather.
Item {
    id: root

    property string style: "classic"
    property date now: new Date()
    // Sobre tarjeta de vidrio las siluetas van más transparentes.
    property bool card: true
    property bool demo: false
    // Lluvia, nieve y demás en movimiento.
    property bool live: true
    readonly property bool animated: live && Theme.anim.scale > 0

    readonly property var current: demo ? sample.current : Weather.current
    readonly property var hourly: demo ? sample.hourly : Weather.hourly
    readonly property var daily: demo ? sample.daily : Weather.daily
    readonly property string place: demo ? "Tu ciudad" : Weather.place
    readonly property string kind: current ? Weather.kind(current.code) : "clear"

    readonly property real nowSeconds: now.getTime() / 1000

    // Dato viejo por falta de conexión: se avisa abajo, en cualquier estilo.
    readonly property bool stale: !demo && Weather.stale

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight + (stale ? staleNote.height + 10 : 0)

    function degrees(value: real): string {
        // Sin "-0°", y con el signo menos tipográfico.
        const n = Math.round(value);
        return (n < 0 ? `−${-n}` : `${Math.abs(n)}`) + "°";
    }

    function dayName(iso: string): string {
        const d = new Date(iso + "T12:00:00");
        const s = Qt.locale().dayName(d.getDay(), Locale.ShortFormat);
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    readonly property var sample: {
        if (!demo) return null;
        const hour = 3600;
        const start = Math.floor(Date.now() / 1000 / hour) * hour;
        const day = offset => Qt.formatDate(new Date(Date.now() + offset * 24 * hour * 1000), "yyyy-MM-dd");
        return {
            current: { temp: 24, feels: 25, code: 1, wind: 12, humidity: 48, day: true, sunrise: start - 6 * hour, sunset: start + 4 * hour },
            hourly: [19, 21, 23, 24, 26, 27, 26, 24, 22, 20, 19, 18].map((temp, i) => {
                const time = start + (i - 3) * hour;
                return { time, hour: Qt.formatTime(new Date(time * 1000), "HH"), temp, rain: [0, 0, 0, 0, 5, 20, 45, 60, 40, 15, 5, 0][i] };
            }),
            daily: [[1, 27, 16], [0, 29, 17], [61, 22, 15], [2, 25, 14]].map((d, i) => ({ date: day(i), code: d[0], max: d[1], min: d[2] }))
        };
    }

    Loader {
        id: face
        sourceComponent: !root.current ? message : root.style === "seal" ? seal : root.style === "horizon" ? horizon : root.style === "curve" ? curve : classic
    }

    Row {
        id: staleNote
        visible: root.stale
        anchors.horizontalCenter: face.horizontalCenter
        anchors.top: face.bottom
        anchors.topMargin: 10
        spacing: 6

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "cloud_off"
            font.pixelSize: 15
            color: Theme.textMuted
            animateChange: false
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: `Sin conexión · ${Weather.age}`
            color: Theme.textMuted
            font.pixelSize: Theme.font.small + 1
        }
    }

    Component { id: classic; WeatherClassic { view: root } }
    Component { id: seal; WeatherSeal { view: root } }
    Component { id: horizon; WeatherHorizon { view: root } }
    Component { id: curve; WeatherCurve { view: root } }

    // Sin ciudad, error o cargando
    Component {
        id: message

        StyledText {
            width: 260
            wrapMode: Text.Wrap
            color: Theme.textMuted
            text: Config.weatherCity.trim() === "" ? "Elegí tu ciudad en Configuración → Widgets"
                : Weather.error !== "" ? Weather.error
                : "Cargando el clima…"
        }
    }
}
