import QtQuick
import "../../theme"
import "../../components"

// Solo aparece con la búsqueda web apagada: si no, siempre hay un resultado.
StyledText {
    required property LauncherState launcher

    visible: launcher.searching && launcher.results.length === 0
    text: `Nada coincide con «${launcher.query.trim()}»`
    color: Theme.textMuted
}
