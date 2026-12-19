"""
What the file explorer does to files: new, copy, move, rename, delete and undo.

Deleted files go to the Trash, and so do the ones that undoing a copy takes
away. Only deleting in the Recycle Bin itself deletes for good, after asking. KDE's own kioclient does the copying, so it asks
the usual questions when a file is already there.
"""
import configparser
import glob
import os
import shutil
import threading
import time
from urllib.parse import quote

from PySide6.QtCore import Property, QFile, QMimeData, QObject, QProcess, QStandardPaths, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QGuiApplication

HOME = os.path.expanduser('~')
TRASH = os.path.join(QStandardPaths.writableLocation(QStandardPaths.StandardLocation.GenericDataLocation), 'Trash')
BIN = os.path.join(TRASH, 'files')
CUT = 'application/x-kde-cutselection'


def address(path):
    return QUrl.fromLocalFile(path).toString(QUrl.ComponentFormattingOption.FullyEncoded)


def split(name):
    """A name and its extension. A folder's dots, or a leading one, aren't one."""
    stem, extension = os.path.splitext(name)
    return (stem[:-4], '.tar' + extension) if stem.endswith('.tar') and len(stem) > 4 else (stem, extension)


def free_name(folder, name, is_folder=False, copy=False):
    """A name nothing has yet: "New folder (2)", or "notes - Copy.txt"."""
    stem, extension = (name, '') if is_folder else split(name)
    if copy:
        stem += ' - Copy'
    number, result = 2, stem + extension
    while os.path.lexists(os.path.join(folder, result)):
        result = f'{stem} ({number}){extension}'
        number += 1
    return result


def to_trash(path):
    """Moves something to the Trash. Returns where it went, or None."""
    # As an object, it says where the file went on every version of PySide6.
    file = QFile(path)
    return file.fileName() if file.moveToTrash() else None


def from_trash(place, path):
    """Puts something from the Trash back, unless its old name is taken."""
    if os.path.lexists(path) or not os.path.lexists(place):
        return False
    try:
        os.rename(place, path)
    except OSError:
        return False
    note = os.path.join(os.path.dirname(os.path.dirname(place)), 'info', os.path.basename(place) + '.trashinfo')
    if os.path.isfile(note):
        os.remove(note)
    return True


def bin_sync():
    """Tells KDE whether the Recycle Bin is empty, as KDE's own trash does.

    The desktop's Recycle Bin shows its full or empty icon from Empty= in
    trashrc, which only KDE's trash keeps up to date, so after File Explorer
    changes the bin itself, this writes it and asks the desktop to look again.
    """
    try:
        empty = not any(os.scandir(BIN))
    except OSError:
        empty = True
    rc = os.path.join(QStandardPaths.writableLocation(QStandardPaths.StandardLocation.GenericConfigLocation), 'trashrc')
    config = configparser.ConfigParser(interpolation=None, strict=False)
    config.optionxform = str
    try:
        config.read(rc, encoding='utf-8')
    except configparser.Error:
        config = configparser.ConfigParser(interpolation=None)
        config.optionxform = str
    if config.get('Status', 'Empty', fallback='true') == ('true' if empty else 'false'):
        return
    if not config.has_section('Status'):
        config.add_section('Status')
    config.set('Status', 'Empty', 'true' if empty else 'false')
    try:
        with open(rc, 'w', encoding='utf-8') as file:
            config.write(file, space_around_delimiters=False)
    except OSError:
        return
    # The desktop looks at a link again when it changes, and then reads trashrc.
    desktop = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.DesktopLocation)
    links = []
    for link in glob.glob(os.path.join(glob.escape(desktop), '*.desktop')):
        try:
            with open(link, encoding='utf-8', errors='replace') as file:
                if 'URL=trash:/' in file.read().splitlines():
                    os.utime(link)
                    links.append(QUrl.fromLocalFile(link).toString(QUrl.ComponentFormattingOption.FullyEncoded))
        except OSError:
            pass
    # And what KDE's trash says to apps showing trash:/, such as Dolphin.
    if QStandardPaths.findExecutable('dbus-send'):
        QProcess.startDetached('dbus-send', ['--session', '--type=signal', '/', 'org.kde.KDirNotify.FilesChanged',
                                             'array:string:' + ','.join(['trash:/', *[each for each in links if ',' not in each]])])


