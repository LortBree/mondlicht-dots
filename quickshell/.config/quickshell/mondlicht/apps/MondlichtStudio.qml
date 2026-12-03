import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

FloatingWindow {
    id: win
    required property var shell
    required property var backend

    title: "Folio"
    implicitWidth: 780
    implicitHeight: 520
    minimumSize: Qt.size(660, 440)
    color: "transparent"
    visible: true

    onClosed: win.shell.studioOpen = false

    readonly property string dataDir: Quickshell.env("HOME") + "/.local/share/mondlicht"
    readonly property string notesPath: dataDir + "/notes.md"
    readonly property string tasksPath: dataDir + "/tasks.json"

    property bool _notesInitializing: false
    property bool _notesDirty: false
    property bool _notesSaving: false
    property bool _copiedBadge: false
    property bool _confirmClearNotes: false

    property var tasks: []

    readonly property bool _hasShellFocus: !!(win.shell && win.shell.focusRunning !== undefined)
    property bool _localRunning: false
    property int _localTotalSec: 1500
    property int _localRemainingSec: 1500
    property string _localLabel: "Deep Focus"

    readonly property bool focusRunning: _hasShellFocus ? Boolean(win.shell.focusRunning) : _localRunning
    readonly property int focusTotalSec: {
        const v = _hasShellFocus ? Number(win.shell.focusTotalSec) : _localTotalSec;
        return (isFinite(v) && v > 0) ? Math.round(v) : 1500;
    }
    readonly property int focusRemainingSec: {
        const v = _hasShellFocus ? Number(win.shell.focusRemainingSec) : _localRemainingSec;
        return (isFinite(v) && v >= 0) ? Math.round(v) : focusTotalSec;
    }
    readonly property string focusLabel: {
        const v = _hasShellFocus ? win.shell.focusLabel : _localLabel;
        return (typeof v === "string" && v.length > 0) ? v : "Deep Focus";
    }
    readonly property real focusProgress: focusTotalSec > 0
        ? Math.max(0.0, Math.min(1.0, (focusTotalSec - focusRemainingSec) / focusTotalSec))
        : 0.0

    readonly property int doneTaskCount: {
        let c = 0;
        for (let i = 0; i < tasks.length; i++) {
            if (tasks[i] && tasks[i].done) c++;
        }
        return c;
    }

    function fmtClock(sec) {
        const s = Math.max(0, Math.floor(sec));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r;
    }

    function setFocusState(running, totalSec, remainingSec, label) {
        if (_hasShellFocus) {
            if (totalSec !== undefined) win.shell.focusTotalSec = totalSec;
            if (remainingSec !== undefined) win.shell.focusRemainingSec = remainingSec;
            if (label !== undefined) win.shell.focusLabel = label;
            if (running !== undefined) win.shell.focusRunning = running;
        } else {
            if (totalSec !== undefined) _localTotalSec = totalSec;
            if (remainingSec !== undefined) _localRemainingSec = remainingSec;
            if (label !== undefined) _localLabel = label;
            if (running !== undefined) _localRunning = running;
        }
        eclipseCanvas.requestPaint();
    }

    function toggleFocus() {
        if (focusRemainingSec <= 0) {
            setFocusState(true, focusTotalSec, focusTotalSec, undefined);
        } else {
            setFocusState(!focusRunning, undefined, undefined, undefined);
        }
    }

    function selectPreset(secs) {
        setFocusState(false, secs, secs, undefined);
    }

    function resetFocus() {
        setFocusState(false, focusTotalSec, focusTotalSec, undefined);
    }

    function saveNotesNow() {
        if (!win._notesDirty && !notesSaveTimer.running) return;
        notesSaveTimer.stop();
        win._notesDirty = false;
        win._notesSaving = true;
        notesSaveProc.exec([
            "python3", "-c",
            "import os,sys; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); f=p+'.tmp'; open(f,'w',encoding='utf-8').write(sys.argv[2]); os.replace(f,p)",
            win.notesPath,
            notesEdit.text
        ]);
    }

    function saveTasks() {
        tasksSaveProc.exec([
            "python3", "-c",
            "import os,sys; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); f=p+'.tmp'; open(f,'w',encoding='utf-8').write(sys.argv[2]+'\\n'); os.replace(f,p)",
            win.tasksPath,
            JSON.stringify(win.tasks, null, 2)
        ]);
    }

    function addTask() {
        const t = taskInput.text.trim();
        if (!t) return;
        const next = win.tasks.slice();
        next.unshift({
            id: String(Date.now()) + "-" + Math.random().toString(36).slice(2, 6),
            text: t,
            done: false,
            priority: "normal"
        });
        win.tasks = next;
        taskInput.text = "";
        saveTasks();
    }

    function toggleTask(idx) {
        if (idx < 0 || idx >= win.tasks.length) return;
        const next = win.tasks.slice();
        const cur = next[idx];
        next[idx] = { id: cur.id, text: cur.text, done: !cur.done, priority: cur.priority || "normal" };
        win.tasks = next;
        saveTasks();
    }

    function removeTask(idx) {
        if (idx < 0 || idx >= win.tasks.length) return;
        const next = win.tasks.slice();
        next.splice(idx, 1);
        win.tasks = next;
        saveTasks();
    }

    function clearDoneTasks() {
        const next = win.tasks.filter(t => t && !t.done);
        if (next.length === win.tasks.length) return;
        win.tasks = next;
        saveTasks();
    }

    Timer {
        interval: 1000
        running: !win._hasShellFocus && win._localRunning
        repeat: true
        onTriggered: {
            if (win._localRemainingSec > 1) {
                win._localRemainingSec--;
            } else {
                win._localRemainingSec = 0;
                win._localRunning = false;
                Quickshell.execDetached(["notify-send", "-a", "Folio", "Focus Complete", win.focusLabel]);
            }
            eclipseCanvas.requestPaint();
        }
    }

    Timer {
        id: notesSaveTimer
        interval: 450
        repeat: false
        onTriggered: win.saveNotesNow()
    }

    Timer {
        id: copiedResetTimer
        interval: 1500
        repeat: false
        onTriggered: win._copiedBadge = false
    }

    Timer {
        id: clearConfirmTimer
        interval: 2500
        repeat: false
        onTriggered: win._confirmClearNotes = false
    }

    Process {
        id: notesSaveProc
        onExited: win._notesSaving = false
    }

    Process {
        id: tasksSaveProc
    }

    FileView {
        id: notesFile
        path: win.notesPath
        onLoaded: {
            if (!win._notesDirty) {
                win._notesInitializing = true;
                notesEdit.text = text();
                win._notesInitializing = false;
            }
        }
    }

    FileView {
        id: tasksFile
        path: win.tasksPath
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (Array.isArray(parsed)) win.tasks = parsed;
            } catch (e) {
                // Keep empty list on first run or malformed JSON
            }
        }
    }

    Connections {
        target: win.shell
        ignoreUnknownSignals: true
        function onFocusRemainingSecChanged() { eclipseCanvas.requestPaint(); }
        function onFocusTotalSecChanged() { eclipseCanvas.requestPaint(); }
        function onFocusRunningChanged() { eclipseCanvas.requestPaint(); }
        function onFocusLabelChanged() {
            if (!focusLabelInput.activeFocus && focusLabelInput.text !== win.focusLabel) {
                focusLabelInput.text = win.focusLabel;
            }
        }
    }

    Connections {
        target: Theme
        function onIsLightChanged() { eclipseCanvas.requestPaint(); }
        function onAccentChanged() { eclipseCanvas.requestPaint(); }
        function onSecondaryChanged() { eclipseCanvas.requestPaint(); }
    }

    Component.onCompleted: {
        focusLabelInput.text = win.focusLabel;
        eclipseCanvas.requestPaint();
    }

    Component.onDestruction: {
        if (win._notesDirty) {
            notesSaveTimer.stop();
            win._notesDirty = false;
            Quickshell.execDetached([
                "python3", "-c",
                "import os,sys; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); f=p+'.tmp'; open(f,'w',encoding='utf-8').write(sys.argv[2]); os.replace(f,p)",
                win.notesPath,
                notesEdit.text
            ]);
        }
    }

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.voidBg
        border.width: 1
        border.color: Theme.rim
        clip: true
        focus: true

        Keys.onEscapePressed: win.shell.studioOpen = false

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Left Sidebar: Focus Timer + Clean Tasks Checklist
            Rectangle {
                Layout.preferredWidth: 256
                Layout.fillHeight: true
                color: Theme.glassBg

                ColumnLayout {
                    anchors { fill: parent; margins: 18 }
                    spacing: 14

                    // Radial Eclipse Focus Ring
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 118
                        Layout.preferredHeight: 118

                        Canvas {
                            id: eclipseCanvas
                            anchors.fill: parent
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.reset();
                                const cx = width / 2;
                                const cy = height / 2;
                                const r = Math.min(cx, cy) - 8;
                                const startA = -Math.PI / 2;
                                const done = (win.focusRemainingSec === 0);
                                const prog = done ? 1.0 : win.focusProgress;
                                const endA = startA + Math.PI * 2 * prog;

                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                ctx.lineWidth = 5;
                                ctx.strokeStyle = String(Theme.trackBg);
                                ctx.stroke();

                                if (prog > 0.002) {
                                    const arcCol = done ? Theme.ok : (win.focusRunning ? Theme.accent : Theme.secondary);
                                    ctx.beginPath();
                                    ctx.arc(cx, cy, r, startA, endA);
                                    ctx.lineWidth = 5;
                                    ctx.lineCap = "round";
                                    ctx.strokeStyle = String(arcCol);
                                    ctx.stroke();

                                    const hx = cx + Math.cos(endA) * r;
                                    const hy = cy + Math.sin(endA) * r;
                                    ctx.beginPath();
                                    ctx.arc(hx, hy, 4.5, 0, Math.PI * 2);
                                    ctx.fillStyle = String(Qt.rgba(arcCol.r, arcCol.g, arcCol.b, 0.30));
                                    ctx.fill();

                                    ctx.beginPath();
                                    ctx.arc(hx, hy, 2.5, 0, Math.PI * 2);
                                    ctx.fillStyle = String(arcCol);
                                    ctx.fill();
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 1
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: win.fmtClock(win.focusRemainingSec)
                                color: Theme.text
                                font.family: Theme.fontMono
                                font.pixelSize: 22
                                font.weight: Font.Bold
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: win.focusRemainingSec === 0 ? "DONE" : (win.focusRunning ? "FOCUS" : "PAUSED")
                                color: win.focusRemainingSec === 0 ? Theme.ok : (win.focusRunning ? Theme.accent : Theme.muted)
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.toggleFocus()
                        }
                    }

                    // Minimal borderless session title
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        TextInput {
                            id: focusLabelInput
                            Layout.fillWidth: true
                            horizontalAlignment: TextInput.AlignHCenter
                            color: Theme.text
                            selectionColor: Theme.accentSoft
                            selectedTextColor: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            clip: true
                            onTextEdited: win.setFocusState(undefined, undefined, undefined, text)
                            Keys.onReturnPressed: frame.forceActiveFocus()
                            Keys.onEscapePressed: win.shell.studioOpen = false
                            Text {
                                visible: focusLabelInput.text.length === 0
                                anchors.centerIn: parent
                                text: "Session title..."
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: 24
                            Layout.rightMargin: 24
                            Layout.preferredHeight: 1
                            color: focusLabelInput.activeFocus ? Theme.accent : Theme.rim
                        }
                    }

                    // Preset pills + Start / Reset
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [
                                { label: "15m", secs: 900 },
                                { label: "25m", secs: 1500 },
                                { label: "50m", secs: 3000 }
                            ]
                            Rectangle {
                                required property var modelData
                                readonly property bool active: win.focusTotalSec === modelData.secs
                                Layout.fillWidth: true
                                Layout.preferredHeight: 26
                                radius: 7
                                color: active ? Theme.accentSoft : (preHov.hovered ? Theme.elevatedBg : "transparent")
                                border.width: 1
                                border.color: active ? Theme.accent : Theme.rim
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: active ? Theme.accent : Theme.muted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.weight: active ? Font.Bold : Font.Medium
                                }
                                HoverHandler { id: preHov; cursorShape: Qt.PointingHandCursor }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.selectPreset(modelData.secs)
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 30
                            radius: 8
                            color: startHov.hovered ? Theme.secondary : Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: win.focusRunning ? "Pause" : (win.focusRemainingSec === 0 ? "Restart" : "Start Focus")
                                color: Theme.accentFg
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                            HoverHandler { id: startHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.toggleFocus()
                            }
                        }
                        Rectangle {
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            radius: 8
                            color: rstHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                            border.width: 1
                            border.color: Theme.rim
                            Text {
                                anchors.centerIn: parent
                                text: "󰑐"
                                color: Theme.text
                                font.family: Theme.fontMono
                                font.pixelSize: 13
                            }
                            HoverHandler { id: rstHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.resetFocus()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Theme.rim
                    }

                    // Minimal Tasks Checklist
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Text {
                            text: "Tasks"
                            color: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: win.doneTaskCount + "/" + win.tasks.length
                            color: Theme.muted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: win.doneTaskCount > 0
                            text: "Clear"
                            color: clrDoneHov.hovered ? Theme.text : Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            HoverHandler { id: clrDoneHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.clearDoneTasks()
                            }
                        }
                    }

                    // Minimal inline task input
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            TextInput {
                                id: taskInput
                                Layout.fillWidth: true
                                Layout.preferredHeight: 24
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.text
                                selectionColor: Theme.accentSoft
                                selectedTextColor: Theme.text
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                clip: true
                                Keys.onReturnPressed: win.addTask()
                                Keys.onEscapePressed: win.shell.studioOpen = false
                                Text {
                                    visible: taskInput.text.length === 0
                                    anchors { verticalCenter: parent.verticalCenter; left: parent.left }
                                    text: "+ Add task..."
                                    color: Theme.muted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                }
                            }
                            Text {
                                visible: taskInput.text.trim().length > 0
                                text: "↵"
                                color: Theme.accent
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.addTask()
                                }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: taskInput.activeFocus ? Theme.accent : Theme.rim
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: taskList
                            anchors.fill: parent
                            spacing: 2
                            clip: true
                            model: win.tasks

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool isDone: Boolean(modelData && modelData.done)

                                width: taskList.width
                                height: 30
                                radius: 7
                                color: rowHov.hovered ? Theme.elevatedBg : "transparent"

                                HoverHandler { id: rowHov }

                                RowLayout {
                                    anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
                                    spacing: 8

                                    // Circular Spring Check
                                    Rectangle {
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                        radius: 8
                                        color: isDone ? Theme.accent : "transparent"
                                        border.width: 1.4
                                        border.color: isDone ? Theme.accent : Theme.muted

                                        Text {
                                            visible: isDone
                                            anchors.centerIn: parent
                                            text: "✓"
                                            color: Theme.accentFg
                                            font.family: Theme.fontSans
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.toggleTask(index)
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData ? (modelData.text || "") : ""
                                        color: isDone ? Theme.muted : Theme.text
                                        font.family: Theme.fontSans
                                        font.pixelSize: 12
                                        font.strikeout: isDone
                                        elide: Text.ElideRight
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.toggleTask(index)
                                        }
                                    }

                                    Rectangle {
                                        visible: rowHov.hovered
                                        Layout.preferredWidth: 18
                                        Layout.preferredHeight: 18
                                        radius: 5
                                        color: delHov.hovered ? Theme.dangerSoft : "transparent"
                                        Text {
                                            anchors.centerIn: parent
                                            text: "×"
                                            color: delHov.hovered ? Theme.crit : Theme.muted
                                            font.family: Theme.fontSans
                                            font.pixelSize: 13
                                        }
                                        HoverHandler { id: delHov; cursorShape: Qt.PointingHandCursor }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.removeTask(index)
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            visible: win.tasks.length === 0
                            anchors.centerIn: parent
                            text: "No tasks yet"
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                        }
                    }
                }
            }

            // 1px vertical hairline divider
            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: Theme.rim
            }

            // Right Spacious Writing Sheet
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors { fill: parent; margins: 22 }
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: "Folio"
                            color: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }

                        Text {
                            readonly property int words: notesEdit.text.trim().length === 0 ? 0 : notesEdit.text.trim().split(/\s+/).length
                            readonly property int lines: notesEdit.text.length === 0 ? 0 : notesEdit.text.split("\n").length
                            readonly property string saveLbl: win._notesSaving ? "Saving…" : (win._notesDirty ? "Editing" : "Saved")
                            text: words + " words · " + lines + " lines · " + saveLbl
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            Layout.preferredWidth: copyLbl.implicitWidth + 18
                            Layout.preferredHeight: 26
                            radius: 7
                            color: win._copiedBadge ? Theme.okSoft : (copyHov.hovered ? Theme.elevatedBg : Theme.glassBg)
                            border.width: 1
                            border.color: win._copiedBadge ? Theme.ok : Theme.rim
                            Text {
                                id: copyLbl
                                anchors.centerIn: parent
                                text: win._copiedBadge ? "Copied" : "Copy"
                                color: win._copiedBadge ? Theme.ok : Theme.text
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                            HoverHandler { id: copyHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached([
                                        "python3", "-c",
                                        "import subprocess,sys; subprocess.run(['wl-copy'], input=sys.argv[1].encode('utf-8'))",
                                        notesEdit.text
                                    ]);
                                    win._copiedBadge = true;
                                    copiedResetTimer.restart();
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: clrNotesLbl.implicitWidth + 18
                            Layout.preferredHeight: 26
                            radius: 7
                            color: win._confirmClearNotes ? Theme.dangerSoft : (clrHov.hovered ? Theme.elevatedBg : Theme.glassBg)
                            border.width: 1
                            border.color: win._confirmClearNotes ? Theme.crit : Theme.rim
                            opacity: notesEdit.text.length > 0 ? 1.0 : 0.45
                            Text {
                                id: clrNotesLbl
                                anchors.centerIn: parent
                                text: win._confirmClearNotes ? "Confirm?" : "Clear"
                                color: win._confirmClearNotes ? Theme.crit : Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                            HoverHandler { id: clrHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                enabled: notesEdit.text.length > 0
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!win._confirmClearNotes) {
                                        win._confirmClearNotes = true;
                                        clearConfirmTimer.restart();
                                    } else {
                                        win._confirmClearNotes = false;
                                        clearConfirmTimer.stop();
                                        notesEdit.text = "";
                                        win.saveNotesNow();
                                    }
                                }
                            }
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
                                onClicked: win.shell.studioOpen = false
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Theme.rim
                    }

                    Flickable {
                        id: notesFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: Math.max(height, notesEdit.paintedHeight)
                        clip: true

                        TextEdit {
                            id: notesEdit
                            width: notesFlick.width
                            height: Math.max(notesFlick.height, paintedHeight)
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            color: Theme.text
                            selectionColor: Theme.accentSoft
                            selectedTextColor: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                            onTextChanged: {
                                if (!win._notesInitializing) {
                                    win._notesDirty = true;
                                    notesSaveTimer.restart();
                                }
                            }
                            onCursorRectangleChanged: {
                                const r = cursorRectangle;
                                if (r.y < notesFlick.contentY) {
                                    notesFlick.contentY = r.y;
                                } else if (r.y + r.height > notesFlick.contentY + notesFlick.height) {
                                    notesFlick.contentY = r.y + r.height - notesFlick.height;
                                }
                            }
                            Keys.onEscapePressed: win.shell.studioOpen = false
                        }

                        Text {
                            visible: notesEdit.text.length === 0
                            text: "Start writing notes...\nAuto-saves to ~/.local/share/mondlicht/notes.md"
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 13
                            wrapMode: Text.Wrap
                            width: parent.width
                        }
                    }
                }
            }
        }
    }
}
