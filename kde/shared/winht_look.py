"""
What WinHT's own apps draw the same way: line icons, theme icons, and the wallpaper's
colour for the title bar tint. File Explorer and Settings both use it.
"""
import os
import re
from pathlib import Path
from urllib.parse import unquote, urlparse

from PySide6.QtCore import QByteArray, QSize, Qt
from PySide6.QtGui import QColor, QIcon, QImage, QImageReader, QPainter, QPixmap
from PySide6.QtQuick import QQuickImageProvider
from PySide6.QtSvg import QSvgRenderer

# Where Plasma keeps the wallpaper.
CONFIG = os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config')
PLASMA = os.path.join(CONFIG, 'plasma-org.kde.plasma.desktop-appletsrc')

# Line icons on a 16px grid, after Windows 11's. F is the text's colour and A the accent.
GLYPHS = {
    'back': '<path stroke="F" d="M14 8H2.5M7 3.5 2.5 8 7 12.5"/>',
    'forward': '<path stroke="F" d="M2 8h11.5M9 3.5 13.5 8 9 12.5"/>',
    'up': '<path stroke="F" d="M8 14V2.5M3.5 7 8 2.5 12.5 7"/>',
    'refresh': '<path stroke="F" d="M13.5 8a5.5 5.5 0 1 1-1.8-4.1M13.5 1.5v3.3h-3.3"/>',
    'search': '<circle stroke="F" cx="6.8" cy="6.8" r="4"/><path stroke="F" d="m9.7 9.7 4 4"/>',
    'close': '<path stroke="F" stroke-width="1.25" d="m3.5 3.5 9 9M12.5 3.5l-9 9"/>',
    'add': '<path stroke="F" d="M7.5 2v11M2 7.5h11" shape-rendering="crispEdges"/>',
    'minimize': '<path stroke="F" d="M3 8.5h10" shape-rendering="crispEdges"/>',
    'maximize': '<rect stroke="F" x="3.5" y="3.5" width="9" height="9" rx="1"/>',
    'restore': '<rect stroke="F" x="3.5" y="5.5" width="7" height="7" rx="1"/><path stroke="F" d="M5.5 3.5h5a2 2 0 0 1 2 2v5"/>',
    'chevron-right': '<path stroke="F" stroke-width="1.6" d="m6 4 4 4-4 4"/>',
    'chevron-down': '<path stroke="F" stroke-width="1.5" d="m4 6 4 4 4-4"/>',
    'chevron-up': '<path stroke="F" d="m4 10 4-4 4 4"/>',
    'new': '<circle stroke="F" cx="8" cy="8" r="7"/><path stroke="A" d="M8 4.8v6.4M4.8 8h6.4"/>',
    'cut': '<path stroke="F" d="M4 1.5 10.3 11M12 1.5 5.7 11"/><circle stroke="A" cx="4" cy="12.5" r="2"/><circle stroke="A" cx="12" cy="12.5" r="2"/>',
    'copy': '<path stroke="F" d="M4.5 4.5H3a1.5 1.5 0 0 0-1.5 1.5v7A1.5 1.5 0 0 0 3 14.5h4.5A1.5 1.5 0 0 0 9 13"/><rect stroke="A" x="6.5" y="1.5" width="8" height="10" rx="1.5"/>',
    'paste': '<path stroke="F" d="M5 2.5H3A1.5 1.5 0 0 0 1.5 4v9A1.5 1.5 0 0 0 3 14.5h3M10 2.5h1A1.5 1.5 0 0 1 12.5 4"/><rect stroke="F" x="5" y="1.5" width="5" height="2.5" rx="1"/><rect stroke="A" x="7.5" y="5.5" width="7" height="9" rx="1.3"/>',
    'rename': '<path stroke="F" d="M8.5 3h-5A2 2 0 0 0 1.5 5v6a2 2 0 0 0 2 2h5M13 3.2a2 2 0 0 1 1.5 1.8v6a2 2 0 0 1-1.5 1.8"/><path stroke="A" d="M11 1.5v13M9.5 1.5h3M9.5 14.5h3M3.8 10.5 6 5.2l2.2 5.3M4.6 8.8h2.8"/>',
    'share': '<path stroke="F" d="M6.5 2.5H4A2.5 2.5 0 0 0 1.5 5v7A2.5 2.5 0 0 0 4 14.5h7a2.5 2.5 0 0 0 2.5-2.5v-1.5"/><path stroke="A" d="M10 1.5v2.8C6.5 4.6 4.8 7 4.5 10c1.5-1.8 3.2-2.5 5.5-2.5v2.8L14.7 6z"/>',
    'delete': '<path stroke="F" d="M1.5 3.5h13M5.8 3.5a2.2 2 0 0 1 4.4 0M3 3.5l1 10a1.2 1.2 0 0 0 1.2 1h5.6a1.2 1.2 0 0 0 1.2-1l1-10M6.7 6.5v5M9.3 6.5v5"/>',
    'sort': '<path stroke="F" d="M4.5 13.5v-11M1.5 5.5l3-3 3 3"/><path stroke="A" d="M11.5 2.5v11M8.5 10.5l3 3 3-3"/>',
    'filter': '<path stroke="F" d="M1.5 2.5h13L9.5 9v5l-3-1.5V9z"/>',
    'more': '<g fill="F"><circle cx="3" cy="8" r="1.1"/><circle cx="8" cy="8" r="1.1"/><circle cx="13" cy="8" r="1.1"/></g>',
    'details-pane': '<rect stroke="F" x=".5" y="2.5" width="15" height="11" rx="2"/><path stroke="A" d="M9.5 2.5h4a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2h-4zM11.5 5.5h2M11.5 8h2M11.5 10.5h2"/>',
    'view-details': '<path stroke="F" d="M1 3.5h14M1 6.5h14M1 9.5h14M1 12.5h14" shape-rendering="crispEdges"/>',
    'view-extra': '<rect stroke="F" x="1.5" y="2" width="13" height="10.5" rx="1.5"/><path stroke="F" d="M4.5 14.5h7"/>',
    'view-large': '<rect stroke="F" x="2.5" y="3" width="11" height="9" rx="1.3"/><path stroke="F" d="M5 14.5h6"/>',
    'view-medium': '<rect stroke="F" x="3.5" y="3.5" width="9" height="7.5" rx="1.3"/><path stroke="F" d="M6 13.5h4"/>',
    'home': '<path stroke="F" d="M2.5 7 8 2l5.5 5v6.5h-4V9.5h-3v4h-4z"/>',
    'computer': '<rect stroke="F" x="1.5" y="2.5" width="13" height="9" rx="1.5"/><path stroke="F" d="M8 11.5v2.5M5 14.2h6"/>',
    'folder': '<path stroke="F" d="M1.5 4A1.5 1.5 0 0 1 3 2.5h3l1.7 1.7H13A1.5 1.5 0 0 1 14.5 5.7V12a1.5 1.5 0 0 1-1.5 1.5H3A1.5 1.5 0 0 1 1.5 12z"/>',
    'clock': '<circle stroke="F" cx="8" cy="8" r="6.5"/><path stroke="F" d="M8 4.5V8h3"/>',
    'pin': '<path fill="F" d="m9.6 1.6 4.8 4.8-1.1.8-.8-.1-2.6 2.6.2 2.2-1 1-2.9-2.9L2.6 13.6l-.3-.3L5.9 9.7 3 6.8l1-1 2.2.2 2.6-2.6-.1-.8z"/>',
    'check': '<path stroke="F" d="m3 8.5 3.3 3.3L13 4.8"/>',
    'grid': '<g stroke="F"><rect x="1.5" y="1.5" width="5" height="5" rx="1.2"/><rect x="9.5" y="1.5" width="5" height="5" rx="1.2"/><rect x="1.5" y="9.5" width="5" height="5" rx="1.2"/><rect x="9.5" y="9.5" width="5" height="5" rx="1.2"/></g>',
    'undo': '<path stroke="A" d="M2.5 2v5h5M2.8 6.7 6 3.8a4.7 4.7 0 0 1 6.6 6.7L8.5 14.5"/>',
    'wrench': '<path stroke="F" d="M14.2 4.2 11.8 6.5 9.5 4.2l2.3-2.4a4 4 0 0 0-5.2 5L1.9 11.5a1.8 1.8 0 0 0 2.6 2.6l4.7-4.7a4 4 0 0 0 5-5.2z"/>',
    'terminal': '<rect fill="F" x="1" y="2.5" width="14" height="11" rx="1.5"/><path stroke="B" d="m3.5 6 2 2-2 2M8 10.5h4"/>',
    'more-options': '<path stroke="F" d="M6.5 2.5H4A2.5 2.5 0 0 0 1.5 5v7A2.5 2.5 0 0 0 4 14.5h7a2.5 2.5 0 0 0 2.5-2.5V9.5"/><path stroke="A" d="M9.5 1.5h5v5M14.5 1.5 7.5 8.5"/>',
    'open': '<rect stroke="F" x="1.5" y="2.5" width="13" height="11" rx="2"/><path stroke="A" d="M1.5 5.5h13"/>',
    'open-tab': '<path stroke="F" d="M14.5 8v3.5a2 2 0 0 1-2 2h-9a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2H8"/><path stroke="A" d="M12 1.5v5M9.5 4h5"/>',
    'open-with': '<path stroke="F" d="M8 2.5H4a2.5 2.5 0 0 0-2.5 2.5v7A2.5 2.5 0 0 0 4 14.5h7a2.5 2.5 0 0 0 2.5-2.5V8"/><path stroke="A" d="M10.5 1.5h4v4M14.5 1.5 8 8"/>',
    'path': '<path stroke="F" d="M4.5 4.5H3a1.5 1.5 0 0 0-1.5 1.5v7A1.5 1.5 0 0 0 3 14.5h7a1.5 1.5 0 0 0 1.5-1.5v-1"/><rect stroke="F" x="4.5" y="1.5" width="10" height="10" rx="1.5"/><path stroke="A" d="m8.3 9 2.5-5"/>',
    'pin-line': '<path stroke="A" d="m9.6 1.8 4.6 4.6-1 .8-1-.1-2.7 2.7.2 2.2-1 1-5.7-5.7 1-1 2.2.2 2.7-2.7-.1-1zM5.6 10.4 1.8 14.2"/>',
    'select-all': '<rect stroke="F" stroke-dasharray="1.5 1.7" x="1.5" y="1.5" width="13" height="13" rx="1"/><g fill="A"><rect x="4" y="4" width="3.4" height="3.4" rx=".7"/><rect x="8.6" y="4" width="3.4" height="3.4" rx=".7"/><rect x="4" y="8.6" width="3.4" height="3.4" rx=".7"/><rect x="8.6" y="8.6" width="3.4" height="3.4" rx=".7"/></g>',
    'invert': '<rect stroke="F" stroke-dasharray="1.5 1.7" x="1.5" y="1.5" width="13" height="13" rx="1"/><g fill="A"><rect x="8.6" y="4" width="3.4" height="3.4" rx=".7"/><rect x="4" y="8.6" width="3.4" height="3.4" rx=".7"/></g><g stroke="F"><rect x="4.5" y="4.5" width="2.4" height="2.4" rx=".5"/><rect x="9.1" y="9.1" width="2.4" height="2.4" rx=".5"/></g>',
    'gear': '<circle stroke="A" cx="8" cy="8" r="2.3"/><path stroke="F" d="M6.7 1.5h2.6l.5 1.9 1.5.9 1.9-.6 1.3 2.3-1.4 1.3v1.4l1.4 1.3-1.3 2.3-1.9-.6-1.5.9-.5 1.9H6.7l-.5-1.9-1.5-.9-1.9.6L1.5 10l1.4-1.3V7.3L1.5 6l1.3-2.3 1.9.6 1.5-.9z"/>',
    'dot': '<circle fill="F" cx="8" cy="8" r="2"/>',
}


