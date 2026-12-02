import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: card
    default property alias cardContent: innerCol.data
    Layout.fillWidth: true
    implicitHeight: innerCol.implicitHeight + 28
    radius: Theme.radius
    color: Theme.glassBg
    border.width: 1
    border.color: Theme.rim
    clip: true

    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
        height: 1
        color: Theme.sheen
    }

    ColumnLayout {
        id: innerCol
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 10
    }
}
