import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: win
    required property var shell

    anchors {
        left: true
    }
    margins {
        left: 0
    }

    property bool activeHover: false
    readonly property bool revealed: !ShellConfig.autoHideLeft || activeHover || (win.shell.overviewOpen && win.screen === win.shell.targetScreen)

    // Fixed window dimensions + un-animated Region mask eliminates resize buffer churn
    implicitWidth: 64
    implicitHeight: 520
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "obsidian-shell"

    mask: Region {
        item: win.revealed ? railHit : edgeSensor
    }

    function normalWorkspaces() {
        return Hyprland.workspaces.values
            .filter(ws => ws.id > 0)
            .sort((a, b) => a.id - b.id);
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
                left: parent.left
                verticalCenter: parent.verticalCenter
            }
            width: 6
            height: 240
        }

        Item {
            id: railHit
            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
            }
            width: 64
            height: Math.max(120, col.implicitHeight + 36)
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
                left: parent.left
                leftMargin: 10
                verticalCenter: parent.verticalCenter
            }
            implicitWidth: 44
            implicitHeight: col.implicitHeight + 20
            radius: Math.min(20, ShellConfig.cornerRadius + 3)
            color: Theme.voidBg
            border.width: 1
            border.color: Theme.rim
            opacity: win.revealed ? 1.0 : 0.0

            transform: Translate {
                x: win.revealed ? 0 : -60
                Behavior on x { SpringAnimation { spring: 3.6; damping: 0.28 } }
            }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on implicitHeight { SpringAnimation { spring: 3.6; damping: 0.28 } }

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

                // Activities / Overview trigger
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 30
                    height: 30
                    radius: Math.min(12, ShellConfig.cornerRadius)
                    color: win.shell.overviewOpen ? Theme.accent : (actHover.hovered ? Theme.elevatedBg : "transparent")
                    border.width: actHover.hovered && !win.shell.overviewOpen ? 1 : 0
                    border.color: Theme.rim
                    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 140 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰀻"
                        color: win.shell.overviewOpen ? Theme.accentFg : Theme.text
                        font.family: Theme.fontMono
                        font.pixelSize: 16
                    }

                    HoverHandler { id: actHover; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.shell.openOnly("overview", win.screen)
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 20
                    height: 1
                    color: Theme.rim
                }

                // Orbital Constellation vertical track + workspace nodes
                Item {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 32
                    implicitHeight: wsCol.implicitHeight

                    Rectangle {
                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            topMargin: 8
                            bottomMargin: 8
                            horizontalCenter: parent.horizontalCenter
                        }
                        width: 1
                        color: Theme.rim
                    }

                    ColumnLayout {
                        id: wsCol
                        anchors.centerIn: parent
                        spacing: 8

                        Repeater {
                            model: win.normalWorkspaces()

                            Item {
                                required property var modelData
                                readonly property bool isFocused: modelData.focused
                                Layout.alignment: Qt.AlignHCenter
                                width: 32
                                implicitHeight: isFocused ? 36 : 24

                                Behavior on implicitHeight { SpringAnimation { spring: 3.6; damping: 0.28 } }

                                // Soft orbital eclipse halo for active workspace
                                Rectangle {
                                    anchors.centerIn: parent
                                    visible: isFocused
                                    width: 32
                                    height: parent.height
                                    radius: Math.min(13, ShellConfig.cornerRadius + 1)
                                    color: Theme.accentSoft
                                }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: isFocused ? 26 : 24
                                    height: isFocused ? 32 : 24
                                    radius: Math.min(11, ShellConfig.cornerRadius)
                                    color: isFocused ? Theme.accent : (wsHover.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                                    border.width: isFocused ? 0 : 1
                                    border.color: wsHover.hovered ? Theme.accent : Theme.rim

                                    Behavior on height { SpringAnimation { spring: 3.6; damping: 0.28 } }
                                    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 150 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.id
                                        color: isFocused ? Theme.accentFg : (wsHover.hovered ? Theme.text : Theme.muted)
                                        font.family: Theme.fontSans
                                        font.pixelSize: 12
                                        font.weight: isFocused ? Font.Bold : Font.Medium
                                    }

                                    HoverHandler { id: wsHover; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Hyprland.dispatch('hl.dsp.focus({ workspace = ' + modelData.id + ' })')
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 28
                    height: 28
                    radius: Math.min(11, ShellConfig.cornerRadius)
                    color: addHover.hovered ? Theme.elevatedBg : "transparent"
                    border.width: addHover.hovered ? 1 : 0
                    border.color: Theme.rim
                    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 140 } }

                    Text {
                        anchors.centerIn: parent
                        text: "+"
                        color: addHover.hovered ? Theme.accent : Theme.muted
                        font.family: Theme.fontSans
                        font.pixelSize: 16
                    }

                    HoverHandler { id: addHover; cursorShape: Qt.PointingHandCursor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Hyprland.dispatch('hl.dsp.focus({ workspace = "empty" })')
                    }
                }
            }

            WheelHandler {
                onWheel: function(event) {
                    if (event.angleDelta.y > 0) Hyprland.dispatch('hl.dsp.focus({ workspace = "e-1" })');
                    else if (event.angleDelta.y < 0) Hyprland.dispatch('hl.dsp.focus({ workspace = "e+1" })');
                }
            }
        }
    }
}