class Glyphs(QQuickImageProvider):
    """image://glyph/<name>/<text colour>/<accent colour>, colours without the #."""
    def __init__(self):
        super().__init__(QQuickImageProvider.ImageType.Pixmap)

    def requestPixmap(self, name, size, requested):
        glyph, text, accent = name.split('/')
        side = max(requested.width(), 16)
        shapes = GLYPHS[glyph].replace('"F"', f'"#{text}"').replace('"A"', f'"#{accent}"').replace('"B"', '"#ffffff"' if int(text[:2], 16) < 128 else '"#202020"')
        svg = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><g fill="none" stroke-linecap="round" '
               f'stroke-linejoin="round">{shapes}</g></svg>')
        pixmap = QPixmap(side, side)
        pixmap.fill(Qt.GlobalColor.transparent)
        painter = QPainter(pixmap)
        QSvgRenderer(QByteArray(svg.encode())).render(painter)
        painter.end()
        return pixmap


class ThemeIcons(QQuickImageProvider):
    """image://icon/<name>: an icon from the desktop's icon theme."""
    def __init__(self):
        super().__init__(QQuickImageProvider.ImageType.Pixmap)

    def requestPixmap(self, name, size, requested):
        side = max(requested.width(), 16)
        icon = QIcon.fromTheme(name.split('?')[0], QIcon.fromTheme('text-x-generic'))
        return icon.pixmap(QSize(side, side), 1.0)


