//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// Sunshine4: loads the enabled addons. It runs beside end-4's shell and changes none of its files.
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    property var addons: []
    property var live: []
    property var failures: ({})

    SunshineApi { id: shared }
    // updates are applied by `sunshine4 restart`; reloading while files are being replaced can leave the shell unresponsive
    Component.onCompleted: Quickshell.watchFiles = false

    function rebuild() {
        for (const object of live) object.destroy()
        live = []
        const made = [], failed = {}
        for (const addon of addons) {
            const component = Qt.createComponent("file://" + addon.entry)
            const finish = () => {
                if (component.status === Component.Error) { failed[addon.id] = component.errorString(); console.warn("sunshine4: addon", addon.id, "failed:", component.errorString()); return }
                const object = component.createObject(root, { api: shared, addonDir: addon.dir })
                if (object === null) { failed[addon.id] = "could not be created: " + component.errorString(); console.warn("sunshine4: addon", addon.id, failed[addon.id]); return }
                made.push(object)
                console.log("sunshine4: addon", addon.id, addon.version, "loaded")
            }
            finish()
        }
        live = made
        failures = failed
    }

    // the list is written by the `sunshine4` command and read again whenever it changes
    FileView {
        path: shared.stateDir + "/registry.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const next = JSON.parse(text()).addons
                if (JSON.stringify(next) !== JSON.stringify(root.addons)) { root.addons = next; root.rebuild() }
            } catch (e) { console.warn("sunshine4: the addon list is damaged:", e) }
        }
        onLoadFailed: console.warn("sunshine4: no addon list yet; run `sunshine4 start`")
    }

    IpcHandler {
        target: "sunshine4"
        function status(): string { return JSON.stringify({ loaded: root.addons.map(a => a.id).filter(i => !(i in root.failures)), failed: root.failures }) }
    }
}
