import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

PanelWindow {
    id: win
    required property var shell

    anchors {
        top: true
    }
    margins {
        top: 0
    }

    property bool activeHover: false
    readonly property bool hiddenByDrawer: win.shell.clockOpen && win.screen === win.shell.targetScreen
    readonly property bool focusActive: Boolean(win.shell && win.shell.focusRunning)
    readonly property int focusSeconds: Number(win.shell && win.shell.focusSecs !== undefined ? win.shell.focusSecs : (win.shell && win.shell.focusRemaining ? win.shell.focusRemaining : 0))
    readonly property bool revealed: !hiddenByDrawer && (!ShellConfig.autoHideTop || activeHover || win.screen === win.shell.ambientScreen || ((win.shell.recordingOn || focusActive) && win.screen === win.shell.focusedScreen))

    function fmtRec(sec) {
        const sTotal = Math.max(0, Math.floor(sec || 0));
        const m = Math.floor(sTotal / 60);
        const s = sTotal % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    // Fixed Wayland layer-surface size eliminates buffer reallocation stutter during pill morphs
    implicitWidth: 520
    implicitHeight: 54
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "obsidian-shell"

    mask: Region {
        item: win.revealed ? pillHit : edgeSensor
    }

    property string timeText: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateText: Qt.formatDateTime(new Date(), "ddd, d MMM")

    readonly property bool mediaPlaying: {
        const list = Mpris.players.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].playbackState === MprisPlaybackState.Playing) return true;
        }
        return false;
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            const now = new Date();
            win.timeText = Qt.formatDateTime(now, "HH:mm");
            win.dateText = Qt.formatDateTime(now, "ddd, d MMM");
        }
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
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            width: 240
            height: 6
        }

        Item {
            id: pillHit
            x: pill.x
            y: 0
            width: pill.width
            height: 50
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
            id: pill
            anchors {
                top: parent.top
                topMargin: 8
                horizontalCenter: parent.horizontalCenter
            }
            clip: true
            width: Math.max(196, contentRow.implicitWidth + 30)
            height: 38
            radius: Math.min(20, ShellConfig.cornerRadius + 3)
            color: capHover.hovered ? Theme.elevatedBg : Theme.voidBg
            border.width: 1
            border.color: win.shell.recordingOn ? Theme.crit : Theme.rim
            opacity: win.revealed ? 1.0 : 0.0

            transform: Translate {
                y: win.revealed ? 0 : -54
                Behavior on y { SpringAnimation { spring: 3.6; damping: 0.28 } }
            }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 160 } }
            Behavior on width { SpringAnimation { spring: 3.6; damping: 0.28 } }
            Behavior on border.color { enabled: !Theme.transitioning; ColorAnimation { duration: 240 } }

            // Inner top-edge specular sheen
            Rectangle {
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    margins: 1
                }
                height: 12
                radius: Math.max(4, pill.radius - 1)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.sheen }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            // Synchronized optical glass shimmer wave on theme change
            Rectangle {
                id: capShimmer
                anchors { top: parent.top; bottom: parent.bottom; margins: 1 }
                width: 96
                x: -width
                visible: opacity > 0.01
                opacity: 0.0
                radius: Math.max(4, pill.radius - 1)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.26) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
                Connections {
                    target: Theme
                    function onThemePulseIdChanged() { capShimmerAnim.restart(); }
                }
                ParallelAnimation {
                    id: capShimmerAnim
                    NumberAnimation { target: capShimmer; property: "x"; from: -96; to: pill.width + 20; duration: 460; easing.type: Easing.OutCubic }
                    SequentialAnimation {
                        NumberAnimation { target: capShimmer; property: "opacity"; from: 0.0; to: 1.0; duration: 140; easing.type: Easing.OutQuad }
                        NumberAnimation { target: capShimmer; property: "opacity"; from: 1.0; to: 0.0; duration: 320; easing.type: Easing.InCubic }
                    }
                }
            }

            HoverHandler {
                id: capHover
                cursorShape: Qt.PointingHandCursor
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: win.shell.openOnly("clock", win.screen)
            }

            Row {
                id: contentRow
                anchors.centerIn: parent
                spacing: 0

                // Slot 1: Animated REC badge
                Item {
                    id: recSlot
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    height: 24
                    width: win.shell.recordingOn ? (recBadge.width + 10) : 0
                    visible: width > 0.5
                    Behavior on width { SpringAnimation { spring: 3.6; damping: 0.28 } }

                    Rectangle {
                        id: recBadge
                        anchors.verticalCenter: parent.verticalCenter
                        x: 0
                        width: recRow.implicitWidth + 14
                        height: 24
                        radius: Math.min(12, ShellConfig.cornerRadius)
                        color: recBadgeHov.hovered ? Theme.crit : Theme.dangerSoft
                        border.width: 1
                        border.color: Theme.crit
                        opacity: win.shell.recordingOn ? 1.0 : 0.0

                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 140 } }

                        Row {
                            id: recRow
                            anchors.centerIn: parent
                            spacing: 6

                            Item {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 10
                                height: 10

                                Rectangle {
                                    id: pulseRing
                                    anchors.centerIn: parent
                                    width: 7
                                    height: 7
                                    radius: 4
                                    color: "transparent"
                                    border.width: 1.5
                                    border.color: recBadgeHov.hovered ? Theme.accentFg : Theme.crit
                                    opacity: 0.0
                                    scale: 0.7

                                    ParallelAnimation {
                                        running: win.revealed && win.shell.recordingOn
                                        loops: Animation.Infinite
                                        NumberAnimation { target: pulseRing; property: "scale"; from: 0.7; to: 1.85; duration: 1300; easing.type: Easing.OutCubic }
                                        NumberAnimation { target: pulseRing; property: "opacity"; from: 0.7; to: 0.0; duration: 1300; easing.type: Easing.OutCubic }
                                    }
                                }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 6
                                    height: 6
                                    radius: 3
                                    color: recBadgeHov.hovered ? Theme.accentFg : Theme.crit
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "REC " + win.fmtRec(win.shell.recordingSecs)
                                color: recBadgeHov.hovered ? Theme.accentFg : Theme.crit
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }

                        HoverHandler { id: recBadgeHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/screen-record", "stop"])
                        }
                    }
                }

                // Slot 2: Live Focus Timer Pill
                Item {
                    id: focusSlot
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    height: 24
                    width: win.focusActive ? (focusBadge.width + 10) : 0
                    visible: width > 0.5
                    Behavior on width { SpringAnimation { spring: 3.6; damping: 0.28 } }

                    Rectangle {
                        id: focusBadge
                        anchors.verticalCenter: parent.verticalCenter
                        x: 0
                        width: focusText.implicitWidth + 14
                        height: 24
                        radius: Math.min(12, ShellConfig.cornerRadius)
                        color: focusHov.hovered ? Theme.elevatedBg : Theme.accentSoft
                        border.width: 1
                        border.color: Theme.accent
                        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 140 } }

                        Text {
                            id: focusText
                            anchors.centerIn: parent
                            text: "󰔛 " + win.fmtRec(win.focusSeconds)
                            color: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        HoverHandler { id: focusHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (typeof win.shell.toggleStudio === "function") win.shell.toggleStudio();
                                else win.shell.openOnly("studio");
                            }
                        }
                    }
                }

                // Slot 3: Animated 4-bar Media Equalizer
                Item {
                    id: mediaSlot
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    height: 14
                    width: win.mediaPlaying ? 22 : 0
                    visible: width > 0.5
                    Behavior on width { SpringAnimation { spring: 3.6; damping: 0.28 } }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 0
                        spacing: 2

                        Repeater {
                            model: [
                                { lo: 4, hi: 12, dur: 460 },
                                { lo: 6, hi: 14, dur: 380 },
                                { lo: 3, hi: 11, dur: 520 },
                                { lo: 5, hi: 13, dur: 410 }
                            ]
                            Rectangle {
                                required property var modelData
                                anchors.bottom: parent.bottom
                                width: 2
                                height: modelData.lo
                                radius: 1
                                color: Theme.accent

                                SequentialAnimation on height {
                                    running: win.revealed && win.mediaPlaying
                                    loops: Animation.Infinite
                                    NumberAnimation { to: modelData.hi; duration: modelData.dur; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: modelData.lo; duration: modelData.dur; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }
                }

                // Eclipse Phase Glyph
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Theme.isLight ? "☀" : "◐"
                    color: Theme.accent
                    font.family: Theme.fontMono
                    font.pixelSize: 12
                }

                Item { width: 8; height: 1 }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.timeText
                    color: Theme.text
                    font.family: Theme.fontSans
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    font.letterSpacing: 0.4
                }

                Item { width: 10; height: 1 }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 14
                    color: Theme.rim
                }

                Item { width: 10; height: 1 }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.dateText
                    color: Theme.muted
                    font.family: Theme.fontSans
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }
        }
    }
}
