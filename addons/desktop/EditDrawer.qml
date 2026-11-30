import QtQuick

// Edit mode: the widgets menu (drag one onto the grid, or click it) and the taskbar settings.
Item {
    id: drawer
    required property var desk
    required property Item ground
    property bool shown: false
    readonly property var api: desk.api
    anchors.fill: parent
    visible: panel.x < width

    readonly property var moduleNames: ({ launcher: "Launcher button", pinned: "Pinned applications", windows: "Open windows", spacer: "Flexible space", tray: "System tray", widgets: "Widgets button", clock: "Clock" })

    function moveModule(id, step) {
        desk.change(l => {
            const m = l.taskbar.modules, i = m.indexOf(id), j = Math.max(0, Math.min(m.length - 1, i + step))
            m.splice(i, 1); m.splice(j, 0, id)
        })
    }

    Item {   // what is being dragged out of the widgets menu
        id: ghost
        property var type: null
        visible: type !== null
        width: type ? type.w * drawer.ground.cell : 0
        height: type ? type.h * drawer.ground.cell : 0
        z: 5
        Rectangle { anchors.fill: parent; anchors.margins: 6; radius: 20; color: Qt.alpha(drawer.api.primary, 0.22); border.width: 2; border.color: drawer.api.primary }
        Text { anchors.centerIn: parent; text: ghost.type ? ghost.type.icon + "  " + ghost.type.name : ""; color: drawer.api.text; font.pixelSize: 14 }
    }

    Rectangle {
        id: panel
        width: 330
        height: parent.height - 24
        y: 12
        x: drawer.shown ? parent.width - width - 12 : parent.width + 20
        Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
        radius: 24
        color: drawer.api.glass(0.94)
        border.width: 1
        border.color: Qt.alpha(drawer.api.text, 0.16)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Row {
            id: tabs
            x: 16; y: 16; spacing: 6
            Repeater {
                model: [{ id: "widgets", name: "Widgets" }, { id: "taskbar", name: "Taskbar" }]
                Rectangle {
                    required property var modelData
                    readonly property bool current: drawer.desk.drawerTab === modelData.id
                    width: 96; height: 34; radius: 17
                    color: current ? drawer.api.primary : Qt.alpha(drawer.api.text, 0.08)
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text { anchors.centerIn: parent; text: parent.modelData.name; color: parent.current ? drawer.api.onPrimary : drawer.api.text; font.pixelSize: 13; font.weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: drawer.desk.drawerTab = parent.modelData.id }
                }
            }
        }
        Rectangle {
            anchors.right: parent.right; anchors.rightMargin: 16; y: 16
            width: 74; height: 34; radius: 17; color: Qt.alpha(drawer.api.text, 0.12)
            Text { anchors.centerIn: parent; text: "Done"; color: drawer.api.text; font.pixelSize: 13 }
            MouseArea { objectName: "done"; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: drawer.desk.editing = false }
        }

        Column {
            visible: drawer.desk.drawerTab === "widgets"
            x: 16; y: 68; width: parent.width - 32; spacing: 8
            Text { text: "Drag a widget onto the grid, or click it"; color: drawer.api.textDim; font.pixelSize: 12 }
            Repeater {
                model: drawer.desk.widgetTypes
                Rectangle {
                    id: card
                    required property var modelData
                    width: parent.width; height: 58; radius: 16
                    color: grab.containsMouse ? Qt.alpha(drawer.api.primary, 0.2) : Qt.alpha(drawer.api.text, 0.07)
                    border.width: 1; border.color: Qt.alpha(drawer.api.text, 0.1)
                    scale: grab.pressed ? 0.97 : 1
                    Behavior on scale { NumberAnimation { duration: 110 } }
                    Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: card.modelData.icon; font.pixelSize: 22 }
                    Column {
                        x: 56; anchors.verticalCenter: parent.verticalCenter
                        Text { text: card.modelData.name; color: drawer.api.text; font.pixelSize: 14 }
                        Text { text: card.modelData.w + " × " + card.modelData.h + " cells"; color: drawer.api.textDim; font.pixelSize: 11 }
                    }
                    MouseArea {
                        id: grab
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: Qt.OpenHandCursor
                        property point start
                        property bool dragged: false
                        onPressed: mouse => { start = Qt.point(mouse.x, mouse.y); dragged = false }
                        onPositionChanged: mouse => {
                            if (!pressed) return
                            if (!dragged && Math.abs(mouse.x - start.x) + Math.abs(mouse.y - start.y) < 10) return
                            dragged = true
                            ghost.type = card.modelData
                            const p = mapToItem(drawer, mouse.x, mouse.y)
                            ghost.x = p.x - drawer.ground.cell / 2; ghost.y = p.y - drawer.ground.cell / 2
                        }
                        onReleased: mouse => {
                            if (!dragged) { drawer.ground.addWidget(card.modelData.id, -1, -1); return }
                            const p = mapToItem(drawer, mouse.x, mouse.y)
                            ghost.type = null
                            if (p.x < panel.x) { const at = drawer.ground.cellAt(p.x, p.y); drawer.ground.addWidget(card.modelData.id, at.col, at.row) }
                        }
                        onCanceled: ghost.type = null
                    }
                }
            }
        }

        Column {
            visible: drawer.desk.drawerTab === "taskbar"
            x: 16; y: 68; width: parent.width - 32; spacing: 10
            component Segmented: Row {
                id: seg
                property var options: []
                property var value
                signal picked(var value)
                spacing: 4
                Repeater {
                    model: seg.options
                    Rectangle {
                        required property var modelData
                        readonly property bool current: seg.value === modelData.value
                        width: (298 - 4 * (seg.options.length - 1)) / seg.options.length; height: 30; radius: 10
                        color: current ? drawer.api.primary : Qt.alpha(drawer.api.text, 0.08)
                        Text { anchors.centerIn: parent; text: parent.modelData.label; color: parent.current ? drawer.api.onPrimary : drawer.api.text; font.pixelSize: 12 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: seg.picked(parent.modelData.value) }
                    }
                }
            }
            Text { text: "Taskbar"; color: drawer.api.textDim; font.pixelSize: 12 }
            Segmented { options: [{ label: "Shown", value: true }, { label: "Off", value: false }]; value: drawer.desk.layout.taskbar.enabled; onPicked: v => drawer.desk.setTaskbar("enabled", v) }
            Text { text: "Edge of the screen"; color: drawer.api.textDim; font.pixelSize: 12 }
            Segmented { options: [{ label: "Bottom", value: "bottom" }, { label: "Top", value: "top" }, { label: "Left", value: "left" }, { label: "Right", value: "right" }]; value: drawer.desk.layout.taskbar.position; onPicked: v => drawer.desk.setTaskbar("position", v) }
            Text { text: "Size"; color: drawer.api.textDim; font.pixelSize: 12 }
            Segmented { options: [{ label: "Small", value: 42 }, { label: "Medium", value: 52 }, { label: "Large", value: 64 }]; value: drawer.desk.layout.taskbar.size; onPicked: v => drawer.desk.setTaskbar("size", v) }
            Text { text: "Hide when not used"; color: drawer.api.textDim; font.pixelSize: 12 }
            Segmented { options: [{ label: "Always visible", value: false }, { label: "Auto-hide", value: true }]; value: drawer.desk.layout.taskbar.autohide; onPicked: v => drawer.desk.setTaskbar("autohide", v) }
            Text { text: "What is on it, in order"; color: drawer.api.textDim; font.pixelSize: 12 }
            Item {
                width: parent.width
                height: drawer.desk.layout.taskbar.modules.length * 38
                Repeater {
                    model: ["launcher", "pinned", "windows", "spacer", "tray", "widgets", "clock"]
                    Rectangle {
                        id: moduleRow
                        required property string modelData
                        readonly property int place: drawer.desk.layout.taskbar.modules.indexOf(modelData)
                        readonly property bool off: drawer.desk.layout.taskbar.hidden.indexOf(modelData) >= 0
                        width: parent.width; height: 34; radius: 10
                        y: dragArea.pressed ? dragY : place * 38
                        property real dragY: 0
                        z: dragArea.pressed ? 3 : 1
                        Behavior on y { enabled: !dragArea.pressed; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        color: dragArea.pressed ? Qt.alpha(drawer.api.primary, 0.28) : Qt.alpha(drawer.api.text, 0.07)
                        Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "⠿"; color: drawer.api.textDim; font.pixelSize: 15 }
                        Text { x: 34; anchors.verticalCenter: parent.verticalCenter; text: drawer.moduleNames[moduleRow.modelData]; color: drawer.api.text; opacity: moduleRow.off ? 0.45 : 1; font.pixelSize: 13 }
                        MouseArea {
                            id: dragArea
                            width: parent.width - 52; height: parent.height
                            preventStealing: true
                            cursorShape: Qt.OpenHandCursor
                            property real offset
                            onPressed: mouse => { offset = mouse.y; moduleRow.dragY = moduleRow.place * 38 }
                            onPositionChanged: mouse => { if (pressed) moduleRow.dragY = mapToItem(moduleRow.parent, 0, mouse.y).y - offset }
                            onReleased: { const to = Math.round(moduleRow.dragY / 38); if (to !== moduleRow.place) drawer.moveModule(moduleRow.modelData, to - moduleRow.place) }
                        }
                        Rectangle {
                            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                            width: 36; height: 20; radius: 10; color: moduleRow.off ? Qt.alpha(drawer.api.text, 0.18) : drawer.api.primary
                            Rectangle { width: 14; height: 14; radius: 7; y: 3; x: moduleRow.off ? 3 : 19; color: "#fffaf5"; Behavior on x { NumberAnimation { duration: 160 } } }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: drawer.desk.change(l => { const h = l.taskbar.hidden; const i = h.indexOf(moduleRow.modelData); if (i >= 0) h.splice(i, 1); else h.push(moduleRow.modelData) }) }
                        }
                    }
                }
            }
        }
    }
}
