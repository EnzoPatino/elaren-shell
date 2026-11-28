import QtQuick
import QtMultimedia
import "../../services"

// Fondo animado de Background.qml: video sin sonido y en bucle. Arranca al
// cargarse y se pausa en modo gaming. Va en un archivo aparte (cargado con un
// Loader) para que, si falta QtMultimedia, solo falle el video.
Item {
    id: vw

    property string source
    property bool ready: false
    property bool failed: false
    // El video actual ya cargó: los cuadros de antes son del anterior.
    property bool loaded: false

    // Un video nuevo en el mismo reproductor arranca de cero: si no, un
    // segundo fallo (o la espera del primer cuadro) no avisaría nada.
    onSourceChanged: {
        ready = false;
        failed = false;
        loaded = false;
    }

    MediaPlayer {
        id: player
        source: vw.source
        loops: MediaPlayer.Infinite
        videoOutput: output
        onMediaStatusChanged: {
            // Arranca siempre, también en modo gaming: sin reproducir no hay
            // cuadro que mostrar y la transición fundiría a negro. Se pausa
            // apenas llega el primero (ver más abajo).
            if (mediaStatus === MediaPlayer.LoadedMedia) {
                vw.loaded = true;
                play();
            }
            if (mediaStatus === MediaPlayer.InvalidMedia) vw.failed = true;
        }
        onErrorOccurred: (error, message) => {
            console.warn("wallpaper: no se pudo reproducir", vw.source, message);
            vw.failed = true;
        }
    }

    Connections {
        target: Wallpaper
        function onAnimatedPausedChanged(): void {
            // Antes del primer cuadro no se pausa: sin cuadro la capa nunca
            // estaría lista. Lo pausa el aviso del primer cuadro.
            if (Wallpaper.animatedPaused) {
                if (vw.ready) player.pause();
            } else {
                player.play();
            }
        }
    }

    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }

    // Listo recién con un cuadro en pantalla.
    Connections {
        target: output.videoSink
        enabled: !vw.ready && vw.loaded
        function onVideoFrameChanged(): void {
            vw.ready = true;
            if (Wallpaper.animatedPaused) player.pause();
        }
    }
}
