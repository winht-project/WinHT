"""
What the Display, Sound and Personalization pages change. All of it is KDE's own
settings, changed through KDE's command-line tools, so KDE's pages stay in step.
Commands run beside the window, so a slow one never freezes it.
"""
import json
import os
import re
import shutil
import socket
import subprocess
import threading
from pathlib import Path

from PySide6.QtCore import Property, QObject, QTimer, Signal, Slot

CONFIG = os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config')
DATA = os.environ.get('XDG_DATA_HOME') or os.path.expanduser('~/.local/share')


def run(*command, timeout=10):
    """A command's output, or nothing when it isn't there or fails."""
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=timeout).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ''


def later(*command):
    """Runs a command that changes something, without waiting for it."""
    if shutil.which(command[0]):
        subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def dbus(*arguments):
    tool = next((tool for tool in ('qdbus-qt6', 'qdbus6', '/usr/lib/qt6/bin/qdbus', 'qdbus') if shutil.which(tool)), None)
    return run(tool, *arguments) if tool else ''


class Reader(QObject):
    """Reads something in a thread and hands it back to the window's thread."""
    done = Signal(object)

    def __init__(self, parent, read, use):
        super().__init__(parent)
        self.read = read
        self.done.connect(use)
        self.busy = False

    def start(self):
        if self.busy:
            return
        self.busy = True

        def work():
            try:
                result = self.read()
            except Exception:  # a tool that answers in a way we don't expect
                result = None
            self.busy = False
            self.done.emit(result)
        threading.Thread(target=work, daemon=True).start()


class Display(QObject):
    """Screens, from kscreen-doctor, and night light, from KWin."""
    changed = Signal()
    SCALES = [1, 1.25, 1.5, 1.75, 2, 2.25, 2.5, 3]

    def __init__(self, parent=None):
        super().__init__(parent)
        self.screens = []
        self.night = False
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        found = json.loads(run('kscreen-doctor', '-j') or '{}').get('outputs', [])
        night = dbus('org.kde.KWin', '/org/kde/KWin/NightLight', 'org.kde.KWin.NightLight.enabled') == 'true'
        return found, night

    def use(self, result):
        if not result:
            return
        found, self.night = result
        screens = []
        for output in found:
            if not output.get('connected') or not output.get('enabled'):
                continue
            # Each size once, at its best refresh rate, biggest first.
            best = {}
            for mode in output.get('modes', []):
                size = (mode['size']['width'], mode['size']['height'])
                if size not in best or mode['refreshRate'] > best[size]['refreshRate']:
                    best[size] = mode
            current = next((mode for mode in output['modes'] if mode['id'] == output.get('currentModeId')), None)
            preferred = output.get('preferredModes') or []
            modes = []
            for size, mode in sorted(best.items(), key=lambda pair: pair[0][0] * pair[0][1], reverse=True):
                if current and size == (current['size']['width'], current['size']['height']):
                    mode = current
                label = f'{size[0]} × {size[1]}' + (' (Recommended)' if mode['id'] in preferred else '')
                modes.append({'id': mode['id'], 'label': label})
            screens.append({
                'name': output['name'], 'mode': output.get('currentModeId'), 'modes': modes,
                'scale': output.get('scale', 1), 'rotation': output.get('rotation', 1),
                'brightness': round(output.get('brightness', 1) * 100),
            })
        self.screens = screens
        self.changed.emit()

    @Slot()
    def refresh(self):
        self.reader.start()

    screenList = Property(list, lambda self: self.screens, notify=changed)
    nightLight = Property(bool, lambda self: self.night, notify=changed)
    scales = Property(list, lambda self: self.SCALES, constant=True)

    def apply(self, *settings):
        threading.Thread(target=lambda: (run('kscreen-doctor', *settings), self.reader.start()), daemon=True).start()

    @Slot(str, str)
    def setMode(self, name, mode):
        self.apply(f'output.{name}.mode.{mode}')

    @Slot(str, float)
    def setScale(self, name, scale):
        self.apply(f'output.{name}.scale.{scale:g}')

    @Slot(str, int)
    def setRotation(self, name, rotation):
        # KScreen's numbers: 1 normal, 2 left, 4 upside down, 8 right.
        word = {1: 'normal', 2: 'left', 4: 'inverted', 8: 'right'}.get(rotation, 'normal')
        self.apply(f'output.{name}.rotation.{word}')

    @Slot(str, int)
    def setBrightness(self, name, percent):
        # Straight away while the slider moves; no need to read it all again.
        later('kscreen-doctor', f'output.{name}.brightness.{max(0, min(100, percent))}')

    @Slot(bool)
    def setNightLight(self, on):
        later('sh', '-c', f'kwriteconfig6 --file kwinrc --group NightColor --key Active {"true" if on else "false"} && '
              '(qdbus-qt6 org.kde.KWin /KWin reconfigure || qdbus6 org.kde.KWin /KWin reconfigure || qdbus org.kde.KWin /KWin reconfigure)')
        self.night = on
        self.changed.emit()
        QTimer.singleShot(1500, self.refresh)


class Sound(QObject):
    """Speakers and microphones, from PipeWire's PulseAudio side (pactl)."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {'outputs': [], 'inputs': [], 'output': '', 'input': '', 'volume': 0, 'muted': False, 'inVolume': 0, 'inMuted': False}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()
        # Volume keys and other apps change it too, so look again while the page is open.
        self.timer = QTimer(self, interval=2000)
        self.timer.timeout.connect(self.reader.start)

    @staticmethod
    def devices(kind):
        found = []
        for device in json.loads(run('pactl', '-f', 'json', 'list', kind) or '[]'):
            if kind == 'sources' and device.get('monitor_source') == '' and device['name'].endswith('.monitor'):
                continue
            if kind == 'sources' and '.monitor' in device['name']:
                continue
            found.append({'name': device['name'], 'label': Sound.label(device)})
            found[-1].update(Sound.level(device))
        return found

    @staticmethod
    def label(device):
        """A short name. pactl writes "(null)" for names it can't put in JSON, such as ones with a curly apostrophe."""
        properties = device.get('properties', {})
        for text in (device.get('description'), properties.get('device.description'), properties.get('node.nick')):
            if text and text != '(null)':
                # Drop the chip details in brackets, which make sound cards' names very long.
                short = text
                while (shorter := re.sub(r'\s*[(\[][^()\[\]]*[)\]]', '', short)) != short:
                    short = shorter
                return short.strip() or text
        # AirPlay speakers are named after the computer: raop_sink.Mikes-MacBook-Pro-2.local.<address>
        match = re.match(r'raop_(?:sink|source)\.(.+?)\.local', device['name'])
        return match[1].replace('-', ' ') if match else device['name']

    @staticmethod
    def level(device):
        volumes = [int(channel['value_percent'].rstrip('%')) for channel in device.get('volume', {}).values()]
        return {'volume': max(volumes or [0]), 'muted': device.get('mute', False)}

    def read(self):
        outputs, inputs = self.devices('sinks'), self.devices('sources')
        output, source = run('pactl', 'get-default-sink'), run('pactl', 'get-default-source')
        now = next((each for each in outputs if each['name'] == output), {})
        heard = next((each for each in inputs if each['name'] == source), {})
        return {'outputs': outputs, 'inputs': inputs, 'output': output, 'input': source,
                'volume': now.get('volume', 0), 'muted': now.get('muted', False), 'inVolume': heard.get('volume', 0), 'inMuted': heard.get('muted', False)}

    def use(self, state):
        if state and state != self.state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    @Slot(bool)
    def watch(self, on):
        if on:
            self.reader.start()
            self.timer.start()
        else:
            self.timer.stop()

    def change(self, *command):
        threading.Thread(target=lambda: (run('pactl', *command), self.reader.start()), daemon=True).start()

    @Slot(str)
    def setOutput(self, name):
        self.change('set-default-sink', name)

    @Slot(str)
    def setInput(self, name):
        self.change('set-default-source', name)

    @Slot(int)
    def setVolume(self, percent):
        self.state['volume'] = percent
        later('pactl', 'set-sink-volume', '@DEFAULT_SINK@', f'{percent}%')

    @Slot(int)
    def setInputVolume(self, percent):
        self.state['inVolume'] = percent
        later('pactl', 'set-source-volume', '@DEFAULT_SOURCE@', f'{percent}%')

    @Slot(bool)
    def setMuted(self, muted):
        self.change('set-sink-mute', '@DEFAULT_SINK@', '1' if muted else '0')

    @Slot(bool)
    def setInputMuted(self, muted):
        self.change('set-source-mute', '@DEFAULT_SOURCE@', '1' if muted else '0')


