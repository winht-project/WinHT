# WinHT: keeps KDE's panel menu off for plain right-clicks on the taskbar, so
# only WinHT's taskbar menu opens. Shift + right-click still opens KDE's.
# Plasma reads this file before it starts; install.sh puts it here.
# Plasma writes its own copy of these settings back as it closes, and a
# Global Theme's layout can lay out the taskbar without taskbar.sh, so this
# sets them again at each login, before Plasma reads them.
winht_rc=plasma-org.kde.plasma.desktop-appletsrc
if grep -q '^plugin=winht.start$' "${XDG_CONFIG_HOME:-$HOME/.config}/$winht_rc" 2>/dev/null; then
  for winht_key in "add widgets" _context configure remove; do
    kwriteconfig6 --file "$winht_rc" --group ActionPlugins --group 1 --group "RightButton;NoModifier" --key "$winht_key" false
  done
  kwriteconfig6 --file "$winht_rc" --group ActionPlugins --group 1 --key "RightButton;ShiftModifier" org.kde.contextmenu
elif [ "$(kreadconfig6 --file "$winht_rc" --group ActionPlugins --group 1 --key "RightButton;ShiftModifier" 2>/dev/null)" = org.kde.contextmenu ]; then
  # WinHT's Start button is gone: give KDE's menu its right-click back.
  for winht_key in "add widgets" _context configure remove; do
    kwriteconfig6 --file "$winht_rc" --group ActionPlugins --group 1 --group "RightButton;NoModifier" --key "$winht_key" --delete
  done
  kwriteconfig6 --file "$winht_rc" --group ActionPlugins --group 1 --key "RightButton;ShiftModifier" --delete
fi
unset winht_rc winht_key
