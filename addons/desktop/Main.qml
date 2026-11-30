// The desktop addon: one desktop surface and one taskbar per screen, sharing one saved layout.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: main
    required property var api
    required property string addonDir

    readonly property var defaults: ({
        version: 1,
        grid: { cell: 104, lines: false },
        items: [],
        filePositions: {},
        taskbar: { enabled: true, position: "bottom", size: 52, autohide: false,
                   modules: ["launcher", "pinned", "windows", "spacer", "tray", "widgets", "clock"], hidden: [], pinned: [] }
    })
    property var layout: JSON.parse(JSON.stringify(defaults))
    property bool loaded: false
    property bool editing: false
    property string drawerTab: "widgets"
    property string editScreen: ""

    readonly property var widgetTypes: [
        { id: "clock", name: "Clock", icon: "🕒", w: 3, h: 2, file: "widgets/ClockWidget.qml" },
        { id: "calendar", name: "Calendar", icon: "📅", w: 3, h: 3, file: "widgets/CalendarWidget.qml" },
        { id: "system", name: "System monitor", icon: "📈", w: 3, h: 2, file: "widgets/SystemWidget.qml" },
        { id: "notes", name: "Note", icon: "📝", w: 3, h: 3, file: "widgets/NotesWidget.qml" },
        { id: "media", name: "Media player", icon: "🎵", w: 4, h: 2, file: "widgets/MediaWidget.qml" }
    ]
    function widgetType(id) { return widgetTypes.find(w => w.id === id) }

    // ------------------------------------------------------------ the saved layout
    Component.onCompleted: api.run(["mkdir", "-p", api.configDir])
    FileView {
        id: store
        path: main.api.configDir + "/desktop.json"
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                const saved = JSON.parse(text())
                const merged = Object.assign(JSON.parse(JSON.stringify(main.defaults)), saved)
                merged.grid = Object.assign({}, main.defaults.grid, saved.grid)
                merged.taskbar = Object.assign({}, main.defaults.taskbar, saved.taskbar)
                main.layout = merged
            } catch (e) { console.warn("sunshine4 desktop: the saved layout is damaged and was left alone:", e); return }
            main.loaded = true
        }
        onLoadFailed: { main.loaded = true; firstRun.restart() }
    }
    // first start: pin what is actually installed
    Timer {
        id: firstRun
        interval: 1500
        onTriggered: {
            const wanted = ["kitty", "foot", "org.kde.dolphin", "thunar", "zen", "firefox", "chromium", "org.kde.kate"]
            const found = wanted.filter(id => DesktopEntries.byId(id) !== null).slice(0, 4)
            main.change(l => { l.taskbar.pinned = found; if (l.items.length === 0) l.items = [{ id: "w1", type: "widget", widget: "clock", col: 1, row: 1, w: 3, h: 2, data: {} }] })
        }
    }
    // every change goes through here: a fresh object makes the views update, and it is saved shortly after
    function change(edit) {
        const next = JSON.parse(JSON.stringify(layout))
        edit(next)
        layout = next
        if (loaded) save.restart()
    }
    function persist() { if (loaded) save.restart() }
    Timer { id: save; interval: 250; onTriggered: store.setText(JSON.stringify(main.layout, null, 2) + "\n") }

    // ------------------------------------------------------------ actions
    function newId() { return "i" + Date.now().toString(36) + Math.floor(Math.random() * 1000) }
    function pin(appId) { change(l => { if (l.taskbar.pinned.indexOf(appId) < 0) l.taskbar.pinned.push(appId) }) }
    function unpin(appId) { change(l => { l.taskbar.pinned = l.taskbar.pinned.filter(p => p !== appId) }) }
    function removeItem(id) { change(l => { l.items = l.items.filter(i => i.id !== id) }) }
    function setTaskbar(key, value) { change(l => { l.taskbar[key] = value }) }
    function openEditor(tab, screenName) { drawerTab = tab; editScreen = screenName || (Quickshell.screens.length ? Quickshell.screens[0].name : ""); editing = true }
    function launch(appId) { const e = DesktopEntries.byId(appId); if (e) e.execute(); else console.warn("sunshine4: no application", appId) }

    IpcHandler {
        target: "desktop"
        function edit(): void { if (main.editing) main.editing = false; else main.openEditor("widgets", "") }
        function widgets(): void { main.openEditor("widgets", "") }
        function taskbar(): void { main.openEditor("taskbar", "") }
        function done(): void { main.editing = false }
        function addWidget(id: string): void { const s = surfaces.instances[0]; if (s) s.content.addWidget(id, -1, -1) }
        function layout(): string { return JSON.stringify(main.layout) }
    }

    Variants {
        id: surfaces
        model: Quickshell.screens
        DesktopSurface { required property var modelData; screen: modelData; desk: main }
    }
    Variants {
        model: main.layout.taskbar.enabled ? Quickshell.screens : []
        Taskbar { required property var modelData; screen: modelData; desk: main }
    }
}