# Windows 11's accent colours, in the order its Colors page shows them.
ACCENTS = ['#ffb900', '#ff8c00', '#f7630c', '#ca5010', '#da3b01', '#ef6950', '#d13438', '#ff4343',
           '#e74856', '#e81123', '#ea005e', '#c30052', '#e3008c', '#bf0077', '#c239b3', '#9a0089',
           '#0078d4', '#0063b1', '#8e8cd8', '#6b69d6', '#8764b8', '#744da9', '#b146c2', '#881798',
           '#0099bc', '#2d7d9a', '#00b7c3', '#038387', '#00b294', '#018574', '#00cc6a', '#10893e',
           '#7a7574', '#5d5a58', '#68768a', '#515c6b', '#567c73', '#486860', '#498205', '#107c10']


class Background(QObject):
    """The wallpaper and the accent colour."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.pictures = []
        self.auto = False
        self.now = ''
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    @staticmethod
    def thumbnail(folder):
        """A KDE wallpaper folder's own small picture, or its smallest image."""
        shot = folder / 'contents' / 'screenshot.png'
        if shot.exists():
            return str(shot)
        images = sorted((folder / 'contents' / 'images').glob('*'), key=lambda path: path.stat().st_size)
        return str(images[0]) if images else ''

    def read(self):
        found = []
        for root in (Path(DATA) / 'wallpapers', Path('/usr/share/wallpapers'), Path('/usr/share/backgrounds')):
            if not root.is_dir():
                continue
            for each in sorted(root.iterdir()):
                if each.is_dir() and (each / 'contents').is_dir():
                    found.append({'path': str(each), 'thumb': self.thumbnail(each), 'name': each.name})
                elif each.suffix.lower() in ('.png', '.jpg', '.jpeg', '.webp'):
                    found.append({'path': str(each), 'thumb': str(each), 'name': each.stem})
        auto = run('kreadconfig6', '--file', 'kdeglobals', '--group', 'General', '--key', 'accentColorFromWallpaper') == 'true'
        try:
            import winht_look
            now = winht_look.wallpaper_path(False)
        except Exception:  # no wallpaper set, or one that isn't a picture
            now = ''
        return [each for each in found if each['thumb']], auto, now

    def use(self, result):
        if result:
            self.pictures, self.auto, self.now = result
            self.changed.emit()

    wallpapers = Property(list, lambda self: self.pictures, notify=changed)
    accents = Property(list, lambda self: ACCENTS, constant=True)
    autoAccent = Property(bool, lambda self: self.auto, notify=changed)
    current = Property(str, lambda self: self.now, notify=changed)

    @Slot(str)
    def setWallpaper(self, path):
        path = path[7:] if path.startswith('file://') else path
        later('plasma-apply-wallpaperimage', path)
        QTimer.singleShot(1500, self.reader.start)

    @Slot(str)
    def setAccent(self, colour):
        self.auto = False
        self.changed.emit()
        later('sh', '-c', 'kwriteconfig6 --file kdeglobals --group General --key accentColorFromWallpaper false && '
              f'plasma-apply-colorscheme --accent-color "{colour}"')

    @Slot(bool)
    def setAutoAccent(self, on):
        self.auto = on
        self.changed.emit()
        if on:
            later('kwriteconfig6', '--notify', '--file', 'kdeglobals', '--group', 'General', '--key', 'accentColorFromWallpaper', 'true')


class Device(QObject):
    """This computer, and how it is connected, for the Home page."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.facts = {'processor': '', 'memory': '', 'edition': '', 'build': '', 'network': '', 'networkState': ''}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        facts = {}
        try:
            names = [line.split(':', 1)[1].strip() for line in Path('/proc/cpuinfo').read_text().splitlines() if line.startswith('model name')]
            facts['processor'] = names[0] if names else ''
        except OSError:
            facts['processor'] = ''
        try:
            kilobytes = int(next(line.split()[1] for line in Path('/proc/meminfo').read_text().splitlines() if line.startswith('MemTotal')))
            facts['memory'] = f'{kilobytes / 1024 / 1024:.1f} GB'
        except (OSError, StopIteration, ValueError):
            facts['memory'] = ''
        release = {}
        try:
            for line in Path('/etc/os-release').read_text().splitlines():
                if '=' in line:
                    key, value = line.split('=', 1)
                    release[key] = value.strip('"')
        except OSError:
            pass
        facts['edition'] = release.get('PRETTY_NAME', release.get('NAME', 'Linux'))
        facts['build'] = os.uname().release
        # The connection in use: Wi-Fi's network name, or the wired connection's.
        facts['network'], facts['networkState'] = '', 'Not connected'
        for line in run('nmcli', '-t', '-f', 'NAME,TYPE', 'connection', 'show', '--active').splitlines():
            name, _, kind = line.rpartition(':')
            if kind in ('802-11-wireless', '802-3-ethernet'):
                facts['network'], facts['networkState'] = name.replace('\\:', ':'), 'Connected'
                facts['wifi'] = kind == '802-11-wireless'
                break
        return facts

    def use(self, facts):
        if facts:
            self.facts = facts
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.facts, notify=changed)

    @Slot()
    def refresh(self):
        self.reader.start()


class Network(QObject):
    """Connections from NetworkManager (nmcli), and the radios."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {'connections': [], 'wifi': None}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    @staticmethod
    def fields(text):
        """nmcli's terse "NAME:value" lines, with its escaped colons put back."""
        found = []
        for line in text.splitlines():
            key, _, value = line.partition(':')
            found.append((key, value.replace('\\:', ':')))
        return found

    def read(self):
        connections = []
        for line in run('nmcli', '-t', '-f', 'NAME,TYPE,DEVICE', 'connection', 'show', '--active').splitlines():
            parts = re.split(r'(?<!\\):', line)
            if len(parts) < 3 or parts[1] not in ('802-3-ethernet', '802-11-wireless'):
                continue
            name, kind, device = parts[0].replace('\\:', ':'), parts[1], parts[2]
            facts = dict(self.fields(run('nmcli', '-t', '-f', 'GENERAL.HWADDR,GENERAL.VENDOR,GENERAL.PRODUCT,GENERAL.DRIVER,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS,CAPABILITIES.SPEED', 'device', 'show', device)))
            settings = dict(self.fields(run('nmcli', '-t', '-f', 'ipv4.method,connection.metered', 'connection', 'show', name)))
            pick = lambda prefix: [value for key, value in facts.items() if key.startswith(prefix) and value]  # noqa: E731
            details = [['Link speed:', facts.get('CAPABILITIES.SPEED', '')], ['IPv6 address:', '\n'.join(pick('IP6.ADDRESS'))],
                       ['IPv4 address:', '\n'.join(address.split('/')[0] for address in pick('IP4.ADDRESS'))],
                       ['IPv4 default gateway:', facts.get('IP4.GATEWAY', '')], ['IPv4 DNS servers:', '\n'.join(pick('IP4.DNS'))],
                       ['Manufacturer:', facts.get('GENERAL.VENDOR', '')], ['Description:', facts.get('GENERAL.PRODUCT', '')],
                       ['Driver:', facts.get('GENERAL.DRIVER', '')], ['Physical address (MAC):', facts.get('GENERAL.HWADDR', '')]]
            connections.append({'name': name, 'wifi': kind == '802-11-wireless', 'device': device,
                                 'automatic': settings.get('ipv4.method', 'auto') == 'auto',
                                 'metered': settings.get('connection.metered', '').startswith('yes'),
                                 'details': [pair for pair in details if pair[1]]})
        radio = run('nmcli', '-t', 'radio', 'wifi')
        return {'connections': connections, 'wifi': None if not radio else radio == 'enabled',
                'hasWifi': 'wifi' in run('nmcli', '-t', '-f', 'TYPE', 'device').split()}

    def use(self, state):
        if state and state != self.state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    @Slot()
    def refresh(self):
        self.reader.start()

    @Slot(bool)
    def setWifi(self, on):
        threading.Thread(target=lambda: (run('nmcli', 'radio', 'wifi', 'on' if on else 'off'), self.reader.start()), daemon=True).start()

    @Slot(str, bool)
    def setMetered(self, name, metered):
        threading.Thread(target=lambda: (run('nmcli', 'connection', 'modify', name, 'connection.metered', 'yes' if metered else 'no'),
                                         self.reader.start()), daemon=True).start()

    @Slot(str)
    def copy(self, text):
        from PySide6.QtGui import QGuiApplication
        QGuiApplication.clipboard().setText(text)


