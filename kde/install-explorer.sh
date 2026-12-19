#!/bin/sh
# Updates just WinHT's File Explorer (including the copy progress window)
# for this user, without touching the rest of the theme. It only writes to
# your home folder and needs no administrator password.
#   sh install-explorer.sh          install from this checkout
#   sh install-explorer.sh --fetch  first download the latest version of this branch
# The File Explorer must have been installed once before with install.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
data=${XDG_DATA_HOME:-$HOME/.local/share}
branch=claude/busy-keller-naii81

if [ "${1:-}" = "--fetch" ]; then
  git -C "$here" fetch origin "$branch"
  git -C "$here" checkout "$branch"
  git -C "$here" merge --ff-only "origin/$branch"
fi

if ! python3 -c 'import PySide6.QtQuick, PySide6.QtSvg, PySide6.QtQuickControls2' 2>/dev/null; then
  echo "The file explorer needs PySide6 (python3-pyside6 on Fedora, pyside6 on Arch)." >&2
  exit 1
fi

# Replaced whole, as install.sh does, so no old files stay in use.
rm -rf "$data/winht-shared" "$data/winht-explorer"
cp -R "$here/shared" "$data/winht-shared"
cp -R "$here/explorer" "$data/winht-explorer"
find "$data/winht-explorer" "$data/winht-shared" -name __pycache__ -type d -prune -exec rm -rf {} +

if [ ! -f "$data/applications/winht-explorer.desktop" ]; then
  echo "Installed the files, but the File Explorer has no launcher yet. Run: sh $here/install.sh"
else
  echo "Done. Close any open File Explorer windows and open it again."
  echo "Copy something large to see the progress window."
fi
