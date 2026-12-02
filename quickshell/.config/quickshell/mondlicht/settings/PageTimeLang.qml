import QtQuick
import QtQuick.Layouts
import ".."

ColumnLayout {
    id: page
    required property var backend

    property string tzSearch: ""
    property string nowTime: Qt.formatDateTime(new Date(), "HH:mm:ss")
    property string nowDate: Qt.formatDateTime(new Date(), "dddd, d MMMM yyyy")

    Layout.fillWidth: true
    spacing: 12

    Timer {
        interval: 1000
        running: page.visible
        repeat: true
        onTriggered: {
            const d = new Date();
            page.nowTime = Qt.formatDateTime(d, "HH:mm:ss");
            page.nowDate = Qt.formatDateTime(d, "dddd, d MMMM yyyy");
        }
    }

    SectionCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: page.nowTime; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 22; font.weight: Font.Bold }
                Text { text: page.nowDate + "  ·  " + page.backend.timezone; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11 }
            }
            ActionButton {
                icon: "󰑓"
                text: "Refresh"
                onClicked: page.backend.refreshExtendedTabs()
            }
        }
        ToggleRow {
            title: "Set Time Automatically (NTP Sync)"
            subtitle: "Synchronize system clock automatically via network time servers (Admin prompt)"
            checked: page.backend.ntpOn
            onToggled: function(v) { page.backend.setNtp(v); }
        }
    }

    SettingExpander {
        icon: "󰥔"
        title: "Time Zone (" + page.backend.timezone + ")"
        subtitle: "Search and select your region timezone (requires Admin confirmation)"
        TextFieldRow {
            label: "Search Zone"
            placeholder: "Asia/Jakarta, Tokyo, London, UTC..."
            text: page.tzSearch
            onTextChanged: page.tzSearch = text
        }
        PillSelector {
            label: "Quick Zones"
            currentValue: page.backend.timezone
            options: [
                { value: "Asia/Jakarta",    label: "WIB (Jakarta)" },
                { value: "Asia/Makassar",   label: "WITA (Makassar)" },
                { value: "Asia/Jayapura",   label: "WIT (Jayapura)" },
                { value: "Asia/Singapore",  label: "Singapore" },
                { value: "Asia/Tokyo",      label: "Tokyo" },
                { value: "UTC",             label: "UTC" }
            ]
            onPicked: function(v) { page.backend.setTimezone(String(v)); }
        }
        ColumnLayout {
            visible: page.tzSearch.trim().length > 0
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: {
                    const q = page.tzSearch.trim().toLowerCase();
                    if (!q) return [];
                    const all = page.backend.timezonesList || [];
                    const matched = [];
                    for (let i = 0; i < all.length && matched.length < 10; i++) {
                        if (all[i].toLowerCase().indexOf(q) !== -1) matched.push(all[i]);
                    }
                    return matched;
                }
                RowLayout {
                    required property string modelData
                    Layout.fillWidth: true
                    Text { text: modelData; color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 11; Layout.fillWidth: true }
                    ActionButton {
                        text: modelData === page.backend.timezone ? "Active" : "Set Zone"
                        active: modelData === page.backend.timezone
                        onClicked: page.backend.setTimezone(modelData)
                    }
                }
            }
        }
    }

    SectionCard {
        Text { text: "Keyboard Layout & System Locale"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
        PillSelector {
            label: "Keyboard Layout"
            currentValue: page.backend.kbLayout
            options: [
                { value: "us",    label: "English (US)" },
                { value: "id",    label: "Indonesian" },
                { value: "gb",    label: "English (UK)" },
                { value: "de",    label: "German" },
                { value: "jp",    label: "Japanese" },
                { value: "us,id", label: "US + ID" }
            ]
            onPicked: function(v) { page.backend.setKbConfig(String(v), page.backend.kbRepeatRate, page.backend.kbRepeatDelay); }
        }
        InfoRow { k: "System Locale"; v: page.backend.localeStr }
    }
}
