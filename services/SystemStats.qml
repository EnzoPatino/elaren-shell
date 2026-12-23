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
    // uno (lo mismo que habría medido una muestra de 10 s: un pico de un solo
    // punto de 2 s queda a un quinto de su altura). Así el gráfico no arranca
    // vacío ni mezcla escalas.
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
        // Cerrar ya el tramo medido desde el último tick y tomar una base
        // nueva, así el próximo punto mide justo un intervalo nuevo.
        // - De 10 s a 2 s: el tramo (hasta 10 s) se anota con los puntos que
        //   ocupa en la escala nueva; el gráfico no queda con un hueco.
        // - De 2 s a 10 s: el tramo dura menos de 2 s, menos de medio punto
        //   de 10 s; no se anota, solo se renueva la base.
        // Los tres gráficos reciben los mismos puntos y quedan en fase.
        // El tramo no puede ocupar más que un intervalo viejo: si la shell
        // estuvo trabada o suspendida, no llena el gráfico con un solo valor.
        closingMax = Math.max(1, Math.round(factor));
        closingCpu = true;
        closingNet = true;
        closingMemory = true;
        stat.reload();
        netdev.reload();
        meminfo.reload();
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

    // Carga de cada núcleo (0..1) y programa que más usa la CPU (su parte del
    // total, solo con carga alta). Se miden mientras `detailViewers` > 0.
    property int detailViewers: 0
    property list<real> cores: []
    property var previousCores: []
    property string topProcess: ""
    property real topShare: 0
    property int topWait: 0

    onDetailViewersChanged: if (detailViewers === 0) {
        cores = [];
        previousCores = [];
        topProcess = "";
        topWait = 0;
    }

    function parseCores(text: string): void {
        const next = text.split("\n").filter(l => /^cpu\d/.test(l)).map(line => {
            const fields = line.trim().split(/\s+/).slice(1).map(Number);
            return { idle: fields[3] + (fields[4] ?? 0), total: fields.reduce((a, b) => a + b, 0) };
        });
        // Al cambiar la cantidad (núcleo apagado) se empieza de nuevo.
        const comparable = previousCores.length === next.length;
        cores = next.map((c, i) => {
            const total = comparable ? c.total - previousCores[i].total : 0;
            return total > 0 ? Math.max(0, Math.min(1, 1 - (c.idle - previousCores[i].idle) / total)) : 0;
        });
        previousCores = next;
    }

    // Recorrer todos los procesos no es gratis: solo con carga alta, cada
    // tres muestras y nunca en modo gaming.
    function updateTop(): void {
        if (detailViewers === 0 || GameMode.active || cpu < 0.4) {
            topProcess = "";
            topWait = 0;
        } else if (cpu >= 0.5 && --topWait < 0 && !topScan.running) {
            topWait = 2;
            topScan.running = true;
        }
    }

    // Dos lecturas de /proc separadas por un segundo, sumadas por nombre. El
    // nombre del ejecutable es más claro que el del proceso ("firefox" en vez
    // de "Isolated Web Co").
    Process {
        id: topScan
        command: ["sh", "-c", `
            snap() { head -n1 /proc/stat; cat /proc/[0-9]*/stat 2>/dev/null; echo "$1"; }
            { snap ---; sleep 1; snap ---; } | awk '
                $0 == "---" { second = 1; next }
                $1 == "cpu" { t = 0; for (i = 2; i <= NF; i++) t += $i; span = t - span; next }
                { open = index($0, "("); close_ = match($0, /\\)[^)]*$/)
                  pid = $1; name = substr($0, open + 1, close_ - open - 1)
                  split(substr($0, close_ + 2), f, " "); ticks = f[12] + f[13]
                  if (!second) before[pid] = ticks
                  else if (pid in before) { d = ticks - before[pid]; sum[name] += d; if (d >= best[name]) { best[name] = d; id[name] = pid } } }
                END { for (n in sum) if (sum[n] > max) { max = sum[n]; top = n }
                      if (max > 0 && span > 0) print id[top], max / span, top }' | {
                read -r pid share name || exit 0
                exe=$(readlink "/proc/$pid/exe" 2>/dev/null); exe=\${exe% (deleted)}; exe=\${exe##*/}
                echo "$share \${exe:-$name}"; }`]
        stdout: SplitParser {
            onRead: line => {
                const cut = line.indexOf(" ");
                root.topShare = Math.min(1, Number(line.slice(0, cut)) || 0);
                root.topProcess = root.cpu >= 0.4 && root.detailViewers > 0 ? line.slice(cut + 1) : "";
            }
        }
    }

    property var previousCpu: null
    property var previousNet: null
    property real memoryTime: 0
    // La próxima lectura cierra el tramo al cambiar el intervalo.
    property bool closingCpu: false
    property bool closingNet: false
    property bool closingMemory: false
    property int closingMax: 1

    // Cuántos puntos anotar por el tramo desde la lectura anterior (hecha a
    // la hora `time`); -1 = ignorar esta lectura y conservar la base.
    // - Primera lectura, o el reloj del sistema se atrasó (NTP): 0 puntos y
    //   base nueva, para no quedar descartando muestras hasta alcanzarlo.
    // - Lectura normal: 1 punto; dos casi juntas (el Timer reiniciado lee
    //   otra vez enseguida): -1, en vez de anotar un 0 falso.
    // - Cierre de tramo: los puntos que ocupa en la escala nueva (puede ser
    //   0), sin pasar de un intervalo viejo (closingMax).
    function pointsSince(time: real, now: real, closing: bool): int {
        if (!time || now < time) return 0;
        const n = Math.round((now - time) / interval);
        if (closing) return Math.min(n, closingMax);
        return n === 0 ? -1 : 1;
    }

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

    function pushHistory(list: list<real>, value: real, count = 1): list<real> {
        const next = list.slice();
        for (let i = 0; i < count; i++) next.push(value);
        return next.slice(-historyLength);
    }

    function parseCpu(text: string): void {
        const fields = text.split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
        const idle = fields[3] + (fields[4] ?? 0);
        const total = fields.reduce((a, b) => a + b, 0);
        const now = Date.now();
        const points = pointsSince(previousCpu?.time ?? 0, now, closingCpu);
        closingCpu = false;
        if (points < 0) return;
        if (points > 0) {
            const dTotal = total - previousCpu.total;
            const dIdle = idle - previousCpu.idle;
            cpu = dTotal > 0 ? Math.max(0, Math.min(1, 1 - dIdle / dTotal)) : 0;
            cpuHistory = pushHistory(cpuHistory, cpu, points);
        }
        if (detailViewers > 0) parseCores(text);
        updateTop();
        previousCpu = { total, idle, time: now };
    }

    function parseMemory(text: string): void {
        const info = {};
        for (const line of text.split("\n")) {
            const match = line.match(/^(\w+):\s+(\d+)/);
            if (match) info[match[1]] = Number(match[2]) * 1024;
        }
        // Mismas reglas que CPU y red (también la primera lectura, que solo
        // marca la base), para que los gráficos vayan en fase. Se decide
        // antes de tocar los valores: una lectura ignorada no cambia lo que
        // se ve sin cambiar también el gráfico.
        const now = Date.now();
        const points = pointsSince(memoryTime, now, closingMemory);
        closingMemory = false;
        if (points < 0) return;
        memoryTotal = info.MemTotal ?? 0;
        memoryUsed = memoryTotal - (info.MemAvailable ?? 0);
        memory = memoryTotal > 0 ? memoryUsed / memoryTotal : 0;
        swapTotal = info.SwapTotal ?? 0;
        swapUsed = swapTotal - (info.SwapFree ?? 0);
        swap = swapTotal > 0 ? swapUsed / swapTotal : 0;
        if (points > 0) memoryHistory = pushHistory(memoryHistory, memory, points);
        memoryTime = now;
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
        const points = pointsSince(previousNet?.time ?? 0, now, closingNet);
        closingNet = false;
        if (points < 0) return;
        if (points > 0) {
            const seconds = (now - previousNet.time) / 1000;
            netDown = Math.max(0, (rx - previousNet.rx) / seconds);
            netUp = Math.max(0, (tx - previousNet.tx) / seconds);
            netDownHistory = pushHistory(netDownHistory, netDown, points);
            netUpHistory = pushHistory(netUpHistory, netUp, points);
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
