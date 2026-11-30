// What every addon gets: colours that follow end-4's wallpaper theme, folders, and helpers.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: api
    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/sunshine4"
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || home + "/.local/state") + "/sunshine4"
    readonly property string themeFile: (Quickshell.env("XDG_STATE_HOME") || home + "/.local/state") + "/quickshell/user/generated/colors.json"

    property var palette: ({})
    function pick(name, fallback) { return palette[name] !== undefined ? palette[name] : fallback }

    readonly property color background: pick("surface_container", "#231c24")
    readonly property color backgroundHigh: pick("surface_container_high", "#2e2630")
    readonly property color text: pick("on_surface", "#f1e9ee")
    readonly property color textDim: pick("on_surface_variant", "#c9bcc6")
    readonly property color primary: pick("primary", "#f5a97f")
    readonly property color onPrimary: pick("on_primary", "#3a1e10")
    readonly property color outline: pick("outline_variant", "#51454e")
    readonly property color danger: pick("error", "#ffb4ab")
    function glass(alpha) { return Qt.alpha(background, alpha) }

    FileView {
        path: api.themeFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { api.palette = JSON.parse(text()) } catch (e) {} }
    }

    function run(command) { Quickshell.execDetached(command) }
    // end-4's own shell: used for its launcher and wallpaper picker when they are there
    function endFour(target, action) { run(["qs", "-c", "ii", "ipc", "call", target, action]) }
}
