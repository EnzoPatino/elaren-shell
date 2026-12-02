pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../../config"
import "../../services"

// Reloj de escritorio. El estilo (Config.widgetClockStyle) lo dibuja ClockFace.
DesktopWidget {
    id: root

    key: "Clock"

    readonly property string style: Config.widgetClockStyle
    readonly property bool needSeconds: style === "analog" || (style === "digital" && Config.widgetClockSeconds)

    // El Sol pide el espectro solo mientras suena música y se ve el escritorio.
    readonly property bool sunLive: style === "sun" && Media.playing && !SessionLock.locked
    Binding {
        target: Visualizer
        property: "clockActive"
        value: root.sunLive
    }

    SystemClock {
        id: clock
        precision: root.needSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    ClockFace {
        style: root.style
        now: clock.date
        showSeconds: Config.widgetClockSeconds
        card: root.card
        sunValues: root.sunLive ? Visualizer.display : []
        sunTime: Visualizer.clock
    }
}
