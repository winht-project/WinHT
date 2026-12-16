#!/usr/bin/env python3
"""
WinHT's file explorer: a copy of Windows 11's, for KDE Plasma.

    python3 kde/explorer/explorer.py [folder]

It needs PySide6 (python3-pyside6 on Fedora). What changes files is in actions.py.
"""
import configparser
import os
import re
import shlex
import shutil
import socket
import sys
import threading
import xml.etree.ElementTree as ElementTree
from datetime import datetime
from pathlib import Path
from urllib.parse import unquote, urlparse

from PySide6.QtCore import (Property, QAbstractListModel, QDateTime, QFileSystemWatcher, QLocale, QMimeData, QMimeDatabase,
                            QModelIndex, QPoint, QObject, QProcess, QStandardPaths, QStorageInfo, Qt, QTimer, QUrl, Signal, Slot)
from PySide6.QtGui import QColor, QDesktopServices, QDrag, QFont, QFontDatabase, QGuiApplication, QIcon, QPainter, QPalette, QPixmap
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow
from PySide6.QtQuickControls2 import QQuickStyle

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
# The settings all WinHT apps share: beside this folder when installed, or in kde/shared here.
sys.path[:0] = [str(HERE.parent / 'winht-shared'), str(HERE.parent / 'shared')]
from actions import Actions, address, bin_sync  # noqa: E402
from properties import Properties, walk  # noqa: E402
from winht_settings import Settings  # noqa: E402
from winht_look import CONFIG, PLASMA, Glyphs, ThemeIcons, wallpaper_colour  # noqa: E402,F401

HOME = str(Path.home())
MIME = QMimeDatabase()
LOCALE = QLocale.system()
SEARCH_LIMIT = 2000

def natural(text):
    """Sorts "2" before "10", as Windows does."""
    return [int(part) if part.isdigit() else part.casefold() for part in re.split(r'(\d+)', text)]


def show_time(stamp):
    # Selawik has no narrow space, which some languages put before AM and PM.
    return LOCALE.toString(QDateTime.fromSecsSinceEpoch(int(stamp)), QLocale.FormatType.ShortFormat).replace(' ', ' ') if stamp else ''


def show_size(size):
    """File Explorer's Size column counts in KB, rounded up."""
    return f'{LOCALE.toString(-(-size // 1024))} KB'


def show_space(size):
    for unit in ('bytes', 'KB', 'MB', 'GB', 'TB'):
        if size < 1000 or unit == 'TB':
            break
        size /= 1024
    return f'{size:.0f} {unit}' if size >= 100 or unit == 'bytes' else f'{size:.{1 if size >= 10 else 2}f} {unit}'


class Item:
    __slots__ = ('path', 'name', 'folder', 'modified', 'size', 'kind', 'icon', 'picture', 'selected')

    def __init__(self, path, name, folder, modified, size, look_inside=False):
        self.path, self.name, self.folder, self.modified, self.size = path, name, folder, modified, size
        self.selected = False
        self.picture = False
        if folder:
            self.kind, self.icon = 'File folder', SPECIAL_ICONS.get(path, 'folder')
        else:
            mime = MIME.mimeTypeForFile(name, QMimeDatabase.MatchMode.MatchExtension)
            if look_inside and mime.isDefault():
                # A name without a known extension: what the file holds says what it is.
                mime = MIME.mimeTypeForFile(path)
            extension = os.path.splitext(name)[1][1:].upper()
            if mime.name() == 'text/plain':
                self.kind = 'Text Document'
            else:
                self.kind = f'{extension} File' if mime.isDefault() and extension else 'File' if mime.isDefault() else mime.comment()
            names = [mime.iconName(), mime.genericIconName(), 'text-x-generic']
            self.icon = next((each for each in names if QIcon.hasThemeIcon(each)), 'text-x-generic')
            self.picture = mime.name().startswith('image/')


def standard(which):
    return QStandardPaths.writableLocation(which)


# Used when KDE has no default terminal, or the one it names isn't installed.
TERMINALS = ['winht-terminal', 'konsole', 'ptyxis', 'gnome-terminal', 'kgx', 'xfce4-terminal', 'tilix', 'terminator',
             'alacritty', 'kitty', 'wezterm', 'foot', 'xterm']


def terminal():
    """The terminal chosen in System Settings > Default Applications, as a command to run."""
    kde = configparser.RawConfigParser(strict=False, interpolation=None)
    kde.optionxform = str
    try:
        kde.read(os.path.join(CONFIG, 'kdeglobals'), encoding='utf-8')
    except (configparser.Error, UnicodeDecodeError):
        pass
    chosen = []
    # KDE writes the app's .desktop file here, and its command into TerminalApplication.
    service = kde.get('General', 'TerminalService', fallback='').strip()
    if service:
        folders = QStandardPaths.standardLocations(QStandardPaths.StandardLocation.ApplicationsLocation)
        file = next((os.path.join(folder, service) for folder in folders if os.path.isfile(os.path.join(folder, service))), None)
        entry = configparser.RawConfigParser(strict=False, interpolation=None)
        entry.optionxform = str
        try:
            entry.read(file or [], encoding='utf-8')
            chosen.append(entry.get('Desktop Entry', 'Exec', fallback=''))
        except (configparser.Error, UnicodeDecodeError):
            pass
    chosen.append(kde.get('General', 'TerminalApplication', fallback=''))
    for line in chosen:
        try:
            command = [word for word in shlex.split(line) if not re.fullmatch(r'%[a-zA-Z]', word)]
        except ValueError:
            continue
        if command and shutil.which(command[0]):
            return command
    home = os.path.expanduser('~/.local/bin')
    return [next((found for name in TERMINALS if (found := shutil.which(name, path=f'{home}:{os.environ.get("PATH", "")}'))), 'konsole')]


