import QtQuick

// Cuentas para reordenar arrastrando una fila o columna de elementos (las
// pestañas de la isla, la lista de Configuración). No dibuja nada: cada
// elemento se corre `shift(i)` y, al soltar, `moved` avisa el cambio.
QtObject {
    id: root

    // Lugar y tamaño de cada elemento sobre el eje: [{ start, size }]
    property var slots: []
    property real spacing: 0

    property int from: -1
    property real offset: 0
    readonly property bool dragging: from >= 0

    // Lugar donde caería: cuántos de los otros quedan antes de su centro.
    readonly property int to: {
        if (!dragging || !slots[from]) return -1;
        const center = slots[from].start + offset + slots[from].size / 2;
        return slots.filter((s, i) => i !== from && s.start + s.size / 2 < center).length;
    }

    signal moved(int from, int to)

    function begin(index: int, measured: var): void {
        slots = measured;
        offset = 0;
        from = index;
    }

    function end(): void {
        const a = from, b = to;
        cancel();
        if (a >= 0 && b >= 0 && a !== b) moved(a, b);
    }

    function cancel(): void {
        from = -1;
        offset = 0;
    }

    function shift(index: int): real {
        if (!dragging || !slots[from]) return 0;
        if (index === from) return offset;
        const step = slots[from].size + spacing;
        if (index > from && index <= to) return -step;
        if (index < from && index >= to) return step;
        return 0;
    }
}
