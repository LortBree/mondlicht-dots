import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import ".."

FloatingWindow {
    id: win
    required property var shell
    required property var backend

    title: "Mondlicht Capture"
    implicitWidth: 740
    implicitHeight: 500
    minimumSize: Qt.size(640, 440)
    color: "transparent"
    visible: true

    onClosed: win.shell.captureOpen = false

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string screenshotBin: homeDir + "/.local/bin/screenshot"
    readonly property string screenRecordBin: homeDir + "/.local/bin/screen-record"
    readonly property string screenshotsDir: homeDir + "/Pictures/Screenshots"
    readonly property string recordingsDir: homeDir + "/Videos/Recordings"

    property string galleryMode: "screenshots" // "screenshots" | "recordings"
    property var _pendingCmd: []
    property bool _copiedToast: false

    readonly property bool recordingOn: Boolean(win.shell && win.shell.recordingOn)
    readonly property int recordingSecs: (win.shell && win.shell.recordingSecs !== undefined) ? Number(win.shell.recordingSecs) : 0

    function fmtRec(sec) {
        const s = Math.max(0, Math.floor(sec));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r;
    }

    function runHiddenCapture(argv, delayMs) {
        if (captureProc.running) return;
        win._pendingCmd = argv;
        win.visible = false;
        delayTimer.interval = delayMs;
        delayTimer.restart();
    }

    function mimeForPath(path) {
        const lower = (path || "").toLowerCase();
        if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return "image/jpeg";
        if (lower.endsWith(".webp")) return "image/webp";
        return "image/png";
    }

    function copyCapture(path, isImg) {
        if (!path) return;
        if (isImg) {
            Quickshell.execDetached([
                "python3", "-c",
                "import subprocess,sys; subprocess.run(['wl-copy','--type',sys.argv[1]], stdin=open(sys.argv[2],'rb'))",
                win.mimeForPath(path),
                path
            ]);
        } else {
            Quickshell.execDetached([
                "python3", "-c",
                "import subprocess,sys; subprocess.run(['wl-copy'], input=sys.argv[1].encode('utf-8'))",
                path
            ]);
        }
        win._copiedToast = true;
        copiedTimer.restart();
    }

    Timer {
        id: delayTimer
        repeat: false
        onTriggered: {
            if (win._pendingCmd.length > 0) {
                captureProc.exec(win._pendingCmd);
                win._pendingCmd = [];
            } else {
                win.visible = true;
            }
        }
    }

    Timer {
        id: copiedTimer
        interval: 1500
        repeat: false
        onTriggered: win._copiedToast = false
    }

    Process {
        id: captureProc
        onExited: win.visible = true
    }

    Process {
        id: ensureDirsProc
        command: ["mkdir", "-p", win.screenshotsDir, win.recordingsDir]
    }

    Component.onCompleted: ensureDirsProc.running = true

    FolderListModel {
        id: folderModel
        folder: "file://" + (win.galleryMode === "recordings" ? win.recordingsDir : win.screenshotsDir)
        nameFilters: win.galleryMode === "recordings"
            ? ["*.mp4", "*.mkv", "*.webm"]
            : ["*.png", "*.jpg", "*.jpeg", "*.webp"]
        showDirs: false
        showDotAndDotDot: false
        sortField: FolderListModel.Time
        sortReversed: false
    }

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.voidBg
        border.width: 1
        border.color: win.recordingOn ? Theme.crit : Theme.rim
        focus: true

        Keys.onEscapePressed: win.shell.captureOpen = false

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
                        text: "󰄀"
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: 14
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        text: "Mondlicht Capture"
                        color: Theme.text
                        font.family: Theme.fontSans
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }
                    Text {
                        text: "Screenshots, Screen Recording & Recent Gallery"
                        color: Theme.muted
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                    }
                }

                Rectangle {
                    visible: win._copiedToast
                    implicitWidth: copiedLbl.implicitWidth + 14
                    implicitHeight: 22
                    radius: 11
                    color: Theme.okSoft
                    border.width: 1
                    border.color: Theme.ok
                    Text {
                        id: copiedLbl
                        anchors.centerIn: parent
                        text: "Copied to Clipboard"
                        color: Theme.ok
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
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
                        onClicked: win.shell.captureOpen = false
                    }
                }
            }

            // Capture Action Bar
            Rectangle {
                Layout.fillWidth: true
                height: 52
                radius: Theme.radius
                color: Theme.glassBg
                border.width: 1
                border.color: Theme.rim

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 8

                    // Screenshot actions
                    Repeater {
                        model: [
                            { icon: "󰩭", label: "Area Shot",   mode: "region", delay: 180,  primary: true },
                            { icon: "󰍹", label: "Full Screen", mode: "full",   delay: 180,  primary: false },
                            { icon: "󰔟", label: "3s Timer",    mode: "full",   delay: 3000, primary: false }
                        ]
                        Rectangle {
                            required property var modelData
                            implicitWidth: shotRow.implicitWidth + 18
                            height: 34
                            radius: Math.max(6, Theme.radius - 3)
                            color: modelData.primary
                                ? (sHov.hovered ? Theme.secondary : Theme.accent)
                                : (sHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                            border.width: 1
                            border.color: modelData.primary ? Theme.accent : Theme.rim

                            RowLayout {
                                id: shotRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    text: modelData.icon
                                    color: modelData.primary ? Theme.accentFg : Theme.accent
                                    font.family: Theme.fontMono
                                    font.pixelSize: 13
                                }
                                Text {
                                    text: modelData.label
                                    color: modelData.primary ? Theme.accentFg : Theme.text
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }

                            HoverHandler { id: sHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.delay >= 3000) {
                                        Quickshell.execDetached([
                                            "notify-send", "-t", "2600", "-a", "Mondlicht Capture",
                                            "Fullscreen Shot in 3s", "Capturing display..."
                                        ]);
                                    }
                                    win.runHiddenCapture([win.screenshotBin, modelData.mode], modelData.delay);
                                }
                            }
                        }
                    }

                    // Divider
                    Rectangle {
                        width: 1
                        height: 26
                        color: Theme.rim
                    }

                    // Record Area / Record Screen (when idle)
                    Repeater {
                        model: win.recordingOn ? [] : [
                            { icon: "󰑊", label: "Record Area",   mode: "region" },
                            { icon: "󰕧", label: "Record Screen", mode: "full" }
                        ]
                        Rectangle {
                            required property var modelData
                            implicitWidth: recRow.implicitWidth + 18
                            height: 34
                            radius: Math.max(6, Theme.radius - 3)
                            color: rHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                            border.width: 1
                            border.color: Theme.rim

                            RowLayout {
                                id: recRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    text: modelData.icon
                                    color: Theme.crit
                                    font.family: Theme.fontMono
                                    font.pixelSize: 13
                                }
                                Text {
                                    text: modelData.label
                                    color: Theme.text
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }

                            HoverHandler { id: rHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    win.galleryMode = "recordings";
                                    win.runHiddenCapture([win.screenRecordBin, modelData.mode], 180);
                                }
                            }
                        }
                    }

                    // Live Pulsing Stop Recording button (when recordingOn)
                    Rectangle {
                        visible: win.recordingOn
                        implicitWidth: stopRow.implicitWidth + 22
                        height: 34
                        radius: Math.max(6, Theme.radius - 3)
                        color: stopHov.hovered ? Theme.crit : Theme.dangerSoft
                        border.width: 1
                        border.color: Theme.crit

                        RowLayout {
                            id: stopRow
                            anchors.centerIn: parent
                            spacing: 7

                            Rectangle {
                                width: 8; height: 8; radius: 4
                                color: stopHov.hovered ? Theme.accentFg : Theme.crit
                                SequentialAnimation on opacity {
                                    running: win.recordingOn
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 1.0; to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 0.25; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                                }
                            }

                            Text {
                                text: "Stop Recording (" + win.fmtRec(win.recordingSecs) + ")"
                                color: stopHov.hovered ? Theme.accentFg : Theme.crit
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }

                        HoverHandler { id: stopHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached([win.screenRecordBin, "stop"])
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }

            // Recent Captures Gallery
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.radius
                color: Theme.glassBg
                border.width: 1
                border.color: Theme.rim

                ColumnLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 10

                    // Gallery Toolbar + Folder Toggle
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: (win.galleryMode === "recordings" ? "Recordings" : "Screenshots") + " (" + folderModel.count + ")"
                            color: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: win.galleryMode === "recordings" ? "~/Videos/Recordings" : "~/Pictures/Screenshots"
                            color: Theme.muted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            Layout.fillWidth: true
                        }

                        // Pill toggle: Screenshots | Recordings
                        Rectangle {
                            implicitWidth: toggleRow.implicitWidth + 6
                            height: 28
                            radius: Math.max(6, Theme.radius - 3)
                            color: Theme.surfaceSoft
                            border.width: 1
                            border.color: Theme.rim

                            RowLayout {
                                id: toggleRow
                                anchors.centerIn: parent
                                spacing: 4

                                Repeater {
                                    model: [
                                        { id: "screenshots", label: "Screenshots" },
                                        { id: "recordings",  label: "Recordings" }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        readonly property bool active: win.galleryMode === modelData.id
                                        implicitWidth: tabLbl.implicitWidth + 16
                                        height: 22
                                        radius: Math.max(4, Theme.radius - 5)
                                        color: active ? Theme.accent : (tabHov.hovered ? Theme.elevatedBg : "transparent")

                                        Text {
                                            id: tabLbl
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            color: active ? Theme.accentFg : Theme.muted
                                            font.family: Theme.fontSans
                                            font.pixelSize: 10
                                            font.weight: active ? Font.Bold : Font.Medium
                                        }
                                        HoverHandler { id: tabHov; cursorShape: Qt.PointingHandCursor }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.galleryMode = modelData.id
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Gallery Grid
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        GridView {
                            id: grid
                            anchors.fill: parent
                            clip: true
                            cellWidth: Math.max(180, Math.floor(width / 3))
                            cellHeight: 168
                            model: folderModel

                            delegate: Item {
                                required property string fileName
                                required property string filePath
                                required property url fileUrl

                                readonly property bool isImage: {
                                    const l = fileName.toLowerCase();
                                    return l.endsWith(".png") || l.endsWith(".jpg") || l.endsWith(".jpeg") || l.endsWith(".webp");
                                }

                                width: grid.cellWidth
                                height: grid.cellHeight

                                Rectangle {
                                    anchors { fill: parent; margins: 5 }
                                    radius: Math.max(6, Theme.radius - 2)
                                    color: cardHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                                    border.width: 1
                                    border.color: cardHov.hovered ? Theme.accent : Theme.rim

                                    HoverHandler { id: cardHov }

                                    ColumnLayout {
                                        anchors { fill: parent; margins: 7 }
                                        spacing: 6

                                        // Thumbnail / Video badge
                                        Rectangle {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            radius: Math.max(4, Theme.radius - 4)
                                            color: Theme.trackBg
                                            clip: true

                                            Image {
                                                visible: isImage
                                                anchors.fill: parent
                                                source: isImage ? fileUrl : ""
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                sourceSize: Qt.size(260, 160)
                                            }

                                            ColumnLayout {
                                                visible: !isImage
                                                anchors.centerIn: parent
                                                spacing: 4
                                                Text {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    text: "󰕧"
                                                    color: Theme.accent
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 26
                                                }
                                                Rectangle {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    implicitWidth: vidBadge.implicitWidth + 10
                                                    implicitHeight: 16
                                                    radius: 8
                                                    color: Theme.accentSoft
                                                    border.width: 1
                                                    border.color: Theme.accent
                                                    Text {
                                                        id: vidBadge
                                                        anchors.centerIn: parent
                                                        text: "VIDEO"
                                                        color: Theme.accent
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 8
                                                        font.weight: Font.Bold
                                                    }
                                                }
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Quickshell.execDetached(["xdg-open", filePath])
                                            }
                                        }

                                        // Filename
                                        Text {
                                            Layout.fillWidth: true
                                            text: fileName
                                            color: Theme.text
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            elide: Text.ElideMiddle
                                        }

                                        // Compact Action Buttons: Copy | Open | Folder | Trash
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            Repeater {
                                                model: [
                                                    { act: "copy",   icon: "󰆏", tip: "Copy",   danger: false },
                                                    { act: "open",   icon: "󰏌", tip: "Open",   danger: false },
                                                    { act: "folder", icon: "󰉋", tip: "Folder", danger: false },
                                                    { act: "trash",  icon: "󰩹", tip: "Trash",  danger: true  }
                                                ]
                                                Rectangle {
                                                    required property var modelData
                                                    Layout.fillWidth: true
                                                    height: 22
                                                    radius: Math.max(4, Theme.radius - 6)
                                                    color: actHov.hovered
                                                        ? (modelData.danger ? Theme.dangerSoft : Theme.accentSoft)
                                                        : Theme.trackBg
                                                    border.width: 1
                                                    border.color: actHov.hovered
                                                        ? (modelData.danger ? Theme.crit : Theme.accent)
                                                        : Theme.rim

                                                    RowLayout {
                                                        anchors.centerIn: parent
                                                        spacing: 3
                                                        Text {
                                                            text: modelData.icon
                                                            color: actHov.hovered
                                                                ? (modelData.danger ? Theme.crit : Theme.accent)
                                                                : Theme.muted
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 11
                                                        }
                                                    }

                                                    HoverHandler { id: actHov; cursorShape: Qt.PointingHandCursor }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            if (modelData.act === "copy") {
                                                                win.copyCapture(filePath, isImage);
                                                            } else if (modelData.act === "open") {
                                                                Quickshell.execDetached(["xdg-open", filePath]);
                                                            } else if (modelData.act === "folder") {
                                                                Quickshell.execDetached(["dolphin", "--select", filePath]);
                                                            } else if (modelData.act === "trash") {
                                                                Quickshell.execDetached(["gio", "trash", filePath]);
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

                        // Empty state
                        ColumnLayout {
                            visible: folderModel.count === 0
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: win.galleryMode === "recordings" ? "󰕧" : "󰄀"
                                color: Theme.muted
                                font.family: Theme.fontMono
                                font.pixelSize: 28
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: win.galleryMode === "recordings" ? "No recordings yet" : "No screenshots yet"
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Use the capture controls above to take a shot or record."
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }
        }
    }
}