Places = QStandardPaths.StandardLocation
PLACES = [('Desktop', standard(Places.DesktopLocation), 'user-desktop'), ('Downloads', standard(Places.DownloadLocation), 'folder-download'),
          ('Documents', standard(Places.DocumentsLocation), 'folder-documents'), ('Pictures', standard(Places.PicturesLocation), 'folder-pictures'),
          ('Music', standard(Places.MusicLocation), 'folder-music'), ('Videos', standard(Places.MoviesLocation), 'folder-videos')]
# A folder that isn't set up is the home folder, which has its own place.
PLACES = [place for place in PLACES if place[1] and place[1] != HOME and os.path.isdir(place[1])]
SPECIAL_ICONS = {path: icon for _, path, icon in PLACES} | {HOME: 'user-home'}


# The Recycle Bin is KDE's trash:/ folder, whose files are in ~/.local/share/Trash/files
# under names that may have a number added, with a note in Trash/info saying where
# each came from. Apps that only open real folders are given KDE's kio-fuse copy of
# it, /run/user/<uid>/kio-fuse-*/trash, where each item is called "0-<name>". Either
# way, File Explorer shows the real folder, with each item's own name.
BIN_NAME = 'Recycle Bin'
TRASH = os.path.join(standard(QStandardPaths.StandardLocation.GenericDataLocation), 'Trash')
BIN = os.path.join(TRASH, 'files')
BIN_FUSE = re.compile(r'^/run/user/\d+/kio-fuse-[^/]+/trash(?:/(.*))?$')


def bin_folder(place):
    """The real folder for trash:/..., or for kio-fuse's copy of it. Anything else is left as it is."""
    if place.startswith('trash:'):
        rest = unquote(urlparse(place).path)
    else:
        match = BIN_FUSE.match(place.rstrip('/'))
        if not match:
            return place
        rest = match.group(1) or ''
    parts = [part for part in rest.split('/') if part]
    if parts:
        # KDE numbers its trash folders. 0 is the one in the home folder; the
        # others are on other disks, and stay where they are.
        number, _, name = parts[0].partition('-')
        if number != '0' or not name:
            return place
        parts[0] = name
    return os.path.join(BIN, *parts)


def in_bin(path):
    return path == BIN or path.startswith(BIN + '/')


def bin_origin(path):
    """Where something in the Recycle Bin was before it was deleted, from its .trashinfo note."""
    try:
        with open(os.path.join(TRASH, 'info', os.path.basename(path) + '.trashinfo'), encoding='utf-8', errors='replace') as note:
            for line in note:
                if line.startswith('Path='):
                    return unquote(line[5:].strip())
    except OSError:
        pass
    return ''


def bin_name(path):
    """An item's own name: report.pdf, not the report.2.pdf it may be kept as."""
    return os.path.basename(bin_origin(path).rstrip('/')) or os.path.basename(path)


def bin_link(path):
    """Whether this is the desktop's Recycle Bin, a link to trash:/, which Windows doesn't list as a file."""
    if not path.endswith('.desktop'):
        return False
    try:
        with open(path, encoding='utf-8', errors='replace') as file:
            lines = file.read(4096).splitlines()
    except OSError:
        return False
    return 'URL=trash:/' in lines and 'Type=Link' in lines


def bin_icon():
    try:
        return 'user-trash-full' if any(os.scandir(BIN)) else 'user-trash'
    except OSError:
        return 'user-trash'


def drives():
    """The disks people care about: the system, and anything mounted for them."""
    found, devices = [], set()
    for volume in QStorageInfo.mountedVolumes():
        path, device = volume.rootPath(), bytes(volume.device().data()).decode(errors='replace')
        wanted = path == '/' or path.startswith(('/run/media/', '/media/', '/mnt/'))
        if not (wanted and volume.isReady() and volume.bytesTotal() > 0) or device in devices:
            continue
        devices.add(device)
        total, free = volume.bytesTotal(), volume.bytesAvailable()
        found.append({'name': f'System ({socket.gethostname().split(".")[0]}) /' if path == '/' else
                      'Shared Folders' if b'vmhgfs' in volume.fileSystemType().data() else volume.name() or os.path.basename(path), 'path': path,
                      'icon': 'drive-harddisk', 'used': 1 - free / total, 'capacity': total, 'free': free,
                      # Not the rest of it: some is kept for the system, and is neither used nor free.
                      'taken': total - volume.bytesFree(), 'system': volume.fileSystemType().data().decode(errors='replace'),
                      'space': f'{show_space(free)} free of {show_space(total)}'})
    return sorted(found, key=lambda each: each['path'] != '/')


