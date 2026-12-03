import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win
    required property var shell

    anchors {
        bottom: true
    }
    margins {
        bottom: 0
    }

    property bool activeHover: false
    property bool ctxOpen: false
    property bool powerCardOpen: false
    property string ctxLabel: ""
    property var ctxToplevel: null
    property var ctxCmd: null
    property string ctxDesktopId: ""
    property string ctxIcon: ""
    property real ctxCenterX: 0

    property string hoverText: ""
    property real hoverCenterX: 0
    property int hoveredTileIdx: -1
    property real orbCenterX: fullArea.width / 2
    property bool _dockArmed: false
    property bool themeReveal: false

    readonly property bool revealed: !win.shell.launcherOpen && (!ShellConfig.autoHideBottom || activeHover || ctxOpen || powerCardOpen || win.themeReveal || win.shell.overviewOpen || win.shell.desktopEmpty)

    Timer {
        interval: 600
        running: true
        repeat: false
        onTriggered: win._dockArmed = true
    }

    Timer {
        id: themeRevealTimer
        interval: 1350
        repeat: false
        onTriggered: win.themeReveal = false
    }

    Connections {
        target: Theme
        function onIsLightChanged() {
            if (win._dockArmed) {
                win.themeReveal = true;
                themeRevealTimer.restart();
            }
        }
    }

    // Fixed Wayland layer-surface size + un-animated Region mask eliminates resize buffer stutter
    implicitWidth: win.screen ? Math.min(win.screen.width, 1080) : 1080
    implicitHeight: 280
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "obsidian-dock"

    mask: Region {
        item: (win.ctxOpen || win.powerCardOpen) ? fullArea : (win.revealed ? dockHoverArea : edgeSensor)
    }

    function findRunning(appId) {
        const list = ToplevelManager.toplevels.values;
        const needle = (appId || "").toLowerCase();
        if (!needle) return [];
        const matches = [];
        for (let i = 0; i < list.length; i++) {
            const id = (list[i].appId || "").toLowerCase();
            if (id === needle || id.includes(needle) || needle.includes(id)) {
                matches.push(list[i]);
            }
        }
        return matches;
    }

    function extraRunning() {
        const list = ToplevelManager.toplevels.values;
        const extras = [];
        const seen = {};
        for (let i = 0; i < list.length; i++) {
            const rawId = list[i].appId || "";
            const low = rawId.toLowerCase();
            if (!low) continue;
            if (!ShellConfig.isPinned(rawId) && !seen[low]) {
                seen[low] = true;
                extras.push(list[i]);
            }
        }
        return extras;
    }

    function openContextMenu(tileItem, label, toplevel, desktopId, cmd, iconName) {
        win.powerCardOpen = false;
        win.ctxLabel = label || "Window";
        win.ctxToplevel = toplevel || null;
        win.ctxDesktopId = desktopId || "";
        win.ctxCmd = cmd || null;
        win.ctxIcon = iconName || desktopId || "";
        win.ctxCenterX = tileItem.mapToItem(fullArea, tileItem.width / 2, 0).x;
        win.ctxOpen = true;
        win.hoverText = "";
    }

    function togglePowerCard(orbItem) {
        win.ctxOpen = false;
        win.hoverText = "";
        if (orbItem) win.orbCenterX = orbItem.mapToItem(fullArea, orbItem.width / 2, 0).x;
        win.powerCardOpen = !win.powerCardOpen;
    }

    function launchNewInstance(desktopId, cmd) {
        if (desktopId) {
            const entry = DesktopEntries.byId(desktopId) || DesktopEntries.heuristicLookup(desktopId);
            if (entry) { entry.execute(); return; }
        }
        if (cmd && cmd.length > 0) Quickshell.execDetached(cmd);
    }

    function runOrbCommand(actionId) {
        win.powerCardOpen = false;
        if (actionId === "studio") {
            if (typeof win.shell.toggleStudio === "function") win.shell.toggleStudio();
            else win.shell.openOnly("studio");
        } else if (actionId === "pulse") {
            if (typeof win.shell.togglePulse === "function") win.shell.togglePulse();
            else win.shell.openOnly("pulse");
        } else if (actionId === "capture") {
            if (typeof win.shell.toggleCapture === "function") win.shell.toggleCapture();
            else win.shell.openOnly("capture");
        } else if (actionId === "settings") {
            win.shell.openSettings();
        } else if (actionId === "theme") {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/set-theme", "toggle"]);
        } else if (actionId === "kitty") {
            Quickshell.execDetached(["kitty"]);
        } else if (actionId === "dolphin") {
            Quickshell.execDetached(["dolphin"]);
        } else if (actionId === "lock") {
            Quickshell.execDetached(["hyprlock"]);
        } else if (actionId === "power") {
            win.shell.openOnly("power");
        }
    }

    readonly property var powerCardItems: [
        { id: "studio",   icon: "󰏫", svg: "mondlicht-studio.svg",   label: "Folio",    sub: "Notes & Focus",     accent: true },
        { id: "pulse",    icon: "󰄪", svg: "mondlicht-pulse.svg",    label: "Vitals",   sub: "System Monitor",    accent: true },
        { id: "capture",  icon: "󰻛", svg: "mondlicht-capture.svg",  label: "Aperture", sub: "Capture & Gallery", accent: true },
        { id: "settings", icon: "󰒓", svg: "mondlicht-settings.svg", label: "Settings", sub: "Preferences",       accent: false },
        { id: "theme",    icon: Theme.isLight ? "󰖔" : "󰖨", label: Theme.isLight ? "Obsidian Luna" : "Sun Gaze", sub: "Toggle Theme", accent: false },
        { id: "kitty",    icon: "󰆍", label: "Kitty",    sub: "Terminal", accent: false },
        { id: "dolphin",  icon: "󰉋", label: "Dolphin",  sub: "Files", accent: false },
        { id: "lock",     icon: "󰌾", label: "Lock",     sub: "hyprlock", accent: false },
        { id: "power",    icon: "󰐥", label: "Power",    sub: "Power Menu", danger: true }
    ]

    Timer {
        id: hideTimer
        interval: 450
        onTriggered: {
            if (!win.ctxOpen && !win.powerCardOpen && !rootHover.hovered && win.hoverText.length === 0) {
                win.activeHover = false;
                win.hoveredTileIdx = -1;
            }
        }
    }

    Component {
        id: orbClusterComp
        RowLayout {
            id: orbClusterRoot
            spacing: 8
            readonly property bool dividerBefore: ShellConfig.orbPosition === "center" || ShellConfig.orbPosition === "right"
            readonly property bool dividerAfter: ShellConfig.orbPosition === "left" || ShellConfig.orbPosition === "center"

            Rectangle {
                visible: orbClusterRoot.dividerBefore
                width: 1
                height: 28
                color: Theme.rim
            }

            LunarEclipseOrb {
                id: orbBtn
                active: win.shell.launcherOpen || win.powerCardOpen
                onLeftClicked: {
                    win.powerCardOpen = false;
                    win.ctxOpen = false;
                    win.shell.openOnly("launcher");
                }
                onRightClicked: win.togglePowerCard(orbBtn)
                onHoveredChanged: function(isHov) {
                    if (isHov) {
                        win.hoveredTileIdx = -1;
                        win.hoverText = "Applications";
                        win.hoverCenterX = orbBtn.mapToItem(fullArea, orbBtn.width / 2, 0).x;
                    } else if (win.hoverText === "Applications") {
                        win.hoverText = "";
                    }
                }
            }

            Rectangle {
                visible: orbClusterRoot.dividerAfter
                width: 1
                height: 28
                color: Theme.rim
            }
        }
    }

    Item {
        id: fullArea
        anchors.fill: parent

        HoverHandler {
            id: rootHover
            onHoveredChanged: {
                if (hovered) {
                    hideTimer.stop();
                    win.activeHover = true;
                } else {
                    win.hoverText = "";
                    win.hoveredTileIdx = -1;
                    hideTimer.restart();
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            visible: win.ctxOpen || win.powerCardOpen
            onClicked: {
                win.ctxOpen = false;
                win.powerCardOpen = false;
            }
        }

        Item {
            id: edgeSensor
            anchors {
                bottom: parent.bottom
                horizontalCenter: parent.horizontalCenter
            }
            width: Math.max(360, dockRow.implicitWidth + 48)
            height: 6
        }

        Item {
            id: dockHoverArea
            anchors {
                bottom: parent.bottom
                horizontalCenter: parent.horizontalCenter
            }
            width: Math.max(380, dockRow.implicitWidth + 56)
            height: 82
        }

        // Hover Tooltip Pill
        Rectangle {
            id: tooltipPill
            visible: opacity > 0.01
            opacity: (win.revealed && win.hoverText.length > 0 && !win.ctxOpen && !win.powerCardOpen) ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 140 } }

            anchors {
                bottom: dockBox.top
                bottomMargin: 10
            }
            x: Math.max(8, Math.min(fullArea.width - width - 8, win.hoverCenterX - width / 2))
            width: tipTxt.implicitWidth + 20
            height: 26
            radius: Math.min(10, ShellConfig.cornerRadius)
            color: Theme.voidBg
            border.width: 1
            border.color: Theme.rim

            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 1
                color: Theme.sheen
            }

            Text {
                id: tipTxt
                anchors.centerIn: parent
                text: win.hoverText
                color: Theme.text
                font.family: Theme.fontSans
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        // Sculpted Power Card anchored above the Lunar Eclipse Orb
        Rectangle {
            id: powerCard
            visible: win.powerCardOpen || opacity > 0.01
            anchors {
                bottom: dockBox.top
                bottomMargin: 10
            }
            x: Math.max(10, Math.min(fullArea.width - width - 10, win.orbCenterX - width / 2))
            width: 396
            height: powerCardCol.implicitHeight + 20
            radius: Math.min(20, ShellConfig.cornerRadius + 4)
            color: Theme.voidBg
            border.width: 1
            border.color: Theme.rim
            opacity: win.powerCardOpen ? 1.0 : 0.0
            scale: win.powerCardOpen ? 1.0 : 0.94
            transformOrigin: Item.Bottom

            transform: Translate {
                y: win.powerCardOpen ? 0 : 18
                Behavior on y { SpringAnimation { spring: 3.6; damping: 0.28 } }
            }
            Behavior on scale { SpringAnimation { spring: 3.6; damping: 0.28 } }
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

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
                id: powerCardCol
                anchors {
                    fill: parent
                    margins: 10
                }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8

                    Text {
                        text: Theme.isLight ? "☀" : "◐"
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: 13
                    }
                    Text {
                        text: "Quick Menu"
                        color: Theme.text
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }
                    Rectangle {
                        radius: 6
                        width: modeLbl.implicitWidth + 12
                        height: 20
                        color: Theme.accentSoft
                        border.width: 1
                        border.color: Theme.rim
                        Text {
                            id: modeLbl
                            anchors.centerIn: parent
                            text: Theme.themeName
                            color: Theme.accent
                            font.family: Theme.fontSans
                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 6
                    rowSpacing: 6

                    Repeater {
                        model: win.powerCardItems
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 40
                            radius: Math.min(10, ShellConfig.cornerRadius - 1)
                            color: pcHov.hovered
                                ? (modelData.danger ? Theme.dangerSoft : Theme.elevatedBg)
                                : Theme.surfaceSoft
                            border.width: 1
                            border.color: pcHov.hovered
                                ? (modelData.danger ? Theme.crit : Theme.accent)
                                : Theme.rim
                            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 9; rightMargin: 8 }
                                spacing: 7

                                Image {
                                    visible: Boolean(modelData.svg)
                                    Layout.preferredWidth: 19
                                    Layout.preferredHeight: 19
                                    sourceSize: Qt.size(38, 38)
                                    smooth: true
                                    source: modelData.svg
                                        ? ("file://" + Quickshell.env("HOME") + "/.local/share/icons/hicolor/scalable/apps/" + modelData.svg)
                                        : ""
                                }

                                Text {
                                    visible: !modelData.svg
                                    text: modelData.icon
                                    color: modelData.danger ? Theme.crit : (modelData.accent ? Theme.accent : Theme.secondary)
                                    font.family: Theme.fontMono
                                    font.pixelSize: 15
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        text: modelData.label
                                        color: modelData.danger ? Theme.crit : Theme.text
                                        font.family: Theme.fontSans
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: modelData.sub
                                        color: Theme.muted
                                        font.family: Theme.fontSans
                                        font.pixelSize: 9
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }
                            }

                            HoverHandler { id: pcHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.runOrbCommand(modelData.id)
                            }
                        }
                    }
                }
            }
        }

        // Right-Click Context Menu
        Rectangle {
            id: ctxMenu
            visible: win.ctxOpen
            anchors {
                bottom: dockBox.top
                bottomMargin: 10
            }
            x: Math.max(8, Math.min(fullArea.width - width - 8, win.ctxCenterX - width / 2))
            width: 172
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
                spacing: 3

                Text {
                    text: win.ctxLabel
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
                    visible: win.ctxToplevel !== null
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: fHov.hovered ? Theme.elevatedBg : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰖯"; color: Theme.accent; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "Focus Window"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: fHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (win.ctxToplevel) win.ctxToplevel.activate();
                            win.ctxOpen = false;
                            win.ctxToplevel = null;
                        }
                    }
                }

                Rectangle {
                    visible: win.ctxDesktopId.length > 0 || win.ctxCmd !== null
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: nwHov.hovered ? Theme.elevatedBg : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰐕"; color: Theme.ok; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "New Window"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: nwHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            win.launchNewInstance(win.ctxDesktopId, win.ctxCmd);
                            win.ctxOpen = false;
                            win.ctxToplevel = null;
                        }
                    }
                }

                Rectangle {
                    id: pinRowRect
                    readonly property string pinTargetId: win.ctxDesktopId || (win.ctxToplevel ? (win.ctxToplevel.appId || "") : "")
                    readonly property bool currentlyPinned: ShellConfig.isPinned(pinTargetId)
                    visible: pinTargetId.length > 0 && (!currentlyPinned || ShellConfig.pinnedApps.length > 1)
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: pinHov.hovered ? Theme.elevatedBg : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: pinRowRect.currentlyPinned ? "󰐃" : "󰐄"; color: Theme.secondary; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text {
                            text: pinRowRect.currentlyPinned ? "Unpin from Dock" : "Pin to Dock"
                            color: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            Layout.fillWidth: true
                        }
                    }
                    HoverHandler { id: pinHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (pinRowRect.currentlyPinned) {
                                ShellConfig.unpinApp(pinRowRect.pinTargetId);
                            } else {
                                ShellConfig.pinApp({
                                    id: pinRowRect.pinTargetId,
                                    label: win.ctxLabel,
                                    icon: win.ctxIcon || pinRowRect.pinTargetId,
                                    cmd: win.ctxCmd || []
                                });
                            }
                            win.ctxOpen = false;
                            win.ctxToplevel = null;
                        }
                    }
                }

                Rectangle {
                    visible: win.ctxToplevel !== null
                    Layout.fillWidth: true
                    height: 28
                    radius: 7
                    color: clHov.hovered ? Theme.crit : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 8
                        Text { text: "󰅖"; color: clHov.hovered ? Theme.accentFg : Theme.crit; font.family: Theme.fontMono; font.pixelSize: 13 }
                        Text { text: "Close Window"; color: clHov.hovered ? Theme.accentFg : Theme.crit; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
                    }
                    HoverHandler { id: clHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (win.ctxToplevel) win.ctxToplevel.close();
                            win.ctxOpen = false;
                            win.ctxToplevel = null;
                        }
                    }
                }
            }
        }

        // Precision Eclipse Glass Dock
        Rectangle {
            id: dockBox
            anchors {
                bottom: parent.bottom
                bottomMargin: 10
                horizontalCenter: parent.horizontalCenter
            }
            implicitWidth: dockRow.implicitWidth + 24
            implicitHeight: 62
            radius: Math.min(20, ShellConfig.cornerRadius + 4)
            color: Theme.voidBg
            border.width: 1
            border.color: Theme.rim
            opacity: win.revealed ? 1.0 : 0.0

            transform: Translate {
                y: win.revealed ? 0 : 82
                Behavior on y { SpringAnimation { spring: 3.6; damping: 0.28 } }
            }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on implicitWidth { SpringAnimation { spring: 3.6; damping: 0.28 } }

            // Inner top-edge specular sheen hairline
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 16
                radius: Math.max(4, dockBox.radius - 1)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.sheen }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            // Clipped shimmer carrier keeps tile hover scale unclipped
            Item {
                anchors { fill: parent; margins: 1 }
                clip: true

                Rectangle {
                    id: dockShimmer
                    anchors { top: parent.top; bottom: parent.bottom }
                    width: 120
                    x: -width
                    visible: opacity > 0.01
                    opacity: 0.0
                    radius: Math.max(4, dockBox.radius - 1)
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                    Connections {
                        target: Theme
                        function onThemePulseIdChanged() { dockShimmerAnim.restart(); }
                    }
                    ParallelAnimation {
                        id: dockShimmerAnim
                        NumberAnimation { target: dockShimmer; property: "x"; from: -120; to: dockBox.width + 20; duration: 480; easing.type: Easing.OutCubic }
                        SequentialAnimation {
                            NumberAnimation { target: dockShimmer; property: "opacity"; from: 0.0; to: 1.0; duration: 150; easing.type: Easing.OutQuad }
                            NumberAnimation { target: dockShimmer; property: "opacity"; from: 1.0; to: 0.0; duration: 330; easing.type: Easing.InCubic }
                        }
                    }
                }
            }

            RowLayout {
                id: dockRow
                anchors.centerIn: parent
                spacing: 8

                Loader {
                    active: ShellConfig.orbPosition === "left"
                    visible: active
                    sourceComponent: orbClusterComp
                }

                Repeater {
                    model: ShellConfig.pinnedApps
                    Rectangle {
                        id: pinnedTile
                        required property var modelData
                        required property int index
                        readonly property var matches: win.findRunning(modelData.id)
                        readonly property bool isRunning: matches.length > 0
                        readonly property bool isActive: isRunning && matches.some(t => t.activated)
                        readonly property int waveDist: win.hoveredTileIdx >= 0 ? Math.abs(index - win.hoveredTileIdx) : 99

                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 50
                        radius: Math.min(13, ShellConfig.cornerRadius + 1)
                        color: tileHover.hovered ? Theme.elevatedBg : (isActive ? Theme.activeItemBg : "transparent")
                        border.width: tileHover.hovered ? 1 : 0
                        border.color: Theme.rim
                        scale: waveDist === 0 ? 1.14 : (waveDist === 1 ? 1.05 : 1.0)
                        transform: Translate {
                            y: pinnedTile.waveDist === 0 ? -4 : (pinnedTile.waveDist === 1 ? -1.5 : 0)
                            Behavior on y { SpringAnimation { spring: 3.6; damping: 0.28 } }
                        }

                        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 160 } }
                        Behavior on scale { SpringAnimation { spring: 3.6; damping: 0.28 } }

                        Image {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -2
                            width: 34
                            height: 34
                            sourceSize: Qt.size(34, 34)
                            fillMode: Image.PreserveAspectFit
                            source: Quickshell.iconPath(modelData.icon, true)
                            smooth: true
                        }

                        // Glowing Lunar Beam indicator
                        Rectangle {
                            visible: isActive
                            anchors { bottom: parent.bottom; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
                            width: 22
                            height: 6
                            radius: 3
                            color: Theme.accentSoft
                        }

                        Rectangle {
                            visible: isRunning
                            anchors { bottom: parent.bottom; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
                            width: isActive ? 16 : 6
                            height: 3
                            radius: 1.5
                            color: isActive ? Theme.accent : Theme.muted
                            Behavior on width { SpringAnimation { spring: 3.6; damping: 0.28 } }
                        }

                        HoverHandler {
                            id: tileHover
                            cursorShape: Qt.PointingHandCursor
                            onHoveredChanged: {
                                if (hovered) {
                                    win.hoveredTileIdx = pinnedTile.index;
                                    win.hoverText = modelData.label;
                                    win.hoverCenterX = pinnedTile.mapToItem(fullArea, pinnedTile.width / 2, 0).x;
                                } else {
                                    if (win.hoveredTileIdx === pinnedTile.index) win.hoveredTileIdx = -1;
                                    if (win.hoverText === modelData.label) win.hoverText = "";
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton) {
                                    win.openContextMenu(pinnedTile, modelData.label, isRunning ? matches[0] : null, modelData.id, modelData.cmd, modelData.icon);
                                    return;
                                }
                                win.ctxOpen = false;
                                win.powerCardOpen = false;
                                if (isRunning) {
                                    matches[0].activate();
                                } else {
                                    win.launchNewInstance(modelData.id, modelData.cmd);
                                }
                            }
                        }
                    }
                }

                Loader {
                    active: ShellConfig.orbPosition === "center"
                    visible: active
                    sourceComponent: orbClusterComp
                }

                Repeater {
                    model: win.extraRunning()
                    Rectangle {
                        id: extraTile
                        required property var modelData
                        required property int index
                        readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId)
                        readonly property string appLabel: (entry && entry.name) ? entry.name : (modelData.appId || "App")
                        readonly property string iconName: entry && entry.icon ? entry.icon : "application-x-executable"
                        readonly property int tileIdx: ShellConfig.pinnedApps.length + index
                        readonly property int waveDist: win.hoveredTileIdx >= 0 ? Math.abs(tileIdx - win.hoveredTileIdx) : 99

                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 50
                        radius: Math.min(13, ShellConfig.cornerRadius + 1)
                        color: runHover.hovered ? Theme.elevatedBg : (modelData.activated ? Theme.activeItemBg : "transparent")
                        border.width: runHover.hovered ? 1 : 0
                        border.color: Theme.rim
                        scale: waveDist === 0 ? 1.14 : (waveDist === 1 ? 1.05 : 1.0)
                        transform: Translate {
                            y: extraTile.waveDist === 0 ? -4 : (extraTile.waveDist === 1 ? -1.5 : 0)
                            Behavior on y { SpringAnimation { spring: 3.6; damping: 0.28 } }
                        }

                        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 160 } }
                        Behavior on scale { SpringAnimation { spring: 3.6; damping: 0.28 } }

                        Image {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -2
                            width: 34
                            height: 34
                            sourceSize: Qt.size(34, 34)
                            fillMode: Image.PreserveAspectFit
                            source: Quickshell.iconPath(extraTile.iconName, true)
                            smooth: true
                        }

                        Rectangle {
                            visible: modelData.activated
                            anchors { bottom: parent.bottom; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
                            width: 22
                            height: 6
                            radius: 3
                            color: Theme.accentSoft
                        }

                        Rectangle {
                            anchors { bottom: parent.bottom; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
                            width: modelData.activated ? 16 : 6
                            height: 3
                            radius: 1.5
                            color: modelData.activated ? Theme.accent : Theme.muted
                            Behavior on width { SpringAnimation { spring: 3.6; damping: 0.28 } }
                        }

                        HoverHandler {
                            id: runHover
                            cursorShape: Qt.PointingHandCursor
                            onHoveredChanged: {
                                if (hovered) {
                                    win.hoveredTileIdx = extraTile.tileIdx;
                                    win.hoverText = extraTile.appLabel;
                                    win.hoverCenterX = extraTile.mapToItem(fullArea, extraTile.width / 2, 0).x;
                                } else {
                                    if (win.hoveredTileIdx === extraTile.tileIdx) win.hoveredTileIdx = -1;
                                    if (win.hoverText === extraTile.appLabel) win.hoverText = "";
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton) {
                                    win.openContextMenu(extraTile, extraTile.appLabel, modelData, entry ? entry.id : modelData.appId, null, extraTile.iconName);
                                    return;
                                }
                                win.ctxOpen = false;
                                win.powerCardOpen = false;
                                modelData.activate();
                            }
                        }
                    }
                }

                Rectangle {
                    width: 1
                    height: 28
                    color: Theme.rim
                }

                // Wallpaper switcher
                Rectangle {
                    id: wallTile
                    width: 42
                    height: 46
                    radius: Math.min(12, ShellConfig.cornerRadius)
                    color: win.shell.wallpaperOpen ? Theme.accent : (wallHover.hovered ? Theme.elevatedBg : "transparent")
                    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 160 } }
                    Text {
                        anchors.centerIn: parent
                        text: "󰸉"
                        color: win.shell.wallpaperOpen ? Theme.accentFg : Theme.secondary
                        font.family: Theme.fontMono
                        font.pixelSize: 20
                    }
                    HoverHandler {
                        id: wallHover
                        cursorShape: Qt.PointingHandCursor
                        onHoveredChanged: {
                            if (hovered) {
                                win.hoveredTileIdx = -1;
                                win.hoverText = "Wallpapers";
                                win.hoverCenterX = wallTile.mapToItem(fullArea, wallTile.width / 2, 0).x;
                            } else if (win.hoverText === "Wallpapers") {
                                win.hoverText = "";
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            win.ctxOpen = false;
                            win.powerCardOpen = false;
                            win.shell.openOnly("wallpaper");
                        }
                    }
                }

                Loader {
                    active: ShellConfig.orbPosition === "right"
                    visible: active
                    sourceComponent: orbClusterComp
                }
            }
        }
    }
}
