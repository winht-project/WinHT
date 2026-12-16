"""
One settings file for every WinHT app: ~/.config/winht/settings.ini.

Each app makes one Settings() and reads from it. The file is watched, so a change
made in the Settings app (or by hand) reaches every open app at once.

Keys are "group/name", such as "explorer/hidden" or "menus/more_options".
"""
import os

from PySide6.QtCore import QFileSystemWatcher, QObject, QSettings, QTimer, Signal, Slot

CONFIG = os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config')
FOLDER = os.path.join(CONFIG, 'winht')
FILE = os.path.join(FOLDER, 'settings.ini')

# What each setting is when nobody has changed it. Its type is the setting's type.
DEFAULTS = {
    # Right-click menus: open the full menu straight away instead of "Show more options".
    'menus/full_menus': False,
    # Shadows under desktop icon labels; without them labels are black or white to suit the wallpaper.
    'desktop/label_shadows': True,
    # Settings > Accessibility > Text size, in percent.
    'text/scale': 100,
    'explorer/hidden': False,
    'explorer/extensions': True,
    'explorer/start': 'home',
    'explorer/single_click': False,
    'explorer/recent': True,
    'explorer/thumbnails': True,
    'explorer/full_path': False,
    'explorer/view': 'details',
    'explorer/pins': [],
}


class Settings(QObject):
    """The shared settings. changed(key) fires for each key that another app (or this one) changed."""
    changed = Signal(str)

    def __init__(self, parent=None):
        super().__init__(parent)
        os.makedirs(FOLDER, exist_ok=True)
        self.store = QSettings(FILE, QSettings.Format.IniFormat)
        self.move_old()
        self.seen = self.snapshot()
        # Editors and QSettings replace the file, so watch the folder too.
        self.watcher = QFileSystemWatcher([FOLDER], self)
        self.rewatch()
        self.timer = QTimer(self, interval=150, singleShot=True)
        self.timer.timeout.connect(self.reread)
        self.watcher.fileChanged.connect(lambda: self.timer.start())
        self.watcher.directoryChanged.connect(lambda: self.timer.start())

    def rewatch(self):
        if os.path.exists(FILE) and FILE not in self.watcher.files():
            self.watcher.addPath(FILE)

    def move_old(self):
        """File Explorer kept its own file before; bring its settings over once."""
        old = os.path.join(FOLDER, 'explorer.conf')
        if not os.path.exists(old) or self.store.childGroups().count('explorer'):
            return
        before = QSettings(old, QSettings.Format.IniFormat)
        for key in before.allKeys():
            self.store.setValue('explorer/' + key.split('/')[-1], before.value(key))
        self.store.sync()
        os.replace(old, old + '.moved')

    def snapshot(self):
        return {key: self.store.value(key) for key in self.store.allKeys()}

    def reread(self):
        self.rewatch()
        self.store.sync()
        now = self.snapshot()
        for key in set(now) | set(self.seen):
            if now.get(key) != self.seen.get(key):
                self.changed.emit(key)
        self.seen = now

    def get(self, key, usual=None):
        usual = DEFAULTS.get(key) if usual is None else usual
        if usual is None:
            return self.store.value(key)
        return self.store.value(key, usual, type(usual))

    @Slot(str, result='QVariant')
    def value(self, key):
        return self.get(key)

    @Slot(str, 'QVariant')
    def setValue(self, key, value):
        if self.get(key) == value:
            return
        self.store.setValue(key, value)
        self.store.sync()
        self.seen = self.snapshot()
        self.changed.emit(key)
