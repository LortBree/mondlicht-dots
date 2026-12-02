pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configPath: Quickshell.env("HOME") + "/.config/mondlicht/shell-config.json"

    readonly property var defaultPinnedApps: [
        { id: "kitty", label: "Kitty", icon: "kitty", cmd: ["kitty"] },
        { id: "brave-browser", label: "Brave", icon: "brave-desktop", cmd: ["brave"] },
        { id: "org.kde.dolphin", label: "Dolphin", icon: "org.kde.dolphin", cmd: ["dolphin"] },
        { id: "antigravity", label: "Antigravity", icon: "antigravity", cmd: ["antigravity"] }
    ]

    property int cornerRadius: 11
    property real glassOpacity: 0.88
    property string orbPosition: "left"
    property bool autoHideTop: true
    property bool autoHideLeft: true
    property bool autoHideRight: true
    property bool autoHideBottom: true
    property bool showDesktopIcons: true
    property string desktopIconSize: "normal"
    property string accentMode: "matugen"
    property string customAccent: "#d48a42"
    property var pinnedApps: defaultPinnedApps.slice()

    property bool _loading: false

    function clampInt(v, lo, hi, fallback) {
        const n = parseInt(v, 10);
        if (isNaN(n)) return fallback;
        return Math.max(lo, Math.min(hi, n));
    }

    function clampReal(v, lo, hi, fallback) {
        const n = Number(v);
        if (!isFinite(n)) return fallback;
        return Math.max(lo, Math.min(hi, n));
    }

    function applyParsed(d) {
        if (!d || typeof d !== "object") return;
        root._loading = true;
        if (d.cornerRadius !== undefined) root.cornerRadius = clampInt(d.cornerRadius, 6, 18, 11);
        if (d.glassOpacity !== undefined) root.glassOpacity = clampReal(d.glassOpacity, 0.65, 0.98, 0.88);
        if (d.orbPosition === "left" || d.orbPosition === "center" || d.orbPosition === "right") root.orbPosition = d.orbPosition;
        if (typeof d.autoHideTop === "boolean") root.autoHideTop = d.autoHideTop;
        if (typeof d.autoHideLeft === "boolean") root.autoHideLeft = d.autoHideLeft;
        if (typeof d.autoHideRight === "boolean") root.autoHideRight = d.autoHideRight;
        if (typeof d.autoHideBottom === "boolean") root.autoHideBottom = d.autoHideBottom;
        if (typeof d.showDesktopIcons === "boolean") root.showDesktopIcons = d.showDesktopIcons;
        if (d.desktopIconSize === "compact" || d.desktopIconSize === "normal" || d.desktopIconSize === "large") {
            root.desktopIconSize = d.desktopIconSize;
        }
        if (d.accentMode === "matugen" || d.accentMode === "custom") root.accentMode = d.accentMode;
        if (typeof d.customAccent === "string" && /^#[0-9a-fA-F]{6}$/.test(d.customAccent.trim())) {
            root.customAccent = d.customAccent.trim();
        }
        if (Array.isArray(d.pinnedApps) && d.pinnedApps.length > 0) {
            const clean = [];
            for (let i = 0; i < d.pinnedApps.length; i++) {
                const it = d.pinnedApps[i];
                if (it && typeof it.id === "string" && it.id.trim().length > 0) {
                    clean.push({
                        id: it.id.trim(),
                        label: (typeof it.label === "string" && it.label.trim().length > 0) ? it.label.trim() : it.id.trim(),
                        icon: (typeof it.icon === "string" && it.icon.trim().length > 0) ? it.icon.trim() : it.id.trim(),
                        cmd: Array.isArray(it.cmd) ? it.cmd : []
                    });
                }
            }
            if (clean.length > 0) root.pinnedApps = clean;
        }
        root._loading = false;
    }

    function save() {
        if (root._loading) return;
        const payload = {
            cornerRadius: root.cornerRadius,
            glassOpacity: Number(root.glassOpacity.toFixed(2)),
            orbPosition: root.orbPosition,
            autoHideTop: root.autoHideTop,
            autoHideLeft: root.autoHideLeft,
            autoHideRight: root.autoHideRight,
            autoHideBottom: root.autoHideBottom,
            showDesktopIcons: root.showDesktopIcons,
            desktopIconSize: root.desktopIconSize,
            accentMode: root.accentMode,
            customAccent: root.customAccent,
            pinnedApps: root.pinnedApps
        };
        saveProc.exec([
            "python3", "-c",
            "import os,sys; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); f=p+'.tmp'; open(f,'w').write(sys.argv[2]+'\\n'); os.replace(f,p)",
            root.configPath,
            JSON.stringify(payload, null, 2)
        ]);
    }

    function resetDefaults() {
        root._loading = true;
        root.cornerRadius = 11;
        root.glassOpacity = 0.88;
        root.orbPosition = "left";
        root.autoHideTop = true;
        root.autoHideLeft = true;
        root.autoHideRight = true;
        root.autoHideBottom = true;
        root.showDesktopIcons = true;
        root.desktopIconSize = "normal";
        root.accentMode = "matugen";
        root.customAccent = "#d48a42";
        root.pinnedApps = root.defaultPinnedApps.slice();
        root._loading = false;
        root.save();
    }

    function isPinned(appId) {
        const needle = (appId || "").toLowerCase();
        if (!needle) return false;
        for (let i = 0; i < root.pinnedApps.length; i++) {
            const p = (root.pinnedApps[i].id || "").toLowerCase();
            if (p === needle || p.includes(needle) || needle.includes(p)) return true;
        }
        return false;
    }

    function pinApp(entryObj) {
        if (!entryObj || !entryObj.id) return;
        if (root.isPinned(entryObj.id)) return;
        const next = root.pinnedApps.slice();
        next.push({
            id: entryObj.id,
            label: entryObj.name || entryObj.label || entryObj.id,
            icon: entryObj.icon || entryObj.id,
            cmd: Array.isArray(entryObj.cmd) ? entryObj.cmd : []
        });
        root.pinnedApps = next;
        root.save();
    }

    function unpinApp(appId) {
        const needle = (appId || "").toLowerCase();
        const next = root.pinnedApps.filter(p => (p.id || "").toLowerCase() !== needle);
        if (next.length > 0 && next.length !== root.pinnedApps.length) {
            root.pinnedApps = next;
            root.save();
        }
    }

    function movePinned(index, delta) {
        const target = index + delta;
        if (index < 0 || index >= root.pinnedApps.length || target < 0 || target >= root.pinnedApps.length) return;
        const next = root.pinnedApps.slice();
        const tmp = next[index];
        next[index] = next[target];
        next[target] = tmp;
        root.pinnedApps = next;
        root.save();
    }

    Process {
        id: saveProc
    }

    FileView {
        id: cfgFile
        path: root.configPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.applyParsed(JSON.parse(text()));
            } catch (e) {
                // Keep existing config on partial write or first run
            }
        }
    }
}
