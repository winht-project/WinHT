# WinHT for KDE Plasma

WinHT's light and dark looks for a real KDE desktop: a colour scheme, title
bars, buttons, cursors, a taskbar, a Start menu, a File Explorer layout for Dolphin, and a global theme that applies them. Made for Plasma 6.8.

## Install

From the archive, in the folder you saved it to:

    tar xzf winht-kde.tar.gz && winht-kde/install.sh light

Use `dark` instead of `light` for the dark look. Then log out and back in. It
needs no administrator password and only writes to your home folder. From a copy
of this repository, run `kde/install.sh light` instead.

    install.sh              # install or update, and keep the current look
    install.sh uninstall    # go back to the look you had, and remove everything

`--icons-only` shows windows on the taskbar without text, and `--labels` brings
the text back. `--keep-taskbar` leaves your panel as it is, `--keep-dolphin` leaves the file manager's layout as it is, and `--no-font` skips the font
download. The script warns you if your Plasma is older than 6.8. Keep the
folder, or the archive, to uninstall later.

To switch later: System Settings > Colors & Themes > Global Theme.

`tools/make-kde-archive.sh` makes the archive from the last commit.

## Buttons

The global themes also switch apps to WinHT's buttons and menus. They are drawn by Union,
the new style engine that comes with Plasma 6.8 (the `plasma-union` package on
Fedora). KDE still labels Union as in development. Apps that are already open
change after you reopen them.

To go back to KDE's own buttons and keep the rest: System Settings > Colors &
Themes > Application Style > Breeze.

To see every button state in one window, run `python3 kde/button-test.py`. It
copies the layout of the window that `tools/windows-reference.ps1` opens on
Windows, so screenshots of the two can be compared. It needs PySide6.

Text boxes follow File Explorer's search box: the one in use gets a 2px accent
line underneath. Editable lists, and large text areas in classic apps, keep the
button's or Breeze's edge.

## Cursors

The global themes also switch to WinHT's cursors. To choose them on their own:
System Settings > Colors & Themes > Cursors > WinHT. They are drawn for display
scales of 100%, 125%, 150%, 200% and 300%.

## Font

Windows' Segoe UI isn't free to use on Linux. The theme uses WinHT Sans, which
is Microsoft's free Selawik font (same widths as Segoe UI) with what Selawik
lacks added: hinting, so letters line up with pixels, no-break and narrow
spaces, the minus sign and the rest of the accented Latin letters. It is in
`fonts/`, under the SIL Open Font License (`fonts/OFL.txt`), and
`tools/make-winht-font.py` builds it from Selawik's release. Nothing in it comes
from Segoe UI. `install.sh` copies it to `~/.local/share/fonts/winht-sans/`.

Like Selawik, it has only Latin letters, Light to Bold, and no italics or
kerning. Greek, Cyrillic, arrows and symbols come from Noto Sans, which Fedora
and Arch with KDE usually have. If yours doesn't, `install.sh` says how to add it
(`sudo dnf install google-noto-sans-fonts` or `sudo pacman -S noto-fonts`).

`install.sh` also makes text in all your apps sharper at 100% display scaling, by
lining up letters with whole pixels as Windows does. To keep your system's
softer text, add `--soft-text`. Bold text in other fonts stays as it was.

## Title bars

The title bar of the window in use takes a little of its colour from the first
screen's wallpaper, inspired by Windows' Mica. Other windows' are plain grey. It
is all QML in the theme: it asks Plasma which picture is in use, so it stays
grey without Plasma, or with a wallpaper that isn't a picture. A new wallpaper
shows up the next time you switch windows.

## Taskbar

On its own, a global theme only colours the panel you have. To get WinHT's
taskbar from System Settings, tick "Desktop and window layout" when you apply the
theme. That replaces all your panels, desktop widgets and pinned apps.

To change only the bottom panel and keep the rest, run:

    kde/taskbar.sh          # 48px, Start menu, a labelled button per window
    kde/taskbar.sh icons    # the same, with only an icon per app
    kde/taskbar.sh labels   # back to labels
    kde/taskbar.sh undo     # go back to the panel as it was
    kde/taskbar.sh menu     # only turn KDE's panel menu off (Shift + right-click opens it)

It changes the panel at the bottom of the screen and keeps your pinned apps,
system tray and clock. It removes the Show Desktop button, as Windows 11 has no
visible one; Meta+D still shows the desktop. `undo` also drops any panel or desktop widget changes
made since.

