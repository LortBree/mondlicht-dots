import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Services.UPower
import "apps" as Apps

ShellRoot {
    id: root

    function isScreenEmpty(scr) {
        if (!scr) return false;
        const mon = Hyprland.monitorFor(scr);
        if (!mon || !mon.activeWorkspace) return true;
        return mon.activeWorkspace.toplevels.values.length === 0;
    }

    readonly property var focusedScreen: {
        const fm = Hyprland.focusedMonitor;
        const screens = Quickshell.screens;
        if (fm) {
            for (let i = 0; i < screens.length; i++) {
                if (screens[i].name === fm.name) return screens[i];
            }
        }
        return screens.length > 0 ? screens[0] : null;
    }

    // Prefer focused monitor if empty desktop; otherwise hand off ambient panels to another empty monitor
    readonly property var ambientScreen: {
        void Hyprland.workspaces.values.length;
        void Hyprland.toplevels.values.length;
        if (root.isScreenEmpty(root.focusedScreen)) return root.focusedScreen;
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++) {
            if (root.isScreenEmpty(screens[i])) return screens[i];
        }
        return null;
    }

    readonly property bool desktopEmpty: ambientScreen !== null
    property var modalScreen: null
    readonly property var targetScreen: modalScreen || focusedScreen

    property bool clockOpen: false
    property bool overviewOpen: false
    property bool overviewOpenedByCycle: false
    property int overviewCycleToken: 0
    property int overviewCycleStep: 1
    property bool quickSettingsOpen: false
    property bool notifOpen: false
    property bool launcherOpen: false
    property bool wallpaperOpen: false
    property bool powerOpen: false
    property bool guideOpen: false
    property bool clipboardOpen: false
    property bool settingsOpen: false
    property string settingsTab: "system"
    property string settingsSection: ""
    property bool studioOpen: false
    property bool pulseOpen: false
    property bool captureOpen: false
    property bool focusRunning: false
    property int focusTotalSec: 1500
    property int focusRemainingSec: 1500
    readonly property int focusSecs: focusRemainingSec
    property string focusLabel: "Deep Focus"
    property bool nightLightOn: false
    property int nightLightTemp: 4200
    property bool dndOn: false
    property bool recordingOn: false
    property int recordingSecs: 0
    property bool keepAwakeOn: false
    property bool ecoModeOn: false
    property int lastBatAlertLevel: 100
    property int lastPowerState: -1
    property string osdKind: "volume"
    property int osdToken: 0

    ListModel { id: toastModel }
    readonly property alias toastModel: toastModel
    property var _toastNotifs: ({})
    property int _toastSeq: 0
    readonly property alias notifModel: notifServer.trackedNotifications
    property var bgReminders: []
    readonly property string remindersPath: Quickshell.env("HOME") + "/.local/share/mondlicht/reminders.json"
    property string _overviewPendingAddr: ""

    Timer {
        id: overviewFocusTimer
        interval: 45
        repeat: false
        onTriggered: {
            const addr = root._overviewPendingAddr;
            root._overviewPendingAddr = "";
            if (!addr) return;
            const luaFn =
                'function() ' +
                'local w = hl.get_window("address:' + addr + '"); ' +
                'if not w then return end; ' +
                'if w.workspace then ' +
                '  local sp = hl.get_active_special_workspace(); ' +
                '  if w.workspace.special then ' +
                '    if not sp or sp.name ~= w.workspace.name then ' +
                '      hl.dispatch(hl.dsp.workspace.toggle_special((w.workspace.name:gsub("^special:", "")))); ' +
                '    end; ' +
                '  else ' +
                '    if sp then hl.dispatch(hl.dsp.workspace.toggle_special((sp.name:gsub("^special:", "")))); end; ' +
                '    hl.dispatch(hl.dsp.focus({ workspace = w.workspace.id })); ' +
                '  end; ' +
                'end; ' +
                'hl.dispatch(hl.dsp.focus({ window = w })); ' +
                'end';
            Hyprland.dispatch(luaFn);
        }
    }

    function focusWindowAfterClose(addr) {
        if (!addr) return;
        root._overviewPendingAddr = addr;
        root.overviewOpen = false;
        overviewFocusTimer.restart();
    }

    function _pad2(n) { return (n < 10 ? "0" : "") + String(n); }

    function checkDueAlarms() {
        if (!root.bgReminders || root.bgReminders.length === 0) return;
        const now = new Date();
        const curDate = now.getFullYear() + "-" + _pad2(now.getMonth() + 1) + "-" + _pad2(now.getDate());
        const curTime = _pad2(now.getHours()) + ":" + _pad2(now.getMinutes());
        let changed = false;
        const next = [];
        for (let i = 0; i < root.bgReminders.length; i++) {
            const r = root.bgReminders[i];
            if (!r) continue;
            if (!r.done && !r.fired && r.date === curDate && r.time === curTime) {
                changed = true;
                next.push({ id: r.id, date: r.date, time: r.time, title: r.title, done: false, fired: true });
                Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Reminder", "󰀠 " + r.title, r.time + " · " + r.date]);
                Quickshell.execDetached(["sh", "-c", "pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga >/dev/null 2>&1 || paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga >/dev/null 2>&1 || true"]);
            } else {
                next.push(r);
            }
        }
        if (changed) {
            root.bgReminders = next;
            bgRemSaveProc.exec([
                Quickshell.env("HOME") + "/.local/bin/mondlicht-helper",
                "fs", "write-ln",
                root.remindersPath,
                JSON.stringify(next, null, 2)
            ]);
        }
    }

    Process { id: bgRemSaveProc }

    FileView {
        id: bgRemindersFile
        path: root.remindersPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (Array.isArray(parsed)) root.bgReminders = parsed;
            } catch (e) {}
            root.checkDueAlarms();
        }
    }

    Timer {
        interval: 60000
        running: root.bgReminders.length > 0
        repeat: true
        onTriggered: root.checkDueAlarms()
    }

    SystemBackend {
        id: sysBackend
        shell: root
    }

    function openOnly(panel, preferredScreen) {
        if (panel) root.modalScreen = preferredScreen || root.focusedScreen || root.ambientScreen;
        root.clockOpen = (panel === "clock") ? !root.clockOpen : false;
        root.overviewOpen = (panel === "overview") ? !root.overviewOpen : false;
        root.quickSettingsOpen = (panel === "quickSettings") ? !root.quickSettingsOpen : false;
        root.notifOpen = (panel === "notif") ? !root.notifOpen : false;
        root.launcherOpen = (panel === "launcher") ? !root.launcherOpen : false;
        root.wallpaperOpen = (panel === "wallpaper") ? !root.wallpaperOpen : false;
        root.powerOpen = (panel === "power") ? !root.powerOpen : false;
        root.guideOpen = (panel === "guide") ? !root.guideOpen : false;
        root.clipboardOpen = (panel === "clipboard") ? !root.clipboardOpen : false;
    }

    function openSettingsTab(tab, section) {
        if (tab && tab.length > 0) root.settingsTab = tab;
        root.settingsSection = section || "";
        root.openOnly("");
        root.settingsOpen = true;
    }

    function openSettings() {
        root.openSettingsTab(root.settingsTab || "system", "");
    }

    function toggleStudio() {
        const next = !root.studioOpen;
        if (next) root.openOnly("");
        root.studioOpen = next;
    }

    function togglePulse() {
        const next = !root.pulseOpen;
        if (next) root.openOnly("");
        root.pulseOpen = next;
    }

    function toggleCapture() {
        const next = !root.captureOpen;
        if (next) root.openOnly("");
        root.captureOpen = next;
    }

    function removeToast(toastKey) {
        for (let i = 0; i < toastModel.count; i++) {
            if (toastModel.get(i).toastKey === toastKey) {
                toastModel.remove(i);
                break;
            }
        }
        if (root._toastNotifs[toastKey]) {
            const nextMap = Object.assign({}, root._toastNotifs);
            delete nextMap[toastKey];
            root._toastNotifs = nextMap;
        }
    }

    function invokeToastAction(toastKey, idx) {
        const n = root._toastNotifs[toastKey];
        if (n && n.actions && idx >= 0 && idx < n.actions.length) {
            try { n.actions[idx].invoke(); } catch (e) {}
        }
        root.removeToast(toastKey);
    }

    Timer {
        id: toastExpiryTimer
        interval: 500
        running: toastModel.count > 0
        repeat: true
        onTriggered: {
            const now = Date.now();
            for (let i = toastModel.count - 1; i >= 0; i--) {
                const item = toastModel.get(i);
                if (item.expiresAt <= now) {
                    root.removeToast(item.toastKey);
                }
            }
        }
    }

    function checkBattery() {
        const dev = UPower.displayDevice;
        if (!dev || !dev.ready || !dev.isLaptopBattery) return;
        const st = dev.state;
        if (root.lastPowerState !== -1 && st !== root.lastPowerState) {
            if (st === UPowerDeviceState.Discharging) {
                PowerProfiles.profile = PowerProfile.PowerSaver;
            } else if (st === UPowerDeviceState.Charging || st === UPowerDeviceState.FullyCharged) {
                PowerProfiles.profile = PowerProfile.Balanced;
            }
        }
        root.lastPowerState = st;

        const pct = Math.round(dev.percentage * 100);
        if (st === UPowerDeviceState.Discharging) {
            if (pct <= 10 && root.lastBatAlertLevel > 10) {
                root.lastBatAlertLevel = 10;
                Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Mondlicht", "Battery Critical (" + pct + "%)", "Plug in charger immediately"]);
            } else if (pct <= 20 && root.lastBatAlertLevel > 20) {
                root.lastBatAlertLevel = 20;
                Quickshell.execDetached(["notify-send", "-a", "Mondlicht", "Battery Low (" + pct + "%)", "Switched to Power Saver"]);
            }
        } else if (st === UPowerDeviceState.Charging || st === UPowerDeviceState.FullyCharged || pct > 22) {
            root.lastBatAlertLevel = 100;
        }
    }

    Timer {
        interval: 1000
        running: root.recordingOn
        repeat: true
        onTriggered: root.recordingSecs++
    }

    Timer {
        interval: 1000
        running: root.focusRunning
        repeat: true
        onTriggered: {
            if (root.focusRemainingSec > 1) {
                root.focusRemainingSec--;
            } else {
                root.focusRunning = false;
                root.focusRemainingSec = root.focusTotalSec;
                Quickshell.execDetached(["notify-send", "-a", "Mondlicht Focus", root.focusLabel + " Complete", "Take a short break!"]);
            }
        }
    }

    Connections {
        target: UPower.displayDevice
        function onReadyChanged() { root.checkBattery(); }
        function onStateChanged() { root.checkBattery(); }
        function onPercentageChanged() { root.checkBattery(); }
    }

    function clearNotifications() {
        const list = notifServer.trackedNotifications.values.slice();
        for (let i = 0; i < list.length; i++) {
            list[i].dismiss();
        }
        toastModel.clear();
        root._toastNotifs = {};
    }

    NotificationServer {
        id: notifServer
        bodySupported: true
        actionsSupported: true
        persistenceSupported: true
        imageSupported: true

        onNotification: function(notification) {
            notification.tracked = true;
            if (!root.dndOn && !root.notifOpen) {
                const key = "t-" + (++root._toastSeq);
                const actions = [];
                if (notification.actions) {
                    for (let i = 0; i < notification.actions.length; i++) {
                        const a = notification.actions[i];
                        actions.push({
                            idx: i,
                            label: String(a.text || a.identifier || "Action")
                        });
                    }
                }
                const nextMap = Object.assign({}, root._toastNotifs);
                nextMap[key] = notification;
                root._toastNotifs = nextMap;

                toastModel.insert(0, {
                    toastKey: key,
                    appName: String(notification.appName || "Notification"),
                    summary: String(notification.summary || ""),
                    body: String(notification.body || ""),
                    actionsJson: JSON.stringify(actions),
                    expiresAt: Date.now() + 5000
                });
                while (toastModel.count > 3) {
                    const dropKey = toastModel.get(toastModel.count - 1).toastKey;
                    root.removeToast(dropKey);
                }
            }
        }
    }

    IpcHandler {
        target: "shell"

        function toggleOverview(): void { root.overviewOpenedByCycle = false; root.openOnly("overview"); }
        function cycleOverview(step: int): void {
            root.overviewCycleStep = step || 1;
            if (!root.overviewOpen) {
                root.overviewOpenedByCycle = true;
                root.openOnly("overview");
            } else {
                root.overviewCycleToken++;
            }
        }
        function gestureUp(): void {
            if (root.overviewOpen) {
                root.openOnly("launcher");
            } else if (!root.launcherOpen) {
                root.overviewOpenedByCycle = false;
                root.openOnly("overview");
            }
        }
        function gestureDown(): void {
            if (root.launcherOpen) {
                root.overviewOpenedByCycle = false;
                root.openOnly("overview");
            } else if (root.overviewOpen || root.quickSettingsOpen || root.clockOpen || root.notifOpen || root.wallpaperOpen || root.powerOpen || root.guideOpen || root.clipboardOpen) {
                root.openOnly("");
            }
        }
        function toggleClock(): void { root.openOnly("clock"); }
        function toggleQuickSettings(): void { root.openOnly("quickSettings"); }
        function toggleNotifications(): void { root.openOnly("notif"); }
        function toggleLauncher(): void { root.openOnly("launcher"); }
        function toggleWallpaper(): void { root.openOnly("wallpaper"); }
        function togglePower(): void { root.openOnly("power"); }
        function toggleGuide(): void { root.openOnly("guide"); }
        function toggleClipboard(): void { root.openOnly("clipboard"); }
        function openSettings(): void { root.openSettings(); }
        function openSettingsTab(tab: string, section: string): void { root.openSettingsTab(tab, section); }
        function toggleSettings(): void {
            if (!root.settingsOpen) root.openSettings();
            else root.settingsOpen = false;
        }
        function toggleStudio(): void { root.toggleStudio(); }
        function togglePulse(): void { root.togglePulse(); }
        function toggleCapture(): void { root.toggleCapture(); }
        function toggleTheme(): void { sysBackend.switchTheme("toggle"); }
        function setNightLight(on: bool): void { root.nightLightOn = on; }
        function setNightLightTemp(temp: int): void {
            if (temp >= 2500 && temp <= 6500) root.nightLightTemp = temp;
        }
        function setRecording(on: bool): void {
            if (on && !root.recordingOn) root.recordingSecs = 0;
            root.recordingOn = on;
        }
        function showOsd(kind: string): void { root.osdKind = kind || "volume"; root.osdToken++; }
        function closeAll(): void { root.openOnly(""); }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property var modelData

            LazyLoader {
                active: ShellConfig.showDesktopIcons
                DesktopIcons { shell: root; screen: screenScope.modelData }
            }
            TopCapsule { shell: root; screen: screenScope.modelData }
            LeftWorkspaces { shell: root; screen: screenScope.modelData }
            StatusSidebar { shell: root; screen: screenScope.modelData }
            BottomDock { shell: root; screen: screenScope.modelData }
        }
    }

    NotificationCenter { shell: root }
    OsdPill { shell: root }

    LazyLoader {
        active: root.clockOpen
        ClockPopover { shell: root }
    }

    LazyLoader {
        active: root.quickSettingsOpen
        QuickSettingsPanel { shell: root; backend: sysBackend }
    }

    LazyLoader {
        active: root.launcherOpen
        AppLauncher { shell: root }
    }

    LazyLoader {
        active: root.overviewOpen
        ActivitiesOverview { shell: root }
    }

    LazyLoader {
        active: root.wallpaperOpen
        WallpaperPicker { shell: root }
    }

    LazyLoader {
        active: root.powerOpen
        PowerMenu { shell: root }
    }

    LazyLoader {
        active: root.guideOpen
        TopLeftGuide { shell: root }
    }

    LazyLoader {
        active: root.clipboardOpen
        ClipboardPopover { shell: root }
    }

    LazyLoader {
        active: root.settingsOpen
        SettingsWindow { shell: root; backend: sysBackend }
    }

    LazyLoader {
        active: root.studioOpen
        Apps.MondlichtStudio { shell: root; backend: sysBackend }
    }

    LazyLoader {
        active: root.pulseOpen
        Apps.MondlichtPulse { shell: root; backend: sysBackend }
    }

    LazyLoader {
        active: root.captureOpen
        Apps.MondlichtCapture { shell: root; backend: sysBackend }
    }
}
