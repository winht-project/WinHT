#!/bin/sh
# Installs the WinHT theme for this user. It needs no administrator password
# and only writes to your home folder.
#   install.sh light      install, then switch to WinHT Light and its taskbar
#   install.sh dark       the same with WinHT Dark
#   install.sh            install or update, without changing the current look
#   install.sh uninstall  go back to the look you had, and remove everything
# Options:
#   --icons-only          show windows on the taskbar as icons, without text
#   --labels              show them with text again
#   --keep-taskbar        leave the panel at the bottom of the screen as it is
#   --keep-dolphin        leave the file manager's buttons and columns as they are
#   --keep-file-manager   don't open folders in WinHT's File Explorer, or go back
#   --keep-lockscreen     leave the lock screen as it is, or go back to KDE's
#   --no-font             don't install the WinHT Sans font
#   --soft-text           keep your system's text smoothing
set -eu

here=$(cd "$(dirname "$0")" && pwd)
data=${XDG_DATA_HOME:-$HOME/.local/share}
config=${XDG_CONFIG_HOME:-$HOME/.config}
state=${XDG_STATE_HOME:-$HOME/.local/state}/winht-theme
# Where a global theme puts its settings. Terminals outside Plasma don't have it.
export XDG_CONFIG_DIRS="$config/kdedefaults:${XDG_CONFIG_DIRS:-/etc/xdg}"

usage() {
  echo "Usage: $0 [light|dark|uninstall] [--icons-only|--labels] [--keep-taskbar] [--keep-dolphin] [--keep-file-manager] [--keep-lockscreen] [--no-font] [--soft-text]" >&2
  exit 2
}

# The settings that make up a look: name, file, group and key.
settings='look kdeglobals KDE LookAndFeelPackage
colours kdeglobals General ColorScheme
widgets kdeglobals KDE widgetStyle
union kdeglobals KDE unionStyle
icons kdeglobals Icons Theme
cursors kcminputrc Mouse cursorTheme
plasma plasmarc Theme name
borders kwinrc org.kde.kdecoration2 library
decoration kwinrc org.kde.kdecoration2 theme'

# current NAME: that setting now.
current() {
  set -- $(echo "$settings" | grep "^$1 ")
  kreadconfig6 --file "$2" --group "$3" --key "$4"
}

# before NAME: that setting as it was before WinHT.
before() {
  if [ -f "$state/before" ]; then sed -n "s/^$1=//p" "$state/before" | grep -vi '^winht' || true; fi
}

is_winht() {
  case "$1" in [Ww]in[Hh][Tt]*) return 0 ;; *) return 1 ;; esac
}

