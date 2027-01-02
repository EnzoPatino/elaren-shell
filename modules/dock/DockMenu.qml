pragma ComponentBehavior: Bound
import QtQuick
import "../../theme"
import "../../components"
import "../../services"

// Menú de clic derecho de un icono del dock: abrir, cerrar ventanas y fijar.
// Cubre toda la ventana del dock (que mientras tanto ocupa la pantalla) para
// que un clic afuera lo cierre; también se cierra al elegir o con Escape. El
// lugar reservado de la barra y los paneles queda fuera de la ventana (el del
// propio dock no, ver DockReserve): si el puntero se va para allá, también se
// cierra. Las acciones se rearman solas si
// cambian las ventanas mientras está abierto.
Item {
    id: root

    // App del menú abierto ("" = cerrado).
    property string appId: ""
    readonly property bool open: appId !== ""

    // Centro horizontal del menú y distancia de su borde inferior al de la
    // ventana: la ventana cambia de alto al abrirlo, así que se mide desde abajo.
    property real centerX: 0
    property real bottomOffset: 0

    signal launched(appId: string)

    readonly property list<var> windows: open ? Apps.windowsFor(appId) : []

    readonly property var actions: {
        if (!open) return [];
        const id = appId;
        const pinnedId = Apps.pinnedId(id);
        // Sin .desktop no hay con qué lanzarla ni qué fijar.
        const installed = Apps.entry(id) !== null;
        const list = [];
        if (installed) list.push({ icon: "add", label: windows.length > 0 ? "Abrir otra" : "Abrir", run: () => {
            Apps.launch(id);
            root.launched(id);
        } });
        windows.forEach(w => {
            const label = windows.length > 1 ? Compositor.captions[w.id] || Apps.name(id) : "Cerrar";
            list.push({ icon: "close", label, run: () => Compositor.close(w.id) });
        });
        if (pinnedId || installed) list.push({ icon: "keep", label: pinnedId ? "Quitar del dock" : "Fijar en el dock",
            run: () => Apps.setPinned(pinnedId || Apps.entryKey(id), !pinnedId) });
        return list;
    }

    function popup(id: string, x: real, offset: real): void {
        centerX = x;
        bottomOffset = offset;
        appId = id;
        forceActiveFocus();
    }

    function close(): void {
        leaveTimer.stop();
        appId = "";
    }

    visible: open
    Keys.onEscapePressed: close()

    // La app se cerró y no estaba fijada: su icono ya no existe.
    Connections {
        target: Apps
        enabled: root.open
        function onDockIdsChanged(): void {
            if (!Apps.dockIds.includes(root.appId)) root.close();
        }
    }

    Connections {
        target: Compositor
        enabled: root.open
        function onScreenshotActiveChanged(): void {
            if (Compositor.screenshotActive) root.close();
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
    }

    HoverHandler {
        onHoveredChanged: hovered ? leaveTimer.stop() : leaveTimer.restart()
    }

    Timer {
        id: leaveTimer
        interval: 600
        onTriggered: root.close()
    }

    Rectangle {
        id: box

        x: Math.max(8, Math.min(root.width - width - 8, root.centerX - width / 2))
        y: root.height - root.bottomOffset - height
        width: 240
        // Con muchísimas ventanas la lista se desplaza en vez de salirse de la pantalla.
        height: Math.max(0, Math.min(column.height + 12, root.height - root.bottomOffset - 8))
        radius: 16
        color: Theme.surfaceHigh
        border.width: 1
        border.color: Theme.glassBorder

        // Los clics en el margen del menú no lo cierran.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: 6
            contentHeight: column.height
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: column
                width: parent.width

                Repeater {
                    model: root.actions

                    Rectangle {
                        id: line
                        required property var modelData
                        width: column.width
                        height: 36
                        radius: 11
                        color: "transparent"

                        MaterialIcon {
                            id: glyph
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: line.modelData.icon
                            color: Theme.textMuted
                            animateChange: false
                        }
                        StyledText {
                            anchors.left: glyph.right
                            anchors.leftMargin: Theme.spacing.normal
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: line.modelData.label
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                        }
                        StateLayer {
                            onClicked: {
                                const run = line.modelData.run;
                                root.close();
                                run();
                            }
                        }
                    }
                }
            }
        }
    }
}
