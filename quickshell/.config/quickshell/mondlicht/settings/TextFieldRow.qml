import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: field
    property string label: ""
    property string placeholder: ""
    property alias text: input.text
    property bool password: false
    property bool showEye: false
    property bool revealed: false
    signal accepted()

    Layout.fillWidth: true
    Layout.minimumHeight: 34
    spacing: 10

    Text {
        visible: field.label.length > 0
        text: field.label
        color: Theme.muted
        font.family: Theme.fontSans
        font.pixelSize: 11
        Layout.preferredWidth: 112
        Layout.alignment: Qt.AlignVCenter
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: Math.max(6, Theme.radius - 3)
        color: input.activeFocus ? Theme.voidBg : Theme.surfaceSoft
        border.width: 1
        border.color: input.activeFocus ? Theme.accent : (tfHov.hovered ? Theme.accent : Theme.rim)
        Behavior on border.color { ColorAnimation { duration: 120 } }

        HoverHandler { id: tfHov }

        TextInput {
            id: input
            anchors { fill: parent; leftMargin: 10; rightMargin: field.showEye ? 30 : 10 }
            verticalAlignment: TextInput.AlignVCenter
            echoMode: (field.password && !field.revealed) ? TextInput.Password : TextInput.Normal
            color: Theme.text
            selectionColor: Theme.accent
            font.family: Theme.fontSans
            font.pixelSize: 11
            clip: true
            Keys.onReturnPressed: field.accepted()

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: input.text.length === 0 && field.placeholder.length > 0
                text: field.placeholder
                color: Theme.muted
                font.family: Theme.fontSans
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Text {
            visible: field.showEye
            anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
            text: field.revealed ? "󰈈" : "󰈉"
            color: Theme.muted
            font.family: Theme.fontMono
            font.pixelSize: 14
            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: field.revealed = !field.revealed
            }
        }
    }
}
