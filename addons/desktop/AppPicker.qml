import QtQuick
import Quickshell
import Quickshell.Widgets

// Choose an installed application; type to search.
Item {
    id: picker
    required property var api
    property bool shown: false
    signal chosen(string appId)
    anchors.fill: parent
    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 160 } }

    readonly property var matches: {
        const query = field.text.toLowerCase()
        return DesktopEntries.applications.values.filter(e => !e.noDisplay && (query === "" || e.name.toLowerCase().includes(query) || e.id.toLowerCase().includes(query)))
            .sort((a, b) => a.name.localeCompare(b.name))
    }
    function open() { field.text = ""; shown = true; field.forceActiveFocus() }
    function close() { shown = false }
    function take(entry) { if (entry) { chosen(entry.id); close() } }

    Rectangle { anchors.fill: parent; color: "#90000000"; MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: picker.close() } }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(460, parent.width - 40); height: Math.min(520, parent.height - 40)
        radius: 22; color: picker.api.glass(0.97); border.width: 1; border.color: Qt.alpha(picker.api.text, 0.16)
        scale: picker.shown ? 1 : 0.94
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        MouseArea { anchors.fill: parent }
        Rectangle {
            id: box
            x: 16; y: 16; width: parent.width - 32; height: 38; radius: 12; color: Qt.alpha(picker.api.text, 0.08); border.width: 1; border.color: field.activeFocus ? picker.api.primary : "transparent"
            TextInput {
                id: field
                anchors.fill: parent; anchors.margins: 11; color: picker.api.text; font.pixelSize: 14; clip: true
                onAccepted: picker.take(picker.matches[0])
                Keys.onEscapePressed: picker.close()
                Text { visible: field.text === ""; text: "Search applications"; color: picker.api.textDim; font: field.font }
            }
        }
        ListView {
            anchors { left: parent.left; right: parent.right; top: box.bottom; bottom: parent.bottom; margins: 16; topMargin: 10 }
            clip: true
            model: picker.shown ? picker.matches : []
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width; height: 42; radius: 11
                color: over.containsMouse ? Qt.alpha(picker.api.primary, 0.2) : "transparent"
                IconImage { x: 8; anchors.verticalCenter: parent.verticalCenter; implicitSize: 28; source: Quickshell.iconPath(parent.modelData.icon, "application-x-executable") }
                Text { x: 48; width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.name; color: picker.api.text; font.pixelSize: 13; elide: Text.ElideRight }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: picker.take(parent.modelData) }
            }
        }
    }
}
