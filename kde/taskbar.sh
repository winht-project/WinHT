#!/bin/sh
# Lays out the panel at the bottom of the screen like WinHT's taskbar: 48px
# tall, attached to the screen's edge, with the WinHT Start icon and a labelled
# button for each window. Pinned apps, the system tray and the clock are kept.
#   kde/taskbar.sh            change the panel, after saving its current layout
#   kde/taskbar.sh icons      the same, with only icons for windows
#   kde/taskbar.sh labels     the same, with icons and text (what you get first)
#   kde/taskbar.sh undo       go back to the saved layout
#   kde/taskbar.sh remove     the same, or swap in KDE's menu if nothing was saved
#   kde/taskbar.sh menu       only turn KDE's panel menu off for plain right-clicks
# Run kde/install.sh first. Its uninstall uses "remove".
set -eu

here=$(cd "$(dirname "$0")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
saved=${XDG_STATE_HOME:-$HOME/.local/state}/winht-taskbar
files='plasma-org.kde.plasma.desktop-appletsrc plasmashellrc'

# KDE's D-Bus tool has a different name on each distribution.
run_script() {
  for tool in qdbus-qt6 qdbus6 /usr/lib/qt6/bin/qdbus qdbus; do
    if command -v "$tool" >/dev/null; then
      "$tool" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"
      return
    fi
  done
  echo "qdbus isn't installed"
}

# Plasma writes its settings as it closes, KDE's menu entries included, so
# changes to them only last if Plasma is closed while they are made. This
# closes it, runs the given command and starts it again.
with_plasma_closed() {
  service=
  if systemctl --user is-active -q plasma-plasmashell.service 2>/dev/null; then
    service=yes
    systemctl --user stop plasma-plasmashell.service
  else
    kquitapp6 plasmashell >/dev/null 2>&1 || true
  fi
  tries=0
  while pgrep -u "$(id -u)" -x plasmashell >/dev/null && [ $tries -lt 20 ]; do sleep 0.5; tries=$((tries + 1)); done
  "$@"
  if [ -n "$service" ]; then
    systemctl --user start plasma-plasmashell.service
  else
    setsid plasmashell >/dev/null 2>&1 &
  fi
}

put_back() {
  for file in $files; do
    if [ -f "$saved/$file" ]; then cp "$saved/$file" "$config/$file"; fi
  done
  rm -r "$saved"
}

undo() {
  with_plasma_closed put_back
  echo "Put the panel back as it was."
}

# WinHT's Start button draws Windows 11's right-click menu for the taskbar.
# KDE's own would open on top of it, so its entries are turned off for plain
# right-clicks and moved to Shift + right-click. Plasma reads this as it
# starts and writes its own copy back as it closes, so run this through
# with_plasma_closed: written while Plasma runs, it is undone at sign-out.
kde_menu() {
  set -- "$1" --file plasma-org.kde.plasma.desktop-appletsrc --group ActionPlugins --group 1
  if [ "$1" = off ]; then
    shift
    for key in "add widgets" _context configure remove; do
      kwriteconfig6 "$@" --group "RightButton;NoModifier" --key "$key" false
    done
    kwriteconfig6 "$@" --key "RightButton;ShiftModifier" org.kde.contextmenu
  else
    shift
    for key in "add widgets" _context configure remove; do
      kwriteconfig6 "$@" --group "RightButton;NoModifier" --key "$key" --delete
    done
    kwriteconfig6 "$@" --key "RightButton;ShiftModifier" --delete
  fi
}

case "${1-}" in
  undo)
    [ -d "$saved" ] || { echo "There is no saved layout to go back to." >&2; exit 1; }
    undo
    exit ;;
  menu)
    with_plasma_closed kde_menu off
    echo "KDE's panel menu now opens with Shift + right-click only."
    exit ;;
  remove)
    # The saved layout is from before KDE's menu was turned off, so going
    # back to it turns it on again.
    grep -q '^plugin=winht.start$' "$config/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null || { with_plasma_closed kde_menu on; rm -rf "$saved"; exit 0; }
    if [ -d "$saved" ] && ! grep -q '^plugin=winht.start$' "$saved/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null; then
      undo
      exit
    fi
    result=$(run_script '
      panels().forEach(function (panel) {
        panel.widgets("winht.start").forEach(function (widget) {
          var index = widget.index;
          widget.remove();
          panel.addWidget("org.kde.plasma.kickoff").index = index;
        });
      });
      print("done");') || true
    case "$result" in *done*) with_plasma_closed kde_menu on; echo "Put KDE's Start menu back on the panel."; rm -rf "$saved"; exit ;; esac
    echo "Could not change the panel: ${result:-no answer from Plasma}" >&2
    exit 1 ;;
  '' | icons | labels) ;;
  *) echo "Usage: $0 [icons|labels|menu|undo|remove]" >&2; exit 2 ;;
esac

# Only the first run saves, so running this twice doesn't lose the original.
if [ ! -d "$saved" ]; then
  mkdir -p "$saved"
  for file in $files; do
    if [ -f "$config/$file" ]; then cp "$config/$file" "$saved/$file"; fi
  done
fi

result=$(run_script "var buttons = '${1-}'; $(cat "$here/taskbar-buttons.js" "$here/taskbar.js")") || true

case "$result" in
  *done*) with_plasma_closed kde_menu off; echo "Laid out the taskbar. To go back: $0 undo" ;;
  *) echo "Could not change the panel: ${result:-no answer from Plasma}" >&2; exit 1 ;;
esac
