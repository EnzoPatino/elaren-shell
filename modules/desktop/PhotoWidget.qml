pragma ComponentBehavior: Bound
import QtQuick
import "../../config"
import "../../services"

// Marco de fotos: una imagen fija o una carpeta que rota al azar
// (PhotoFrame). El estilo (Config.widgetPhotoStyle) lo dibuja PhotoView, que
// ya trae su propio marco: no lleva la tarjeta de vidrio.
DesktopWidget {
    id: root

    key: "Photo"
    cardless: true

    PhotoView {
        style: Config.widgetPhotoStyle
        source: PhotoFrame.source
        // Sin la escala en vivo del asa: decodificar recién al soltar.
        pixelScale: Config.widgetScale * root.ownScale
    }
}
