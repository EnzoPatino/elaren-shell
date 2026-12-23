pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Pestañas de la isla de la barra: cuáles hay, en qué orden van y cuáles se
// ven. Las usan la isla (modules/bar/Island.qml) y Configuración → Barra.
//
// El orden se guarda en Config.barTabOrder y cada una tiene su interruptor
// (Config.barTab<Nombre>). Una pestaña que no figura en el orden guardado
// (por ejemplo, una nueva después de actualizar) va al final.
Singleton {
    id: root

    readonly property bool hasCity: Config.weatherCity.trim() !== ""

    // `available`: puede mostrarse ahora. Si no, `missing` dice qué falta.
    readonly property var catalog: [
        { id: "home", label: "Inicio", icon: "home", key: "barTabHome", available: true, description: "Avatar, saludo y reloj" },
        { id: "capture", label: "Captura", icon: "screenshot", key: "barTabCapture", available: true, description: "Capturas de región, ventana o pantalla" },
        { id: "music", label: "Música", icon: "album", key: "barTabMusic", available: Media.available, description: "Aparece cuando hay un reproductor activo" },
        { id: "weather", label: "Clima", icon: "partly_cloudy_day", key: "barTabWeather", available: hasCity,
            description: hasCity ? "Próximas horas y próximos días" : "Falta elegir la ciudad en Widgets → Clima" },
        { id: "system", label: "Recursos", icon: "monitor_heart", key: "barTabSystem", available: true, description: "CPU, memoria, red, GPU y sensores" },
        { id: "tray", label: "Bandeja", icon: "apps", key: "barTabTray", available: true, description: "Apps de la bandeja del sistema" },
        { id: "calendar", label: "Calendario", icon: "calendar_month", key: "barTabCalendar", available: true, description: "El mes y cuánto falta para un día" }
    ]

    // Todas, en el orden elegido.
    readonly property var ordered: {
        const saved = Array.from(Config.barTabOrder);
        const known = saved.map(id => catalog.find(t => t.id === id)).filter((t, i, all) => t && all.indexOf(t) === i);
        return [...known, ...catalog.filter(t => !known.includes(t))];
    }

    // Las que muestra la isla. Nunca queda vacía: sin ninguna, va Inicio.
    readonly property var visibleTabs: {
        const shown = ordered.filter(t => t.available && Config[t.key]);
        return shown.length > 0 ? shown : [catalog[0]];
    }

    // Lleva una pestaña al lugar que ocupa `targetId`.
    function move(id: string, targetId: string): void {
        const ids = ordered.map(t => t.id);
        const from = ids.indexOf(id), to = ids.indexOf(targetId);
        if (from < 0 || to < 0 || from === to) return;
        ids.splice(from, 1);
        ids.splice(to, 0, id);
        Config.barTabOrder = ids;
    }
}
