import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

ColumnLayout {
    id: page
    required property var backend

    property string newPrinterName: ""
    property string newPrinterUri: ""

    Layout.fillWidth: true
    spacing: 12

    // ── BLUETOOTH HERO CARD ───────────────────────────────────────────────
    SectionCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                width: 40; height: 40; radius: Math.max(8, Theme.radius - 2)
                color: page.backend.btOn ? Theme.accentSoft : Theme.subtleBg
                border.width: 1
                border.color: page.backend.btOn ? Theme.accent : Theme.rim

                Text {
                    anchors.centerIn: parent
                    text: page.backend.btOn ? "󰂯" : "󰂲"
                    color: page.backend.btOn ? Theme.accent : Theme.muted
                    font.family: Theme.fontMono
                    font.pixelSize: 19
                }

                Rectangle {
                    visible: !!(page.backend.btOn && page.backend.btAdapter && page.backend.btAdapter.discovering)
                    width: 9; height: 9; radius: 5
                    color: Theme.ok
                    anchors { top: parent.top; right: parent.right; topMargin: 3; rightMargin: 3 }
                    SequentialAnimation on opacity {
                        running: !!(page.backend.btOn && page.backend.btAdapter && page.backend.btAdapter.discovering)
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.25; duration: 550; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0; duration: 550; easing.type: Easing.InOutSine }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: page.backend.btAdapter ? (page.backend.btOn ? ("Bluetooth On · " + page.backend.btSubtitle) : "Bluetooth Off") : "No Bluetooth Adapter"
                    color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 13; font.weight: Font.DemiBold
                    elide: Text.ElideRight; Layout.fillWidth: true
                }
                Text {
                    text: {
                        if (!page.backend.btAdapter) return "No Bluetooth controller detected";
                        if (!page.backend.btOn) return "Turn on Bluetooth to connect mice, keyboards & headsets";
                        const shown = page.backend.btDevicesList().length;
                        const hidden = page.backend.btHiddenCount();
                        return (page.backend.btAdapter.discovering ? "Scanning nearby · " : "") + shown + " device" + (shown === 1 ? "" : "s") + " shown" + (hidden > 0 && !page.backend.btShowUnnamed ? (" · " + hidden + " unnamed BLE hidden") : "");
                    }
                    color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10
                    elide: Text.ElideRight; Layout.fillWidth: true
                }
            }

            ActionButton {
                visible: page.backend.btOn && !!page.backend.btAdapter
                icon: "󰑓"
                text: (page.backend.btAdapter && page.backend.btAdapter.discovering) ? "Stop Scan" : "Scan"
                active: page.backend.btAdapter ? page.backend.btAdapter.discovering : false
                onClicked: { if (page.backend.btAdapter) page.backend.btAdapter.discovering = !page.backend.btAdapter.discovering; }
            }
        }

        ToggleRow {
            title: "Bluetooth Radio"
            subtitle: page.backend.btOn ? "Wireless peripheral & audio radio enabled" : "Power on adapter to pair or reconnect devices"
            checked: page.backend.btOn
            onToggled: function(v) { if (page.backend.btAdapter) page.backend.btAdapter.enabled = v; }
        }
        ToggleRow {
            visible: page.backend.btOn && !!page.backend.btAdapter
            title: "Show unnamed BLE (" + page.backend.btHiddenCount() + ")"
            subtitle: "Include raw Bluetooth Low Energy MAC beacons without advertised names"
            checked: page.backend.btShowUnnamed
            onToggled: function(v) { page.backend.btShowUnnamed = v; }
        }
        ToggleRow {
            visible: page.backend.btOn && !!page.backend.btAdapter
            title: "Discoverable to Nearby Devices"
            subtitle: "Allow phones and laptops to find this PC/laptop"
            checked: page.backend.btAdapter ? page.backend.btAdapter.discoverable : false
            onToggled: function(v) { if (page.backend.btAdapter) page.backend.btAdapter.discoverable = v; }
        }
        ToggleRow {
            visible: page.backend.btOn && !!page.backend.btAdapter
            title: "Pairable Mode"
            subtitle: "Accept pairing requests from new devices"
            checked: page.backend.btAdapter ? page.backend.btAdapter.pairable : false
            onToggled: function(v) { if (page.backend.btAdapter) page.backend.btAdapter.pairable = v; }
        }

        StatusBanner {
            visible: !!(page.backend.btOn && page.backend.btAdapter && page.backend.btAdapter.discovering)
            text: "Bluetooth mouse not showing? Hold its Pair button so it broadcasts a device name instead of a beacon MAC."
            error: false
        }
    }

    Repeater {
        model: page.backend.btOn ? page.backend.btDevicesList() : []
        SettingExpander {
            required property var modelData
            readonly property string cleanTitle: page.backend.btCleanName(modelData)
            readonly property string kindLabel: page.backend.btTypeLabel(modelData)
            icon: page.backend.btIconFor(modelData)
            title: cleanTitle || (modelData.address + " (Unnamed BLE)")
            subtitle: kindLabel + " · " + modelData.address + (modelData.batteryAvailable ? (" · Battery " + Math.round(modelData.battery * 100) + "%") : "")
            badge: modelData.pairing ? "Pairing..." : (modelData.connected ? (kindLabel + " · Connected") : (modelData.paired ? (kindLabel + " · Paired") : kindLabel))
            badgeActive: modelData.connected

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ActionButton {
                    text: modelData.connected ? "Disconnect" : (modelData.paired ? "Connect" : "Pair")
                    primary: !modelData.connected
                    onClicked: {
                        if (modelData.connected) modelData.disconnect();
                        else if (modelData.paired) modelData.connect();
                        else { modelData.trusted = true; modelData.pair(); }
                    }
                }
                ActionButton {
                    visible: modelData.pairing
                    text: "Cancel Pair"
                    onClicked: modelData.cancelPair()
                }
                Item { Layout.fillWidth: true }
                ActionButton {
                    visible: modelData.paired
                    text: "Remove"
                    icon: "󰆴"
                    danger: true
                    onClicked: modelData.forget()
                }
            }
            ToggleRow {
                title: "Trusted Device"
                subtitle: "Allow automatic reconnection without confirmation"
                checked: modelData.trusted
                onToggled: function(v) { modelData.trusted = v; }
            }
            ToggleRow {
                title: "Block Device"
                subtitle: "Reject incoming connections from this MAC address"
                checked: modelData.blocked
                onToggled: function(v) { modelData.blocked = v; }
            }
        }
    }

    // ── PRINTERS & SCANNERS (CUPS) ────────────────────────────────────────
    Text { text: "Printers & Scanners (CUPS)"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

    StatusBanner {
        text: page.backend.printerStatusMsg
        error: false
    }

    SectionCard {
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Configured Printers"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold; Layout.fillWidth: true }
            ActionButton {
                icon: "󰑓"
                text: page.backend.printerScanning ? "Scanning..." : "Discover Printers"
                active: page.backend.printerScanning
                onClicked: page.backend.discoverPrinters()
            }
        }
        Text {
            visible: page.backend.printersList.length === 0
            text: "No printers added yet. Click Discover Printers or add an IPP URL below."
            color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true
        }
        Repeater {
            model: page.backend.printersList
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 8
                Text { text: "󰐪"; color: modelData.isDefault ? Theme.accent : Theme.muted; font.family: Theme.fontMono; font.pixelSize: 15 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: modelData.name + (modelData.isDefault ? "  (Default)" : ""); color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
                    Text { text: modelData.state; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true }
                }
                ActionButton {
                    visible: !modelData.isDefault
                    text: "Set Default"
                    onClicked: page.backend.setDefaultPrinter(modelData.name)
                }
                ActionButton {
                    text: "Clear Jobs"
                    onClicked: page.backend.cancelPrinterJobs(modelData.name)
                }
            }
        }
    }

    SettingExpander {
        icon: "󰐪"
        title: "Add Printer (IPP / Network / USB)"
        subtitle: "Add a driverless IPP Everywhere printer directly via CUPS"
        Repeater {
            model: page.backend.discoveredPrinters
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 8
                Text { text: modelData.proto + " · " + modelData.uri; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true }
                ActionButton {
                    text: "Use URI"
                    onClicked: {
                        page.newPrinterUri = modelData.uri;
                        if (page.newPrinterName.length === 0) page.newPrinterName = modelData.proto + "_Printer";
                    }
                }
            }
        }
        TextFieldRow {
            label: "Printer Name"
            placeholder: "Office_HP (no spaces)"
            text: page.newPrinterName
            onTextChanged: page.newPrinterName = text
        }
        TextFieldRow {
            label: "Device URI"
            placeholder: "ipp://192.168.1.50/ipp/print or usb://..."
            text: page.newPrinterUri
            onTextChanged: page.newPrinterUri = text
        }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            ActionButton {
                icon: "󰐕"
                text: "Add Printer (Admin)"
                primary: true
                onClicked: page.backend.addPrinter(page.newPrinterName, page.newPrinterUri)
            }
        }
    }

    // ── MOUSE, TOUCHPAD & KEYBOARD ────────────────────────────────────────
    Text { text: "Mouse, Touchpad & Keyboard"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

    SectionCard {
        ToggleRow {
            title: "Natural Scrolling"
            subtitle: "Scroll content cleanly like macOS trackpads"
            checked: page.backend.naturalScroll
            onToggled: function(v) {
                page.backend.naturalScroll = v;
                page.backend.hyprEval("hl.config({ input = { touchpad = { natural_scroll = " + v + " } } })");
                page.backend.saveUserPrefs();
            }
        }
        ToggleRow {
            title: "Tap to Click"
            subtitle: "Single-finger touchpad tap acts as left click"
            checked: page.backend.tapToClick
            onToggled: function(v) {
                page.backend.tapToClick = v;
                page.backend.hyprEval("hl.config({ input = { touchpad = { tap_to_click = " + v + " } } })");
                page.backend.saveUserPrefs();
            }
        }
        ToggleRow {
            title: "Focus Follows Mouse"
            subtitle: "Moving cursor over a window makes it active"
            checked: page.backend.followMouse
            onToggled: function(v) {
                page.backend.followMouse = v;
                page.backend.hyprEval("hl.config({ input = { follow_mouse = " + (v ? 1 : 2) + " } })");
                page.backend.saveUserPrefs();
            }
        }
        SliderRow {
            label: "Pointer Speed"
            minVal: -0.8; maxVal: 0.8; value: page.backend.pointerSens
            valueText: page.backend.pointerSens.toFixed(2)
            onMoved: function(v) {
                page.backend.pointerSens = Math.round(v * 20) / 20;
                page.backend.hyprEval("hl.config({ input = { sensitivity = " + page.backend.pointerSens.toFixed(2) + " } })");
                page.backend.saveUserPrefs();
            }
        }
        SliderRow {
            label: "Key Repeat Rate"
            minVal: 15; maxVal: 60; value: page.backend.kbRepeatRate
            valueText: page.backend.kbRepeatRate + "/s"
            onMoved: function(v) {
                const r = Math.round(v);
                page.backend.setKbConfig(page.backend.kbLayout, r, page.backend.kbRepeatDelay);
            }
        }
        SliderRow {
            label: "Key Repeat Delay"
            minVal: 200; maxVal: 800; value: page.backend.kbRepeatDelay
            valueText: page.backend.kbRepeatDelay + "ms"
            onMoved: function(v) {
                const d = Math.round(v / 50) * 50;
                page.backend.setKbConfig(page.backend.kbLayout, page.backend.kbRepeatRate, d);
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text { text: "View all Hyprland shortcuts & gestures (Cmd+/)"; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
            ActionButton { text: "Open Guide"; icon: "󰌌"; onClicked: page.backend.shell.openOnly("guide") }
        }
    }
}
