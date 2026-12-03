import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Mpris

PanelWindow {
    id: win
    required property var shell

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    visible: win.shell.clockOpen || card.opacity > 0.01
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "obsidian-popover"
    WlrLayershell.keyboardFocus: win.shell.clockOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    property string selectedDateStr: fmtDateKey(new Date().getFullYear(), new Date().getMonth(), new Date().getDate())
    property string bigClock: Qt.formatDateTime(new Date(), "HH:mm")
    property string bigSec: Qt.formatDateTime(new Date(), "ss")
    property string fullDate: Qt.formatDateTime(new Date(), "dddd, d MMMM yyyy")

    property var reminders: []
    readonly property string remindersPath: Quickshell.env("HOME") + "/.local/share/mondlicht/reminders.json"
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    function pad2(n) {
        return (n < 10 ? "0" : "") + String(n);
    }

    function fmtDateKey(y, mZero, d) {
        return String(y) + "-" + pad2(mZero + 1) + "-" + pad2(d);
    }

    function todayKey() {
        const now = new Date();
        return fmtDateKey(now.getFullYear(), now.getMonth(), now.getDate());
    }

    function defaultAlarmTime() {
        const now = new Date(Date.now() + 15 * 60000);
        const mins = Math.ceil(now.getMinutes() / 5) * 5;
        let h = now.getHours();
        let m = mins;
        if (m >= 60) { m = 0; h = (h + 1) % 24; }
        return pad2(h) + ":" + pad2(m);
    }

    function normalizeTime(raw) {
        const clean = (raw || "").trim().replace(".", ":");
        const m = clean.match(/^(\d{1,2}):(\d{1,2})$/);
        if (!m) {
            const digits = clean.match(/^(\d{2})(\d{2})$/);
            if (!digits) return "";
            const hh = Number(digits[1]), mm = Number(digits[2]);
            return (hh >= 0 && hh <= 23 && mm >= 0 && mm <= 59) ? (pad2(hh) + ":" + pad2(mm)) : "";
        }
        const h = Number(m[1]), min = Number(m[2]);
        return (h >= 0 && h <= 23 && min >= 0 && min <= 59) ? (pad2(h) + ":" + pad2(min)) : "";
    }

    function selectedDatePretty() {
        if (win.selectedDateStr === win.todayKey()) return "Today";
        const parts = win.selectedDateStr.split("-");
        if (parts.length !== 3) return win.selectedDateStr;
        const dt = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
        return Qt.formatDate(dt, "ddd, d MMM");
    }

    function hasActiveReminderFor(dateStr) {
        for (let i = 0; i < win.reminders.length; i++) {
            const r = win.reminders[i];
            if (r && r.date === dateStr && !r.done && !r.fired) return true;
        }
        return false;
    }

    function remindersForSelectedDate() {
        const list = [];
        for (let i = 0; i < win.reminders.length; i++) {
            const r = win.reminders[i];
            if (r && r.date === win.selectedDateStr) list.push(r);
        }
        list.sort(function(a, b) {
            return String(a.time || "").localeCompare(String(b.time || ""));
        });
        return list;
    }

    function saveReminders() {
        remSaveProc.exec([
            "python3", "-c",
            "import os,sys; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); f=p+'.tmp'; open(f,'w',encoding='utf-8').write(sys.argv[2]+'\\n'); os.replace(f,p)",
            win.remindersPath,
            JSON.stringify(win.reminders, null, 2)
        ]);
    }

    function addReminder() {
        const title = remTitleInput.text.trim();
        if (!title) return;
        const normTime = normalizeTime(remTimeInput.text) || defaultAlarmTime();
        const next = win.reminders.slice();
        next.push({
            id: String(Date.now()) + "-" + Math.random().toString(36).slice(2, 6),
            date: win.selectedDateStr,
            time: normTime,
            title: title,
            done: false,
            fired: false
        });
        win.reminders = next;
        remTitleInput.text = "";
        remTimeInput.text = normTime;
        saveReminders();
    }

    function toggleReminderDone(id) {
        const next = [];
        for (let i = 0; i < win.reminders.length; i++) {
            const r = win.reminders[i];
            if (r && r.id === id) {
                const nowDone = !(r.done || r.fired);
                next.push({ id: r.id, date: r.date, time: r.time, title: r.title, done: nowDone, fired: nowDone ? r.fired : false });
            } else if (r) {
                next.push(r);
            }
        }
        win.reminders = next;
        saveReminders();
    }

    function removeReminder(id) {
        win.reminders = win.reminders.filter(r => r && r.id !== id);
        saveReminders();
    }

    function checkDueAlarms() {
        if (!win.reminders || win.reminders.length === 0) return;
        const now = new Date();
        const curDate = fmtDateKey(now.getFullYear(), now.getMonth(), now.getDate());
        const curTime = pad2(now.getHours()) + ":" + pad2(now.getMinutes());
        let changed = false;
        const next = [];

        for (let i = 0; i < win.reminders.length; i++) {
            const r = win.reminders[i];
            if (!r) continue;
            if (!r.done && !r.fired && r.date === curDate && r.time === curTime) {
                changed = true;
                next.push({ id: r.id, date: r.date, time: r.time, title: r.title, done: false, fired: true });
                Quickshell.execDetached([
                    "notify-send", "-u", "critical", "-a", "Reminder",
                    "󰀠 " + r.title, r.time + " · " + r.date
                ]);
                Quickshell.execDetached([
                    "sh", "-c",
                    "pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga >/dev/null 2>&1 || paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga >/dev/null 2>&1 || true"
                ]);
            } else {
                next.push(r);
            }
        }
        if (changed) {
            win.reminders = next;
            saveReminders();
        }
    }

    function monthLabel() {
        return Qt.formatDate(new Date(viewYear, viewMonth, 1), "MMMM yyyy");
    }

    function shiftMonth(delta) {
        let m = viewMonth + delta;
        let y = viewYear;
        if (m < 0) { m = 11; y--; }
        else if (m > 11) { m = 0; y++; }
        viewMonth = m;
        viewYear = y;
    }

    function buildCalendarDays() {
        void win.reminders.length;
        const first = new Date(viewYear, viewMonth, 1);
        const startOffset = (first.getDay() + 6) % 7;
        const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
        const prevDays = new Date(viewYear, viewMonth, 0).getDate();
        const tStr = win.todayKey();
        const cells = [];
        for (let i = 0; i < 42; i++) {
            const num = i - startOffset + 1;
            if (num <= 0) {
                cells.push({ day: prevDays + num, dateStr: "", inMonth: false, isToday: false, isSelected: false, hasReminder: false });
            } else if (num > daysInMonth) {
                cells.push({ day: num - daysInMonth, dateStr: "", inMonth: false, isToday: false, isSelected: false, hasReminder: false });
            } else {
                const ds = fmtDateKey(viewYear, viewMonth, num);
                cells.push({
                    day: num,
                    dateStr: ds,
                    inMonth: true,
                    isToday: ds === tStr,
                    isSelected: ds === win.selectedDateStr,
                    hasReminder: win.hasActiveReminderFor(ds)
                });
            }
        }
        return cells;
    }

    Component.onCompleted: remTimeInput.text = defaultAlarmTime()

    Timer {
        interval: 1000
        running: win.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const now = new Date();
            win.bigClock = Qt.formatDateTime(now, "HH:mm");
            win.bigSec = Qt.formatDateTime(now, "ss");
            win.fullDate = Qt.formatDateTime(now, "dddd, d MMMM yyyy");
        }
    }

    Process {
        id: remSaveProc
    }

    FileView {
        id: remindersFile
        path: win.remindersPath
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (Array.isArray(parsed)) win.reminders = parsed;
            } catch (e) {
                // Ignore malformed JSON on first run
            }
            win.checkDueAlarms();
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: win.shell.clockOpen = false
    }

    Rectangle {
        id: card
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            topMargin: 12
        }
        width: 636
        height: 432
        radius: 14
        color: Theme.voidBg
        border.width: 1
        border.color: Theme.rim
        opacity: win.shell.clockOpen ? 1.0 : 0.0

        transform: Translate {
            y: win.shell.clockOpen ? 0 : -56
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        Keys.onEscapePressed: win.shell.clockOpen = false

        MouseArea {
            anchors.fill: parent
            onClicked: function(m) { m.accepted = true; }
        }

        // Top specular rim
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 24
            radius: 13
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.sheen }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // TOP: Digital Clock Header
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 64
                radius: 10
                color: Theme.glassBg
                border.width: 1
                border.color: Theme.rim

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    spacing: 14

                    RowLayout {
                        spacing: 4
                        Text {
                            text: win.bigClock
                            color: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 32
                            font.weight: Font.Light
                            font.letterSpacing: 1.0
                        }
                        Text {
                            text: ":" + win.bigSec
                            color: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: 15
                            font.weight: Font.Medium
                            Layout.alignment: Qt.AlignBottom
                            Layout.bottomMargin: 5
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: win.fullDate
                        color: Theme.text
                        font.family: Theme.fontSans
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                }
            }

            // BOTTOM: Interactive Calendar + (Media Player & Date Reminders)
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                // LEFT: Selectable Calendar with Reminder Dots
                Rectangle {
                    Layout.preferredWidth: 274
                    Layout.fillHeight: true
                    radius: 10
                    color: Theme.glassBg
                    border.width: 1
                    border.color: Theme.rim

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: win.monthLabel()
                                color: Theme.text
                                font.family: Theme.fontSans
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Rectangle {
                                width: 24; height: 24; radius: 6
                                color: prevHov.hovered ? Theme.elevatedBg : "transparent"
                                Text { anchors.centerIn: parent; text: "‹"; color: Theme.text; font.pixelSize: 15 }
                                HoverHandler { id: prevHov; cursorShape: Qt.PointingHandCursor }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.shiftMonth(-1) }
                            }
                            Rectangle {
                                width: 24; height: 24; radius: 6
                                color: todayHov.hovered ? Theme.elevatedBg : "transparent"
                                Text { anchors.centerIn: parent; text: "•"; color: Theme.accent; font.pixelSize: 15 }
                                HoverHandler { id: todayHov; cursorShape: Qt.PointingHandCursor }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const d = new Date();
                                        win.viewYear = d.getFullYear();
                                        win.viewMonth = d.getMonth();
                                        win.selectedDateStr = win.todayKey();
                                    }
                                }
                            }
                            Rectangle {
                                width: 24; height: 24; radius: 6
                                color: nextHov.hovered ? Theme.elevatedBg : "transparent"
                                Text { anchors.centerIn: parent; text: "›"; color: Theme.text; font.pixelSize: 15 }
                                HoverHandler { id: nextHov; cursorShape: Qt.PointingHandCursor }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.shiftMonth(1) }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            rowSpacing: 4
                            columnSpacing: 4

                            Repeater {
                                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                                Text {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    color: Theme.muted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }
                            }

                            Repeater {
                                model: win.buildCalendarDays()
                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    radius: 7
                                    color: modelData.isSelected
                                        ? Theme.accent
                                        : (dayHov.hovered && modelData.inMonth ? Theme.elevatedBg : "transparent")
                                    border.width: modelData.isToday && !modelData.isSelected ? 1 : 0
                                    border.color: Theme.accent

                                    Text {
                                        anchors.centerIn: parent
                                        anchors.verticalCenterOffset: modelData.hasReminder ? -2 : 0
                                        text: modelData.day
                                        color: modelData.isSelected
                                            ? Theme.accentFg
                                            : (modelData.isToday ? Theme.accent : (modelData.inMonth ? Theme.text : Theme.muted))
                                        opacity: modelData.inMonth ? 1.0 : 0.35
                                        font.family: Theme.fontSans
                                        font.pixelSize: 12
                                        font.weight: (modelData.isSelected || modelData.isToday) ? Font.Bold : Font.Normal
                                    }

                                    Rectangle {
                                        visible: modelData.hasReminder
                                        anchors { bottom: parent.bottom; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
                                        width: 4; height: 4; radius: 2
                                        color: modelData.isSelected ? Theme.accentFg : Theme.accent
                                    }

                                    HoverHandler {
                                        id: dayHov
                                        enabled: modelData.inMonth
                                        cursorShape: modelData.inMonth ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: modelData.inMonth
                                        cursorShape: modelData.inMonth ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (modelData.dateStr) win.selectedDateStr = modelData.dateStr;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // RIGHT: Media Player + Date Reminders / Alarms
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    Rectangle {
                        id: mediaCard
                        Layout.fillWidth: true
                        Layout.preferredHeight: 110
                        radius: 10
                        color: Theme.glassBg
                        border.width: 1
                        border.color: Theme.rim

                        property int posTick: 0
                        readonly property real trackLen: (win.player && win.player.length > 0) ? win.player.length : 0
                        readonly property real trackPos: {
                            const _t = posTick;
                            return (win.player && win.player.position >= 0) ? win.player.position : 0;
                        }

                        function fmtSecs(sec) {
                            const s = Math.max(0, Math.floor(sec || 0));
                            const m = Math.floor(s / 60);
                            const r = s % 60;
                            return m + ":" + (r < 10 ? "0" : "") + r;
                        }

                        Timer {
                            interval: 1000
                            repeat: true
                            running: win.visible && !!win.player && win.player.playbackState === MprisPlaybackState.Playing
                            onTriggered: mediaCard.posTick++
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 64
                                Layout.preferredHeight: 64
                                radius: 8
                                color: Theme.elevatedBg
                                clip: true
                                Image {
                                    anchors.fill: parent
                                    source: win.player && win.player.trackArtUrl ? win.player.trackArtUrl : ""
                                    fillMode: Image.PreserveAspectCrop
                                    visible: status === Image.Ready
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: !(win.player && win.player.trackArtUrl)
                                    text: "󰎈"
                                    color: Theme.accent
                                    font.family: Theme.fontMono
                                    font.pixelSize: 22
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    text: win.player && win.player.trackTitle ? win.player.trackTitle : "Nothing playing"
                                    color: Theme.text
                                    font.family: Theme.fontSans
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: win.player && win.player.trackArtist ? win.player.trackArtist : "MPRIS idle"
                                    color: Theme.muted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                                ColumnLayout {
                                    visible: mediaCard.trackLen > 0
                                    Layout.fillWidth: true
                                    Layout.topMargin: 2
                                    spacing: 2
                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 3
                                        radius: 2
                                        color: Theme.elevatedBg
                                        Rectangle {
                                            height: parent.height
                                            radius: 2
                                            color: Theme.accent
                                            width: mediaCard.trackLen > 0
                                                ? Math.min(parent.width, Math.max(0, parent.width * (mediaCard.trackPos / mediaCard.trackLen)))
                                                : 0
                                        }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: mediaCard.fmtSecs(mediaCard.trackPos)
                                            color: Theme.muted
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            Layout.fillWidth: true
                                        }
                                        Text {
                                            text: mediaCard.fmtSecs(mediaCard.trackLen)
                                            color: Theme.muted
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                        }
                                    }
                                }
                                RowLayout {
                                    spacing: 8
                                    Layout.topMargin: 2
                                    Rectangle {
                                        width: 26; height: 24; radius: 6
                                        color: pHov.hovered ? Theme.elevatedBg : "transparent"
                                        Text { anchors.centerIn: parent; text: "󰒮"; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 14 }
                                        HoverHandler { id: pHov; cursorShape: Qt.PointingHandCursor }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (win.player) win.player.previous() }
                                    }
                                    Rectangle {
                                        width: 30; height: 24; radius: 6
                                        color: Theme.accent
                                        Text {
                                            anchors.centerIn: parent
                                            text: win.player && win.player.playbackState === MprisPlaybackState.Playing ? "󰏤" : "󰐊"
                                            color: Theme.accentFg
                                            font.family: Theme.fontMono
                                            font.pixelSize: 14
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (win.player) win.player.togglePlaying() }
                                    }
                                    Rectangle {
                                        width: 26; height: 24; radius: 6
                                        color: nHov.hovered ? Theme.elevatedBg : "transparent"
                                        Text { anchors.centerIn: parent; text: "󰒭"; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 14 }
                                        HoverHandler { id: nHov; cursorShape: Qt.PointingHandCursor }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (win.player) win.player.next() }
                                    }
                                }
                            }
                        }
                    }

                    // Calendar Reminders & Alarms Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 10
                        color: Theme.glassBg
                        border.width: 1
                        border.color: (remTitleInput.activeFocus || remTimeInput.activeFocus) ? Theme.accent : Theme.rim

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 7

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 20
                                Layout.maximumHeight: 20
                                spacing: 6

                                Text {
                                    text: "Reminders"
                                    color: Theme.text
                                    font.family: Theme.fontSans
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    text: "· " + win.selectedDatePretty()
                                    color: Theme.accent
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    Layout.fillWidth: true
                                }

                                Text {
                                    readonly property var dayItems: win.remindersForSelectedDate()
                                    text: dayItems.length > 0 ? String(dayItems.length) : ""
                                    color: Theme.muted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                }
                            }

                            // Inline Alarm Time + Reminder Input
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 28
                                Layout.maximumHeight: 28
                                spacing: 6

                                Rectangle {
                                    Layout.preferredWidth: 56
                                    Layout.preferredHeight: 28
                                    radius: 7
                                    color: Theme.surfaceSoft
                                    border.width: 1
                                    border.color: remTimeInput.activeFocus ? Theme.accent : Theme.rim

                                    TextInput {
                                        id: remTimeInput
                                        anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                                        horizontalAlignment: TextInput.AlignHCenter
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.text
                                        selectionColor: Theme.accentSoft
                                        selectedTextColor: Theme.text
                                        font.family: Theme.fontMono
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        maximumLength: 5
                                        text: win.defaultAlarmTime()
                                        Keys.onReturnPressed: win.addReminder()
                                        Keys.onEscapePressed: win.shell.clockOpen = false
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 28
                                    radius: 7
                                    color: Theme.surfaceSoft
                                    border.width: 1
                                    border.color: remTitleInput.activeFocus ? Theme.accent : Theme.rim

                                    TextInput {
                                        id: remTitleInput
                                        anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.text
                                        selectionColor: Theme.accentSoft
                                        selectedTextColor: Theme.text
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                        clip: true
                                        Keys.onReturnPressed: win.addReminder()
                                        Keys.onEscapePressed: win.shell.clockOpen = false
                                        Text {
                                            visible: remTitleInput.text.length === 0
                                            anchors { verticalCenter: parent.verticalCenter; left: parent.left }
                                            text: "Set alarm reminder..."
                                            color: Theme.muted
                                            font.family: Theme.fontSans
                                            font.pixelSize: 11
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    radius: 7
                                    color: addRemHov.hovered ? Theme.secondary : Theme.accent
                                    Text {
                                        anchors.centerIn: parent
                                        text: "+"
                                        color: Theme.accentFg
                                        font.family: Theme.fontSans
                                        font.pixelSize: 15
                                        font.weight: Font.Bold
                                    }
                                    HoverHandler { id: addRemHov; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.addReminder()
                                    }
                                }
                            }

                            // Reminders list for selected date
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                ListView {
                                    id: remList
                                    anchors.fill: parent
                                    clip: true
                                    spacing: 4
                                    model: win.remindersForSelectedDate()

                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool isComplete: Boolean(modelData && (modelData.done || modelData.fired))

                                        width: remList.width
                                        height: 28
                                        radius: 7
                                        color: remHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                                        border.width: 1
                                        border.color: Theme.rim

                                        HoverHandler { id: remHov }

                                        RowLayout {
                                            anchors { fill: parent; leftMargin: 7; rightMargin: 6 }
                                            spacing: 7

                                            Rectangle {
                                                Layout.preferredWidth: 42
                                                Layout.preferredHeight: 19
                                                radius: 5
                                                color: isComplete ? Theme.trackBg : Theme.accentSoft
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.time || "--:--"
                                                    color: isComplete ? Theme.muted : Theme.accent
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    font.weight: Font.DemiBold
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.title || ""
                                                color: isComplete ? Theme.muted : Theme.text
                                                font.family: Theme.fontSans
                                                font.pixelSize: 11
                                                font.strikeout: isComplete
                                                elide: Text.ElideRight
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.toggleReminderDone(modelData.id)
                                                }
                                            }

                                            Rectangle {
                                                visible: remHov.hovered
                                                Layout.preferredWidth: 18
                                                Layout.preferredHeight: 18
                                                radius: 5
                                                color: delRemHov.hovered ? Theme.dangerSoft : "transparent"
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "×"
                                                    color: delRemHov.hovered ? Theme.crit : Theme.muted
                                                    font.family: Theme.fontSans
                                                    font.pixelSize: 13
                                                }
                                                HoverHandler { id: delRemHov; cursorShape: Qt.PointingHandCursor }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.removeReminder(modelData.id)
                                                }
                                            }
                                        }
                                    }
                                }

                                Text {
                                    visible: win.remindersForSelectedDate().length === 0
                                    anchors.centerIn: parent
                                    text: "No alarms for " + win.selectedDatePretty()
                                    color: Theme.muted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
