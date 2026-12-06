import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

Scope {
    id: root
    required property var shell

    function extractPath(summaryText, bodyText) {
        const txt = (summaryText || "") + "\n" + (bodyText || "");
        const m = txt.match(/(\/(?:home|tmp|var|mnt|media)\/[^\s'"]+)/);
        return m ? m[1] : "";
    }

    function isScreenshotNotif(app, path) {
        return (app || "") === "Screenshot" && /\.(png|jpe?g|webp)$/i.test(path);
    }

    function parseActions(actionsJson) {
        try {
            const parsed = JSON.parse(actionsJson || "[]");
            return Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            return [];
        }
    }

    function openInSatty(path) {
        if (!path) return;
        Quickshell.execDetached(["satty", "--filename", path, "--output-filename", path, "--copy-command", "wl-copy"]);
    }

    // 1. Floating Top-Right Toasts (LazyLoader drops surface when hidden)
    LazyLoader {
        active: root.shell.toastModel.count > 0 && !root.shell.notifOpen
        PanelWindow {
            id: toastWin
        anchors {
            top: true
            right: true
        }
        margins {
            top: 14
            right: 18
        }

        visible: root.shell.toastModel.count > 0 && !root.shell.notifOpen
        implicitWidth: 348
        implicitHeight: Math.max(10, toastCol.implicitHeight)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "obsidian-popover"

        ColumnLayout {
            id: toastCol
            width: parent.width
            spacing: 8

            Repeater {
                model: root.shell.toastModel
                Rectangle {
                    id: toastCard
                    required property string toastKey
                    required property string appName
                    required property string summary
                    required property string body
                    required property string actionsJson
                    readonly property var toastActions: root.parseActions(toastCard.actionsJson)
                    readonly property string detectedPath: root.extractPath(toastCard.summary, toastCard.body)
                    readonly property bool isScreenshot: root.isScreenshotNotif(toastCard.appName, detectedPath)
                    Layout.fillWidth: true
                    implicitHeight: toastInner.implicitHeight + 22
                    radius: 12
                    color: Theme.voidBg
                    border.width: 1
                    border.color: toastCard.isScreenshot ? Theme.accent : Theme.rim

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (toastCard.isScreenshot) {
                                root.openInSatty(toastCard.detectedPath);
                            }
                            root.shell.removeToast(toastCard.toastKey);
                        }
                    }

                    ColumnLayout {
                        id: toastInner
                        anchors {
                            left: parent.left
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                            margins: 12
                        }
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: toastCard.appName || "Notification"
                                color: Theme.accent
                                font.family: Theme.fontSans
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                Layout.fillWidth: true
                            }
                            Rectangle {
                                width: 20; height: 20; radius: 6
                                color: xHov.hovered ? Theme.elevatedBg : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "✕"
                                    color: Theme.muted
                                    font.pixelSize: 10
                                }
                                HoverHandler { id: xHov; cursorShape: Qt.PointingHandCursor }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function(m) {
                                        m.accepted = true;
                                        root.shell.removeToast(toastCard.toastKey);
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: toastCard.summary || ""
                            color: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        // Rounded screenshot thumbnail preview when captured
                        Rectangle {
                            visible: toastCard.isScreenshot
                            Layout.fillWidth: true
                            Layout.preferredHeight: 110
                            radius: 8
                            clip: true
                            color: Theme.surfaceSoft
                            border.width: 1
                            border.color: Theme.rim

                            Image {
                                anchors.fill: parent
                                source: toastCard.isScreenshot ? ("file://" + toastCard.detectedPath) : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                smooth: true
                                cache: false
                            }
                        }

                        Text {
                            visible: toastCard.isScreenshot || (toastCard.body || "").length > 0
                            Layout.fillWidth: true
                            text: toastCard.isScreenshot
                                ? "Copied to clipboard · Click to annotate in Satty"
                                : (toastCard.body || "")
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                        }

                        RowLayout {
                            visible: toastCard.toastActions.length > 0 || toastCard.detectedPath.length > 0
                            Layout.fillWidth: true
                            Layout.topMargin: 3
                            spacing: 6

                            Repeater {
                                model: toastCard.toastActions
                                Rectangle {
                                    required property var modelData
                                    implicitWidth: actTxt.implicitWidth + 16
                                    implicitHeight: 24
                                    radius: 6
                                    color: actHov.hovered ? Theme.accent : Theme.elevatedBg
                                    border.width: 1
                                    border.color: Theme.rim
                                    Text {
                                        id: actTxt
                                        anchors.centerIn: parent
                                        text: modelData.label || "Action"
                                        color: actHov.hovered ? Theme.accentFg : Theme.text
                                        font.family: Theme.fontSans
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                    }
                                    HoverHandler { id: actHov; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.shell.invokeToastAction(toastCard.toastKey, modelData.idx);
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                visible: toastCard.detectedPath.length > 0
                                implicitWidth: openLbl.implicitWidth + 16
                                implicitHeight: 24
                                radius: 6
                                color: openHov.hovered ? Theme.accent : Theme.elevatedBg
                                border.width: 1
                                border.color: Theme.rim
                                Text {
                                    id: openLbl
                                    anchors.centerIn: parent
                                    text: toastCard.isScreenshot ? "Annotate" : "Open"
                                    color: openHov.hovered ? Theme.accentFg : Theme.text
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }
                                HoverHandler { id: openHov; cursorShape: Qt.PointingHandCursor }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (toastCard.isScreenshot) {
                                            root.openInSatty(toastCard.detectedPath);
                                        } else {
                                            Quickshell.execDetached(["xdg-open", toastCard.detectedPath]);
                                        }
                                        root.shell.removeToast(toastCard.toastKey);
                                    }
                                }
                            }

                            Rectangle {
                                visible: toastCard.detectedPath.length > 0
                                implicitWidth: cpyLbl.implicitWidth + 16
                                implicitHeight: 24
                                radius: 6
                                color: cpyHov.hovered ? Theme.accent : Theme.elevatedBg
                                border.width: 1
                                border.color: Theme.rim
                                Text {
                                    id: cpyLbl
                                    anchors.centerIn: parent
                                    text: "Copy Path"
                                    color: cpyHov.hovered ? Theme.accentFg : Theme.text
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }
                                HoverHandler { id: cpyHov; cursorShape: Qt.PointingHandCursor }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["wl-copy", toastCard.detectedPath]);
                                        root.shell.removeToast(toastCard.toastKey);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    }

    // 2. Notification Center Drawer (LazyLoader drops surface when closed)
    LazyLoader {
        active: root.shell.notifOpen
        PanelWindow {
            id: drawerWin

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        visible: root.shell.notifOpen || card.opacity > 0.01
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "obsidian-popover"
        WlrLayershell.keyboardFocus: root.shell.notifOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        MouseArea {
            anchors.fill: parent
            onClicked: root.shell.notifOpen = false
        }

        Rectangle {
            id: card
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
                rightMargin: 70
            }
            width: 364
            height: 470
            radius: 14
            color: Theme.voidBg
            border.width: 1
            border.color: Theme.rim
            opacity: root.shell.notifOpen ? 1.0 : 0.0

            transform: Translate {
                x: root.shell.notifOpen ? 0 : 54
                Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            Keys.onEscapePressed: root.shell.notifOpen = false

            MouseArea {
                anchors.fill: parent
                onClicked: function(m) { m.accepted = true; }
            }

            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
                height: 22
                radius: 13
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.sheen }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                // Header: Title + DND + Clear All
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Notifications"
                        color: Theme.text
                        font.family: Theme.fontSans
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        implicitWidth: dndTxt.implicitWidth + 16
                        implicitHeight: 26
                        radius: 8
                        color: root.shell.dndOn ? Theme.accent : Theme.glassBg
                        border.width: 1
                        border.color: root.shell.dndOn ? Theme.accent : Theme.rim
                        Text {
                            id: dndTxt
                            anchors.centerIn: parent
                            text: root.shell.dndOn ? "󰂛 DND" : "󰂜 DND"
                            color: root.shell.dndOn ? Theme.accentFg : Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.shell.dndOn = !root.shell.dndOn
                        }
                    }

                    Rectangle {
                        visible: root.shell.notifModel.values.length > 0
                        implicitWidth: clrTxt.implicitWidth + 16
                        implicitHeight: 26
                        radius: 8
                        color: clrHov.hovered ? Theme.elevatedBg : Theme.glassBg
                        border.width: 1
                        border.color: Theme.rim
                        Text {
                            id: clrTxt
                            anchors.centerIn: parent
                            text: "Clear"
                            color: Theme.text
                            font.family: Theme.fontSans
                            font.pixelSize: 11
                        }
                        HoverHandler { id: clrHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.shell.clearNotifications()
                        }
                    }
                }

                // Empty state
                Item {
                    visible: root.shell.notifModel.values.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "󰂜"
                            color: Theme.muted
                            font.family: Theme.fontMono
                            font.pixelSize: 32
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "All caught up"
                            color: Theme.muted
                            font.family: Theme.fontSans
                            font.pixelSize: 12
                        }
                    }
                }

                // Notification History List
                ListView {
                    visible: root.shell.notifModel.values.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: root.shell.notifModel

                    delegate: Rectangle {
                        id: histCard
                        required property var modelData
                        readonly property string detectedPath: root.extractPath(modelData.summary, modelData.body)
                        readonly property bool isScreenshot: root.isScreenshotNotif(modelData.appName, detectedPath)
                        width: ListView.view.width
                        implicitHeight: nInner.implicitHeight + 20
                        radius: 10
                        color: histHov.hovered && histCard.isScreenshot ? Theme.elevatedBg : Theme.glassBg
                        border.width: 1
                        border.color: Theme.rim

                        HoverHandler {
                            id: histHov
                            cursorShape: histCard.isScreenshot ? Qt.PointingHandCursor : Qt.ArrowCursor
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: histCard.isScreenshot
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.openInSatty(histCard.detectedPath);
                                root.shell.notifOpen = false;
                            }
                        }

                        ColumnLayout {
                            id: nInner
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                margins: 10
                            }
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: modelData.appName || "App"
                                    color: Theme.accent
                                    font.family: Theme.fontSans
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    Layout.fillWidth: true
                                }
                                Rectangle {
                                    width: 20; height: 20; radius: 6
                                    color: dHov.hovered ? Theme.elevatedBg : "transparent"
                                    Text { anchors.centerIn: parent; text: "✕"; color: Theme.muted; font.pixelSize: 10 }
                                    HoverHandler { id: dHov; cursorShape: Qt.PointingHandCursor }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function(m) {
                                            m.accepted = true;
                                            modelData.dismiss();
                                        }
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.summary || ""
                                color: Theme.text
                                font.family: Theme.fontSans
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                wrapMode: Text.Wrap
                            }

                            Text {
                                visible: histCard.isScreenshot || (modelData.body || "").length > 0
                                Layout.fillWidth: true
                                text: histCard.isScreenshot
                                    ? "Copied to clipboard · Click to annotate in Satty"
                                    : (modelData.body || "")
                                color: Theme.muted
                                font.family: Theme.fontSans
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }
        }
    }
    }
}
