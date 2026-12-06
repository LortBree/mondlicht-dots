import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray

PanelWindow {
    id: win
    required property var shell

    anchors {
        right: true
    }
    margins {
        right: 0
    }

    property bool activeHover: false
    readonly property bool revealed: !ShellConfig.autoHideRight || activeHover || ((win.shell.quickSettingsOpen || win.shell.notifOpen || win.shell.overviewOpen) && win.screen === win.shell.targetScreen)

    // Fixed window bounds + un-animated Region mask eliminates resize buffer churn
    implicitWidth: 68
    implicitHeight: 500
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "obsidian-shell"

    mask: Region {
        item: win.revealed ? railHit : edgeSensor
    }

    property bool wifiEnabled: true
    property bool btPowered: true

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property int volPct: sink && sink.audio ? Math.max(0, Math.min(100, Math.round(sink.audio.volume * 100))) : 0
    readonly property int batPct: UPower.displayDevice && UPower.displayDevice.ready ? Math.round(UPower.displayDevice.percentage * 100) : -1
    readonly property bool batCharging: UPower.displayDevice && UPower.displayDevice.state === UPowerDeviceState.Charging

    function isTrayVisible(item) {
        if (!item) return false;
        const id = ((item.id || "") + " " + (item.title || "")).toLowerCase();
        return !id.includes("nm-applet") && !id.includes("networkmanager") && !id.includes("blueman");
    }

    function hasVisibleTray() {
        const vals = SystemTray.items.values;
        for (let i = 0; i < vals.length; i++) {
            if (isTrayVisible(vals[i])) return true;
        }
        return false;
    }

    Process {
        id: stateProc
        command: [Quickshell.env("HOME") + "/.local/bin/mondlicht-helper", "sys", "radio"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("|");
                win.wifiEnabled = (parts[0] === "enabled");
                win.btPowered = (parts[1] === "yes");
            }
        }
    }

    Timer {
        interval: 15000
        running: win.revealed
        repeat: true
        triggeredOnStart: true
        onTriggered: stateProc.running = true
    }

    onRevealedChanged: {
        if (revealed) stateProc.running = true;
    }

    Timer {
        id: hideTimer
        interval: 450
        onTriggered: win.activeHover = false
    }

    Item {
        id: fullArea
        anchors.fill: parent

        Item {
            id: edgeSensor
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            width: 6
            height: 260
        }

        Item {
            id: railHit
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            width: 68
            height: Math.max(160, col.implicitHeight + 36)
        }

        HoverHandler {
            id: rootHover
            onHoveredChanged: {
                if (hovered) {
                    hideTimer.stop();
                    win.activeHover = true;
                } else {
                    hideTimer.restart();
                }
            }
        }

        Rectangle {
            id: rail
            anchors {
                right: parent.right
                rightMargin: 10
                verticalCenter: parent.verticalCenter
            }
            implicitWidth: 50
            implicitHeight: col.implicitHeight + 22
            radius: Math.min(20, ShellConfig.cornerRadius + 3)
            color: Theme.voidBg
            border.width: 1
            border.color: win.shell.quickSettingsOpen || win.shell.notifOpen ? Theme.accent : Theme.rim
            opacity: win.revealed ? 1.0 : 0.0

            transform: Translate {
                x: win.revealed ? 0 : 62
                Behavior on x { SpringAnimation { spring: 3.6; damping: 0.28 } }
            }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on implicitHeight { SpringAnimation { spring: 3.6; damping: 0.28 } }
            Behavior on border.color { ColorAnimation { duration: 180 } }

            // Inner top-edge specular sheen
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 14
                radius: Math.max(4, rail.radius - 1)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.sheen }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            ColumnLayout {
                id: col
                anchors.centerIn: parent
                spacing: 10

                // Telemetry Strip Cluster (Wi-Fi, BT, Volume + gauge, Battery + bar)
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 38
                    implicitHeight: winCluster.implicitHeight + 14
                    radius: Math.min(13, ShellConfig.cornerRadius)
                    color: clusterHover.hovered || win.shell.quickSettingsOpen ? Theme.elevatedBg : "transparent"
                    border.width: clusterHover.hovered || win.shell.quickSettingsOpen ? 1 : 0
                    border.color: Theme.rim
                    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 140 } }

                    ColumnLayout {
                        id: winCluster
                        anchors.centerIn: parent
                        spacing: 11

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: win.wifiEnabled ? "󰖩" : "󰖪"
                            color: win.wifiEnabled ? Theme.text : Theme.muted
                            font.family: Theme.fontMono
                            font.pixelSize: 18
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: win.btPowered ? "󰂯" : "󰂲"
                            color: win.btPowered ? Theme.text : Theme.muted
                            font.family: Theme.fontMono
                            font.pixelSize: 18
                        }

                        // Volume icon synced to audio level
                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            width: 30
                            height: 24

                            Text {
                                anchors.centerIn: parent
                                text: win.muted ? "󰖁" : (win.volPct < 35 ? "󰕿" : (win.volPct < 70 ? "󰖀" : "󰕾"))
                                color: win.muted ? Theme.muted : Theme.text
                                font.family: Theme.fontMono
                                font.pixelSize: 18
                            }

                            WheelHandler {
                                onWheel: function(event) {
                                    const delta = event.angleDelta.y > 0 ? "5%+" : "5%-";
                                    Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", delta]);
                                }
                            }
                        }

                        // Multi-step battery progress icon + percentage
                        ColumnLayout {
                            Layout.alignment: Qt.AlignHCenter
                            visible: win.batPct >= 0
                            spacing: 2

                            readonly property color batCol: win.batCharging
                                ? Theme.ok
                                : (win.batPct <= 15 ? Theme.crit : (win.batPct <= 25 ? Theme.warn : Theme.text))

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: {
                                    const p = win.batPct;
                                    if (win.batCharging) {
                                        return p >= 100 ? "󰂅" : (p > 90 ? "󰂋" : (p > 80 ? "󰂊" : (p > 70 ? "󰢞" : (p > 60 ? "󰂉" : (p > 50 ? "󰢝" : (p > 40 ? "󰂈" : (p > 30 ? "󰂇" : (p > 20 ? "󰂆" : "󰢜"))))))));
                                    }
                                    return p > 90 ? "󰁹" : (p > 80 ? "󰂂" : (p > 70 ? "󰂁" : (p > 60 ? "󰂀" : (p > 50 ? "󰁿" : (p > 40 ? "󰁾" : (p > 30 ? "󰁽" : (p > 20 ? "󰁼" : (p > 10 ? "󰁻" : "󰁺"))))))));
                                }
                                color: parent.batCol
                                font.family: Theme.fontMono
                                font.pixelSize: 18
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: win.batPct + "%"
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    HoverHandler { id: clusterHover; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.shell.openOnly("quickSettings", win.screen)
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 22
                    height: 1
                    color: Theme.rim
                }

                // Notification Center bell with glowing count dot
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 34
                    height: 34
                    radius: Math.min(11, ShellConfig.cornerRadius)
                    color: win.shell.notifOpen ? Theme.elevatedBg : (bellHover.hovered ? Theme.elevatedBg : "transparent")
                    border.width: win.shell.notifOpen || bellHover.hovered ? 1 : 0
                    border.color: win.shell.notifOpen ? Theme.accent : Theme.rim
                    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 140 } }

                    Text {
                        anchors.centerIn: parent
                        text: win.shell.dndOn ? "󰂛" : "󰂜"
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: 18
                    }

                    Rectangle {
                        visible: win.shell.notifModel.values.length > 0 && !win.shell.dndOn
                        anchors { top: parent.top; right: parent.right; margins: 4 }
                        width: 11
                        height: 11
                        radius: 6
                        color: Theme.accentSoft

                        Rectangle {
                            anchors.centerIn: parent
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.secondary
                        }
                    }

                    HoverHandler { id: bellHover; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.shell.openOnly("notif", win.screen)
                    }
                }

                // Filtered System Tray
                Rectangle {
                    visible: win.hasVisibleTray()
                    Layout.alignment: Qt.AlignHCenter
                    width: 22
                    height: 1
                    color: Theme.rim
                }

                Repeater {
                    model: SystemTray.items
                    Item {
                        required property var modelData
                        visible: win.isTrayVisible(modelData)
                        Layout.alignment: Qt.AlignHCenter
                        width: 24
                        height: visible ? 24 : 0
                        Image {
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            sourceSize: Qt.size(18, 18)
                            fillMode: Image.PreserveAspectFit
                            source: modelData.icon
                            smooth: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton) modelData.secondaryActivate();
                                else modelData.activate();
                            }
                        }
                    }
                }
            }
        }
    }
}