class Updates(QObject):
    """Software updates, from PackageKit (pkcon), which Discover also uses. Pausing and
    automatic updates are Discover's own settings, so its notifier follows them."""
    changed = Signal()
    KINDS = {'Security': 0, 'Important': 1, 'Bugfix': 2, 'Enhancement': 3, 'Normal': 4, 'Low': 5}
    DISCOVER = ('PlasmaDiscoverUpdates', 'Global')

    def __init__(self, shared, parent=None):
        super().__init__(parent)
        self.shared = shared
        self.state = {'checking': False, 'count': -1, 'packages': [], 'security': 0, 'checked': self.when(),
                      'history': [], 'historyBusy': False}
        self.resume_if_due()
        self.state.update(self.options())
        self.reader = Reader(self, self.read, self.use)
        self.history_reader = Reader(self, self.read_history, self.use_history)

    # "Today, 1:17 pm", "Yesterday, ..." or "16 December 2026, ...", as Windows Update says it.
    def when(self):
        from PySide6.QtCore import QDate, QDateTime
        stamp = QDateTime.fromString(self.shared.get('updates/checked_at', ''), 'yyyy-MM-ddTHH:mm:ss')
        if not stamp.isValid():
            return self.shared.get('updates/last_checked', '')
        days = stamp.date().daysTo(QDate.currentDate())
        day = 'Today' if days == 0 else 'Yesterday' if days == 1 else stamp.toString('d MMMM yyyy')
        return f"{day}, {stamp.toString('h:mm ap')}"

    @staticmethod
    def parse(line):
        """"Security   name-1:1.2-3.fc45.x86_64 (updates)" as its parts. pkcon also writes plain
        sentences here, such as "There are no updates available at this time.", which aren't packages."""
        match = re.match(r'\s*(\w+(?: fix)?)\s+(\S+-\d\S*\.\w+)(?:\s+\((.*)\))?\s*$', line)
        if not match or line.lstrip().startswith('There '):
            return None
        whole = match[2].split(';')[0]
        parts = re.match(r'(.+)-([^-]+-[^-]+)\.([^.]+)$', whole)
        name, version, arch = parts.groups() if parts else (whole, '', '')
        return {'kind': match[1].replace(' fix', 'fix').title(), 'name': name, 'version': version, 'arch': arch, 'repo': match[3] or '', 'id': whole}

    def read(self):
        output = run('pkcon', '-p', 'get-updates', timeout=300)
        found, started = [], False
        for line in output.splitlines():
            if line.startswith('Results:'):
                started = True
            elif started and line.strip():
                package = self.parse(line)
                if package:
                    found.append(package)
        found.sort(key=lambda each: (self.KINDS.get(each['kind'], 4), each['name'].lower()))
        return found

    def use(self, packages):
        from PySide6.QtCore import QDateTime
        packages = packages or []
        self.shared.setValue('updates/checked_at', QDateTime.currentDateTime().toString('yyyy-MM-ddTHH:mm:ss'))
        self.state = dict(self.state, checking=False, count=len(packages), packages=packages,
                          security=sum(each['kind'] == 'Security' for each in packages), checked=self.when())
        self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    @Slot()
    def check(self):
        if not self.state['checking']:
            self.state = dict(self.state, checking=True)
            self.changed.emit()
            self.reader.start()

    # Pause: Discover's notifier stops when its interval is below zero, which also stops
    # automatic updates. The old interval comes back on the day, from a timer, or from here.
    def options(self):
        from PySide6.QtCore import QDate
        until = QDate.fromString(self.shared.get('updates/paused_until', ''), 'yyyy-MM-dd')
        return {'paused': until.isValid(), 'pausedUntil': until.toString('d MMMM yyyy') if until.isValid() else '',
                'automatic': read_config(*self.DISCOVER, 'UseUnattendedUpdates', 'false') == 'true'}

    def resume_if_due(self):
        from PySide6.QtCore import QDate
        until = QDate.fromString(self.shared.get('updates/paused_until', ''), 'yyyy-MM-dd')
        if until.isValid() and until <= QDate.currentDate():
            self.resume()

    @Slot(int)
    def pause(self, weeks):
        from PySide6.QtCore import QDate
        if weeks <= 0:
            self.resume()
            return
        if not self.shared.get('updates/paused_until', ''):
            self.shared.setValue('updates/interval_before_pause', read_config(*self.DISCOVER, 'RequiredNotificationInterval', '86400'))
        until = QDate.currentDate().addDays(7 * weeks)
        self.shared.setValue('updates/paused_until', until.toString('yyyy-MM-dd'))
        write_config(*self.DISCOVER, 'RequiredNotificationInterval', '-1')
        # A user timer gives the interval back that day, even if Settings isn't opened.
        interval = self.shared.get('updates/interval_before_pause', '') or '86400'
        timer = ['systemd-run', '--user', '--unit=winht-resume-updates', '--on-calendar=' + until.toString('yyyy-MM-dd') + ' 00:00:00',
                 'kwriteconfig6', '--notify', '--file', 'PlasmaDiscoverUpdates', '--group', 'Global', '--key', 'RequiredNotificationInterval', interval]
        threading.Thread(target=lambda: (run('systemctl', '--user', 'stop', 'winht-resume-updates.timer'), run(*timer)), daemon=True).start()
        self.state.update(self.options())
        self.changed.emit()

    @Slot()
    def resume(self):
        interval = self.shared.get('updates/interval_before_pause', '') or '86400'
        write_config(*self.DISCOVER, 'RequiredNotificationInterval', '86400' if interval.startswith('-') else interval)
        self.shared.setValue('updates/paused_until', '')
        self.shared.setValue('updates/interval_before_pause', '')
        later('systemctl', '--user', 'stop', 'winht-resume-updates.timer')
        self.state.update(self.options())
        self.changed.emit()

    @Slot(bool)
    def setAutomatic(self, on):
        write_config(*self.DISCOVER, 'UseUnattendedUpdates', 'true' if on else 'false')
        self.state.update(self.options())
        self.changed.emit()

    # Update history: dnf's own record, which has what Discover and pkcon installed too.
    def read_history(self):
        from PySide6.QtCore import QDateTime
        try:
            entries = json.loads(run('dnf', '-q', '-C', 'history', 'list', '--json', timeout=60) or '[]')
        except ValueError:
            entries = []
        shown = []
        for entry in sorted(entries, key=lambda each: -int(each.get('id', 0))):
            stamp = QDateTime.fromSecsSinceEpoch(int(entry.get('start_time', 0)))
            actions = [each for each in entry.get('actions', []) if each]
            count = int(entry.get('altered_count', 0))
            shown.append({'id': entry.get('id', 0), 'when': stamp.toString('d MMMM yyyy, h:mm ap'),
                          'what': ', '.join(actions) or 'Change',
                          'count': f"{count} package" + ('' if count == 1 else 's'),
                          'command': (entry.get('command_line') or '').strip(),
                          'ok': entry.get('status', 'Ok') == 'Ok'})
        return shown

    def use_history(self, history):
        self.state = dict(self.state, history=history or [], historyBusy=False)
        self.changed.emit()

    @Slot()
    def loadHistory(self):
        if not self.state['historyBusy']:
            self.state = dict(self.state, historyBusy=True)
            self.changed.emit()
            self.history_reader.start()


