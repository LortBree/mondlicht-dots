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

    visible: ShellConfig.showDesktopIcons
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "obsidian-desktop-icons"

    readonly property string desktopDir: Quickshell.env("HOME") + "/Desktop"
    readonly property string posPath: Quickshell.env("HOME") + "/.local/share/mondlicht/desktop-positions.json"

    property string selectedPath: ""
    property bool ctxOpen: false
    property string ctxPath: ""
    property string ctxName: ""
    property string ctxFileName: ""
    property bool ctxIsDir: false
    property real ctxX: 90
    property real ctxY: 90

    property var iconPositions: ({})
    property int posRev: 0
    property string draggingFile: ""

    readonly property int cellW: ShellConfig.desktopIconSize === "compact" ? 76 : (ShellConfig.desktopIconSize === "large" ? 106 : 90)
    readonly property int cellH: ShellConfig.desktopIconSize === "compact" ? 82 : (ShellConfig.desktopIconSize === "large" ? 112 : 96)
    readonly property int iconPx: ShellConfig.desktopIconSize === "compact" ? 34 : (ShellConfig.desktopIconSize === "large" ? 50 : 42)
    readonly property var slotMap: win.computeSlotMap()

    mask: Region {
        item: (win.ctxOpen || win.draggingFile.length > 0) ? fullArea : iconsHit
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", win.desktopDir]);
    }

    Process {
        id: posSaveProc
    }

    FileView {
        id: posFile
        path: win.posPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
                    win.iconPositions = parsed;
                    win.posRev++;
                }
            } catch (e) {
                // Ignore partial writes
            }
        }
    }

    FolderListModel {
        id: folderModel
        folder: "file://" + win.desktopDir
        showDirsFirst: true
        showDotAndDotDot: false
        showHidden: false
    }

    function gridCols() {
        return Math.max(1, Math.floor(iconsCanvas.width / win.cellW));
    }

    function gridRows() {
        return Math.max(1, Math.floor(iconsCanvas.height / win.cellH));
    }

    function computeSlotMap() {
        void win.posRev;
        const count = folderModel.count;
        const maxCols = win.gridCols();
        const maxRows = win.gridRows();
        const used = {};
        const result = {};

        for (let i = 0; i < count; i++) {
            const name = folderModel.get(i, "fileName");
            if (!name) continue;
            const saved = win.iconPositions[name];
            if (saved && saved.col !== undefined && saved.row !== undefined) {
                const c = Math.max(0, Math.min(maxCols - 1, Math.round(Number(saved.col))));
                const r = Math.max(0, Math.min(maxRows - 1, Math.round(Number(saved.row))));
                const key = c + "," + r;
                if (!used[key]) {
                    used[key] = name;
                    result[name] = { col: c, row: r };
                }
            }
        }

        for (let i = 0; i < count; i++) {
            const name = folderModel.get(i, "fileName");
            if (!name || result[name]) continue;
            let placed = false;
            for (let c = 0; c < maxCols && !placed; c++) {
                for (let r = 0; r < maxRows && !placed; r++) {
                    const key = c + "," + r;
                    if (!used[key]) {
                        used[key] = name;
                        result[name] = { col: c, row: r };
                        placed = true;
                    }
                }
            }
            if (!placed) result[name] = { col: 0, row: 0 };
        }
        return result;
    }

    function savePositions() {
        posSaveProc.exec([
            "python3", "-c",
            "import os,sys; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); f=p+'.tmp'; open(f,'w',encoding='utf-8').write(sys.argv[2]+'\\n'); os.replace(f,p)",
            win.posPath,
            JSON.stringify(win.iconPositions, null, 2)
        ]);
    }

    function moveTileToSlot(fileName, targetCol, targetRow) {
        const maxCols = win.gridCols();
        const maxRows = win.gridRows();
        const c = Math.max(0, Math.min(maxCols - 1, targetCol));
        const r = Math.max(0, Math.min(maxRows - 1, targetRow));
        const oldSlot = win.slotMap[fileName] || { col: c, row: r };
        if (oldSlot.col === c && oldSlot.row === r) return;

        let occupant = "";
        const keys = Object.keys(win.slotMap);
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i];
            if (k !== fileName && win.slotMap[k].col === c && win.slotMap[k].row === r) {
                occupant = k;
                break;
            }
        }

        const next = Object.assign({}, win.iconPositions);
        if (occupant) {
            next[occupant] = { col: oldSlot.col, row: oldSlot.row };
        }
        next[fileName] = { col: c, row: r };
        win.iconPositions = next;
        win.posRev++;
        win.savePositions();
    }

    function autoArrange() {
        win.iconPositions = ({});
        win.posRev++;
        win.savePositions();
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

    function openItem(path, rawName) {
        if (!path) return;
        if ((rawName || path).toLowerCase().endsWith(".desktop")) {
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

        // Hit region mirrors iconsCanvas whenever desktop has items
        Item {
            id: iconsHit
            x: iconsCanvas.x
            y: iconsCanvas.y
            width: folderModel.count > 0 ? iconsCanvas.width : 0
            height: folderModel.count > 0 ? iconsCanvas.height : 0
        }

        Item {
            id: iconsCanvas
            x: 70
            y: 60
            width: Math.max(220, win.width - 140)
            height: Math.max(180, win.height - 150)

            Repeater {
                model: folderModel

                Item {
                    id: tile
                    required property string fileName
                    required property string filePath
                    required property url fileUrl
                    required property bool fileIsDir

                    readonly property var targetSlot: win.slotMap[fileName] || { col: 0, row: 0 }
                    readonly property bool isDragging: win.draggingFile === fileName
                    readonly property bool isSelected: win.selectedPath === filePath
                    readonly property bool isImg: !fileIsDir && win.isImageFile(fileName)

                    width: win.cellW
                    height: win.cellH
                    z: isDragging ? 50 : 1
                    scale: isDragging ? 1.06 : 1.0

                    x: targetSlot.col * win.cellW
                    y: targetSlot.row * win.cellH

                    Behavior on x { enabled: !tile.isDragging; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: !tile.isDragging; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on scale { SpringAnimation { spring: 4.0; damping: 0.28 } }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: Math.min(12, ShellConfig.cornerRadius)
                        color: tile.isSelected || tile.isDragging ? Theme.accentSoft : (tileHov.hovered ? Theme.subtleBg : "transparent")
                        border.width: (tile.isSelected || tile.isDragging || tileHov.hovered) ? 1 : 0
                        border.color: (tile.isSelected || tile.isDragging) ? Theme.accent : Theme.rim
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
                                color: (tile.isSelected || tile.isDragging || tileHov.hovered) ? "transparent" : Theme.backdropBg
                                opacity: (tile.isSelected || tile.isDragging || tileHov.hovered) ? 1.0 : 0.72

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
                            cursorShape: tile.isDragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        }

                        MouseArea {
                            id: dragArea
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: tile.isDragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            preventStealing: tile.isDragging

                            property real pressGlobalX: 0
                            property real pressGlobalY: 0
                            property real startTileX: 0
                            property real startTileY: 0
                            property bool didDrag: false

                            onPressed: function(mouse) {
                                win.selectedPath = tile.filePath;
                                if (mouse.button === Qt.LeftButton) {
                                    const g = dragArea.mapToItem(iconsCanvas, mouse.x, mouse.y);
                                    pressGlobalX = g.x;
                                    pressGlobalY = g.y;
                                    startTileX = tile.x;
                                    startTileY = tile.y;
                                    didDrag = false;
                                }
                            }

                            onPositionChanged: function(mouse) {
                                if (!(mouse.buttons & Qt.LeftButton)) return;
                                const g = dragArea.mapToItem(iconsCanvas, mouse.x, mouse.y);
                                const dx = g.x - pressGlobalX;
                                const dy = g.y - pressGlobalY;
                                if (!didDrag && (Math.abs(dx) > 8 || Math.abs(dy) > 8)) {
                                    didDrag = true;
                                    win.ctxOpen = false;
                                    win.draggingFile = tile.fileName;
                                }
                                if (didDrag) {
                                    tile.x = Math.max(0, Math.min(iconsCanvas.width - tile.width, startTileX + dx));
                                    tile.y = Math.max(0, Math.min(iconsCanvas.height - tile.height, startTileY + dy));
                                }
                            }

                            onReleased: function(mouse) {
                                if (didDrag) {
                                    const dropCol = Math.round(tile.x / win.cellW);
                                    const dropRow = Math.round(tile.y / win.cellH);
                                    win.draggingFile = "";
                                    didDrag = false;
                                    win.moveTileToSlot(tile.fileName, dropCol, dropRow);
                                    tile.x = Qt.binding(function() { return tile.targetSlot.col * win.cellW; });
                                    tile.y = Qt.binding(function() { return tile.targetSlot.row * win.cellH; });
                                } else if (mouse.button === Qt.RightButton) {
                                    const pos = tile.mapToItem(fullArea, mouse.x, mouse.y);
                                    win.ctxPath = tile.filePath;
                                    win.ctxFileName = tile.fileName;
                                    win.ctxName = win.displayLabelFor(tile.fileName);
                                    win.ctxIsDir = tile.fileIsDir;
                                    win.ctxX = pos.x;
                                    win.ctxY = pos.y;
                                    win.ctxOpen = true;
                                } else {
                                    win.ctxOpen = false;
                                }
                            }

                            onCanceled: {
                                if (didDrag) {
                                    win.draggingFile = "";
                                    didDrag = false;
                                    tile.x = Qt.binding(function() { return tile.targetSlot.col * win.cellW; });
                                    tile.y = Qt.binding(function() { return tile.targetSlot.row * win.cellH; });
                                }
                            }

                            onDoubleClicked: function(mouse) {
                                if (mouse.button === Qt.LeftButton && !didDrag) {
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
            width: 192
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
                            win.openItem(win.ctxPath, win.ctxFileName);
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
                    color: arrHov.hovered ? Theme.elevatedBg : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰕰"; color: Theme.secondary; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "Auto-Arrange Grid"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: arrHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            win.autoArrange();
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
