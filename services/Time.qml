pragma Singleton
import QtQuick
import Quickshell

// Hora del sistema compartida por toda la shell.
Singleton {
    id: root

    // Las fechas van en español aunque el sistema esté en otro idioma (igual
    // que en la pantalla de bloqueo de Plasma).
    readonly property var locale: Qt.locale("es_AR")

    // Fecha en español, con mayúscula inicial.
    function format(date: date, format: string): string {
        const s = locale.toString(date, format);
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    readonly property date date: clock.date ?? new Date()
    readonly property string time: Qt.formatDateTime(clock.date, "HH:mm")
    readonly property string longDate: format(date, "dddd d MMMM")
    readonly property string shortDate: format(date, "ddd d MMM")

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
