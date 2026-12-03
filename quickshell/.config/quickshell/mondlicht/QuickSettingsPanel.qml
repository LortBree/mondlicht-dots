import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Services.Mpris

PanelWindow {
    id: win
    required property var shell
    required property var backend

    anchors { top: true; bottom: true; left: true; right: true }

    visible: win.shell.quickSettingsOpen || card.opacity > 0.01
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "obsidian-popover"
    WlrLayershell.keyboardFocus: win.shell.quickSettingsOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property string page: "main" // "main" | "wifi" | "bluetooth" | "audio" | "nightlight" | "display"
    property string wifiSelectedSsid: ""
    property bool wifiShowPass: false
    property string footerHint: ""

    function openPage(target) {
        win.wifiSelectedSsid = "";
        win.wifiShowPass = false;
        win.page = target;
        if (target === "wifi") {
            win.backend.refreshAll();
            win.backend.rescanWifi();
        }
    }

    Component.onCompleted: {
        win.backend.activePoll = true;
        win.backend.refreshAll();
    }

    Component.onDestruction: {
        win.backend.activePoll = win.shell.settingsOpen;
        if (win.backend.btAdapter && win.backend.btAdapter.discovering) {
            win.backend.btAdapter.discovering = false;
        }
    }

    Connections {
        target: win.shell
        function onQuickSettingsOpenChanged() {
            win.backend.activePoll = win.shell.quickSettingsOpen || win.shell.settingsOpen;
            if (win.shell.quickSettingsOpen) {
                win.backend.refreshAll();
            } else {
                win.page = "main";
                win.wifiSelectedSsid = "";
                win.wifiShowPass = false;
                win.footerHint = "";
                if (win.backend.btAdapter && win.backend.btAdapter.discovering) {
                    win.backend.btAdapter.discovering = false;
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: win.shell.quickSettingsOpen = false
    }

    component SplitTile: Rectangle {
        id: st
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property bool showChevron: false
        signal toggleClicked()
        signal subClicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 58
        radius: 10
        color: st.active ? Theme.accent : (tileHov.hovered ? Theme.elevatedBg : Theme.glassBg)
        border.width: 1
        border.color: st.active ? Theme.accent : Theme.rim
        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 130 } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8
            Text {
                text: st.icon
                color: st.active ? Theme.accentFg : Theme.text
                font.family: Theme.fontMono
                font.pixelSize: 18
                Layout.alignment: Qt.AlignVCenter
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1
                Text {
                    text: st.title
                    color: st.active ? Theme.accentFg : Theme.text
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    visible: st.subtitle.length > 0
                    text: st.subtitle
                    color: st.active ? Theme.accentFg : Theme.muted
                    opacity: 0.85
                    font.family: Theme.fontSans
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
            Rectangle {
                visible: st.showChevron
                width: 24; height: 34; radius: 7
                color: chevHov.hovered ? Theme.subtleBg : "transparent"
                Layout.alignment: Qt.AlignVCenter
                Text {
                    anchors.centerIn: parent
                    text: "›"
                    color: st.active ? Theme.accentFg : Theme.muted
                    font.pixelSize: 16
                }
                HoverHandler { id: chevHov; cursorShape: Qt.PointingHandCursor }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: st.subClicked()
                }
            }
        }

        HoverHandler { id: tileHov }
        MouseArea {
            anchors.fill: parent
            anchors.rightMargin: st.showChevron ? 34 : 0
            cursorShape: Qt.PointingHandCursor
            onClicked: st.toggleClicked()
        }
    }

    component InlineSlider: RowLayout {
        id: isRow
        property string icon: ""
        property string valueText: ""
        property real minVal: 0
        property real maxVal: 100
        property real value: 50
        property bool showArrow: false
        signal iconClicked()
        signal moved(real v)
        signal arrowClicked()

        Layout.fillWidth: true
        spacing: 10

        Text {
            text: isRow.icon
            color: Theme.text
            font.family: Theme.fontMono
            font.pixelSize: 17
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: isRow.iconClicked() }
        }
        Item {
            Layout.fillWidth: true
            height: 18
            readonly property real ratio: Math.max(0, Math.min(1, (isRow.value - isRow.minVal) / Math.max(0.0001, isRow.maxVal - isRow.minVal)))
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 5; radius: 3; color: Theme.trackBg
                Rectangle { width: Math.max(6, parent.width * parent.parent.ratio); height: parent.height; radius: 3; color: Theme.accent }
            }
            Rectangle {
                x: Math.max(0, Math.min(parent.width - width, parent.width * parent.ratio - width / 2))
                anchors.verticalCenter: parent.verticalCenter
                width: 14; height: 14; radius: 7; color: Theme.text; border.width: 2; border.color: Theme.accent
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                function emitX(mx) {
                    const r = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                    isRow.moved(isRow.minVal + r * (isRow.maxVal - isRow.minVal));
                }
                onPressed: function(m) { emitX(m.x); }
                onPositionChanged: function(m) { if (pressed) emitX(m.x); }
            }
        }
        Text {
            text: isRow.valueText
            color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11
            Layout.preferredWidth: 36; horizontalAlignment: Text.AlignRight
        }
        Rectangle {
            visible: isRow.showArrow
            width: 24; height: 22; radius: 6
            color: arHov.hovered ? Theme.elevatedBg : "transparent"
            Text { anchors.centerIn: parent; text: "›"; color: arHov.hovered ? Theme.text : Theme.muted; font.pixelSize: 15 }
            HoverHandler { id: arHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: isRow.arrowClicked() }
        }
        Item { visible: !isRow.showArrow; width: 24; height: 1 }
    }

    component SubHeader: RowLayout {
        id: sh
        property string title: ""
        property string actionIcon: ""
        property bool actionActive: false
        property string pillText: ""
        property bool pillActive: false
        signal backClicked()
        signal actionClicked()
        signal pillClicked()

        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            width: 28; height: 28; radius: 8
            color: bHov.hovered ? Theme.elevatedBg : Theme.glassBg
            border.width: 1; border.color: Theme.rim
            Text { anchors.centerIn: parent; text: "←"; color: Theme.text; font.pixelSize: 14 }
            HoverHandler { id: bHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sh.backClicked() }
        }
        Text {
            text: sh.title
            color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 13; font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
        Rectangle {
            visible: sh.actionIcon.length > 0
            width: 28; height: 28; radius: 8
            color: sh.actionActive ? Theme.accent : (aHov.hovered ? Theme.elevatedBg : Theme.glassBg)
            border.width: 1; border.color: sh.actionActive ? Theme.accent : Theme.rim
            Text { anchors.centerIn: parent; text: sh.actionIcon; color: sh.actionActive ? Theme.accentFg : Theme.text; font.family: Theme.fontMono; font.pixelSize: 14 }
            HoverHandler { id: aHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sh.actionClicked() }
        }
        Rectangle {
            visible: sh.pillText.length > 0
            width: 44; height: 24; radius: 12
            color: sh.pillActive ? Theme.accent : Theme.glassBg
            border.width: 1; border.color: sh.pillActive ? Theme.accent : Theme.rim
            Text { anchors.centerIn: parent; text: sh.pillText; color: sh.pillActive ? Theme.accentFg : Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sh.pillClicked() }
        }
    }

    component DeepLinkFooter: Rectangle {
        id: dl
        property string label: ""
        signal triggered()
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        radius: 8
        color: dlHov.hovered ? Theme.elevatedBg : Theme.glassBg
        border.width: 1; border.color: dlHov.hovered ? Theme.accent : Theme.rim
        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            Text { text: dl.label; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Text { text: "›"; color: Theme.accent; font.pixelSize: 14 }
        }
        HoverHandler { id: dlHov; cursorShape: Qt.PointingHandCursor }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dl.triggered() }
    }

    Rectangle {
        id: card
        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
            rightMargin: 70
        }
        width: 384
        height: win.page === "main" ? Math.min(650, Math.max(468, mainCol.implicitHeight + 32)) : 520
        radius: Math.min(18, Theme.radius + 3)
        color: Theme.voidBg
        border.width: 1
        border.color: Theme.rim
        opacity: win.shell.quickSettingsOpen ? 1.0 : 0.0

        transform: Translate {
            x: win.shell.quickSettingsOpen ? 0 : 48
            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        Keys.onEscapePressed: {
            if (win.page !== "main") win.openPage("main");
            else win.shell.quickSettingsOpen = false;
        }

        MouseArea {
            anchors.fill: parent
            onClicked: function(m) { m.accepted = true; }
        }

        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 22; radius: 13
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.sheen }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        // MAIN QUICK SETTINGS VIEW (Win11 24H2)
        ColumnLayout {
            id: mainCol
            visible: win.page === "main"
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 10

            // Top Compact Header with 1-Click Obsidian Luna / Sun Gaze Mode Pill
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: "Quick Settings"
                    color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
                Rectangle {
                    radius: Math.max(6, Theme.radius - 4)
                    color: qsThmHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                    border.width: 1; border.color: qsThmHov.hovered ? Theme.accent : Theme.rim
                    implicitWidth: qsThmRow.implicitWidth + 14
                    implicitHeight: 24
                    RowLayout {
                        id: qsThmRow
                        anchors.centerIn: parent; spacing: 5
                        Text { text: Theme.isLight ? "󰖨" : "󰖔"; color: Theme.accent; font.family: Theme.fontMono; font.pixelSize: 12 }
                        Text { text: Theme.themeName; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold }
                    }
                    HoverHandler { id: qsThmHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: win.backend.switchTheme(Theme.isLight ? "dark" : "light")
                    }
                }
            }

            // Dynamic MPRIS Media Player Card
            Rectangle {
                visible: !!win.backend.activePlayer
                Layout.fillWidth: true
                Layout.preferredHeight: 62
                radius: 10
                color: Theme.glassBg
                border.width: 1; border.color: Theme.rim

                RowLayout {
                    anchors { fill: parent; margins: 10 }
                    spacing: 10
                    Rectangle {
                        width: 42; height: 42; radius: 7; color: Theme.elevatedBg; clip: true
                        Image {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            source: (win.backend.activePlayer && win.backend.activePlayer.trackArtUrl) ? win.backend.activePlayer.trackArtUrl : ""
                        }
                        Text {
                            visible: !(win.backend.activePlayer && win.backend.activePlayer.trackArtUrl)
                            anchors.centerIn: parent; text: "󰝚"; color: Theme.accent; font.family: Theme.fontMono; font.pixelSize: 18
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: (win.backend.activePlayer && win.backend.activePlayer.trackTitle) ? win.backend.activePlayer.trackTitle : "Media Playing"
                            color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true
                        }
                        Text {
                            text: (win.backend.activePlayer && win.backend.activePlayer.trackArtist) ? win.backend.activePlayer.trackArtist : ((win.backend.activePlayer && win.backend.activePlayer.identity) || "")
                            color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true
                        }
                    }
                    RowLayout {
                        spacing: 4
                        Rectangle {
                            width: 26; height: 26; radius: 7; color: prevHov.hovered ? Theme.elevatedBg : "transparent"
                            Text { anchors.centerIn: parent; text: "󰒮"; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 14 }
                            HoverHandler { id: prevHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.backend.activePlayer) win.backend.activePlayer.previous(); } }
                        }
                        Rectangle {
                            width: 30; height: 30; radius: 8; color: Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: (win.backend.activePlayer && win.backend.activePlayer.playbackState === MprisPlaybackState.Playing) ? "󰏤" : "󰐊"
                                color: Theme.accentFg; font.family: Theme.fontMono; font.pixelSize: 15
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.backend.activePlayer) win.backend.activePlayer.togglePlaying(); } }
                        }
                        Rectangle {
                            width: 26; height: 26; radius: 7; color: nextHov.hovered ? Theme.elevatedBg : "transparent"
                            Text { anchors.centerIn: parent; text: "󰒭"; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 14 }
                            HoverHandler { id: nextHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (win.backend.activePlayer) win.backend.activePlayer.next(); } }
                        }
                    }
                }
            }

            // 2x4 Win11 Split Quick Tiles
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                SplitTile {
                    icon: win.backend.wifiOn ? "󰖩" : "󰖪"
                    title: "Wi-Fi"
                    subtitle: win.backend.wifiSsid
                    active: win.backend.wifiOn
                    showChevron: true
                    onToggleClicked: win.backend.setWifiEnabled(!win.backend.wifiOn)
                    onSubClicked: win.openPage("wifi")
                }

                SplitTile {
                    icon: win.backend.btOn ? "󰂯" : "󰂲"
                    title: "Bluetooth"
                    subtitle: win.backend.btSubtitle
                    active: win.backend.btOn
                    showChevron: true
                    onToggleClicked: { if (win.backend.btAdapter) win.backend.btAdapter.enabled = !win.backend.btAdapter.enabled; }
                    onSubClicked: win.openPage("bluetooth")
                }

                SplitTile {
                    icon: "󰀝"
                    title: "Airplane Mode"
                    subtitle: win.backend.airplaneOn ? "Radios off" : "Off"
                    active: win.backend.airplaneOn
                    onToggleClicked: win.backend.setAirplaneMode(!win.backend.airplaneOn)
                }

                SplitTile {
                    icon: win.shell.nightLightOn ? "󰖔" : "󰖨"
                    title: "Night Light"
                    subtitle: win.shell.nightLightOn ? (win.shell.nightLightTemp + "K") : "Off"
                    active: win.shell.nightLightOn
                    showChevron: true
                    onToggleClicked: win.backend.toggleNightLight()
                    onSubClicked: win.openPage("nightlight")
                }

                SplitTile {
                    icon: win.shell.dndOn ? "󰂛" : "󰂜"
                    title: "Do Not Disturb"
                    subtitle: win.shell.dndOn ? "Muted" : "Active"
                    active: win.shell.dndOn
                    onToggleClicked: win.shell.dndOn = !win.shell.dndOn
                }

                SplitTile {
                    icon: win.shell.keepAwakeOn ? "󰅶" : "󰛊"
                    title: "Keep Awake"
                    subtitle: win.shell.keepAwakeOn ? "On" : "Off"
                    active: win.shell.keepAwakeOn
                    onToggleClicked: win.backend.toggleKeepAwake()
                }

                SplitTile {
                    icon: "󰍹"
                    title: "Display Mode"
                    subtitle: (win.backend.monitorsList || []).length > 1 ? win.backend.displayMode : "Single display"
                    active: false
                    showChevron: true
                    onToggleClicked: win.openPage("display")
                    onSubClicked: win.openPage("display")
                }

                // Dual Capture Split Action (Screenshot | Record)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 58
                    radius: 10
                    color: win.shell.recordingOn ? Theme.crit : Theme.glassBg
                    border.width: 1
                    border.color: win.shell.recordingOn ? Theme.crit : Theme.rim
                    clip: true

                    RowLayout {
                        anchors.fill: parent
                        spacing: 0
                        Rectangle {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            color: (!win.shell.recordingOn && shotHov.hovered) ? Theme.elevatedBg : "transparent"
                            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }
                            RowLayout {
                                anchors.centerIn: parent; spacing: 6
                                Text { text: "󰹑"; color: win.shell.recordingOn ? Theme.accentFg : Theme.text; font.family: Theme.fontMono; font.pixelSize: 16 }
                                Text { text: "Shot"; color: win.shell.recordingOn ? Theme.accentFg : Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold }
                            }
                            HoverHandler { id: shotHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    win.shell.quickSettingsOpen = false;
                                    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/screenshot", "region"]);
                                }
                            }
                        }
                        Rectangle { width: 1; Layout.fillHeight: true; Layout.topMargin: 10; Layout.bottomMargin: 10; color: Theme.rim }
                        Rectangle {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            color: (!win.shell.recordingOn && recHov.hovered) ? Theme.dangerSoft : "transparent"
                            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }
                            RowLayout {
                                anchors.centerIn: parent; spacing: 6
                                Text { text: win.shell.recordingOn ? "󰓛" : "󰻂"; color: win.shell.recordingOn ? Theme.accentFg : Theme.crit; font.family: Theme.fontMono; font.pixelSize: 16 }
                                Text { text: win.shell.recordingOn ? "Stop" : "REC"; color: win.shell.recordingOn ? Theme.accentFg : (recHov.hovered ? Theme.crit : Theme.text); font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold }
                            }
                            HoverHandler { id: recHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    win.shell.quickSettingsOpen = false;
                                    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/screen-record", win.shell.recordingOn ? "stop" : "region"]);
                                }
                            }
                        }
                    }
                }
            }

            // Power Mode Selector
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                radius: 10
                color: Theme.glassBg
                border.width: 1; border.color: Theme.rim

                RowLayout {
                    anchors { fill: parent; margins: 4 }
                    spacing: 4
                    Repeater {
                        model: {
                            const items = [
                                { profile: PowerProfile.PowerSaver, icon: "󰌪", label: "Saver" },
                                { profile: PowerProfile.Balanced, icon: "󰾅", label: "Balanced" }
                            ];
                            if (PowerProfiles.hasPerformanceProfile) {
                                items.push({ profile: PowerProfile.Performance, icon: "󰓅", label: "Perf" });
                            }
                            return items;
                        }
                        Rectangle {
                            required property var modelData
                            readonly property bool active: PowerProfiles.profile === modelData.profile
                            Layout.fillWidth: true; Layout.fillHeight: true; radius: 7
                            color: active ? Theme.accent : (pwrModeHov.hovered ? Theme.elevatedBg : "transparent")
                            RowLayout {
                                anchors.centerIn: parent; spacing: 5
                                Text { text: modelData.icon; color: active ? Theme.accentFg : Theme.muted; font.family: Theme.fontMono; font.pixelSize: 13 }
                                Text { text: modelData.label; color: active ? Theme.accentFg : Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: active ? Font.DemiBold : Font.Medium }
                            }
                            HoverHandler { id: pwrModeHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: PowerProfiles.profile = modelData.profile }
                        }
                    }
                }
            }

            // Brightness (hidden if no backlight) + Volume & Sound Mixer Chevron
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: win.backend.hasBacklight ? 82 : 46
                radius: 10
                color: Theme.glassBg
                border.width: 1; border.color: Theme.rim

                ColumnLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 10

                    InlineSlider {
                        visible: win.backend.hasBacklight
                        icon: "󰃟"
                        minVal: 5; maxVal: 100
                        value: win.backend.brightPct
                        valueText: win.backend.brightPct + "%"
                        onMoved: function(v) { win.backend.setBrightness(v); }
                    }

                    InlineSlider {
                        icon: win.backend.audioMuted ? "󰖁" : "󰕾"
                        minVal: 0; maxVal: 100
                        value: win.backend.audioPct
                        valueText: win.backend.audioPct + "%"
                        showArrow: true
                        onIconClicked: win.backend.toggleNodeMute("@DEFAULT_AUDIO_SINK@")
                        onMoved: function(v) { win.backend.setNodeVolume("@DEFAULT_AUDIO_SINK@", v); }
                        onArrowClicked: win.openPage("audio")
                    }
                }
            }

            // Footer Bar with clear hover hint
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: win.footerHint.length > 0 ? win.footerHint : (win.backend.batPct >= 0 ? win.backend.fmtBatFooter() : "Mondlicht")
                    color: win.footerHint.length > 0 ? Theme.accent : Theme.muted
                    font.family: Theme.fontSans; font.pixelSize: 11
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Repeater {
                    model: [
                        { id: "settings", icon: "",  hint: "All Settings", crit: false, img: true },
                        { id: "power",    icon: "󰐥", hint: "Power Menu",   crit: true,  img: false }
                    ]
                    Rectangle {
                        required property var modelData
                        width: 32; height: 28; radius: 8
                        color: fHov.hovered ? Theme.elevatedBg : Theme.glassBg
                        border.width: 1; border.color: Theme.rim
                        Text {
                            visible: !modelData.img
                            anchors.centerIn: parent
                            text: modelData.icon
                            color: modelData.crit ? Theme.crit : Theme.text
                            font.family: Theme.fontMono; font.pixelSize: 14
                        }
                        Image {
                            visible: modelData.img
                            anchors.centerIn: parent
                            width: 17; height: 17; sourceSize: Qt.size(34, 34); smooth: true
                            source: "file://" + Quickshell.env("HOME") + "/.local/share/icons/hicolor/scalable/apps/mondlicht-settings.svg"
                        }
                        HoverHandler {
                            id: fHov; cursorShape: Qt.PointingHandCursor
                            onHoveredChanged: win.footerHint = hovered ? modelData.hint : (win.footerHint === modelData.hint ? "" : win.footerHint)
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.id === "settings") win.shell.openSettingsTab("system", "");
                                else if (modelData.id === "power") win.shell.openOnly("power");
                            }
                        }
                    }
                }
            }
        }

        // SUB-PAGE 1: WI-FI
        ColumnLayout {
            visible: win.page === "wifi"
            anchors { fill: parent; margins: 16 }
            spacing: 10

            SubHeader {
                title: "Wi-Fi"
                actionIcon: "󰑓"
                actionActive: win.backend.wifiScanning
                pillText: win.backend.wifiOn ? "On" : "Off"
                pillActive: win.backend.wifiOn
                onBackClicked: win.openPage("main")
                onActionClicked: win.backend.rescanWifi()
                onPillClicked: win.backend.setWifiEnabled(!win.backend.wifiOn)
            }

            Rectangle {
                visible: win.backend.netStatusMsg.length > 0
                Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 8
                color: win.backend.netStatusError ? Theme.dangerSoft : Theme.glassBg
                border.width: 1; border.color: win.backend.netStatusError ? Theme.crit : Theme.rim
                Text { anchors { fill: parent; leftMargin: 10; rightMargin: 10 } verticalAlignment: Text.AlignVCenter; text: win.backend.netStatusMsg; color: win.backend.netStatusError ? Theme.crit : Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; elide: Text.ElideRight }
            }

            Flickable {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; contentWidth: width; contentHeight: wifiCol.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: wifiCol
                    width: parent.width
                    spacing: 6
                    Text {
                        visible: !win.backend.wifiOn || win.backend.wifiNetworks.length === 0
                        text: !win.backend.wifiOn ? "Wi-Fi is turned off" : "No networks found"
                        color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 12; Layout.alignment: Qt.AlignHCenter
                    }
                    Repeater {
                        model: win.backend.wifiOn ? win.backend.wifiNetworks : []
                        Rectangle {
                            required property var modelData
                            readonly property bool expanded: win.wifiSelectedSsid === modelData.ssid
                            Layout.fillWidth: true; implicitHeight: nCol.implicitHeight + 16; radius: 10
                            color: (modelData.active || expanded) ? Theme.elevatedBg : Theme.glassBg
                            border.width: 1; border.color: (modelData.active || expanded) ? Theme.accent : Theme.rim
                            ColumnLayout {
                                id: nCol
                                anchors { fill: parent; margins: 8 }
                                spacing: 6
                                Item {
                                    Layout.fillWidth: true; height: 38
                                    RowLayout {
                                        anchors.fill: parent; spacing: 8
                                        Text { text: win.backend.wifiSignalIcon(modelData.signal); color: modelData.active ? Theme.accent : Theme.text; font.family: Theme.fontMono; font.pixelSize: 16 }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 1
                                            Text { text: modelData.ssid; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: modelData.active ? Font.DemiBold : Font.Medium; elide: Text.ElideRight; Layout.fillWidth: true }
                                            Text { text: modelData.active ? "Connected" : (modelData.saved ? "Saved" : (modelData.secured ? "Secured" : "Open")); color: modelData.active ? Theme.accent : Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10 }
                                        }
                                        Text { visible: modelData.secured && !modelData.active; text: "󰌾"; color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 12 }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (expanded) win.wifiSelectedSsid = "";
                                            else if (!modelData.active && (modelData.saved || !modelData.secured)) win.backend.connectWifi(modelData.ssid, "", false);
                                            else win.wifiSelectedSsid = modelData.ssid;
                                        }
                                    }
                                }
                                RowLayout {
                                    visible: expanded && !modelData.active && !modelData.saved && modelData.secured
                                    Layout.fillWidth: true; spacing: 6
                                    Rectangle {
                                        Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 8; color: Theme.voidBg; border.width: 1; border.color: wpIn.activeFocus ? Theme.accent : Theme.rim
                                        TextInput {
                                            id: wpIn
                                            anchors { fill: parent; leftMargin: 8; rightMargin: 24 }
                                            verticalAlignment: TextInput.AlignVCenter
                                            echoMode: win.wifiShowPass ? TextInput.Normal : TextInput.Password
                                            color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; clip: true
                                            Keys.onReturnPressed: { if (text.length > 0) { const p = text; text = ""; win.backend.connectWifi(modelData.ssid, p, false); win.wifiSelectedSsid = ""; } }
                                        }
                                        Text {
                                            anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                                            text: win.wifiShowPass ? "󰈈" : "󰈉"; color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 13
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.wifiShowPass = !win.wifiShowPass }
                                        }
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: 64; Layout.preferredHeight: 32; radius: 8; color: Theme.accent
                                        Text { anchors.centerIn: parent; text: "Join"; color: Theme.accentFg; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (wpIn.text.length > 0) { const p = wpIn.text; wpIn.text = ""; win.backend.connectWifi(modelData.ssid, p, false); win.wifiSelectedSsid = ""; } } }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            DeepLinkFooter {
                label: "More Wi-Fi, IPv4, DNS & VPN settings"
                onTriggered: win.shell.openSettingsTab("network", "")
            }
        }

        // SUB-PAGE 2: BLUETOOTH
        ColumnLayout {
            visible: win.page === "bluetooth"
            anchors { fill: parent; margins: 16 }
            spacing: 10

            SubHeader {
                title: "Bluetooth"
                actionIcon: win.backend.btOn ? "󰑓" : ""
                actionActive: win.backend.btAdapter ? win.backend.btAdapter.discovering : false
                pillText: win.backend.btOn ? "On" : "Off"
                pillActive: win.backend.btOn
                onBackClicked: win.openPage("main")
                onActionClicked: { if (win.backend.btAdapter) win.backend.btAdapter.discovering = !win.backend.btAdapter.discovering; }
                onPillClicked: { if (win.backend.btAdapter) win.backend.btAdapter.enabled = !win.backend.btAdapter.enabled; }
            }

            // Compact Unnamed BLE filter pill
            RowLayout {
                visible: win.backend.btOn
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: win.backend.btDevicesList().length + " device" + (win.backend.btDevicesList().length === 1 ? "" : "s")
                    color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10
                    Layout.fillWidth: true
                }
                Rectangle {
                    radius: Math.max(6, Theme.radius - 4)
                    color: win.backend.btShowUnnamed ? Theme.accentSoft : Theme.surfaceSoft
                    border.width: 1; border.color: win.backend.btShowUnnamed ? Theme.accent : Theme.rim
                    implicitWidth: bleLbl.implicitWidth + 16; implicitHeight: 22
                    Text {
                        id: bleLbl
                        anchors.centerIn: parent
                        text: "Unnamed BLE (" + win.backend.btHiddenCount() + ")"
                        color: win.backend.btShowUnnamed ? Theme.accent : Theme.muted
                        font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: win.backend.btShowUnnamed = !win.backend.btShowUnnamed
                    }
                }
            }

            Flickable {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; contentWidth: width; contentHeight: btCol.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: btCol
                    width: parent.width; spacing: 6
                    Repeater {
                        model: win.backend.btOn ? win.backend.btDevicesList() : []
                        Rectangle {
                            required property var modelData
                            readonly property string cleanName: win.backend.btCleanName(modelData)
                            readonly property string typeLbl: win.backend.btTypeLabel(modelData)
                            Layout.fillWidth: true; Layout.preferredHeight: 54; radius: 10
                            color: modelData.connected ? Theme.elevatedBg : Theme.glassBg
                            border.width: 1; border.color: modelData.connected ? Theme.accent : Theme.rim
                            RowLayout {
                                anchors { fill: parent; margins: 10 }
                                spacing: 8
                                Text { text: win.backend.btIconFor(modelData); color: modelData.connected ? Theme.accent : Theme.text; font.family: Theme.fontMono; font.pixelSize: 16 }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 1
                                    Text { text: cleanName || (modelData.address + " (Unnamed BLE)"); color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: modelData.connected ? Font.DemiBold : Font.Medium; elide: Text.ElideRight; Layout.fillWidth: true }
                                    Text {
                                        text: typeLbl + " · " + (modelData.pairing ? "Pairing..." : (modelData.connected ? (modelData.batteryAvailable ? "Connected · " + Math.round(modelData.battery * 100) + "%" : "Connected") : (modelData.paired ? "Paired" : "Available")))
                                        color: modelData.connected ? Theme.accent : Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10
                                        elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                }
                                Rectangle {
                                    Layout.preferredWidth: 74; Layout.preferredHeight: 28; radius: 7
                                    color: modelData.connected ? Theme.surfaceSoft : Theme.accent
                                    border.width: 1; border.color: modelData.connected ? Theme.rim : Theme.accent
                                    Text { anchors.centerIn: parent; text: modelData.connected ? "Disconnect" : (modelData.paired ? "Connect" : "Pair"); color: modelData.connected ? Theme.text : Theme.accentFg; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (modelData.connected) modelData.disconnect();
                                            else if (modelData.paired) modelData.connect();
                                            else { modelData.trusted = true; modelData.pair(); }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            DeepLinkFooter {
                label: "More Bluetooth & device settings"
                onTriggered: win.shell.openSettingsTab("devices", "")
            }
        }

        // SUB-PAGE 3: AUDIO OUTPUT + INLINE VOLUME MIXER
        ColumnLayout {
            visible: win.page === "audio"
            anchors { fill: parent; margins: 16 }
            spacing: 10

            SubHeader {
                title: "Sound Output & Volume Mixer"
                onBackClicked: win.openPage("main")
            }

            Flickable {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; contentWidth: width; contentHeight: audCol.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: audCol
                    width: parent.width; spacing: 8

                    Text { text: "Output Devices"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold }
                    Repeater {
                        model: win.backend.outputDevices()
                        Rectangle {
                            required property var modelData
                            readonly property bool active: win.backend.sink && win.backend.sink.id === modelData.id
                            Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 9
                            color: active ? Theme.elevatedBg : Theme.glassBg
                            border.width: 1; border.color: active ? Theme.accent : Theme.rim
                            RowLayout {
                                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                spacing: 8
                                Text { text: win.backend.sinkIconFor(modelData); color: active ? Theme.accent : Theme.text; font.family: Theme.fontMono; font.pixelSize: 15 }
                                Text { text: modelData.description || modelData.nickname || modelData.name; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                                Text { visible: active; text: "󰄬"; color: Theme.accent; font.family: Theme.fontMono; font.pixelSize: 14 }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.backend.setDefaultNode(modelData.id) }
                        }
                    }

                    Text { text: "Volume Mixer"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold; Layout.topMargin: 4 }
                    Text { visible: win.backend.appStreams().length === 0; text: "No apps currently playing audio"; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11 }
                    Repeater {
                        model: win.backend.appStreams()
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; Layout.preferredHeight: 50; radius: 9
                            color: Theme.glassBg; border.width: 1; border.color: Theme.rim
                            ColumnLayout {
                                anchors { fill: parent; margins: 8 }
                                spacing: 2
                                Text {
                                    text: (modelData.properties && (modelData.properties["application.name"] || modelData.properties["node.name"])) || modelData.nickname || modelData.name || "App"
                                    color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true
                                }
                                InlineSlider {
                                    icon: (modelData.audio && modelData.audio.muted) ? "󰖁" : "󰝚"
                                    minVal: 0; maxVal: 100
                                    value: modelData.audio ? Math.round(modelData.audio.volume * 100) : 100
                                    valueText: (modelData.audio && modelData.audio.muted) ? "Mute" : ((modelData.audio ? Math.round(modelData.audio.volume * 100) : 100) + "%")
                                    onIconClicked: win.backend.toggleNodeMute(modelData.id)
                                    onMoved: function(v) { win.backend.setNodeVolume(modelData.id, v); }
                                }
                            }
                        }
                    }
                }
            }

            DeepLinkFooter {
                label: "More sound, mic & Bluetooth profiles"
                onTriggered: win.shell.openSettingsTab("system", "sound")
            }
        }

        // SUB-PAGE 4: NIGHT LIGHT STRENGTH
        ColumnLayout {
            visible: win.page === "nightlight"
            anchors { fill: parent; margins: 16 }
            spacing: 14

            SubHeader {
                title: "Night Light"
                pillText: win.shell.nightLightOn ? "On" : "Off"
                pillActive: win.shell.nightLightOn
                onBackClicked: win.openPage("main")
                onPillClicked: win.backend.toggleNightLight()
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 96; radius: 10
                color: Theme.glassBg; border.width: 1; border.color: Theme.rim
                ColumnLayout {
                    anchors { fill: parent; margins: 14 }
                    spacing: 10
                    Text { text: "Color Temperature (" + win.shell.nightLightTemp + "K)"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
                    InlineSlider {
                        icon: "󰖔"
                        minVal: 2500; maxVal: 6000
                        value: win.shell.nightLightTemp
                        valueText: win.shell.nightLightTemp + "K"
                        onMoved: function(v) { win.backend.setNightLightTemp(v); }
                    }
                }
            }
            Item { Layout.fillHeight: true }
            DeepLinkFooter {
                label: "Display settings"
                onTriggered: win.shell.openSettingsTab("system", "display")
            }
        }

        // SUB-PAGE 5: DISPLAY MODE (Project / Multi-Monitor)
        ColumnLayout {
            visible: win.page === "display"
            anchors { fill: parent; margins: 16 }
            spacing: 10

            SubHeader {
                title: "Display Mode"
                onBackClicked: win.openPage("main")
            }

            Repeater {
                model: [
                    { id: "extend",   icon: "󰍺", label: "Extend Displays",    desc: "Use all monitors side by side" },
                    { id: "mirror",   icon: "󰍹", label: "Duplicate / Mirror", desc: "Mirror primary screen to external monitor" },
                    { id: "primary",  icon: "󰌢", label: "Primary Screen Only",desc: "Show desktop on laptop/main display only" },
                    { id: "external", icon: "󰡁", label: "Second Screen Only", desc: "Show desktop on external display only" }
                ]
                Rectangle {
                    required property var modelData
                    readonly property bool active: win.backend.displayMode === modelData.id
                    Layout.fillWidth: true; Layout.preferredHeight: 54; radius: 10
                    color: active ? Theme.elevatedBg : (dmHov.hovered ? Theme.elevatedBg : Theme.glassBg)
                    border.width: 1; border.color: active ? Theme.accent : Theme.rim
                    RowLayout {
                        anchors { fill: parent; margins: 12 }
                        spacing: 10
                        Text { text: modelData.icon; color: active ? Theme.accent : Theme.text; font.family: Theme.fontMono; font.pixelSize: 18 }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { text: modelData.label; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
                            Text { text: modelData.desc; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10 }
                        }
                    }
                    HoverHandler { id: dmHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.backend.applyDisplayMode(modelData.id) }
                }
            }
            Item { Layout.fillHeight: true }
            DeepLinkFooter {
                label: "Resolution, Hz, Scale & Orientation"
                onTriggered: win.shell.openSettingsTab("system", "display")
            }
        }
    }
}
