import QtQuick
import Quickshell.Services.Mpris

Item {
    id: root
    required property var api
    property var saved
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    Column {
        anchors.centerIn: parent
        width: parent.width
        spacing: 8
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: root.player ? (root.player.trackTitle || "Unknown title") : "Nothing is playing"; color: root.api.text; font.pixelSize: 16; font.weight: Font.DemiBold }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: root.player ? (root.player.trackArtist || root.player.identity) : ""; color: root.api.textDim; font.pixelSize: 12 }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 22
            visible: root.player !== null
            Repeater {
                model: ["⏮", "⏯", "⏭"]
                Text {
                    required property string modelData
                    required property int index
                    text: modelData; color: root.api.primary; font.pixelSize: 22
                    MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (index === 0) root.player.previous(); else if (index === 1) root.player.togglePlaying(); else root.player.next() } }
                }
            }
        }
    }
}