def wallpaper_colour(dark):
    """The wallpaper's average colour, or grey when it can't be told."""
    try:
        path = wallpaper_path(dark)
        reader = QImageReader(path)
        reader.setScaledSize(QSize(64, 36))
        image = reader.read().convertToFormat(QImage.Format.Format_RGB32)
        colours = [image.pixelColor(x, y) for x in range(image.width()) for y in range(image.height())]
        return '#' + ''.join(f'{round(sum(channel(each) for each in colours) / len(colours)):02x}'
                             for channel in (QColor.red, QColor.green, QColor.blue))
    except (OSError, ValueError, StopIteration, IndexError, ZeroDivisionError):
        return '#808080'


def wallpaper_path(dark):
    """The picture on the main screen's desktop. Raises when there isn't one."""
    groups, name = {}, None
    for line in Path(PLASMA).read_text(errors='replace').splitlines():
        if line.startswith('['):
            name = line
        elif '=' in line and name:
            groups.setdefault(name, {}).update([line.split('=', 1)])
    found = []
    for name, values in groups.items():
        match = re.fullmatch(r'(\[Containments\]\[\d+\])\[Wallpaper\]\[org\.kde\.image\]\[General\]', name)
        desktop = groups.get(match[1], {}) if match else {}
        if values.get('Image') and desktop.get('wallpaperplugin') == 'org.kde.image' and desktop.get('plugin') != 'org.kde.panel':
            found.append((desktop.get('lastScreen') != '0', values['Image']))
    path = min(found)[1]
    path = unquote(urlparse(path).path) if path.startswith('file:') else path
    if os.path.isdir(path):  # one of KDE's, with a picture for each screen size
        folders = [os.path.join(path, 'contents', each) for each in (['images_dark'] if dark else []) + ['images']]
        path = next(os.path.join(folder, sorted(os.listdir(folder))[0]) for folder in folders if os.path.isdir(folder))
    return path