def read_config(file, group, key, usual=''):
    """A KDE setting; group may be "AC/Display" for nested groups."""
    arguments = ['kreadconfig6', '--file', file]
    for part in group.split('/'):
        arguments += ['--group', part]
    return run(*arguments, '--key', key, '--default', str(usual)) or str(usual)


def write_config(file, group, key, value):
    arguments = ['kwriteconfig6', '--notify', '--file', file]
    for part in group.split('/'):
        arguments += ['--group', part]
    run(*arguments, '--key', key, str(value).lower() if isinstance(value, bool) else str(value))


class Power(QObject):
    """When the screen turns off and the computer sleeps, from PowerDevil's settings."""
    changed = Signal()
    # Windows' choices, in seconds; 0 means never.
    TIMES = [60, 120, 180, 300, 600, 900, 1200, 1500, 1800, 2700, 3600, 7200, 10800, 14400, 18000, 0]

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {}
        self.battery = any(Path(each, 'type').read_text().strip() == 'Battery'
                           for each in Path('/sys/class/power_supply').glob('*') if (Path(each) / 'type').exists())
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def profiles(self):
        return ['AC', 'Battery'] if self.battery else ['AC']

    def read(self):
        state = {}
        for profile in self.profiles():
            screen = read_config('powerdevilrc', f'{profile}/Display', 'TurnOffDisplayWhenIdle', 'true') == 'true'
            sleep = read_config('powerdevilrc', f'{profile}/SuspendAndShutdown', 'AutoSuspendAction', '1') != '0'
            state[profile] = {
                'screen': int(read_config('powerdevilrc', f'{profile}/Display', 'TurnOffDisplayIdleTimeoutSec', '600')) if screen else 0,
                'sleep': int(read_config('powerdevilrc', f'{profile}/SuspendAndShutdown', 'AutoSuspendIdleTimeoutSec', '900')) if sleep else 0,
            }
            for key in ('screen', 'sleep'):
                if state[profile][key] < 0:
                    state[profile][key] = 0
        return state

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)
    times = Property(list, lambda self: self.TIMES, constant=True)
    hasBattery = Property(bool, lambda self: self.battery, constant=True)

    @staticmethod
    def reload():
        dbus('org.kde.Solid.PowerManagement', '/org/kde/Solid/PowerManagement', 'org.kde.Solid.PowerManagement.reparseConfiguration')
        dbus('org.kde.Solid.PowerManagement', '/org/kde/Solid/PowerManagement', 'org.kde.Solid.PowerManagement.refreshStatus')

    @Slot(str, int)
    def setScreen(self, profile, seconds):
        def work():
            write_config('powerdevilrc', f'{profile}/Display', 'TurnOffDisplayWhenIdle', seconds > 0)
            if seconds > 0:
                write_config('powerdevilrc', f'{profile}/Display', 'TurnOffDisplayIdleTimeoutSec', seconds)
            self.reload()
            self.reader.start()
        threading.Thread(target=work, daemon=True).start()

    @Slot(str, int)
    def setSleep(self, profile, seconds):
        def work():
            write_config('powerdevilrc', f'{profile}/SuspendAndShutdown', 'AutoSuspendAction', 1 if seconds > 0 else 0)
            if seconds > 0:
                write_config('powerdevilrc', f'{profile}/SuspendAndShutdown', 'AutoSuspendIdleTimeoutSec', seconds)
            self.reload()
            self.reader.start()
        threading.Thread(target=work, daemon=True).start()


class Clock(QObject):
    """Time zone and network time (timedatectl), and the taskbar clock's look."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {'zone': '', 'automatic': True, 'zones': [], 'hours24': False, 'seconds': False}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        facts = dict(line.split('=', 1) for line in run('timedatectl', 'show').splitlines() if '=' in line)
        zones = run('timedatectl', 'list-timezones').splitlines()
        # The taskbar clock's own settings: 2 is 24-hour, 1 is 12-hour, 0 follows the region.
        text = Path(CONFIG, 'plasma-org.kde.plasma.desktop-appletsrc').read_text(errors='replace') if Path(CONFIG, 'plasma-org.kde.plasma.desktop-appletsrc').exists() else ''
        hours = re.findall(r'use24hFormat=(\d)', text)
        seconds = re.findall(r'showSeconds=(\d)', text)
        region = read_config('plasma-localerc', 'Formats', 'LC_TIME', read_config('plasma-localerc', 'Formats', 'LANG', 'en_US'))
        hours24 = hours[0] == '2' if hours and hours[0] != '0' else not region.startswith(('en_US', 'en_AU', 'en_CA', 'en_NZ', 'en_PH', 'en_IN'))
        return {'zone': facts.get('Timezone', ''), 'automatic': facts.get('NTP', 'yes') == 'yes', 'zones': zones,
                'hours24': hours24, 'seconds': bool(seconds) and seconds[0] != '0'}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    def after(self, *command):
        threading.Thread(target=lambda: (run(*command), self.reader.start()), daemon=True).start()

    @Slot(str)
    def setZone(self, zone):
        self.after('timedatectl', 'set-timezone', zone)

    @Slot(bool)
    def setAutomatic(self, on):
        self.after('timedatectl', 'set-ntp', 'true' if on else 'false')

    def clock_setting(self, key, value):
        script = ('panels().forEach(function (panel) { panel.widgets("org.kde.plasma.digitalclock").forEach(function (clock) {'
                  f' clock.currentConfigGroup = ["Appearance"]; clock.writeConfig("{key}", {value}); }}); }});')
        self.after('sh', '-c', 'for t in qdbus-qt6 qdbus6 qdbus; do command -v $t >/dev/null && exec $t org.kde.plasmashell /PlasmaShell '
                   f"org.kde.PlasmaShell.evaluateScript '{script}'; done")

    @Slot(bool)
    def setHours24(self, on):
        self.state = dict(self.state, hours24=on)
        self.changed.emit()
        self.clock_setting('use24hFormat', 2 if on else 1)

    @Slot(bool)
    def setSeconds(self, on):
        self.state = dict(self.state, seconds=on)
        self.changed.emit()
        self.clock_setting('showSeconds', 2 if on else 0)


class Notices(QObject):
    """Do not disturb, and which notifications pop up, from Plasma's notification settings."""
    changed = Signal()
    FOREVER = '9999,12,31,23,59,59'

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        until = read_config('plasmanotifyrc', 'DoNotDisturb', 'Until', '')
        try:
            from datetime import datetime
            quiet = bool(until) and datetime(*map(int, until.split(','))) > datetime.now()
        except ValueError:
            quiet = False
        return {'quiet': quiet,
                'lowPriority': read_config('plasmanotifyrc', 'Notifications', 'LowPriorityPopups', 'true') == 'true',
                'critical': read_config('plasmanotifyrc', 'Notifications', 'CriticalInFullscreen', 'true') == 'true',
                'badges': read_config('plasmanotifyrc', 'Badges', 'InTaskManager', 'true') == 'true',
                'sounds': read_config('plasmanotifyrc', 'DoNotDisturb', 'NotificationSoundsMuted', 'false') != 'true'}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    def write(self, name, group, key, value, stored=None):
        self.state = dict(self.state, **{name: value})
        self.changed.emit()
        threading.Thread(target=lambda: write_config('plasmanotifyrc', group, key, value if stored is None else stored), daemon=True).start()

    @Slot(bool)
    def setQuiet(self, on):
        self.write('quiet', 'DoNotDisturb', 'Until', on, self.FOREVER if on else '')

    @Slot(bool)
    def setLowPriority(self, on):
        self.write('lowPriority', 'Notifications', 'LowPriorityPopups', on)

    @Slot(bool)
    def setCritical(self, on):
        self.write('critical', 'Notifications', 'CriticalInFullscreen', on)

    @Slot(bool)
    def setBadges(self, on):
        self.write('badges', 'Badges', 'InTaskManager', on)

    @Slot(bool)
    def setSounds(self, on):
        self.write('sounds', 'DoNotDisturb', 'NotificationSoundsMuted', on, not on)