check_plasma() {
  for tool in plasmashell kwriteconfig6 kreadconfig6 plasma-apply-lookandfeel; do
    command -v "$tool" >/dev/null || { echo "This theme needs KDE Plasma 6.8 or newer, and $tool isn't on this computer." >&2; exit 1; }
  done
  # Without "offscreen", plasmashell crashes when there is no screen to open.
  version=$(QT_QPA_PLATFORM=offscreen plasmashell --version 2>/dev/null | sed -n 's/^plasmashell \([0-9][0-9.]*\).*/\1/p')
  major=${version%%.*}
  minor=${version#*.}
  minor=${minor%%.*}
  if [ "${major:-0}" -lt 6 ] || { [ "$major" -eq 6 ] && [ "${minor:-0}" -lt 8 ]; }; then
    echo "Warning: this theme is made for Plasma 6.8 or newer, and you have ${version:-an unknown version}."
    echo "         Some parts may look wrong. To remove it: $0 uninstall"
  fi
}

has_union() {
  for folder in "$(qtpaths6 --plugin-dir 2>/dev/null || true)" /usr/lib/qt6/plugins /usr/lib64/qt6/plugins /usr/lib/*/qt6/plugins; do
    for plugin in "$folder"/styles/Union*.so; do
      if [ -e "$plugin" ]; then return 0; fi
    done
  done
  return 1
}

sharp="$config/fontconfig/conf.d/90-winht-sharp-text.conf"

fallback="$config/fontconfig/conf.d/60-winht-sans.conf"

# WinHT Sans: Microsoft's free Selawik, which has Segoe UI's widths, with hinting
# and more characters. tools/make-winht-font.py builds it.
install_font() {
  rm -rf "$data/fonts/selawik" # The download older versions of this made.
  mkdir -p "$data/fonts/winht-sans" "${fallback%/*}" "$state"
  cp "$here"/fonts/*.ttf "$here/fonts/OFL.txt" "$data/fonts/winht-sans/"
  cp "$here/fontconfig/60-winht-sans.conf" "$fallback"
  touch "$state/font"
  fc-cache "$data/fonts" 2>/dev/null || true
  # Greek, Cyrillic, arrows and symbols come from Noto Sans, as WinHT Sans has only Latin.
  if ! fc-list 'Noto Sans' family 2>/dev/null | grep -q .; then
    case "$(. /etc/os-release 2>/dev/null && echo "$ID $ID_LIKE")" in
      *fedora*) echo "For letters WinHT Sans doesn't have, install Noto Sans: sudo dnf install google-noto-sans-fonts" ;;
      *arch*) echo "For letters WinHT Sans doesn't have, install Noto Sans: sudo pacman -S noto-fonts" ;;
      *) echo "For letters WinHT Sans doesn't have, install the Noto Sans font." ;;
    esac
  fi
}

# WinHT's own file explorer.
install_explorer() {
  if ! python3 -c 'import PySide6.QtQuick, PySide6.QtSvg, PySide6.QtQuickControls2' 2>/dev/null; then
    echo "The file explorer needs PySide6 (python3-pyside6 on Fedora). Install it and run this again to add the explorer."
    return
  fi
  mkdir -p "$data/applications"
  # Replaced whole: cp -R into a folder that is already there copies into it,
  # as winht-explorer/explorer, and leaves the old files in use.
  rm -rf "$data/winht-shared" "$data/winht-explorer"
  cp -R "$here/shared" "$data/winht-shared"
  rm -rf "$data/winht-explorer"
  cp -R "$here/explorer" "$data/winht-explorer"
  cat >"$data/applications/winht-explorer.desktop" <<END
[Desktop Entry]
Type=Application
Name=File Explorer
Comment=Look through your files
Exec=python3 "$data/winht-explorer/explorer.py" %u
Icon=system-file-manager
Categories=Qt;System;FileTools;FileManager;
Keywords=files;folders;browse;
MimeType=inode/directory;
# The Recycle Bin (trash:/) comes as it is, not as KDE's kio-fuse copy of it.
X-KDE-Protocols=file,trash
StartupWMClass=winht-explorer
END
  # Settings shares winht-shared with File Explorer, so it is installed with it.
  rm -rf "$data/winht-settings"
  cp -R "$here/settings" "$data/winht-settings"
  cp "$here/taskbar-buttons.js" "$data/winht-settings/"
  cat >"$data/applications/winht-settings.desktop" <<END
[Desktop Entry]
Type=Application
Name=Settings
GenericName=WinHT Settings
Comment=Change how WinHT looks and works
Exec=python3 "$data/winht-settings/settings.py" %u
Icon=preferences-system
Categories=Qt;Settings;
Keywords=settings;preferences;theme;dark;light;taskbar;
StartupWMClass=winht-settings
END
}

# Opens folders, and the taskbar's file manager button, in WinHT's File Explorer.
# Only the first time, so it doesn't undo a later choice in System Settings.
folders() { kreadconfig6 --file "$config/mimeapps.list" --group "Default Applications" --key inode/directory; }
set_folders() { kwriteconfig6 --file mimeapps.list --group "Default Applications" --key inode/directory "$@"; }
shortcut() { kwriteconfig6 --file kglobalshortcutsrc --group services --group "$1" --key _launch "$2" $3; }

use_explorer() {
  if [ -f "$state/folders" ] || [ ! -f "$data/applications/winht-explorer.desktop" ]; then return; fi
  mkdir -p "$state"
  folders >"$state/folders"
  set_folders winht-explorer.desktop
  # Meta+E, if it still belongs to Dolphin.
  keys=$(kreadconfig6 --file kglobalshortcutsrc --group services --group org.kde.dolphin.desktop --key _launch)
  if [ -z "$keys" ] || [ "$keys" = Meta+E ]; then
    shortcut org.kde.dolphin.desktop none ""
    shortcut winht-explorer.desktop Meta+E ""
    touch "$state/meta-e"
  fi
}

drop_explorer() {
  if [ ! -f "$state/folders" ]; then return; fi
  if [ "$(folders)" = winht-explorer.desktop ]; then
    old=$(cat "$state/folders")
    if [ -n "$old" ]; then set_folders "$old"; else set_folders --delete; fi
  fi
  if [ -f "$state/meta-e" ]; then
    shortcut org.kde.dolphin.desktop "" --delete
    shortcut winht-explorer.desktop "" --delete
  fi
  rm -f "$state/folders" "$state/meta-e"
}

# KDE has no setting for the lock screen's look, but takes it from the desktop
# package that PLASMA_DEFAULT_SHELL names. This tells only KWin, which starts the
# lock screen, so the desktop itself stays KDE's. If the files are missing or
# broken, KDE uses its own lock screen.
lock="$config/systemd/user/plasma-kwin_wayland.service.d/winht-lockscreen.conf"

use_lockscreen() {
  mkdir -p "${lock%/*}"
  cat >"$lock" <<END
# From the WinHT theme. Delete this file and log out to get KDE's lock screen back.
[Service]
Environment=PLASMA_DEFAULT_SHELL=winht.lockscreen
END
  systemctl --user daemon-reload 2>/dev/null || true
}

drop_lockscreen() {
  if [ ! -f "$lock" ]; then return; fi
  rm -f "$lock"
  rmdir "${lock%/*}" 2>/dev/null || true
  systemctl --user daemon-reload 2>/dev/null || true
}

# Most cursors are other names for one picture (xterm for text, hand2 for
# pointer), kept as symbolic links. A copy made on Windows, where Git checks
# links out as small files holding the name, breaks them, and apps fall back to
# the old X cursor. This turns such files back into links.
relink_cursors() {
  for f in "$1"/*; do
    [ -f "$f" ] && [ ! -L "$f" ] && [ "$(wc -c <"$f")" -lt 100 ] || continue
    target=$(cat "$f")
    case $target in ''|*/*) continue ;; esac
    if [ -f "$1/$target" ]; then ln -sf "$target" "$f"; fi
  done
}

