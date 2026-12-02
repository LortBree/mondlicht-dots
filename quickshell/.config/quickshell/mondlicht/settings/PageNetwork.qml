import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

ColumnLayout {
    id: page
    required property var backend

    property string selectedSsid: ""
    property string hiddenSsid: ""
    property string hiddenPass: ""
    property string vpnType: "wireguard"
    property string vpnPath: ""
    property string hsSsid: page.backend.hotspotSsid
    property string hsPass: "mondlicht123"

    Layout.fillWidth: true
    spacing: 12

    StatusBanner {
        text: page.backend.netStatusMsg
        error: page.backend.netStatusError
    }

    // Active Network Bento Hero
    SectionCard {
        readonly property var activeWifi: {
            const list = page.backend.wifiNetworks || [];
            for (let i = 0; i < list.length; i++) {
                if (list[i] && list[i].active) return list[i];
            }
            return null;
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                width: 44; height: 44; radius: Math.max(8, Theme.radius - 2)
                color: (page.backend.netIp !== "-" && !page.backend.airplaneOn) ? Theme.accentSoft : Theme.subtleBg
                border.width: 1
                border.color: (page.backend.netIp !== "-" && !page.backend.airplaneOn) ? Theme.accent : Theme.rim
                Text {
                    anchors.centerIn: parent
                    text: page.backend.airplaneOn ? "󰀝" : (parent.parent.parent.activeWifi ? page.backend.wifiSignalIcon(parent.parent.parent.activeWifi.signal) : (page.backend.wifiOn ? "󰖩" : "󰈀"))
                    color: (page.backend.netIp !== "-" && !page.backend.airplaneOn) ? Theme.accent : Theme.muted
                    font.family: Theme.fontMono; font.pixelSize: 20
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Text {
                        text: page.backend.netActiveSummary
                        color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 13; font.weight: Font.DemiBold
                        elide: Text.ElideRight; Layout.fillWidth: true
                    }
                    Rectangle {
                        visible: !!parent.parent.parent.parent.activeWifi
                        radius: Math.max(5, Theme.radius - 5)
                        color: Theme.okSoft; border.width: 1; border.color: Theme.ok
                        implicitWidth: sigLbl.implicitWidth + 12; implicitHeight: 20
                        Text {
                            id: sigLbl; anchors.centerIn: parent
                            text: parent.parent.parent.parent.parent.activeWifi ? (parent.parent.parent.parent.parent.activeWifi.signal + "% Signal") : ""
                            color: Theme.ok; font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.DemiBold
                        }
                    }
                }
                Text {
                    text: (page.backend.wifiDev ? (page.backend.wifiDev + " · ") : "") + "IPv4 " + page.backend.netIp + " · GW " + page.backend.netGateway + " · DNS " + page.backend.netDns
                    color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true
                }
            }

            ActionButton {
                icon: page.backend.wifiOn ? "󰖩" : "󰖪"
                text: page.backend.wifiOn ? "Wi-Fi On" : "Wi-Fi Off"
                active: page.backend.wifiOn
                onClicked: page.backend.setWifiEnabled(!page.backend.wifiOn)
            }
            ActionButton {
                icon: "󰀝"
                text: "Airplane"
                active: page.backend.airplaneOn
                onClicked: page.backend.setAirplaneMode(!page.backend.airplaneOn)
            }
            ActionButton {
                icon: "󰑓"
                text: page.backend.wifiScanning ? "Scanning..." : "Scan"
                active: page.backend.wifiScanning
                onClicked: page.backend.rescanWifi()
            }
        }
    }

    // Radios
    SectionCard {
        ToggleRow {
            title: "Wi-Fi Radio"
            subtitle: page.backend.wifiOn ? "Wireless networking enabled" : "Wireless adapter turned off"
            checked: page.backend.wifiOn
            onToggled: function(v) { page.backend.setWifiEnabled(v); }
        }
        ToggleRow {
            title: "Airplane Mode"
            subtitle: "Disable Wi-Fi, Bluetooth and cellular radios at once"
            checked: page.backend.airplaneOn
            onToggled: function(v) { page.backend.setAirplaneMode(v); }
        }
    }

    // Available Wi-Fi Networks
    Text {
        visible: page.backend.wifiOn
        text: "Available Wi-Fi Networks"
        color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold
    }

    Repeater {
        model: page.backend.wifiOn ? page.backend.wifiNetworks : []
        Rectangle {
            id: netCard
            required property var modelData
            readonly property bool expanded: page.selectedSsid === modelData.ssid
            readonly property bool busy: page.backend.wifiBusyTarget === modelData.ssid
            Layout.fillWidth: true
            implicitHeight: netCol.implicitHeight + 18
            radius: Theme.radius
            color: (modelData.active || expanded) ? Theme.elevatedBg : Theme.glassBg
            border.width: 1
            border.color: (modelData.active || expanded) ? Theme.accent : Theme.rim

            ColumnLayout {
                id: netCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text { text: page.backend.wifiSignalIcon(modelData.signal); color: modelData.active ? Theme.accent : Theme.text; font.family: Theme.fontMono; font.pixelSize: 16 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text { text: modelData.ssid; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: modelData.active ? Font.DemiBold : Font.Medium; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text {
                            text: busy ? "Working..." : ((modelData.active ? "Connected" : (modelData.saved ? "Saved" : "Available")) + " · " + modelData.signal + "%" + (modelData.secured ? (" · " + modelData.security) : " · Open"))
                            color: modelData.active ? Theme.accent : Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10
                        }
                    }
                    ActionButton {
                        visible: modelData.active || modelData.saved || !modelData.secured
                        text: modelData.active ? "Options" : "Connect"
                        primary: !modelData.active
                        onClicked: {
                            if (modelData.active) {
                                page.selectedSsid = expanded ? "" : modelData.ssid;
                            } else {
                                page.backend.connectWifi(modelData.ssid, "", false);
                            }
                        }
                    }
                    ActionButton {
                        visible: !modelData.active && !modelData.saved && modelData.secured
                        text: expanded ? "Cancel" : "Connect"
                        primary: !expanded
                        onClicked: page.selectedSsid = expanded ? "" : modelData.ssid
                    }
                }

                // Inline Password prompt for new secured network
                RowLayout {
                    visible: expanded && !modelData.active && !modelData.saved && modelData.secured
                    Layout.fillWidth: true
                    spacing: 8
                    TextFieldRow {
                        id: pwRow
                        placeholder: "Enter Wi-Fi password..."
                        password: true
                        showEye: true
                        onAccepted: {
                            if (text.length > 0) {
                                const p = text; text = "";
                                page.backend.connectWifi(modelData.ssid, p, false);
                                page.selectedSsid = "";
                            }
                        }
                    }
                    ActionButton {
                        text: "Join"
                        primary: true
                        onClicked: {
                            if (pwRow.text.length > 0) {
                                const p = pwRow.text; pwRow.text = "";
                                page.backend.connectWifi(modelData.ssid, p, false);
                                page.selectedSsid = "";
                            }
                        }
                    }
                }
            }
        }
    }

    // Hidden Wi-Fi
    SettingExpander {
        visible: page.backend.wifiOn
        icon: "󰖩"
        title: "Connect to a Hidden Network"
        subtitle: "Manually enter SSID and password for networks that do not broadcast"
        TextFieldRow { label: "Network Name"; placeholder: "Exact SSID"; text: page.hiddenSsid; onTextChanged: page.hiddenSsid = text }
        TextFieldRow { label: "Password"; placeholder: "Leave empty if open"; password: true; showEye: true; text: page.hiddenPass; onTextChanged: page.hiddenPass = text }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            ActionButton {
                text: "Connect Hidden Wi-Fi"
                primary: true
                onClicked: {
                    if (page.hiddenSsid.length > 0) {
                        page.backend.connectWifi(page.hiddenSsid, page.hiddenPass, true);
                        page.hiddenPass = "";
                    }
                }
            }
        }
    }

    // Saved Wi-Fi & Ethernet + Advanced IPv4 / DNS
    Text { text: "Saved Networks & Ethernet (IPv4 / DNS)"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

    Repeater {
        model: page.backend.savedConnections
        SettingExpander {
            id: connExp
            required property var modelData
            property string editMethod: modelData.ipv4Method === "manual" ? "manual" : "auto"
            property string editIp: modelData.ipv4Addr || "192.168.1.50/24"
            property string editGw: modelData.ipv4Gw || "192.168.1.1"
            property string editDns: modelData.ipv4Dns || ""
            property string dnsPreset: {
                if (!editDns) return "auto";
                if (editDns.indexOf("1.1.1.1") === 0) return "1.1.1.1";
                if (editDns.indexOf("8.8.8.8") === 0) return "8.8.8.8";
                if (editDns.indexOf("9.9.9.9") === 0) return "9.9.9.9";
                return "custom";
            }

            icon: modelData.type === "802-3-ethernet" ? "󰈀" : "󰖩"
            title: modelData.name
            subtitle: (modelData.type === "802-3-ethernet" ? "Ethernet" : "Wi-Fi") + " · IPv4 " + (modelData.ipv4Method === "manual" ? ("Manual " + modelData.ipv4Addr) : "DHCP Auto") + (modelData.ipv4Dns ? (" · DNS " + modelData.ipv4Dns) : "")
            badge: modelData.active ? "Connected" : "Saved"
            badgeActive: modelData.active

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ActionButton {
                    text: modelData.active ? "Disconnect" : "Connect"
                    primary: !modelData.active
                    onClicked: modelData.active ? page.backend.disconnectConn(modelData.uuid, modelData.name) : page.backend.connectSaved(modelData.uuid, modelData.name)
                }
                ActionButton {
                    visible: modelData.type === "802-11-wireless"
                    icon: "󰈈"
                    text: page.backend.inspectedWifiUuid === modelData.uuid ? page.backend.inspectedWifiPass : "Show Password"
                    onClicked: page.backend.inspectWifiPassword(modelData.uuid)
                }
                Item { Layout.fillWidth: true }
                ActionButton {
                    icon: "󰆴"
                    text: "Forget"
                    danger: true
                    onClicked: page.backend.forgetConn(modelData.uuid, modelData.name)
                }
            }

            ToggleRow {
                title: "Connect Automatically"
                subtitle: "Reconnect automatically when in range or plugged in"
                checked: modelData.autoconnect
                onToggled: function(v) { page.backend.setConnProp(modelData.uuid, "connection.autoconnect", v ? "yes" : "no"); }
            }

            ToggleRow {
                title: "Metered Connection"
                subtitle: "Treat as capped data (useful for mobile tethering)"
                checked: modelData.metered === "yes"
                onToggled: function(v) { page.backend.setConnProp(modelData.uuid, "connection.metered", v ? "yes" : "no"); }
            }

            PillSelector {
                label: "IP Assignment"
                currentValue: connExp.editMethod
                options: [
                    { value: "auto",   label: "Automatic (DHCP)" },
                    { value: "manual", label: "Manual (Static IP)" }
                ]
                onPicked: function(v) { connExp.editMethod = v; }
            }

            ColumnLayout {
                visible: connExp.editMethod === "manual"
                Layout.fillWidth: true
                spacing: 8
                TextFieldRow { label: "IPv4 / Prefix"; placeholder: "192.168.1.50/24"; text: connExp.editIp; onTextChanged: connExp.editIp = text }
                TextFieldRow { label: "Gateway"; placeholder: "192.168.1.1"; text: connExp.editGw; onTextChanged: connExp.editGw = text }
            }

            PillSelector {
                label: "DNS Preset"
                currentValue: connExp.dnsPreset
                options: [
                    { value: "auto",    label: "Auto ISP" },
                    { value: "1.1.1.1", label: "Cloudflare 1.1.1.1" },
                    { value: "8.8.8.8", label: "Google 8.8.8.8" },
                    { value: "9.9.9.9", label: "Quad9 9.9.9.9" },
                    { value: "custom",  label: "Custom" }
                ]
                onPicked: function(v) {
                    connExp.dnsPreset = v;
                    if (v === "auto") connExp.editDns = "";
                    else if (v === "1.1.1.1") connExp.editDns = "1.1.1.1,1.0.0.1";
                    else if (v === "8.8.8.8") connExp.editDns = "8.8.8.8,8.8.4.4";
                    else if (v === "9.9.9.9") connExp.editDns = "9.9.9.9";
                }
            }

            TextFieldRow {
                visible: connExp.dnsPreset !== "auto"
                label: "DNS Servers"
                placeholder: "1.1.1.1,1.0.0.1"
                text: connExp.editDns
                onTextChanged: connExp.editDns = text
            }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                ActionButton {
                    icon: "󰄬"
                    text: "Save & Reconnect"
                    primary: true
                    onClicked: page.backend.applyIpv4Dns(modelData.uuid, connExp.editMethod, connExp.editIp, connExp.editGw, connExp.editDns)
                }
            }
        }
    }

    // VPN & Hotspot
    Text { text: "VPN & Mobile Hotspot"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

    SettingExpander {
        icon: "󰖂"
        title: "VPN Connections (" + page.backend.vpnConnections.length + ")"
        subtitle: "Connect, disconnect, or import WireGuard (.conf) & OpenVPN (.ovpn) profiles"
        Repeater {
            model: page.backend.vpnConnections
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 8
                Text { text: modelData.name + " (" + modelData.type + ")"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; Layout.fillWidth: true }
                ActionButton {
                    text: modelData.active ? "Disconnect" : "Connect"
                    primary: !modelData.active
                    onClicked: modelData.active ? page.backend.disconnectConn(modelData.uuid, modelData.name) : page.backend.connectSaved(modelData.uuid, modelData.name)
                }
                ActionButton { text: "Delete"; danger: true; onClicked: page.backend.forgetConn(modelData.uuid, modelData.name) }
            }
        }
        PillSelector {
            label: "VPN Type"
            currentValue: page.vpnType
            options: [ { value: "wireguard", label: "WireGuard (.conf)" }, { value: "openvpn", label: "OpenVPN (.ovpn)" } ]
            onPicked: function(v) { page.vpnType = v; }
        }
        TextFieldRow {
            label: "Profile File"
            placeholder: "/home/user/Downloads/work.conf"
            text: page.vpnPath
            onTextChanged: page.vpnPath = text
        }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            ActionButton {
                icon: "󰋺"
                text: "Import VPN Profile"
                primary: true
                onClicked: { if (page.vpnPath.length > 0) page.backend.importVpn(page.vpnType, page.vpnPath); }
            }
        }
    }

    SettingExpander {
        icon: "󰀃"
        title: "Wi-Fi Hotspot"
        subtitle: page.backend.hotspotActive ? ("Broadcasting " + page.backend.hotspotSsid) : "Share this device's internet connection over Wi-Fi"
        badge: page.backend.hotspotActive ? "Active" : "Off"
        badgeActive: page.backend.hotspotActive
        TextFieldRow { label: "Hotspot Name"; placeholder: "Mondlicht-AP"; text: page.hsSsid; onTextChanged: page.hsSsid = text }
        TextFieldRow { label: "Password (8+ chars)"; placeholder: "Minimum 8 characters"; password: true; showEye: true; text: page.hsPass; onTextChanged: page.hsPass = text }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            ActionButton {
                text: page.backend.hotspotActive ? "Stop Hotspot" : "Start Hotspot"
                primary: !page.backend.hotspotActive
                danger: page.backend.hotspotActive
                onClicked: page.backend.toggleHotspot(page.hsSsid, page.hsPass)
            }
        }
    }
}
