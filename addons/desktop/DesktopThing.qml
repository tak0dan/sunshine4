// One thing on the grid: an application, a file or a widget. Drag it to move it.
import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: item
    required property var thing
    required property Item ground
    required property var surfaceRef
    required property Item dropMarker
    required property Item gridLines
    readonly property var desk: surfaceRef.desk
    readonly property var api: desk.api
    readonly property bool widget: thing.type === "widget"
    readonly property var entry: thing.type === "app" ? DesktopEntries.byId(thing.app) : null
    property bool dragging: false

    readonly property real homeX: ground.originX + thing.col * ground.cell
    readonly property real homeY: ground.originY + thing.row * ground.cell
    x: homeX
    y: homeY
    width: (thing.w || 1) * ground.cell
    height: (thing.h || 1) * ground.cell
    z: dragging ? 50 : (widget ? 2 : 3)
    scale: dragging ? 1.05 : 1
    Behavior on x { enabled: !item.dragging; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !item.dragging; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutBack } }
    NumberAnimation on opacity { from: 0; to: 1; duration: 260 }

    Rectangle {   // widgets sit on glass; icons only light up under the pointer
        anchors.fill: parent
        anchors.margins: 5
        radius: 20
        color: item.widget ? item.api.glass(0.74) : (area.containsMouse || item.dragging ? Qt.alpha(item.api.text, 0.12) : "transparent")
        border.width: item.widget || area.containsMouse ? 1 : 0
        border.color: Qt.alpha(item.api.text, item.widget ? 0.16 : 0.2)
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    // moving: icons by any point, widgets by their top strip (the rest of a widget is for using it)
    MouseArea {
        id: area
        width: parent.width
        height: item.widget ? 26 : parent.height
        z: 4
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: item.dragging ? Qt.ClosedHandCursor : (item.widget ? Qt.OpenHandCursor : Qt.PointingHandCursor)
        property point grab
        property bool pressedLeft: false
        onPressed: mouse => {
            item.ground.forceActiveFocus()
            if (mouse.button === Qt.RightButton) { const p = mapToItem(item.ground, mouse.x, mouse.y); item.ground.openMenu(p.x, p.y, item.thing); return }
            pressedLeft = true
            grab = Qt.point(mouse.x, mouse.y)
        }
        onPositionChanged: mouse => {
            if (!pressedLeft) return
            if (!item.dragging && Math.abs(mouse.x - grab.x) + Math.abs(mouse.y - grab.y) < 10) return
            item.dragging = true
            item.gridLines.dragging = true
            const p = mapToItem(item.ground, mouse.x, mouse.y)
            item.x = p.x - grab.x; item.y = p.y - grab.y
            const at = item.ground.cellAt(item.x + item.ground.cell / 2, item.y + item.ground.cell / 2)
            const w = item.thing.w || 1, h = item.thing.h || 1
            const c = Math.max(0, Math.min(item.ground.cols - w, at.col)), r = Math.max(0, Math.min(item.ground.rows - h, at.row))
            item.dropMarker.x = item.ground.originX + c * item.ground.cell + 4
            item.dropMarker.y = item.ground.originY + r * item.ground.cell + 4
            item.dropMarker.width = w * item.ground.cell - 8
            item.dropMarker.height = h * item.ground.cell - 8
            const hit = item.ground.things.filter(o => o.id !== item.thing.id && item.ground.overlaps(c, r, w, h, o))
            item.dropMarker.ok = hit.length === 0 || (hit.length === 1 && w === 1 && h === 1 && (hit[0].w || 1) === 1 && (hit[0].h || 1) === 1)
        }
        onReleased: mouse => {
            pressedLeft = false
            if (!item.dragging) return
            const at = item.ground.cellAt(item.x + item.ground.cell / 2, item.y + item.ground.cell / 2)
            item.dragging = false
            item.gridLines.dragging = false
            if (!item.ground.place(item.thing, at.col, at.row)) { item.x = Qt.binding(() => item.homeX); item.y = Qt.binding(() => item.homeY) }
        }
        onDoubleClicked: mouse => { if (mouse.button === Qt.LeftButton && !item.widget) item.ground.openThing(item.thing) }
    }

    Column {
        visible: !item.widget
        anchors.centerIn: parent
        spacing: 6
        width: parent.width - 14
        IconImage {
            anchors.horizontalCenter: parent.horizontalCenter
            implicitSize: Math.round(item.ground.cell * 0.46)
            source: {
                if (item.thing.type === "app") return Quickshell.iconPath(item.entry ? item.entry.icon : "application-x-executable", "application-x-executable")
                if (item.thing.type === "file") return Quickshell.iconPath(item.thing.dir ? "folder" : (item.thing.name.endsWith(".desktop") ? "application-x-executable" : "text-x-generic"), "text-x-generic")
                return ""
            }
        }
        Text {
            width: parent.width
            text: item.thing.type === "app" ? (item.entry ? item.entry.name : item.thing.app) : (item.thing.name || "")
            color: "#ffffff"
            style: Text.Outline
            styleColor: "#70000000"
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
        }
    }

    Loader {
        id: body
        visible: item.widget
        anchors.fill: parent
        anchors.margins: 14
        anchors.topMargin: 18
        Component.onCompleted: {
            if (!item.widget) return
            const type = item.desk.widgetType(item.thing.widget)
            if (type) setSource(Qt.resolvedUrl(type.file), { api: item.api, saved: item.thing.data || {} })
        }
        Connections {
            target: body.item
            ignoreUnknownSignals: true
            // stored without rebuilding the desktop, so typing in a note is not interrupted
            function onStore(data) { const found = item.desk.layout.items.find(i => i.id === item.thing.id); if (found) { found.data = data; item.desk.persist() } }
        }
    }
    Rectangle {
        visible: item.widget && (area.containsMouse || item.dragging)
        anchors.horizontalCenter: parent.horizontalCenter
        y: 11; width: 38; height: 4; radius: 2
        color: Qt.alpha(item.api.text, 0.5)
    }
}
