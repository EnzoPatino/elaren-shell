pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Métricas del sistema leídas de /proc y /sys (sin procesos externos en cada
// muestreo). Guarda un historial corto para los gráficos.
Singleton {
    id: root

    // En modo gaming se muestrea mucho menos, salvo mientras la vista Recursos
    // de la isla está abierta: ahí se quiere ver al instante (leer /proc
    // cada 2 s es barato) y no un gráfico que parece congelado.
    property int viewers: 0
    readonly property int interval: GameMode.active && viewers === 0 ? 10000 : 2000
    readonly property int historyLength: 60

    // Cada historial tiene una sola escala de tiempo. Cuando cambia el
    // intervalo (modo gaming, o abrir/cerrar Recursos durante el modo gaming)
    // se lo pasa a la escala nueva en vez de borrarlo: de 10 s a 2 s cada
    // punto se repite 5 veces; de 2 s a 10 s cada 5 puntos se promedian en
    // uno (lo mismo que mediría una muestra de 10 s, sin perder picos cortos).
    // Así el gráfico no arranca vacío ni mezcla escalas.
    // Escala del historial: se toma del intervalo real al crearse (puede
    // arrancar en modo gaming); no es un binding porque onIntervalChanged
    // necesita el valor viejo.
    property int historyInterval: 0
    Component.onCompleted: historyInterval = interval

    function rescale(list: list<real>, factor: real): list<real> {
        if (factor > 1) {
            const out = [];
            for (const v of list)
                for (let i = 0; i < Math.round(factor); i++) out.push(v);
            return out.slice(-historyLength);
        }
        if (factor < 1) {
            const step = Math.round(1 / factor);
            const out = [];
            // Grupos alineados con el final (lo más reciente queda completo).
            for (let end = list.length; end > 0; end -= step) {
                const group = list.slice(Math.max(0, end - step), end);
                out.unshift(group.reduce((a, b) => a + b, 0) / group.length);
            }
            return out;
        }
        return list;
    }

    onIntervalChanged: {
        if (historyInterval === 0) return;
        const factor = historyInterval / interval;
        historyInterval = interval;
        cpuHistory = rescale(cpuHistory, factor);
        memoryHistory = rescale(memoryHistory, factor);
        netDownHistory = rescale(netDownHistory, factor);
        netUpHistory = rescale(netUpHistory, factor);
        // Nueva lectura de base ya mismo: el próximo punto mide justo un
        // intervalo nuevo (ni el tramo largo del viejo ni una muestra de espera).
        // Si el Timer reiniciado lee otra vez enseguida, parseCpu/parseNet
        // descartan ese tramo demasiado corto (ver minSpan).
        previousCpu = null;
        previousNet = null;
        stat.reload();
        netdev.reload();
    }

    // Fracciones 0..1
    property real cpu: 0
    property real memory: 0
    property real swap: 0
    property real gpu: -1 // -1 = sin dato

    // Bytes
    property real memoryUsed: 0
    property real memoryTotal: 0
    property real swapUsed: 0
    property real swapTotal: 0

    // °C (-1 = sin sensor)
    property real cpuTemp: -1
    property real gpuTemp: -1

    // Bytes por segundo
    property real netDown: 0
    property real netUp: 0

    property real uptime: 0 // segundos

    property list<real> cpuHistory: []
    property list<real> memoryHistory: []
    property list<real> netDownHistory: []
    property list<real> netUpHistory: []

    // Rutas de sensores (se descubren al arrancar porque el número de hwmon cambia)
    property string cpuTempPath: ""
    property string gpuTempPath: ""
    property string gpuBusyPath: ""

    property var previousCpu: null
    // Tramo mínimo entre dos lecturas para anotar un punto: la mitad del
    // intervalo (descarta lecturas dobles al cambiarlo).
    readonly property int minSpan: interval / 2
    property var previousNet: null

    function formatBytes(bytes: real): string {
        const units = ["B", "K", "M", "G", "T"];
        let value = bytes;
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return (value >= 100 || unit === 0 ? value.toFixed(0) : value.toFixed(1)) + units[unit];
    }

    function formatDuration(seconds: real): string {
        const d = Math.floor(seconds / 86400);
        const h = Math.floor(seconds % 86400 / 3600);
        const m = Math.floor(seconds % 3600 / 60);
        return d > 0 ? `${d}d ${h}h` : h > 0 ? `${h}h ${m}m` : `${m}m`;
    }

    function pushHistory(list: list<real>, value: real): list<real> {
        const next = list.slice(-(historyLength - 1));
        next.push(value);
        return next;
    }

    function parseCpu(text: string): void {
        const fields = text.split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
        const idle = fields[3] + (fields[4] ?? 0);
        const total = fields.reduce((a, b) => a + b, 0);
        const now = Date.now();
        // Dos lecturas casi juntas (base recién tomada): no hay tramo que
        // medir; se conserva la base en vez de anotar un 0 falso.
        if (previousCpu && now - previousCpu.time < minSpan) return;
        if (previousCpu) {
            const dTotal = total - previousCpu.total;
            const dIdle = idle - previousCpu.idle;
            cpu = dTotal > 0 ? Math.max(0, Math.min(1, 1 - dIdle / dTotal)) : 0;
            cpuHistory = pushHistory(cpuHistory, cpu);
        }
        previousCpu = { total, idle, time: now };
    }

    function parseMemory(text: string): void {
        const info = {};
        for (const line of text.split("\n")) {
            const match = line.match(/^(\w+):\s+(\d+)/);
            if (match) info[match[1]] = Number(match[2]) * 1024;
        }
        memoryTotal = info.MemTotal ?? 0;
        memoryUsed = memoryTotal - (info.MemAvailable ?? 0);
        memory = memoryTotal > 0 ? memoryUsed / memoryTotal : 0;
        swapTotal = info.SwapTotal ?? 0;
        swapUsed = swapTotal - (info.SwapFree ?? 0);
        swap = swapTotal > 0 ? swapUsed / swapTotal : 0;
        memoryHistory = pushHistory(memoryHistory, memory);
    }

    function parseNet(text: string): void {
        let rx = 0;
        let tx = 0;
        for (const line of text.split("\n").slice(2)) {
            const [name, data] = line.split(":");
            if (!data || name.trim() === "lo") continue;
            const fields = data.trim().split(/\s+/).map(Number);
            rx += fields[0];
            tx += fields[8];
        }
        const now = Date.now();
        if (previousNet && now - previousNet.time < minSpan) return;
        if (previousNet) {
            const seconds = (now - previousNet.time) / 1000;
            if (seconds > 0) {
                netDown = Math.max(0, (rx - previousNet.rx) / seconds);
                netUp = Math.max(0, (tx - previousNet.tx) / seconds);
                netDownHistory = pushHistory(netDownHistory, netDown);
                netUpHistory = pushHistory(netUpHistory, netUp);
            }
        }
        previousNet = { rx, tx, time: now };
    }

    Timer {
        interval: root.interval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            netdev.reload();
            uptimeFile.reload();
            if (root.cpuTempPath) cpuTempFile.reload();
            if (root.gpuTempPath) gpuTempFile.reload();
            if (root.gpuBusyPath) gpuBusyFile.reload();
        }
    }

    FileView { id: stat; path: "/proc/stat"; onLoaded: root.parseCpu(text()) }
    FileView { id: meminfo; path: "/proc/meminfo"; onLoaded: root.parseMemory(text()) }
    FileView { id: netdev; path: "/proc/net/dev"; onLoaded: root.parseNet(text()) }
    FileView { id: uptimeFile; path: "/proc/uptime"; onLoaded: root.uptime = parseFloat(text()) }

    FileView {
        id: cpuTempFile
        path: root.cpuTempPath
        onLoaded: root.cpuTemp = parseInt(text()) / 1000
    }
    FileView {
        id: gpuTempFile
        path: root.gpuTempPath
        onLoaded: root.gpuTemp = parseInt(text()) / 1000
    }
    FileView {
        id: gpuBusyFile
        path: root.gpuBusyPath
        onLoaded: root.gpu = parseInt(text()) / 100
    }

    // Descubre sensores: k10temp/coretemp/zenpower para CPU, amdgpu para GPU.
    Process {
        running: true
        command: ["sh", "-c", `
            for h in /sys/class/hwmon/hwmon*; do
                [ -r "$h/temp1_input" ] && echo "hwmon $(cat "$h/name") $h/temp1_input"
            done
            for c in /sys/class/drm/card*/device/gpu_busy_percent; do
                [ -r "$c" ] && echo "gpubusy - $c"
            done`]
        stdout: SplitParser {
            onRead: line => {
                const [kind, name, path] = line.split(" ");
                if (kind === "gpubusy" && !root.gpuBusyPath) root.gpuBusyPath = path;
                else if (["k10temp", "coretemp", "zenpower", "cpu_thermal"].includes(name) && !root.cpuTempPath) root.cpuTempPath = path;
                else if (["amdgpu", "nouveau", "radeon"].includes(name) && !root.gpuTempPath) root.gpuTempPath = path;
            }
        }
    }
}
