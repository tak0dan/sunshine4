import QtQuick
import Quickshell

Item {
    id: root
    required property var api
    property var saved
    property int offset: 0
    SystemClock { id: now; precision: SystemClock.Hours }
    readonly property date month: new Date(now.date.getFullYear(), now.date.getMonth() + offset, 1)
    readonly property int lead: (month.getDay() + 6) % 7
    readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
    Item {
        id: head
        width: parent.width; height: 24
        Text { anchors.centerIn: parent; text: Qt.formatDate(root.month, "MMMM yyyy"); color: root.api.text; font.pixelSize: 14; font.weight: Font.DemiBold; MouseArea { anchors.fill: parent; onClicked: root.offset = 0 } }
        Text { text: "‹"; color: root.api.primary; font.pixelSize: 20; anchors.verticalCenter: parent.verticalCenter; MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.offset-- } }
        Text { text: "›"; color: root.api.primary; font.pixelSize: 20; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.offset++ } }
    }
    Grid {
        anchors.top: head.bottom; anchors.topMargin: 6
        columns: 7
        readonly property real cw: root.width / 7
        readonly property real ch: (root.height - head.height - 6) / 7
        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Text { required property string modelData; width: parent.cw; height: parent.ch; text: modelData; color: root.api.textDim; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property int day: index - root.lead + 1
                readonly property bool today: root.offset === 0 && day === now.date.getDate()
                width: parent.cw; height: parent.ch
                Rectangle { visible: parent.today; anchors.centerIn: parent; width: Math.min(parent.width, parent.height) + 2; height: width; radius: width / 2; color: root.api.primary }
                Text { anchors.centerIn: parent; text: parent.day >= 1 && parent.day <= root.days ? parent.day : ""; color: parent.today ? root.api.onPrimary : root.api.text; font.pixelSize: 12 }
            }
        }
    }
}
