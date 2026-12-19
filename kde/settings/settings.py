#!/usr/bin/env python3
"""
WinHT's Settings app: a copy of Windows 11's, for KDE Plasma.

    python3 kde/settings/settings.py [page]

Its own settings live in the file every WinHT app shares (kde/shared/winht_settings.py).
Pages WinHT doesn't have yet open KDE's own page for the same thing.
It needs PySide6.
"""
import getpass
import os
import pwd
import shutil
import socket
import subprocess
import sys
import threading
from pathlib import Path

HERE = Path(__file__).resolve().parent
# Installed: beside winht-shared. In the repo: beside shared.
for folder in ('winht-shared', 'shared'):
    if (HERE.parent / folder).is_dir():
        sys.path.append(str(HERE.parent / folder))
sys.dont_write_bytecode = True

from PySide6.QtCore import Property, QEvent, QObject, QPointF, Qt, Signal, Slot  # noqa: E402
from PySide6.QtGui import QColor, QFont, QFontDatabase, QGuiApplication, QIcon, QPalette  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402
from PySide6.QtQuick import QQuickWindow  # noqa: E402
from PySide6.QtQuickControls2 import QQuickStyle  # noqa: E402

import winht_look  # noqa: E402
from winht_settings import DEFAULTS, Settings  # noqa: E402
from system import About, Storage, Access, Account, Apps, Background, Bluetooth, Keyboard, Mouse, Privacy, TextSize, Clock, Device, Display, Network, Notices, Power, Sound, StartMenu, Taskbar, Updates  # noqa: E402

