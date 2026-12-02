import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: exp
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string badge: ""
    property bool badgeActive: false
    property bool expanded: false
    default property alias drawerContent: drawerCol.data

    Layout.fillWidth: true
    implicitHeight: headerItem.height + (exp.expanded ? drawerCol.implicitHeight + 21 : 0) + 24
    radius: Theme.radius
    color: exp.expanded ? Theme.elevatedBg : (expHov.hovered ? Theme.elevatedBg : Theme.glassBg)
    border.width: 1
    border.color: exp.expanded ? Theme.accent : Theme.rim
    clip: true
    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 140 } }
    Behavior on border.color { ColorAnimation { duration: 140 } }

    ColumnLayout {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 10

        Item {
            id: headerItem
            Layout.fillWidth: true
            height: 38

            RowLayout {
                id: headerRow
                anchors.fill: parent
                spacing: 10

                Text {
                    visible: exp.icon.length > 0
                    text: exp.icon
                    color: exp.badgeActive || exp.expanded ? Theme.accent : Theme.text
                    font.family: Theme.fontMono
                    font.pixelSize: 17
                    Layout.preferredWidth: 22
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignVCenter
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1
                    Text {
                        text: exp.title
                        color: Theme.text
                        font.family: Theme.fontSans
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        visible: exp.subtitle.length > 0
                        text: exp.subtitle
                        color: Theme.muted
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                Rectangle {
                    visible: exp.badge.length > 0
                    radius: Math.max(5, Theme.radius - 5)
                    color: exp.badgeActive ? Theme.okSoft : Theme.subtleBg
                    border.width: 1
                    border.color: exp.badgeActive ? Theme.ok : Theme.rim
                    implicitWidth: badgeTxt.implicitWidth + 14
                    implicitHeight: 22
                    Layout.alignment: Qt.AlignVCenter
                    Text {
                        id: badgeTxt
                        anchors.centerIn: parent
                        text: exp.badge
                        color: exp.badgeActive ? Theme.ok : Theme.muted
                        font.family: Theme.fontSans
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    text: exp.expanded ? "󰅃" : "󰅀"
                    color: expHov.hovered ? Theme.text : Theme.muted
                    font.family: Theme.fontMono
                    font.pixelSize: 16
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: exp.expanded = !exp.expanded
            }
        }

        Rectangle {
            visible: exp.expanded
            Layout.fillWidth: true
            height: 1
            color: Theme.rim
        }

        ColumnLayout {
            id: drawerCol
            visible: exp.expanded
            Layout.fillWidth: true
            spacing: 10
        }
    }

    HoverHandler { id: expHov }
}