def recent_files(limit=20):
    """The files KDE and other apps have noted as opened lately."""
    try:
        root = ElementTree.parse(Path(standard(Places.GenericDataLocation)) / 'recently-used.xbel').getroot()
    except (OSError, ElementTree.ParseError):
        return []
    files = {}
    for mark in root.iter('bookmark'):
        address = urlparse(mark.get('href', ''))
        path = unquote(address.path)
        if address.scheme != 'file' or not os.path.isfile(path):
            continue
        try:
            stamp = datetime.fromisoformat((mark.get('visited') or mark.get('modified') or '').replace('Z', '+00:00')).timestamp()
        except ValueError:
            stamp = 0
        files[path] = max(stamp, files.get(path, 0))
    result = []
    for path, stamp in sorted(files.items(), key=lambda each: -each[1])[:limit]:
        item = Item(path, os.path.basename(path), False, stamp, 0)
        result.append({'name': item.name, 'path': path, 'icon': item.icon, 'date': show_time(stamp),
                       'place': os.path.basename(os.path.dirname(path)) or '/', 'picture': item.picture})
    return result


class Files(QAbstractListModel):
    """The items in a folder, or the results of a search, with which are selected."""
    ROLES = ('name', 'path', 'folder', 'date', 'size', 'kind', 'icon', 'picture', 'selected')
    changed = Signal()
    sorting = Signal()
    found = Signal(int, list, bool)

    def __init__(self, parent):
        super().__init__(parent)
        self.all, self.items = [], []
        self.key, self.down = 'name', False
        self.hidden = SETTINGS.value('hidden', False, bool)
        self.extensions = SETTINGS.value('extensions', True, bool)
        self.anchor = self.focus = -1
        self.search_number = 0
        self.wish = set()
        self.found.connect(self.add_results)

    def rowCount(self, parent=QModelIndex()):
        return 0 if parent.isValid() else len(self.items)

    def roleNames(self):
        return {Qt.ItemDataRole.UserRole + i: name.encode() for i, name in enumerate(self.ROLES)}

    def data(self, index, role):
        item, name = self.items[index.row()], self.ROLES[role - Qt.ItemDataRole.UserRole]
        if name == 'name':
            return item.name if self.extensions or item.folder else os.path.splitext(item.name)[0]
        if name == 'date':
            return show_time(item.modified)
        if name == 'size':
            return '' if item.folder else show_size(item.size)
        return getattr(item, name)

    @staticmethod
    def entry(entry, binned=False):
        """An item in a folder. In the Recycle Bin, it has the name it had before it was deleted."""
        name = bin_name(entry.path) if binned else entry.name
        try:
            info = entry.stat()
            return Item(entry.path, name, entry.is_dir(), info.st_mtime, info.st_size, binned)
        except OSError:  # such as a link to something that is gone
            return Item(entry.path, name, False, 0, 0, binned)

    @Slot(result=list)
    def paths(self):
        """The selected items, in the order they are shown."""
        return [item.path for item in self.items if item.selected]

    @Slot()
    def invert(self):
        self.select({i for i, item in enumerate(self.items) if not item.selected})

    @Slot(int, result=bool)
    def isSelected(self, row):
        return self.items[row].selected

    @Slot(int, result=str)
    def pathAt(self, row):
        return self.items[row].path if 0 <= row < len(self.items) else ''

    @Slot(str, result=int)
    def rowOf(self, path):
        return next((i for i, item in enumerate(self.items) if item.path == path), -1)

    def load(self, folder):
        """Reads a folder again, and returns what went wrong, if anything."""
        self.search_number += 1
        chosen = {item.path for item in self.items if item.selected}
        before = {(item.path, item.folder, item.modified, item.size) for item in self.all}
        try:
            with os.scandir(folder) as entries:
                self.all = [self.entry(each, folder == BIN) for each in entries if not bin_link(each.path)]
            problem = ''
        except PermissionError:
            self.all, problem = [], "You don't have permission to open this folder."
        except OSError:
            self.all, problem = [], "This folder isn't there any more."
        paths = {item.path for item in self.all}
        if self.wish & paths:
            chosen, self.wish = self.wish, set()
        for item in self.all:
            item.selected = item.path in chosen
        # Drawing the same files again would stop a double-click halfway.
        if before != {(item.path, item.folder, item.modified, item.size) for item in self.all} or chosen != {
                item.path for item in self.items if item.selected}:
            self.arrange()
        return problem

    def search(self, folder, words):
        """Looks for names in a folder and everything in it, without stopping the window."""
        self.search_number += 1
        number, words, hidden = self.search_number, words.casefold(), self.hidden
        self.all = []
        self.arrange()

        def work():
            batch, total = [], 0
            for place, folders, files in walk(folder):
                if number != self.search_number:
                    return
                if not hidden:
                    folders[:] = [each for each in folders if not each.startswith('.')]
                for names, is_folder in ((folders, True), (files, False)):
                    for name in names:
                        if words not in name.casefold() or (name.startswith('.') and not hidden):
                            continue
                        path = os.path.join(place, name)
                        if bin_link(path):
                            continue
                        try:
                            info = os.stat(path)
                        except OSError:
                            continue
                        batch.append((path, name, is_folder, info.st_mtime, info.st_size))
                        total += 1
                if len(batch) >= 100:
                    self.found.emit(number, batch, False)
                    batch = []
                if total >= SEARCH_LIMIT:
                    break
            self.found.emit(number, batch, True)
        threading.Thread(target=work, daemon=True).start()

    def add_results(self, number, batch, done):
        if number == self.search_number:
            self.all += [Item(*each) for each in batch]
            self.arrange()

    def arrange(self):
        self.beginResetModel()
        items = [item for item in self.all if self.hidden or not item.name.startswith('.')]
        items.sort(key=lambda item: natural(item.name))
        if self.key != 'name':
            items.sort(key=lambda item: {'date': item.modified, 'size': item.size, 'kind': item.kind.casefold()}[self.key])
        if self.down:
            items.reverse()
        items.sort(key=lambda item: not item.folder)
        self.items = items
        self.anchor = self.focus = next((i for i, item in enumerate(items) if item.selected), -1)
        self.endResetModel()
        self.changed.emit()
        self.sorting.emit()

    @Slot(str)
    def sortBy(self, key):
        # Dates and sizes start with the newest and biggest, as in Windows.
        self.down = not self.down if key == self.key else key in ('date', 'size')
        self.key = key
        self.arrange()

    @Slot(str, bool)
    def sortWith(self, key, down):
        self.key, self.down = key, down
        self.arrange()

    sortKey = Property(str, lambda self: self.key, notify=sorting)
    sortDown = Property(bool, lambda self: self.down, notify=sorting)

    def select(self, rows):
        for i, item in enumerate(self.items):
            item.selected = i in rows
        if self.items:
            self.dataChanged.emit(self.index(0), self.index(len(self.items) - 1), [Qt.ItemDataRole.UserRole + self.ROLES.index('selected')])
        self.changed.emit()

    @Slot(int, bool, bool)
    def click(self, row, ctrl, shift):
        chosen = {i for i, item in enumerate(self.items) if item.selected}
        if row < 0:
            rows = chosen if ctrl or shift else set()
        elif shift and self.anchor >= 0:
            span = set(range(min(self.anchor, row), max(self.anchor, row) + 1))
            rows = chosen | span if ctrl else span
        else:
            rows = chosen ^ {row} if ctrl else {row}
            self.anchor = row
        self.focus = row if row >= 0 else self.focus
        self.select(rows)

    @Slot('QVariantList')
    def pick(self, rows):
        """Selects the rows that the mouse was dragged over."""
        self.select({int(row) for row in rows})

    @Slot()
    def selectAll(self):
        self.select(set(range(len(self.items))))

    @Slot(str, result=int)
    def findLetter(self, letter):
        """The next item that starts with what was typed."""
        count = len(self.items)
        for step in range(1, count + 1):
            row = (self.focus + step) % count
            if self.items[row].name.casefold().startswith(letter.casefold()):
                return row
        return -1

    count = Property(int, lambda self: len(self.items), notify=changed)
    focusRow = Property(int, lambda self: self.focus, notify=changed)
    selectedCount = Property(int, lambda self: sum(item.selected for item in self.items), notify=changed)

    @Property(str, notify=changed)
    def selectedSize(self):
        items = [item for item in self.items if item.selected]
        return show_space(sum(item.size for item in items)) if items and not any(item.folder for item in items) else ''

    @Property(str, notify=changed)
    def firstIcon(self):
        return next((item.icon for item in self.items if item.selected), '')

    @Property(str, notify=changed)
    def first(self):
        return next((item.path for item in self.items if item.selected), '')


