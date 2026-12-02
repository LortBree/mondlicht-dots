import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: root
    property string k: ""
    property string v: ""
    Layout.fillWidth: true
    Layout.minimumHeight: 24
    spacing: 12

    Text {
        text: root.k
        color: Theme.muted
        font.family: Theme.fontSans
        font.pixelSize: 11
        Layout.preferredWidth: 148
        Layout.alignment: Qt.AlignVCenter
    }
    Text {
        text: root.v
        color: Theme.text
        font.family: Theme.fontSans
        font.pixelSize: 11
        font.weight: Font.Medium
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
    }
}
