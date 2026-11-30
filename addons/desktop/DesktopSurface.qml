// The desktop of one screen: below all windows, except while it is being edited.
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: surface
    required property var desk
    readonly property var api: desk.api
    readonly property bool primary: screen === Quickshell.screens[0]
    readonly property bool editingHere: desk.editing && desk.editScreen === (screen ? screen.name : "")
    property alias content: ground

    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.namespace: "sunshine4:desktop"
    WlrLayershell.layer: editingHere ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    // surfaces of one layer stack in the order they appear: when end-4's wallpaper (re)appears, come back on top of it
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "openlayer" && event.data === "quickshell:background") raise.restart() }
    }
    Timer { id: raise; interval: 600; onTriggered: { surface.visible = false; again.restart() } }
    Timer { id: again; interval: 60; onTriggered: surface.visible = true }

    FolderListModel {
        id: folder
        folder: "file://" + surface.api.home + "/Desktop"
        showDirs: true
        showHidden: false
        sortField: FolderListModel.Name
        onCountChanged: ground.refresh++
    }

    Item {
        id: ground
        anchors.fill: parent
        focus: true
        property int refresh: 0
        readonly property int cell: surface.desk.layout.grid.cell
        readonly property int cols: Math.max(1, Math.floor((width - 16) / cell))
        readonly property int rows: Math.max(1, Math.floor((height - 16) / cell))
        readonly property int originX: Math.floor((width - cols * cell) / 2)
        readonly property int originY: 8

        // everything on this screen: pinned apps and widgets from the layout, then the files of ~/Desktop
        readonly property var things: {
            refresh
            const mine = surface.primary ? surface.desk.layout.items.slice() : surface.desk.layout.items.filter(i => i.screen === surface.screen.name)
            const out = mine.filter(i => surface.primary ? !i.screen || i.screen === surface.screen.name : true)
            if (surface.primary) {
                const taken = out.slice()
                for (let n = 0; n < folder.count; n++) {
                    const name = folder.get(n, "fileName")
                    let at = surface.desk.layout.filePositions[name]
                    if (!at) at = freeCell(1, 1, taken)
                    const thing = { id: "file:" + name, type: "file", name: name, path: folder.get(n, "filePath"), dir: folder.get(n, "fileIsDir"), col: at.col, row: at.row, w: 1, h: 1 }
                    out.push(thing); taken.push(thing)
                }
            }
            return out
        }

        function overlaps(col, row, w, h, other) { return col < other.col + (other.w || 1) && col + w > other.col && row < other.row + (other.h || 1) && row + h > other.row }
        function fits(col, row, w, h, list, except) { return col >= 0 && row >= 0 && col + w <= cols && row + h <= rows && !list.some(o => o.id !== except && overlaps(col, row, w, h, o)) }
        function freeCell(w, h, list) {
            for (let c = 0; c < cols; c++) for (let r = 0; r < rows; r++) if (fits(c, r, w, h, list, "")) return { col: c, row: r }
            return { col: 0, row: 0 }
        }
        // the free place closest to where something was dropped
        function nearestFree(w, h, col, row, list) {
            let best = null, distance = 1e9
            for (let c = 0; c < cols; c++) for (let r = 0; r < rows; r++) {
                const d = (c - col) * (c - col) + (r - row) * (r - row)
                if (d < distance && fits(c, r, w, h, list, "")) { best = { col: c, row: r }; distance = d }
            }
            return best || freeCell(w, h, list)
        }
        // files that were placed automatically keep their place from now on: new things must not make them jump
        function keepFiles(l) { for (const t of things) if (t.type === "file" && !l.filePositions[t.name]) l.filePositions[t.name] = { col: t.col, row: t.row } }
        function cellAt(x, y) { return { col: Math.max(0, Math.min(cols - 1, Math.floor((x - originX) / cell))), row: Math.max(0, Math.min(rows - 1, Math.floor((y - originY) / cell))) } }

        function addWidget(typeId, col, row) {
            const type = surface.desk.widgetType(typeId)
            if (!type) return
            let at = { col: col, row: row }
            if (col < 0) at = freeCell(type.w, type.h, things)
            else if (!fits(col, row, type.w, type.h, things, "")) at = nearestFree(type.w, type.h, col, row, things)
            surface.desk.change(l => (keepFiles(l), l.items.push({ id: surface.desk.newId(), type: "widget", widget: typeId, col: at.col, row: at.row, w: type.w, h: type.h, data: {}, screen: surface.primary ? "" : surface.screen.name })))
        }
        function addApp(appId, col, row) {
            let at = { col: col, row: row }
            if (!fits(col, row, 1, 1, things, "")) at = nearestFree(1, 1, col, row, things)
            surface.desk.change(l => (keepFiles(l), l.items.push({ id: surface.desk.newId(), type: "app", app: appId, col: at.col, row: at.row, w: 1, h: 1, screen: surface.primary ? "" : surface.screen.name })))
        }
        // moves a thing; a single icon dropped on another single icon swaps places with it
        function place(thing, col, row) {
            const w = thing.w || 1, h = thing.h || 1
            col = Math.max(0, Math.min(cols - w, col)); row = Math.max(0, Math.min(rows - h, row))
            const hit = things.filter(o => o.id !== thing.id && overlaps(col, row, w, h, o))
            const swap = hit.length === 1 && w === 1 && h === 1 && (hit[0].w || 1) === 1 && (hit[0].h || 1) === 1
            if (hit.length && !swap) return false
            surface.desk.change(l => {
                const set = (t, c, r) => { if (t.type === "file") l.filePositions[t.name] = { col: c, row: r }; else { const i = l.items.find(x => x.id === t.id); i.col = c; i.row = r } }
                set(thing, col, row)
                if (swap) set(hit[0], thing.col, thing.row)
            })
            return true
        }
        function resize(thing, dw, dh) {
            const w = Math.max(2, thing.w + dw), h = Math.max(1, thing.h + dh)
            if (fits(thing.col, thing.row, w, h, things, thing.id)) surface.desk.change(l => { const i = l.items.find(x => x.id === thing.id); i.w = w; i.h = h })
        }
        function arrange() {
            const placed = things.filter(t => t.type === "widget").map(t => Object.assign({}, t))
            const icons = things.filter(t => t.type !== "widget")
            const result = []
            for (const t of icons) { const at = freeCell(1, 1, placed); const moved = Object.assign({}, t, at); placed.push(moved); result.push(moved) }
            surface.desk.change(l => { for (const t of result) { if (t.type === "file") l.filePositions[t.name] = { col: t.col, row: t.row }; else { const i = l.items.find(x => x.id === t.id); i.col = t.col; i.row = t.row } } })
        }

        function openMenu(x, y, thing) { menu.thing = thing; menu.cellTarget = cellAt(x, y); menu.entries = thing ? thingEntries(thing) : emptyEntries(); menu.open(x, y) }
        function openThing(t) {
            if (t.type === "app") surface.desk.launch(t.app)
            else if (t.type === "file") surface.api.run(t.name.endsWith(".desktop") ? ["gio", "launch", t.path] : ["xdg-open", t.path])
        }
        function emptyEntries() {
            return [
                { icon: "＋", label: "Add application…", run: () => picker.open() },
                { icon: "▦", label: "Add widget…", run: () => surface.desk.openEditor("widgets", surface.screen.name) },
                { icon: "📝", label: "New note here", run: () => ground.addWidget("notes", menu.cellTarget.col, menu.cellTarget.row) },
                { separator: true },
                { icon: "⌨", label: "Open terminal", run: () => surface.api.run(["sh", "-c", "exec $(command -v ${TERMINAL:-kitty} foot konsole alacritty xterm | head -1)"]) },
                { icon: "📁", label: "Open Desktop folder", run: () => surface.api.run(["sh", "-c", "mkdir -p \"$HOME/Desktop\" && xdg-open \"$HOME/Desktop\""]) },
                { separator: true },
                { icon: "⠿", label: "Arrange icons", run: () => ground.arrange() },
                { icon: surface.desk.layout.grid.lines ? "☑" : "☐", label: "Show grid", run: () => surface.desk.change(l => l.grid.lines = !l.grid.lines) },
                { icon: "◱", label: "Icon size", choices: [{ label: "S", value: 88 }, { label: "M", value: 104 }, { label: "L", value: 128 }], current: surface.desk.layout.grid.cell, run: v => surface.desk.change(l => l.grid.cell = v) },
                { separator: true },
                { icon: "🖼", label: "Change wallpaper…", run: () => surface.api.endFour("wallpaperSelector", "toggle") },
                { icon: "▭", label: "Taskbar settings…", run: () => surface.desk.openEditor("taskbar", surface.screen.name) },
                { icon: "✎", label: "Edit desktop", run: () => surface.desk.openEditor("widgets", surface.screen.name) }
            ]
        }
        function thingEntries(t) {
            if (t.type === "widget") return [
                { icon: "↔", label: "Wider", run: () => ground.resize(t, 1, 0) }, { icon: "↔", label: "Narrower", run: () => ground.resize(t, -1, 0) },
                { icon: "↕", label: "Taller", run: () => ground.resize(t, 0, 1) }, { icon: "↕", label: "Shorter", run: () => ground.resize(t, 0, -1) },
                { separator: true }, { icon: "✕", label: "Remove widget", danger: true, run: () => surface.desk.removeItem(t.id) }]
            if (t.type === "app") return [
                { icon: "▶", label: "Open", run: () => ground.openThing(t) },
                { icon: "📌", label: "Pin to taskbar", run: () => surface.desk.pin(t.app) },
                { separator: true }, { icon: "✕", label: "Remove from desktop", danger: true, run: () => surface.desk.removeItem(t.id) }]
            return [{ icon: "▶", label: "Open", run: () => ground.openThing(t) }, { icon: "📁", label: "Show in file manager", run: () => surface.api.run(["xdg-open", surface.api.home + "/Desktop"]) }]
        }

        Keys.onEscapePressed: { menu.close(); picker.close(); surface.desk.editing = false }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: surface.editingHere ? 0.45 : 0
            Behavior on opacity { NumberAnimation { duration: 220 } }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: mouse => {
                ground.forceActiveFocus()
                if (mouse.button === Qt.RightButton) ground.openMenu(mouse.x, mouse.y, null)
                else menu.close()
            }
        }

        // the grid itself: shown on request, while editing and while something is being moved
        Item {
            id: lines
            property bool dragging: false
            opacity: surface.desk.layout.grid.lines || surface.editingHere || dragging ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            visible: opacity > 0
            Repeater {
                model: ground.cols * ground.rows
                Rectangle {
                    required property int index
                    x: ground.originX + (index % ground.cols) * ground.cell + 4
                    y: ground.originY + Math.floor(index / ground.cols) * ground.cell + 4
                    width: ground.cell - 8; height: ground.cell - 8; radius: 14
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(surface.api.text, 0.14)
                }
            }
        }
        Rectangle {
            id: target
            visible: lines.dragging
            property bool ok: true
            radius: 16
            color: Qt.alpha(ok ? surface.api.primary : surface.api.danger, 0.18)
            border.width: 2
            border.color: ok ? surface.api.primary : surface.api.danger
            Behavior on x { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        }

        Repeater {
            model: ground.things
            DesktopThing {
                required property var modelData
                thing: modelData
                ground: surface.surfaceGround
                surfaceRef: surface
                dropMarker: target
                gridLines: lines
            }
        }

        EditDrawer {
            desk: surface.desk
            shown: surface.editingHere
            ground: surface.surfaceGround
            z: 60
        }
        AppPicker {
            id: picker
            api: surface.api
            z: 80
            onChosen: appId => ground.addApp(appId, menu.cellTarget.col, menu.cellTarget.row)
        }
        ContextMenu { id: menu; api: surface.api; z: 90 }
    }
    readonly property Item surfaceGround: ground
}