install_files() {
  mkdir -p "$data/color-schemes" "$data/kwin/decorations" "$data/plasma/look-and-feel" "$data/plasma/desktoptheme" \
    "$data/plasma/plasmoids" "$data/plasma/shells" "$data/icons/hicolor/scalable/apps" "$data/union/styles"
  remove_files
  cp "$here"/color-schemes/WinHT*.colors "$data/color-schemes/"
  cp "$here/icons/winht-start.svg" "$data/icons/hicolor/scalable/apps/"
  cp -R "$here/plasmoids/winht.start" "$data/plasma/plasmoids/"
  cp -R "$here/shells/winht.lockscreen" "$data/plasma/shells/"
  cp -R "$here/cursors/WinHT" "$data/icons/"
  relink_cursors "$data/icons/WinHT/cursors"
  cp -R "$here/union/winht" "$data/union/styles/"
  for mode in light dark; do
    cp -R "$here/icons/WinHT-$mode" "$data/icons/"
    cp -R "$here/decorations/winht-$mode" "$data/kwin/decorations/"
    cp -R "$here/desktoptheme/winht-$mode" "$data/plasma/desktoptheme/"
    cp -R "$here/look-and-feel/winht.$mode.desktop" "$data/plasma/look-and-feel/"
  done
  install_explorer
  install_desktop
}

