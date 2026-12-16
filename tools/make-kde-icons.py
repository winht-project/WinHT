#!/usr/bin/env python3
"""
Draws WinHT's icons for folders, the sidebar's places, drives and the system
tray's network and sound, into kde/icons/. They follow the colours and shapes of Windows 11's File Explorer but
are drawn from scratch. Every other icon comes from KDE's Breeze.
tools/make-kde-theme.py runs this.
"""
from pathlib import Path


def gradient(name, top, bottom, diagonal=False):
    return (f'<linearGradient id="{name}" x1="0" y1="0" x2="{1 if diagonal else 0}" y2="1">'
            f'<stop stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>')


def rect(x, y, w, h, r, fill):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"/>'


def path(d, fill):
    return f'<path fill="{fill}" d="{d}"/>'


def line(d, colour, width=1, cap='round'):
    return (f'<path fill="none" stroke="{colour}" stroke-width="{width}" stroke-linecap="{cap}" '
            f'stroke-linejoin="round" d="{d}"/>')


# Each is drawn on a 16 by 16 grid, with edges on whole numbers so that they are
# sharp in the sidebar: (gradients, shapes).
# The Recycle Bin's parts, back to front, so paper shows through the front.
BIN_SIZE = '<g transform="matrix(1.1 0 0 1.1 -.8 -.85)">'  # as tall as the folders' box
BIN_DEFS = gradient('a', '#eef6fd', '#c3d9ec') + gradient('b', '#7f9fbc', '#a9c3da')
BIN_BACK = (path('M2.4 4.2h11.2l-1.1 9.9c-.1.6-.6.9-1.2.9H4.7c-.6 0-1.1-.3-1.2-.9z', 'url(#b)')
            + '<ellipse cx="8" cy="4.2" rx="5.6" ry="1.3" fill="#6d8ca8"/>')
BIN_PAPER = (path('M4.3 4.9 3.6 2.6l2.6-1.4 1.6.9L7.4 4.6z', 'url(#p)')
             + path('M6.6 4.7 7.5 1.4l2.7-.6 1.3 1.9-.8 2.2z', 'url(#p)')
             + path('M9.6 4.9l.4-2 2.4.2.9 2.1z', 'url(#p)')
             + line('M3.9 2.7l2.2.2M7.8 1.9l1.8 1.1M10.2 3.6l1.6-.2', '#aab6c2', .35))
BIN_FRONT = ('<g opacity=".82">'
             + path('M2.4 4.2c.4 .8 2.9 1.3 5.6 1.3s5.2-.5 5.6-1.3l-1.1 9.9c-.1.6-.6.9-1.2.9H4.7c-.6 0-1.1-.3-1.2-.9z', 'url(#a)')
             + '</g>'
             + line('M5.4 6.6l.5 6.6M8 6.9v6.6M10.6 6.6l-.5 6.6', '#ffffff', .5)
             + line('M2.4 4.2c.4 .8 2.9 1.3 5.6 1.3s5.2-.5 5.6-1.3l-1.1 9.9c-.1.6-.6.9-1.2.9H4.7c-.6 0-1.1-.3-1.2-.9z', '#7c9bb7', .4)
             + '<ellipse cx="8" cy="4.2" rx="5.6" ry="1.3" fill="none" stroke="#e8f2fb" stroke-width=".5"/>')
