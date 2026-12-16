# WinHT: keeps the desktop's Windows 11 right-click menu in step with Plasma.
# Plasma reads this file before it starts; install.sh puts it here.
if [ -x "${XDG_DATA_HOME:-$HOME/.local/share}/winht-desktop/patch.sh" ]; then
  "${XDG_DATA_HOME:-$HOME/.local/share}/winht-desktop/patch.sh" >/dev/null 2>&1 || true
fi