def in_bin(path):
    return path.startswith(BIN + '/')


def erase(path):
    """Deletes something in the Recycle Bin for good, with the notes the Trash keeps about it."""
    try:
        if os.path.isdir(path) and not os.path.islink(path):
            shutil.rmtree(path)
        else:
            os.remove(path)
    except OSError:
        return False
    if os.path.dirname(path) == BIN:
        name = os.path.basename(path)
        try:
            os.remove(os.path.join(TRASH, 'info', name + '.trashinfo'))
        except OSError:
            pass
        # KDE's note of how big each deleted folder is: "size time name".
        sizes = os.path.join(TRASH, 'directorysizes')
        try:
            with open(sizes, encoding='utf-8') as file:
                lines = file.readlines()
            kept = [line for line in lines if line.rstrip('\n').split(' ', 2)[-1] != quote(name)]
            if kept != lines:
                with open(sizes, 'w', encoding='utf-8') as file:
                    file.writelines(kept)
        except OSError:
            pass
    return True


def tree_size(path):
    """Bytes in a file or folder, and the newest file in it, as (bytes, mtime, path)."""
    try:
        info = os.lstat(path)
    except OSError:
        return 0, 0, None
    if not os.path.isdir(path) or os.path.islink(path):
        return info.st_size, info.st_mtime_ns, path
    total, newest = 0, (0, None)
    for here, _folders, files in os.walk(path):
        for name in files:
            try:
                item = os.lstat(os.path.join(here, name))
            except OSError:
                continue
            total += item.st_size
            newest = max(newest, (item.st_mtime_ns, os.path.join(here, name)), key=lambda pair: pair[0])
    return total, newest[0], newest[1]


def size_text(count):
    for unit in ('bytes', 'KB', 'MB', 'GB'):
        if count < 1024 or unit == 'GB':
            return f'{count:.0f} bytes' if unit == 'bytes' else f'{count:.1f} {unit}'
        count /= 1024


def time_text(seconds):
    seconds = max(1, round(seconds))
    if seconds < 60:
        return f'{seconds} second{"s" if seconds != 1 else ""}'
    minutes, seconds = divmod(seconds, 60)
    if minutes < 60:
        return f'{minutes} minute{"s" if minutes != 1 else ""} {seconds} second{"s" if seconds != 1 else ""}'
    hours, minutes = divmod(minutes, 60)
    return f'{hours} hour{"s" if hours != 1 else ""} {minutes} minute{"s" if minutes != 1 else ""}'