FOLDER_BACK = path('M1 3.6C1 2.7 1.7 2 2.6 2h3.2c.4 0 .8.2 1.1 .5L8 3.7h5.4c.9 0 1.6 .7 1.6 1.6V8H1z', '#e8a317')
ICONS = {
    'folder': (gradient('a', '#ffe08a', '#ffc83d'),
               FOLDER_BACK + rect(1, 4.7, 14, 9.3, 1.4, 'url(#a)')),
    'folder-open': (gradient('a', '#ffe9a8', '#ffcf4f'),
                    FOLDER_BACK + rect(1, 4.5, 13, 9.5, 1.4, '#f3b52c')
                    + path('M3.8 6.5h10.6c.8 0 1.3 .7 1.1 1.4l-1.5 5c-.2.7-.8 1.1-1.5 1.1H2.3c-.8 0-1.3-.7-1.1-1.4l1.4-5c.2-.6.7-1.1 1.2-1.1z', 'url(#a)')),
    'user-home': (gradient('a', '#dfe2e6', '#a3a9b1') + gradient('b', '#f58a3c', '#d9541e'),
                  path('M3 7.5 8 3l5 4.5V13c0 .6-.4 1-1 1H9.8v-3.6c0-.5-.3-.8-.8-.8H7c-.5 0-.8.3-.8.8V14H4c-.6 0-1-.4-1-1z', 'url(#a)')
                  + line('M1.6 8.2 8 2.3l6.4 5.9', 'url(#b)', 1.8)),
    'user-desktop': (gradient('a', '#31d6e4', '#0b63c0', True),
                     rect(0, 2, 16, 12, .9, 'url(#a)') + path('M.9 2h14.2c.5 0 .9 .4 .9 .9V3H0v-.1C0 2.4 .4 2 .9 2z', '#8fe3ef')
                     + path('M0 13h16v.1c0 .5-.4 .9-.9 .9H.9C.4 14 0 13.6 0 13.1z', '#0a3f77')
                     + rect(2, 4, 2, 2, 0, '#fff') + rect(2, 7, 2, 2, 0, '#fff')
                     + rect(11, 13, 1, 1, 0, '#b9d3ea') + rect(13, 13, 1, 1, 0, '#b9d3ea')),
    'folder-download': (gradient('a', '#34c97f', '#0f9aa8', True),
                        path('M7 0h2v9.6l2.8-2.8L13.2 8.2 8 13.2 2.8 8.2 4.2 6.8 7 9.6z', 'url(#a)') + rect(2, 14, 12, 2, 0, 'url(#a)')),
    'folder-documents': (gradient('a', '#b4c6d8', '#64819f', True),
                         rect(2, 0, 12, 16, .9, 'url(#a)') + path('M2.9 0h10.2c.5 0 .9 .4 .9 .9V1H2V.9C2 .4 2.4 0 2.9 0z', '#d3dde7')
                         + ''.join(rect(x, y, w, h, 0, '#fff') for x, y, w, h in
                                   ((4, 4, 4, 1), (4, 6, 4, 1), (9, 4, 3, 3), (4, 8, 8, 1), (4, 10, 8, 1)))),
    'folder-pictures': (gradient('a', '#1f9fe8', '#0a5cba', True),
                        rect(1, 1, 14, 14, .9, 'url(#a)') + path('M1.9 1h12.2c.5 0 .9 .4 .9 .9V2H1v-.1C1 1.4 1.4 1 1.9 1z', '#6fc1f1')
                        + path('M2 14 7.2 8.8c.5-.5 1.1-.5 1.6 0L14 14z', '#eef6fd') + '<circle cx="11.5" cy="4.5" r="1.5" fill="#fff"/>'),
    'folder-music': (gradient('a', '#f58a4e', '#a94fa6', True),
                     '<circle cx="8" cy="8" r="8" fill="url(#a)"/><ellipse cx="7" cy="11" rx="2" ry="1.7" fill="#fff"/>'
                     + path('M8 3.4c0-.3 .3-.5 .6-.4L11 4v2.6L9 5.8V11H8z', '#fff')),
    'folder-videos': (gradient('a', '#b274fa', '#7a3fe0'),
                      rect(1, 1, 14, 14, .9, 'url(#a)') + path('M1.9 1h12.2c.5 0 .9 .4 .9 .9V2H1v-.1C1 1.4 1.4 1 1.9 1z', '#cfa6fb')
                      + ''.join(rect(x, y, 2, 2, 0, '#3f2a73') for x in (2, 12) for y in (4, 8, 12))
                      + path('M6 5l5 3-5 3z', '#fff')),
    'computer': (gradient('a', '#36c4ee', '#1177c8', True),
                 rect(1, 2, 14, 9.5, 1.2, 'url(#a)') + rect(7, 11.5, 2, 1.8, 0, '#7d8790') + rect(4.5, 12.9, 7, 1.3, .6, '#9aa4ad')),
    'drive-harddisk': (gradient('a', '#f0f0f0', '#b5b9bd'),
                       path('M3.4 5h9.2c.4 0 .8.2 1 .6L15 8.5H1l1.4-2.9c.2-.4.6-.6 1-.6z', 'url(#a)') + rect(1, 8.3, 14, 3.7, .8, '#4a4e52')
                       + rect(2.5, 9.7, 1.2, 1, .4, '#4fe06a')),
    'network-workgroup': (gradient('a', '#36c4ee', '#1177c8', True),
                          rect(4, 4, 11, 7.5, 1, 'url(#a)') + rect(8.6, 11.5, 1.8, 1.5, 0, '#7d8790') + rect(6.5, 12.6, 6, 1.2, .6, '#9aa4ad')
                          + '<circle cx="4.2" cy="4.7" r="3.2" fill="#1c8fd6"/>'
                          + line('M1 4.7h6.4M4.2 1.5c-2 2-2 4.4 0 6.4 2-2 2-4.4 0-6.4z', '#d8f1fc', .6)),
    'text-x-generic': ('', path('M3 2c0-.6.4-1 1-1h6l3 3v10c0 .6-.4 1-1 1H4c-.6 0-1-.4-1-1z', '#8c9299')
                       + path('M3.7 2.2c0-.3.2-.5.5-.5h5.5v2.6h2.6v9.5c0 .3-.2.5-.5.5H4.2c-.3 0-.5-.2-.5-.5z', '#fff')
                       + line('M5 6h6M5 8h6M5 10h6M5 12h6', '#8c9299', .7, 'butt')),
    # The Recycle Bin: a clear, faintly blue bin like Windows 11's, empty and
    # with paper in it. KDE picks user-trash-full when the trash has something.
    'user-trash': (BIN_DEFS, BIN_SIZE + BIN_BACK + BIN_FRONT + '</g>'),
    'user-trash-full': (BIN_DEFS + gradient('p', '#ffffff', '#dfe6ee'),
                        BIN_SIZE + BIN_BACK + BIN_PAPER + BIN_FRONT + '</g>'),
}

