"""The facts that the Properties window shows about files, and what it can change."""
import grp
import os
import pwd
import stat
import threading

from PySide6.QtCore import Property, QFileInfo, QLocale, QObject, QProcess, Signal, Slot

from actions import address

LOCALE = QLocale.system()
# Folders such as /proc, which the kernel makes up. Nothing in them is on a disk,
# and /proc/kcore says it is 128 TB.
MADE_UP = {'proc', 'sysfs', 'devtmpfs', 'devpts', 'cgroup', 'cgroup2', 'securityfs', 'debugfs', 'tracefs', 'configfs', 'pstore', 'bpf', 'efivarfs',
           'selinuxfs', 'fusectl', 'binfmt_misc', 'mqueue', 'hugetlbfs', 'rpc_pipefs', 'nsfs', 'fuse.portal'}


def made_up_folders():
    found = set()
    try:
        with open('/proc/self/mounts') as mounts:
            for line in mounts:
                _, place, kind = line.split()[:3]
                if kind in MADE_UP:
                    found.add(place)
    except OSError:
        pass
    return found


def walk(folder):
    """os.walk, but it doesn't go into those folders."""
    skip = made_up_folders()
    for place, folders, files in os.walk(folder):
        folders[:] = [name for name in folders if os.path.join(place, name) not in skip]
        yield place, folders, files


def long_date(moment):
    if not moment.isValid():
        return ''
    clock = LOCALE.timeFormat(QLocale.FormatType.LongFormat).replace('t', '').strip()  # without the time zone
    text = f'{LOCALE.toString(moment.date(), QLocale.FormatType.LongFormat)}, {LOCALE.toString(moment.time(), clock)}'
    return text.replace('\u202f', ' ')


class Properties(QObject):
    counted = Signal(object)
    totalChanged = Signal()

    def __init__(self, parent, actions, items, show_space, drive=None):
        """items: (path, kind, icon) of each file. drive: what drives() says, if this is one."""
        super().__init__(parent)
        self.actions, self.items, self.show_space, self.drive = actions, items, show_space, drive
        self.stopped = False
        self.sums = {'size': 'Counting...', 'disk': 'Counting...', 'contains': 'Counting...'}
        self.counted.connect(self.show_count)
        if drive:
            # The disk itself knows. A count would miss what this person can't open.
            self.sums = {each: self.show(drive[each]) for each in ('taken', 'free', 'capacity')}
        else:
            threading.Thread(target=self.count, daemon=True).start()

    def show(self, number):
        return f'{self.show_space(number)} ({LOCALE.toString(number)} bytes)'

    def count(self):
        size = disk = files = folders = 0
        skip = tuple(each + '/' for each in made_up_folders())
        for path, _, _ in self.items:
            real = not (os.path.realpath(path) + '/').startswith(skip)
            if os.path.isdir(path) and not os.path.islink(path):
                for place, names, others in walk(path):
                    if self.stopped:
                        return
                    folders += len(names)
                    files += len(others)
                    if not real:
                        continue
                    for name in others:
                        try:
                            info = os.lstat(os.path.join(place, name))
                        except OSError:
                            continue
                        size += info.st_size
                        disk += info.st_blocks * 512
            elif real:
                try:
                    info = os.stat(path)
                    size += info.st_size
                    disk += info.st_blocks * 512
                except OSError:
                    pass
        if not self.stopped:
            self.counted.emit((size, disk, files, folders))

    def show_count(self, sums):
        size, disk, files, folders = sums
        self.sums = {'size': self.show(size), 'disk': self.show(disk), 'contains': f'{files} Files, {folders} Folders'}
        self.totalChanged.emit()

    def get_info(self):
        path, kind, icon = self.items[0]
        one = len(self.items) == 1
        file = QFileInfo(path)
        kinds = {each[1] for each in self.items}
        mine = file.ownerId() == os.getuid()
        return {
            'one': one, 'drive': bool(self.drive), 'system': self.drive['system'] if self.drive else '', 'path': path, 'icon': icon, 'folder': one and os.path.isdir(path),
            'name': self.drive['name'] if self.drive else (os.path.basename(path) or path) if one else f'{len(self.items)} items',
            'kind': kinds.pop() if len(kinds) == 1 else 'Multiple types',
            'place': os.path.dirname(path),
            'created': long_date(file.birthTime()) if one else '',
            'modified': long_date(file.lastModified()) if one else '',
            'readOnly': one and not os.access(path, os.W_OK),
            'hidden': os.path.basename(path).startswith('.'),
            'mine': mine,
            'renames': one and not self.drive and path != '/' and os.access(os.path.dirname(path), os.W_OK)
            and not (os.path.expanduser('~') + '/').startswith(path.rstrip('/') + '/'),
        }

    @Slot(result=list)
    def people(self):
        """Who can do what. Linux has an owner, a group, and everyone else."""
        path = self.items[0][0]
        try:
            info = os.stat(path)
        except OSError:
            return []
        try:
            owner = pwd.getpwuid(info.st_uid).pw_name
        except KeyError:
            owner = str(info.st_uid)
        try:
            group = grp.getgrgid(info.st_gid).gr_name
        except KeyError:
            group = str(info.st_gid)
        folder, result = stat.S_ISDIR(info.st_mode), []
        for name, label, icon, shift in ((owner, f'{owner} (owner)', 'user-identity', 6), (group, f'{group} (group)', 'system-users', 3),
                                         ('Everyone', 'Everyone', 'system-users', 0)):
            read, write, run = (bool(info.st_mode >> shift & bit) for bit in (4, 2, 1))
            rights = [['Full control', read and write and run and shift == 6], ['Modify', read and write], ['Read & execute', read and run]]
            if folder:
                rights.append(['List folder contents', read and run])
            result.append({'name': name, 'label': label, 'icon': icon, 'rights': rights + [['Read', read], ['Write', write]]})
        return result

    @Slot(str, bool, result=bool)
    def apply(self, name, read_only):
        path, kind, icon = self.items[0]
        info = self.get_info()
        if info['one'] and not info['folder'] and info['mine'] and read_only != info['readOnly']:
            mode = stat.S_IMODE(os.stat(path).st_mode)
            try:
                os.chmod(path, mode & ~0o222 if read_only else mode | 0o200)
            except OSError as problem:
                self.actions.said.emit(f"That couldn't be changed: {problem.strerror}.")
                return False
        if info['renames'] and name.strip() not in ('', info['name']):
            if not self.actions.rename(path, name):
                return False
            self.items[0] = (os.path.join(os.path.dirname(path), name.strip()), kind, icon)
        self.totalChanged.emit()
        return True

    @Slot()
    def editInKde(self):
        QProcess.startDetached('kioclient', ['openProperties', address(self.items[0][0])])

    @Slot()
    def stop(self):
        self.stopped = True
        self.deleteLater()

    info = Property('QVariantMap', get_info, notify=totalChanged)
    total = Property('QVariantMap', lambda self: self.sums, notify=totalChanged)