class Progress(QObject):
    """How far a copy or move has got, for the progress window.

    kioclient does the work and says nothing about it, so this measures what has
    reached the destination and compares it with the size of what is being copied.
    The bar is for everything together, not for one file.
    """
    changed = Signal()
    finished = Signal()
    cancelled = Signal()

    def __init__(self, parent, kind, pairs):
        super().__init__(parent)
        self.kind, self.pairs = kind, pairs
        self.file = os.path.basename(pairs[0][0]) if pairs else ''
        self.total = None  # until counted
        self.done = 0
        self.rate = 0.0
        self.last = (time.monotonic(), 0)
        self.stop = threading.Event()
        self.state = {}
        threading.Thread(target=self.measure, daemon=True).start()
        self.timer = QTimer(self)
        self.timer.timeout.connect(self.tick)
        self.timer.start(400)

    def measure(self):
        state = {'total': sum(tree_size(source)[0] for source, _ in self.pairs)}
        self.state = state
        while not self.stop.wait(0.3):
            done, newest = 0, (0, None)
            for _source, target in self.pairs:
                size, stamp, path = tree_size(target)
                done += size
                newest = max(newest, (stamp, path), key=lambda pair: pair[0])
            self.state = {**state, 'done': done, 'file': newest[1]}

    def tick(self):
        state = self.state
        if 'total' not in state:
            return
        self.total = state['total']
        if 'done' not in state:
            return
        now = time.monotonic()
        then, before = self.last
        done = min(state['done'], self.total)
        if now - then >= 1:
            speed = (done - before) / (now - then)
            self.rate = speed if not self.rate else self.rate * 0.7 + speed * 0.3
            self.last = (now, done)
        self.done = done
        if state.get('file') and os.path.isfile(state['file']) and not os.path.islink(state['file']):
            self.file = os.path.basename(state['file'])
        self.changed.emit()

    def end(self):
        self.stop.set()
        self.timer.stop()
        self.finished.emit()

    @Slot()
    def cancel(self):
        self.cancelled.emit()

    def get_fraction(self):
        return min(1.0, self.done / self.total) if self.total else 0.0

    def get_speed(self):
        return f'{size_text(self.rate)}/s' if self.rate else 'Calculating...'

    def get_remaining(self):
        if not self.total or not self.rate:
            return 'Calculating...'
        return f'About {time_text((self.total - self.done) / self.rate)}'

    def get_title(self):
        percent = int(self.get_fraction() * 100)
        return f'{percent}% complete'

    def get_heading(self):
        names = [os.path.basename(source) for source, _ in self.pairs]
        where = os.path.basename(os.path.dirname(self.pairs[0][1])) or '/' if self.pairs else ''
        what = f'{len(names)} items' if len(names) > 1 else names[0]
        return f'{"Moving" if self.kind == "move" else "Copying"} {what} to {where}'

    name = Property(str, lambda self: self.file, notify=changed)
    fraction = Property(float, get_fraction, notify=changed)
    speed = Property(str, get_speed, notify=changed)
    remaining = Property(str, get_remaining, notify=changed)
    title = Property(str, get_title, notify=changed)
    heading = Property(str, get_heading, constant=True)
    sizes = Property(str, lambda self: f'{size_text(self.done)} of {size_text(self.total)}' if self.total else '', notify=changed)