# Other names for the same pictures.
ALIASES = {
    'folder': ('inode-directory', 'folder-yellow', 'folder-publicshare', 'folder-public', 'folder-templates'),
    'user-home': ('folder-home',),
    'user-desktop': ('folder-desktop',),
    'folder-download': ('folder-downloads',),
    'folder-documents': ('folder-document', 'folder-text'),
    'folder-pictures': ('folder-picture', 'folder-image', 'folder-images'),
    'folder-music': ('folder-sound',),
    'folder-videos': ('folder-video',),
    'computer': ('computer-laptop',),
    'drive-harddisk': ('drive-harddisk-root', 'drive-harddisk-system', 'drive-partition'),
    'network-workgroup': ('folder-network', 'folder-remote', 'network-server'),
    'text-x-generic': ('text-plain',),
}

def gear(cx, cy, teeth, outer, inner, fill):
    """A cog with square-ish teeth, the gaps between them following the inner circle."""
    import math
    step = 2 * math.pi / teeth

    def at(radius, angle):
        return f'{cx + radius * math.sin(angle):.2f} {cy - radius * math.cos(angle):.2f}'

    d = ''
    for tooth in range(teeth):
        middle = tooth * step
        d += (f'{"M" if not d else "L"}{at(inner, middle - .29 * step)}L{at(outer, middle - .17 * step)}'
              f'A{outer} {outer} 0 0 1 {at(outer, middle + .17 * step)}L{at(inner, middle + .29 * step)}'
              f'A{inner} {inner} 0 0 1 {at(inner, middle + .71 * step)}')
    return path(d + 'z', fill)


