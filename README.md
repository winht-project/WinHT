# WinHT

WinHT is a Windows 11 look for KDE Plasma 6.8, in light and dark. It changes
the colours, title bars, buttons, cursors, icons and fonts, and adds a taskbar
with a Start menu, a desktop with a Recycle Bin, a File Explorer, a lock screen,
a sign-in screen and a Settings app. The browser prototype in the root of this
repository (`index.html`) shows the same desktop without installing anything.

## What's included

- **Taskbar and Start menu**: a bottom panel with a Start button, search, pinned
  apps, system tray and clock, as in Windows 11.
- **Desktop**: Windows-style right-click menus, icon highlights, and a Recycle
  Bin icon (empty and full, with Open, Empty and Properties).
- **File Explorer**: tabs, the two rows of buttons, sidebar, This PC, and
  details or icon views. It is the default for opening folders.
- **Lock and sign-in screens**: the clock, then the sign-in box over a blurred
  wallpaper.
- **Settings**: Personalization, File Explorer options, and other pages that
  open KDE's own settings.

## Install

You need KDE Plasma 6.8 or newer. The File Explorer and Settings also need
PySide6 (`python3-pyside6` on Fedora).

From a copy of this repository:

    kde/install.sh light        # or: kde/install.sh dark

Or from the archive, in the folder you saved it to:

    tar xzf winht-kde.tar.gz && winht-kde/install.sh light

Then log out and back in. The install needs no administrator password and only
writes to your home folder. Keep the folder, or the archive, so you can uninstall
later.

Useful options: `--icons-only` or `--labels` for the taskbar, `--keep-taskbar`,
`--keep-dolphin`, `--keep-file-manager`, `--keep-lockscreen`, `--no-font` and
`--soft-text`. See `kde/README.md` for what each one does.

### Sign-in screen

The sign-in screen belongs to the system, so it has its own installer and asks
for your administrator password:

    sh kde/login/install.sh                    # with your desktop's wallpaper
    sh kde/login/install.sh --picture FILE     # with another picture
    sh kde/login/install.sh --own-picture      # with the theme's own picture

On Fedora 44 and later, sign-in uses Plasma Login, which can't be themed. Add
`--switch-to-sddm` to switch to SDDM, which can be.

## Uninstall

    kde/login/install.sh uninstall    # only if you installed the sign-in screen
    kde/install.sh uninstall          # goes back to your previous look and removes WinHT

Then log out and back in.

## More

- `kde/README.md`: the details of each part, and the known limits.
- `kde/install.sh`, `kde/login/install.sh`: the installers, with their options.
- `tools/`: the scripts that build the theme files from `css/`.