def plasma_script(code):
    """Runs a Plasma desktop script, as taskbar.sh does, and returns what it printed."""
    return dbus('org.kde.plasmashell', '/PlasmaShell', 'org.kde.PlasmaShell.evaluateScript', code)


BAR = 'var bar = panels().filter(function (panel) { return panel.location === "bottom"; })[0];'


class Taskbar(QObject):
    """Where the taskbar's buttons sit, and whether it hides, through Plasma's scripting."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {'center': False, 'autohide': False, 'found': False}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        said = plasma_script(BAR + '''
            if (bar) {
                var first = bar.widgets().sort(function (a, b) { return a.index - b.index; })[0];
                print((first && first.type === "org.kde.plasma.panelspacer" ? "center" : "left") + " " + bar.hiding);
            }''')
        words = said.split()
        return {'found': len(words) == 2, 'center': words[:1] == ['center'], 'autohide': words[1:2] == ['autohide']}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    def change(self, name, value, code):
        self.state = dict(self.state, **{name: value})
        self.changed.emit()
        threading.Thread(target=lambda: (plasma_script(BAR + 'if (bar) {' + code + '}'), self.reader.start()), daemon=True).start()

    @Slot(bool)
    def setCenter(self, on):
        # Windows 11 centres Start and the apps. A stretching spacer on each side of them does that;
        # Plasma's own panel already has the one after them.
        self.change('center', on, '''
            var sorted = bar.widgets().sort(function (a, b) { return a.index - b.index; });
            var first = sorted[0];
            if (%s) {
                if (!first || first.type !== "org.kde.plasma.panelspacer") {
                    var spacer = bar.addWidget("org.kde.plasma.panelspacer");
                    spacer.index = 0;
                }
                var tasks = bar.widgets().filter(function (w) { return w.type.indexOf("tasks") >= 0 || w.type === "org.kde.plasma.taskmanager"; })[0];
                var after = bar.widgets().filter(function (w) { return w.type === "org.kde.plasma.panelspacer" && tasks && w.index > tasks.index; });
                if (tasks && !after.length) bar.addWidget("org.kde.plasma.panelspacer").index = tasks.index + 1;
            } else if (first && first.type === "org.kde.plasma.panelspacer") {
                first.remove();
            }''' % ('true' if on else 'false'))

    @Slot(bool)
    def setAutohide(self, on):
        self.change('autohide', on, 'bar.hiding = "%s";' % ('autohide' if on else 'none'))


class StartMenu(QObject):
    """The WinHT Start menu's own settings."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.by_name = False
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        said = plasma_script('panels().forEach(function (panel) { panel.widgets("winht.start").forEach(function (start) {'
                             ' start.currentConfigGroup = ["General"]; print(start.readConfig("allByName", false)); }); });')
        return 'true' in said

    def use(self, by_name):
        if by_name is not None:
            self.by_name = by_name
            self.changed.emit()

    allByName = Property(bool, lambda self: self.by_name, notify=changed)

    @Slot(bool)
    def setAllByName(self, on):
        self.by_name = on
        self.changed.emit()
        threading.Thread(target=lambda: plasma_script(
            'panels().forEach(function (panel) { panel.widgets("winht.start").forEach(function (start) {'
            f' start.currentConfigGroup = ["General"]; start.writeConfig("allByName", {"true" if on else "false"}); }}); }});'), daemon=True).start()


class Bluetooth(QObject):
    """Bluetooth through BlueZ's bluetoothctl, which KDE's Bluetooth page also drives."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {'adapter': False, 'on': False, 'devices': []}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        if not shutil.which('bluetoothctl'):
            return {'adapter': False, 'on': False, 'devices': []}
        show = run('bluetoothctl', 'show', timeout=5)
        if not show or 'No default controller' in show:
            return {'adapter': False, 'on': False, 'devices': []}
        devices = []
        for line in run('bluetoothctl', 'devices', 'Paired', timeout=5).splitlines():
            parts = line.split(' ', 2)
            if len(parts) == 3 and parts[0] == 'Device':
                info = run('bluetoothctl', 'info', parts[1], timeout=5)
                devices.append({'address': parts[1], 'name': parts[2], 'connected': 'Connected: yes' in info,
                                'icon': (re.search(r'Icon: (\S+)', info) or [None, 'bluetooth'])[1]})
        return {'adapter': True, 'on': 'Powered: yes' in show, 'devices': devices}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    @Slot()
    def refresh(self):
        self.reader.start()

    def after(self, *arguments):
        threading.Thread(target=lambda: (run('bluetoothctl', *arguments, timeout=20), self.reader.start()), daemon=True).start()

    @Slot(bool)
    def setOn(self, on):
        self.after('power', 'on' if on else 'off')

    @Slot(str, bool)
    def setConnected(self, address, on):
        self.after('connect' if on else 'disconnect', address)

    @Slot(str)
    def remove(self, address):
        self.after('remove', address)

    @Slot()
    def addDevice(self):
        later('bluedevil-wizard')


class Access(QObject):
    """Accessibility: animations, cursor size, sticky keys and the screen reader."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        return {'animations': float(read_config('kdeglobals', 'KDE', 'AnimationDurationFactor', '1') or 1) > 0,
                'cursor': int(read_config('kcminputrc', 'Mouse', 'cursorSize', '24') or 24),
                'sticky': read_config('kaccessrc', 'Keyboard', 'StickyKeys', 'false') == 'true',
                'reader': read_config('kaccessrc', 'ScreenReader', 'Enabled', 'false') == 'true'}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    def set(self, name, value, work):
        self.state = dict(self.state, **{name: value})
        self.changed.emit()
        threading.Thread(target=work, daemon=True).start()

    @Slot(bool)
    def setAnimations(self, on):
        # KDE's own default speed when on; 0 turns them off, as Windows' switch does.
        self.set('animations', on, lambda: write_config('kdeglobals', 'KDE', 'AnimationDurationFactor', 1 if on else 0))

    @Slot(int)
    def setCursor(self, size):
        def work():
            # As KDE's cursor page does: save the size, then tell KWin and apps that the cursor changed
            # (KGlobalSettings' change type 5). plasma-apply-cursortheme skips a theme that's already in use.
            write_config('kcminputrc', 'Mouse', 'cursorSize', size)
            run('dbus-send', '--session', '--type=signal', '/KGlobalSettings', 'org.kde.KGlobalSettings.notifyChange', 'int32:5', 'int32:0')
            dbus('org.kde.KWin', '/KWin', 'org.kde.KWin.reconfigure')
        self.set('cursor', size, work)

    @Slot(bool)
    def setSticky(self, on):
        self.set('sticky', on, lambda: write_config('kaccessrc', 'Keyboard', 'StickyKeys', on))

    @Slot(bool)
    def setReader(self, on):
        def work():
            write_config('kaccessrc', 'ScreenReader', 'Enabled', on)
            if on:
                later('orca')
            else:
                run('pkill', '-x', 'orca')
        self.set('reader', on, work)