# The apps in the Start menu, in full colour on a 48 by 48 grid, in the style of
# Windows 11's own but drawn from scratch: (gradients, shapes).
FOLDER_FRONT = 'M4 17c0-1.7 1.3-3 3-3h34c1.7 0 3 1.3 3 3v22c0 1.7-1.3 3-3 3H7c-1.7 0-3-1.3-3-3z'
APPS = {
    'system-file-manager': (gradient('a', '#ffe08a', '#ffc83d') + gradient('b', '#3bb4f5', '#0f6cc9', True),
                            path('M4 10c0-1.7 1.3-3 3-3h10.2c1 0 1.9.4 2.5 1.2L22 11h19c1.7 0 3 1.3 3 3v6H4z', '#e8a317')
                            + path(FOLDER_FRONT, 'url(#a)')
                            + path('M4 32h40v7c0 1.7-1.3 3-3 3H7c-1.7 0-3-1.3-3-3z', 'url(#b)')),
    'preferences-system': (gradient('a', '#c3cad2', '#6c7784', True) + gradient('b', '#46b1f7', '#1269c9', True),
                           gear(24, 24, 8, 21, 16.5, 'url(#a)')
                           + '<circle cx="24" cy="24" r="9" fill="#26313d"/>'
                           + '<circle cx="24" cy="24" r="6.5" fill="none" stroke="url(#b)" stroke-width="2.6"/>'),
    'utilities-terminal': (gradient('a', '#3d4145', '#1c1e20'),
                           rect(3, 7, 42, 34, 4, 'url(#a)')
                           + path('M7 7h34c2.2 0 4 1.8 4 4v1H3v-1c0-2.2 1.8-4 4-4z', '#5b6066')
                           + line('M11 20l7 6-7 6', '#f2f2f2', 2.8) + line('M21 33h12', '#f2f2f2', 2.8)),
    'kwrite': (gradient('a', '#ffffff', '#dfe8f0') + gradient('b', '#4aa8f0', '#1a73d0'),
               rect(8, 7, 32, 37, 3.5, 'url(#a)')
               + path('M11.5 7h25c1.9 0 3.5 1.6 3.5 3.5V15H8v-4.5C8 8.6 9.6 7 11.5 7z', 'url(#b)')
               + ''.join(rect(x, 3.5, 2.6, 8, 1.3, '#3b4651') for x in (13.2, 19.4, 25.6, 31.8))
               + line('M14 23h20M14 29h20M14 35h13', '#8db3d6', 2.2)),
    'plasmadiscover': (gradient('a', '#3fb2f7', '#0b5fc0', True),
                       line('M17 18v-4.5a7 7 0 0 1 14 0V18', '#2b8ae6', 2.8)
                       + path('M7.6 16h32.8c.9 0 1.6 .8 1.5 1.7l-2 22.5c-.1 1.6-1.4 2.8-3 2.8H11.1c-1.6 0-2.9-1.2-3-2.8l-2-22.5c-.1-.9 .6-1.7 1.5-1.7z', 'url(#a)')
                       + line('M24 23v12M19 30.5l5 5 5-5', '#fff', 2.8)),
    'kontact': (gradient('a', '#40b4f8', '#0e64c6', True),
                rect(4, 10, 40, 28, 3.5, 'url(#a)')
                + line('M7 14l17 13.5L41 14', '#fff', 2.4)
                + line('M7.5 35l11.5-10.5M40.5 35 29 24.5', '#fff', 1.4)),
}
APP_ALIASES = {
    'system-file-manager': ('org.kde.dolphin', 'dolphin', 'winht-explorer'),
    'preferences-system': ('systemsettings', 'org.kde.systemsettings'),
    'utilities-terminal': ('org.kde.konsole', 'konsole', 'terminal'),
    'kwrite': ('org.kde.kwrite', 'accessories-text-editor'),
    'plasmadiscover': ('org.kde.discover',),
    'kontact': ('org.kde.kontact', 'kmail', 'org.kde.kmail2', 'internet-mail'),
}

# The system tray's, in one colour on a 22 by 22 grid with 3 left empty at each
# side. The lines are in the middle of pixels, so they are sharp at 100%.
SPEAKER = '<path d="M3.5 9a.5 .5 0 0 1 .5-.5h3l3.500-3v11L7 13.500H4a.5 .5 0 0 1-.5-.5z"/>'
WAVES = ('M11.700 8.600a4 4 0 0 1 0 4.800', 'M13.900 6.700a7 7 0 0 1 0 8.600', 'M15.700 4.600a9 9 0 0 1 0 12.800')
FANS = ('M8.600 14.200a3.400 3.400 0 0 1 4.800 0', 'M6.200 11.800a6.800 6.800 0 0 1 9.600 0', 'M3.800 9.300a10.200 10.200 0 0 1 14.400 0')


def levels(paths, count):
    """Those up to the level are solid, and the rest faint."""
    faint = ' opacity=".35"'
    return ''.join(f'<path d="{each}"{"" if at < count else faint}/>' for at, each in enumerate(paths))


