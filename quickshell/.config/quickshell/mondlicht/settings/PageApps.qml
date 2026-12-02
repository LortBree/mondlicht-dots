import QtQuick
import QtQuick.Layouts
import ".."

ColumnLayout {
    id: page
    required property var backend

    Layout.fillWidth: true
    spacing: 12

    StatusBanner {
        text: page.backend.appsStatusMsg
        error: false
    }

    SectionCard {
        Text { text: "Default Applications (xdg-mime)"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
        Text {
            visible: page.backend.defaultApps.length === 0
            text: "Loading installed desktop handlers..."
            color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11
        }
        Repeater {
            model: page.backend.defaultApps
            ColumnLayout {
                required property var modelData
                readonly property string mimeType: modelData.mime
                Layout.fillWidth: true
                spacing: 6
                PillSelector {
                    label: modelData.label
                    currentValue: modelData.current
                    options: {
                        const out = [];
                        const list = modelData.choices || [];
                        for (let i = 0; i < list.length; i++) {
                            out.push({ value: list[i].id, label: list[i].name });
                        }
                        if (modelData.current && out.every(x => x.value !== modelData.current)) {
                            out.unshift({ value: modelData.current, label: modelData.current.replace(".desktop", "") });
                        }
                        return out;
                    }
                    onPicked: function(v) { page.backend.setDefaultApp(mimeType, String(v)); }
                }
            }
        }
    }

    SectionCard {
        Text { text: "Background & Startup Services (systemd --user)"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
        Repeater {
            model: page.backend.userServices
            ToggleRow {
                required property var modelData
                title: modelData.label + (modelData.active ? "  (Running)" : "  (Stopped)")
                subtitle: modelData.desc + " · " + modelData.unit
                checked: modelData.enabled || modelData.active
                onToggled: function(v) { page.backend.toggleUserService(modelData.unit, v); }
            }
        }
    }
}