class Tab(QObject):
    """One tab: where it is, where it has been, and what it shows."""
    moved = Signal()
    viewChanged = Signal()
    renamingChanged = Signal()

    def __init__(self, explorer, place):
        super().__init__(explorer)
        self.explorer = explorer
        self.files = Files(self)
        self.place, self.before, self.after = '', [], []
        self.words, self.problem, self.renaming_path = '', '', ''
        self.view_name = SETTINGS.value('view', 'details')
        self.watcher = QFileSystemWatcher(self)
        self.wait = QTimer(self, singleShot=True, interval=250)
        self.wait.timeout.connect(self.refresh_later)
        self.watcher.directoryChanged.connect(lambda: self.wait.start())
        self.show(place)

    def refresh_later(self):
        # Not under somebody who is typing a new name.
        if self.renaming_path:
            self.wait.start()
        else:
            self.refresh()

    def set_renaming(self, path):
        self.renaming_path = path
        self.renamingChanged.emit()

    def show(self, place):
        place = bin_folder(place)
        if place == BIN:
            os.makedirs(BIN, exist_ok=True)
        self.set_renaming('')
        self.place, self.words, self.problem = place, '', ''
        if self.watcher.directories():
            self.watcher.removePaths(self.watcher.directories())
        self.files.click(-1, False, False)
        if place.startswith('/'):
            self.problem = self.files.load(place)
            self.watcher.addPath(place)
        self.moved.emit()

    @Slot(str)
    def go(self, place):
        if place != self.place or self.words:
            self.before.append(self.place)
            self.after.clear()
            self.show(place)

    @Slot()
    def back(self):
        if self.before:
            self.after.append(self.place)
            self.show(self.before.pop())

    @Slot()
    def forward(self):
        if self.after:
            self.before.append(self.place)
            self.show(self.after.pop())

    def parent_place(self):
        if self.place == 'pc' or self.place == 'home':
            return ''
        if self.place == BIN:
            # Windows goes from the Recycle Bin up to the Desktop.
            return next((path for name, path, _ in PLACES if name == 'Desktop'), 'home')
        if self.place in [drive['path'] for drive in drives()]:
            return 'pc'
        return os.path.dirname(self.place)

    @Slot()
    def up(self):
        if self.parent_place():
            self.go(self.parent_place())

    @Slot()
    def refresh(self):
        if self.place.startswith('/') and not self.words:
            self.problem = self.files.load(self.place)
        self.moved.emit()

    def touched(self, folder, paths):
        """After an action: looks again, and selects what it made."""
        if folder == self.place and not self.words:
            self.files.wish = set(paths)
            self.refresh()
        elif self.words:
            self.files.all = [item for item in self.files.all if os.path.lexists(item.path)]
            self.files.arrange()

    @Slot(str)
    def find(self, words):
        words = words.strip()
        if words == self.words:
            return
        self.words = words
        if words:
            self.files.search(self.place if self.place.startswith('/') else HOME, words)
            self.moved.emit()
        else:
            self.show(self.place)

    @Slot(int)
    def openRow(self, row):
        if 0 <= row < len(self.files.items):
            self.open(self.files.items[row].path)

    @Slot(str)
    def open(self, path):
        if os.path.isdir(path):
            self.go(path)
        else:
            QDesktopServices.openUrl(QUrl.fromLocalFile(path))

    @Slot(str, result=bool)
    def typed(self, text):
        """Opens what was typed in the address bar."""
        names = {'home': 'home', 'this pc': 'pc', BIN_NAME.casefold(): BIN} | {name.casefold(): path for name, path, _ in PLACES}
        text = text.strip()
        path = names.get(text.casefold()) or bin_folder(os.path.expanduser(text))
        if path in ('home', 'pc'):
            self.go(path)
        elif path.startswith('/') and os.path.exists(path):
            self.open(os.path.normpath(path))
        else:
            return False
        return True

    def get_title(self):
        if self.words:
            return f'{self.words} - Search Results'
        return self.place if SETTINGS.value('full_path', False, bool) and self.place.startswith('/') and not in_bin(self.place) else self.get_name()

    def get_name(self):
        if self.place in ('home', 'pc'):
            return 'Home' if self.place == 'home' else 'This PC'
        if self.place == BIN:
            return BIN_NAME
        if os.path.dirname(self.place) == BIN:
            return bin_name(self.place)
        for name, path, _ in PLACES:
            if path == self.place:
                return name
        return next((drive['name'] for drive in drives() if drive['path'] == self.place), os.path.basename(self.place))

    def get_icon(self):
        if self.words:
            return 'edit-find'
        if self.place == BIN:
            return bin_icon()
        return {'home': 'user-home', 'pc': 'computer', '/': 'drive-harddisk'}.get(self.place) or SPECIAL_ICONS.get(self.place, 'folder')

    def get_steps(self):
        """The address bar's parts: names and the places they lead to."""
        if self.words:
            return [{'name': f'Search Results in {self.get_name()}', 'place': self.place}]
        if not self.place.startswith('/'):
            return [{'name': self.get_name(), 'place': self.place}]
        steps, path = [], self.place
        if in_bin(path):
            while path != BIN:
                steps.insert(0, {'name': bin_name(path) if os.path.dirname(path) == BIN else os.path.basename(path), 'place': path})
                path = os.path.dirname(path)
            return [{'name': BIN_NAME, 'place': BIN}, *steps]
        ends = {each: name for name, each, _ in PLACES} | {drive['path']: drive['name'] for drive in drives()}
        while True:
            if path in ends:
                steps.insert(0, {'name': ends[path], 'place': path})
                if path not in SPECIAL_ICONS:
                    steps.insert(0, {'name': 'This PC', 'place': 'pc'})
                return steps
            steps.insert(0, {'name': os.path.basename(path), 'place': path})
            path = os.path.dirname(path)

    def set_view(self, name):
        self.view_name = name
        SETTINGS.setValue('view', name)
        self.viewChanged.emit()

    title = Property(str, get_title, notify=moved)
    name = Property(str, get_name, notify=moved)
    icon = Property(str, get_icon, notify=moved)
    location = Property(str, lambda self: self.place, notify=moved)
    searching = Property(str, lambda self: self.words, notify=moved)
    message = Property(str, lambda self: self.problem, notify=moved)
    steps = Property(list, get_steps, notify=moved)
    canBack = Property(bool, lambda self: bool(self.before), notify=moved)
    canForward = Property(bool, lambda self: bool(self.after), notify=moved)
    canUp = Property(bool, lambda self: bool(self.parent_place()), notify=moved)
    renaming = Property(str, lambda self: self.renaming_path, set_renaming, notify=renamingChanged)
    # In the Recycle Bin, nothing is made, pasted or renamed.
    inBin = Property(bool, lambda self: in_bin(self.place), notify=moved)
    model = Property(QObject, lambda self: self.files, constant=True)
    view = Property(str, lambda self: self.view_name, set_view, notify=viewChanged)


