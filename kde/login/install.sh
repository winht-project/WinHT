#!/bin/sh
# Puts WinHT's Windows 11 sign-in screen on the screen you see after starting the
# computer. That screen belongs to the whole system, so this asks for your
# administrator password (sudo).
#   sh install.sh                    install or update, with your desktop's wallpaper
#   sh install.sh --picture FILE     with this picture instead
#   sh install.sh --own-picture      with the theme's own picture
#   sh install.sh --switch-to-sddm   also start using SDDM, if Plasma Login is in use
#   sh install.sh uninstall          go back to how it was
# Nothing changes until you log out or restart. To see it first, without logging
# out: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/winht
set -eu

here=$(cd "$(dirname "$0")" && pwd)
theme=/usr/share/sddm/themes/winht
conf=/etc/sddm.conf.d/zz-winht.conf
state=/var/lib/winht-login

usage() {
  echo "Usage: sh $0 [uninstall] [--picture FILE | --own-picture] [--switch-to-sddm]" >&2
  exit 2
}

remove=
picture=
own=
switch=
while [ $# -gt 0 ]; do
  case "$1" in
    uninstall) remove=yes ;;
    --picture) [ $# -ge 2 ] || usage; picture=$(realpath "$2"); shift ;;
    --own-picture) own=yes ;;
    --switch-to-sddm) switch=yes ;;
    *) usage ;;
  esac
  shift
done

if [ "$(id -u)" != 0 ]; then
  echo "The sign-in screen is shared by everyone on this computer, so it needs your password."
  exec sudo sh "$here/install.sh" ${remove:+uninstall} ${picture:+--picture "$picture"} ${own:+--own-picture} ${switch:+--switch-to-sddm}
fi

# The person who ran this, whose wallpaper and font are used.
person=${SUDO_USER:-root}
home=$(getent passwd "$person" | cut -d: -f6)

# Which program shows the sign-in screen: sddm, plasmalogin or another.
manager() {
  link=/etc/systemd/system/display-manager.service
  if [ -L "$link" ]; then basename "$(readlink -f "$link")" .service; else echo none; fi
}

if [ -n "$remove" ]; then
  rm -rf "$theme"
  rm -f "$conf"
  if [ -f "$state/switched" ]; then
    systemctl disable sddm.service >/dev/null 2>&1 || true
    systemctl enable --force plasmalogin.service
    echo "Plasma Login will show the sign-in screen again."
  fi
  rm -rf "$state"
  echo "Removed WinHT's sign-in screen. KDE's comes back after you restart."
  exit 0
fi

# The desktop's wallpaper, from Plasma's own settings. A KDE wallpaper is a
# folder with the picture in several sizes; the widest is taken.
wallpaper() {
  file="$home/.config/plasma-org.kde.plasma.desktop-appletsrc"
  [ -f "$file" ] || return 0
  image=$(sed -n 's/^Image=//p' "$file" | head -n 1)
  image=${image#file://}
  [ -n "$image" ] || return 0
  if [ -d "$image" ]; then
    ls "$image"/contents/images/*.* 2>/dev/null | awk -F/ '{ w = $NF + 0; if (w >= best) { best = w; pick = $0 } } END { if (pick) print pick }'
  elif [ -f "$image" ]; then
    echo "$image"
  fi
}

case "$(manager)" in
  sddm) ;;
  plasmalogin)
    if [ -z "$switch" ]; then
      cat <<END
This computer uses Plasma Login for its sign-in screen, which can't be themed.
The theme is installed for SDDM, KDE's earlier sign-in program, but isn't shown yet.
To use it, run this again with --switch-to-sddm. That installs SDDM if needed and
starts using it after a restart. "sh install.sh uninstall" goes back to Plasma Login.
END
    fi
    ;;
  *)
    if [ -z "$switch" ]; then
      echo "This computer doesn't use SDDM for its sign-in screen ($(manager)). The theme is installed but won't show until it does; --switch-to-sddm makes the change."
    fi
    ;;
esac

if ! command -v sddm >/dev/null 2>&1 && [ -n "$switch" ]; then
  echo "Installing SDDM..."
  dnf install -y sddm
fi

echo "Installing the theme in $theme..."
rm -rf "$theme.new"
mkdir -p "${theme%/*}"
cp -R "$here/winht" "$theme.new"
mkdir -p "$theme.new/fonts"

# The theme's font, or Selawik if it is on this computer, as the sign-in screen can't see your fonts.
for font in "$here"/../fonts/*.ttf "$here/../fonts/OFL.txt" /usr/share/fonts/*/selawk*.ttf; do
  [ -f "$font" ] && cp "$font" "$theme.new/fonts/"
done

if [ -z "$own" ] && [ -z "$picture" ]; then picture=$(wallpaper); fi
if [ -n "$picture" ] && [ -f "$picture" ]; then
  extension=${picture##*.}
  cp "$picture" "$theme.new/wallpaper.$extension"
  sed -i "s/^background=.*/background=wallpaper.$extension/" "$theme.new/theme.conf"
  echo "Using your picture: $picture"
else
  echo "Using the theme's own picture."
fi

chmod -R a+rX "$theme.new"
rm -rf "$theme"
mv "$theme.new" "$theme"
command -v restorecon >/dev/null 2>&1 && restorecon -R "$theme" || true

# Files in sddm.conf.d are read in order, so this one comes after KDE's.
mkdir -p "${conf%/*}"
cat >"$conf" <<END
# From the WinHT theme. Delete this file, or run its install.sh uninstall, for KDE's sign-in screen.
[Theme]
Current=winht
END
if grep -qs '^Current=' /etc/sddm.conf; then
  echo "Note: /etc/sddm.conf chooses its own theme, which wins over this one. Remove its Current= line to see WinHT's."
fi

if [ -n "$switch" ] && [ "$(manager)" != sddm ]; then
  mkdir -p "$state"
  [ "$(manager)" = plasmalogin ] && touch "$state/switched"
  systemctl disable "$(manager).service" >/dev/null 2>&1 || true
  systemctl enable --force sddm.service
  echo "SDDM will show the sign-in screen from the next restart."
fi

echo "Done. You'll see it after you restart, or after logging out."