def wireless(count):
    return levels(FANS, count) + '<circle cx="11" cy="16.800" r=".9" fill="currentColor"/>'


TRAY = {
    'audio-volume-muted': SPEAKER + '<path d="m13.500 8.500 5 5M18.500 8.500l-5 5"/>',
    'audio-volume-low': SPEAKER + levels(WAVES, 1),
    'audio-volume-medium': SPEAKER + levels(WAVES, 2),
    'audio-volume-high': SPEAKER + levels(WAVES, 3),
    'network-wired-activated': '<path stroke-linecap="butt" d="M13 3.500H4.500a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1H15M8.500 16v2M13.500 16v2M6 18.500h9'
                               'M14.500 3.500h4v6h-4zM14.500 5.500h4M16.500 10v9"/>',
    'network-offline': '<path d="M11 3.500a7.500 7.500 0 1 0 7.500 7.500M3.500 11h15M11 3.500c-4 4-4 11 0 15 4-4 4-11 0-15"/>'
                       '<path d="m14.500 3.500 4 4M18.500 3.500l-4 4"/>',
    'network-wireless-0': wireless(0),
    'network-wireless-20': wireless(1),
    'network-wireless-40': wireless(2),
    'network-wireless-80': wireless(3),
}
TRAY_ALIASES = {
    'network-offline': ('network-unavailable', 'network-wired-available', 'network-wired-disconnected', 'network-wired-unavailable',
                        'network-wireless-available', 'network-wireless-disconnected'),
    'network-wireless-40': ('network-wireless-60',),
    'network-wireless-80': ('network-wireless-100',),
}
TRAY_STYLE = '<style id="current-color-scheme" type="text/css">.ColorScheme-Text {color:#232629;}</style>'


def make(out):
    """Writes an icon theme for each mode, as Breeze has one for each too."""
    for mode, parent in (('light', 'breeze'), ('dark', 'breeze-dark')):
        theme = out / f'WinHT-{mode}'
        pictures = theme / 'scalable'
        pictures.mkdir(parents=True)
        for name, (defs, shapes) in ICONS.items():
            svg = ('<!-- Made by tools/make-kde-icons.py. Do not edit. -->\n'
                   '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">'
                   f'{f"<defs>{defs}</defs>" if defs else ""}{shapes}</svg>\n')
            for each in (name, *ALIASES.get(name, ())):
                (pictures / f'{each}.svg').write_text(svg)
        signs = theme / 'status'
        signs.mkdir()
        for name, shapes in TRAY.items():
            svg = ('<!-- Made by tools/make-kde-icons.py. Do not edit. -->\n'
                   f'<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="0 0 22 22">{TRAY_STYLE}'
                   f'<g class="ColorScheme-Text" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round">{shapes}</g></svg>\n')
            for each in (name, *TRAY_ALIASES.get(name, ())):
                (signs / f'{each}.svg').write_text(svg)
                (signs / f'{each}-symbolic.svg').write_text(svg)
        apps = theme / 'apps'
        apps.mkdir()
        for name, (defs, shapes) in APPS.items():
            svg = ('<!-- Made by tools/make-kde-icons.py. Do not edit. -->\n'
                   '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">'
                   f'<defs>{defs}</defs>{shapes}</svg>\n')
            for each in (name, *APP_ALIASES.get(name, ())):
                (apps / f'{each}.svg').write_text(svg)
        (theme / 'index.theme').write_text(
            f'[Icon Theme]\nName=WinHT {mode.title()}\nComment=Folders, places, apps and tray icons like Windows 11. The rest is Breeze.\n'
            f'Inherits={parent},hicolor\nExample=folder\nDirectories=scalable,status,apps\nFollowsColorScheme=true\n'
            'DesktopDefault=48\nToolbarDefault=22\nSmallDefault=16\nPanelDefault=48\nDialogDefault=32\n'
            '\n[scalable]\nSize=16\nMinSize=8\nMaxSize=512\nType=Scalable\nContext=Places\n'
            '\n[status]\nSize=22\nMinSize=8\nMaxSize=512\nType=Scalable\nContext=Status\n'
            '\n[apps]\nSize=48\nMinSize=8\nMaxSize=512\nType=Scalable\nContext=Applications\n')


if __name__ == '__main__':
    make(Path(__file__).resolve().parent.parent / 'kde/icons')
