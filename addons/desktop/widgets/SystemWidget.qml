import QtQuick
import Quickshell.Io

Item {
    id: root
    required property var api
    property var saved
    property real cpu: 0
    property real memory: 0
    property var last: [0, 0]
    FileView { id: stat; path: "/proc/stat"; onLoaded: {
        const v = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        const idle = v[3] + v[4], total = v.reduce((a, b) => a + b, 0)
        if (total > root.last[1]) root.cpu = 1 - (idle - root.last[0]) / (total - root.last[1])
        root.last = [idle, total]
    } }
    FileView { id: mem; path: "/proc/meminfo"; onLoaded: {
        const get = k => Number((text().match(new RegExp(k + ":\\s+(\\d+)")) || [0, 0])[1])
        const total = get("MemTotal")
        if (total) root.memory = 1 - get("MemAvailable") / total
    } }
    Timer { interval: 2000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: { stat.reload(); mem.reload() } }
    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        spacing: 14
        Repeater {
            model: [{ name: "Processor", key: "cpu" }, { name: "Memory", key: "memory" }]
            Column {
                required property var modelData
                readonly property real value: Math.max(0, Math.min(1, root[modelData.key]))
                width: parent.width; spacing: 5
                Item { width: parent.width; height: 16
                    Text { text: modelData.name; color: root.api.text; font.pixelSize: 13 }
                    Text { anchors.right: parent.right; text: Math.round(value * 100) + " %"; color: root.api.textDim; font.pixelSize: 13 }
                }
                Rectangle { width: parent.width; height: 8; radius: 4; color: Qt.alpha(root.api.text, 0.12)
                    Rectangle { width: parent.width * value; height: 8; radius: 4; color: value > 0.85 ? root.api.danger : root.api.primary; Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } } } }
            }
        }
    }
}