class Privacy(QObject):
    """The screen lock, recent files, and file search (Baloo)."""
    changed = Signal()
    MINUTES = [1, 2, 3, 5, 10, 15, 30, 60, 0]

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        auto = read_config('kscreenlockerrc', 'Daemon', 'Autolock', 'true') == 'true'
        return {'lockAfter': int(read_config('kscreenlockerrc', 'Daemon', 'Timeout', '5') or 5) if auto else 0,
                'lockOnResume': read_config('kscreenlockerrc', 'Daemon', 'LockOnResume', 'true') == 'true',
                'recent': read_config('kdeglobals', 'RecentDocuments', 'UseRecent', 'true') == 'true',
                'search': 'running' in run('balooctl6', 'status').lower() or 'idle' in run('balooctl6', 'status').lower()}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)
    minutes = Property(list, lambda self: self.MINUTES, constant=True)

    def set(self, name, value, work):
        self.state = dict(self.state, **{name: value})
        self.changed.emit()
        threading.Thread(target=work, daemon=True).start()

    @staticmethod
    def reload_lock():
        dbus('org.freedesktop.ScreenSaver', '/ScreenSaver', 'org.kde.screensaver.configure')

    @Slot(int)
    def setLockAfter(self, minutes):
        def work():
            write_config('kscreenlockerrc', 'Daemon', 'Autolock', minutes > 0)
            if minutes > 0:
                write_config('kscreenlockerrc', 'Daemon', 'Timeout', minutes)
            self.reload_lock()
        self.set('lockAfter', minutes, work)

    @Slot(bool)
    def setLockOnResume(self, on):
        self.set('lockOnResume', on, lambda: (write_config('kscreenlockerrc', 'Daemon', 'LockOnResume', on), self.reload_lock()))

    @Slot(bool)
    def setRecent(self, on):
        self.set('recent', on, lambda: write_config('kdeglobals', 'RecentDocuments', 'UseRecent', on))

    @Slot(bool)
    def setSearch(self, on):
        self.set('search', on, lambda: run('balooctl6', 'enable' if on else 'disable'))


class Account(QObject):
    """Who is signed in."""
    def __init__(self, parent=None):
        super().__init__(parent)
        import grp
        import pwd
        user = pwd.getpwuid(os.getuid())
        groups = {group.gr_name for group in grp.getgrall() if user.pw_name in group.gr_mem}
        self.facts = {'login': user.pw_name, 'name': user.pw_gecos.split(',')[0] or user.pw_name,
                      'admin': bool(groups & {'wheel', 'sudo', 'admin'})}

    info = Property('QVariantMap', lambda self: self.facts, constant=True)


class Apps(QObject):
    """Default apps (xdg-mime) and apps that start when you sign in (~/.config/autostart)."""
    changed = Signal()
    KINDS = [['Web browser', 'x-scheme-handler/https'], ['File manager', 'inode/directory'], ['Email', 'x-scheme-handler/mailto'],
             ['Pictures', 'image/png'], ['Music', 'audio/mpeg'], ['Videos', 'video/mp4'], ['Text files', 'text/plain']]

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {'defaults': [], 'startup': []}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    @staticmethod
    def entry(path):
        """A .desktop file's name, icon and whether it's hidden."""
        values = {}
        try:
            for line in Path(path).read_text(errors='replace').splitlines():
                if line.startswith('[') and values:
                    break
                if '=' in line:
                    key, value = line.split('=', 1)
                    values.setdefault(key.strip(), value.strip())
        except OSError:
            pass
        return values

    @staticmethod
    def find(desktop):
        for root in (Path(DATA) / 'applications', Path('/usr/local/share/applications'), Path('/usr/share/applications'),
                     Path('/var/lib/flatpak/exports/share/applications'), Path(DATA) / 'flatpak/exports/share/applications'):
            if (root / desktop).exists():
                return root / desktop
        return None

    def read(self):
        defaults = []
        for label, kind in self.KINDS:
            desktop = run('xdg-mime', 'query', 'default', kind)
            found = self.find(desktop) if desktop else None
            values = self.entry(found) if found else {}
            defaults.append({'label': label, 'app': values.get('Name', desktop.removesuffix('.desktop') if desktop else 'None'),
                             'icon': values.get('Icon', '')})
        startup = []
        folder = Path(CONFIG, 'autostart')
        for path in sorted(folder.glob('*.desktop')) if folder.is_dir() else []:
            values = self.entry(path)
            startup.append({'file': str(path), 'name': values.get('Name', path.stem), 'icon': values.get('Icon', ''),
                            'on': values.get('Hidden', 'false') != 'true' and values.get('X-KDE-autostart-enabled', 'true') != 'false'})
        return {'defaults': defaults, 'startup': startup}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    @Slot(str, bool)
    def setStartup(self, file, on):
        path = Path(file)
        if path.parent != Path(CONFIG, 'autostart') or not path.exists():
            return
        lines = [line for line in path.read_text(errors='replace').splitlines() if not line.startswith('Hidden=')]
        at = next((index + 1 for index, line in enumerate(lines) if line.strip() == '[Desktop Entry]'), len(lines))
        lines.insert(at, f'Hidden={"false" if on else "true"}')
        path.write_text('\n'.join(lines) + '\n')
        self.reader.start()


def kwin_devices():
    """KWin's input devices, as (D-Bus interface, sysname)."""
    from PySide6.QtDBus import QDBusConnection, QDBusInterface
    bus = QDBusConnection.sessionBus()
    manager = QDBusInterface('org.kde.KWin', '/org/kde/KWin/InputDevice', 'org.kde.KWin.InputDeviceManager', bus)
    return [QDBusInterface('org.kde.KWin', '/org/kde/KWin/InputDevice/' + name, 'org.kde.KWin.InputDevice', bus)
            for name in (manager.property('devicesSysNames') or [])]


class Mouse(QObject):
    """Mice and touchpads, changed live through KWin and kept in kcminputrc as KDE's page does."""
    changed = Signal()
    KEYS = {'leftHanded': 'LeftHanded', 'pointerAcceleration': 'PointerAcceleration', 'naturalScroll': 'NaturalScroll',
            'scrollFactor': 'ScrollFactor', 'tapToClick': 'TapToClick'}

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {}
        self.pending = {}
        self.writes = []
        self.saving = threading.Lock()
        self.settle = QTimer(self, singleShot=True, interval=400)
        self.settle.timeout.connect(self.flush)
        self.read()

    def pointers(self, touchpad):
        return [device for device in kwin_devices() if device.property('pointer') and bool(device.property('touchpad')) == touchpad]

    @Slot()
    def read(self):
        mice, pads = self.pointers(False), self.pointers(True)
        first = mice[0] if mice else None
        pad = pads[0] if pads else None
        self.state = {'found': bool(first), 'touchpad': bool(pad),
                      'leftHanded': bool(first and first.property('leftHanded')),
                      'speed': float(first.property('pointerAcceleration') or 0) if first else 0,
                      'natural': bool(first and first.property('naturalScroll')),
                      'scroll': float(first.property('scrollFactor') or 1) if first else 1,
                      'tap': bool(pad and pad.property('tapToClick')),
                      'padNatural': bool(pad and pad.property('naturalScroll'))}
        self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    def apply(self, touchpad, name, value):
        # A slider reports every step of a drag. KWin saves kcminputrc itself on
        # each change, so changes made in quick succession would race with it (and
        # with our own write) and crash it. Only the last value is applied, once
        # the pointer has stopped for a moment.
        self.pending[(touchpad, name)] = value
        self.settle.start()

    def flush(self):
        pending, self.pending = self.pending, {}
        for (touchpad, name), value in pending.items():
            for device in self.pointers(touchpad):
                device.setProperty(name, value)
                group = f'Libinput/{device.property("vendor")}/{device.property("product")}/{device.property("name")}'
                self.writes.append(('kcminputrc', group, self.KEYS[name], value))
        self.read()
        # Written one after another, after KWin is done with the file, and without
        # --notify: KWin has just been told directly.
        threading.Thread(target=self.save, daemon=True).start()

    def save(self):
        with self.saving:
            while self.writes:
                file, group, key, value = self.writes.pop(0)
                arguments = ['kwriteconfig6', '--file', file]
                for part in group.split('/'):
                    arguments += ['--group', part]
                run(*arguments, '--key', key, str(value).lower() if isinstance(value, bool) else str(value))

    @Slot(bool)
    def setLeftHanded(self, on):
        self.apply(False, 'leftHanded', on)

    @Slot(float)
    def setSpeed(self, speed):
        self.apply(False, 'pointerAcceleration', max(-1.0, min(1.0, speed)))

    @Slot(bool)
    def setNatural(self, on):
        self.apply(False, 'naturalScroll', on)

    @Slot(float)
    def setScroll(self, factor):
        self.apply(False, 'scrollFactor', factor)

    @Slot(bool)
    def setTap(self, on):
        self.apply(True, 'tapToClick', on)

    @Slot(bool)
    def setPadNatural(self, on):
        self.apply(True, 'naturalScroll', on)


