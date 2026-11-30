import QtQuick
import Quickshell

Item {
    required property var api
    property var saved
    SystemClock { id: now; precision: SystemClock.Seconds }
    Column {
        anchors.centerIn: parent
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(now.date, "HH:mm"); color: api.text; font.pixelSize: Math.min(parent.parent.width / 3.2, parent.parent.height * 0.55); font.weight: Font.Light }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(now.date, "dddd, d MMMM"); color: api.primary; font.pixelSize: 14 }
    }
}
