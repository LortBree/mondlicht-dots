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

    title: "Aperture"
    implicitWidth: 760
    implicitHeight: 520
    minimumSize: Qt.size(640, 440)
    color: "transparent"
    visible: true

    onClosed: win.shell.captureOpen = false

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string screenshotBin: homeDir + "/.local/bin/screenshot"
    readonly property string screenRecordBin: homeDir + "/.local/bin/screen-record"
    readonly property string screenshotsDir: homeDir + "/Pictures/Screenshots"
    readonly property string recordingsDir: homeDir + "/Videos/Recordings"

    property string galleryMode: "screenshots"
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

    function annotateShot(path) {
        if (!path) return;
        Quickshell.execDetached(["satty", "--filename", path, "--output-filename", path, "--copy-command", "wl-copy"]);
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

        ColumnLayout {
            anchors { fill: parent; margins: 20 }
            spacing: 14

            // Single Clean Header: Title + Segmented Gallery Switcher + Close
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: "Aperture"
                    color: Theme.text
                    font.family: Theme.fontSans
                    font.pixelSize: 16
                    font.weight: Font.Bold
                }

                Text {
                    text: folderModel.count + (win.galleryMode === "recordings" ? " recordings" : " shots")
                    color: Theme.muted
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    visible: win._copiedToast
                    Layout.preferredWidth: copiedLbl.implicitWidth + 16
                    Layout.preferredHeight: 24
                    radius: 12
                    color: Theme.okSoft
                    border.width: 1
                    border.color: Theme.ok
                    Text {
                        id: copiedLbl
                        anchors.centerIn: parent
                        text: "Copied"
                        color: Theme.ok
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }

                // Segmented Screenshots | Recordings toggle
                Rectangle {
                    Layout.preferredWidth: toggleRow.implicitWidth + 6
                    Layout.preferredHeight: 30
                    radius: 8
                    color: Theme.glassBg
                    border.width: 1
                    border.color: Theme.rim

                    RowLayout {
                        id: toggleRow
                        anchors.centerIn: parent
                        spacing: 3

                        Repeater {
                            model: [
                                { id: "screenshots", label: "Screenshots" },
                                { id: "recordings",  label: "Recordings" }
                            ]
                            Rectangle {
                                required property var modelData
                                readonly property bool active: win.galleryMode === modelData.id
                                Layout.preferredWidth: tabLbl.implicitWidth + 18
                                Layout.preferredHeight: 24
                                radius: 6
                                color: active ? Theme.accent : (tabHov.hovered ? Theme.elevatedBg : "transparent")
                                Text {
                                    id: tabLbl
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: active ? Theme.accentFg : Theme.muted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: active ? Font.DemiBold : Font.Medium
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
                        onClicked: win.shell.captureOpen = false
                    }
                }
            }

            // Crisp Capture Controls Pill Bar (strict Layout sizing)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                radius: 12
                color: Theme.glassBg
                border.width: 1
                border.color: Theme.rim

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 8

                    Repeater {
                        model: [
                            { icon: "󰩭", label: "Area",       mode: "region", delay: 180,  primary: true },
                            { icon: "󰍹", label: "Fullscreen", mode: "full",   delay: 180,  primary: false },
                            { icon: "󰔟", label: "3s Timer",   mode: "full",   delay: 3000, primary: false }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.preferredWidth: shotRow.implicitWidth + 20
                            Layout.preferredHeight: 32
                            radius: 8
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
                                        Quickshell.execDetached(["notify-send", "-t", "2600", "-a", "Aperture", "Fullscreen Shot in 3s", "Capturing display..."]);
                                    }
                                    win.runHiddenCapture([win.screenshotBin, modelData.mode], modelData.delay);
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 22
                        color: Theme.rim
                    }

                    Repeater {
                        model: win.recordingOn ? [] : [
                            { icon: "󰑊", label: "Rec Area",   mode: "region" },
                            { icon: "󰕧", label: "Rec Screen", mode: "full" }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.preferredWidth: recRow.implicitWidth + 20
                            Layout.preferredHeight: 32
                            radius: 8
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

                    Rectangle {
                        visible: win.recordingOn
                        Layout.preferredWidth: stopRow.implicitWidth + 22
                        Layout.preferredHeight: 32
                        radius: 8
                        color: stopHov.hovered ? Theme.crit : Theme.dangerSoft
                        border.width: 1
                        border.color: Theme.crit

                        RowLayout {
                            id: stopRow
                            anchors.centerIn: parent
                            spacing: 7
                            Rectangle {
                                Layout.preferredWidth: 8
                                Layout.preferredHeight: 8
                                radius: 4
                                color: stopHov.hovered ? Theme.accentFg : Theme.crit
                                SequentialAnimation on opacity {
                                    running: win.recordingOn
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 1.0; to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 0.25; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                                }
                            }
                            Text {
                                text: "Stop (" + win.fmtRec(win.recordingSecs) + ")"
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

            // Spacious 3-Column Gallery
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                GridView {
                    id: grid
                    anchors.fill: parent
                    clip: true
                    cellWidth: Math.max(190, Math.floor(width / 3))
                    cellHeight: 166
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
                            anchors { fill: parent; margins: 6 }
                            radius: 10
                            color: cardHov.hovered ? Theme.elevatedBg : Theme.glassBg
                            border.width: 1
                            border.color: cardHov.hovered ? Theme.accent : Theme.rim

                            HoverHandler { id: cardHov }

                            ColumnLayout {
                                anchors { fill: parent; margins: 8 }
                                spacing: 7

                                // Rounded thumbnail preview + hover overlay pill bar
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 7
                                    color: Theme.trackBg
                                    clip: true

                                    Image {
                                        visible: isImage
                                        anchors.fill: parent
                                        source: isImage ? fileUrl : ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize: Qt.size(280, 170)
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
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: "VIDEO"
                                            color: Theme.muted
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (isImage) win.annotateShot(filePath);
                                            else Quickshell.execDetached(["xdg-open", filePath]);
                                        }
                                    }

                                    // Clean floating hover actions pill bar inside thumbnail bottom
                                    Rectangle {
                                        visible: cardHov.hovered
                                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 6 }
                                        width: actOverlayRow.implicitWidth + 10
                                        height: 26
                                        radius: 8
                                        color: Theme.voidBg
                                        border.width: 1
                                        border.color: Theme.rim

                                        RowLayout {
                                            id: actOverlayRow
                                            anchors.centerIn: parent
                                            spacing: 4

                                            Repeater {
                                                model: [
                                                    { act: "copy",   icon: "󰆏", danger: false },
                                                    { act: "edit",   icon: isImage ? "󰏫" : "󰏌", danger: false },
                                                    { act: "folder", icon: "󰉋", danger: false },
                                                    { act: "trash",  icon: "󰩹", danger: true  }
                                                ]
                                                Rectangle {
                                                    required property var modelData
                                                    Layout.preferredWidth: 22
                                                    Layout.preferredHeight: 20
                                                    radius: 5
                                                    color: ovHov.hovered ? (modelData.danger ? Theme.dangerSoft : Theme.accentSoft) : "transparent"
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: modelData.icon
                                                        color: ovHov.hovered ? (modelData.danger ? Theme.crit : Theme.accent) : Theme.text
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 11
                                                    }
                                                    HoverHandler { id: ovHov; cursorShape: Qt.PointingHandCursor }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: function(m) {
                                                            m.accepted = true;
                                                            if (modelData.act === "copy") {
                                                                win.copyCapture(filePath, isImage);
                                                            } else if (modelData.act === "edit") {
                                                                if (isImage) win.annotateShot(filePath);
                                                                else Quickshell.execDetached(["xdg-open", filePath]);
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

                                // Concise filename
                                Text {
                                    Layout.fillWidth: true
                                    text: fileName
                                    color: Theme.muted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    elide: Text.ElideMiddle
                                }
                            }
                        }
                    }
                }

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
                        text: "Use the controls above to take a shot or record."
                        color: Theme.muted
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                    }
                }
            }
        }
    }
}