To switch between icons and labels without a terminal, right-click the Start
button > Show Labels on the Taskbar. As in Windows, icons combine each app's
windows into one button.

App icons are 24px, as in Windows. Plasma would round them down to 22px, so the
Start button turns that off for the task manager in the same panel.

## Start menu

Icons are sized by what is drawn in them, since many of KDE's have an empty edge
that Windows' don't. An app with several windows shows a second card behind the
first when it is in use or hovered.

The taskbar comes with WinHT's own Start menu: search, pinned apps, recent apps
and files, and every app by category or by name, with your account and power at
the bottom. Type to search; the arrow keys and Enter work too. Right-click an app
to pin or unpin it. Apps pinned in KDE's menu stay pinned.

The sizes and light colours are measured from a Windows 11 screenshot. The dark
colours are estimates.

To go back to KDE's, right-click the Start button > Show Alternatives.

## System tray and clock

Measured from a Windows 11 screenshot: 32px for each icon, the arrow for hidden
icons first, and the network, sound and battery last. Icons get Windows' highlight
when you point at them or open them, and the network and sound ones are redrawn.

The clock shows the time and date in the same size, on the right, with the whole
year. The order of day and month is your region's: System Settings > Region &
Language > Time. The clock's own date format, if you choose one, comes first.

KDE has no settings for most of this, so the Start button does it to the tray and
clock in the same panel. If you use another Start menu or remove the theme, they
look as KDE made them.

## Lock screen

The clock first, then the sign-in screen over a blurred wallpaper after a click or
a key, as in Windows 11. It uses the desktop's wallpaper, unless you choose another
in System Settings > Screen Locking. The corner has the network, the on-screen
keyboard, the keyboard's language if you use more than one, and sleep. As in KDE's,
there is no shutting down from there, as that would lose open work. install.sh always sets it up,
even when you choose the Global Theme later, and it starts after you log out and in.

KDE checks the password; the theme only draws the screen. If the theme's files are
missing or broken, KDE shows its own lock screen. `install.sh --keep-lockscreen`
also goes back to it. If you ever can't unlock, press Ctrl+Alt+F3, log in there
and run `loginctl unlock-sessions`.

The screen for logging in after starting the computer belongs to the system, so
it has its own installer: see Sign-in screen.

## Sign-in screen

The screen after starting the computer, as in Windows 11: the clock, then the
picture, name and password box after a click or a key. Others who use the computer
are at the bottom left, and the bottom right has the keyboard's language if you
use more than one, the kind of session if there is more than one, the network,
and Sleep, Shut down and Restart. It is an SDDM theme, in `login/`, and as it is
shared by everyone on the computer, it asks for your administrator password:

    sh login/install.sh                    with your desktop's wallpaper
    sh login/install.sh --picture FILE     with another picture
    sh login/install.sh --own-picture      with the theme's own picture
    sh login/install.sh uninstall          back to KDE's

Run it again after changing your wallpaper. It copies the theme's font, WinHT Sans. To see it without logging out:
`sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/winht`.

Fedora 44 and later sign in with Plasma Login, which can't be themed. Then
`sh login/install.sh --switch-to-sddm` installs SDDM and uses it from the next
restart, and `uninstall` goes back to Plasma Login. SDDM checks the password; the
theme only draws the screen. `tools/make-login-background.py` draws the theme's
own picture.

## Desktop icons

Icons on the desktop get Windows 11's highlights: a faint white box on hover and a
stronger one when selected, measured from screenshots. KDE uses the same picture in
its popups, so the light theme has a pale grey that works for both. One side
effect: in a Folder View widget, the name of a selected file is hard to read,
because KDE writes it in the colour scheme's selected text colour.

While you drag desktop icons, the picture that follows the pointer is drawn the
Windows 11 way: each icon at half strength and its name without the highlight
box. The name keeps its shadow unless label shadows are off in Settings >
Personalization. The icons you drag stay where they were,
unselected, until you drop them.

## File manager

`install.sh` lays out Dolphin like Windows 11's File Explorer: two rows of
buttons, a details list with small rows, and a status bar. To do only that:

    kde/dolphin.sh          # change Dolphin, after saving its current settings
    kde/dolphin.sh undo     # go back to them

Reopen Dolphin to see it. Folders that you gave their own view keep it. The
global themes also switch to WinHT's icons: yellow folders, and coloured icons
for the sidebar and drives. All other icons are Breeze's.

