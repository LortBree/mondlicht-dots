import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: row
    property string title: ""
    property string subtitle: ""
    property bool checked: false
    signal toggled(bool nextVal)

    Layout.fillWidth: true
    Layout.minimumHeight: 34
    spacing: 12

    ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 2
        Text {
            text: row.title
            color: Theme.text
            font.family: Theme.fontSans
            font.pixelSize: 12
            font.weight: Font.Medium
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Text {
            visible: row.subtitle.length > 0
            text: row.subtitle
            color: Theme.muted
            font.family: Theme.fontSans
            font.pixelSize: 10
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    Rectangle {
        Layout.preferredWidth: 42
        Layout.preferredHeight: 22
        Layout.alignment: Qt.AlignVCenter
        radius: 11
        color: row.checked ? Theme.accent : Theme.trackBg
        border.width: 1
        border.color: row.checked ? Theme.accent : (togHov.hovered ? Theme.accent : Theme.rim)
        Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }

        Rectangle {
            x: row.checked ? 22 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 16; height: 16; radius: 8
            color: row.checked ? Theme.accentFg : Theme.text
            Behavior on x { SpringAnimation { spring: 4.5; damping: 0.34 } }
        }

        HoverHandler { id: togHov; cursorShape: Qt.PointingHandCursor }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: row.toggled(!row.checked)
        }
    }
}
