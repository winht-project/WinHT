#!/bin/sh
# Puts the Recycle Bin on the desktop, as Windows 11 does. It is a link to
# KDE's trash:/ folder: KDE shows its full icon when the trash has something in
# it, and the empty one (EmptyIcon) when it hasn't. Double-clicking opens it.
# install.sh runs this, and it also works on its own, with nothing else from WinHT:
#   sh recycle-bin.sh          add it, unless the desktop already has a trash link,
#                              and set its icon to full or empty
#   sh recycle-bin.sh remove   remove the one WinHT added
set -u

desktop=$(xdg-user-dir DESKTOP 2>/dev/null) || desktop=
# Without a desktop folder set up, xdg-user-dir answers with the home folder.
if [ -z "$desktop" ] || [ "$desktop" = "$HOME" ]; then desktop=$HOME/Desktop; fi
file=$desktop/recycle-bin.desktop
trash=${XDG_DATA_HOME:-$HOME/.local/share}/Trash

# The icon is full or empty by Empty= in trashrc, which only KDE's own trash
# keeps up to date. Set it from what is really in the bin, then touch the link
# so the desktop reads it again.
set_icon() {
  command -v kwriteconfig6 >/dev/null 2>&1 || return 0
  if [ -n "$(ls -A "$trash/files" 2>/dev/null)" ]; then empty=false; else empty=true; fi
  kwriteconfig6 --file trashrc --group Status --key Empty "$empty"
  touch "$1"
}

if [ "${1:-}" = remove ]; then
  if grep -qx 'X-WinHT=recycle-bin' "$file" 2>/dev/null; then
    rm -f "$file"
    echo "Removed the Recycle Bin from the desktop."
  fi
  exit 0
fi

if ! mkdir -p "$desktop"; then
  echo "Could not make the desktop folder $desktop." >&2
  exit 1
fi
# KDE's own "Add trash icon", or an earlier one: one is enough.
for link in "$desktop"/*.desktop; do
  [ -f "$link" ] || continue
  if grep -qx 'URL=trash:/' "$link" && grep -qx 'Type=Link' "$link"; then
    set_icon "$link"
    echo "The desktop already has a Recycle Bin: $link"
    exit 0
  fi
done
cat >"$file" <<'LINK' || exit 1
[Desktop Entry]
Type=Link
Name=Recycle Bin
Icon=user-trash-full
EmptyIcon=user-trash
URL=trash:/
X-WinHT=recycle-bin
LINK
# KDE asks before opening a launcher on the desktop that isn't executable.
chmod +x "$file"
# KDE's trash keeps its files here; making it now lets the bin open while empty.
mkdir -p "$trash/files" "$trash/info"
set_icon "$file"
echo "Added the Recycle Bin to the desktop: $file"
