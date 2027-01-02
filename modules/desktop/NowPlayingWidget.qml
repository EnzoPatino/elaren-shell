pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import "../../theme"
import "../../config"
import "../../components"
import "../../services"

// Tarjeta de música para el escritorio: portada, tema, progreso, controles
// y un mini-espectro que sigue la música.
//
// Con Config.widgetMediaMode === "lyrics" muestra solo la letra sincronizada,
// con el estilo de Config.widgetLyricsStyle (ver LyricsFace). Mientras se busca, o si LRCLIB no tiene la
// letra sincronizada, vuelve a la tarjeta normal.
DesktopWidget {
    id: root

    key: "Media"

    readonly property color accent: Media.accent
    readonly property bool showLyrics: Config.widgetMediaMode === "lyrics"
        && Lyrics.status === "found" && Lyrics.synced

    // El halo y el mini espectro siguen la música a unos 30 por segundo: cada
    // cambio redibuja toda la capa de widgets y a esta escala no se nota.
    property real level: 0
    property var spectrum: []
    function sample(): void {
        level = Visualizer.level;
        spectrum = Visualizer.display;
    }
    Timer {
        interval: 33
        repeat: true
        running: !root.showLyrics && Visualizer.users
        triggeredOnStart: true
        onTriggered: root.sample()
        // Al frenarse queda lo último (p. ej. las barras ya en cero).
        onRunningChanged: if (!running) root.sample()
    }
    Component.onCompleted: sample()

    Loader {
        sourceComponent: root.showLyrics ? lyricsView : playerView
    }

    Component {
        id: playerView

        Row {
            spacing: 16

            // Portada con halo del color del disco
            Item {
                width: 96
                height: 96

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 10 + root.level * 10
                    height: width
                    radius: 26
                    color: Qt.alpha(root.accent, 0.18 + root.level * 0.2)
                }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: 20
                    color: Qt.darker(root.accent, 2.5)

                    Image {
                        id: cover
                        anchors.fill: parent
                        source: Media.artUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(192, 192)
                        opacity: status === Image.Ready ? 1 : 0

                        Behavior on opacity { Anim { duration: Theme.anim.slow } }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: cover.status !== Image.Ready
                        text: "album"
                        font.pixelSize: 44
                        color: root.accent
                    }
                }

                // Clic en la portada: pausa / reanuda
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Media.togglePlaying()
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: 250
                spacing: 4

                Row {
                    spacing: 6

                    MiniSpectrum {
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (Media.playing ? "SONANDO" : "EN PAUSA") + " · " + Media.playerName.toUpperCase()
                        color: root.accent
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 1.2
                    }
                }

                StyledText {
                    width: parent.width
                    text: Media.title
                    font.pixelSize: 20
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                    animate: true
                }
                StyledText {
                    width: parent.width
                    text: Media.artist || "Artista desconocido"
                    color: Theme.textMuted
                    elide: Text.ElideRight
                    animate: true
                }

                // Progreso
                Rectangle {
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Qt.alpha(Theme.text, 0.15)
                    visible: Media.hasProgress

                    Rectangle {
                        width: parent.width * Media.progress
                        height: parent.height
                        radius: 2
                        color: root.accent

                        Behavior on width { Anim { duration: Theme.anim.slow } }
                    }
                }

                // Controles
                Row {
                    spacing: 6
                    topPadding: 2

                    Repeater {
                        model: [
                            { icon: "skip_previous", action: () => Media.previous() },
                            { icon: "", action: () => Media.togglePlaying() },
                            { icon: "skip_next", action: () => Media.next() }
                        ]

                        Rectangle {
                            id: control
                            required property var modelData
                            required property int index
                            readonly property bool main: index === 1

                            width: main ? 36 : 30
                            height: width
                            radius: width / 2
                            color: main ? root.accent : Qt.alpha(Theme.text, 0.08)

                            MaterialIcon {
                                anchors.centerIn: parent
                                text: control.main ? (Media.playing ? "pause" : "play_arrow") : control.modelData.icon
                                color: control.main ? "#14151b" : Theme.text
                                font.pixelSize: control.main ? 22 : 18
                            }

                            StateLayer {
                                radius: control.width / 2
                                onClicked: control.modelData.action()
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: lyricsView

        LyricsFace {
            style: Config.widgetLyricsStyle
            lines: Lyrics.lines
            index: Lyrics.currentIndex
            elapsed: Lyrics.lineElapsed
            duration: Lyrics.lineDuration
            accent: root.accent
            playing: Media.playing
        }
    }

    // Mini-espectro en vivo
    component MiniSpectrum: Row {
        spacing: 2
        height: 14

        Repeater {
            model: 5

            Rectangle {
                required property int index
                readonly property real value: Media.playing
                    ? (root.spectrum[Math.floor((index + 0.5) * root.spectrum.length / 5)] ?? root.level)
                    : 0
                anchors.bottom: parent.bottom
                width: 3
                radius: 1.5
                height: 3 + 11 * Math.min(1, value)
                color: root.accent
            }
        }
    }
}
