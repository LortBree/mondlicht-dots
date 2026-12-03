import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

FloatingWindow {
    id: win
    required property var shell
    required property var backend

    title: "Vitals"
    implicitWidth: 820
    implicitHeight: 540
    minimumSize: Qt.size(700, 460)
    color: "transparent"
    visible: true

    onClosed: win.shell.pulseOpen = false

    property int cpuPct: 0
    property var corePcts: []
    property real prevCpuTotal: 0
    property real prevCpuIdle: 0
    property var prevCoreTicks: []

    property real memUsedGb: 0
    property real memTotalGb: 0
    property int memPct: 0
    property real swapUsedGb: 0
    property real swapTotalGb: 0

    property int tempC: -1
    property real diskUsedGb: 0
    property real diskTotalGb: 0
    property int diskPct: 0
    property string loadAvg: "-"
    property string uptimeStr: "-"

    property var cpuHistory: []
    property var memHistory: []

    property var rawProcs: []
    property var filteredProcs: []
    property string sortKey: "cpu"
    property bool sortDesc: true
    property int confirmPid: -1

    readonly property bool hasBattery: Boolean(win.backend && win.backend.hasBattery)
    readonly property int batPct: hasBattery ? Number(win.backend.batPct) : -1
    readonly property bool batCharging: hasBattery && Boolean(win.backend.batCharging)
    readonly property real batWatts: (hasBattery && win.backend.batDev && win.backend.batDev.changeRate)
        ? Math.abs(Number(win.backend.batDev.changeRate))
        : 0

    function tempColor(c) {
        if (c < 0) return Theme.muted;
        if (c >= 85) return Theme.crit;
        if (c >= 70) return Theme.warn;
        return Theme.ok;
    }

    function pctColor(p) {
        if (p >= 90) return Theme.crit;
        if (p >= 75) return Theme.warn;
        return Theme.accent;
    }

    function pushHistory(arr, val) {
        const next = arr.slice();
        next.push(Math.max(0, Math.min(100, val)));
        while (next.length > 40) next.shift();
        return next;
    }

    function applyFilterAndSort() {
        const q = filterInput.text.trim().toLowerCase();
        const out = [];
        for (let i = 0; i < win.rawProcs.length; i++) {
            const p = win.rawProcs[i];
            if (!q || (p.name || "").toLowerCase().includes(q) || String(p.pid).includes(q)) {
                out.push(p);
            }
        }
        const k = win.sortKey;
        const dir = win.sortDesc ? -1 : 1;
        out.sort(function(a, b) {
            if (k === "name") {
                return a.name.toLowerCase().localeCompare(b.name.toLowerCase()) * dir;
            }
            return ((a[k] || 0) - (b[k] || 0)) * dir;
        });
        win.filteredProcs = out;
    }

    function toggleSort(key) {
        if (win.sortKey === key) {
            win.sortDesc = !win.sortDesc;
        } else {
            win.sortKey = key;
            win.sortDesc = (key === "cpu" || key === "mem");
        }
        win.applyFilterAndSort();
    }

    function handleSample(payload) {
        const wasFirst = (win.prevCpuTotal <= 0);
        if (Array.isArray(payload.cpu) && payload.cpu.length === 2) {
            const tot = payload.cpu[0];
            const idl = payload.cpu[1];
            if (win.prevCpuTotal > 0 && tot > win.prevCpuTotal) {
                const dt = tot - win.prevCpuTotal;
                const di = idl - win.prevCpuIdle;
                win.cpuPct = Math.max(0, Math.min(100, Math.round(((dt - di) / dt) * 100)));
                win.cpuHistory = win.pushHistory(win.cpuHistory, win.cpuPct);
            }
            win.prevCpuTotal = tot;
            win.prevCpuIdle = idl;
        }

        if (Array.isArray(payload.cores)) {
            const nextCores = [];
            for (let i = 0; i < payload.cores.length; i++) {
                const c = payload.cores[i];
                const prev = (i < win.prevCoreTicks.length) ? win.prevCoreTicks[i] : null;
                if (prev && c[0] > prev[0]) {
                    const dt = c[0] - prev[0];
                    const di = c[1] - prev[1];
                    nextCores.push(Math.max(0, Math.min(100, Math.round(((dt - di) / dt) * 100))));
                } else {
                    nextCores.push(0);
                }
            }
            win.prevCoreTicks = payload.cores;
            if (!wasFirst) win.corePcts = nextCores;
            else if (win.corePcts.length === 0) win.corePcts = nextCores;
        }

        win.memUsedGb = Number(payload.memUsedGb || 0);
        win.memTotalGb = Number(payload.memTotalGb || 0);
        win.memPct = Number(payload.memPct || 0);
        win.swapUsedGb = Number(payload.swapUsedGb || 0);
        win.swapTotalGb = Number(payload.swapTotalGb || 0);
        if (!wasFirst) {
            win.memHistory = win.pushHistory(win.memHistory, win.memPct);
        }

        win.tempC = (payload.tempC !== undefined && payload.tempC !== null) ? Number(payload.tempC) : -1;
        win.diskUsedGb = Number(payload.diskUsedGb || 0);
        win.diskTotalGb = Number(payload.diskTotalGb || 0);
        win.diskPct = Number(payload.diskPct || 0);
        win.loadAvg = String(payload.loadAvg || "-");
        win.uptimeStr = String(payload.uptimeStr || "-");

        if (Array.isArray(payload.procs)) {
            win.rawProcs = payload.procs;
            win.applyFilterAndSort();
        }

        if (wasFirst) {
            firstDeltaTimer.restart();
        } else {
            if (win.cpuHistory.length < 2) {
                sparkWarmupTimer.restart();
            }
            sparkCanvas.requestPaint();
        }
    }

    function pollNow() {
        if (!collectProc.running) {
            collectProc.running = true;
        }
    }

    Timer {
        id: pollTimer
        interval: 2000
        running: win.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: win.pollNow()
    }

    Timer {
        id: firstDeltaTimer
        interval: 180
        repeat: false
        onTriggered: win.pollNow()
    }

    Timer {
        id: sparkWarmupTimer
        interval: 450
        repeat: false
        onTriggered: win.pollNow()
    }

    Timer {
        id: confirmResetTimer
        interval: 3000
        repeat: false
        onTriggered: win.confirmPid = -1
    }

    Timer {
        id: postKillTimer
        interval: 350
        repeat: false
        onTriggered: win.pollNow()
    }

    Process {
        id: collectProc
        command: [
            "python3", "-c",
            `import glob, json, os, subprocess

def parse_cpu(parts):
    vals = [int(x) for x in parts[1:9]]
    while len(vals) < 8:
        vals.append(0)
    idle = vals[3] + vals[4]
    total = sum(vals)
    return [total, idle]

cpu = [0, 0]
cores = []
with open('/proc/stat') as f:
    for line in f:
        p = line.split()
        if not p:
            continue
        if p[0] == 'cpu':
            cpu = parse_cpu(p)
        elif p[0].startswith('cpu') and p[0][3:].isdigit():
            cores.append(parse_cpu(p))

mem = {}
with open('/proc/meminfo') as f:
    for line in f:
        k, v = line.split(':', 1)
        mem[k] = int(v.strip().split()[0])

mem_tot_kb = mem.get('MemTotal', 0)
mem_avail_kb = mem.get('MemAvailable', mem.get('MemFree', 0) + mem.get('Buffers', 0) + mem.get('Cached', 0))
mem_used_kb = max(0, mem_tot_kb - mem_avail_kb)
swap_tot_kb = mem.get('SwapTotal', 0)
swap_used_kb = max(0, swap_tot_kb - mem.get('SwapFree', 0))

gb = 1024.0 * 1024.0
mem_pct = round(mem_used_kb * 100 / mem_tot_kb) if mem_tot_kb > 0 else 0

temps = []
for tp in glob.glob('/sys/class/thermal/thermal_zone*/temp'):
    try:
        v = int(open(tp).read().strip()) / 1000.0
        if 0 < v < 150:
            temps.append(v)
    except Exception:
        pass
temp_c = round(max(temps)) if temps else -1

disk_used_gb, disk_tot_gb, disk_pct = 0.0, 0.0, 0
try:
    df_out = subprocess.check_output(['df', '-B1', '/'], text=True).splitlines()
    if len(df_out) >= 2:
        cols = df_out[1].split()
        tot_b = int(cols[1])
        used_b = int(cols[2])
        disk_tot_gb = round(tot_b / (1024**3), 1)
        disk_used_gb = round(used_b / (1024**3), 1)
        disk_pct = int(cols[4].rstrip('%'))
except Exception:
    pass

load_avg = '-'
try:
    la = open('/proc/loadavg').read().split()
    load_avg = ' '.join(la[:3])
except Exception:
    pass

uptime_str = '-'
try:
    up = int(float(open('/proc/uptime').read().split()[0]))
    h, m = divmod(up // 60, 60)
    d, h = divmod(h, 24)
    uptime_str = (f'{d}d {h}h' if d else (f'{h}h {m}m' if h else f'{m}m'))
except Exception:
    pass

procs = []
try:
    self_pid = os.getpid()
    ps_proc = subprocess.Popen(['ps', '-eo', 'pid=,comm=,pcpu=,pmem=', '--sort=-pcpu'], stdout=subprocess.PIPE, text=True)
    ps_out, _ = ps_proc.communicate(timeout=3)
    for line in ps_out.splitlines()[:45]:
        s = line.strip()
        if not s:
            continue
        left, pcpu_s, pmem_s = s.rsplit(None, 2)
        pid_s, name = left.split(None, 1)
        pid_i = int(pid_s)
        if pid_i == self_pid or pid_i == ps_proc.pid:
            continue
        procs.append({'pid': pid_i, 'name': name.strip(), 'cpu': float(pcpu_s), 'mem': float(pmem_s)})
except Exception:
    pass

print(json.dumps({
    'cpu': cpu,
    'cores': cores,
    'memUsedGb': round(mem_used_kb / gb, 1),
    'memTotalGb': round(mem_tot_kb / gb, 1),
    'memPct': mem_pct,
    'swapUsedGb': round(swap_used_kb / gb, 1),
    'swapTotalGb': round(swap_tot_kb / gb, 1),
    'tempC': temp_c,
    'diskUsedGb': disk_used_gb,
    'diskTotalGb': disk_tot_gb,
    'diskPct': disk_pct,
    'loadAvg': load_avg,
    'uptimeStr': uptime_str,
    'procs': procs
}))`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text.trim());
                    win.handleSample(data);
                } catch (e) {
                    // Ignore partial reads
                }
            }
        }
    }

    Connections {
        target: Theme
        function onIsLightChanged() { sparkCanvas.requestPaint(); }
        function onAccentChanged() { sparkCanvas.requestPaint(); }
        function onSecondaryChanged() { sparkCanvas.requestPaint(); }
    }

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.voidBg
        border.width: 1
        border.color: Theme.rim
        focus: true

        Keys.onEscapePressed: {
            if (filterInput.text.length > 0) filterInput.text = "";
            else win.shell.pulseOpen = false;
        }

        ColumnLayout {
            anchors { fill: parent; margins: 20 }
            spacing: 14

            // Clean Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: "Vitals"
                    color: Theme.text
                    font.family: Theme.fontSans
                    font.pixelSize: 16
                    font.weight: Font.Bold
                }

                Text {
                    text: "Load " + win.loadAvg + " · Uptime " + win.uptimeStr
                    color: Theme.muted
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    radius: 7
                    color: closeHov.hovered ? Theme.elevatedBg : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: Theme.muted
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                    }
                    HoverHandler { id: closeHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.shell.pulseOpen = false
                    }
                }
            }

            // 3 Unified Telemetry Summary Cards
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                // 1. CPU & Per-core Bars
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 94
                    radius: 12
                    color: Theme.glassBg
                    border.width: 1
                    border.color: Theme.rim

                    ColumnLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "CPU"
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Text {
                                text: win.tempC >= 0 ? (win.tempC + "°C") : ""
                                color: win.tempColor(win.tempC)
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }

                        Text {
                            text: win.cpuPct + "%"
                            color: Theme.text
                            font.family: Theme.fontMono
                            font.pixelSize: 21
                            font.weight: Font.Bold
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 16
                            spacing: 3
                            Repeater {
                                model: win.corePcts
                                Item {
                                    required property int modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Rectangle { anchors.fill: parent; radius: 2; color: Theme.trackBg }
                                    Rectangle {
                                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                        height: Math.max(2, Math.round(parent.height * Math.min(100, modelData) / 100))
                                        radius: 2
                                        color: modelData >= 85 ? Theme.crit : Theme.accent
                                    }
                                }
                            }
                        }
                    }
                }

                // 2. Memory & Swap
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 94
                    radius: 12
                    color: Theme.glassBg
                    border.width: 1
                    border.color: Theme.rim

                    ColumnLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Memory"
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Text {
                                text: win.memPct + "%"
                                color: Theme.secondary
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }

                        Text {
                            text: win.memUsedGb.toFixed(1) + " / " + win.memTotalGb.toFixed(1) + " GB"
                            color: Theme.text
                            font.family: Theme.fontMono
                            font.pixelSize: 17
                            font.weight: Font.Bold
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 4
                            radius: 2
                            color: Theme.trackBg
                            Rectangle {
                                width: Math.round(parent.width * Math.min(100, win.memPct) / 100)
                                height: parent.height
                                radius: 2
                                color: Theme.secondary
                            }
                        }

                        Text {
                            text: win.swapTotalGb > 0
                                ? ("Swap " + win.swapUsedGb.toFixed(1) + " / " + win.swapTotalGb.toFixed(1) + " GB")
                                : "No swap active"
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                        }
                    }
                }

                // 3. Storage & Power
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 94
                    radius: 12
                    color: Theme.glassBg
                    border.width: 1
                    border.color: Theme.rim

                    ColumnLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Storage"
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Text {
                                text: win.diskPct + "%"
                                color: win.pctColor(win.diskPct)
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }

                        Text {
                            text: win.diskUsedGb.toFixed(0) + " / " + win.diskTotalGb.toFixed(0) + " GB"
                            color: Theme.text
                            font.family: Theme.fontMono
                            font.pixelSize: 17
                            font.weight: Font.Bold
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 4
                            radius: 2
                            color: Theme.trackBg
                            Rectangle {
                                width: Math.round(parent.width * Math.min(100, win.diskPct) / 100)
                                height: parent.height
                                radius: 2
                                color: win.pctColor(win.diskPct)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: Math.max(0, win.diskTotalGb - win.diskUsedGb).toFixed(0) + " GB free"
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                Layout.fillWidth: true
                            }
                            Text {
                                visible: win.hasBattery
                                text: (win.batCharging ? "󰂄 " : "") + win.batPct + "%" + (win.batWatts >= 0.3 ? (" · " + win.batWatts.toFixed(1) + "W") : "")
                                color: win.batCharging ? Theme.ok : (win.batPct <= 20 ? Theme.crit : Theme.muted)
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }

            // Clean Dual-Line History Graph
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 98
                radius: 12
                color: Theme.glassBg
                border.width: 1
                border.color: Theme.rim

                ColumnLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14

                        RowLayout {
                            spacing: 5
                            Rectangle { Layout.preferredWidth: 7; Layout.preferredHeight: 7; radius: 3.5; color: Theme.accent }
                            Text { text: "CPU " + win.cpuPct + "%"; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.DemiBold }
                        }

                        RowLayout {
                            spacing: 5
                            Rectangle { Layout.preferredWidth: 7; Layout.preferredHeight: 7; radius: 3.5; color: Theme.secondary }
                            Text { text: "Memory " + win.memPct + "%"; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.DemiBold }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "80s window"
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                        }
                    }

                    Canvas {
                        id: sparkCanvas
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            const w = width;
                            const h = height;
                            if (w <= 4 || h <= 4) return;

                            ctx.lineWidth = 1;
                            ctx.strokeStyle = String(Theme.rim);
                            const mid = Math.round(h / 2);
                            ctx.beginPath();
                            ctx.moveTo(0, mid);
                            ctx.lineTo(w, mid);
                            ctx.stroke();

                            function drawSeries(arr, col) {
                                if (!arr || arr.length < 2) return;
                                const maxPts = 40;
                                const stepX = w / (maxPts - 1);
                                const offsetX = w - (arr.length - 1) * stepX;

                                ctx.beginPath();
                                for (let i = 0; i < arr.length; i++) {
                                    const px = offsetX + i * stepX;
                                    const py = (h - 2) - ((Math.max(0, Math.min(100, arr[i])) / 100.0) * (h - 4));
                                    if (i === 0) ctx.moveTo(px, py);
                                    else ctx.lineTo(px, py);
                                }
                                ctx.lineWidth = 2;
                                ctx.strokeStyle = String(col);
                                ctx.stroke();

                                ctx.lineTo(offsetX + (arr.length - 1) * stepX, h - 1);
                                ctx.lineTo(offsetX, h - 1);
                                ctx.closePath();
                                ctx.fillStyle = String(Qt.rgba(col.r, col.g, col.b, 0.14));
                                ctx.fill();
                            }

                            drawSeries(win.memHistory, Theme.secondary);
                            drawSeries(win.cpuHistory, Theme.accent);
                        }
                    }
                }
            }

            // Borderless Spacious Process Table
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                Layout.maximumHeight: 28
                spacing: 10

                Text {
                    text: "Processes (" + win.filteredProcs.length + ")"
                    color: Theme.text
                    font.family: Theme.fontSans
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.preferredWidth: 220
                    Layout.preferredHeight: 28
                    radius: 8
                    color: Theme.glassBg
                    border.width: 1
                    border.color: filterInput.activeFocus ? Theme.accent : Theme.rim

                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
                        spacing: 4
                        TextInput {
                            id: filterInput
                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.text
                            selectionColor: Theme.accentSoft
                            selectedTextColor: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            clip: true
                            onTextChanged: win.applyFilterAndSort()
                            Keys.onEscapePressed: {
                                if (text.length > 0) text = "";
                                else win.shell.pulseOpen = false;
                            }
                            Text {
                                visible: filterInput.text.length === 0
                                anchors { verticalCenter: parent.verticalCenter; left: parent.left }
                                text: "Filter process..."
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                            }
                        }
                        Text {
                            visible: filterInput.text.length > 0
                            text: "×"
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: filterInput.text = ""
                            }
                        }
                    }
                }
            }

            // Minimal Column Headers + 1px Hairline
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 22
                    Layout.maximumHeight: 22
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    spacing: 8

                    Repeater {
                        model: [
                            { key: "name", label: "Process", w: 0,  alignRight: false, fill: true  },
                            { key: "pid",  label: "PID",     w: 68, alignRight: true,  fill: false },
                            { key: "cpu",  label: "CPU %",   w: 72, alignRight: true,  fill: false },
                            { key: "mem",  label: "MEM %",   w: 72, alignRight: true,  fill: false }
                        ]
                        Item {
                            required property var modelData
                            readonly property bool active: win.sortKey === modelData.key
                            Layout.preferredWidth: modelData.w
                            Layout.fillWidth: modelData.fill
                            Layout.fillHeight: true
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: modelData.alignRight ? undefined : parent.left
                                anchors.right: modelData.alignRight ? parent.right : undefined
                                text: modelData.label + (active ? (win.sortDesc ? " ▼" : " ▲") : "")
                                color: active ? Theme.accent : Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.toggleSort(modelData.key)
                            }
                        }
                    }

                    Item { Layout.preferredWidth: 64; Layout.fillHeight: true }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.rim
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ListView {
                        id: procList
                        anchors.fill: parent
                        clip: true
                        spacing: 1
                        model: win.filteredProcs

                    delegate: Rectangle {
                        required property var modelData
                        readonly property int pidVal: Number(modelData.pid || 0)
                        readonly property bool canKill: pidVal > 1
                        readonly property bool isArmed: win.confirmPid === pidVal

                        width: procList.width
                        height: 30
                        radius: 7
                        color: rowHov.hovered ? Theme.glassBg : "transparent"

                        HoverHandler { id: rowHov }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name || ""
                                color: Theme.text
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.preferredWidth: 68
                                horizontalAlignment: Text.AlignRight
                                text: String(pidVal)
                                color: Theme.muted
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                            }

                            Text {
                                Layout.preferredWidth: 72
                                horizontalAlignment: Text.AlignRight
                                text: Number(modelData.cpu || 0).toFixed(1) + "%"
                                color: Number(modelData.cpu || 0) >= 50 ? Theme.crit : (Number(modelData.cpu || 0) >= 15 ? Theme.warn : Theme.text)
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Number(modelData.cpu || 0) >= 15 ? Font.DemiBold : Font.Normal
                            }

                            Text {
                                Layout.preferredWidth: 72
                                horizontalAlignment: Text.AlignRight
                                text: Number(modelData.mem || 0).toFixed(1) + "%"
                                color: Theme.secondary
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                            }

                            Item {
                                Layout.preferredWidth: 64
                                Layout.fillHeight: true

                                Rectangle {
                                    visible: canKill && (rowHov.hovered || isArmed)
                                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                    implicitWidth: endLbl.implicitWidth + 14
                                    height: 22
                                    radius: 6
                                    color: isArmed ? Theme.crit : (endHov.hovered ? Theme.dangerSoft : Theme.elevatedBg)
                                    border.width: 1
                                    border.color: (isArmed || endHov.hovered) ? Theme.crit : Theme.rim

                                    Text {
                                        id: endLbl
                                        anchors.centerIn: parent
                                        text: isArmed ? "Kill?" : "End"
                                        color: isArmed ? Theme.accentFg : (endHov.hovered ? Theme.crit : Theme.muted)
                                        font.family: Theme.fontSans
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                    }
                                    HoverHandler { id: endHov; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (!isArmed) {
                                                win.confirmPid = pidVal;
                                                confirmResetTimer.restart();
                                            } else {
                                                win.confirmPid = -1;
                                                confirmResetTimer.stop();
                                                Quickshell.execDetached(["kill", "-TERM", String(pidVal)]);
                                                postKillTimer.restart();
                                            }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