# Line icons for the pages, on File Explorer's 16px grid.
winht_look.GLYPHS.update({
    'display': '<rect stroke="F" x="1.5" y="2.5" width="13" height="9" rx="1.5"/><path stroke="F" d="M5 14.5h6"/>',
    'sound': '<path stroke="F" d="M2.5 6h2.5l3.5-3v10L5 10H2.5zM11 5.5a3.5 3.5 0 0 1 0 5M12.8 3.5a6 6 0 0 1 0 9"/>',
    'bell': '<path stroke="F" d="M4 11V7a4 4 0 0 1 8 0v4l1.5 1.5h-11zM6.5 14h3"/>',
    'power': '<path stroke="F" d="M8 1.5V8M4.6 3.8a5.5 5.5 0 1 0 6.8 0"/>',
    'storage': '<rect stroke="F" x="1.5" y="6" width="13" height="4.5" rx="1.5"/><path stroke="F" d="M4 8.2h2"/>',
    'multitask': '<rect stroke="F" x="1.5" y="4.5" width="9" height="9" rx="1.5"/><path stroke="F" d="M5.5 2.5h7a1.5 1.5 0 0 1 1.5 1.5v7"/>',
    'about': '<circle stroke="F" cx="8" cy="8" r="6.5"/><path stroke="F" d="M8 7v4.5M8 4.6v.2"/>',
    'palette': '<path stroke="F" d="M8 1.5a6.5 6.5 0 0 0 0 13c1 0 1.5-.6 1.5-1.4 0-1.2-1-1.4-1-2.4 0-.8.6-1.2 1.5-1.2h2c1.5 0 2.5-1 2.5-2.5 0-3-3-5.5-6.5-5.5z"/><circle stroke="A" cx="5" cy="7" r=".6"/><circle stroke="A" cx="8" cy="4.5" r=".6"/><circle stroke="A" cx="11" cy="6.5" r=".6"/>',
    'taskbar': '<rect stroke="F" x="1.5" y="2.5" width="13" height="11" rx="1.5"/><path stroke="F" d="M1.5 10.5h13"/><path stroke="A" d="M6.5 12h3"/>',
    'menu': '<rect stroke="F" x="2.5" y="1.5" width="11" height="13" rx="1.5"/><path stroke="F" d="M5 5h6M5 8h6M5 11h4"/>',
    'folder-line': '<path stroke="F" d="M1.5 4a1.5 1.5 0 0 1 1.5-1.5h3l1.5 1.5H13a1.5 1.5 0 0 1 1.5 1.5v6.5A1.5 1.5 0 0 1 13 13.5H3A1.5 1.5 0 0 1 1.5 12z"/>',
    'brightness': '<circle stroke="F" cx="8" cy="8" r="3"/><path stroke="F" d="M8 1v1.5M8 13.5V15M1 8h1.5M13.5 8H15M3 3l1 1M12 12l1 1M3 13l1-1M12 4l1-1"/>',
    'moon': '<path stroke="F" d="M13.5 10A6 6 0 0 1 6 2.5a6 6 0 1 0 7.5 7.5z"/>',
    'scale': '<rect stroke="F" x="1.5" y="1.5" width="13" height="13" rx="1.5"/><path stroke="A" d="M4.5 11.5l3-3M4.5 8.5v3h3M11.5 4.5l-3 3M11.5 7.5v-3h-3"/>',
    'resolution': '<rect stroke="F" x="1.5" y="2.5" width="13" height="9" rx="1.5"/><path stroke="F" d="M5 14.5h6"/><path stroke="A" d="M4.5 5.5v-1h2M11.5 8.5v1h-2"/>',
    'rotate': '<rect stroke="F" x="4.5" y="1.5" width="7" height="11" rx="1.2"/><path stroke="A" d="M1.5 9a6.5 6.5 0 0 0 4 5M2.5 14.5l3 0 0-3"/>',
    'sound-off': '<path stroke="F" d="M2.5 6h2.5l3.5-3v10L5 10H2.5zM11 6l3.5 4M14.5 6 11 10"/>',
    'mic': '<rect stroke="F" x="5.5" y="1.5" width="5" height="8" rx="2.5"/><path stroke="F" d="M3 7.5a5 5 0 0 0 10 0M8 12.5v2"/>',
    'mic-off': '<rect stroke="F" x="5.5" y="1.5" width="5" height="8" rx="2.5"/><path stroke="F" d="M3 7.5a5 5 0 0 0 10 0M8 12.5v2M2 2l12 12"/>',
    'picture': '<rect stroke="F" x="1.5" y="2.5" width="13" height="11" rx="1.5"/><circle stroke="A" cx="10.5" cy="6" r="1.2"/><path stroke="F" d="M1.5 11l4-4 6 6.5"/>',
    'wifi': '<path stroke="F" d="M1.5 6a9.5 9.5 0 0 1 13 0M3.8 8.6a6.2 6.2 0 0 1 8.4 0M6 11.2a3 3 0 0 1 4 0"/><circle stroke="A" cx="8" cy="13.5" r=".5"/>',
    'ethernet': '<rect stroke="F" x="1.5" y="2.5" width="9" height="7" rx="1"/><path stroke="F" d="M4 12.5h4M6 9.5v3"/><rect stroke="A" x="11.5" y="6.5" width="3" height="7" rx=".5"/>',
    'clock': '<circle stroke="F" cx="8" cy="8" r="6.5"/><path stroke="A" d="M8 4.5V8l2.5 1.5"/>',
    'bluetooth': '<path stroke="F" d="M4.5 5 11 11 8 14V2l3 3-6.5 6"/>',
    'mouse': '<rect stroke="F" x="4" y="1.5" width="8" height="13" rx="4"/><path stroke="A" d="M8 4v2.5"/>',
    'keyboard': '<rect stroke="F" x="1.5" y="4" width="13" height="8.5" rx="1.5"/><path stroke="F" d="M4 6.5h.5M7 6.5h.5M10 6.5h.5M4.5 10h7"/>',
    'pause': '<path stroke="F" d="M5.5 3v10M10.5 3v10"/>',
    'history': '<path stroke="F" d="M2 8a6 6 0 1 0 1.8-4.3M2 2v3h3"/><path stroke="A" d="M8 5v3l2 1.5"/>',
    'apps': '<rect stroke="F" x="1.5" y="1.5" width="5" height="5" rx="1"/><rect stroke="F" x="9.5" y="1.5" width="5" height="5" rx="1"/><rect stroke="F" x="1.5" y="9.5" width="5" height="5" rx="1"/><rect stroke="A" x="9.5" y="9.5" width="5" height="5" rx="1"/>',
    'doc': '<path stroke="F" d="M3.5 1.5h6l3 3v10h-9zM9.5 1.5v3h3"/><path stroke="A" d="M5.5 8.5h5M5.5 11h5"/>',
    'music': '<path stroke="F" d="M6 12.5V3l7.5-1.5V11"/><circle stroke="F" cx="4.2" cy="12.5" r="1.8"/><circle stroke="A" cx="11.7" cy="11" r="1.8"/>',
    'video': '<rect stroke="F" x="1.5" y="3.5" width="9" height="9" rx="1.5"/><path stroke="A" d="M10.5 7l4-2.5v7l-4-2.5"/>',
    'download': '<path stroke="F" d="M8 1.5v9M4.5 7 8 10.5 11.5 7"/><path stroke="A" d="M2.5 14h11"/>',
    'desktop': '<rect stroke="F" x="1.5" y="2.5" width="13" height="9" rx="1.5"/><path stroke="F" d="M5 14.5h6"/><path stroke="A" d="M3.5 4.5h2M3.5 6.5h2"/>',
    'trash': '<path stroke="F" d="M2.5 4h11M6 4V2.5h4V4M3.8 4l.8 10h6.8l.8-10"/><path stroke="A" d="M6.5 6.5v5M9.5 6.5v5"/>',
    'copy-line': '<rect stroke="F" x="5.5" y="5.5" width="9" height="9" rx="1.5"/><path stroke="F" d="M10.5 3V2.5a1 1 0 0 0-1-1h-7a1 1 0 0 0-1 1v7a1 1 0 0 0 1 1H3"/>',
    'shield': '<path stroke="F" d="M8 1.5 2.5 3.5V8c0 3.2 2.4 5.6 5.5 6.5 3.1-.9 5.5-3.3 5.5-6.5V3.5z"/><path stroke="A" d="m5.5 8 1.8 1.8L10.8 6.3"/>',
    'package': '<path stroke="F" d="M8 1.5 14 4.5v7L8 14.5 2 11.5v-7zM2 4.5 8 7.5l6-3M8 7.5v7"/><path stroke="A" d="m5 3 6 3"/>',
    'open-out': '<path stroke="F" d="M9.5 2.5h4v4M13.5 2.5 8 8M6.5 3.5h-3a1 1 0 0 0-1 1v8a1 1 0 0 0 1 1h8a1 1 0 0 0 1-1v-3"/>',
})