class Keyboard(QObject):
    """Key repeat (kcminputrc) and the keyboard layouts in use (kxkbrc)."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    def read(self):
        layouts = [each for each in read_config('kxkbrc', 'Layout', 'LayoutList', '').split(',') if each]
        names = {}
        try:
            for line in Path('/usr/share/X11/xkb/rules/evdev.lst').read_text(errors='replace').split('! variant')[0].splitlines():
                parts = line.split(None, 1)
                if len(parts) == 2:
                    names[parts[0]] = parts[1].strip()
        except OSError:
            pass
        return {'delay': int(read_config('kcminputrc', 'Keyboard', 'RepeatDelay', '600') or 600),
                'rate': float(read_config('kcminputrc', 'Keyboard', 'RepeatRate', '25') or 25),
                'layouts': [names.get(each, each) for each in layouts] or ['English (US)']}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)

    def write(self, name, key, value):
        self.state = dict(self.state, **{name: value})
        self.changed.emit()
        threading.Thread(target=lambda: (write_config('kcminputrc', 'Keyboard', key, value),
                                         dbus('org.kde.KWin', '/KWin', 'org.kde.KWin.reconfigure')), daemon=True).start()

    @Slot(int)
    def setDelay(self, ms):
        self.write('delay', 'RepeatDelay', ms)

    @Slot(float)
    def setRate(self, rate):
        self.write('rate', 'RepeatRate', rate)


class TextSize(QObject):
    """Windows' "Text size": scales every font KDE uses, from the sizes they had before."""
    changed = Signal()
    FONTS = [('General', 'font'), ('General', 'menuFont'), ('General', 'toolBarFont'), ('General', 'smallestReadableFont'),
             ('General', 'fixed'), ('WM', 'activeFont')]

    def __init__(self, shared, parent=None):
        super().__init__(parent)
        self.shared = shared
        self.scale = int(shared.get('text/scale', 100))

    percent = Property(int, lambda self: self.scale, notify=changed)

    @Slot(int)
    def apply(self, percent):
        self.scale = percent
        self.changed.emit()

        def work():
            for group, key in self.FONTS:
                now = read_config('kdeglobals', group, key, '')
                parts = now.split(',')
                if len(parts) < 2:
                    continue
                base = self.shared.get(f'text/base_{key}', '')
                if not base:
                    base = parts[1]
                    self.shared.setValue(f'text/base_{key}', base)
                parts[1] = f'{float(base) * percent / 100:g}'
                write_config('kdeglobals', group, key, ','.join(parts))
            self.shared.setValue('text/scale', percent)
        threading.Thread(target=work, daemon=True).start()


def size_text(count):
    """Bytes as Windows writes them: 512 KB, 3.4 MB, 118 GB."""
    for unit in ('bytes', 'KB', 'MB', 'GB', 'TB'):
        if count < 1024 or unit == 'TB':
            if unit == 'bytes':
                return f'{int(count)} bytes'
            return f'{count:.0f} {unit}' if count >= 100 else f'{count:.1f} {unit}'.replace('.0 ', ' ')
        count /= 1024
    return ''


def folder_size(path):
    """What a folder takes on its disk, or 0. du counts what it can read and skips the rest."""
    if not os.path.isdir(path):
        return 0
    try:
        out = subprocess.run(['du', '-sb', '--one-file-system', path], capture_output=True, text=True, timeout=300).stdout
        return int(out.split()[0]) if out else 0
    except (OSError, subprocess.SubprocessError, ValueError, IndexError):
        return 0


def user_dir(name, usual):
    path = run('xdg-user-dir', name)
    home = os.path.expanduser('~')
    # xdg-user-dir answers with the home folder for a folder that isn't set.
    return path if path and os.path.normpath(path) != home else os.path.join(home, usual)


class About(QObject):
    """System > About: this computer and its system, and renaming it."""
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.facts = {'name': socket.gethostname().split('.')[0]}
        self.reader = Reader(self, self.read, self.use)
        self.reader.start()

    @staticmethod
    def release():
        values = {}
        try:
            for line in Path('/etc/os-release').read_text().splitlines():
                if '=' in line:
                    key, value = line.split('=', 1)
                    values[key] = value.strip('"')
        except OSError:
            pass
        return values

    def read(self):
        facts = {'name': socket.gethostname().split('.')[0]}
        cpu = Path('/proc/cpuinfo').read_text(errors='replace') if os.path.exists('/proc/cpuinfo') else ''
        names = [line.split(':', 1)[1].strip() for line in cpu.splitlines() if line.startswith('model name')]
        speeds = [line.split(':', 1)[1].strip() for line in cpu.splitlines() if line.startswith('cpu MHz')]
        cores = os.cpu_count() or 0
        processor = names[0] if names else run('uname', '-p')
        if speeds:
            processor += f'   {float(speeds[0]) / 1000:.2f} GHz'
        facts['processor'] = f'{processor} ({cores} cores)' if cores else processor
        try:
            kilobytes = int(next(line.split()[1] for line in Path('/proc/meminfo').read_text().splitlines() if line.startswith('MemTotal')))
            facts['memory'] = f'{kilobytes / 1024 / 1024:.1f} GB'
        except (OSError, StopIteration, ValueError):
            facts['memory'] = ''
        facts['graphics'] = ''
        for line in run('lspci').splitlines():
            if ' VGA ' in line or '3D controller' in line or 'Display controller' in line:
                facts['graphics'] = line.split(': ', 1)[-1]
                break
        try:
            facts['deviceId'] = Path('/etc/machine-id').read_text().strip()
        except OSError:
            facts['deviceId'] = ''
        machine = os.uname().machine
        bits = '64-bit' if machine in ('x86_64', 'aarch64', 'arm64', 'ppc64le', 's390x', 'riscv64') else '32-bit'
        facts['systemType'] = f'{bits} operating system, {"x64" if machine == "x86_64" else machine}-based processor'
        touch = run('libinput', 'list-devices') if shutil.which('libinput') else ''
        facts['touch'] = 'Touch support' if 'Capabilities:     touch' in touch else 'No pen or touch input is available for this display'
        facts['model'] = ''
        for name in ('product_name', 'board_name'):
            try:
                text = Path('/sys/devices/virtual/dmi/id', name).read_text().strip()
                if text and 'to be filled' not in text.lower():
                    facts['model'] = text
                    break
            except OSError:
                pass
        release = self.release()
        facts['edition'] = release.get('NAME', 'Linux')
        facts['version'] = release.get('VERSION', release.get('VERSION_ID', ''))
        facts['build'] = os.uname().release
        # When the system was put on this disk: when / was made, if the file system knows.
        born = run('stat', '-c', '%W', '/')
        facts['installed'] = ''
        if born.isdigit() and int(born) > 0:
            import time
            facts['installed'] = time.strftime('%-d/%m/%Y', time.localtime(int(born)))
        # KDE Plasma's version. Asking plasmashell itself would start a second one, so read it from its files.
        plasma = ''
        for command in (('rpm', '-q', '--qf', '%{VERSION}', 'plasma-workspace'), ('dpkg-query', '-W', '-f', '${Version}', 'plasma-workspace'),
                        ('pacman', '-Q', 'plasma-workspace')):
            if shutil.which(command[0]):
                found = re.search(r'\d+(\.\d+)+', run(*command))
                plasma = found.group(0) if found else ''
                break
        facts['plasma'] = f'KDE Plasma {plasma}' if plasma else 'KDE Plasma'
        return facts

    def use(self, facts):
        if facts:
            self.facts = facts
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.facts, notify=changed)
    name = Property(str, lambda self: self.facts.get('name', ''), notify=changed)

    @Slot()
    def refresh(self):
        self.reader.start()

    @Slot(str, result=str)
    def check(self, name):
        """Why a name can't be used, or nothing. The same rules as Windows: letters, numbers and hyphens."""
        if not name:
            return ''
        if len(name) > 15:
            return 'Your PC name can’t be longer than 15 characters.'
        if not re.fullmatch(r'[A-Za-z0-9-]+', name):
            return 'Your PC name can only use letters, numbers and hyphens.'
        if name.isdigit():
            return 'Your PC name can’t be only numbers.'
        return ''

    @Slot(str)
    def rename(self, name):
        if self.check(name) or not name or name == self.facts.get('name'):
            return

        def work():
            # hostnamectl asks KDE for your password when it needs it.
            subprocess.run(['hostnamectl', 'set-hostname', name], capture_output=True, timeout=120)
            self.reader.start()
        threading.Thread(target=work, daemon=True).start()

    @Slot(str)
    def copy(self, text):
        from PySide6.QtGui import QGuiApplication
        QGuiApplication.clipboard().setText(text)


