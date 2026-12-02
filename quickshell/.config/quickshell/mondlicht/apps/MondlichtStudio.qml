import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

FloatingWindow {
    id: win
    required property var shell
    required property var backend

    title: "Mondlicht Studio"
    implicitWidth: 780
    implicitHeight: 540
    minimumSize: Qt.size(680, 460)
    color: "transparent"
    visible: true

    onClosed: win.shell.studioOpen = false

    readonly property string dataDir: Quickshell.env("HOME") + "/.local/share/mondlicht"
    readonly property string notesPath: dataDir + "/notes.md"
    readonly property string tasksPath: dataDir + "/tasks.json"

    // Notes state
    property bool _notesInitializing: false
    property bool _notesDirty: false
    property bool _notesSaving: false
    property bool _copiedBadge: false
    property bool _confirmClearNotes: false

    // Tasks state
    property var tasks: []

    // Focus timer bridge (drives shell.qml state when wired; local fallback otherwise)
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

    function cycleTaskPriority(idx) {
        if (idx < 0 || idx >= win.tasks.length) return;
        const next = win.tasks.slice();
        const cur = next[idx];
        const nextPrio = (cur.priority === "focus") ? "normal" : "focus";
        next[idx] = { id: cur.id, text: cur.text, done: Boolean(cur.done), priority: nextPrio };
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

    // Fallback ticker used only when shell.qml does not yet own focusRunning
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
                Quickshell.execDetached(["notify-send", "-a", "Mondlicht Studio", "Focus Complete", win.focusLabel]);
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
        focus: true

        Keys.onEscapePressed: win.shell.studioOpen = false

        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 28
            radius: Math.max(2, Theme.radius - 1)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.sheen }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        ColumnLayout {
            anchors { fill: parent; margins: 16 }
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    width: 28; height: 28
                    radius: Math.max(6, Theme.radius - 3)
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Theme.accent
                    Text {
                        anchors.centerIn: parent
                        text: "󰏫"
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: 14
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        text: "Mondlicht Studio"
                        color: Theme.text
                        font.family: Theme.fontSans
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }
                    Text {
                        text: "Scratchpad, Tasks & Eclipse Focus"
                        color: Theme.muted
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                    }
                }

                Rectangle {
                    visible: win._notesSaving || win._notesDirty
                    implicitWidth: saveStateLbl.implicitWidth + 14
                    implicitHeight: 22
                    radius: 11
                    color: Theme.surfaceSoft
                    border.width: 1
                    border.color: Theme.rim
                    Text {
                        id: saveStateLbl
                        anchors.centerIn: parent
                        text: win._notesSaving ? "Saving…" : "Unsaved"
                        color: Theme.muted
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                    }
                }

                Rectangle {
                    width: 28; height: 28
                    radius: Math.max(6, Theme.radius - 3)
                    color: closeHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                    border.width: 1
                    border.color: Theme.rim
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

            // 2-Column Workspace
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                // Left Column: Markdown Notes Scratchpad
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 380
                    radius: Theme.radius
                    color: Theme.glassBg
                    border.width: 1
                    border.color: Theme.rim

                    ColumnLayout {
                        anchors { fill: parent; margins: 12 }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: "Notes"
                                color: Theme.text
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }

                            Text {
                                readonly property int words: notesEdit.text.trim().length === 0 ? 0 : notesEdit.text.trim().split(/\s+/).length
                                readonly property int lines: notesEdit.text.length === 0 ? 0 : notesEdit.text.split("\n").length
                                text: words + "w · " + lines + "L"
                                color: Theme.muted
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                Layout.fillWidth: true
                            }

                            // Copy All
                            Rectangle {
                                implicitWidth: copyLbl.implicitWidth + 16
                                implicitHeight: 24
                                radius: Math.max(5, Theme.radius - 4)
                                color: win._copiedBadge ? Theme.okSoft : (copyHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                                border.width: 1
                                border.color: win._copiedBadge ? Theme.ok : Theme.rim

                                Text {
                                    id: copyLbl
                                    anchors.centerIn: parent
                                    text: win._copiedBadge ? "Copied" : "Copy All"
                                    color: win._copiedBadge ? Theme.ok : Theme.text
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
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

                            // Clear Notes (2-step safe guard when non-empty)
                            Rectangle {
                                implicitWidth: clrNotesLbl.implicitWidth + 16
                                implicitHeight: 24
                                radius: Math.max(5, Theme.radius - 4)
                                color: win._confirmClearNotes ? Theme.dangerSoft : (clrHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                                border.width: 1
                                border.color: win._confirmClearNotes ? Theme.crit : Theme.rim
                                opacity: notesEdit.text.length > 0 ? 1.0 : 0.45

                                Text {
                                    id: clrNotesLbl
                                    anchors.centerIn: parent
                                    text: win._confirmClearNotes ? "Confirm?" : "Clear"
                                    color: win._confirmClearNotes ? Theme.crit : Theme.muted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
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
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Math.max(6, Theme.radius - 3)
                            color: Theme.surfaceSoft
                            border.width: 1
                            border.color: notesEdit.activeFocus ? Theme.accent : Theme.rim

                            Flickable {
                                id: notesFlick
                                anchors { fill: parent; margins: 10 }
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
                                    font.family: Theme.fontMono
                                    font.pixelSize: 12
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
                                    text: "# Markdown Scratchpad\nAuto-saves to ~/.local/share/mondlicht/notes.md"
                                    color: Theme.muted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    width: parent.width
                                }
                            }
                        }
                    }
                }

                // Right Column: Eclipse Focus Timer + Tasks Checklist
                ColumnLayout {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 344
                    Layout.minimumWidth: 310
                    spacing: 12

                    // Eclipse Focus Timer Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 164
                        radius: Theme.radius
                        color: Theme.glassBg
                        border.width: 1
                        border.color: win.focusRunning ? Theme.accent : Theme.rim

                        RowLayout {
                            anchors { fill: parent; margins: 12 }
                            spacing: 14

                            // Interactive Circular Eclipse Progress Ring
                            Item {
                                Layout.preferredWidth: 118
                                Layout.preferredHeight: 118
                                Layout.alignment: Qt.AlignVCenter

                                Canvas {
                                    id: eclipseCanvas
                                    anchors.fill: parent
                                    onPaint: {
                                        const ctx = getContext("2d");
                                        ctx.reset();
                                        const cx = width / 2;
                                        const cy = height / 2;
                                        const r = Math.min(cx, cy) - 9;
                                        const startA = -Math.PI / 2;
                                        const done = (win.focusRemainingSec === 0);
                                        const prog = done ? 1.0 : win.focusProgress;
                                        const endA = startA + Math.PI * 2 * prog;

                                        // Track ring
                                        ctx.beginPath();
                                        ctx.arc(cx, cy, r, 0, Math.PI * 2);
                                        ctx.lineWidth = 7;
                                        ctx.strokeStyle = String(Theme.trackBg);
                                        ctx.stroke();

                                        // Active progress arc
                                        if (prog > 0.002) {
                                            const arcCol = done ? Theme.ok : (win.focusRunning ? Theme.accent : Theme.secondary);
                                            ctx.beginPath();
                                            ctx.arc(cx, cy, r, startA, endA);
                                            ctx.lineWidth = 7;
                                            ctx.lineCap = "round";
                                            ctx.strokeStyle = String(arcCol);
                                            ctx.stroke();

                                            // Eclipse corona dot at arc head
                                            const hx = cx + Math.cos(endA) * r;
                                            const hy = cy + Math.sin(endA) * r;
                                            ctx.beginPath();
                                            ctx.arc(hx, hy, 5.5, 0, Math.PI * 2);
                                            ctx.fillStyle = String(Qt.rgba(arcCol.r, arcCol.g, arcCol.b, 0.32));
                                            ctx.fill();

                                            ctx.beginPath();
                                            ctx.arc(hx, hy, 3, 0, Math.PI * 2);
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
                                        font.pixelSize: 20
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

                            // Session Label, Presets, Controls
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 8

                                // Editable Focus Session Label
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 28
                                    radius: Math.max(5, Theme.radius - 4)
                                    color: Theme.surfaceSoft
                                    border.width: 1
                                    border.color: focusLabelInput.activeFocus ? Theme.accent : Theme.rim

                                    TextInput {
                                        id: focusLabelInput
                                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.text
                                        selectionColor: Theme.accentSoft
                                        selectedTextColor: Theme.text
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        clip: true
                                        onTextEdited: win.setFocusState(undefined, undefined, undefined, text)
                                        Keys.onReturnPressed: frame.forceActiveFocus()
                                        Keys.onEscapePressed: win.shell.studioOpen = false
                                    }

                                    Text {
                                        visible: focusLabelInput.text.length === 0
                                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 8 }
                                        text: "Focus session label..."
                                        color: Theme.muted
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                    }
                                }

                                // Preset Pills (15m / 25m / 50m)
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
                                            height: 26
                                            radius: Math.max(5, Theme.radius - 4)
                                            color: active ? Theme.accentSoft : (preHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                                            border.width: 1
                                            border.color: active ? Theme.accent : Theme.rim

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.label
                                                color: active ? Theme.accent : Theme.text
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

                                // Start/Pause + Reset
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 30
                                        radius: Math.max(6, Theme.radius - 3)
                                        color: startHov.hovered ? Theme.secondary : Theme.accent
                                        border.width: 1
                                        border.color: Theme.accent

                                        Text {
                                            anchors.centerIn: parent
                                            text: win.focusRunning ? "Pause" : (win.focusRemainingSec === 0 ? "Restart" : "Start")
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
                                        implicitWidth: 60
                                        height: 30
                                        radius: Math.max(6, Theme.radius - 3)
                                        color: rstHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                                        border.width: 1
                                        border.color: Theme.rim

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Reset"
                                            color: Theme.text
                                            font.family: Theme.fontSans
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                        }
                                        HoverHandler { id: rstHov; cursorShape: Qt.PointingHandCursor }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.resetFocus()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Tasks Checklist Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radius
                        color: Theme.glassBg
                        border.width: 1
                        border.color: Theme.rim

                        ColumnLayout {
                            anchors { fill: parent; margins: 12 }
                            spacing: 8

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

                                Rectangle {
                                    visible: win.doneTaskCount > 0
                                    implicitWidth: clrDoneLbl.implicitWidth + 14
                                    implicitHeight: 22
                                    radius: Math.max(5, Theme.radius - 4)
                                    color: clrDoneHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                                    border.width: 1
                                    border.color: Theme.rim

                                    Text {
                                        id: clrDoneLbl
                                        anchors.centerIn: parent
                                        text: "Clear Done"
                                        color: Theme.muted
                                        font.family: Theme.fontSans
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                    }
                                    HoverHandler { id: clrDoneHov; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.clearDoneTasks()
                                    }
                                }
                            }

                            // Quick-Add Input
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 30
                                    radius: Math.max(6, Theme.radius - 3)
                                    color: Theme.surfaceSoft
                                    border.width: 1
                                    border.color: taskInput.activeFocus ? Theme.accent : Theme.rim

                                    TextInput {
                                        id: taskInput
                                        anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.text
                                        selectionColor: Theme.accentSoft
                                        selectedTextColor: Theme.text
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                        clip: true
                                        Keys.onReturnPressed: win.addTask()
                                        Keys.onEscapePressed: win.shell.studioOpen = false
                                    }

                                    Text {
                                        visible: taskInput.text.length === 0
                                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 9 }
                                        text: "Add task (Enter)..."
                                        color: Theme.muted
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                    }
                                }

                                Rectangle {
                                    width: 30; height: 30
                                    radius: Math.max(6, Theme.radius - 3)
                                    color: addHov.hovered ? Theme.secondary : Theme.accent
                                    Text {
                                        anchors.centerIn: parent
                                        text: "+"
                                        color: Theme.accentFg
                                        font.family: Theme.fontSans
                                        font.pixelSize: 15
                                        font.weight: Font.Bold
                                    }
                                    HoverHandler { id: addHov; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.addTask()
                                    }
                                }
                            }

                            // Task List
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                ListView {
                                    id: taskList
                                    anchors.fill: parent
                                    spacing: 5
                                    clip: true
                                    model: win.tasks

                                    delegate: Rectangle {
                                        required property var modelData
                                        required property int index
                                        readonly property bool isDone: Boolean(modelData && modelData.done)
                                        readonly property bool isFocus: modelData && modelData.priority === "focus"

                                        width: taskList.width
                                        height: 34
                                        radius: Math.max(5, Theme.radius - 4)
                                        color: rowHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                                        border.width: 1
                                        border.color: isFocus && !isDone ? Theme.accent : Theme.rim

                                        HoverHandler { id: rowHov }

                                        RowLayout {
                                            anchors { fill: parent; leftMargin: 8; rightMargin: 6 }
                                            spacing: 8

                                            // Checkbox with SpringAnimation check fill
                                            Rectangle {
                                                width: 18; height: 18
                                                radius: Math.max(4, Theme.radius - 6)
                                                color: Theme.trackBg
                                                border.width: 1
                                                border.color: isDone ? Theme.accent : Theme.rim

                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: 16; height: 16
                                                    radius: Math.max(3, Theme.radius - 7)
                                                    color: Theme.accent
                                                    scale: isDone ? 1.0 : 0.0
                                                    opacity: isDone ? 1.0 : 0.0

                                                    Behavior on scale {
                                                        SpringAnimation { spring: 4.2; damping: 0.30 }
                                                    }
                                                    Behavior on opacity {
                                                        NumberAnimation { duration: 110 }
                                                    }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "✓"
                                                        color: Theme.accentFg
                                                        font.family: Theme.fontSans
                                                        font.pixelSize: 10
                                                        font.weight: Font.Bold
                                                    }
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.toggleTask(index)
                                                }
                                            }

                                            // Task text
                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData ? (modelData.text || "") : ""
                                                color: isDone ? Theme.muted : Theme.text
                                                font.family: Theme.fontSans
                                                font.pixelSize: 11
                                                font.strikeout: isDone
                                                elide: Text.ElideRight

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.toggleTask(index)
                                                }
                                            }

                                            // Priority cycle pill (Normal / Focus)
                                            Rectangle {
                                                implicitWidth: prioLbl.implicitWidth + 12
                                                height: 20
                                                radius: 10
                                                color: isFocus ? Theme.accentSoft : Theme.trackBg
                                                border.width: 1
                                                border.color: isFocus ? Theme.accent : Theme.rim

                                                Text {
                                                    id: prioLbl
                                                    anchors.centerIn: parent
                                                    text: isFocus ? "Focus" : "Normal"
                                                    color: isFocus ? Theme.accent : Theme.muted
                                                    font.family: Theme.fontSans
                                                    font.pixelSize: 9
                                                    font.weight: Font.DemiBold
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.cycleTaskPriority(index)
                                                }
                                            }

                                            // Delete button
                                            Rectangle {
                                                width: 20; height: 20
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
                                    text: "No tasks yet — add one above"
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
