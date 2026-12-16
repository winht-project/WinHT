# WinHT

> [!WARNING]
> **This is a vibecoded project.**
> **Please do not run this on bare metal.** Try it in a virtual machine first.

WinHT is a Windows 11 look for KDE Plasma, in light and dark. It changes the
colours, title bars, buttons, cursors, icons and fonts, and adds a taskbar with
a Start menu, a desktop with a Recycle Bin, a File Explorer, a lock screen, a
sign-in screen and a Settings app.

![WinHT Light on KDE Plasma 6.8.3](docs/screenshots/desktop-light.png)

## Screenshots

All screenshots were taken on a virtual Arch Linux desktop (a container with a
virtual Wayland display) running KDE Plasma 6.8.3, after `bash install.sh light`
or `bash install.sh dark` and logging back in. Nothing was edited afterwards.

### Light

| Start menu | Desktop right-click menu |
| --- | --- |
| ![Start menu, light](docs/screenshots/start-menu-light.png) | ![Desktop menu, light](docs/screenshots/desktop-menu-light.png) |
| **File Explorer** | **Settings** |
| ![File Explorer, light](docs/screenshots/explorer-light.png) | ![Settings, light](docs/screenshots/settings-light.png) |

### Dark

![WinHT Dark desktop](docs/screenshots/desktop-dark.png)

| Start menu | File Explorer |
| --- | --- |
| ![Start menu, dark](docs/screenshots/start-menu-dark.png) | ![File Explorer, dark](docs/screenshots/explorer-dark.png) |

## Requirements

- KDE Plasma 6.8.3
- PySide6 for the File Explorer and Settings apps (`pyside6` on Arch,
  `python3-pyside6` on Fedora)
- 'Tested' on Arch Linux and Fedora

## Install

Download the zip, go to `./kde/` and run:

```bash
bash install.sh light
```

Or, for the dark version:

```bash
bash install.sh dark
```

`bash install.sh` with nothing after it installs the theme without switching to
it. Then log out and back in. The installer only writes to your home folder.

## Uninstall

From the same `./kde/` folder:

```bash
bash install.sh uninstall
```

Then log out and back in.
