import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

ColumnLayout {
    id: page
    required property var backend

    Layout.fillWidth: true
    spacing: 12

    StatusBanner {
        text: page.backend.privacyStatusMsg
        error: false
    }

    SectionCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: "Network Firewall (UFW)"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 13; font.weight: Font.DemiBold }
                Text {
                    text: page.backend.ufwInstalled ? (page.backend.ufwStatusText + " · Admin prompt required to change") : "ufw package is not installed"
                    color: page.backend.ufwActive ? Theme.ok : Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11
                }
            }
            ActionButton {
                visible: page.backend.ufwInstalled
                text: page.backend.ufwActive ? "Disable UFW" : "Enable UFW"
                primary: !page.backend.ufwActive
                danger: page.backend.ufwActive
                onClicked: page.backend.toggleUfw(!page.backend.ufwActive)
            }
        }
        InfoRow { k: "KDE Connect Ports"; v: "1714-1764 TCP/UDP (configured by setup-services.sh)" }
    }

    SectionCard {
        Text { text: "Session Lock & Credentials"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
        ToggleRow {
            title: "Keep Awake (Pause Auto-Lock & Suspend)"
            subtitle: "Temporarily prevent hypridle from locking your screen"
            checked: page.backend.shell.keepAwakeOn
            onToggled: page.backend.toggleKeepAwake()
        }
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Lock screen immediately using hyprlock"; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11; Layout.fillWidth: true }
            ActionButton {
                icon: "󰌾"
                text: "Lock Now (Cmd+L)"
                onClicked: {
                    page.backend.shell.settingsOpen = false;
                    Quickshell.execDetached(["hyprlock"]);
                }
            }
        }
        InfoRow { k: "Polkit Agent"; v: "polkit-kde-authentication-agent-1 (systemd user)" }
        InfoRow { k: "Keyring / Secrets"; v: "kwalletd6 + kwallet-pam auto-unlock" }
    }
}
