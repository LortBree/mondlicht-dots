import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: btn
    property string icon: ""
    property string text: ""
    property bool primary: false
    property bool danger: false
    property bool active: false
    signal clicked()

    implicitWidth: row.implicitWidth + 22
    implicitHeight: 32
    radius: Math.max(6, Theme.radius - 3)
    color: {
        if (btn.primary || btn.active) return btnHov.hovered ? Theme.secondary : Theme.accent;
        if (btn.danger) return btnHov.hovered ? Qt.rgba(Theme.crit.r, Theme.crit.g, Theme.crit.b, 0.28) : Theme.dangerSoft;
        return btnHov.hovered ? Theme.elevatedBg : Theme.surfaceSoft;
    }
    border.width: 1
    border.color: {
        if (btn.primary || btn.active) return Theme.accent;
        if (btn.danger) return Theme.crit;
        return btnHov.hovered ? Theme.accent : Theme.rim;
    }
    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: 120 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Text {
            visible: btn.icon.length > 0
            text: btn.icon
            color: (btn.primary || btn.active) ? Theme.accentFg : (btn.danger ? Theme.crit : Theme.accent)
            font.family: Theme.fontMono
            font.pixelSize: 13
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: btn.text
            color: (btn.primary || btn.active) ? Theme.accentFg : (btn.danger ? Theme.crit : Theme.text)
            font.family: Theme.fontSans
            font.pixelSize: 11
            font.weight: Font.DemiBold
            Layout.alignment: Qt.AlignVCenter
        }
    }

    HoverHandler { id: btnHov; cursorShape: Qt.PointingHandCursor }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
