import QtQuick

// A right-click menu drawn on the desktop itself.
Item {
    id: menu
    required property var api
    property var entries: []
    property var thing: null
    property var cellTarget: ({ col: 0, row: 0 })
    property bool shown: false
    width: 244
    height: column.implicitHeight + 14
    visible: opacity > 0
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.92
    transformOrigin: Item.TopLeft
    Behavior on opacity { NumberAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

    // bound, not computed once: the height is only known after the entries have been laid out
    property point wanted
    x: Math.max(8, Math.min(wanted.x, parent.width - width - 8))
    y: Math.max(8, Math.min(wanted.y, parent.height - height - 8))
    function open(px, py) {
        wanted = Qt.point(px, py)
        shown = true
    }
    function close() { shown = false }

    Rectangle { anchors.fill: parent; anchors.margins: -1; anchors.topMargin: 4; radius: 18; color: "#40000000" }
    Rectangle { anchors.fill: parent; radius: 16; color: menu.api.glass(0.96); border.width: 1; border.color: Qt.alpha(menu.api.text, 0.16) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    Column {
        id: column
        x: 7; y: 7; width: parent.width - 14
        Repeater {
            model: menu.entries
            Item {
                id: row
                required property var modelData
                width: column.width
                height: modelData.separator ? 11 : 34
                Rectangle { visible: !!row.modelData.separator; anchors.centerIn: parent; width: parent.width - 12; height: 1; color: Qt.alpha(menu.api.text, 0.12) }
                Rectangle { visible: !row.modelData.separator; anchors.fill: parent; radius: 9; color: over.containsMouse && !row.modelData.choices ? Qt.alpha(menu.api.primary, 0.22) : "transparent" }
                Text { visible: !row.modelData.separator; x: 10; width: 22; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.icon || ""; color: row.modelData.danger ? menu.api.danger : menu.api.primary; font.pixelSize: 13; horizontalAlignment: Text.AlignHCenter }
                Text { visible: !row.modelData.separator; x: 40; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.label || ""; color: row.modelData.danger ? menu.api.danger : menu.api.text; font.pixelSize: 13 }
                MouseArea { id: over; anchors.fill: parent; enabled: !row.modelData.separator && !row.modelData.choices; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const run = row.modelData.run; menu.close(); run() } }
                Row {
                    visible: !!row.modelData.choices
                    anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                    Repeater {
                        model: row.modelData.choices || []
                        Rectangle {
                            required property var modelData
                            width: 28; height: 24; radius: 8
                            color: row.modelData.current === modelData.value ? menu.api.primary : Qt.alpha(menu.api.text, 0.1)
                            Text { anchors.centerIn: parent; text: parent.modelData.label; font.pixelSize: 11; color: row.modelData.current === parent.modelData.value ? menu.api.onPrimary : menu.api.text }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { const run = row.modelData.run, v = parent.modelData.value; menu.close(); run(v) } }
                        }
                    }
                }
            }
        }
    }
}
