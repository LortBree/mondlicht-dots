import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    required property var shell

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    visible: ShellConfig.showDesktopIcons
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "obsidian-desktop-icons"

    readonly property string desktopDir: Quickshell.env("HOME") + "/Desktop"
    property string selectedPath: ""
    property bool ctxOpen: false
    property string ctxPath: ""
    property string ctxName: ""
    property bool ctxIsDir: false
    property real ctxX: 90
    property real ctxY: 90

    readonly property int cellW: ShellConfig.desktopIconSize === "compact" ? 76 : (ShellConfig.desktopIconSize === "large" ? 106 : 90)
    readonly property int cellH: ShellConfig.desktopIconSize === "compact" ? 82 : (ShellConfig.desktopIconSize === "large" ? 112 : 96)
    readonly property int iconPx: ShellConfig.desktopIconSize === "compact" ? 34 : (ShellConfig.desktopIconSize === "large" ? 50 : 42)

    mask: Region {
        item: win.ctxOpen ? fullArea : iconsHit
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", win.desktopDir]);
    }

    FolderListModel {
        id: folderModel
        folder: "file://" + win.desktopDir
        showDirsFirst: true
        showDotAndDotDot: false
        showHidden: false
    }

    function isImageFile(name) {
        const low = (name || "").toLowerCase();
        return /\.(png|jpe?g|webp|gif|bmp|svg)$/.test(low);
    }

    function displayLabelFor(name) {
        const low = (name || "").toLowerCase();
        if (low.endsWith(".desktop")) {
            const stem = name.slice(0, -8);
            const entry = DesktopEntries.byId(stem) || DesktopEntries.heuristicLookup(stem);
            if (entry && entry.name) return entry.name;
            return stem;
        }
        return name;
    }

    function iconSourceFor(name, fileUrl, isDir) {
        if (isDir) return Quickshell.iconPath("folder", true);
        if (win.isImageFile(name)) return fileUrl;
        const low = (name || "").toLowerCase();
        if (low.endsWith(".desktop")) {
            const stem = name.slice(0, -8);
            const entry = DesktopEntries.byId(stem) || DesktopEntries.heuristicLookup(stem);
            if (entry && entry.icon) return Quickshell.iconPath(entry.icon, true);
            return Quickshell.iconPath("application-x-desktop", true);
        }
        if (/\.(sh|py|appimage|bin|run)$/.test(low)) return Quickshell.iconPath("application-x-executable", true);
        if (low.endsWith(".pdf")) return Quickshell.iconPath("application-pdf", true);
        if (/\.(zip|tar|gz|xz|zst|7z|rar)$/.test(low)) return Quickshell.iconPath("package-x-generic", true);
        return Quickshell.iconPath("text-x-generic", true);
    }

    function openItem(path, name) {
        if (!path) return;
        if ((name || "").toLowerCase().endsWith(".desktop")) {
            Quickshell.execDetached(["gio", "launch", path]);
        } else {
            Quickshell.execDetached(["xdg-open", path]);
        }
    }

    function createNewFolder() {
        Quickshell.execDetached([
            "python3", "-c",
            "import os,sys; d=sys.argv[1]; base=os.path.join(d,'New Folder'); p=base; n=2\nwhile os.path.exists(p): p=f'{base} {n}'; n+=1\nos.makedirs(p, exist_ok=True)",
            win.desktopDir
        ]);
    }

    Item {
        id: fullArea
        anchors.fill: parent

        MouseArea {
            anchors.fill: parent
            visible: win.ctxOpen
            onClicked: win.ctxOpen = false
        }

        // Strict bounding hit region over the left-zone grid only (zero-size when empty)
        Item {
            id: iconsHit
            x: iconsContainer.x
            y: iconsContainer.y
            width: folderModel.count > 0 ? iconsContainer.width : 0
            height: folderModel.count > 0 ? iconsContainer.height : 0
        }

        Item {
            id: iconsContainer
            x: 70
            y: 62
            width: Math.min(460, Math.max(220, win.width * 0.34))
            height: Math.max(180, win.height - 154)

            GridView {
                id: iconsGrid
                anchors.fill: parent
                clip: true
                flow: GridView.FlowTopToBottom
                cellWidth: win.cellW
                cellHeight: win.cellH
                model: folderModel

                delegate: Item {
                    id: tile
                    required property string fileName
                    required property string filePath
                    required property url fileUrl
                    required property bool fileIsDir

                    width: iconsGrid.cellWidth
                    height: iconsGrid.cellHeight

                    readonly property bool isSelected: win.selectedPath === filePath
                    readonly property bool isImg: !fileIsDir && win.isImageFile(fileName)

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: Math.min(12, ShellConfig.cornerRadius)
                        color: tile.isSelected ? Theme.accentSoft : (tileHov.hovered ? Theme.subtleBg : "transparent")
                        border.width: tile.isSelected || tileHov.hovered ? 1 : 0
                        border.color: tile.isSelected ? Theme.accent : Theme.rim
                        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 130 } }

                        ColumnLayout {
                            anchors {
                                fill: parent
                                margins: 6
                            }
                            spacing: 5

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: win.iconPx
                                Layout.preferredHeight: win.iconPx

                                Rectangle {
                                    anchors.fill: parent
                                    visible: tile.isImg
                                    radius: 6
                                    color: Theme.surfaceSoft
                                    border.width: 1
                                    border.color: Theme.rim
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        source: tile.isImg ? tile.fileUrl : ""
                                        sourceSize: Qt.size(win.iconPx * 2, win.iconPx * 2)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        smooth: true
                                    }
                                }

                                Image {
                                    anchors.fill: parent
                                    visible: !tile.isImg
                                    source: tile.isImg ? "" : win.iconSourceFor(tile.fileName, tile.fileUrl, tile.fileIsDir)
                                    sourceSize: Qt.size(win.iconPx, win.iconPx)
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    smooth: true
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 5
                                color: tile.isSelected || tileHov.hovered ? "transparent" : Theme.backdropBg
                                opacity: tile.isSelected || tileHov.hovered ? 1.0 : 0.72

                                Text {
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        top: parent.top
                                        leftMargin: 3
                                        rightMargin: 3
                                        topMargin: 2
                                    }
                                    horizontalAlignment: Text.AlignHCenter
                                    text: win.displayLabelFor(tile.fileName)
                                    color: Theme.text
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                    font.weight: tile.isSelected ? Font.DemiBold : Font.Medium
                                    wrapMode: Text.WrapAnywhere
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        HoverHandler {
                            id: tileHov
                            cursorShape: Qt.PointingHandCursor
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                win.selectedPath = tile.filePath;
                                if (mouse.button === Qt.RightButton) {
                                    const pos = tile.mapToItem(fullArea, mouse.x, mouse.y);
                                    win.ctxPath = tile.filePath;
                                    win.ctxName = win.displayLabelFor(tile.fileName);
                                    win.ctxIsDir = tile.fileIsDir;
                                    win.ctxX = pos.x;
                                    win.ctxY = pos.y;
                                    win.ctxOpen = true;
                                } else {
                                    win.ctxOpen = false;
                                }
                            }
                            onDoubleClicked: function(mouse) {
                                if (mouse.button === Qt.LeftButton) {
                                    win.ctxOpen = false;
                                    win.openItem(tile.filePath, tile.fileName);
                                }
                            }
                        }
                    }
                }
            }
        }

        // Precision Eclipse Right-Click Context Menu
        Rectangle {
            id: ctxMenu
            visible: win.ctxOpen
            x: Math.max(12, Math.min(fullArea.width - width - 12, win.ctxX))
            y: Math.max(12, Math.min(fullArea.height - height - 12, win.ctxY))
            width: 184
            height: ctxCol.implicitHeight + 12
            radius: Math.min(14, ShellConfig.cornerRadius + 2)
            color: Theme.voidBg
            border.width: 1
            border.color: Theme.rim

            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                color: Theme.sheen
            }

            MouseArea {
                anchors.fill: parent
                onClicked: function(m) { m.accepted = true; }
            }

            ColumnLayout {
                id: ctxCol
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    margins: 6
                }
                spacing: 2

                Text {
                    text: win.ctxName
                    color: Theme.muted
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.bottomMargin: 2
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: openHov.hovered ? Theme.elevatedBg : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰏌"; color: Theme.accent; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "Open"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: openHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            win.openItem(win.ctxPath, win.ctxName);
                            win.ctxOpen = false;
                        }
                    }
                }

                Rectangle {
                    visible: win.ctxIsDir
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: termHov.hovered ? Theme.elevatedBg : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰆍"; color: Theme.secondary; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "Open in Kitty"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: termHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["kitty", "--directory", win.ctxPath]);
                            win.ctxOpen = false;
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: nfHov.hovered ? Theme.elevatedBg : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰉗"; color: Theme.ok; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "New Folder"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: nfHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            win.createNewFolder();
                            win.ctxOpen = false;
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: trHov.hovered ? Theme.dangerSoft : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰩹"; color: Theme.crit; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "Move to Trash"; color: Theme.crit; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: trHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["gio", "trash", win.ctxPath]);
                            win.ctxOpen = false;
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.rim
                    Layout.topMargin: 2
                    Layout.bottomMargin: 2
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: hideHov.hovered ? Theme.elevatedBg : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰈉"; color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "Hide Desktop Icons"; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: hideHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            win.ctxOpen = false;
                            ShellConfig.showDesktopIcons = false;
                            ShellConfig.save();
                        }
                    }
                }
            }
        }
    }
}
