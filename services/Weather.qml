pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Clima de la ciudad configurada (Configuración → Widgets), vía
// scripts/weather.py y Open-Meteo. Se actualiza cada 20 minutos y solo
// mientras el widget de clima o la pestaña Clima de la isla están activados.
Singleton {
    id: root

    readonly property bool wanted: (Config.widgetWeatherEnabled || Config.barTabWeather) && Config.weatherCity.trim() !== ""

    property bool loading: false
    property string error: ""
    property string place: ""
    property var current: null
    property list<var> hourly: []
    property list<var> daily: []

    // Sin conexión se conserva el último dato: pasados 45 minutos (dos
    // actualizaciones perdidas) se avisa de cuándo es.
    property real updated: 0 // ms desde época
    readonly property int ageMinutes: current ? Math.max(0, Math.floor((Time.date.getTime() - updated) / 60000)) : 0
    readonly property bool stale: ageMinutes >= 45
    readonly property string age: ageMinutes < 60 ? `hace ${ageMinutes} min`
        : ageMinutes < 48 * 60 ? `hace ${Math.floor(ageMinutes / 60)} h`
        : `hace ${Math.floor(ageMinutes / 1440)} días`

    // Códigos WMO → descripción e icono de Material Symbols
    function describe(code: int): string {
        if (code === 0) return "Despejado";
        if (code <= 2) return "Algo nublado";
        if (code === 3) return "Nublado";
        if (code <= 48) return "Niebla";
        if (code <= 57) return "Llovizna";
        if (code <= 67) return "Lluvia";
        if (code <= 77) return "Nieve";
        if (code <= 82) return "Chaparrones";
        if (code <= 86) return "Nevadas";
        return "Tormenta";
    }

    function icon(code: int, day: bool): string {
        if (code === 0) return day ? "clear_day" : "clear_night";
        if (code <= 2) return day ? "partly_cloudy_day" : "partly_cloudy_night";
        if (code === 3) return "cloud";
        if (code <= 48) return "foggy";
        if (code <= 67) return "rainy";
        if (code <= 77) return "weather_snowy";
        if (code <= 82) return "rainy";
        if (code <= 86) return "weather_snowy";
        return "thunderstorm";
    }

    // Familia del tiempo, para los estilos que lo dibujan.
    function kind(code: int): string {
        if (code === 0) return "clear";
        if (code <= 2) return "partly";
        if (code === 3) return "cloudy";
        if (code <= 48) return "fog";
        if (code <= 67) return "rain";
        if (code <= 77) return "snow";
        if (code <= 82) return "rain";
        if (code <= 86) return "snow";
        return "storm";
    }

    function refresh(): void {
        if (!wanted || fetcher.running) return;
        loading = true;
        fetcher.command = ["python3", Quickshell.shellPath("scripts/weather.py"), Config.weatherCity.trim()];
        fetcher.running = true;
    }

    onWantedChanged: refresh()
    Connections {
        target: Config
        function onWeatherCityChanged() { root.current = null; root.refresh(); }
    }

    Timer {
        interval: 20 * 60 * 1000
        repeat: true
        running: root.wanted
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // Sin red se reintenta más seguido, para no esperar los 20 minutos.
    Timer {
        interval: 2 * 60 * 1000
        repeat: true
        running: root.wanted && root.error.startsWith("Sin conexión")
        onTriggered: root.refresh()
    }

    Process {
        id: fetcher

        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                try {
                    const data = JSON.parse(text);
                    if (data.error) {
                        root.error = data.error;
                        return;
                    }
                    root.error = "";
                    root.place = data.place;
                    root.updated = Date.now();
                    root.current = data.current;
                    root.hourly = data.hourly;
                    root.daily = data.daily;
                } catch (e) {
                    root.error = "Respuesta inválida";
                }
            }
        }
    }
}