class Actions(QObject):
    said = Signal(str)
    changed = Signal()
    # A folder to look at again, and what to select in it.
    touched = Signal(str, list)
    # A copy or move that is taking a while, for the progress window.
    copying = Signal(QObject)

    def __init__(self, parent):
        super().__init__(parent)
        self.undos = []
        self.jobs = set()
        self.cut_paths = []
        QGuiApplication.clipboard().dataChanged.connect(self.clipboard_changed)

    def clipboard_changed(self):
        if self.cut_paths and self.clipboard()[0] != self.cut_paths:
            self.cut_paths = []
        self.changed.emit()

    def clipboard(self):
        """The files on the clipboard, and whether they were cut."""
        data = QGuiApplication.clipboard().mimeData()
        if data is None or not data.hasUrls():
            return [], False
        paths = [url.toLocalFile().rstrip('/') for url in data.urls() if url.isLocalFile()]
        return [path for path in paths if path], bytes(data.data(CUT).data()) == b'1'

    def remember(self, name, pairs):
        if pairs:
            self.undos.append((name, pairs))
            del self.undos[:-50]
            self.changed.emit()

    @Slot('QVariantList', bool)
    def copy(self, paths, cut=False):
        if not paths:
            return
        data = QMimeData()
        data.setUrls([QUrl.fromLocalFile(path) for path in paths])
        data.setText('\n'.join(paths))
        data.setData(CUT, b'1' if cut else b'0')
        self.cut_paths = list(paths) if cut else []
        QGuiApplication.clipboard().setMimeData(data)
        self.changed.emit()

    @Slot('QVariantList')
    def copyPaths(self, paths):
        QGuiApplication.clipboard().setText('\n'.join(f'"{path}"' for path in paths))

    @Slot(str)
    def paste(self, folder):
        paths, cut = self.clipboard()
        paths = [path for path in paths if os.path.lexists(path)]
        if not paths:
            self.said.emit('There are no files to paste.')
            return
        real = os.path.realpath(folder)
        for path in paths:
            if os.path.isdir(path) and not os.path.islink(path) and (real + '/').startswith(os.path.realpath(path) + '/'):
                self.said.emit(f'"{os.path.basename(path)}" can\'t be put inside itself.')
                return
        self.put(paths, folder, not cut)
        if cut:
            QGuiApplication.clipboard().clear()

    @Slot('QVariantList', str, bool)
    def put(self, paths, folder, copy):
        """Copies or moves files into a folder."""
        real = os.path.realpath(folder)
        here = [path for path in paths if os.path.realpath(os.path.dirname(path)) == real]
        if not copy:
            # Moving something to where it already is does nothing.
            paths = [path for path in paths if path not in here]
            if paths:
                self.transfer('move', paths, folder)
            return
        others = [path for path in paths if path not in here]
        if others:
            self.transfer('copy', others, folder)
        for path in here:
            name = free_name(folder, os.path.basename(path), os.path.isdir(path), copy=True)
            self.run('copy', [path], os.path.join(folder, name), [(path, os.path.join(folder, name))], folder)

    def transfer(self, kind, paths, folder):
        # KDE asks about names that are taken. Those can't be undone here, as
        # what was there before may be gone.
        pairs = [(path, os.path.join(folder, os.path.basename(path))) for path in paths]
        self.run(kind, paths, folder, [pair for pair in pairs if not os.path.lexists(pair[1])], folder)

    def run(self, kind, paths, target, pairs, folder):
        job = QProcess(self)
        self.jobs.add(job)
        # Only worth a window if it is still going after a moment.
        progress = Progress(self, kind, [pair for pair in pairs if os.path.lexists(pair[0])])
        QTimer.singleShot(700, lambda: self.copying.emit(progress) if job in self.jobs and progress.pairs else None)
        progress.cancelled.connect(job.kill)

        def finished(code=0, status=None):
            if job not in self.jobs:
                return
            self.jobs.discard(job)
            progress.end()
            progress.deleteLater()
            good = code == 0 and job.error() != QProcess.ProcessError.FailedToStart
            if kind == 'move':
                done = [pair for pair in pairs if os.path.lexists(pair[1]) and not os.path.lexists(pair[0])]
            else:
                done = [pair for pair in pairs if os.path.lexists(pair[1])] if good else []
            self.remember(kind.capitalize(), done)
            if not good:
                self.said.emit(f'Not everything was {"moved" if kind == "move" else "copied"}.')
            self.touched.emit(folder, [pair[1] for pair in pairs if os.path.lexists(pair[1])])
            job.deleteLater()

        job.finished.connect(finished)
        job.errorOccurred.connect(lambda error: finished(1) if error == QProcess.ProcessError.FailedToStart else None)
        job.start('kioclient', ['--interactive', kind, *[address(path) for path in paths], address(target)])

    @Slot(str, str, result=bool)
    def rename(self, path, name):
        name = name.strip()
        folder, old = os.path.split(path)
        if not name or name == old:
            return True
        if '/' in name or name in ('.', '..'):
            self.said.emit("A file name can't contain a /.")
            return False
        target = os.path.join(folder, name)
        if os.path.lexists(target):
            self.said.emit(f'There is already something called "{name}" here.')
            return False
        try:
            os.rename(path, target)
        except OSError as problem:
            self.said.emit(f'"{old}" couldn\'t be renamed: {problem.strerror}.')
            return False
        self.remember('Rename', [(path, target)])
        self.touched.emit(folder, [target])
        return True

    @Slot('QVariantList')
    def recycle(self, paths):
        if any(in_bin(path) for path in paths):
            self.erase_asking([path for path in paths if in_bin(path)])
            return
        done = []
        for path in paths:
            # Not the home folder, or anything that it is in.
            place = None if (HOME + '/').startswith(path.rstrip('/') + '/') else to_trash(path)
            if place:
                done.append((path, place))
        self.remember('Delete', done)
        bin_sync()
        if len(done) < len(paths):
            self.said.emit(f'{len(paths) - len(done)} of {len(paths)} items couldn\'t be moved to the Trash.')
        if paths:
            self.touched.emit(os.path.dirname(paths[0]), [])

    def erase_asking(self, paths):
        """Asks, as Windows does, then deletes things in the Recycle Bin for good."""
        if len(paths) == 1:
            kind = 'folder' if os.path.isdir(paths[0]) and not os.path.islink(paths[0]) else 'file'
            title, text = f'Delete {kind.title()}', f'Are you sure you want to permanently delete this {kind}?'
        else:
            title, text = 'Delete Multiple Items', f'Are you sure you want to permanently delete these {len(paths)} items?'

        def answered(code=0, _status=None):
            if code != 0:
                return
            failed = sum(not erase(path) for path in paths)
            bin_sync()
            if failed:
                self.said.emit(f"{failed} of {len(paths)} items couldn't be deleted.")
            self.touched.emit(os.path.dirname(paths[0]), [])
        if not QStandardPaths.findExecutable('kdialog'):
            answered()
            return
        ask = QProcess(self)
        self.jobs.add(ask)
        ask.finished.connect(lambda code, status: (self.jobs.discard(ask), ask.deleteLater(), answered(code, status)))
        ask.start('kdialog', ['--title', title, '--warningyesno', text, '--yes-label', 'Yes', '--no-label', 'No'])

    @Slot(result=list)
    def templates(self):
        """The files in the Templates folder, which New offers as well."""
        folder = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.TemplatesLocation)
        if not folder or folder == HOME or not os.path.isdir(folder):
            return []
        return [{'name': split(name)[0], 'path': os.path.join(folder, name)} for name in sorted(os.listdir(folder), key=str.casefold)
                if not name.startswith('.') and os.path.isfile(os.path.join(folder, name))]

    @Slot(str, str, result=str)
    def create(self, folder, kind):
        """Makes a folder, an empty text file, or a copy of a template."""
        name = {'folder': 'New folder', 'text': 'New Text Document.txt'}.get(kind) or f'New {os.path.basename(kind)}'
        path = os.path.join(folder, free_name(folder, name, kind == 'folder'))
        try:
            if kind == 'folder':
                os.mkdir(path)
            elif kind == 'text':
                open(path, 'x').close()
            else:
                shutil.copyfile(kind, path)
        except OSError as problem:
            self.said.emit(f"That couldn't be made here: {problem.strerror}.")
            return ''
        self.remember('New', [('', path)])
        self.touched.emit(folder, [path])
        return path

    @Slot()
    def undo(self):
        if not self.undos:
            return
        name, pairs = self.undos.pop()
        failed, back = 0, []
        for old, new in reversed(pairs):
            if name == 'Delete':
                good = from_trash(new, old)
            elif name in ('New', 'Copy'):
                good = not os.path.lexists(new) or to_trash(new) is not None
            else:
                good = os.path.lexists(new) and not os.path.lexists(old)
                if good:
                    try:
                        os.rename(new, old)
                    except OSError:
                        try:
                            shutil.move(new, old)  # to another disk
                        except (OSError, shutil.Error):
                            good = False
            failed += not good
            if good and old and name != 'Copy':
                back.append(old)
        self.changed.emit()
        if name in ('Delete', 'New', 'Copy'):
            bin_sync()
        if failed:
            self.said.emit(f"{failed} of {len(pairs)} items couldn't be put back.")
        for folder in {os.path.dirname(path) for pair in pairs for path in pair if path}:
            self.touched.emit(folder, back)

    undoName = Property(str, lambda self: self.undos[-1][0] if self.undos else '', notify=changed)
    canPaste = Property(bool, lambda self: bool(self.clipboard()[0]), notify=changed)
    cut = Property(list, lambda self: self.cut_paths, notify=changed)