Some things differ from File Explorer:

- Tabs are below the buttons, not in the title bar.
- A selected file is in the accent colour, not pale blue. Dolphin writes its name
  in the colour scheme's selected text colour, which needs the stronger one.
- The New, Sort and View buttons are in English in every language.

## Settings

`install.sh` also adds **Settings**, after Windows 11's. Its Personalization page
switches between light and dark, between taskbar icons and icons with names, and
turns on full right-click menus without "Show more options" (Shift+right-click
does that once). It also has File Explorer's main options. Pages WinHT doesn't
have yet, such as Display and Sound, open KDE's own. To try it without installing:

```sh
python3 kde/settings/settings.py
```

Every WinHT app keeps its settings in one file, `~/.config/winht/settings.ini`,
and watches it, so a change shows at once in every app that's open. File
Explorer's old `explorer.conf` is moved into it the first time.

## File explorer

`install.sh` also adds **File Explorer**, an app of its own that copies Windows
11's: tabs in the title bar, the two rows of buttons, the sidebar, Home, This PC,
and files as details or icons. Find it in Start. It doesn't replace Dolphin, and
folders still open in Dolphin. To try it without installing:

It becomes the default for opening folders, for Meta+E and for the taskbar's file
manager button. The trash and network folders still open in Dolphin. Use
`install.sh --keep-file-manager` to leave your file manager as it is, or to go back
to it. You can also choose in System Settings > Default Applications.

```sh
python3 kde/explorer/explorer.py
```

It needs PySide6 (`python3-pyside6` on Fedora).

It makes, copies, moves, renames and deletes files, from the buttons, the
right-click menus or the keys Windows uses, and `Ctrl+Z` undoes the last change.
Deleting always means the Trash. Copying is done by KDE, which asks what to do
when a name is already taken. Files you put in your Templates folder show up
under New.

Properties shows a file's details and permissions, and can rename it or make it
read-only. For a drive it shows the used and free space. Folders that Linux makes
up, such as `/proc`, don't count towards a size. Like in Windows, that window and Folder Options stay light in dark
mode. Files can be dragged between folders, onto the sidebar, tabs and address bar,
and to and from other apps. Ctrl copies and Shift moves. The title bar takes its
tint from the wallpaper, as in Windows. Not there yet: Group by, the details panel, sharing, and
the small icon, list, tile and content views. The window draws its own title bar,
so it has no shadow around it.

## Menus

Menus and right-click menus follow `css/menu.css`. In classic apps such as
Dolphin, KDE's style engine (Union 6.8) doesn't draw a menu's shadow, doesn't
make the main item bold, and doesn't line up items that have no icon with those
that do.

## Change it

Everything here except this file, `button-test.py`, `install.sh`, `taskbar.sh`, `taskbar-login.sh`,
`dolphin.sh`, `dolphin/`, `taskbar.js` and `taskbar-buttons.js` is made from WinHT's CSS by `python3 tools/make-kde-theme.py`.
Change colours in `css/desktop.css`, title
bar sizes in `css/window.css`, the title bar's layout in `tools/kde/decoration`,
the Start menu in `tools/kde/start`,
or the shapes of buttons and text boxes in `tools/kde/union-button.css` and
`union-field.css`, then run the script again.

The icons are drawn in `tools/make-kde-icons.py`. The cursors are made by `python3 tools/make-kde-cursors.py`, which needs PySide6.

## Known limits

- A window's bottom corners are square. Rounding them needs a compiled
  decoration, because KWin draws the app's own corners on top.
- The title bar buttons are always in Windows' order, whatever System Settings
  says.
- Running indicators line up with the icons only after `kde/taskbar.sh` or the
  Start button's menu sets up the icons. KDE's own spacing centres them differently.
- The Start button has no highlight on hover, and app icons don't shrink when
  pressed. Plasma's own widgets decide both.
- Window buttons are all 192px wide, instead of fitting their label.
- In classic apps the main button in a dialog isn't accent coloured, because
  Union can't tell it from the others. Newer (QtQuick) apps show it.
- Classic apps draw keyboard focus on the button's edge instead of around it.
- Windows' text and precision cursors invert what is behind them. KDE's can't, so
  these are black with a thin white edge.
- A few cursors that Windows has no version of, such as the open hand, come from
  Breeze.
- Checkboxes and most icons still come from KDE. They take WinHT's
  colours but not its shapes.
