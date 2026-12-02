import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: root
    property string label: ""
    property var options: []   // Array of { value, label } or primitive strings
    property var currentValue: ""
    signal picked(var val)

    Layout.fillWidth: true
    Layout.minimumHeight: 30
    spacing: 8

    Text {
        visible: root.label.length > 0
        text: root.label
        color: Theme.muted
        font.family: Theme.fontSans
        font.pixelSize: 11
        Layout.preferredWidth: 112
        Layout.alignment: Qt.AlignVCenter
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: root.options
            Rectangle {
                required property var modelData
                readonly property var val: (typeof modelData === "object" && modelData !== null) ? modelData.value : modelData
                readonly property string txt: (typeof modelData === "object" && modelData !== null) ? modelData.label : String(modelData)
                readonly property bool active: String(root.currentValue) === String(val)
                width: Math.max(50, lbl.implicitWidth + 18)
                height: 30
                radius: Math.max(6, Theme.radius - 4)
                color: active ? Theme.accent : (pHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft)
                border.width: 1
                border.color: active ? Theme.accent : (pHov.hovered ? Theme.accent : Theme.rim)
                Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }
                Behavior on border.color { ColorAnimation { duration: 120 } }

                Text {
                    id: lbl
                    anchors.centerIn: parent
                    text: txt
                    color: active ? Theme.accentFg : Theme.text
                    font.family: Theme.fontSans
                    font.pixelSize: 11
                    font.weight: active ? Font.DemiBold : Font.Medium
                }
                HoverHandler { id: pHov; cursorShape: Qt.PointingHandCursor }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(val)
                }
            }
        }
    }
}