# Windows 11's right-click menu on the desktop: desktop/patch.sh, again at each login.
install_desktop() {
  rm -rf "$data/winht-desktop"
  cp -R "$here/desktop" "$data/winht-desktop"
  chmod +x "$data/winht-desktop/patch.sh"
  mkdir -p "$config/plasma-workspace/env"
  cp "$here/desktop/login.sh" "$config/plasma-workspace/env/winht-desktop.sh"
  # Only WinHT's menu on a right-click on the taskbar, set again at each login.
  cp "$here/taskbar-login.sh" "$config/plasma-workspace/env/winht-taskbar.sh"
  "$data/winht-desktop/patch.sh" || echo "Could not give the desktop Windows 11's right-click menu."
}

remove_files() {
  if [ -f "$data/winht-desktop/patch.sh" ]; then sh "$data/winht-desktop/patch.sh" remove; fi
  rm -rf "$data/winht-desktop" "$config/plasma-workspace/env/winht-desktop.sh" "$config/plasma-workspace/env/winht-taskbar.sh"
  rm -rf "$data/winht-explorer" "$data/winht-shared" "$data/winht-settings" "$data/applications/winht-explorer.desktop" "$data/applications/winht-settings.desktop"
  rm -f "$data/color-schemes/WinHTLight.colors" "$data/color-schemes/WinHTDark.colors" "$data/icons/hicolor/scalable/apps/winht-start.svg"
  rm -rf "$data/plasma/plasmoids/winht.start" "$data/plasma/shells/winht.lockscreen" "$data/icons/WinHT" "$data/union/styles/winht"
  for mode in light dark; do
    rm -rf "$data/icons/WinHT-$mode" "$data/kwin/decorations/winht-$mode" "$data/plasma/desktoptheme/winht-$mode" "$data/plasma/look-and-feel/winht.$mode.desktop"
  done
}

# Goes back to the look from before. Breeze stands in for anything unknown.
restore_look() {
  was_winht=
  if is_winht "$(current look)"; then
    was_winht=yes
    look=$(before look)
    plasma-apply-lookandfeel --apply "${look:-org.kde.breeze.desktop}" ||
      plasma-apply-lookandfeel --apply org.kde.breeze.desktop || true
  fi
  # Then the parts that were chosen on their own.
  for name in colours widgets icons cursors plasma decoration; do
    now=$(current $name)
    old=$(before $name)
    if [ -z "$was_winht" ] && ! is_winht "$now" && [ "$name $now" != "widgets Union" ]; then continue; fi
    if [ -z "$old" ] && { is_winht "$now" || [ "$now" = Union ]; }; then
      case $name in
        colours) old=BreezeLight ;;
        widgets) old=Breeze ;;
        icons) old=breeze ;;
        cursors) old=breeze_cursors ;;
        plasma) old=default ;;
        decoration) old=Breeze ;;
      esac
    fi
    if [ -z "$old" ] || [ "$old" = "$now" ]; then continue; fi
    case $name in
      colours) plasma-apply-colorscheme "$old" || true ;;
      widgets) kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle "$old" ;;
      icons) kwriteconfig6 --notify --file kdeglobals --group Icons --key Theme "$old" ;;
      cursors) plasma-apply-cursortheme "$old" || true ;;
      plasma) plasma-apply-desktoptheme "$old" || true ;;
      decoration)
        borders=$(before borders)
        kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library "${borders:-org.kde.breeze}"
        kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme "$old"
        dbus-send --session --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true ;;
    esac
  done
  union=$(before union)
  if [ -n "$union" ]; then
    kwriteconfig6 --file kdeglobals --group KDE --key unionStyle "$union"
  else
    kwriteconfig6 --file kdeglobals --group KDE --key unionStyle --delete
  fi
}

