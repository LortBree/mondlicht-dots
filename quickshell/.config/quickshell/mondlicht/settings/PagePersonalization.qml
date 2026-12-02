import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

ColumnLayout {
    id: page
    required property var backend

    property string customHexDraft: ShellConfig.customAccent
    property string appSearchQuery: ""

    Connections {
        target: ShellConfig
        function onCustomAccentChanged() { page.customHexDraft = ShellConfig.customAccent; }
    }

    Layout.fillWidth: true
    spacing: 12

    // 1. Dual-Identity Theme Selector + Wallpaper & Palette
    SectionCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: "Dual-Identity Theme Studio"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 13; font.weight: Font.DemiBold }
                Text { text: "Switch between Obsidian Luna (dark) and Sun Gaze (warm paper light), or pull colors from wallpaper"; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            }
            ActionButton {
                icon: "󰸉"
                text: "Pick Wallpaper"
                primary: true
                onClicked: page.backend.shell.openOnly("wallpaper")
            }
        }

        // Side-by-Side Live Preview Cards
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: [
                    {
                        mode: "dark",
                        name: "Obsidian Luna",
                        sub: "Nocturnal eclipse · Deep void",
                        isLightCard: false,
                        bg: "#08090e",
                        winBg: "#121521",
                        orb: "#adc6ff",
                        ink: "#dce4f7",
                        rimCol: "#28dce4f7"
                    },
                    {
                        mode: "light",
                        name: "Sun Gaze",
                        sub: "Warm paper · Solar amber",
                        isLightCard: true,
                        bg: "#f6f2ea",
                        winBg: "#efe9de",
                        orb: "#d48a42",
                        ink: "#1d1a16",
                        rimCol: "#241d1a16"
                    }
                ]
                Rectangle {
                    required property var modelData
                    readonly property bool active: Theme.isLight === modelData.isLightCard
                    Layout.fillWidth: true
                    Layout.preferredHeight: 118
                    radius: Theme.radius
                    color: active ? Theme.elevatedBg : (cardHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                    border.width: active ? 2 : 1
                    border.color: active ? Theme.accent : (cardHov.hovered ? Theme.accent : Theme.rim)
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    ColumnLayout {
                        anchors { fill: parent; margins: 10 }
                        spacing: 8

                        // Miniature Live UI Preview
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Math.max(5, Theme.radius - 4)
                            color: modelData.bg
                            border.width: 1; border.color: modelData.rimCol
                            clip: true

                            // Mini top bar + lunar/solar orb
                            RowLayout {
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 6 }
                                spacing: 5
                                Rectangle {
                                    width: 10; height: 10; radius: 5
                                    color: modelData.orb
                                    Rectangle {
                                        visible: !modelData.isLightCard
                                        width: 7; height: 7; radius: 3.5
                                        x: 4; y: 1
                                        color: modelData.bg
                                    }
                                }
                                Rectangle { Layout.fillWidth: true; height: 4; radius: 2; color: modelData.rimCol }
                                Rectangle { width: 18; height: 5; radius: 2.5; color: modelData.orb; opacity: 0.7 }
                            }

                            // Mini window card inside preview
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; topMargin: 22 }
                                height: 28; radius: 5
                                color: modelData.winBg
                                border.width: 1; border.color: modelData.rimCol
                                RowLayout {
                                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                    spacing: 6
                                    Rectangle { width: 12; height: 6; radius: 3; color: modelData.orb }
                                    Rectangle { Layout.fillWidth: true; height: 4; radius: 2; color: modelData.ink; opacity: 0.45 }
                                    Rectangle { width: 22; height: 10; radius: 4; color: modelData.orb }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 0
                                Text { text: modelData.name; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
                                Text { text: modelData.sub; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true }
                            }
                            Rectangle {
                                visible: active
                                radius: 6; color: Theme.accentSoft; border.width: 1; border.color: Theme.accent
                                implicitWidth: actTxt.implicitWidth + 12; implicitHeight: 20
                                Text { id: actTxt; anchors.centerIn: parent; text: "Active"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold }
                            }
                        }
                    }

                    HoverHandler { id: cardHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: page.backend.switchTheme(modelData.mode)
                    }
                }
            }
        }

        // 5 Live Palette Swatches
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: [
                    { c: Theme.voidBg,    lbl: "Void" },
                    { c: Theme.glassBg,   lbl: "Glass" },
                    { c: Theme.accent,    lbl: "Accent" },
                    { c: Theme.secondary, lbl: "Second" },
                    { c: Theme.text,      lbl: "Text" }
                ]
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    height: 26
                    radius: Math.max(5, Theme.radius - 5)
                    color: modelData.c
                    border.width: 1; border.color: Theme.rim
                    Text {
                        anchors.centerIn: parent
                        text: modelData.lbl
                        color: Theme.contrastOn(modelData.c)
                        font.family: Theme.fontMono; font.pixelSize: 9; font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    // 2. Shell Geometry, Glass, Orb & Accent Customization (ShellConfig)
    SectionCard {
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Shell Geometry, Glass & Accent"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold; Layout.fillWidth: true }
            ActionButton {
                icon: "󰑓"
                text: "Reset Defaults"
                onClicked: ShellConfig.resetDefaults()
            }
        }

        SliderRow {
            icon: "󰘖"
            label: "Corner Radius"
            minVal: 6; maxVal: 18; value: ShellConfig.cornerRadius
            valueText: ShellConfig.cornerRadius + " px"
            onMoved: function(v) { ShellConfig.cornerRadius = Math.round(v); ShellConfig.save(); }
        }

        PillSelector {
            label: "Corner Preset"
            currentValue: ShellConfig.cornerRadius
            options: [
                { value: 6,  label: "Sharp 6" },
                { value: 11, label: "Eclipse 11" },
                { value: 16, label: "Soft 16" }
            ]
            onPicked: function(v) { ShellConfig.cornerRadius = parseInt(v, 10); ShellConfig.save(); }
        }

        SliderRow {
            icon: "󰂵"
            label: "Glass Opacity"
            minVal: 65; maxVal: 98; value: Math.round(ShellConfig.glassOpacity * 100)
            valueText: Math.round(ShellConfig.glassOpacity * 100) + "%"
            onMoved: function(v) { ShellConfig.glassOpacity = Math.round(v) / 100; ShellConfig.save(); }
        }

        PillSelector {
            label: "Eclipse Orb"
            currentValue: ShellConfig.orbPosition
            options: [
                { value: "left",   label: "Left" },
                { value: "center", label: "Center" },
                { value: "right",  label: "Right" }
            ]
            onPicked: function(v) { ShellConfig.orbPosition = String(v); ShellConfig.save(); }
        }

        PillSelector {
            label: "Accent Source"
            currentValue: ShellConfig.accentMode
            options: [
                { value: "matugen", label: "Matugen (Wallpaper)" },
                { value: "custom",  label: "Custom Color" }
            ]
            onPicked: function(v) { ShellConfig.accentMode = String(v); ShellConfig.save(); }
        }

        // 6 Curated Celestial Swatches + Custom Hex Input
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            opacity: ShellConfig.accentMode === "custom" ? 1.0 : 0.65

            Text {
                text: "Celestial Swatches"
                color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11
                Layout.preferredWidth: 112; Layout.alignment: Qt.AlignVCenter
            }

            RowLayout {
                spacing: 6
                Repeater {
                    model: [
                        { hex: "#adc6ff", name: "Lunar Blue" },
                        { hex: "#d48a42", name: "Solar Amber" },
                        { hex: "#e07a8e", name: "Eclipse Rose" },
                        { hex: "#86c5a9", name: "Aurora Mint" },
                        { hex: "#c5a3ff", name: "Nebula Violet" },
                        { hex: "#7dd3fc", name: "Comet Cyan" }
                    ]
                    Rectangle {
                        required property var modelData
                        readonly property bool sel: ShellConfig.accentMode === "custom" && ShellConfig.customAccent.toLowerCase() === modelData.hex.toLowerCase()
                        width: 26; height: 26; radius: 13
                        color: modelData.hex
                        border.width: sel ? 2 : 1
                        border.color: sel ? Theme.text : Theme.rim
                        Text { visible: sel; anchors.centerIn: parent; text: "✓"; color: Theme.contrastOn(modelData.hex); font.pixelSize: 11; font.weight: Font.Bold }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellConfig.accentMode = "custom";
                                ShellConfig.customAccent = modelData.hex;
                                page.customHexDraft = modelData.hex;
                                ShellConfig.save();
                            }
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            TextFieldRow {
                label: "Custom Hex"
                placeholder: "#d48a42"
                text: page.customHexDraft
                onTextChanged: page.customHexDraft = text
                onAccepted: {
                    const hex = page.customHexDraft.trim();
                    if (/^#[0-9a-fA-F]{6}$/.test(hex)) {
                        ShellConfig.accentMode = "custom";
                        ShellConfig.customAccent = hex;
                        ShellConfig.save();
                    }
                }
            }
            ActionButton {
                text: "Apply"
                primary: /^#[0-9a-fA-F]{6}$/.test(page.customHexDraft.trim())
                onClicked: {
                    const hex = page.customHexDraft.trim();
                    if (/^#[0-9a-fA-F]{6}$/.test(hex)) {
                        ShellConfig.accentMode = "custom";
                        ShellConfig.customAccent = hex;
                        ShellConfig.save();
                    }
                }
            }
        }
    }

    // 3. Panels & Desktop Icons
    SectionCard {
        Text { text: "Panels & Desktop Icons"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

        ToggleRow {
            title: "Auto-Hide Top Bar"
            subtitle: "Reveal top status capsule on edge hover or empty desktop"
            checked: ShellConfig.autoHideTop
            onToggled: function(v) { ShellConfig.autoHideTop = v; ShellConfig.save(); }
        }
        ToggleRow {
            title: "Auto-Hide Left Rail"
            subtitle: "Slide out workspace pill rail when hovering the left screen edge"
            checked: ShellConfig.autoHideLeft
            onToggled: function(v) { ShellConfig.autoHideLeft = v; ShellConfig.save(); }
        }
        ToggleRow {
            title: "Auto-Hide Right Strip"
            subtitle: "Collapse system status strip when windows are focused"
            checked: ShellConfig.autoHideRight
            onToggled: function(v) { ShellConfig.autoHideRight = v; ShellConfig.save(); }
        }
        ToggleRow {
            title: "Auto-Hide Bottom Dock"
            subtitle: "Tuck application dock away until cursor reaches bottom edge"
            checked: ShellConfig.autoHideBottom
            onToggled: function(v) { ShellConfig.autoHideBottom = v; ShellConfig.save(); }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.rim }

        ToggleRow {
            title: "Show Desktop Icons"
            subtitle: "Display ~/Desktop files and shortcuts when workspace is clear"
            checked: ShellConfig.showDesktopIcons
            onToggled: function(v) { ShellConfig.showDesktopIcons = v; ShellConfig.save(); }
        }

        RowLayout {
            visible: ShellConfig.showDesktopIcons
            Layout.fillWidth: true
            spacing: 8
            PillSelector {
                label: "Icon Size"
                currentValue: ShellConfig.desktopIconSize
                options: [
                    { value: "compact", label: "Compact" },
                    { value: "normal",  label: "Normal" },
                    { value: "large",   label: "Large" }
                ]
                onPicked: function(v) { ShellConfig.desktopIconSize = String(v); ShellConfig.save(); }
            }
            ActionButton {
                icon: "󰝰"
                text: "Open ~/Desktop"
                onClicked: Quickshell.execDetached(["xdg-open", page.backend.homeDir + "/Desktop"])
            }
        }
    }

    // 4. Dock Pinned Apps Manager
    SectionCard {
        Text { text: "Dock Pinned Apps (" + (ShellConfig.pinnedApps || []).length + ")"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

        Repeater {
            model: ShellConfig.pinnedApps
            Rectangle {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                radius: Math.max(6, Theme.radius - 3)
                color: Theme.surfaceSoft
                border.width: 1; border.color: Theme.rim

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
                    spacing: 10

                    Image {
                        Layout.preferredWidth: 22; Layout.preferredHeight: 22
                        sourceSize: Qt.size(22, 22)
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        source: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : Quickshell.iconPath("application-x-executable", true)
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 0
                        Text { text: modelData.label || modelData.id; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.Medium; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text { text: modelData.id; color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 9; elide: Text.ElideRight; Layout.fillWidth: true }
                    }
                    ActionButton {
                        icon: "󰅃"
                        text: ""
                        visible: index > 0
                        onClicked: ShellConfig.movePinned(index, -1)
                    }
                    ActionButton {
                        icon: "󰅀"
                        text: ""
                        visible: index < (ShellConfig.pinnedApps.length - 1)
                        onClicked: ShellConfig.movePinned(index, 1)
                    }
                    ActionButton {
                        icon: "󰐄"
                        text: "Unpin"
                        danger: true
                        onClicked: ShellConfig.unpinApp(modelData.id)
                    }
                }
            }
        }
    }

    SettingExpander {
        icon: "󰐕"
        title: "Pin Installed App to Dock"
        subtitle: "Browse installed applications not yet pinned to the bottom dock"

        TextFieldRow {
            label: "Filter Apps"
            placeholder: "Search installed apps..."
            text: page.appSearchQuery
            onTextChanged: page.appSearchQuery = text
        }

        Flickable {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(240, Math.max(40, pickCol.implicitHeight))
            contentWidth: width
            contentHeight: pickCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: pickCol
                width: parent.width
                spacing: 6
                Repeater {
                    model: {
                        const q = page.appSearchQuery.trim().toLowerCase();
                        const all = DesktopEntries.applications.values;
                        const out = [];
                        for (let i = 0; i < all.length; i++) {
                            const a = all[i];
                            if (!a || a.noDisplay || ShellConfig.isPinned(a.id)) continue;
                            if (!q || (a.name && a.name.toLowerCase().includes(q)) || (a.id && a.id.toLowerCase().includes(q))) {
                                out.push(a);
                            }
                        }
                        out.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
                        return out.slice(0, 30);
                    }
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        radius: Math.max(6, Theme.radius - 3)
                        color: Theme.surfaceSoft
                        border.width: 1; border.color: Theme.rim
                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
                            spacing: 10
                            Image {
                                Layout.preferredWidth: 20; Layout.preferredHeight: 20
                                sourceSize: Qt.size(20, 20)
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                source: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : Quickshell.iconPath("application-x-executable", true)
                            }
                            Text { text: modelData.name || modelData.id; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                            ActionButton {
                                icon: "󰐃"
                                text: "Pin"
                                primary: true
                                onClicked: ShellConfig.pinApp({
                                    id: modelData.id,
                                    name: modelData.name,
                                    icon: modelData.icon,
                                    cmd: modelData.command || []
                                })
                            }
                        }
                    }
                }
            }
        }
    }

    // 5. Compositor Visuals (Live)
    SectionCard {
        Text { text: "Compositor Visuals (Live)"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
        ToggleRow {
            title: "Frosted Glass Blur"
            subtitle: "Disable blur to save battery on integrated graphics"
            checked: page.backend.blurOn
            onToggled: function(v) {
                page.backend.blurOn = v;
                page.backend.shell.ecoModeOn = (!page.backend.blurOn && !page.backend.shadowOn);
                page.backend.hyprEval("hl.config({ decoration = { blur = { enabled = " + v + " } } })");
                page.backend.saveUserPrefs();
            }
        }
        ToggleRow {
            title: "Window Shadows & Lunar Glow"
            subtitle: "Soft drop shadows and subtle active border glow"
            checked: page.backend.shadowOn
            onToggled: function(v) {
                page.backend.shadowOn = v; page.backend.glowOn = v;
                page.backend.shell.ecoModeOn = (!page.backend.blurOn && !page.backend.shadowOn);
                page.backend.hyprEval("hl.config({ decoration = { shadow = { enabled = " + v + " }, glow = { enabled = " + v + " } } })");
                page.backend.saveUserPrefs();
            }
        }
        ToggleRow {
            title: "Window Animations"
            subtitle: "Smooth bezier slide and popin window transitions"
            checked: page.backend.animOn
            onToggled: function(v) {
                page.backend.animOn = v;
                page.backend.hyprEval("hl.config({ animations = { enabled = " + v + " } })");
                page.backend.saveUserPrefs();
            }
        }
        SliderRow {
            label: "Window Rounding"
            minVal: 0; maxVal: 18; value: page.backend.roundingPx
            valueText: page.backend.roundingPx + " px"
            onMoved: function(v) {
                page.backend.roundingPx = Math.round(v);
                page.backend.hyprEval("hl.config({ decoration = { rounding = " + page.backend.roundingPx + " } })");
                page.backend.saveUserPrefs();
            }
        }
        SliderRow {
            label: "Inner Window Gaps"
            minVal: 0; maxVal: 16; value: page.backend.gapsPx
            valueText: page.backend.gapsPx + " px"
            onMoved: function(v) {
                page.backend.gapsPx = Math.round(v);
                page.backend.hyprEval("hl.config({ general = { gaps_in = " + page.backend.gapsPx + ", gaps_out = " + (page.backend.gapsPx * 2) + " } })");
                page.backend.saveUserPrefs();
            }
        }
    }

    // 6. Active Desktop Theme Stack
    SectionCard {
        Text { text: "Active Desktop Theme Stack"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
        InfoRow { k: "Shell Theme"; v: Theme.isLight ? "Sun Gaze (Matugen Light)" : "Obsidian Luna (Matugen Dark)" }
        InfoRow { k: "GTK 3 / GTK 4"; v: Theme.isLight ? "adw-gtk3 + colors.css" : "adw-gtk3-dark + colors.css" }
        InfoRow { k: "Qt6 / Dolphin"; v: Theme.isLight ? "qt6ct-kde + Breeze + Mondlicht.colors" : "qt6ct-kde + Breeze + Mondlicht.colors" }
        InfoRow { k: "Icons & Cursor"; v: Theme.isLight ? "Papirus-Light / breeze · capitaine-cursors" : "Papirus-Dark / breeze-dark · capitaine-cursors" }
        InfoRow { k: "Fonts"; v: "Geist (UI) · GeistMono Nerd Font (Mono)" }
    }
}
