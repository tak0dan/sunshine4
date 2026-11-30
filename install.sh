#!/usr/bin/env bash
# Installs Sunshine4 for the current user on top of end-4's dotfiles (no root needed).
#   ./install.sh [--no-autostart] [--no-start]          remove again with: ./install.sh --uninstall
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
app="${XDG_DATA_HOME:-$HOME/.local/share}/sunshine4/app"
bin="$HOME/.local/bin/sunshine4"

if [ "${1:-}" = --uninstall ]; then
  [ -x "$bin" ] && { "$bin" stop || true; "$bin" autostart off || true; }
  rm -rf "$app" "$bin"
  echo "Sunshine4 is removed. Your layout stays in ~/.config/sunshine4 (delete it if you do not want it)."
  exit 0
fi

command -v qs >/dev/null || { echo "Quickshell (qs) is needed. On Arch: install quickshell-git or illogical-impulse-quickshell-git." >&2; exit 1; }
python3 -c 'import tomllib' || { echo "Python 3.11 or newer is needed." >&2; exit 1; }
[ -d "$HOME/.config/quickshell/ii" ] || echo "note: end-4's shell was not found; the launcher and wallpaper entries will do nothing"

rm -rf "$app.new"; mkdir -p "$app.new" "$(dirname "$bin")"
cp -r "$here/bin" "$here/core" "$here/addons" "$app.new/"
rm -rf "$app"; mv "$app.new" "$app"
ln -sf "$app/bin/sunshine4" "$bin"

case " $* " in *" --no-autostart "*) ;; *) "$bin" autostart on || echo "note: autostart was not set up" ;; esac
case " $* " in *" --no-start "*) ;; *) if [ -n "${WAYLAND_DISPLAY:-}" ]; then "$bin" restart; fi ;; esac
echo "Sunshine4 is installed. Right-click the desktop, or run: sunshine4 ipc desktop edit"