class Storage(QObject):
    """System > Storage: how full each disk is, and what fills the system disk."""
    changed = Signal()
    SKIP = ('tmpfs', 'devtmpfs', 'squashfs', 'overlay', 'proc', 'sysfs', 'efivarfs', 'vfat', 'fuse.portal', 'ramfs')

    def __init__(self, parent=None):
        super().__init__(parent)
        self.state = {'busy': True, 'total': 0, 'used': 0, 'parts': [], 'drives': [], 'temp': {}}
        self.reader = Reader(self, self.read, self.use)

    @staticmethod
    def drives():
        found, seen = [], set()
        try:
            lines = Path('/proc/mounts').read_text().splitlines()
        except OSError:
            lines = []
        for line in lines:
            device, place, kind = line.split()[:3]
            place = place.replace('\\040', ' ')
            if not device.startswith('/dev/') or device.startswith('/dev/loop') or kind in Storage.SKIP or device in seen:
                continue
            if place.startswith(('/boot', '/snap', '/var/lib/snapd')):
                continue
            seen.add(device)
            try:
                disk = os.statvfs(place)
            except OSError:
                continue
            total = disk.f_blocks * disk.f_frsize
            free = disk.f_bavail * disk.f_frsize
            if total <= 0:
                continue
            label = 'System' if place == '/' else os.path.basename(place) or place
            found.append({'place': place, 'name': label, 'total': total, 'used': total - free,
                          'totalText': size_text(total), 'usedText': size_text(total - free), 'freeText': size_text(free)})
        found.sort(key=lambda drive: drive['place'] != '/')
        return found

    @staticmethod
    def apps():
        """What installed packages and Flatpak apps take."""
        total = 0
        if shutil.which('rpm'):
            total = sum(int(size) for size in run('rpm', '-qa', '--qf', '%{SIZE}\n', timeout=60).split() if size.isdigit())
        elif shutil.which('dpkg-query'):
            total = 1024 * sum(int(size) for size in run('dpkg-query', '-Wf', '${Installed-Size}\n', timeout=60).split() if size.isdigit())
        elif shutil.which('pacman'):
            total = folder_size('/usr')
        total += folder_size('/var/lib/flatpak') + folder_size(os.path.join(DATA, 'flatpak'))
        return total

    @staticmethod
    def temp_parts():
        cache = os.environ.get('XDG_CACHE_HOME') or os.path.expanduser('~/.cache')
        trash = os.path.join(DATA, 'Trash')
        thumbs = os.path.join(cache, 'thumbnails')
        return {'trash': folder_size(trash), 'thumbnails': folder_size(thumbs), 'cache': folder_size(cache)}

    def read(self):
        drives = self.drives()
        system = next((drive for drive in drives if drive['place'] == '/'), None)
        home = os.path.expanduser('~')
        folders = [('documents', 'Documents', 'doc', user_dir('DOCUMENTS', 'Documents')),
                   ('pictures', 'Pictures', 'picture', user_dir('PICTURES', 'Pictures')),
                   ('music', 'Music', 'music', user_dir('MUSIC', 'Music')),
                   ('videos', 'Videos', 'video', user_dir('VIDEOS', 'Videos')),
                   ('downloads', 'Downloads', 'download', user_dir('DOWNLOAD', 'Downloads')),
                   ('desktop', 'Desktop', 'desktop', user_dir('DESKTOP', 'Desktop'))]
        parts = []
        temp = self.temp_parts()
        # Thumbnails are part of the cache, which is part of temporary files.
        parts.append({'id': 'temp', 'name': 'Temporary files', 'glyph': 'trash', 'size': temp['cache'] + temp['trash'], 'path': ''})
        apps = self.apps()
        parts.append({'id': 'apps', 'name': 'Installed apps', 'glyph': 'apps', 'size': apps, 'path': ''})
        in_folders = 0
        for key, name, glyph, path in folders:
            size = folder_size(path) if path.startswith(home) and path != home else 0
            in_folders += size
            parts.append({'id': key, 'name': name, 'glyph': glyph, 'size': size, 'path': path})
        whole_home = folder_size(home)
        user_flatpak = folder_size(os.path.join(DATA, 'flatpak'))
        other = max(0, whole_home - in_folders - temp['cache'] - temp['trash'] - user_flatpak)
        parts.append({'id': 'other', 'name': 'Other', 'glyph': 'folder-line', 'size': other, 'path': home})
        used = system['used'] if system else 0
        counted = sum(part['size'] for part in parts)
        # Fedora's btrfs compresses files, so they take less of the disk than their sizes add up to.
        # Share out what the disk really uses, so no kind of file looks bigger than the disk.
        if used and counted > used:
            for part in parts:
                part['size'] = part['size'] * used / counted
            counted = used
        # What the system itself takes: whatever is used that none of the rest counts.
        parts.append({'id': 'system', 'name': 'System & reserved', 'glyph': 'storage', 'size': max(0, used - counted), 'path': ''})
        parts.sort(key=lambda part: -part['size'])
        for part in parts:
            part['sizeText'] = size_text(part['size'])
        temp_text = {key: size_text(value) for key, value in temp.items()}
        return {'busy': False, 'total': system['total'] if system else 0, 'used': used,
                'totalText': system['totalText'] if system else '', 'usedText': system['usedText'] if system else '',
                'freeText': system['freeText'] if system else '', 'parts': parts, 'drives': drives,
                'temp': temp, 'tempText': temp_text, 'flatpak': bool(shutil.which('flatpak'))}

    def use(self, state):
        if state:
            self.state = state
            self.changed.emit()

    info = Property('QVariantMap', lambda self: self.state, notify=changed)
    partitionManager = Property(str, lambda self: next((tool for tool in ('partitionmanager', 'gnome-disks', 'filelight') if shutil.which(tool)), ''), constant=True)

    @Slot()
    def refresh(self):
        if not self.state.get('parts'):
            self.state = dict(self.state, busy=True)
            self.changed.emit()
        self.reader.start()

    @Slot(str)
    def open(self, path):
        if path and os.path.isdir(path):
            later('xdg-open', path)

    @Slot()
    def openTool(self):
        if self.partitionManager:
            later(self.partitionManager)

    @Slot(str)
    def clean(self, what):
        """Removes temporary files. Each can't be brought back, as in Windows."""
        cache = os.environ.get('XDG_CACHE_HOME') or os.path.expanduser('~/.cache')

        def empty(folder):
            if not os.path.isdir(folder):
                return
            for entry in os.scandir(folder):
                try:
                    if entry.is_dir(follow_symlinks=False):
                        shutil.rmtree(entry.path, ignore_errors=True)
                    else:
                        os.unlink(entry.path)
                except OSError:
                    pass

        def work():
            if what == 'trash':
                # gio and KDE both look after the same folder: files, why they were deleted, and its size note.
                trash = os.path.join(DATA, 'Trash')
                for part in ('files', 'info', 'expunged'):
                    empty(os.path.join(trash, part))
                try:
                    os.unlink(os.path.join(trash, 'directorysizes'))
                except OSError:
                    pass
            elif what == 'thumbnails':
                empty(os.path.join(cache, 'thumbnails'))
            elif what == 'flatpak':
                subprocess.run(['flatpak', 'uninstall', '--unused', '--noninteractive', '-y'], capture_output=True, timeout=600)
            self.reader.start()
        self.state = dict(self.state, cleaning=what)
        self.changed.emit()
        threading.Thread(target=work, daemon=True).start()
