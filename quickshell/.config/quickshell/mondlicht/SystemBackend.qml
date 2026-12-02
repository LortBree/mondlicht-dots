import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris

Item {
    id: root
    required property var shell

    // Re-expose shared Theme singleton for subcomponents
    readonly property var theme: Theme
    readonly property string homeDir: Quickshell.env("HOME")
    property bool activePoll: false

    // Core compositor & hardware state
    property bool blurOn: true
    property bool shadowOn: true
    property bool glowOn: true
    property bool animOn: true
    property int roundingPx: 6
    property int gapsPx: 5
    property var monitorsList: []
    property string displayMode: "extend"
    property bool hasBacklight: false
    property int brightPct: 80

    // Input & keyboard
    property bool naturalScroll: true
    property bool tapToClick: true
    property bool followMouse: true
    property real pointerSens: 0.0
    property string kbLayout: "us"
    property int kbRepeatRate: 25
    property int kbRepeatDelay: 600

    // NetworkManager state
    property bool wifiOn: true
    property bool airplaneOn: false
    property string wifiDev: ""
    property string wifiSsid: "Wi-Fi"
    property string netActiveSummary: "Checking..."
    property string netIp: "-"
    property string netGateway: "-"
    property string netDns: "-"
    property var wifiNetworks: []
    property var savedConnections: []
    property var vpnConnections: []
    property bool wifiScanning: false
    property string wifiBusyTarget: ""
    property string netStatusMsg: ""
    property bool netStatusError: false
    property bool hotspotActive: false
    property string hotspotSsid: "Mondlicht-AP"
    property string inspectedWifiUuid: ""
    property string inspectedWifiPass: ""

    // Bluetooth (Quickshell native BlueZ + helpers)
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btOn: btAdapter ? btAdapter.enabled : false
    property bool btShowUnnamed: false
    property string activeThemeMode: Theme.isLight ? "light" : "dark"
    readonly property string btSubtitle: {
        if (!btOn) return "Off";
        const devs = btDevicesList();
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].connected) return btCleanName(devs[i]) || devs[i].name || devs[i].deviceName || "Connected";
        }
        return "On";
    }

    // Audio (PipeWire + pactl card profiles)
    PwObjectTracker {
        objects: Pipewire.nodes.values
    }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property bool audioMuted: sink && sink.audio ? sink.audio.muted : false
    readonly property int audioPct: sink && sink.audio ? Math.round(sink.audio.volume * 100) : 0
    readonly property string audioLabel: sink ? (sink.description || sink.nickname || sink.name || "Speaker") : "No output"
    property var audioCards: []

    // Battery & Power
    readonly property var batDev: UPower.displayDevice
    readonly property bool hasBattery: batDev && batDev.ready && batDev.isLaptopBattery
    readonly property int batPct: hasBattery ? Math.round(batDev.percentage * 100) : -1
    readonly property bool batCharging: hasBattery && batDev.state === UPowerDeviceState.Charging
    property int idleDimSec: 240
    property int idleLockSec: 300
    property int idleDpmsSec: 360
    property int idleSuspendSec: 900

    // Storage & Cache
    property var storageMounts: []
    property string thumbCacheStr: "0 B"
    property string trashSizeStr: "0 B"
    property string sysStatusMsg: ""

    // Printers (CUPS)
    property var printersList: []
    property var discoveredPrinters: []
    property bool printerScanning: false
    property string printerStatusMsg: ""

    // Default Apps & Services
    property var defaultApps: []
    property var userServices: []
    property string appsStatusMsg: ""

    // Time, Language & Firewall
    property string hostName: "-"
    property string kernelVer: "-"
    property string hyprVer: "Hyprland"
    property string cpuName: "-"
    property string gpuName: "-"
    property string memTotal: "-"
    property string diskInfo: "-"
    property string uptimeStr: "-"
    property string timezone: "UTC"
    property bool ntpOn: true
    property string localeStr: "en_US.UTF-8"
    property var timezonesList: []
    property bool ufwInstalled: false
    property bool ufwActive: false
    property string ufwStatusText: ""
    property var ufwRules: []
    property string privacyStatusMsg: ""

    // Active MPRIS media player (prefer actively playing instance)
    readonly property var activePlayer: {
        const list = Mpris.players.values;
        if (!list || list.length === 0) return null;
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].playbackState === MprisPlaybackState.Playing) return list[i];
        }
        return list[0];
    }

    property bool savedBadge: false
    Timer {
        id: savedTimer
        interval: 1400
        onTriggered: root.savedBadge = false
    }

    function flashSaved() {
        root.savedBadge = true;
        savedTimer.restart();
    }

    function fmtDuration(secs) {
        if (!secs || secs <= 60) return "";
        const h = Math.floor(secs / 3600);
        const m = Math.round((secs % 3600) / 60);
        return h > 0 ? (h + "h " + m + "m") : (m + "m");
    }

    function fmtBatFooter() {
        if (root.batPct < 0) return "";
        const dev = root.batDev;
        const secs = root.batCharging ? (dev ? dev.timeToFull : 0) : (dev ? dev.timeToEmpty : 0);
        const dur = fmtDuration(secs);
        const rate = dev && dev.changeRate ? Math.abs(dev.changeRate) : 0;
        let out = (root.batCharging ? "󰂄 " : "󰁹 ") + root.batPct + "%";
        if (dur) out += " · " + dur;
        else if (root.batCharging) out += " · Charging";
        if (rate >= 0.5) out += " · " + rate.toFixed(1) + "W";
        return out;
    }

    // PipeWire helpers
    function nodesWhere(pred) {
        const out = [];
        const list = Pipewire.nodes.values;
        for (let i = 0; i < list.length; i++) {
            const n = list[i];
            if (n && n.ready && n.audio && pred(n)) out.push(n);
        }
        return out;
    }
    function outputDevices() { return nodesWhere(n => n.isSink && !n.isStream); }
    function inputDevices() { return nodesWhere(n => !n.isSink && !n.isStream && !(n.name || "").endsWith(".monitor")); }
    function appStreams() { return nodesWhere(n => n.isSink && n.isStream); }

    function sinkIconFor(node) {
        const tag = (((node && node.name) || "") + " " + ((node && node.description) || "")).toLowerCase();
        if (tag.includes("bluez")) return "󰂯";
        if (tag.includes("headphone") || tag.includes("headset")) return "󰋋";
        if (tag.includes("hdmi") || tag.includes("displayport")) return "󰡁";
        return "󰕾";
    }

    function setDefaultNode(id) {
        Quickshell.execDetached(["wpctl", "set-default", String(id)]);
    }
    function setNodeVolume(idOrTarget, pct) {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)));
        Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", String(idOrTarget), clamped + "%"]);
    }
    function toggleNodeMute(idOrTarget) {
        Quickshell.execDetached(["wpctl", "set-mute", String(idOrTarget), "toggle"]);
    }
    function setCardProfile(cardName, profileName) {
        Quickshell.execDetached(["pactl", "set-card-profile", cardName, profileName]);
        audioCardsDelay.restart();
    }

    // Bluetooth helpers
    function btIsMacName(s) {
        return /^([0-9A-Fa-f]{2}[:_-]){5}[0-9A-Fa-f]{2}$/.test((s || "").trim());
    }

    function btCleanName(dev) {
        if (!dev) return "";
        const dn = (dev.deviceName || "").trim();
        if (dn.length > 0 && !root.btIsMacName(dn)) return dn;
        const n = (dev.name || "").trim();
        if (n.length > 0 && !root.btIsMacName(n)) return n;
        return "";
    }

    function btTypeLabel(dev) {
        if (!dev) return "Bluetooth";
        const tag = ((dev.icon || "") + " " + (dev.name || "") + " " + (dev.deviceName || "")).toLowerCase();
        if (tag.includes("mouse")) return "Mouse";
        if (tag.includes("keyboard") || tag.includes("kbd")) return "Keyboard";
        if (tag.includes("headset") || tag.includes("headphone") || tag.includes("earbud") || tag.includes("airpod")) return "Headset";
        if (tag.includes("audio") || tag.includes("speaker") || tag.includes("soundbar")) return "Audio";
        if (tag.includes("phone") || tag.includes("iphone") || tag.includes("android") || tag.includes("galaxy")) return "Phone";
        if (tag.includes("gamepad") || tag.includes("joystick") || tag.includes("controller") || tag.includes("xbox") || tag.includes("dualsense")) return "Gamepad";
        return "Bluetooth";
    }

    function _btPeriphRank(dev) {
        const t = root.btTypeLabel(dev);
        return (t === "Mouse" || t === "Keyboard" || t === "Headset" || t === "Audio") ? 0 : 1;
    }

    function btDevicesList() {
        if (!btAdapter) return [];
        const raw = btAdapter.devices.values.filter(d => !!d);
        const list = root.btShowUnnamed
            ? raw
            : raw.filter(d => d.connected || d.paired || root.btCleanName(d).length > 0);
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.paired !== b.paired) return a.paired ? -1 : 1;
            const pa = root._btPeriphRank(a), pb = root._btPeriphRank(b);
            if (pa !== pb) return pa - pb;
            const na = root.btCleanName(a) || a.address || "";
            const nb = root.btCleanName(b) || b.address || "";
            return na.localeCompare(nb);
        });
        return list;
    }

    function btHiddenCount() {
        if (!btAdapter) return 0;
        let n = 0;
        const raw = btAdapter.devices.values;
        for (let i = 0; i < raw.length; i++) {
            const d = raw[i];
            if (d && !d.connected && !d.paired && root.btCleanName(d).length === 0) n++;
        }
        return n;
    }

    function btIconFor(dev) {
        const t = root.btTypeLabel(dev);
        if (t === "Headset") return "󰋋";
        if (t === "Audio") return "󰓃";
        if (t === "Mouse") return "󰍽";
        if (t === "Keyboard") return "󰌌";
        if (t === "Phone") return "󰏲";
        if (t === "Gamepad") return "󰊴";
        return "󰂯";
    }

    function switchTheme(mode) {
        const m = (mode === "light") ? "light" : "dark";
        Quickshell.execDetached([root.homeDir + "/.local/bin/set-theme", m]);
    }

    function wifiSignalIcon(sig) {
        if (sig >= 75) return "󰤨";
        if (sig >= 50) return "󰤥";
        if (sig >= 25) return "󰤢";
        return "󰤟";
    }

    // Compositor & Night Light actions
    function hyprEval(luaCode) {
        Quickshell.execDetached(["hyprctl", "eval", luaCode]);
    }

    function setBrightness(pct) {
        const clamped = Math.max(5, Math.min(100, Math.round(pct)));
        root.brightPct = clamped;
        Quickshell.execDetached(["brightnessctl", "set", clamped + "%"]);
    }

    function toggleNightLight() {
        root.shell.nightLightOn = !root.shell.nightLightOn;
        Quickshell.execDetached([root.homeDir + "/.local/bin/night-light"]);
    }

    function setNightLightTemp(tempK) {
        const clamped = Math.max(2500, Math.min(6500, Math.round(tempK / 100) * 100));
        root.shell.nightLightTemp = clamped;
        Quickshell.execDetached([root.homeDir + "/.local/bin/night-light", "--temp", String(clamped)]);
    }

    function toggleKeepAwake() {
        root.shell.keepAwakeOn = !root.shell.keepAwakeOn;
        const cmd = root.shell.keepAwakeOn
            ? "systemctl --user stop hypridle.service >/dev/null 2>&1 || pkill -x hypridle >/dev/null 2>&1 || true"
            : "systemctl --user start hypridle.service >/dev/null 2>&1 || pgrep -x hypridle >/dev/null 2>&1 || setsid -f hypridle </dev/null >/dev/null 2>&1";
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function toggleEcoMode() {
        const nextEco = !root.shell.ecoModeOn;
        root.shell.ecoModeOn = nextEco;
        root.blurOn = !nextEco;
        root.shadowOn = !nextEco;
        root.glowOn = !nextEco;
        const v = nextEco ? "false" : "true";
        root.hyprEval("hl.config({ decoration = { blur = { enabled = " + v + " }, shadow = { enabled = " + v + " }, glow = { enabled = " + v + " } } })");
        root.saveUserPrefs();
    }

    Timer {
        id: savePrefsDebounce
        interval: 220
        onTriggered: {
            Quickshell.execDetached([
                "python3", "-c",
                "import os,sys; p=os.path.expanduser('~/.config/hypr/user-prefs.lua'); os.makedirs(os.path.dirname(p),exist_ok=True); g,r,b,s,a,f,sn,ns,tc,kbl,kbr,kbd=sys.argv[1:13]; g=int(g); out=f'-- Auto-generated by Mondlicht Settings\\nhl.config({{\\n    general = {{ gaps_in = {g}, gaps_out = {g*2} }},\\n    decoration = {{\\n        rounding = {r},\\n        blur = {{ enabled = {b} }},\\n        shadow = {{ enabled = {s} }},\\n        glow = {{ enabled = {s} }},\\n    }},\\n    animations = {{ enabled = {a} }},\\n    input = {{\\n        kb_layout = {kbl!r},\\n        repeat_rate = {int(kbr)},\\n        repeat_delay = {int(kbd)},\\n        follow_mouse = {f},\\n        sensitivity = {sn},\\n        touchpad = {{ natural_scroll = {ns}, tap_to_click = {tc} }},\\n    }},\\n}})\\n'; open(p,'w').write(out)",
                String(root.gapsPx),
                String(root.roundingPx),
                root.blurOn ? "true" : "false",
                root.shadowOn ? "true" : "false",
                root.animOn ? "true" : "false",
                root.followMouse ? "1" : "2",
                root.pointerSens.toFixed(2),
                root.naturalScroll ? "true" : "false",
                root.tapToClick ? "true" : "false",
                root.kbLayout || "us",
                String(root.kbRepeatRate),
                String(root.kbRepeatDelay)
            ]);
            root.flashSaved();
        }
    }

    function saveUserPrefs() {
        savePrefsDebounce.restart();
    }

    function applyMonitorConfig(name, modeStr, posStr, scaleVal, transformInt, vrrBool) {
        const lua = "hl.monitor({ output = " + JSON.stringify(String(name)) +
            ", mode = " + JSON.stringify(String(modeStr)) +
            ", position = " + JSON.stringify(String(posStr)) +
            ", scale = " + Number(scaleVal) +
            ", transform = " + parseInt(transformInt, 10) +
            ", vrr = " + (vrrBool ? 1 : 0) + " })";
        root.hyprEval(lua);
        coreRefreshDelay.restart();
    }

    function applyDisplayMode(mode) {
        root.displayMode = mode;
        const mons = root.monitorsList || [];
        if (mons.length === 0) return;
        let intMon = null;
        let extMon = null;
        for (let i = 0; i < mons.length; i++) {
            const m = mons[i];
            if ((m.name || "").indexOf("eDP") === 0 && !intMon) intMon = m;
            else if (!extMon) extMon = m;
        }
        const primary = intMon || mons[0];
        const mSpec = m => m.width + "x" + m.height + "@" + Math.round(m.refreshRate || 60);
        if (mode === "extend") {
            let xOff = 0;
            for (let i = 0; i < mons.length; i++) {
                const m = mons[i];
                const sc = m.scale || 1;
                root.hyprEval("hl.monitor({ output = " + JSON.stringify(m.name) + ", disabled = false, mode = " + JSON.stringify(mSpec(m)) + ", position = '" + xOff + "x0', scale = " + sc + " })");
                xOff += Math.round(m.width / sc);
            }
        } else if (mode === "mirror" && extMon) {
            root.hyprEval("hl.monitor({ output = " + JSON.stringify(primary.name) + ", disabled = false, mode = 'preferred', position = 'auto', scale = " + (primary.scale || 1) + " })");
            root.hyprEval("hl.monitor({ output = " + JSON.stringify(extMon.name) + ", disabled = false, mode = 'preferred', position = 'auto', scale = 1, mirror = " + JSON.stringify(primary.name) + " })");
        } else if (mode === "primary" && extMon) {
            root.hyprEval("hl.monitor({ output = " + JSON.stringify(primary.name) + ", disabled = false, mode = " + JSON.stringify(mSpec(primary)) + ", position = '0x0', scale = " + (primary.scale || 1) + " })");
            root.hyprEval("hl.monitor({ output = " + JSON.stringify(extMon.name) + ", disabled = true })");
        } else if (mode === "external" && extMon) {
            root.hyprEval("hl.monitor({ output = " + JSON.stringify(extMon.name) + ", disabled = false, mode = " + JSON.stringify(mSpec(extMon)) + ", position = '0x0', scale = " + (extMon.scale || 1) + " })");
            root.hyprEval("hl.monitor({ output = " + JSON.stringify(primary.name) + ", disabled = true })");
        }
        coreRefreshDelay.restart();
    }

    function saveIdleConfig(dimSec, lockSec, dpmsSec, suspendSec) {
        idleActionProc.exec([
            "python3", "-c",
            "import os,sys; d,l,o,s=[int(x) for x in sys.argv[1:5]]; p=os.path.expanduser('~/.config/hypr/hypridle.conf'); os.makedirs(os.path.dirname(p),exist_ok=True); lines=['general {','    lock_cmd = pidof hyprlock || hyprlock','    before_sleep_cmd = loginctl lock-session','    after_sleep_cmd = hyprctl dispatch \\'hl.dsp.dpms({ action = \"on\" })\\'','}',''];\nif d>0: lines+=['listener {',f'    timeout = {d}','    on-timeout = brightnessctl -s set 15%','    on-resume = brightnessctl -r','}','']\nif l>0: lines+=['listener {',f'    timeout = {l}','    on-timeout = loginctl lock-session','}','']\nif o>0: lines+=['listener {',f'    timeout = {o}','    on-timeout = hyprctl dispatch \\'hl.dsp.dpms({ action = \"off\" })\\'','    on-resume = hyprctl dispatch \\'hl.dsp.dpms({ action = \"on\" })\\' && brightnessctl -r','}','']\nif s>0: lines+=['listener {',f'    timeout = {s}','    on-timeout = systemctl suspend','}','']\nopen(p,'w').write('\\n'.join(lines)+'\\n')",
            String(dimSec), String(lockSec), String(dpmsSec), String(suspendSec)
        ]);
    }

    // Core State Process (Hyprland + Hardware + Storage + Idle + Printers summary)
    Process {
        id: coreProc
        command: [
            "python3", "-c",
            `import json, os, re, shutil, subprocess
def out(cmd):
    try: return subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception: return ""
def jcmd(cmd):
    try: return json.loads(out(cmd))
    except Exception: return {}
temp_file = os.path.expanduser("~/.cache/night-light-temp")
nl_temp = 4200
if os.path.isfile(temp_file):
    try:
        t = int(open(temp_file).read().strip())
        if 2500 <= t <= 6500: nl_temp = t
    except Exception: pass
dim_s, lock_s, dpms_s, susp_s = 240, 300, 360, 900
idle_p = os.path.expanduser("~/.config/hypr/hypridle.conf")
if os.path.isfile(idle_p):
    txt = open(idle_p).read()
    for blk in re.findall(r"listener\\s*\\{([^}]*)\\}", txt, re.S):
        tm = re.search(r"timeout\\s*=\\s*(\\d+)", blk)
        if not tm: continue
        sec = int(tm.group(1))
        if "brightnessctl" in blk and "dpms" not in blk: dim_s = sec
        elif "lock-session" in blk: lock_s = sec
        elif "dpms" in blk: dpms_s = sec
        elif "suspend" in blk: susp_s = sec
mounts = []
for line in out(["df", "-P", "-h", "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "overlay"]).splitlines()[1:]:
    p = line.split()
    if len(p) >= 6:
        try: pct = int(p[4].rstrip("%"))
        except Exception: pct = 0
        mounts.append({"fs": p[0], "size": p[1], "used": p[2], "avail": p[3], "pct": pct, "mount": " ".join(p[5:])})
gpu = out(["sh", "-c", "lspci 2>/dev/null | awk -F': ' '/VGA|3D|Display/{print $2; exit}'"])
kb_raw = jcmd(["hyprctl", "-j", "getoption", "input:kb_layout"]).get("str", "us")
data = {
    "blur": jcmd(["hyprctl", "-j", "getoption", "decoration:blur:enabled"]).get("bool", True),
    "shadow": jcmd(["hyprctl", "-j", "getoption", "decoration:shadow:enabled"]).get("bool", True),
    "glow": jcmd(["hyprctl", "-j", "getoption", "decoration:glow:enabled"]).get("bool", True),
    "anim": jcmd(["hyprctl", "-j", "getoption", "animations:enabled"]).get("bool", True),
    "rounding": jcmd(["hyprctl", "-j", "getoption", "decoration:rounding"]).get("int", 6),
    "gaps_in": jcmd(["hyprctl", "-j", "getoption", "general:gaps_in"]).get("css", "5").split()[0],
    "nat_scroll": jcmd(["hyprctl", "-j", "getoption", "input:touchpad:natural_scroll"]).get("bool", True),
    "tap": jcmd(["hyprctl", "-j", "getoption", "input:touchpad:tap_to_click"]).get("bool", True),
    "follow": jcmd(["hyprctl", "-j", "getoption", "input:follow_mouse"]).get("int", 1) == 1,
    "sens": jcmd(["hyprctl", "-j", "getoption", "input:sensitivity"]).get("float", 0.0),
    "kb_layout": kb_raw or "us",
    "kb_rate": jcmd(["hyprctl", "-j", "getoption", "input:repeat_rate"]).get("int", 25),
    "kb_delay": jcmd(["hyprctl", "-j", "getoption", "input:repeat_delay"]).get("int", 600),
    "monitors": jcmd(["hyprctl", "-j", "monitors"]) if shutil.which("hyprctl") else [],
    "night": bool(out(["pgrep", "-x", "hyprsunset"])),
    "nl_temp": nl_temp,
    "awake": not bool(out(["pgrep", "-x", "hypridle"])),
    "rec": bool(out(["pgrep", "-x", "wf-recorder"])),
    "bright": out(["brightnessctl", "-m"]).split(",")[3].rstrip("%") if len(out(["brightnessctl", "-m"]).split(",")) >= 4 else "",
    "dim_s": dim_s, "lock_s": lock_s, "dpms_s": dpms_s, "susp_s": susp_s,
    "mounts": mounts,
    "thumb_sz": (out(["du", "-sh", os.path.expanduser("~/.cache/thumbnails")]).split()[0] if os.path.isdir(os.path.expanduser("~/.cache/thumbnails")) else "0 B"),
    "trash_sz": (out(["du", "-sh", os.path.expanduser("~/.local/share/Trash/files")]).split()[0] if os.path.isdir(os.path.expanduser("~/.local/share/Trash/files")) else "0 B"),
    "host": out(["hostname"]),
    "kernel": out(["uname", "-r"]),
    "hypr": jcmd(["hyprctl", "version", "-j"]).get("tag", "Hyprland") if shutil.which("hyprctl") else "Hyprland",
    "cpu": next((ln.split(":", 1)[1].strip() for ln in open("/proc/cpuinfo") if ln.startswith("model name")), "-") if os.path.isfile("/proc/cpuinfo") else "-",
    "gpu": gpu or "-",
    "mem": " / ".join(out(["free", "-h"]).splitlines()[1].split()[1:3][::-1]) if len(out(["free", "-h"]).splitlines()) > 1 else "-",
    "disk": (lambda p: f"{p[2]} / {p[1]} ({p[4]})" if len(p) >= 5 else "-")(out(["df", "-h", "/"]).splitlines()[-1].split()),
    "uptime": out(["uptime", "-p"]).replace("up ", "", 1),
}
print(json.dumps(data))`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.blurOn = !!d.blur;
                    root.shadowOn = !!d.shadow;
                    root.glowOn = !!d.glow;
                    root.animOn = !!d.anim;
                    root.shell.ecoModeOn = (!root.blurOn && !root.shadowOn);
                    root.roundingPx = parseInt(d.rounding, 10) || 0;
                    root.gapsPx = parseInt(d.gaps_in, 10) || 0;
                    root.naturalScroll = !!d.nat_scroll;
                    root.tapToClick = !!d.tap;
                    root.followMouse = !!d.follow;
                    root.pointerSens = Number(d.sens) || 0;
                    root.kbLayout = d.kb_layout || "us";
                    root.kbRepeatRate = parseInt(d.kb_rate, 10) || 25;
                    root.kbRepeatDelay = parseInt(d.kb_delay, 10) || 600;
                    root.monitorsList = Array.isArray(d.monitors) ? d.monitors : [];
                    root.shell.nightLightOn = !!d.night;
                    root.shell.nightLightTemp = parseInt(d.nl_temp, 10) || 4200;
                    root.shell.keepAwakeOn = !!d.awake;
                    root.shell.recordingOn = !!d.rec;
                    const b = parseInt(d.bright, 10);
                    root.hasBacklight = !isNaN(b);
                    if (!isNaN(b)) root.brightPct = b;
                    root.idleDimSec = parseInt(d.dim_s, 10) || 0;
                    root.idleLockSec = parseInt(d.lock_s, 10) || 0;
                    root.idleDpmsSec = parseInt(d.dpms_s, 10) || 0;
                    root.idleSuspendSec = parseInt(d.susp_s, 10) || 0;
                    root.storageMounts = Array.isArray(d.mounts) ? d.mounts : [];
                    root.thumbCacheStr = d.thumb_sz || "0 B";
                    root.trashSizeStr = d.trash_sz || "0 B";
                    root.hostName = d.host || "-";
                    root.kernelVer = d.kernel || "-";
                    root.hyprVer = d.hypr || "Hyprland";
                    root.cpuName = d.cpu || "-";
                    root.gpuName = d.gpu || "-";
                    root.memTotal = d.mem || "-";
                    root.diskInfo = d.disk || "-";
                    root.uptimeStr = d.uptime || "-";
                } catch (e) {}
            }
        }
    }

    Process {
        id: idleActionProc
        onExited: function(code) {
            if (code === 0) {
                if (!root.shell.keepAwakeOn) {
                    Quickshell.execDetached(["systemctl", "--user", "restart", "hypridle.service"]);
                }
                root.flashSaved();
                coreProc.running = true;
            }
        }
    }

    function cleanThumbnails() {
        cacheCleanProc.exec(["sh", "-c", "rm -rf \"${HOME}/.cache/thumbnails\"/* && mkdir -p \"${HOME}/.cache/thumbnails\""]);
    }
    function emptyTrash() {
        cacheCleanProc.exec(["sh", "-c", "rm -rf \"${HOME}/.local/share/Trash/files\"/* \"${HOME}/.local/share/Trash/info\"/*"]);
    }
    Process {
        id: cacheCleanProc
        onExited: {
            root.sysStatusMsg = "Cleaned storage cache";
            coreProc.running = true;
        }
    }

    // NetworkManager backend (Wi-Fi + Saved + Static IP/DNS + VPN + Hotspot + Airplane)
    Process {
        id: netStateProc
        command: [
            "python3", "-c",
            `import json, subprocess
def out(cmd):
    try: return subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception: return ""
def split_terse(line):
    return [p.replace(chr(1), ":") for p in line.replace(chr(92) + ":", chr(1)).split(":")]
wifi_en = out(["nmcli", "radio", "wifi"]) == "enabled"
wwan_en = out(["nmcli", "radio", "wwan"]) == "enabled"
rf_lines = out(["rfkill", "-n", "-o", "SOFT", "list", "wifi"]).splitlines()
rf_soft = rf_lines[0].strip() if rf_lines else ""
airplane = (not wifi_en) and (not wwan_en) and (rf_soft == "blocked")
wifi_dev = ""
for ln in out(["nmcli", "-t", "-f", "DEVICE,TYPE", "dev"]).splitlines():
    p = split_terse(ln)
    if len(p) >= 2 and p[1] == "wifi":
        wifi_dev = p[0]; break
act_lines = out(["nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show", "--active"]).splitlines()
active_line = act_lines[0] if act_lines else ""
ip_line = "|"
try:
    rt = json.loads(out(["ip", "-j", "-4", "route", "get", "1.1.1.1"]) or "[]")
    if rt and isinstance(rt, list):
        ip_line = (rt[0].get("prefsrc", "") or "") + "|" + (rt[0].get("gateway", "") or "")
except Exception:
    pass
dns = ""
try:
    for rln in open("/etc/resolv.conf"):
        s = rln.strip().split()
        if len(s) >= 2 and s[0] == "nameserver":
            dns = s[1]; break
except Exception:
    pass
saved = []
vpns = []
hotspot_on = False
hotspot_ssid = "Mondlicht-AP"
for ln in out(["nmcli", "-t", "-f", "UUID,NAME,TYPE,DEVICE,AUTOCONNECT", "connection", "show"]).splitlines():
    p = split_terse(ln)
    if len(p) < 5: continue
    uuid, name, ctype, dev, auto_c = p[0], p[1], p[2], p[3], (p[4] == "yes")
    is_act = len(dev) > 0
    if name == "Hotspot" or (ctype == "802-11-wireless" and dev and "ap" in out(["nmcli", "-g", "802-11-wireless.mode", "connection", "show", "uuid", uuid])):
        if is_act: hotspot_on = True
        hs_s = out(["nmcli", "-g", "802-11-wireless.ssid", "connection", "show", "uuid", uuid])
        if hs_s: hotspot_ssid = hs_s
    if ctype in ("vpn", "wireguard"):
        vpns.append({"uuid": uuid, "name": name, "type": ctype, "device": dev, "active": is_act, "autoconnect": auto_c})
        continue
    if ctype not in ("802-11-wireless", "802-3-ethernet"):
        continue
    raw = out(["nmcli", "-g", "ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns,connection.metered", "connection", "show", "uuid", uuid]).splitlines()
    while len(raw) < 5: raw.append("")
    saved.append({
        "uuid": uuid, "name": name, "type": ctype, "device": dev,
        "active": is_act, "autoconnect": auto_c,
        "ipv4Method": raw[0] or "auto", "ipv4Addr": raw[1] or "", "ipv4Gw": raw[2] or "",
        "ipv4Dns": raw[3] or "", "metered": raw[4] or "unknown"
    })
saved_wifi_names = {c["name"] for c in saved if c["type"] == "802-11-wireless"}
by_ssid = {}
active_ssid = ""
for ln in out(["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]).splitlines():
    p = split_terse(ln)
    if len(p) < 4: continue
    act = (p[0] == "*")
    sec = p[-1]
    try: sig = int(p[-2])
    except Exception: sig = 0
    ssid = ":".join(p[1:-2])
    if not ssid: continue
    if act: active_ssid = ssid
    prev = by_ssid.get(ssid)
    if (not prev) or act or ((not prev["active"]) and sig > prev["signal"]):
        by_ssid[ssid] = {
            "ssid": ssid, "active": act, "saved": ssid in saved_wifi_names,
            "signal": sig, "security": sec, "secured": bool(sec and sec != "--")
        }
nets = sorted(by_ssid.values(), key=lambda x: (not x["active"], not x["saved"], -x["signal"]))
print(json.dumps({
    "wifi_en": wifi_en, "airplane": airplane, "wifi_dev": wifi_dev,
    "active_ssid": active_ssid, "active_line": active_line,
    "ip": ip_line, "dns": dns, "nets": nets, "saved": saved, "vpns": vpns,
    "hotspot_on": hotspot_on, "hotspot_ssid": hotspot_ssid
}))`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.wifiOn = !!d.wifi_en;
                    root.airplaneOn = !!d.airplane;
                    root.wifiDev = d.wifi_dev || "";
                    root.wifiSsid = d.active_ssid ? d.active_ssid : (root.wifiOn ? "Disconnected" : "Off");
                    root.netActiveSummary = d.active_line ? d.active_line.replace(/:/g, " · ") : "Disconnected";
                    const ipP = (d.ip || "").split("|");
                    root.netIp = ipP[0] || "-";
                    root.netGateway = ipP[1] || "-";
                    root.netDns = d.dns || "-";
                    root.wifiNetworks = Array.isArray(d.nets) ? d.nets : [];
                    root.savedConnections = Array.isArray(d.saved) ? d.saved : [];
                    root.vpnConnections = Array.isArray(d.vpns) ? d.vpns : [];
                    root.hotspotActive = !!d.hotspot_on;
                    if (d.hotspot_ssid) root.hotspotSsid = d.hotspot_ssid;
                } catch (e) {}
            }
        }
    }

    Process {
        id: wifiRescanProc
        command: ["nmcli", "dev", "wifi", "rescan"]
        onExited: {
            root.wifiScanning = false;
            netStateProc.running = true;
        }
    }

    Process {
        id: netActionProc
        property string errOut: ""
        property bool doUpAfter: false
        property string upUuid: ""
        stderr: StdioCollector { onStreamFinished: netActionProc.errOut = text.trim() }
        onExited: function(code) {
            const wasUpUuid = netActionProc.upUuid;
            const followUp = netActionProc.doUpAfter;
            netActionProc.doUpAfter = false;
            netActionProc.upUuid = "";
            if (code === 0 && followUp && wasUpUuid.length > 0) {
                netActionProc.exec(["nmcli", "connection", "up", "uuid", wasUpUuid]);
                return;
            }
            root.wifiBusyTarget = "";
            if (code === 0) {
                root.netStatusMsg = "Network updated";
                root.netStatusError = false;
            } else {
                const detail = netActionProc.errOut.split("\n")[0] || "Network operation failed";
                root.netStatusMsg = detail.replace(/^Error:\s*/i, "");
                root.netStatusError = true;
            }
            netActionProc.errOut = "";
            netStateProc.running = true;
        }
    }

    Process {
        id: wifiPassReadProc
        property string targetUuid: ""
        stdout: StdioCollector {
            onStreamFinished: {
                root.inspectedWifiUuid = wifiPassReadProc.targetUuid;
                root.inspectedWifiPass = text.trim() || "(no password / keyring locked)";
            }
        }
    }

    function runNetAction(target, argv, label, upUuidAfter) {
        if (netActionProc.running) return;
        root.wifiBusyTarget = target;
        root.netStatusMsg = label;
        root.netStatusError = false;
        netActionProc.doUpAfter = !!upUuidAfter;
        netActionProc.upUuid = upUuidAfter || "";
        netActionProc.exec(argv);
    }

    function rescanWifi() {
        if (root.wifiOn && !wifiRescanProc.running) {
            root.wifiScanning = true;
            wifiRescanProc.running = true;
        }
    }
    function setWifiEnabled(on) {
        root.wifiOn = on;
        root.wifiSsid = on ? "Connecting..." : "Off";
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
        netRefreshDelay.restart();
    }
    function setAirplaneMode(on) {
        root.airplaneOn = on;
        Quickshell.execDetached(["nmcli", "radio", "all", on ? "off" : "on"]);
        if (root.btAdapter) root.btAdapter.enabled = !on;
        netRefreshDelay.restart();
    }
    function connectWifi(ssid, password, hidden) {
        const argv = ["nmcli", "dev", "wifi", "connect", ssid];
        if (password && password.length > 0) argv.push("password", password);
        if (hidden) argv.push("hidden", "yes");
        runNetAction(ssid, argv, "Connecting to " + ssid + "...");
    }
    function connectSaved(uuid, label) {
        runNetAction(uuid, ["nmcli", "connection", "up", "uuid", uuid], "Connecting " + (label || "") + "...");
    }
    function disconnectConn(uuid, label) {
        runNetAction(uuid, ["nmcli", "connection", "down", "uuid", uuid], "Disconnecting " + (label || "") + "...");
    }
    function forgetConn(uuid, label) {
        runNetAction(uuid, ["nmcli", "connection", "delete", "uuid", uuid], "Removed " + (label || "profile"));
    }
    function setConnProp(uuid, key, val) {
        runNetAction(uuid, ["nmcli", "connection", "modify", "uuid", uuid, key, val], "Updated " + key);
    }
    function applyIpv4Dns(uuid, method, ipCidr, gw, dns) {
        const argv = ["nmcli", "connection", "modify", "uuid", uuid];
        if (method === "manual") {
            argv.push("ipv4.method", "manual", "ipv4.addresses", ipCidr);
            if (gw && gw.length > 0) argv.push("ipv4.gateway", gw);
            else argv.push("ipv4.gateway", "");
            if (dns && dns.length > 0) argv.push("ipv4.dns", dns, "ipv4.ignore-auto-dns", "yes");
            else argv.push("ipv4.dns", "", "ipv4.ignore-auto-dns", "no");
        } else {
            argv.push("ipv4.method", "auto", "ipv4.addresses", "", "ipv4.gateway", "");
            if (dns && dns.length > 0) argv.push("ipv4.dns", dns, "ipv4.ignore-auto-dns", "yes");
            else argv.push("ipv4.dns", "", "ipv4.ignore-auto-dns", "no");
        }
        runNetAction(uuid, argv, "Applying IPv4 / DNS...", uuid);
    }
    function inspectWifiPassword(uuid) {
        wifiPassReadProc.targetUuid = uuid;
        wifiPassReadProc.exec(["nmcli", "-s", "-g", "802-11-wireless-security.psk", "connection", "show", "uuid", uuid]);
    }
    function importVpn(vpnType, filePath) {
        runNetAction("vpn", ["nmcli", "connection", "import", "type", vpnType, "file", filePath], "Importing VPN profile...");
    }
    function toggleHotspot(ssid, pass) {
        if (root.hotspotActive) {
            runNetAction("hotspot", ["nmcli", "connection", "down", "Hotspot"], "Stopping hotspot...");
            return;
        }
        const argv = ["nmcli", "dev", "wifi", "hotspot"];
        if (root.wifiDev) argv.push("ifname", root.wifiDev);
        argv.push("ssid", ssid || "Mondlicht-AP", "password", pass || "mondlicht123");
        runNetAction("hotspot", argv, "Starting Wi-Fi hotspot...");
    }

    // Audio Cards JSON (A2DP / HFP profiles)
    Process {
        id: audioCardsProc
        command: ["pactl", "-f", "json", "list", "cards"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const raw = JSON.parse(text);
                    const out = [];
                    for (let i = 0; i < raw.length; i++) {
                        const c = raw[i];
                        const pObj = c.profiles || {};
                        const pList = [];
                        const keys = Object.keys(pObj);
                        for (let j = 0; j < keys.length; j++) {
                            const k = keys[j];
                            const v = pObj[k];
                            if (v && v.available !== false) {
                                pList.push({ name: k, desc: v.description || k });
                            }
                        }
                        if (pList.length > 1) {
                            const props = c.properties || {};
                            out.push({
                                name: c.name,
                                desc: props["device.description"] || props["device.product.name"] || c.name,
                                activeProfile: c.active_profile || "",
                                profiles: pList
                            });
                        }
                    }
                    root.audioCards = out;
                } catch (e) { root.audioCards = []; }
            }
        }
    }

    // CUPS Printers
    Process {
        id: printersProc
        command: [
            "python3", "-c",
            `import json, re, subprocess
def out(cmd):
    try: return subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception: return ""
def_p = out(["lpstat", "-d"]).replace("system default destination:", "").strip()
plist = []
for ln in out(["lpstat", "-p"]).splitlines():
    m = re.match(r"printer\\s+(\\S+)\\s+(.+)", ln)
    if m:
        plist.append({"name": m.group(1), "state": m.group(2), "isDefault": m.group(1) == def_p})
print(json.dumps(plist))`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.printersList = JSON.parse(text); } catch (e) { root.printersList = []; }
            }
        }
    }

    Process {
        id: printerScanProc
        command: ["lpinfo", "-v"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.printerScanning = false;
                const lines = text.trim().split("\n");
                const out = [];
                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].trim().split(/\s+/);
                    if (parts.length >= 2 && parts[1].indexOf(":") > 0) {
                        out.push({ proto: parts[0], uri: parts[1] });
                    }
                }
                root.discoveredPrinters = out;
                if (out.length === 0) root.printerStatusMsg = "No auto-discovered URIs found; enter IPP URL manually below.";
            }
        }
        onExited: root.printerScanning = false
    }

    Process {
        id: printerCmdProc
        onExited: function(code) {
            root.printerStatusMsg = code === 0 ? "Printer updated" : "Printer action cancelled or failed";
            printersProc.running = true;
        }
    }

    function discoverPrinters() {
        if (!printerScanProc.running) {
            root.printerScanning = true;
            root.printerStatusMsg = "";
            printerScanProc.running = true;
        }
    }
    function setDefaultPrinter(name) {
        printerCmdProc.exec(["lpoptions", "-d", name]);
    }
    function cancelPrinterJobs(name) {
        printerCmdProc.exec(["cancel", "-a", name]);
    }
    function addPrinter(rawName, uri) {
        const clean = (rawName || "").replace(/[^A-Za-z0-9_-]/g, "");
        if (!clean || !uri) return;
        printerCmdProc.exec(["pkexec", "lpadmin", "-p", clean, "-E", "-v", uri, "-m", "everywhere"]);
    }

    // Default Apps & systemd --user services
    Process {
        id: appsServicesProc
        command: [
            "python3", "-c",
            `import configparser, glob, json, os, subprocess
def out(cmd):
    try: return subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception: return ""
roles = [
    ("browser", "Web Browser", "x-scheme-handler/https", ["x-scheme-handler/https", "text/html"]),
    ("files", "File Manager", "inode/directory", ["inode/directory"]),
    ("image", "Image Viewer", "image/png", ["image/png", "image/jpeg"]),
    ("pdf", "PDF Reader", "application/pdf", ["application/pdf"]),
    ("video", "Video Player", "video/mp4", ["video/mp4", "video/x-matroska"]),
    ("editor", "Text Editor", "text/plain", ["text/plain"]),
]
desktops = {}
for d in [os.path.expanduser("~/.local/share/applications"), "/usr/share/applications"]:
    for fp in glob.glob(os.path.join(d, "*.desktop")):
        bn = os.path.basename(fp)
        if bn in desktops: continue
        cp = configparser.ConfigParser(interpolation=None)
        try:
            cp.read(fp, encoding="utf-8")
            if cp.has_section("Desktop Entry") and not cp.getboolean("Desktop Entry", "NoDisplay", fallback=False):
                desktops[bn] = {
                    "id": bn,
                    "name": cp.get("Desktop Entry", "Name", fallback=bn),
                    "mimes": set(m for m in cp.get("Desktop Entry", "MimeType", fallback="").split(";") if m)
                }
        except Exception: pass
app_out = []
for key, label, mime, match_mimes in roles:
    cur = out(["xdg-mime", "query", "default", mime])
    choices = []
    for bn, info in desktops.items():
        if any(m in info["mimes"] for m in match_mimes):
            choices.append({"id": bn, "name": info["name"]})
    choices.sort(key=lambda x: x["name"].lower())
    app_out.append({"role": key, "label": label, "mime": mime, "current": cur, "choices": choices[:8]})
svcs = [
    ("hypridle.service", "Idle & Auto-Lock", "Screen dim, lock and sleep timer"),
    ("mondlicht-udiskie.service", "USB Auto-Mount", "Automount removable drives via udiskie"),
    ("mondlicht-playerctld.service", "Media Daemon", "Track active MPRIS media players"),
    ("mondlicht-cliphist-text.service", "Clipboard Text History", "Store copied text for Cmd+Shift+V"),
    ("mondlicht-cliphist-image.service", "Clipboard Image History", "Store copied images for Cmd+Shift+V"),
    ("mondlicht-polkit.service", "Polkit Auth Agent", "GUI password dialog for admin tasks"),
]
svc_out = []
for unit, label, desc in svcs:
    act = out(["systemctl", "--user", "is-active", unit]) == "active"
    en = out(["systemctl", "--user", "is-enabled", unit]) == "enabled"
    svc_out.append({"unit": unit, "label": label, "desc": desc, "active": act, "enabled": en})
print(json.dumps({"apps": app_out, "services": svc_out}))`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.defaultApps = d.apps || [];
                    root.userServices = d.services || [];
                } catch (e) {}
            }
        }
    }

    function setDefaultApp(mime, desktopId) {
        appsCmdProc.exec(["xdg-mime", "default", desktopId, mime]);
    }
    function toggleUserService(unit, turnOn) {
        const action = turnOn ? "enable" : "disable";
        const stateCmd = turnOn ? "start" : "stop";
        appsCmdProc.exec(["sh", "-c", "systemctl --user \"$1\" --now \"$2\" || systemctl --user \"$3\" \"$2\"", "sh", action, unit, stateCmd]);
    }
    Process {
        id: appsCmdProc
        onExited: {
            root.appsStatusMsg = "Updated";
            appsServicesProc.running = true;
        }
    }

    // Time, Language & Firewall
    Process {
        id: timeLangProc
        command: [
            "python3", "-c",
            `import json, subprocess
def out(cmd):
    try: return subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception: return ""
tz = out(["timedatectl", "show", "-p", "Timezone", "--value"]) or "UTC"
ntp = out(["timedatectl", "show", "-p", "NTP", "--value"]) == "yes"
loc = out(["sh", "-c", "localectl status 2>/dev/null | awk -F= '/LANG=/{print $2; exit}'"]) or "en_US.UTF-8"
tzs = out(["timedatectl", "list-timezones"]).splitlines()
print(json.dumps({"tz": tz, "ntp": ntp, "locale": loc, "tzs": tzs}))`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.timezone = d.tz || "UTC";
                    root.ntpOn = !!d.ntp;
                    root.localeStr = d.locale || "en_US.UTF-8";
                    root.timezonesList = Array.isArray(d.tzs) ? d.tzs : [];
                } catch (e) {}
            }
        }
    }

    function setNtp(on) {
        timeCmdProc.exec(["pkexec", "timedatectl", "set-ntp", on ? "true" : "false"]);
    }
    function setTimezone(tz) {
        if (!tz) return;
        timeCmdProc.exec(["pkexec", "timedatectl", "set-timezone", tz]);
    }
    function setKbConfig(layout, rate, delay) {
        root.kbLayout = layout;
        root.kbRepeatRate = rate;
        root.kbRepeatDelay = delay;
        root.hyprEval("hl.config({ input = { kb_layout = " + JSON.stringify(layout) + ", repeat_rate = " + parseInt(rate, 10) + ", repeat_delay = " + parseInt(delay, 10) + " } })");
        root.saveUserPrefs();
    }
    Process {
        id: timeCmdProc
        onExited: timeLangProc.running = true
    }

    // UFW Firewall
    Process {
        id: ufwProc
        command: [
            "python3", "-c",
            `import json, shutil, subprocess
has = bool(shutil.which("ufw"))
act = False
rules = []
st_txt = "ufw not installed"
if has:
    try:
        out = subprocess.check_output(["systemctl", "is-active", "ufw.service"], text=True, stderr=subprocess.DEVNULL).strip()
        svc_on = (out == "active")
    except Exception:
        svc_on = False
    try:
        cfg = open("/etc/ufw/ufw.conf").read()
        act = ("ENABLED=yes" in cfg) and svc_on
    except Exception:
        act = svc_on
    st_txt = "Firewall is active" if act else "Firewall is inactive"
print(json.dumps({"installed": has, "active": act, "text": st_txt}))`
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.ufwInstalled = !!d.installed;
                    root.ufwActive = !!d.active;
                    root.ufwStatusText = d.text || "";
                } catch (e) {}
            }
        }
    }

    function toggleUfw(on) {
        ufwCmdProc.exec(["pkexec", "ufw", "--force", on ? "enable" : "disable"]);
    }
    Process {
        id: ufwCmdProc
        onExited: function(code) {
            root.privacyStatusMsg = code === 0 ? "Firewall updated" : "Authentication cancelled or ufw failed";
            ufwProc.running = true;
        }
    }

    Timer { id: coreRefreshDelay; interval: 450; onTriggered: coreProc.running = true }
    Timer { id: netRefreshDelay; interval: 600; onTriggered: netStateProc.running = true }
    Timer { id: audioCardsDelay; interval: 450; onTriggered: audioCardsProc.running = true }

    function refreshAll() {
        coreProc.running = true;
        netStateProc.running = true;
        audioCardsProc.running = true;
        printersProc.running = true;
    }

    function refreshExtendedTabs() {
        appsServicesProc.running = true;
        timeLangProc.running = true;
        ufwProc.running = true;
    }

    onActivePollChanged: {
        if (root.activePoll) root.refreshAll();
    }

    Component.onCompleted: root.refreshAll()
}