KDE = os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config')


def run(*command):
    """A command's output, or nothing when it isn't there or fails."""
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=10).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ''


def dbus_tool():
    return next((tool for tool in ('qdbus-qt6', 'qdbus6', '/usr/lib/qt6/bin/qdbus', 'qdbus') if shutil.which(tool)), None)


class WheelBoost(QObject):
    """Makes a mouse wheel scroll further.

    Qt Quick moves a scroll area only a few pixels for each wheel step, however the
    desktop's scroll speed is set, which is slow next to other programs. A wheel
    sends many small steps to a notch (120 units of angle in all), so each one is
    handled here instead: the scroll area under the pointer is moved by its share
    of STEP pixels. Touchpads, which report their own distances in phases, and
    anything with no scroll area under it, are left to Qt.
    """
    STEP = 120

    def scrollers(self, window, position):
        """The scroll areas under a point, the innermost first.

        Every item is searched, not just the one on top: a transparent frame or
        an invisible overlay can lie over the scroll area.
        """
        found = []

        def search(item, x, y, depth):
            for child in item.childItems():
                if not child.isVisible():
                    continue
                here = child.mapFromItem(item, QPointF(x, y))
                if child.inherits('QQuickFlickable'):
                    if not child.contains(here):
                        continue
                    found.append((depth, child))
                search(child, here.x(), here.y(), depth + 1)

        search(window.contentItem(), position.x(), position.y(), 0)
        return [area for depth, area in sorted(found, key=lambda each: -each[0])]

    def eventFilter(self, watched, event):
        if event.type() != QEvent.Type.Wheel or not isinstance(watched, QQuickWindow):
            return False
        angle = event.angleDelta().y()
        if event.phase() != Qt.ScrollPhase.NoScrollPhase or angle == 0:
            return False
        for area in self.scrollers(watched, event.position()):
            top = area.property('originY')
            most = top + area.property('contentHeight') - area.property('height')
            here = area.property('contentY')
            to = max(top, min(most, here - angle * self.STEP / 120))
            if most > top and to != here and area.property('interactive'):
                area.setProperty('contentY', to)
                event.accept()
                return True
        return False


