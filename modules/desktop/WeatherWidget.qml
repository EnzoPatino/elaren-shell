import "../../config"
import "../../services"

// Clima de la ciudad configurada (Open-Meteo). El estilo
// (Config.widgetWeatherStyle) lo dibuja WeatherFace.
DesktopWidget {
    id: root

    key: "Weather"
    // El Horizonte trae su propio marco.
    cardless: Config.widgetWeatherStyle === "horizon" && Weather.current !== null

    WeatherFace {
        style: Config.widgetWeatherStyle
        now: Time.date
        card: root.card
        live: !SessionLock.locked
    }
}
