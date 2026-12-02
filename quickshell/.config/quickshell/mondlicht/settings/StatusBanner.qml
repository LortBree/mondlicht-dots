import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: banner
    property string text: ""
    property bool error: false
    visible: text.length > 0
    Layout.fillWidth: true
    implicitHeight: Math.max(34, msg.implicitHeight + 12)
    radius: Math.max(6, Theme.radius - 3)
    color: banner.error ? Theme.dangerSoft : Theme.accentSoft
    border.width: 1
    border.color: banner.error ? Theme.crit : Theme.accent

    Text {
        id: msg
        anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 6; bottomMargin: 6 }
        verticalAlignment: Text.AlignVCenter
        text: banner.text
        color: banner.error ? Theme.crit : Theme.text
        font.family: Theme.fontSans
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }
}