class App(QObject):
    """What the window shows and changes."""
    themeChanged = Signal()
    prefsChanged = Signal()
    tintChanged = Signal()
    tintRead = Signal(str)
    taskbarChanged = Signal()

    def __init__(self, shared, page):
        super().__init__()
        self.shared = shared
        self.first_page = page
        shared.changed.connect(lambda key: self.prefsChanged.emit())
        QGuiApplication.instance().paletteChanged.connect(self.palette_changed)
        self.tint = '#808080'
        self.tintRead.connect(self.set_tint)
        self.read_tint()
        self.icons_only = self.read_taskbar()
        self.parts = {'display': Display(self), 'sound': Sound(self), 'background': Background(self), 'device': Device(self),
                      'network': Network(self), 'updates': Updates(shared, self),
                      'power': Power(self), 'clock': Clock(self), 'notices': Notices(self),
                      'taskbar': Taskbar(self), 'start': StartMenu(self), 'bluetooth': Bluetooth(self),
                      'access': Access(self), 'privacy': Privacy(self), 'account': Account(self), 'apps': Apps(self),
                      'mouse': Mouse(self), 'keyboard': Keyboard(self), 'text': TextSize(shared, self),
                      'about': About(self), 'storage': Storage(self)}

    def palette_changed(self):
        self.themeChanged.emit()
        self.read_tint()

    def read_tint(self):
        dark = self.dark
        threading.Thread(target=lambda: self.tintRead.emit(winht_look.wallpaper_colour(dark)), daemon=True).start()

    def set_tint(self, colour):
        if colour != self.tint:
            self.tint = colour
            self.tintChanged.emit()

    wallpaper = Property(str, lambda self: self.tint, notify=tintChanged)
    display = Property(QObject, lambda self: self.parts['display'], constant=True)
    sound = Property(QObject, lambda self: self.parts['sound'], constant=True)
    background = Property(QObject, lambda self: self.parts['background'], constant=True)
    device = Property(QObject, lambda self: self.parts['device'], constant=True)
    network = Property(QObject, lambda self: self.parts['network'], constant=True)
    updates = Property(QObject, lambda self: self.parts['updates'], constant=True)
    power = Property(QObject, lambda self: self.parts['power'], constant=True)
    clock = Property(QObject, lambda self: self.parts['clock'], constant=True)
    notices = Property(QObject, lambda self: self.parts['notices'], constant=True)
    taskbar = Property(QObject, lambda self: self.parts['taskbar'], constant=True)
    startMenu = Property(QObject, lambda self: self.parts['start'], constant=True)
    bluetooth = Property(QObject, lambda self: self.parts['bluetooth'], constant=True)
    access = Property(QObject, lambda self: self.parts['access'], constant=True)
    privacy = Property(QObject, lambda self: self.parts['privacy'], constant=True)
    account = Property(QObject, lambda self: self.parts['account'], constant=True)
    apps = Property(QObject, lambda self: self.parts['apps'], constant=True)
    mouse = Property(QObject, lambda self: self.parts['mouse'], constant=True)
    keyboard = Property(QObject, lambda self: self.parts['keyboard'], constant=True)
    textSize = Property(QObject, lambda self: self.parts['text'], constant=True)
    about = Property(QObject, lambda self: self.parts['about'], constant=True)
    storage = Property(QObject, lambda self: self.parts['storage'], constant=True)
    page = Property(str, lambda self: self.first_page, constant=True)

    @Property(bool, notify=themeChanged)
    def dark(self):
        return QGuiApplication.palette().color(QPalette.ColorRole.Window).lightness() < 128

    @Property(QColor, notify=themeChanged)
    def accent(self):
        return QGuiApplication.palette().color(QPalette.ColorRole.Highlight)

    @Property(str, constant=True)
    def font(self):
        return next((f for f in ('WinHT Sans', 'Selawik') if f in QFontDatabase.families()), QGuiApplication.font().family())

    @Property(QFont, notify=prefsChanged)
    def titleFont(self):
        font = QFont(self.font)
        font.setPixelSize(round(12 * self.shared.get('text/scale') / 100))
        font.setStyleStrategy(QFont.StyleStrategy.NoSubpixelAntialias)
        return font

    # Who and what this is, for the top of the pages.
    @Property(str, constant=True)
    def userName(self):
        user = getpass.getuser()
        try:
            return pwd.getpwnam(user).pw_gecos.split(',')[0] or user
        except KeyError:
            return user

    @Property(str, constant=True)
    def userPicture(self):
        for path in (os.path.expanduser('~/.face.icon'), os.path.expanduser('~/.face'), f'/var/lib/AccountsService/icons/{getpass.getuser()}'):
            if os.path.isfile(path) and os.access(path, os.R_OK):
                return path
        return ''

    @Property(str, constant=True)
    def computerName(self):
        return socket.gethostname().split('.')[0]

    @Property(str, constant=True)
    def computerModel(self):
        for name in ('product_name', 'board_name'):
            try:
                text = Path('/sys/devices/virtual/dmi/id', name).read_text().strip()
                if text and 'to be filled' not in text.lower():
                    return text
            except OSError:
                pass
        return ''

    # The settings WinHT apps share.
    prefs = Property('QVariantMap', lambda self: {key: self.shared.get(key) for key in DEFAULTS}, notify=prefsChanged)

    @Slot(str, 'QVariant')
    def setPref(self, key, value):
        self.shared.setValue(key, value)
        if key == 'desktop/label_shadows':
            self.setLabelShadows(bool(value))

    # Shadows under desktop icon labels live in the desktop's own settings, so
    # the desktop changes straight away (kde/desktop/patch.sh adds the key).
    def setLabelShadows(self, on):
        tool = dbus_tool()
        if tool:
            code = ('desktops().forEach(function (d) { d.currentConfigGroup = ["General"]; '
                    'd.writeConfig("winhtLabelShadows", %s); d.reloadConfig(); });' % ('true' if on else 'false'))
            subprocess.Popen([tool, 'org.kde.plasmashell', '/PlasmaShell', 'org.kde.PlasmaShell.evaluateScript', code],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    # Light or dark: one of WinHT's two global themes.
    @Slot(str)
    def setMode(self, mode):
        if mode != ('dark' if self.dark else 'light'):
            subprocess.Popen(['plasma-apply-lookandfeel', '--apply', f'winht.{mode}.desktop'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    # The taskbar's window buttons: icons only, or icons and names.
    def read_taskbar(self):
        try:
            return 'plugin=org.kde.plasma.icontasks' in Path(KDE, 'plasma-org.kde.plasma.desktop-appletsrc').read_text(errors='replace')
        except OSError:
            return False

    @Property(bool, notify=taskbarChanged)
    def taskbarIcons(self):
        return self.icons_only

    @Slot(bool)
    def setTaskbarIcons(self, icons):
        tool = dbus_tool()
        script = next((path for path in (HERE / 'taskbar-buttons.js', HERE.parent / 'taskbar-buttons.js') if path.exists()), None)
        if not tool or not script or icons == self.icons_only:
            return
        code = script.read_text() + ('\npanels().forEach(function (panel) { if (panel.widgets("winht.start").length) taskButtons(panel, %s); });'
                                     % ('true' if icons else 'false'))
        subprocess.Popen([tool, 'org.kde.plasmashell', '/PlasmaShell', 'org.kde.PlasmaShell.evaluateScript', code],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.icons_only = icons
        self.taskbarChanged.emit()

    @Slot()
    def editPanel(self):
        tool = dbus_tool()
        if tool:
            subprocess.Popen([tool, 'org.kde.plasmashell', '/PlasmaShell', 'org.kde.PlasmaShell.editMode', 'true'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    # KDE's own pages, for what WinHT doesn't have yet.
    @Slot(str)
    def openKde(self, module):
        if module in ('updates', 'installed'):
            command = ['plasma-discover', '--mode', 'update' if module == 'updates' else 'installed']
        else:
            command = ['systemsettings', module] if shutil.which('systemsettings') else ['kcmshell6', module]
        try:
            subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        except OSError:
            pass


def main():
    QGuiApplication.setApplicationName('winht-settings')
    QGuiApplication.setApplicationDisplayName('Settings')
    QGuiApplication.setDesktopFileName('winht-settings')
    QQuickStyle.setStyle('Basic')
    QQuickWindow.setTextRenderType(QQuickWindow.TextRenderType.NativeTextRendering)
    app = QGuiApplication(sys.argv)
    app.setWindowIcon(QIcon.fromTheme('preferences-system'))
    boost = WheelBoost(app)
    app.installEventFilter(boost)
    shared = Settings(app)
    backend = App(shared, sys.argv[1] if len(sys.argv) > 1 else 'home')
    engine = QQmlApplicationEngine()
    engine.addImageProvider('glyph', winht_look.Glyphs())
    engine.addImageProvider('icon', winht_look.ThemeIcons())
    engine.setInitialProperties({'settings': backend})
    engine.load(HERE / 'ui/Main.qml')
    if not engine.rootObjects():
        sys.exit(1)
    result = app.exec()
    del engine
    sys.exit(result)


if __name__ == '__main__':
    main()
