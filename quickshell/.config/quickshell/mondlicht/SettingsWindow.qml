import QtQuick
import QtQuick.Layouts
import Quickshell
import "settings" as Pages

FloatingWindow {
    id: win
    required property var shell
    required property var backend

    title: "Mondlicht Settings"
    implicitWidth: 980
    implicitHeight: 660
    minimumSize: Qt.size(820, 540)
    color: "transparent"
    visible: true

    onClosed: win.shell.settingsOpen = false

    readonly property var tabs: [
        { id: "system",          icon: "󰍹", label: "System",              sub: "Display, Sound, Power, Storage" },
        { id: "devices",         icon: "󰂯", label: "Bluetooth & Devices", sub: "Bluetooth, Printers, Input" },
        { id: "network",         icon: "󰖩", label: "Network & Internet",  sub: "Wi-Fi, IPv4, DNS, VPN, Hotspot" },
        { id: "personalization", icon: "󰏘", label: "Personalization",     sub: "Theme Studio, Glass, Dock, Desktop" },
        { id: "apps",            icon: "󰀻", label: "Apps & Startup",      sub: "Default Apps, Services" },
        { id: "time",            icon: "󰥔", label: "Time & Language",     sub: "Clock, Timezone, Keyboard" },
        { id: "privacy",         icon: "󰒃", label: "Privacy & Security",  sub: "Firewall, Lock, Credentials" }
    ]

    readonly property var searchIndex: [
        { title: "Display Resolution, Hz & Scale", kw: "display monitor resolution hz refresh scale rotation vrr multi", tab: "system", sec: "display" },
        { title: "Brightness & Night Light", kw: "brightness backlight night light blue filter color temperature", tab: "system", sec: "display" },
        { title: "Sound Output, Input & Volume Mixer", kw: "sound audio volume speaker mic microphone mixer per-app pipewire", tab: "system", sec: "sound" },
        { title: "Bluetooth Audio Codec (A2DP / HFP)", kw: "a2dp hfp headset codec audio profile card bluetooth", tab: "system", sec: "sound" },
        { title: "Power Profile, Battery & Idle Timeouts", kw: "power battery saver balanced performance hypridle sleep lock suspend", tab: "system", sec: "power" },
        { title: "Storage Disks, Thumbnails & Trash", kw: "storage disk space clean thumbnails trash cache", tab: "system", sec: "storage" },
        { title: "About PC, Mondlicht Pulse & Capture", kw: "about specs hostname kernel cpu gpu ram memory uptime mondlicht pulse capture screenshot record", tab: "system", sec: "about" },
        { title: "Bluetooth Devices, Pairing & BLE Filter", kw: "bluetooth pair connect discoverable trust block battery unnamed ble mac", tab: "devices", sec: "" },
        { title: "Printers & CUPS (Add / Default / Jobs)", kw: "printer print cups ipp usb default cancel", tab: "devices", sec: "" },
        { title: "Mouse, Touchpad & Key Repeat", kw: "mouse touchpad natural scroll tap click pointer sensitivity repeat", tab: "devices", sec: "" },
        { title: "Wi-Fi Scan, Connect & Hidden Network", kw: "wifi wireless ssid connect hidden password network", tab: "network", sec: "" },
        { title: "Static IPv4, Gateway & DNS (1.1.1.1 / 8.8.8.8)", kw: "dns ip ipv4 static dhcp gateway cloudflare google quad9 ethernet metered", tab: "network", sec: "" },
        { title: "VPN (WireGuard / OpenVPN) & Hotspot", kw: "vpn wireguard openvpn ovpn conf hotspot tether airplane mode", tab: "network", sec: "" },
        { title: "Obsidian Luna & Sun Gaze Theme Studio", kw: "obsidian luna sun gaze light dark theme mode studio mondlicht", tab: "personalization", sec: "" },
        { title: "Wallpaper, Matugen & Custom Accent Color", kw: "wallpaper matugen accent custom color hex palette", tab: "personalization", sec: "" },
        { title: "Glass Opacity, Corner Geometry & Orb Position", kw: "glass opacity transparency corner radius eclipse orb position left center right", tab: "personalization", sec: "" },
        { title: "Panel Auto-Hide & Edge Reveal", kw: "panel autohide auto-hide top left right dock edge reveal", tab: "personalization", sec: "" },
        { title: "Desktop Icons & Dock Pinned Apps", kw: "desktop icons size dock pinned apps pin unpin reorder", tab: "personalization", sec: "" },
        { title: "Compositor Blur, Shadows, Rounding & Gaps", kw: "blur shadow glow animations rounding gaps hyprland", tab: "personalization", sec: "" },
        { title: "Default Apps & Startup Services", kw: "default browser file manager pdf xdg-mime startup systemd service", tab: "apps", sec: "" },
        { title: "Time, NTP Sync, Timezone & Keyboard Layout", kw: "time clock ntp timezone region language locale keyboard layout", tab: "time", sec: "" },
        { title: "UFW Firewall, Screen Lock & KWallet", kw: "firewall ufw security privacy lock hyprlock polkit kwallet", tab: "privacy", sec: "" }
    ]

    property string searchQuery: ""
    property int searchSelectedIdx: 0

    readonly property var searchResults: {
        const q = win.searchQuery.trim().toLowerCase();
        if (!q) return [];
        return win.searchIndex.filter(it => (it.title + " " + it.kw).toLowerCase().indexOf(q) !== -1);
    }

    onSearchQueryChanged: win.searchSelectedIdx = 0

    function currentTabMeta() {
        for (let i = 0; i < tabs.length; i++) {
            if (tabs[i].id === win.shell.settingsTab) return tabs[i];
        }
        return tabs[0];
    }

    function pageUrlFor(t) {
        if (t === "devices")         return Qt.resolvedUrl("settings/PageDevices.qml");
        if (t === "network")         return Qt.resolvedUrl("settings/PageNetwork.qml");
        if (t === "personalization") return Qt.resolvedUrl("settings/PagePersonalization.qml");
        if (t === "apps")            return Qt.resolvedUrl("settings/PageApps.qml");
        if (t === "time")            return Qt.resolvedUrl("settings/PageTimeLang.qml");
        if (t === "privacy")         return Qt.resolvedUrl("settings/PagePrivacy.qml");
        return Qt.resolvedUrl("settings/PageSystem.qml");
    }

    function loadActivePage() {
        if (!win.backend) return;
        pageLoader.setSource(win.pageUrlFor(win.shell.settingsTab), { backend: win.backend });
        pageFlick.contentY = 0;
        pageTransAnim.restart();
    }

    function openPage(tabId, sectionId) {
        win.shell.settingsTab = tabId;
        win.shell.settingsSection = sectionId || "";
        win.searchQuery = "";
        win.loadActivePage();
        win.backend.refreshAll();
        if (tabId === "apps" || tabId === "time" || tabId === "privacy") {
            win.backend.refreshExtendedTabs();
        }
    }

    function activateSelectedSearch() {
        const res = win.searchResults;
        if (res.length === 0) return;
        const idx = Math.max(0, Math.min(res.length - 1, win.searchSelectedIdx));
        win.openPage(res[idx].tab, res[idx].sec);
    }

    Connections {
        target: win.shell
        function onSettingsTabChanged() {
            win.loadActivePage();
        }
    }

    Component.onCompleted: {
        win.backend.activePoll = true;
        win.loadActivePage();
        win.backend.refreshAll();
        win.backend.refreshExtendedTabs();
    }

    Component.onDestruction: {
        win.backend.activePoll = win.shell.quickSettingsOpen;
    }

    Rectangle {
        id: rootFrame
        anchors.fill: parent
        radius: Math.min(18, Theme.radius + 3)
        color: Theme.voidBg
        border.width: 1
        border.color: Theme.rim
        focus: true
        clip: true

        Keys.onPressed: function(ev) {
            if ((ev.modifiers & Qt.ControlModifier) && (ev.key === Qt.Key_K || ev.key === Qt.Key_F)) {
                searchBox.forceActiveFocus();
                ev.accepted = true;
            } else if (ev.key === Qt.Key_Slash && !searchBox.activeFocus) {
                searchBox.forceActiveFocus();
                ev.accepted = true;
            } else if (ev.key === Qt.Key_Escape) {
                if (win.searchQuery.length > 0) win.searchQuery = "";
                else win.shell.settingsOpen = false;
                ev.accepted = true;
            } else if (win.searchResults.length > 0) {
                if (ev.key === Qt.Key_Down) {
                    win.searchSelectedIdx = (win.searchSelectedIdx + 1) % win.searchResults.length;
                    ev.accepted = true;
                } else if (ev.key === Qt.Key_Up) {
                    win.searchSelectedIdx = (win.searchSelectedIdx - 1 + win.searchResults.length) % win.searchResults.length;
                    ev.accepted = true;
                } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                    win.activateSelectedSearch();
                    ev.accepted = true;
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Left WinUI3 / Raycast Hybrid Navigation Rail
            Rectangle {
                Layout.preferredWidth: 244
                Layout.fillHeight: true
                color: Theme.backdropBg

                Rectangle {
                    anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                    width: 1; color: Theme.rim
                }

                ColumnLayout {
                    anchors { fill: parent; margins: 14 }
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Image {
                            Layout.preferredWidth: 30; Layout.preferredHeight: 30
                            sourceSize: Qt.size(60, 60)
                            smooth: true
                            source: "file://" + Quickshell.env("HOME") + "/.local/share/icons/hicolor/scalable/apps/mondlicht-settings.svg"
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text { text: "Mondlicht"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 14; font.weight: Font.Bold }
                            Text { text: Theme.themeName + " · Settings"; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10 }
                        }
                    }

                    // Live Search Bar (Ctrl+K or /)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        radius: Math.max(6, Theme.radius - 3)
                        color: searchBox.activeFocus ? Theme.voidBg : Theme.surfaceSoft
                        border.width: 1
                        border.color: searchBox.activeFocus ? Theme.accent : Theme.rim
                        Behavior on border.color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
                            spacing: 6
                            Text { text: "󰍉"; color: searchBox.activeFocus ? Theme.accent : Theme.muted; font.family: Theme.fontMono; font.pixelSize: 14 }
                            TextInput {
                                id: searchBox
                                Layout.fillWidth: true
                                color: Theme.text
                                selectionColor: Theme.accent
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                clip: true
                                text: win.searchQuery
                                onTextChanged: win.searchQuery = text
                                Keys.onDownPressed: {
                                    if (win.searchResults.length > 0) win.searchSelectedIdx = (win.searchSelectedIdx + 1) % win.searchResults.length;
                                }
                                Keys.onUpPressed: {
                                    if (win.searchResults.length > 0) win.searchSelectedIdx = (win.searchSelectedIdx - 1 + win.searchResults.length) % win.searchResults.length;
                                }
                                Keys.onReturnPressed: win.activateSelectedSearch()
                                Keys.onEnterPressed: win.activateSelectedSearch()
                                Keys.onEscapePressed: {
                                    if (win.searchQuery.length > 0) win.searchQuery = "";
                                    else win.shell.settingsOpen = false;
                                }
                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    visible: searchBox.text.length === 0
                                    text: "Find setting (Ctrl+K)..."
                                    color: Theme.muted
                                    font.family: Theme.fontSans
                                    font.pixelSize: 11
                                }
                            }
                            Text {
                                visible: win.searchQuery.length > 0
                                text: "✕"
                                color: Theme.muted
                                font.pixelSize: 11
                                MouseArea {
                                    anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                    onClicked: win.searchQuery = ""
                                }
                            }
                        }
                    }

                    // Search Results List
                    Flickable {
                        visible: win.searchQuery.trim().length > 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: srCol.implicitHeight
                        clip: true

                        ColumnLayout {
                            id: srCol
                            width: parent.width
                            spacing: 4
                            Text {
                                visible: win.searchResults.length === 0
                                text: "No matching settings"
                                color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11
                                Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 16
                            }
                            Repeater {
                                model: win.searchResults
                                Rectangle {
                                    required property var modelData
                                    required property int index
                                    readonly property bool isSel: index === win.searchSelectedIdx
                                    Layout.fillWidth: true
                                    implicitHeight: 40
                                    radius: Math.max(6, Theme.radius - 3)
                                    color: (isSel || srHov.hovered) ? Theme.elevatedBg : Theme.glassBg
                                    border.width: 1; border.color: (isSel || srHov.hovered) ? Theme.accent : Theme.rim
                                    RowLayout {
                                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                        Text { text: modelData.title; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: isSel ? Font.DemiBold : Font.Normal; elide: Text.ElideRight; Layout.fillWidth: true }
                                        Text { text: "›"; color: Theme.accent; font.pixelSize: 14 }
                                    }
                                    HoverHandler { id: srHov; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: win.openPage(modelData.tab, modelData.sec)
                                    }
                                }
                            }
                        }
                    }

                    // 7 Category Tabs
                    ColumnLayout {
                        visible: win.searchQuery.trim().length === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 4

                        Repeater {
                            model: win.tabs
                            Rectangle {
                                required property var modelData
                                readonly property bool selected: win.shell.settingsTab === modelData.id
                                Layout.fillWidth: true
                                Layout.preferredHeight: 40
                                radius: Math.max(6, Theme.radius - 2)
                                color: selected ? Theme.elevatedBg : (tabHov.hovered ? Theme.subtleBg : "transparent")
                                border.width: selected ? 1 : 0
                                border.color: selected ? Theme.rim : "transparent"
                                Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }

                                // Luminous 3px active vertical pill
                                Rectangle {
                                    visible: selected
                                    width: 3; height: 20; radius: 2
                                    color: Theme.accent
                                    anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                                }

                                RowLayout {
                                    anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
                                    spacing: 10
                                    Text {
                                        text: modelData.icon
                                        color: selected ? Theme.accent : Theme.muted
                                        font.family: Theme.fontMono
                                        font.pixelSize: 15
                                        Layout.preferredWidth: 18
                                        horizontalAlignment: Text.AlignHCenter
                                    }
                                    Text {
                                        text: modelData.label
                                        color: Theme.text
                                        font.family: Theme.fontSans
                                        font.pixelSize: 12
                                        font.weight: selected ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                HoverHandler { id: tabHov; cursorShape: Qt.PointingHandCursor }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: win.openPage(modelData.id, "")
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    Pages.ActionButton {
                        Layout.fillWidth: true
                        icon: "󰑓"
                        text: "Refresh Status"
                        onClicked: {
                            win.backend.refreshAll();
                            win.backend.refreshExtendedTabs();
                        }
                    }
                }
            }

            // Right Content Area
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Clean Header Bar (title + subtitle + live theme pill + Saved badge + Close)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 68
                    color: "transparent"

                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 1; color: Theme.rim
                    }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 22; rightMargin: 22 }
                        spacing: 10

                        ColumnLayout {
                            spacing: 1
                            Text {
                                text: win.currentTabMeta().label
                                color: Theme.text
                                font.family: Theme.fontSans
                                font.pixelSize: 20
                                font.weight: Font.Bold
                            }
                            Text {
                                text: win.currentTabMeta().sub
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Live Theme Mode Pill
                        Rectangle {
                            radius: Math.max(6, Theme.radius - 3)
                            color: thmHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft
                            border.width: 1; border.color: thmHov.hovered ? Theme.accent : Theme.rim
                            implicitWidth: thmRow.implicitWidth + 16
                            implicitHeight: 28
                            RowLayout {
                                id: thmRow
                                anchors.centerIn: parent; spacing: 6
                                Text { text: Theme.isLight ? "󰖨" : "󰖔"; color: Theme.accent; font.family: Theme.fontMono; font.pixelSize: 13 }
                                Text { text: Theme.themeName; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium }
                            }
                            HoverHandler { id: thmHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: win.backend.switchTheme(Theme.isLight ? "dark" : "light")
                            }
                        }

                        // Saved Badge
                        Rectangle {
                            visible: !!(win.backend && win.backend.savedBadge)
                            radius: Math.max(6, Theme.radius - 3)
                            color: Theme.okSoft
                            border.width: 1; border.color: Theme.ok
                            implicitWidth: savedLbl.implicitWidth + 16
                            implicitHeight: 28
                            Text {
                                id: savedLbl
                                anchors.centerIn: parent
                                text: "✓ Saved"
                                color: Theme.ok
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }

                        // Close Button
                        Rectangle {
                            width: 28; height: 28
                            radius: Math.max(6, Theme.radius - 3)
                            color: clsHov.hovered ? Theme.dangerSoft : Theme.surfaceSoft
                            border.width: 1; border.color: clsHov.hovered ? Theme.crit : Theme.rim
                            Text { anchors.centerIn: parent; text: "✕"; color: clsHov.hovered ? Theme.crit : Theme.muted; font.pixelSize: 12; font.weight: Font.DemiBold }
                            HoverHandler { id: clsHov; cursorShape: Qt.PointingHandCursor }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: win.shell.settingsOpen = false
                            }
                        }
                    }
                }

                Flickable {
                    id: pageFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: pageFlick.width
                    contentHeight: pageLoader.height + 36
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Loader {
                        id: pageLoader
                        x: 22
                        y: 18
                        width: Math.max(200, pageFlick.width - 44)
                        opacity: 1.0

                        ParallelAnimation {
                            id: pageTransAnim
                            NumberAnimation { target: pageLoader; property: "opacity"; from: 0.35; to: 1.0; duration: 150; easing.type: Easing.OutCubic }
                            NumberAnimation { target: pageLoader; property: "y"; from: 26; to: 18; duration: 150; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }
}
