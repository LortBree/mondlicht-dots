import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import ".."

ColumnLayout {
    id: page
    required property var backend
    property string sectionFilter: "all" // "all" | "display" | "sound" | "power" | "storage" | "about"

    Layout.fillWidth: true
    spacing: 12

    function showSection(name) {
        return page.sectionFilter === "all" || page.sectionFilter === name;
    }

    Connections {
        target: page.backend.shell
        function onSettingsSectionChanged() {
            const s = page.backend.shell.settingsSection;
            if (s === "display" || s === "sound" || s === "power" || s === "storage" || s === "about" || s === "all") {
                page.sectionFilter = s;
            }
        }
    }

    Component.onCompleted: {
        const s = page.backend.shell.settingsSection;
        if (s === "display" || s === "sound" || s === "power" || s === "storage" || s === "about") {
            page.sectionFilter = s;
        }
    }

    // 3-Card Live Bento Hero (Display, Sound, Power)
    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        readonly property var primaryMon: {
            const list = page.backend.monitorsList || [];
            for (let i = 0; i < list.length; i++) {
                if (list[i] && list[i].focused) return list[i];
            }
            return list.length > 0 ? list[0] : null;
        }

        // 1. Display Hero Card
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 88; radius: Theme.radius
            color: page.sectionFilter === "display" ? Theme.elevatedBg : (dHeroHov.hovered ? Theme.elevatedBg : Theme.glassBg)
            border.width: 1; border.color: page.sectionFilter === "display" ? Theme.accent : Theme.rim
            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }

            ColumnLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "󰍹"; color: Theme.accent; font.family: Theme.fontMono; font.pixelSize: 16 }
                    Text { text: "Display"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Text {
                        visible: page.backend.shell.nightLightOn
                        text: "󰖔 " + page.backend.shell.nightLightTemp + "K"
                        color: Theme.warn; font.family: Theme.fontMono; font.pixelSize: 10
                    }
                }
                Text {
                    readonly property var m: parent.parent.parent.primaryMon
                    text: m ? (m.width + "×" + m.height + " @ " + Math.round(m.refreshRate || 60) + " Hz") : "Detecting..."
                    color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true
                }
                Text {
                    readonly property var m: parent.parent.parent.primaryMon
                    text: (m ? m.name : "Monitor") + (page.backend.hasBacklight ? (" · " + page.backend.brightPct + "% bright") : "")
                    color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true
                }
            }
            HoverHandler { id: dHeroHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.sectionFilter = "display" }
        }

        // 2. Sound Hero Card (1-click mute + jump)
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 88; radius: Theme.radius
            color: page.sectionFilter === "sound" ? Theme.elevatedBg : (sHeroHov.hovered ? Theme.elevatedBg : Theme.glassBg)
            border.width: 1; border.color: page.sectionFilter === "sound" ? Theme.accent : Theme.rim
            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }

            ColumnLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: page.backend.audioMuted ? "󰖁" : "󰕾"; color: page.backend.audioMuted ? Theme.crit : Theme.accent; font.family: Theme.fontMono; font.pixelSize: 16 }
                    Text { text: "Sound"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Rectangle {
                        width: 44; height: 20; radius: 10
                        color: page.backend.audioMuted ? Theme.dangerSoft : Theme.accentSoft
                        border.width: 1; border.color: page.backend.audioMuted ? Theme.crit : Theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: page.backend.audioMuted ? "Muted" : (page.backend.audioPct + "%")
                            color: page.backend.audioMuted ? Theme.crit : Theme.accent
                            font.family: Theme.fontMono; font.pixelSize: 10; font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: page.backend.toggleNodeMute("@DEFAULT_AUDIO_SINK@")
                        }
                    }
                }
                Text {
                    text: page.backend.audioLabel
                    color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium; elide: Text.ElideRight; Layout.fillWidth: true
                }
                Text {
                    text: page.backend.appStreams().length + " active audio stream" + (page.backend.appStreams().length === 1 ? "" : "s")
                    color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true
                }
            }
            HoverHandler { id: sHeroHov; cursorShape: Qt.PointingHandCursor }
            MouseArea {
                anchors.fill: parent; anchors.rightMargin: 56; cursorShape: Qt.PointingHandCursor
                onClicked: page.sectionFilter = "sound"
            }
        }

        // 3. Power Hero Card
        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 88; radius: Theme.radius
            color: page.sectionFilter === "power" ? Theme.elevatedBg : (pHeroHov.hovered ? Theme.elevatedBg : Theme.glassBg)
            border.width: 1; border.color: page.sectionFilter === "power" ? Theme.accent : Theme.rim
            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }

            ColumnLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: PowerProfiles.profile === PowerProfile.PowerSaver ? "󰌪" : (PowerProfiles.profile === PowerProfile.Performance ? "󰓅" : "󰾅")
                        color: Theme.ok; font.family: Theme.fontMono; font.pixelSize: 16
                    }
                    Text { text: "Power"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Text {
                        visible: page.backend.shell.keepAwakeOn
                        text: "󰅶 Awake"
                        color: Theme.warn; font.family: Theme.fontMono; font.pixelSize: 10
                    }
                }
                Text {
                    text: PowerProfiles.profile === PowerProfile.PowerSaver ? "Power Saver" : (PowerProfiles.profile === PowerProfile.Performance ? "Performance" : "Balanced")
                    color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.Medium; elide: Text.ElideRight; Layout.fillWidth: true
                }
                Text {
                    readonly property real watts: (page.backend.batDev && page.backend.batDev.changeRate) ? Math.abs(page.backend.batDev.changeRate) : 0
                    text: page.backend.hasBattery
                        ? (page.backend.batPct + "%" + (page.backend.batCharging ? " · Charging" : "") + (watts >= 0.5 ? (" · " + watts.toFixed(1) + "W") : ""))
                        : "AC Power · Always On"
                    color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true
                }
            }
            HoverHandler { id: pHeroHov; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.sectionFilter = "power" }
        }
    }

    // Sub-section pills (jump cleanly without long scrolling)
    PillSelector {
        currentValue: page.sectionFilter
        options: [
            { value: "all",     label: "All System" },
            { value: "display", label: "Display" },
            { value: "sound",   label: "Sound & Mixer" },
            { value: "power",   label: "Power & Battery" },
            { value: "storage", label: "Storage" },
            { value: "about",   label: "About" }
        ]
        onPicked: function(v) { page.sectionFilter = v; }
    }

    StatusBanner {
        text: page.backend.sysStatusMsg
        error: false
    }

    // ── DISPLAY ───────────────────────────────────────────────────────────
    ColumnLayout {
        visible: page.showSection("display")
        Layout.fillWidth: true
        spacing: 10

        Text { text: "Display"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

        SectionCard {
            ToggleRow {
                title: "Night Light (" + page.backend.shell.nightLightTemp + "K)"
                subtitle: "Warmer display colors to reduce eye strain at night"
                checked: page.backend.shell.nightLightOn
                onToggled: page.backend.toggleNightLight()
            }
            SliderRow {
                icon: "󰖔"
                label: "Color Temperature"
                minVal: 2500; maxVal: 6000; value: page.backend.shell.nightLightTemp
                valueText: page.backend.shell.nightLightTemp + "K"
                onMoved: function(v) { page.backend.setNightLightTemp(v); }
            }
            SliderRow {
                visible: page.backend.hasBacklight
                icon: "󰃟"
                label: "Panel Brightness"
                minVal: 5; maxVal: 100; value: page.backend.brightPct
                valueText: page.backend.brightPct + "%"
                onMoved: function(v) { page.backend.setBrightness(v); }
            }
            PillSelector {
                visible: (page.backend.monitorsList || []).length > 1
                label: "Multi-Monitor"
                currentValue: page.backend.displayMode
                options: [
                    { value: "extend",   label: "Extend" },
                    { value: "mirror",   label: "Mirror" },
                    { value: "primary",  label: "Primary Only" },
                    { value: "external", label: "External Only" }
                ]
                onPicked: function(v) { page.backend.applyDisplayMode(v); }
            }
        }

        Repeater {
            model: page.backend.monitorsList
            SettingExpander {
                id: monExp
                required property var modelData
                property string selMode: modelData.width + "x" + modelData.height + "@" + Math.round(modelData.refreshRate || 60)
                property real selScale: modelData.scale || 1.0
                property int selTransform: modelData.transform || 0
                property bool selVrr: !!modelData.vrr
                property string selPos: (modelData.x || 0) + "x" + (modelData.y || 0)

                icon: "󰍹"
                title: modelData.name + " (" + (modelData.description || "Display") + ")"
                subtitle: modelData.width + "x" + modelData.height + " @ " + Math.round(modelData.refreshRate || 60) + " Hz · Scale " + modelData.scale + "x · Pos " + modelData.x + "x" + modelData.y
                badge: modelData.disabled ? "Disabled" : (modelData.focused ? "Primary" : "Active")
                badgeActive: !modelData.disabled
                expanded: (page.backend.monitorsList || []).length === 1

                PillSelector {
                    label: "Resolution / Hz"
                    currentValue: monExp.selMode
                    options: {
                        const raw = monExp.modelData.availableModes || [];
                        const seen = {};
                        const out = [];
                        for (let i = 0; i < raw.length && out.length < 6; i++) {
                            const m = String(raw[i]).replace("Hz", "").replace(/\.\d+$/, "");
                            if (!seen[m]) { seen[m] = true; out.push({ value: m, label: m + "Hz" }); }
                        }
                        if (out.length === 0) out.push({ value: monExp.selMode, label: monExp.selMode + "Hz" });
                        return out;
                    }
                    onPicked: function(v) { monExp.selMode = v; }
                }

                PillSelector {
                    label: "Scale"
                    currentValue: monExp.selScale
                    options: [
                        { value: 1.0,  label: "100%" },
                        { value: 1.25, label: "125%" },
                        { value: 1.5,  label: "150%" },
                        { value: 1.75, label: "175%" },
                        { value: 2.0,  label: "200%" }
                    ]
                    onPicked: function(v) { monExp.selScale = Number(v); }
                }

                PillSelector {
                    label: "Rotation"
                    currentValue: monExp.selTransform
                    options: [
                        { value: 0, label: "Landscape" },
                        { value: 1, label: "90°" },
                        { value: 2, label: "180° Flipped" },
                        { value: 3, label: "270°" }
                    ]
                    onPicked: function(v) { monExp.selTransform = parseInt(v, 10); }
                }

                TextFieldRow {
                    label: "Position"
                    placeholder: "auto or 0x0"
                    text: monExp.selPos
                    onTextChanged: monExp.selPos = text
                }

                ToggleRow {
                    title: "Variable Refresh Rate (Adaptive Sync)"
                    subtitle: "Smooth frame pacing on supported VRR monitors"
                    checked: monExp.selVrr
                    onToggled: function(v) { monExp.selVrr = v; }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    ActionButton {
                        icon: "󰄬"
                        text: "Apply Display Changes"
                        primary: true
                        onClicked: page.backend.applyMonitorConfig(
                            monExp.modelData.name,
                            monExp.selMode,
                            monExp.selPos || "auto",
                            monExp.selScale,
                            monExp.selTransform,
                            monExp.selVrr
                        )
                    }
                }
            }
        }
    }

    // ── SOUND & MIXER ─────────────────────────────────────────────────────
    ColumnLayout {
        visible: page.showSection("sound")
        Layout.fillWidth: true
        spacing: 10

        Text { text: "Sound & Volume Mixer"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

        SectionCard {
            SliderRow {
                icon: page.backend.audioMuted ? "󰖁" : "󰕾"
                label: "Master Output"
                minVal: 0; maxVal: 100; value: page.backend.audioPct
                valueText: page.backend.audioMuted ? "Mute" : (page.backend.audioPct + "%")
                onIconClicked: page.backend.toggleNodeMute("@DEFAULT_AUDIO_SINK@")
                onMoved: function(v) { page.backend.setNodeVolume("@DEFAULT_AUDIO_SINK@", v); }
            }
            SliderRow {
                visible: page.backend.mic !== null
                icon: (page.backend.mic && page.backend.mic.audio && page.backend.mic.audio.muted) ? "󰍭" : "󰍬"
                label: "Microphone Input"
                minVal: 0; maxVal: 100
                value: (page.backend.mic && page.backend.mic.audio) ? Math.round(page.backend.mic.audio.volume * 100) : 0
                valueText: (page.backend.mic && page.backend.mic.audio && page.backend.mic.audio.muted) ? "Mute" : (((page.backend.mic && page.backend.mic.audio) ? Math.round(page.backend.mic.audio.volume * 100) : 0) + "%")
                onIconClicked: page.backend.toggleNodeMute("@DEFAULT_AUDIO_SOURCE@")
                onMoved: function(v) { page.backend.setNodeVolume("@DEFAULT_AUDIO_SOURCE@", v); }
            }
        }

        SectionCard {
            Text { text: "Output & Input Devices"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
            Repeater {
                model: page.backend.outputDevices()
                Rectangle {
                    required property var modelData
                    readonly property bool active: page.backend.sink && page.backend.sink.id === modelData.id
                    Layout.fillWidth: true; Layout.preferredHeight: 36; radius: Math.max(6, Theme.radius - 3)
                    color: active ? Theme.accentSoft : (oHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                    border.width: 1; border.color: active ? Theme.accent : Theme.rim
                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 10
                        Text { text: active ? "󰄬" : page.backend.sinkIconFor(modelData); color: active ? Theme.accent : Theme.muted; font.family: Theme.fontMono; font.pixelSize: 14 }
                        Text { text: modelData.description || modelData.nickname || modelData.name; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text { visible: active; text: "Default"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold }
                    }
                    HoverHandler { id: oHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.backend.setDefaultNode(modelData.id) }
                }
            }
            Repeater {
                model: page.backend.inputDevices()
                Rectangle {
                    required property var modelData
                    readonly property bool active: page.backend.mic && page.backend.mic.id === modelData.id
                    Layout.fillWidth: true; Layout.preferredHeight: 36; radius: Math.max(6, Theme.radius - 3)
                    color: active ? Theme.accentSoft : (iHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                    border.width: 1; border.color: active ? Theme.accent : Theme.rim
                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 10
                        Text { text: active ? "󰄬" : "󰍬"; color: active ? Theme.accent : Theme.muted; font.family: Theme.fontMono; font.pixelSize: 14 }
                        Text { text: modelData.description || modelData.nickname || modelData.name; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text { visible: active; text: "Mic"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 10; font.weight: Font.DemiBold }
                    }
                    HoverHandler { id: iHov; cursorShape: Qt.PointingHandCursor }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.backend.setDefaultNode(modelData.id) }
                }
            }
        }

        SectionCard {
            Text { text: "Per-App Volume Mixer"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
            Text { visible: page.backend.appStreams().length === 0; text: "No active audio playback streams right now"; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 11 }
            Repeater {
                model: page.backend.appStreams()
                SliderRow {
                    required property var modelData
                    icon: (modelData.audio && modelData.audio.muted) ? "󰖁" : "󰝚"
                    label: (modelData.properties && (modelData.properties["application.name"] || modelData.properties["node.name"])) || modelData.nickname || modelData.name || "App"
                    minVal: 0; maxVal: 100
                    value: modelData.audio ? Math.round(modelData.audio.volume * 100) : 100
                    valueText: (modelData.audio && modelData.audio.muted) ? "Mute" : ((modelData.audio ? Math.round(modelData.audio.volume * 100) : 100) + "%")
                    onIconClicked: page.backend.toggleNodeMute(modelData.id)
                    onMoved: function(v) { page.backend.setNodeVolume(modelData.id, v); }
                }
            }
        }

        SettingExpander {
            visible: page.backend.audioCards.length > 0
            icon: "󰓃"
            title: "Audio Card Profiles (Bluetooth A2DP / Headset HFP)"
            subtitle: "Switch between High Fidelity playback and headset microphone modes"
            Repeater {
                model: page.backend.audioCards
                ColumnLayout {
                    required property var modelData
                    readonly property string cardName: modelData.name
                    Layout.fillWidth: true
                    spacing: 6
                    Text { text: modelData.desc; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold }
                    PillSelector {
                        currentValue: modelData.activeProfile
                        options: {
                            const out = [];
                            const list = modelData.profiles || [];
                            for (let i = 0; i < list.length && out.length < 6; i++) {
                                out.push({ value: list[i].name, label: list[i].desc });
                            }
                            return out;
                        }
                        onPicked: function(v) { page.backend.setCardProfile(cardName, v); }
                    }
                }
            }
        }
    }

    // ── POWER & BATTERY ───────────────────────────────────────────────────
    ColumnLayout {
        visible: page.showSection("power")
        Layout.fillWidth: true
        spacing: 10

        Text { text: "Power & Battery"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

        SectionCard {
            visible: page.backend.hasBattery
            Text { text: "Battery Telemetry"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
            InfoRow { k: "Charge"; v: page.backend.batPct + "%" + (page.backend.batCharging ? " (Charging)" : " (Discharging)") }
            InfoRow {
                k: page.backend.batCharging ? "Time to Full" : "Remaining"
                v: page.backend.fmtDuration(page.backend.batCharging ? (page.backend.batDev ? page.backend.batDev.timeToFull : 0) : (page.backend.batDev ? page.backend.batDev.timeToEmpty : 0)) || "Calculating..."
            }
            InfoRow { k: "Power Draw"; v: (page.backend.batDev && page.backend.batDev.changeRate ? Math.abs(page.backend.batDev.changeRate).toFixed(2) + " W" : "-") }
            InfoRow { k: "Battery Health"; v: (page.backend.batDev && page.backend.batDev.healthPercentage > 0 ? page.backend.batDev.healthPercentage.toFixed(1) + "%" : "-") }
        }

        SectionCard {
            Text { text: "Power Mode (tuned-ppd)"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: {
                        const l = [
                            { profile: PowerProfile.PowerSaver, label: "Power Saver", icon: "󰌪" },
                            { profile: PowerProfile.Balanced, label: "Balanced", icon: "󰾅" }
                        ];
                        if (PowerProfiles.hasPerformanceProfile) l.push({ profile: PowerProfile.Performance, label: "Performance", icon: "󰓅" });
                        return l;
                    }
                    Rectangle {
                        required property var modelData
                        readonly property bool active: PowerProfiles.profile === modelData.profile
                        Layout.fillWidth: true; Layout.preferredHeight: 38; radius: Math.max(6, Theme.radius - 3)
                        color: active ? Theme.accent : (ppHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                        border.width: 1; border.color: active ? Theme.accent : Theme.rim
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: modelData.icon; color: active ? Theme.accentFg : Theme.muted; font.family: Theme.fontMono; font.pixelSize: 14 }
                            Text { text: modelData.label; color: active ? Theme.accentFg : Theme.text; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }
                        }
                        HoverHandler { id: ppHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: PowerProfiles.profile = modelData.profile }
                    }
                }
            }
            ToggleRow {
                title: "Keep Awake (Pause hypridle)"
                subtitle: "Prevent idle screen dim, auto-lock, and suspend"
                checked: page.backend.shell.keepAwakeOn
                onToggled: page.backend.toggleKeepAwake()
            }
            ToggleRow {
                title: "Eco Visuals"
                subtitle: "Turn off blur, shadows and glow to lower iGPU power draw"
                checked: page.backend.shell.ecoModeOn
                onToggled: page.backend.toggleEcoMode()
            }
        }

        SettingExpander {
            id: idleExp
            property int dSec: page.backend.idleDimSec
            property int lSec: page.backend.idleLockSec
            property int oSec: page.backend.idleDpmsSec
            property int sSec: page.backend.idleSuspendSec
            icon: "󰒲"
            title: "Screen & Sleep Timeouts (hypridle)"
            subtitle: "Dim " + Math.round(page.backend.idleDimSec / 60) + "m · Lock " + Math.round(page.backend.idleLockSec / 60) + "m · Screen Off " + Math.round(page.backend.idleDpmsSec / 60) + "m · Suspend " + Math.round(page.backend.idleSuspendSec / 60) + "m"

            PillSelector {
                label: "Dim Screen"
                currentValue: idleExp.dSec
                options: [ {value:0,label:"Never"}, {value:120,label:"2m"}, {value:240,label:"4m"}, {value:300,label:"5m"}, {value:600,label:"10m"} ]
                onPicked: function(v) { idleExp.dSec = v; }
            }
            PillSelector {
                label: "Auto Lock"
                currentValue: idleExp.lSec
                options: [ {value:0,label:"Never"}, {value:180,label:"3m"}, {value:300,label:"5m"}, {value:600,label:"10m"}, {value:900,label:"15m"} ]
                onPicked: function(v) { idleExp.lSec = v; }
            }
            PillSelector {
                label: "Turn Off Screen"
                currentValue: idleExp.oSec
                options: [ {value:0,label:"Never"}, {value:240,label:"4m"}, {value:360,label:"6m"}, {value:600,label:"10m"}, {value:1200,label:"20m"} ]
                onPicked: function(v) { idleExp.oSec = v; }
            }
            PillSelector {
                label: "Sleep / Suspend"
                currentValue: idleExp.sSec
                options: [ {value:0,label:"Never"}, {value:600,label:"10m"}, {value:900,label:"15m"}, {value:1800,label:"30m"}, {value:3600,label:"60m"} ]
                onPicked: function(v) { idleExp.sSec = v; }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                ActionButton {
                    icon: "󰆓"
                    text: "Save Idle Timeouts"
                    primary: true
                    onClicked: page.backend.saveIdleConfig(idleExp.dSec, idleExp.lSec, idleExp.oSec, idleExp.sSec)
                }
            }
        }
    }

    // ── STORAGE ───────────────────────────────────────────────────────────
    ColumnLayout {
        visible: page.showSection("storage")
        Layout.fillWidth: true
        spacing: 10

        Text { text: "Storage & Cleanup"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

        SectionCard {
            Repeater {
                model: page.backend.storageMounts
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: modelData.mount + "  (" + modelData.fs + ")"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 11; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text { text: modelData.used + " / " + modelData.size + "  (" + modelData.avail + " free)"; color: Theme.muted; font.family: Theme.fontMono; font.pixelSize: 10 }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 6; radius: 3; color: Theme.trackBg
                        Rectangle {
                            width: Math.max(4, parent.width * Math.min(1, (modelData.pct || 0) / 100.0))
                            height: parent.height; radius: 3
                            color: (modelData.pct || 0) >= 85 ? Theme.crit : Theme.accent
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                InfoRow { k: "Thumbnail Cache"; v: page.backend.thumbCacheStr; Layout.fillWidth: true }
                ActionButton { text: "Clear Thumbnails"; icon: "󰃢"; onClicked: page.backend.cleanThumbnails() }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                InfoRow { k: "User Trash"; v: page.backend.trashSizeStr; Layout.fillWidth: true }
                ActionButton { text: "Empty Trash"; icon: "󰆴"; danger: true; onClicked: page.backend.emptyTrash() }
            }
        }
    }

    // ── ABOUT ─────────────────────────────────────────────────────────────
    ColumnLayout {
        visible: page.showSection("about")
        Layout.fillWidth: true
        spacing: 10

        Text { text: "About This System"; color: Theme.accent; font.family: Theme.fontSans; font.pixelSize: 12; font.weight: Font.DemiBold }

        SectionCard {
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Image {
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    sourceSize: Qt.size(76, 76)
                    smooth: true
                    source: "file://" + Quickshell.env("HOME") + "/.local/share/icons/hicolor/scalable/apps/mondlicht.svg"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: "Mondlicht Desktop Suite"; color: Theme.text; font.family: Theme.fontSans; font.pixelSize: 13; font.weight: Font.Bold }
                    Text { text: Theme.themeName + " Edition · Hyprland + Quickshell"; color: Theme.muted; font.family: Theme.fontSans; font.pixelSize: 10 }
                }
            }
            InfoRow { k: "Device Name"; v: page.backend.hostName }
            InfoRow { k: "OS / Kernel"; v: "Arch Linux · " + page.backend.kernelVer }
            InfoRow { k: "Compositor"; v: page.backend.hyprVer }
            InfoRow { k: "Processor"; v: page.backend.cpuName }
            InfoRow { k: "Graphics"; v: page.backend.gpuName }
            InfoRow { k: "Memory"; v: page.backend.memTotal }
            InfoRow { k: "Root Disk"; v: page.backend.diskInfo }
            InfoRow { k: "Uptime"; v: page.backend.uptimeStr }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                ActionButton {
                    icon: "󰆏"
                    text: "Copy System Specs"
                    onClicked: {
                        const txt = "Host: " + page.backend.hostName + "\nOS: Arch Linux " + page.backend.kernelVer + "\nWM: " + page.backend.hyprVer + "\nCPU: " + page.backend.cpuName + "\nGPU: " + page.backend.gpuName + "\nMemory: " + page.backend.memTotal + "\nDisk: " + page.backend.diskInfo;
                        Quickshell.execDetached(["wl-copy", txt]);
                        page.backend.sysStatusMsg = "Copied specs to clipboard";
                    }
                }
            }
        }
    }
}
