import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: slider
    property string icon: ""
    property string label: ""
    property string valueText: ""
    property real minVal: 0
    property real maxVal: 100
    property real value: 50
    signal moved(real val)
    signal iconClicked()

    Layout.fillWidth: true
    Layout.minimumHeight: 32
    spacing: 10

    Text {
        visible: slider.icon.length > 0
        text: slider.icon
        color: icoHov.hovered ? Theme.accent : Theme.text
        font.family: Theme.fontMono
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        Layout.preferredWidth: 20
        Layout.alignment: Qt.AlignVCenter
        HoverHandler { id: icoHov; cursorShape: Qt.PointingHandCursor }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: slider.iconClicked()
        }
    }

    Text {
        visible: slider.label.length > 0
        text: slider.label
        color: Theme.text
        font.family: Theme.fontSans
        font.pixelSize: 12
        font.weight: Font.Medium
        Layout.preferredWidth: slider.icon.length > 0 ? 124 : 154
        Layout.alignment: Qt.AlignVCenter
        elide: Text.ElideRight
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 22
        Layout.alignment: Qt.AlignVCenter
        readonly property real ratio: Math.max(0, Math.min(1, (slider.value - slider.minVal) / Math.max(0.0001, slider.maxVal - slider.minVal)))

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 6; radius: 3
            color: Theme.trackBg
            Rectangle {
                width: Math.max(6, parent.width * parent.parent.ratio)
                height: parent.height; radius: 3
                color: Theme.accent
            }
        }
        Rectangle {
            x: Math.max(0, Math.min(parent.width - width, parent.width * parent.ratio - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: trkHov.hovered ? 16 : 14
            height: width
            radius: width / 2
            color: Theme.elevatedBg
            border.width: 2; border.color: Theme.accent
            Behavior on width { NumberAnimation { duration: 100 } }
        }
        HoverHandler { id: trkHov; cursorShape: Qt.PointingHandCursor }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function emitRatio(mx) {
                const r = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                slider.moved(slider.minVal + r * (slider.maxVal - slider.minVal));
            }
            onPressed: function(m) { emitRatio(m.x); }
            onPositionChanged: function(m) { if (pressed) emitRatio(m.x); }
        }
    }

    Text {
        text: slider.valueText
        color: Theme.muted
        font.family: Theme.fontMono
        font.pixelSize: 11
        Layout.preferredWidth: 54
        Layout.alignment: Qt.AlignVCenter
        horizontalAlignment: Text.AlignRight
    }
}
