import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

PanelWindow {
    id: win
    required property var shell

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    visible: win.shell.launcherOpen || card.opacity > 0.01
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "obsidian-popover"
    WlrLayershell.keyboardFocus: win.shell.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var categories: ["All", "Apps", "Actions", "Settings", "Windows", "Files"]
    property string activeCategory: "All"
    property int selectedIndex: 0
    property var results: []
    property var fileResults: []
    property string fileSearchedQuery: ""
    property string _pendingFileQuery: ""

    readonly property string desktopDir: Quickshell.env("HOME") + "/Desktop"
    readonly property string posPath: Quickshell.env("HOME") + "/.local/share/mondlicht/desktop-positions.json"
    property int desktopRev: 0

    property var dragApp: null
    property string dragTitle: ""
    property string dragIcon: ""
    property real dragX: 0
    property real dragY: 0
    readonly property bool dragOutsideCard: dragApp !== null && (dragX < card.x || dragX > card.x + card.width || dragY < card.y || dragY > card.y + card.height)

    readonly property var quickActions: [
        { id: "theme",      title: "Switch Theme (Obsidian Luna / Sun Gaze)", sub: "Toggle dark & light mode", glyph: Theme.isLight ? "󰖔" : "󰖨", kw: "theme mode dark light obsidian luna sun gaze" },
        { id: "studio",     title: "Folio", sub: "Notes, tasks & focus timer", glyph: "󰏫", kw: "folio studio notes tasks focus pomodoro timer" },
        { id: "pulse",      title: "Vitals", sub: "System & process monitor", glyph: "󰄪", kw: "vitals pulse monitor telemetry cpu memory process" },
        { id: "capture",    title: "Aperture", sub: "Screenshots, recording & gallery", glyph: "󰻛", kw: "aperture capture record screenshot gallery" },
        { id: "settings",   title: "Settings", sub: "System, network & appearance", glyph: "󰒓", kw: "settings preferences config" },
        { id: "desktop",    title: "Toggle Desktop Icons", sub: ShellConfig.showDesktopIcons ? "Currently visible" : "Currently hidden", glyph: "󰇄", kw: "desktop icons show hide" },
        { id: "nightlight", title: "Toggle Night Light", sub: win.shell.nightLightOn ? "Active warm filter" : "Off", glyph: "󰖔", kw: "night light blue filter hyprsunset" },
        { id: "dnd",        title: "Toggle Do Not Disturb", sub: win.shell.dndOn ? "Notifications silenced" : "Notifications active", glyph: "󰂛", kw: "dnd notifications silence mute" },
        { id: "screenshot", title: "Screenshot Area", sub: "Select region & annotate", glyph: "󰩬", kw: "screenshot snip region area slurp grim" },
        { id: "lock",       title: "Lock Screen", sub: "Lock session via hyprlock", glyph: "󰌾", kw: "lock screen hyprlock" }
    ]

    readonly property var settingsLinks: [
        { title: "Display Resolution, Hz & Scale", sub: "System › Display", kw: "display monitor resolution hz refresh scale vrr", tab: "system", sec: "display" },
        { title: "Brightness & Night Light", sub: "System › Display", kw: "brightness backlight night light blue filter temp", tab: "system", sec: "display" },
        { title: "Sound Output & Input Devices", sub: "System › Sound", kw: "sound audio volume speaker mic pipewire", tab: "system", sec: "sound" },
        { title: "Per-App Volume Mixer & Codecs", sub: "System › Sound", kw: "mixer a2dp hfp bluetooth codec audio", tab: "system", sec: "sound" },
        { title: "Power Profile & Battery Health", sub: "System › Power", kw: "power battery saver balanced performance", tab: "system", sec: "power" },
        { title: "Idle Timeouts & Auto-Lock", sub: "System › Power", kw: "idle hypridle sleep suspend lock timeout", tab: "system", sec: "power" },
        { title: "Storage Disks & Cache Cleanup", sub: "System › Storage", kw: "storage disk space clean thumbnails trash", tab: "system", sec: "storage" },
        { title: "About PC & Hardware Specs", sub: "System › About", kw: "about specs hostname kernel cpu gpu ram", tab: "system", sec: "about" },
        { title: "Bluetooth Pairing & Devices", sub: "Bluetooth & Devices", kw: "bluetooth pair connect discoverable trust", tab: "devices", sec: "" },
        { title: "Printers & CUPS Queue", sub: "Bluetooth & Devices", kw: "printer print cups ipp usb jobs", tab: "devices", sec: "" },
        { title: "Mouse, Touchpad & Keyboard Repeat", sub: "Bluetooth & Devices", kw: "mouse touchpad natural scroll tap sensitivity repeat", tab: "devices", sec: "" },
        { title: "Wi-Fi Scan & Saved Networks", sub: "Network & Internet", kw: "wifi wireless ssid connect hidden password", tab: "network", sec: "" },
        { title: "Static IPv4, Gateway & DNS", sub: "Network & Internet", kw: "dns ip ipv4 static dhcp gateway ethernet", tab: "network", sec: "" },
        { title: "VPN (WireGuard / OpenVPN) & Hotspot", sub: "Network & Internet", kw: "vpn wireguard openvpn hotspot tether airplane", tab: "network", sec: "" },
        { title: "Wallpaper & Matugen Palette", sub: "Personalization", kw: "wallpaper matugen accent colors theme light dark", tab: "personalization", sec: "" },
        { title: "Eclipse Glass, Radius & Orb Position", sub: "Personalization", kw: "glass opacity radius orb position corner dock", tab: "personalization", sec: "" },
        { title: "4-Edge Auto-Hide & Desktop Icons", sub: "Personalization", kw: "autohide edge reveal desktop icons size", tab: "personalization", sec: "" },
        { title: "Pinned Dock Apps Manager", sub: "Personalization", kw: "pin dock apps reorder", tab: "personalization", sec: "" },
        { title: "Default Apps (Browser / Files / PDF)", sub: "Apps & Startup", kw: "default apps browser file manager pdf xdg-mime", tab: "apps", sec: "" },
        { title: "Startup Systemd User Services", sub: "Apps & Startup", kw: "startup systemd service daemon background", tab: "apps", sec: "" },
        { title: "Date, Timezone & NTP Sync", sub: "Time & Language", kw: "time clock ntp timezone sync", tab: "time", sec: "" },
        { title: "Region, Locale & Keyboard Layout", sub: "Time & Language", kw: "region language locale keyboard layout keymap", tab: "time", sec: "" },
        { title: "UFW Firewall & Network Rules", sub: "Privacy & Security", kw: "firewall ufw security ports rules", tab: "privacy", sec: "" },
        { title: "Screen Lock, Polkit & KWallet", sub: "Privacy & Security", kw: "privacy lock hyprlock polkit kwallet credentials", tab: "privacy", sec: "" }
    ]

    function evalMath(raw) {
        let s = (raw || "").trim();
        const explicit = s.startsWith("=");
        if (explicit) s = s.slice(1).trim();
        if (!s || s.length > 96) return "";
        if (!/^[0-9+\-*/().%\s]+$/.test(s)) return "";
        if (!explicit && !/[+\-*/%]/.test(s)) return "";
        try {
            const val = Function("return (" + s + ")")();
            if (typeof val !== "number" || !isFinite(val)) return "";
            return Number.isInteger(val) ? String(val) : String(Number(val.toFixed(6)));
        } catch (e) {
            return "";
        }
    }

    function matchScore(text, query) {
        const t = (text || "").toLowerCase();
        if (!query) return 10;
        if (t === query) return 120;
        if (t.startsWith(query)) return 95;
        const words = t.split(/[\s\-_./]+/);
        for (let i = 0; i < words.length; i++) {
            if (words[i].startsWith(query)) return 70;
        }
        if (t.indexOf(query) !== -1) return 45;
        return 0;
    }

    function cycleCategory(delta) {
        const idx = win.categories.indexOf(win.activeCategory);
        const next = (idx + delta + win.categories.length) % win.categories.length;
        win.activeCategory = win.categories[next];
        win.rebuildResults();
        win.scheduleFileSearch();
    }

    function scheduleFileSearch() {
        const raw = searchInput.text.trim();
        const q = raw.toLowerCase();
        const wantsFiles = (win.activeCategory === "All" || win.activeCategory === "Files")
            && !raw.startsWith(">") && !raw.startsWith("=");
        if (!wantsFiles || q.length < 2) {
            fileDebounce.stop();
            win.fileResults = [];
            win.fileSearchedQuery = "";
            return;
        }
        if (q === win.fileSearchedQuery) return;
        fileDebounce.restart();
    }

    Timer {
        id: fileDebounce
        interval: 160
        onTriggered: {
            const q = searchInput.text.trim();
            if (q.length < 2) return;
            win._pendingFileQuery = q.toLowerCase();
            const home = Quickshell.env("HOME");
            const pyScript = [
                "import os, sys",
                "home, needle = sys.argv[1], sys.argv[2].lower()",
                "roots = ['Desktop', 'Documents', 'Projects', 'Downloads', 'Pictures']",
                "skip = {'.git', 'node_modules', 'target', '__pycache__', '.venv', 'venv', 'dist', 'build'}",
                "out = []",
                "for r in roots:",
                "    base = os.path.join(home, r)",
                "    if not os.path.isdir(base): continue",
                "    for cur, dirs, files in os.walk(base):",
                "        rel = os.path.relpath(cur, base)",
                "        depth = 0 if rel == '.' else rel.count(os.sep) + 1",
                "        dirs[:] = [d for d in dirs if not d.startswith('.') and d not in skip] if depth < 3 else []",
                "        for name in dirs + files:",
                "            if name.startswith('.'): continue",
                "            if needle in name.lower():",
                "                p = os.path.join(cur, name)",
                "                is_d = os.path.isdir(p)",
                "                out.append(f'{p}\\t{name}\\t{r}\\t{1 if is_d else 0}')",
                "                if len(out) >= 12:",
                "                    print('\\n'.join(out))",
                "                    sys.exit(0)",
                "if out: print('\\n'.join(out))"
            ].join("\n");
            fileProc.exec(["python3", "-c", pyScript, home, q]);
        }
    }

    Process {
        id: fileProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").filter(l => l.length > 0);
                const parsed = [];
                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].split("\t");
                    if (parts.length < 4) continue;
                    const isDir = parts[3] === "1";
                    parsed.push({
                        kind: "file",
                        badge: "File",
                        title: parts[1],
                        sub: "~/" + parts[2] + " · " + parts[0],
                        glyph: isDir ? "󰉋" : "󰈔",
                        iconName: "",
                        score: 36,
                        filePath: parts[0]
                    });
                }
                win.fileSearchedQuery = win._pendingFileQuery;
                win.fileResults = parsed;
                win.rebuildResults();
            }
        }
    }

    function rebuildResults() {
        const raw = searchInput.text.trim();
        const q = raw.toLowerCase();
        const cat = win.activeCategory;
        const out = [];

        if (raw.startsWith(">")) {
            const cmdStr = raw.slice(1).trim();
            out.push({
                kind: "cmd",
                badge: "Command",
                title: cmdStr.length > 0 ? ("Run: " + cmdStr) : "Type a shell command after >",
                sub: cmdStr.length > 0 ? "Press Enter to execute in background" : "Example: > notify-send Hello",
                glyph: "󰆍",
                iconName: "",
                score: 300,
                cmdText: cmdStr
            });
            win.results = out;
            win.selectedIndex = 0;
            return;
        }

        const mathVal = win.evalMath(raw);
        if (mathVal !== "") {
            out.push({
                kind: "math",
                badge: "Math",
                title: "= " + mathVal,
                sub: "Press Enter to copy result to clipboard",
                glyph: "󰪚",
                iconName: "",
                score: 300,
                mathValue: mathVal
            });
        }

        // Applications
        if (cat === "All" || cat === "Apps") {
            const apps = DesktopEntries.applications.values;
            for (let i = 0; i < apps.length; i++) {
                const app = apps[i];
                if (app.noDisplay) continue;
                let s = 15;
                if (q) {
                    const ns = win.matchScore(app.name, q);
                    const cs = win.matchScore(app.comment, q) > 0 ? 22 : 0;
                    const ids = win.matchScore(app.id, q) > 0 ? 28 : 0;
                    s = Math.max(ns, cs, ids);
                    if (s === 0) continue;
                }
                out.push({
                    kind: "app",
                    badge: "App",
                    title: app.name || app.id || "Application",
                    sub: app.comment || app.id || "",
                    glyph: "󰀻",
                    iconName: app.icon || "application-x-executable",
                    score: q ? (s + 20) : 20,
                    appEntry: app
                });
            }
        }

        // Quick Actions
        if (cat === "All" || cat === "Actions") {
            for (let i = 0; i < win.quickActions.length; i++) {
                const act = win.quickActions[i];
                let s = 12;
                if (q) {
                    s = Math.max(win.matchScore(act.title, q), win.matchScore(act.kw, q) > 0 ? 50 : 0);
                    if (s === 0) continue;
                }
                out.push({
                    kind: "action",
                    badge: "Action",
                    title: act.title,
                    sub: act.sub,
                    glyph: act.glyph,
                    iconName: "",
                    score: q ? (s + 16) : 16,
                    actionId: act.id
                });
            }
        }

        // Open Windows
        if (cat === "All" || cat === "Windows") {
            const wins = ToplevelManager.toplevels.values;
            for (let i = 0; i < wins.length; i++) {
                const t = wins[i];
                const title = t.title || t.appId || "Window";
                const appId = t.appId || "";
                let s = 14;
                if (q) {
                    s = Math.max(win.matchScore(title, q), win.matchScore(appId, q));
                    if (s === 0) continue;
                }
                out.push({
                    kind: "window",
                    badge: "Window",
                    title: title,
                    sub: "Focus running window · " + appId,
                    glyph: "󰖯",
                    iconName: "",
                    score: q ? (s + 18) : 14,
                    winToplevel: t
                });
            }
        }

        // Settings Deep-Links
        if (cat === "All" || cat === "Settings") {
            for (let i = 0; i < win.settingsLinks.length; i++) {
                const st = win.settingsLinks[i];
                let s = 10;
                if (q) {
                    s = Math.max(win.matchScore(st.title, q), win.matchScore(st.kw, q) > 0 ? 48 : 0);
                    if (s === 0) continue;
                }
                out.push({
                    kind: "setting",
                    badge: "Settings",
                    title: st.title,
                    sub: st.sub,
                    glyph: "󰒓",
                    iconName: "",
                    score: q ? (s + 10) : 10,
                    tab: st.tab,
                    sec: st.sec
                });
            }
        }

        // Home Files
        if ((cat === "All" || cat === "Files") && win.fileResults.length > 0) {
            for (let i = 0; i < win.fileResults.length; i++) {
                out.push(win.fileResults[i]);
            }
        }

        out.sort((a, b) => {
            if (b.score !== a.score) return b.score - a.score;
            return (a.title || "").localeCompare(b.title || "");
        });

        win.results = out.slice(0, 60);
        win.selectedIndex = win.results.length > 0 ? 0 : -1;
    }

    function executeItem(item) {
        if (!item) return;
        if (item.kind === "cmd") {
            if (item.cmdText && item.cmdText.length > 0) {
                Quickshell.execDetached(["sh", "-c", item.cmdText]);
                win.shell.launcherOpen = false;
            }
            return;
        }
        if (item.kind === "math") {
            Quickshell.execDetached(["wl-copy", item.mathValue]);
            win.shell.launcherOpen = false;
            return;
        }
        if (item.kind === "app" && item.appEntry) {
            item.appEntry.execute();
            win.shell.launcherOpen = false;
            return;
        }
        if (item.kind === "window" && item.winToplevel) {
            item.winToplevel.activate();
            win.shell.launcherOpen = false;
            return;
        }
        if (item.kind === "setting") {
            win.shell.openSettingsTab(item.tab, item.sec);
            win.shell.launcherOpen = false;
            return;
        }
        if (item.kind === "file" && item.filePath) {
            Quickshell.execDetached(["xdg-open", item.filePath]);
            win.shell.launcherOpen = false;
            return;
        }
        if (item.kind === "action") {
            win.shell.launcherOpen = false;
            const id = item.actionId;
            if (id === "theme") {
                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/set-theme", "toggle"]);
            } else if (id === "studio") {
                if (typeof win.shell.toggleStudio === "function") win.shell.toggleStudio();
                else win.shell.openOnly("studio");
            } else if (id === "pulse") {
                if (typeof win.shell.togglePulse === "function") win.shell.togglePulse();
                else win.shell.openOnly("pulse");
            } else if (id === "capture") {
                if (typeof win.shell.toggleCapture === "function") win.shell.toggleCapture();
                else win.shell.openOnly("capture");
            } else if (id === "settings") {
                win.shell.openSettings();
            } else if (id === "desktop") {
                ShellConfig.showDesktopIcons = !ShellConfig.showDesktopIcons;
                ShellConfig.save();
            } else if (id === "nightlight") {
                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/night-light"]);
            } else if (id === "dnd") {
                win.shell.dndOn = !win.shell.dndOn;
            } else if (id === "screenshot") {
                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/screenshot", "region"]);
            } else if (id === "lock") {
                Quickshell.execDetached(["hyprlock"]);
            }
        }
    }

    function launchSelected() {
        if (win.selectedIndex >= 0 && win.selectedIndex < win.results.length) {
            win.executeItem(win.results[win.selectedIndex]);
        }
    }

    FolderListModel {
        id: desktopDirModel
        folder: "file://" + win.desktopDir
        showDirsFirst: false
        showDotAndDotDot: false
        showHidden: false
        onCountChanged: win.desktopRev++
    }

    function isOnDesktop(appId) {
        void win.desktopRev;
        if (!appId) return false;
        const target = (String(appId).toLowerCase().endsWith(".desktop") ? String(appId) : (String(appId) + ".desktop")).toLowerCase();
        for (let i = 0; i < desktopDirModel.count; i++) {
            const fn = (desktopDirModel.get(i, "fileName") || "").toLowerCase();
            if (fn === target) return true;
        }
        return false;
    }

    function sendAppToDesktop(appEntry, dropX, dropY) {
        if (!appEntry || !appEntry.id) return;
        const rawId = String(appEntry.id);
        const fileName = rawId.toLowerCase().endsWith(".desktop") ? rawId : (rawId + ".desktop");
        let col = -1, row = -1;
        if (dropX >= 0 && dropY >= 0) {
            const cellW = ShellConfig.desktopIconSize === "compact" ? 76 : (ShellConfig.desktopIconSize === "large" ? 106 : 90);
            const cellH = ShellConfig.desktopIconSize === "compact" ? 82 : (ShellConfig.desktopIconSize === "large" ? 112 : 96);
            col = Math.max(0, Math.round((dropX - 70 - cellW / 2) / cellW));
            row = Math.max(0, Math.round((dropY - 60 - cellH / 2) / cellH));
        }
        const execCmd = Array.isArray(appEntry.command) && appEntry.command.length > 0
            ? appEntry.command.join(" ")
            : (appEntry.execString || rawId.replace(/\.desktop$/i, ""));

        Quickshell.execDetached([
            "python3", "-c",
            `import json, os, shutil, sys
home = os.path.expanduser('~')
ddir, pos_path, fname, name, icon, exec_s, col_s, row_s = sys.argv[1:9]
os.makedirs(ddir, exist_ok=True)
dst = os.path.join(ddir, fname)
src = None
for base in [
    os.path.join(home, '.local/share/applications'),
    '/usr/local/share/applications',
    '/usr/share/applications',
    '/var/lib/flatpak/exports/share/applications',
]:
    cand = os.path.join(base, fname)
    if os.path.isfile(cand):
        src = cand
        break
if src:
    shutil.copy2(src, dst)
else:
    with open(dst, 'w', encoding='utf-8') as f:
        f.write(f"[Desktop Entry]\\nType=Application\\nName={name}\\nIcon={icon}\\nExec={exec_s}\\nTerminal=false\\n")
os.chmod(dst, 0o755)
col, row = int(col_s), int(row_s)
if col >= 0 and row >= 0:
    os.makedirs(os.path.dirname(pos_path), exist_ok=True)
    try:
        data = json.load(open(pos_path, encoding='utf-8'))
        if not isinstance(data, dict):
            data = {}
    except Exception:
        data = {}
    data[fname] = {'col': col, 'row': row}
    tmp = pos_path + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        json.dump(data, f, indent=2)
    os.replace(tmp, pos_path)`,
            win.desktopDir,
            win.posPath,
            fileName,
            appEntry.name || rawId,
            appEntry.icon || "application-x-executable",
            execCmd,
            String(col),
            String(row)
        ]);
        if (!ShellConfig.showDesktopIcons) {
            ShellConfig.showDesktopIcons = true;
            ShellConfig.save();
        }
    }

    function removeAppFromDesktop(appId) {
        if (!appId) return;
        const rawId = String(appId);
        const fileName = rawId.toLowerCase().endsWith(".desktop") ? rawId : (rawId + ".desktop");
        Quickshell.execDetached([
            "python3", "-c",
            `import json, os, sys
ddir, pos_path, fname = sys.argv[1:4]
p = os.path.join(ddir, fname)
if os.path.exists(p):
    os.remove(p)
if os.path.isfile(pos_path):
    try:
        data = json.load(open(pos_path, encoding='utf-8'))
        if isinstance(data, dict) and fname in data:
            del data[fname]
            tmp = pos_path + '.tmp'
            with open(tmp, 'w', encoding='utf-8') as f:
                json.dump(data, f, indent=2)
            os.replace(tmp, pos_path)
    except Exception:
        pass`,
            win.desktopDir,
            win.posPath,
            fileName
        ]);
    }

    Component.onCompleted: {
        win.activeCategory = "All";
        searchInput.text = "";
        win.fileResults = [];
        win.fileSearchedQuery = "";
        win.dragApp = null;
        win.rebuildResults();
        searchInput.forceActiveFocus();
    }

    onVisibleChanged: {
        if (win.shell.launcherOpen) {
            win.activeCategory = "All";
            searchInput.text = "";
            win.fileResults = [];
            win.fileSearchedQuery = "";
            win.dragApp = null;
            win.rebuildResults();
            searchInput.forceActiveFocus();
        } else {
            win.dragApp = null;
        }
    }

    MouseArea {
        id: bgDismissArea
        anchors.fill: parent
        onClicked: win.shell.launcherOpen = false
    }

    Rectangle {
        id: card
        anchors {
            bottom: parent.bottom
            horizontalCenter: parent.horizontalCenter
            bottomMargin: 28
        }
        width: 740
        height: 500
        radius: Math.min(22, ShellConfig.cornerRadius + 4)
        color: Theme.voidBg
        border.width: 1
        border.color: Theme.rim
        opacity: win.shell.launcherOpen ? 1.0 : 0.0
        scale: win.shell.launcherOpen ? 1.0 : 0.96
        transformOrigin: Item.Bottom

        transform: Translate {
            y: win.shell.launcherOpen ? 0 : 72
            Behavior on y { SpringAnimation { spring: 3.6; damping: 0.28 } }
        }
        Behavior on scale { SpringAnimation { spring: 3.6; damping: 0.28 } }
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: function(m) { m.accepted = true; }
        }

        // Inner top-edge specular sheen
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 22
            radius: Math.max(4, card.radius - 1)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.sheen }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Search bar
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: Math.min(13, ShellConfig.cornerRadius + 1)
                color: Theme.glassBg
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.accent : Theme.rim

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 10

                    Text {
                        text: "󰍉"
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: 16
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text
                        font.family: Theme.fontSans
                        font.pixelSize: 14
                        selectByMouse: true

                        onTextChanged: {
                            win.rebuildResults();
                            win.scheduleFileSearch();
                        }

                        Keys.onEscapePressed: win.shell.launcherOpen = false
                        Keys.onReturnPressed: win.launchSelected()
                        Keys.onEnterPressed: win.launchSelected()
                        Keys.onTabPressed: function(e) {
                            e.accepted = true;
                            win.cycleCategory(1);
                        }
                        Keys.onBacktabPressed: function(e) {
                            e.accepted = true;
                            win.cycleCategory(-1);
                        }
                        Keys.onDownPressed: {
                            if (win.results.length === 0) return;
                            win.selectedIndex = Math.min(win.results.length - 1, win.selectedIndex + 1);
                            resultsList.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                        }
                        Keys.onUpPressed: {
                            if (win.results.length === 0) return;
                            win.selectedIndex = Math.max(0, win.selectedIndex - 1);
                            resultsList.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                        }

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: searchInput.text.length === 0
                            text: "Search apps, settings, files, =math, or >command..."
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                        }
                    }

                    Rectangle {
                        radius: 5
                        width: tabHint.implicitWidth + 10
                        height: 20
                        color: Theme.surfaceSoft
                        border.width: 1
                        border.color: Theme.rim
                        Text {
                            id: tabHint
                            anchors.centerIn: parent
                            text: "Tab"
                            color: Theme.muted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                        }
                    }
                }
            }

            // Category Filter Pills
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: win.categories
                    Rectangle {
                        required property var modelData
                        readonly property bool isActive: win.activeCategory === modelData
                        height: 26
                        width: catLbl.implicitWidth + 20
                        radius: Math.min(10, ShellConfig.cornerRadius - 1)
                        color: isActive ? Theme.accent : (catHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                        border.width: 1
                        border.color: isActive ? Theme.accent : Theme.rim
                        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }

                        Text {
                            id: catLbl
                            anchors.centerIn: parent
                            text: modelData
                            color: isActive ? Theme.accentFg : (catHov.hovered ? Theme.text : Theme.muted)
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: isActive ? Font.DemiBold : Font.Medium
                        }

                        HoverHandler { id: catHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                win.activeCategory = modelData;
                                win.rebuildResults();
                                win.scheduleFileSearch();
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: win.results.length + (win.results.length === 1 ? " match" : " matches")
                    color: Theme.muted
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                }
            }

            // Unified Omni-Index Results List
            ListView {
                id: resultsList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 5
                model: win.results
                currentIndex: win.selectedIndex

                delegate: Rectangle {
                    id: resRow
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === win.selectedIndex
                    readonly property bool isApp: modelData.kind === "app" && modelData.appEntry
                    readonly property bool isPinnedApp: isApp && ShellConfig.isPinned(modelData.appEntry.id)
                    readonly property bool isDesktopApp: isApp && win.isOnDesktop(modelData.appEntry.id)

                    width: resultsList.width
                    height: 52
                    radius: Math.min(12, ShellConfig.cornerRadius)
                    color: isSel ? Theme.elevatedBg : Theme.subtleBg
                    border.width: 1
                    border.color: isSel ? Theme.accent : "transparent"
                    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 110 } }

                    HoverHandler {
                        id: rowHov
                        cursorShape: win.dragApp ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        onHoveredChanged: if (hovered) win.selectedIndex = resRow.index
                    }

                    MouseArea {
                        id: rowDragArea
                        anchors.fill: parent
                        cursorShape: win.dragApp ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        preventStealing: didDrag

                        property real startX: 0
                        property real startY: 0
                        property bool didDrag: false

                        onPressed: function(mouse) {
                            startX = mouse.x;
                            startY = mouse.y;
                            didDrag = false;
                        }
                        onPositionChanged: function(mouse) {
                            if (!resRow.isApp || !(mouse.buttons & Qt.LeftButton)) return;
                            const dx = mouse.x - startX;
                            const dy = mouse.y - startY;
                            if (!didDrag && Math.abs(dx) > 18 && Math.abs(dx) > Math.abs(dy) * 1.2) {
                                didDrag = true;
                                win.dragApp = resRow.modelData.appEntry;
                                win.dragTitle = resRow.modelData.title || "";
                                win.dragIcon = resRow.modelData.iconName || "application-x-executable";
                            }
                            if (didDrag) {
                                const pt = rowDragArea.mapToItem(bgDismissArea, mouse.x, mouse.y);
                                win.dragX = pt.x;
                                win.dragY = pt.y;
                            }
                        }
                        onReleased: {
                            if (didDrag) {
                                const app = win.dragApp;
                                const dropOut = win.dragOutsideCard;
                                const dx = win.dragX;
                                const dy = win.dragY;
                                didDrag = false;
                                win.dragApp = null;
                                if (dropOut && app) {
                                    win.sendAppToDesktop(app, dx, dy);
                                    win.shell.launcherOpen = false;
                                }
                            }
                        }
                        onCanceled: {
                            if (didDrag) {
                                didDrag = false;
                                win.dragApp = null;
                            }
                        }
                        onClicked: {
                            if (!didDrag) win.executeItem(resRow.modelData);
                        }
                    }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 10
                        }
                        spacing: 12

                        // Leading icon or glyph badge
                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: Math.min(9, ShellConfig.cornerRadius - 2)
                            color: resRow.isSel ? Theme.accentSoft : Theme.surfaceSoft
                            border.width: 1
                            border.color: resRow.isSel ? Theme.accent : Theme.rim

                            Image {
                                visible: resRow.isApp
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                sourceSize: Qt.size(24, 24)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                smooth: true
                                source: resRow.isApp
                                    ? Quickshell.iconPath(modelData.iconName || "application-x-executable", true)
                                    : ""
                            }

                            Text {
                                visible: !resRow.isApp
                                anchors.centerIn: parent
                                text: modelData.glyph || "󰍉"
                                color: resRow.isSel ? Theme.accent : Theme.secondary
                                font.family: Theme.fontMono
                                font.pixelSize: 16
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: modelData.title || ""
                                color: resRow.isSel ? Theme.accent : Theme.text
                                font.family: Theme.fontSans
                                font.pixelSize: 13
                                font.weight: resRow.isSel ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: (modelData.sub || "").length > 0
                                text: modelData.sub || ""
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }

                        // 1-Click Send/Remove Desktop Icon toggle
                        Rectangle {
                            visible: resRow.isApp
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 24
                            radius: 7
                            color: resRow.isDesktopApp
                                ? Theme.accentSoft
                                : (deskBtnHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                            border.width: 1
                            border.color: resRow.isDesktopApp ? Theme.accent : Theme.rim

                            Text {
                                anchors.centerIn: parent
                                text: "󰇄"
                                color: resRow.isDesktopApp ? Theme.accent : Theme.muted
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                            }

                            HoverHandler { id: deskBtnHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(m) {
                                    m.accepted = true;
                                    const app = resRow.modelData.appEntry;
                                    if (!app) return;
                                    if (resRow.isDesktopApp) win.removeAppFromDesktop(app.id);
                                    else win.sendAppToDesktop(app, -1, -1);
                                }
                            }
                        }

                        // Pin / Unpin button on App rows
                        Rectangle {
                            visible: resRow.isApp
                            Layout.preferredWidth: pinLbl.implicitWidth + 14
                            Layout.preferredHeight: 24
                            radius: 7
                            color: resRow.isPinnedApp
                                ? Theme.accentSoft
                                : (pinBtnHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                            border.width: 1
                            border.color: resRow.isPinnedApp ? Theme.accent : Theme.rim

                            Text {
                                id: pinLbl
                                anchors.centerIn: parent
                                text: resRow.isPinnedApp ? "Pinned" : "Pin"
                                color: resRow.isPinnedApp ? Theme.accent : Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }

                            HoverHandler { id: pinBtnHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(m) {
                                    m.accepted = true;
                                    const app = resRow.modelData.appEntry;
                                    if (!app) return;
                                    if (ShellConfig.isPinned(app.id)) {
                                        ShellConfig.unpinApp(app.id);
                                    } else {
                                        ShellConfig.pinApp({
                                            id: app.id,
                                            label: app.name || app.id,
                                            icon: app.icon || app.id,
                                            cmd: []
                                        });
                                    }
                                }
                            }
                        }

                        // Category Kind Badge
                        Rectangle {
                            Layout.preferredWidth: badgeTxt.implicitWidth + 12
                            Layout.preferredHeight: 20
                            radius: 6
                            color: Theme.surfaceSoft
                            border.width: 1
                            border.color: Theme.rim
                            Text {
                                id: badgeTxt
                                anchors.centerIn: parent
                                text: modelData.badge || ""
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                font.weight: Font.Medium
                            }
                        }
                    }
                }
            }

            // Empty state hint when no matches
            Text {
                visible: win.results.length === 0
                Layout.alignment: Qt.AlignHCenter
                text: win.activeCategory === "Files" && searchInput.text.trim().length < 2
                    ? "Type at least 2 characters to search ~/Desktop, Documents, Projects, Downloads & Pictures"
                    : "No matching items"
                color: Theme.muted
                font.family: Theme.fontSans
                font.pixelSize: 12
            }
        }
    }

    // Floating Ghost Pill when dragging an app out to the Desktop
    Rectangle {
        id: dragGhost
        visible: win.dragApp !== null
        x: Math.max(8, Math.min(bgDismissArea.width - width - 8, win.dragX - width / 2))
        y: Math.max(8, Math.min(bgDismissArea.height - height - 8, win.dragY - height / 2))
        width: ghostRow.implicitWidth + 24
        height: 46
        radius: 12
        color: Theme.voidBg
        border.width: 1.5
        border.color: win.dragOutsideCard ? Theme.accent : Theme.rim
        opacity: 0.94

        RowLayout {
            id: ghostRow
            anchors.centerIn: parent
            spacing: 10
            Image {
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                sourceSize: Qt.size(26, 26)
                fillMode: Image.PreserveAspectFit
                smooth: true
                source: win.dragApp ? Quickshell.iconPath(win.dragIcon, true) : ""
            }
            ColumnLayout {
                spacing: 0
                Text {
                    text: win.dragTitle
                    color: Theme.text
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
                Text {
                    text: win.dragOutsideCard ? "Drop on desktop" : "Drag outside to place on desktop"
                    color: win.dragOutsideCard ? Theme.accent : Theme.muted
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                }
            }
        }
    }
}