action=
taskbar=yes
buttons=
dolphin=yes
explorer=yes
lockscreen=yes
font=yes
sharp_text=yes
for argument; do
  case "$argument" in
    light | dark | uninstall) [ -z "$action" ] || usage; action=$argument ;;
    --icons-only) buttons=icons ;;
    --labels) buttons=labels ;;
    --keep-taskbar) taskbar= ;;
    --keep-dolphin) dolphin= ;;
    --keep-file-manager) explorer= ;;
    --keep-lockscreen) lockscreen= ;;
    --no-font) font= ;;
    --soft-text) sharp_text= ;;
    *) usage ;;
  esac
done

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this as yourself, without sudo. It installs the theme for one user." >&2
  exit 1
fi

if [ "$action" = uninstall ]; then
  # The panel first, while the Start menu on it still exists.
  "$here/taskbar.sh" remove || echo "Could not put the panel back. Right-click the Start button > Show Alternatives to choose KDE's menu."
  "$here/dolphin.sh" undo || echo "Could not put Dolphin back. You can try again with $here/dolphin.sh undo"
  restore_look
  drop_lockscreen
  drop_explorer
  sh "$here/desktop/recycle-bin.sh" remove
  remove_files
  rm -f "$config/winht/explorer.conf" "$config/winht/explorer.conf.moved" "$config/winht/settings.ini" "$sharp"
  rmdir "$config/winht" 2>/dev/null || true
  if [ -f "$state/font" ]; then
    rm -rf "$data/fonts/selawik" "$data/fonts/winht-sans" "$fallback"
    fc-cache "$data/fonts" 2>/dev/null || true
  fi
  rm -rf "$state"
  echo "Removed WinHT. Log out and back in to finish."
  exit
fi

check_plasma
# Only before the first switch to WinHT, so updating doesn't lose the original.
if [ ! -f "$state/before" ] && ! is_winht "$(current look)"; then
  mkdir -p "$state"
  echo "$settings" | while read -r name file group key; do
    echo "$name=$(kreadconfig6 --file "$file" --group "$group" --key "$key")"
  done >"$state/before"
fi
install_files
if [ -n "$font" ]; then install_font; fi
if [ -n "$sharp_text" ]; then
  mkdir -p "${sharp%/*}"
  cp "$here/fontconfig/90-winht-sharp-text.conf" "$sharp"
else
  rm -f "$sharp"
fi
# Always, unless --keep-lockscreen: the Global Theme is often chosen later, in
# System Settings, and that doesn't run this again.
if [ -z "$lockscreen" ]; then
  drop_lockscreen
else
  use_lockscreen
fi
if [ -z "$explorer" ]; then
  drop_explorer
elif [ -n "$action" ] || is_winht "$(current look)"; then
  use_explorer
fi
# The Recycle Bin on the desktop: always with "light" or "dark", and otherwise
# once, so an update doesn't bring back one that was removed on purpose.
if [ -n "$action" ] || [ ! -f "$state/recycle-bin" ]; then
  if sh "$here/desktop/recycle-bin.sh"; then
    mkdir -p "$state" && : >"$state/recycle-bin"
  else
    echo "Could not add the Recycle Bin to the desktop. You can try again with sh $here/desktop/recycle-bin.sh"
  fi
fi
# Which style the Union engine uses. It has no effect until a WinHT theme, or
# System Settings, turns Union on.
kwriteconfig6 --file kdeglobals --group KDE --key unionStyle winht
echo "Installed WinHT Light and WinHT Dark."

if [ -z "$action" ]; then
  echo "Choose one in System Settings > Colors & Themes > Global Theme."
  exit
fi

plasma-apply-lookandfeel --apply "winht.$action.desktop"
if ! has_union; then
  kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
  echo "Buttons and menus in apps keep KDE's look, because Plasma's Union style isn't installed."
  echo "If your system has a plasma-union package, install it and run this again."
fi
if [ -n "$taskbar" ]; then
  "$here/taskbar.sh" $buttons || echo "The rest of the theme is installed. You can try the taskbar again with $here/taskbar.sh"
fi
if [ -n "$dolphin" ]; then
  "$here/dolphin.sh" || echo "Dolphin could not be changed. You can try again with $here/dolphin.sh"
fi
echo "Log out and back in to see all of it. To remove it: $0 uninstall"