class Explorer(QObject):
    """What the window shows: its tabs, the sidebar, and the theme."""
    tabsChanged = Signal()
    placesChanged = Signal()
    themeChanged = Signal()
    optionsChanged = Signal()
    tintChanged = Signal()
    tintRead = Signal(str)

    def __init__(self, start):
        super().__init__()
        self.tabs_list, self.now = [], 0
        self.act = Actions(self)
        # Something may have changed the Recycle Bin without telling KDE.
        bin_sync()
        self.act.touched.connect(lambda folder, paths: [tab.touched(folder, paths) for tab in self.tabs_list])
        self.extra_pins = [path for path in SETTINGS.value('pins', [], list) if os.path.isdir(path)]
        SHARED.changed.connect(self.setting_changed)
        self.newTab(start)
        # Drives come and go without any file changing here.
        self.known = drives()
        timer = QTimer(self, interval=5000)
        timer.timeout.connect(self.check_drives)
        timer.start()
        QGuiApplication.instance().paletteChanged.connect(lambda: self.themeChanged.emit())
        QGuiApplication.instance().paletteChanged.connect(lambda: self.read_tint())
        # The wallpaper's colour, read again when Plasma changes its settings.
        self.tint = '#808080'
        self.tintRead.connect(self.set_tint)
        self.plasma = QFileSystemWatcher([path for path in (CONFIG, PLASMA) if os.path.exists(path)], self)
        self.tint_timer = QTimer(self, interval=500, singleShot=True)
        self.tint_timer.timeout.connect(self.read_tint)
        self.plasma.fileChanged.connect(lambda: self.tint_timer.start())
        self.plasma.directoryChanged.connect(lambda: self.tint_timer.start())
        self.read_tint()

    def read_tint(self):
        # Beside the window, as a picture on another computer can be slow.
        dark = self.dark
        threading.Thread(target=lambda: self.tintRead.emit(wallpaper_colour(dark)), daemon=True).start()
        if os.path.exists(PLASMA) and PLASMA not in self.plasma.files():
            self.plasma.addPath(PLASMA)

    def set_tint(self, colour):
        if colour != self.tint:
            self.tint = colour
            self.tintChanged.emit()

    @Property(str, notify=tintChanged)
    def wallpaper(self):
        return self.tint

    def check_drives(self):
        now = drives()
        if [drive['path'] for drive in now] != [drive['path'] for drive in self.known]:
            self.known = now
            self.placesChanged.emit()

    @Slot(str)
    def newTab(self, place=''):
        place = place or self.get_options()['start']
        self.tabs_list.append(Tab(self, place))
        self.now = len(self.tabs_list) - 1
        self.tabsChanged.emit()

    @Slot(int)
    def closeTab(self, index):
        if len(self.tabs_list) == 1:
            QGuiApplication.quit()
            return
        tab = self.tabs_list.pop(index)
        if self.now > index or self.now == len(self.tabs_list):
            self.now -= 1
        self.tabsChanged.emit()
        tab.deleteLater()

    def set_now(self, index):
        self.now = index
        self.tabsChanged.emit()

    @Slot(result=list)
    def recent(self):
        return recent_files() if self.get_options()['recent'] else []

    @Slot(result=list)
    def quickAccess(self):
        return [{'name': name, 'path': path, 'icon': icon, 'date': show_time(os.path.getmtime(path))} 
                for name, path, icon in PLACES + self.more_pins() if os.path.isdir(path)]

    def more_pins(self):
        return [(os.path.basename(path) or path, path, 'folder') for path in self.extra_pins]

    @Slot(result=list)
    def drives(self):
        return drives()

    @Slot(str)
    def openInDolphin(self, place):
        QProcess.startDetached('dolphin', [place if place.startswith('/') else HOME])

    @Slot('QVariantList', str)
    def startDrag(self, paths, icon):
        """Picks files up. It returns when they are dropped, here or in another app."""
        window = QGuiApplication.focusWindow()
        if not paths or window is None:
            return
        ratio, side = window.devicePixelRatio(), 72
        pixmap = QPixmap(round(side * ratio), round(side * ratio))
        pixmap.setDevicePixelRatio(ratio)
        pixmap.fill(Qt.GlobalColor.transparent)
        painter = QPainter(pixmap)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        painter.setOpacity(0.75)
        QIcon.fromTheme(icon, QIcon.fromTheme('text-x-generic')).paint(painter, 4, 4, 64, 64)
        if len(paths) > 1:  # how many, in a blue box
            painter.setOpacity(1)
            font = painter.font()
            font.setFamily(self.font)
            font.setPixelSize(round(13 * SHARED.get('text/scale') / 100))
            painter.setFont(font)
            box = painter.fontMetrics().boundingRect(str(len(paths))).adjusted(-6, -3, 6, 3)
            box.moveCenter(QPoint(side // 2, side // 2))
            painter.fillRect(box, QColor('#0078d7'))
            painter.setPen(QColor('#ffffff'))
            painter.drawText(box, Qt.AlignmentFlag.AlignCenter, str(len(paths)))
        painter.end()
        data = QMimeData()
        data.setUrls([QUrl.fromLocalFile(path) for path in paths])
        drag = QDrag(window)
        drag.setMimeData(data)
        drag.setPixmap(pixmap)
        drag.setHotSpot(QPoint(side // 2, side - 8))
        drag.exec(Qt.DropAction.CopyAction | Qt.DropAction.MoveAction, Qt.DropAction.MoveAction)

    @Slot('QVariantList', str, bool, result='QVariantMap')
    def dropPlan(self, urls, folder, can_move):
        """What letting go over this folder would do. Ctrl copies, Shift moves."""
        paths = [path for path in (QUrl(url).toLocalFile().rstrip('/') for url in urls) if path]
        # Things go into the Recycle Bin by being deleted, not by being dropped there.
        if not paths or len(paths) < len(urls) or not folder.startswith('/') or in_bin(folder) or not os.access(folder, os.W_OK):
            return {}
        real = os.path.realpath(folder)
        if any(os.path.isdir(path) and not os.path.islink(path) and (real + '/').startswith(os.path.realpath(path) + '/') for path in paths):
            return {}
        keys = QGuiApplication.queryKeyboardModifiers()
        disk = QStorageInfo(folder).device()
        copy = bool(keys & Qt.KeyboardModifier.ControlModifier) or not can_move or (
            not keys & Qt.KeyboardModifier.ShiftModifier and any(QStorageInfo(os.path.dirname(path)).device() != disk for path in paths))
        if not copy and all(os.path.realpath(os.path.dirname(path)) == real for path in paths):
            return {}  # already there
        name = next((each for each, path, _ in PLACES if path == folder), os.path.basename(folder) or '/')
        return {'copy': copy, 'paths': paths, 'text': f'{"Copy" if copy else "Move"} to {name}'}

    @Slot(str)
    def openTerminal(self, folder):
        command = terminal()
        if os.path.basename(command[0]) == 'konsole':
            command += ['--workdir', folder]
        QProcess.startDetached(command[0], command[1:], folder)

    @Slot(str, result=bool)
    def isFolder(self, path):
        return os.path.isdir(path)

    @Slot(str, result=list)
    def appsFor(self, path):
        """The apps that say they open this kind of file, the usual one first."""
        mime = MIME.mimeTypeForFile(path)
        kinds, apps = [mime.name(), *mime.allAncestors()], []
        folders = QStandardPaths.standardLocations(Places.ApplicationsLocation)
        usual = QProcess()
        usual.start('xdg-mime', ['query', 'default', mime.name()])
        if usual.waitForFinished(1500):
            apps.append(bytes(usual.readAllStandardOutput().data()).decode().strip())
        for kind in kinds:
            for folder in folders:
                cache = configparser.RawConfigParser(strict=False, interpolation=None)
                cache.optionxform = str
                try:
                    cache.read(os.path.join(folder, 'mimeinfo.cache'))
                    apps += cache.get('MIME Cache', kind, fallback='').split(';')
                except (configparser.Error, UnicodeDecodeError):
                    pass
        result = []
        for app in dict.fromkeys(apps):
            file = next((os.path.join(folder, app) for folder in folders if app and os.path.isfile(os.path.join(folder, app))), None)
            if not file:
                continue
            entry = configparser.RawConfigParser(strict=False, interpolation=None)
            entry.optionxform = str
            try:
                entry.read(file)
                about = entry['Desktop Entry']
            except (configparser.Error, KeyError, UnicodeDecodeError):
                continue
            if about.get('NoDisplay', '').lower() != 'true' and about.get('Hidden', '').lower() != 'true':
                result.append({'app': app.removesuffix('.desktop'), 'name': about.get('Name', app), 'icon': about.get('Icon', '')})
        return result[:8]

    @Slot(str, str)
    def openWith(self, app, path):
        QProcess.startDetached('kstart', ['--application', app, '--url', address(path)])

    @Slot('QVariantList', result=QObject)
    def properties(self, paths):
        """What the Properties window shows about these, or this, if it is a folder."""
        drive = next((drive for drive in drives() if [drive['path']] == list(paths)), None)
        if drive:
            remote = drive['system'].startswith(('nfs', 'cifs', 'smb', 'fuse.vmhgfs', 'fuse.sshfs', '9p', 'virtiofs'))
            return Properties(self, self.act, [(drive['path'], 'Network Drive' if remote else 'Local Disk', drive['icon'])], show_space, drive)
        items = []
        for path in paths:
            item = Item(path, os.path.basename(path) or path, os.path.isdir(path), 0, 0)
            items.append((path, item.kind, 'drive-harddisk' if path == '/' else item.icon))
        return Properties(self, self.act, items, show_space)

    @Slot(str)
    def togglePin(self, path):
        if path in self.extra_pins:
            self.extra_pins.remove(path)
        else:
            self.extra_pins.append(path)
        SETTINGS.setValue('pins', list(self.extra_pins))

    @Slot(str, result=str)
    def pinState(self, path):
        """"pinned", "free", or nothing for what is always there."""
        return 'pinned' if path in self.extra_pins else 'free' if path.startswith('/') and path not in SPECIAL_ICONS else ''

    OPTIONS = {'hidden': False, 'extensions': True, 'start': 'home', 'single_click': False, 'recent': True, 'thumbnails': True, 'full_path': False}

    def get_options(self):
        return {name: SETTINGS.value(name, usual, type(usual)) for name, usual in self.OPTIONS.items()}

    @Slot(str, 'QVariant')
    def setOption(self, name, value):
        SETTINGS.setValue(name, value)

    def setting_changed(self, key):
        """A shared setting changed, here or in another app such as Settings."""
        group, _, name = key.partition('/')
        if group == 'explorer' and name in ('hidden', 'extensions'):
            value = SETTINGS.value(name, self.OPTIONS[name], bool)
            for tab in self.tabs_list:
                setattr(tab.files, name, value)
                tab.files.arrange()
        elif group == 'explorer' and name == 'pins':
            self.extra_pins = [path for path in SETTINGS.value('pins', [], list) if os.path.isdir(path)]
            self.placesChanged.emit()
            return
        elif group not in ('explorer', 'menus', 'text'):
            return
        self.optionsChanged.emit()
        for tab in self.tabs_list:
            tab.moved.emit()

    options = Property('QVariantMap', get_options, notify=optionsChanged)
    # Right-click menus open in full, without "Show more options".
    fullMenus = Property(bool, lambda self: SHARED.get('menus/full_menus'), notify=optionsChanged)
    # Settings > Accessibility > Text size, 1 for 100%.
    textScale = Property(float, lambda self: SHARED.get('text/scale') / 100, notify=optionsChanged)
    usualOptions = Property('QVariantMap', lambda self: self.OPTIONS, constant=True)
    actions = Property(QObject, lambda self: self.act, constant=True)
    tabs = Property(list, lambda self: self.tabs_list, notify=tabsChanged)
    current = Property(int, lambda self: self.now, set_now, notify=tabsChanged)
    tab = Property(QObject, lambda self: self.tabs_list[self.now], notify=tabsChanged)

    @Property(list, notify=placesChanged)
    def pinned(self):
        return [{'name': name, 'place': path, 'icon': icon} for name, path, icon in PLACES + self.more_pins()]

    @Property(list, notify=placesChanged)
    def disks(self):
        return [{'name': drive['name'], 'place': drive['path'], 'icon': drive['icon']} for drive in drives()]

    @Property(bool, notify=themeChanged)
    def dark(self):
        return QGuiApplication.palette().color(QPalette.ColorRole.Window).lightness() < 128

    @Property(QColor, notify=themeChanged)
    def accent(self):
        return QGuiApplication.palette().color(QPalette.ColorRole.Highlight)

    @Property(str, constant=True)
    def font(self):
        # Microsoft's free font with Segoe UI's widths, if the theme installed it.
        return next((f for f in ('WinHT Sans', 'Selawik') if f in QFontDatabase.families()), QGuiApplication.font().family())

    @Property(QFont, notify=optionsChanged)
    def titleFont(self):
        """Windows draws title bars without the coloured edges other text has."""
        font = QFont(self.font)
        font.setPixelSize(round(12 * SHARED.get('text/scale') / 100))
        font.setStyleStrategy(QFont.StyleStrategy.NoSubpixelAntialias)
        return font


class ExplorerSettings:
    """File Explorer's part of the shared settings, its "explorer/" keys."""
    def __init__(self, shared):
        self.shared = shared

    def value(self, name, usual=None, kind=None):
        return self.shared.get('explorer/' + name, usual)

    def setValue(self, name, value):
        self.shared.setValue('explorer/' + name, value)


SHARED = SETTINGS = None


def main():
    global SHARED, SETTINGS
    QGuiApplication.setApplicationName('winht-explorer')
    QGuiApplication.setApplicationDisplayName('File Explorer')
    QGuiApplication.setDesktopFileName('winht-explorer')
    QQuickStyle.setStyle('Basic')
    # Qt's own way draws text by shrinking bigger letters, which is blurry at 100%.
    QQuickWindow.setTextRenderType(QQuickWindow.TextRenderType.NativeTextRendering)
    # The Recycle Bin is shown from its real folder. Network folders aren't real
    # folders, so KDE's file manager opens them.
    if len(sys.argv) > 1 and bin_folder(sys.argv[1]) != sys.argv[1]:
        sys.argv[1] = bin_folder(sys.argv[1])
        os.makedirs(BIN, exist_ok=True)
    scheme = QUrl(sys.argv[1]).scheme() if len(sys.argv) > 1 and not os.path.exists(sys.argv[1]) else ''
    if scheme not in ('', 'file') and QStandardPaths.findExecutable('dolphin'):
        os.execvp('dolphin', ['dolphin', sys.argv[1]])
    app = QGuiApplication(sys.argv)
    app.setWindowIcon(QIcon.fromTheme('folder'))
    SHARED = Settings(app)
    SETTINGS = ExplorerSettings(SHARED)
    start = os.path.abspath(QUrl(sys.argv[1]).toLocalFile() if sys.argv[1].startswith('file:') else sys.argv[1]) if len(sys.argv) > 1 else ''
    explorer = Explorer(start if not start or os.path.isdir(start) else os.path.dirname(start))
    engine = QQmlApplicationEngine()
    engine.addImageProvider('glyph', Glyphs())
    engine.addImageProvider('icon', ThemeIcons())
    engine.setInitialProperties({'explorer': explorer})
    engine.load(HERE / 'ui/Main.qml')
    if not engine.rootObjects():
        sys.exit(1)
    result = app.exec()
    # The window has to go before the objects it shows.
    del engine
    sys.exit(result)


if __name__ == '__main__':
    main()
