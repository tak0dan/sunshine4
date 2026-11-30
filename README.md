# Sunshine4

Addons for [end-4's dotfiles](https://github.com/end-4/dots-hyprland) (illogical-impulse). Sunshine4 runs as its own Quickshell shell
**beside** end-4's, so it changes none of end-4's files, survives its updates, and removing it leaves everything as it was.

## The Sunshine Desktop addon

Hyprland keeps tiling your windows; underneath them you get a desktop.

![desktop grid](docs/grid.png)

* **Grid**: applications, widgets and the files of `~/Desktop`. Drag to move; it snaps to cells; two icons swap places.
* **Right-click** the desktop: add an application or widget, new note, terminal, arrange icons, show the grid, icon size, wallpaper,
  taskbar settings. Right-click an item for its own options.
* **Widgets menu** (the ▦ button, or **Super+Ctrl+D**): drag clock, calendar, system monitor, note or media player onto the grid.
* **Taskbar**: launcher, pinned applications (right-click unpins), open windows (middle-click closes, right-click pins), tray, widgets
  button, clock. Choose the edge, the size and auto-hide, switch parts off and drag them into your order.

Colours follow end-4's wallpaper theme. The layout is one file: `~/.config/sunshine4/desktop.json`.

![right-click menu](docs/menu.png)

## Install

```
git clone https://github.com/tak0dan/sunshine4 && cd sunshine4 && ./install.sh
```

Installs for your user only. It adds one guarded line to your `hyprland.lua` (or `hyprland.conf`), keeping a copy as
`*.before-sunshine4`. `./install.sh --uninstall` removes everything. Sunshine OS ships it as a package.

## Managing addons

```
sunshine4 status | addons | doctor
sunshine4 enable|disable ID
sunshine4 install DIR|GIT-URL      # an addon is a program: install only ones you trust
sunshine4 update | remove ID
sunshine4 start | stop | restart | autostart on|off
```

## Writing an addon

A folder with `addon.toml` (`id`, `name`, `version`, `description`, `entry`) and a QML file whose root declares:

```qml
import Quickshell
Scope {
    required property var api        // colours, folders, api.run([...]), api.endFour(target, action)
    required property string addonDir
}
```

A mistake in one addon is reported by `sunshine4 status`; the others keep running.

## Limits

* Desktop files cannot yet be dragged onto folders, and there is no multi-selection.
* Extra monitors get their own grid; `~/Desktop` files show on the first one.

Tests: `tests/run.sh` (addon manager). The interface is tested in a headless compositor with a virtual pointer.
