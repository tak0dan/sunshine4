// The taskbar: what is on it, in which order, on which edge and how large are all yours to choose.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar
    required property var desk
    readonly property var api: desk.api
    readonly property var cfg: desk.layout.taskbar
    readonly property string edge: cfg.position
    readonly property bool vertical: edge === "left" || edge === "right"
    readonly property int thickness: cfg.size
    readonly property int gap: 6
    property bool revealed: !cfg.autohide || hover.hovered

    color: "transparent"
    WlrLayershell.namespace: "sunshine4:taskbar"
    WlrLayershell.layer: WlrLayer.Top
    anchors {
        top: bar.edge === "top" || bar.vertical
        bottom: bar.edge === "bottom" || bar.vertical
        left: bar.edge === "left" || !bar.vertical
        right: bar.edge === "right" || !bar.vertical
    }
    implicitWidth: vertical ? thickness + gap * 2 : 0
    implicitHeight: vertical ? 0 : thickness + gap * 2
    exclusiveZone: cfg.autohide ? 0 : thickness + gap
    // while hidden only a thin strip at the edge takes the pointer
    mask: Region { item: bar.revealed ? plate : strip }

    HoverHandler { id: hover }
    Item {
        id: strip
        x: bar.edge === "right" ? bar.width - 3 : 0
        y: bar.edge === "bottom" ? bar.height - 3 : 0
        width: bar.vertical ? 3 : bar.width
        height: bar.vertical ? bar.height : 3
    }

    Rectangle {
        id: plate
        readonly property int off: bar.revealed ? 0 : bar.thickness + bar.gap + 4
        x: bar.gap + (bar.edge === "left" ? -off : bar.edge === "right" ? off : 0)
        y: bar.gap + (bar.edge === "top" ? -off : bar.edge === "bottom" ? off : 0)
        width: bar.width - bar.gap * 2
        height: bar.height - bar.gap * 2
        radius: Math.min(width, height) / 2.6
        color: bar.api.glass(0.86)
        border.width: 1
        border.color: Qt.alpha(bar.api.text, 0.16)
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: bar.desk.openEditor("taskbar", bar.screen.name) }

        readonly property var shown: bar.cfg.modules.filter(m => bar.cfg.hidden.indexOf(m) < 0)
        readonly property real length: bar.vertical ? height : width

        // modules are laid out along the bar; "spacer" takes whatever is left
        Item {
            id: line
            anchors.fill: parent
            anchors.margins: 5
            function used() { let s = 0; for (let i = 0; i < slots.count; i++) { const m = slots.itemAt(i); if (m && m.name !== "spacer") s += m.extent + 8 } return s }
            function offset(index) { let s = 0; for (let i = 0; i < index; i++) { const m = slots.itemAt(i); if (m) s += m.extent + 8 } return s }
            property int tick: 0
            Repeater {
                id: slots
                model: plate.shown
                onItemAdded: line.tick++
                onItemRemoved: line.tick++
                Item {
                    id: slot
                    required property string modelData
                    required property int index
                    readonly property string name: modelData
                    readonly property real across: bar.vertical ? line.width : line.height
                    readonly property real extent: name === "spacer" ? Math.max(0, (bar.vertical ? line.height : line.width) - (line.tick, line.used()) - 8) : (content.item ? (bar.vertical ? content.item.implicitHeight : content.item.implicitWidth) : 0)
                    x: bar.vertical ? 0 : (line.tick, line.offset(index))
                    y: bar.vertical ? (line.tick, line.offset(index)) : 0
                    width: bar.vertical ? across : extent
                    height: bar.vertical ? extent : across
                    onExtentChanged: if (name !== "spacer") line.tick++
                    Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Loader {
                        id: content
                        anchors.centerIn: parent
                        sourceComponent: ({ launcher: launcherPart, pinned: pinnedPart, windows: windowsPart, tray: trayPart, widgets: widgetsPart, clock: clockPart })[slot.name] || null
                    }
                }
            }
        }
    }

    readonly property int button: thickness - 10

    component Cell: Rectangle {
        id: cell
        property string icon: ""
        property string glyph: ""
        property bool active: false
        property bool dot: false
        signal clicked(int button)
        implicitWidth: bar.button
        implicitHeight: bar.button
        radius: 12
        color: active ? Qt.alpha(bar.api.primary, 0.3) : (over.containsMouse ? Qt.alpha(bar.api.text, 0.13) : "transparent")
        scale: over.pressed ? 0.9 : (over.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: 120 } }
        IconImage { visible: cell.icon !== ""; anchors.centerIn: parent; implicitSize: Math.round(bar.button * 0.66); source: cell.icon }
        Text { visible: cell.glyph !== ""; anchors.centerIn: parent; text: cell.glyph; color: bar.api.primary; font.pixelSize: Math.round(bar.button * 0.5) }
        Rectangle { visible: cell.dot; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 1; width: cell.active ? 14 : 5; height: 3; radius: 2; color: bar.api.primary; Behavior on width { NumberAnimation { duration: 160 } } }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor; onClicked: mouse => cell.clicked(mouse.button) }
    }
    component Strip: Grid {
        columns: bar.vertical ? 1 : 100
        spacing: 4
    }

    Component { id: launcherPart; Cell { glyph: "☀"; onClicked: bar.api.endFour("search", "toggle") } }
    Component {
        id: pinnedPart
        Strip {
            Repeater {
                model: bar.cfg.pinned
                Cell {
                    required property string modelData
                    readonly property var entry: DesktopEntries.byId(modelData)
                    icon: Quickshell.iconPath(entry ? entry.icon : "application-x-executable", "application-x-executable")
                    onClicked: b => { if (b === Qt.RightButton) bar.desk.unpin(modelData); else bar.desk.launch(modelData) }
                }
            }
        }
    }
    Component {
        id: windowsPart
        Strip {
            Repeater {
                model: ToplevelManager.toplevels
                Cell {
                    required property var modelData
                    readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId)
                    icon: Quickshell.iconPath(entry ? entry.icon : modelData.appId, "application-x-executable")
                    active: modelData.activated
                    dot: true
                    onClicked: b => { if (b === Qt.MiddleButton) modelData.close(); else if (b === Qt.RightButton) { if (entry) bar.desk.pin(entry.id) } else modelData.activate() }
                }
            }
        }
    }
    Component {
        id: trayPart
        Strip {
            Repeater {
                model: SystemTray.items
                Cell {
                    id: trayCell
                    required property var modelData
                    icon: modelData.icon
                    onClicked: b => {
                        if (b === Qt.LeftButton && !modelData.onlyMenu) modelData.activate()
                        else if (modelData.hasMenu) { const p = trayCell.mapToItem(null, 0, 0); modelData.display(bar, p.x, p.y) }
                    }
                }
            }
        }
    }
    Component { id: widgetsPart; Cell { glyph: "▦"; onClicked: bar.desk.editing ? bar.desk.editing = false : bar.desk.openEditor("widgets", bar.screen.name) } }
    Component {
        id: clockPart
        Rectangle {
            implicitWidth: bar.vertical ? bar.button : clockText.implicitWidth + 22
            implicitHeight: bar.button
            radius: 12
            color: "transparent"
            SystemClock { id: now; precision: SystemClock.Minutes }
            Text {
                id: clockText
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: bar.vertical ? Qt.formatDateTime(now.date, "HH\nmm") : Qt.formatDateTime(now.date, "HH:mm") + (bar.thickness >= 52 ? "\n" + Qt.formatDateTime(now.date, "ddd d MMM") : "")
                color: bar.api.text
                font.pixelSize: bar.vertical || bar.thickness < 52 ? 13 : 12
                font.weight: Font.DemiBold
                lineHeight: 1.05
            }
        }
    }
}
