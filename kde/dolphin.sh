#!/bin/sh
# Lays out Dolphin, KDE's file manager, like Windows 11's File Explorer: two rows
# of buttons, a details list with File Explorer's columns, small rows and a
# status bar.
#   kde/dolphin.sh         change Dolphin, after saving its current settings
#   kde/dolphin.sh undo    go back to the saved settings
# Reopen Dolphin to see it. The colours and icons come from the WinHT theme.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
data=${XDG_DATA_HOME:-$HOME/.local/share}
config=${XDG_CONFIG_HOME:-$HOME/.config}
saved=${XDG_STATE_HOME:-$HOME/.local/state}/winht-dolphin
layout=$data/kxmlgui5/dolphin/dolphinui.rc
window=${XDG_STATE_HOME:-$HOME/.local/state}/dolphinstaterc
view=$data/dolphin/view_properties/global/.directory
none='(none)'

# The system's font in File Explorer's size. Not Selawik, because it has no narrow
# space, which times in some languages use, and KDE then draws those lines lower.
font=$(kreadconfig6 --file kdeglobals --group General --key font | cut -d, -f1)

# Every setting this changes: file|group|key|value.
settings() {
  cat <<END
dolphinrc|General|ShowStatusBar|FullWidth
dolphinrc|General|ShowSelectionToggle|false
dolphinrc|DetailsMode|IconSize|16
dolphinrc|DetailsMode|PreviewSize|16
dolphinrc|DetailsMode|LeftPadding|8
dolphinrc|DetailsMode|ExpandableFolders|false
dolphinrc|DetailsMode|UseSystemFont|false
dolphinrc|DetailsMode|ViewFont|${font:-Noto Sans},9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1
dolphinrc|PlacesPanel|IconSize|16
dolphinrc|ContentDisplay|UseShortRelativeDates|false
$view|Dolphin|Version|4
$view|Dolphin|ViewMode|1
$view|Dolphin|VisibleRoles|CustomizedDetails,Details_text,Details_modificationtime,Details_type,Details_size
$view|Dolphin|HeaderColumnWidths|256,144,120,80
END
}

case "${1-}" in
  undo)
    [ -d "$saved" ] || exit 0
    while IFS='|' read -r file group key value old; do
      # Anything changed since then is the user's own choice.
      if [ "$(kreadconfig6 --file "$file" --group "$group" --key "$key")" != "$value" ]; then continue; fi
      if [ "$old" = "$none" ]; then
        kwriteconfig6 --file "$file" --group "$group" --key "$key" --delete
      else
        kwriteconfig6 --file "$file" --group "$group" --key "$key" -- "$old"
      fi
    done <"$saved/settings"
    if [ -f "$saved/dolphinui.rc" ]; then
      cp "$saved/dolphinui.rc" "$layout"
    else
      rm -f "$layout"
    fi
    if [ -f "$saved/window" ]; then
      kwriteconfig6 --file "$window" --group State --key State -- "$(cat "$saved/window")"
    fi
    rm -r "$saved"
    echo "Put Dolphin back as it was."
    exit ;;
  '') ;;
  *) echo "Usage: $0 [undo]" >&2; exit 2 ;;
esac

# Only the first run saves, so running this twice doesn't lose the original.
if [ ! -d "$saved" ]; then
  mkdir -p "$saved"
  settings | while IFS='|' read -r file group key value; do
    echo "$file|$group|$key|$value|$(kreadconfig6 --file "$file" --group "$group" --key "$key" --default "$none")"
  done >"$saved/settings"
  if [ -f "$layout" ]; then cp "$layout" "$saved/dolphinui.rc"; fi
fi

# The remembered window layout would put both rows of buttons on one line. This one
# has two rows, with the sidebar as the only panel.
if [ -n "$(kreadconfig6 --file "$window" --group State --key State)" ]; then
  if [ ! -f "$saved/window" ]; then kreadconfig6 --file "$window" --group State --key State >"$saved/window"; fi
  if ! cmp -s "$here/dolphin/dolphinui.rc" "$layout"; then
    kwriteconfig6 --file "$window" --group State --key State -- "$(cat "$here/dolphin/window-state")"
  fi
fi

mkdir -p "$(dirname "$layout")" "$(dirname "$view")"
cp "$here/dolphin/dolphinui.rc" "$layout"
settings | while IFS='|' read -r file group key value; do
  kwriteconfig6 --file "$file" --group "$group" --key "$key" -- "$value"
done
echo "Laid out Dolphin like File Explorer. To go back: $0 undo"
