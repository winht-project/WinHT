#!/usr/bin/env python3
"""
Makes WinHT's cursor theme for KDE in kde/cursors. The arrow and resize cursors
are the ones in assets/cursors (see tools/make-cursors.js). The rest are drawn
here to go with them: our own shapes, sized to match Windows 11's pointers.
Needs PySide6:

    python3 tools/make-kde-cursors.py

Cursors that aren't in the theme, such as the open hand, come from Breeze.
"""
import math
import os
import shutil
import struct
from pathlib import Path

os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')

from PySide6.QtCore import QByteArray, QRectF, Qt
from PySide6.QtGui import QGuiApplication, QImage, QPainter
from PySide6.QtSvg import QSvgRenderer

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'kde/cursors/WinHT'

# Display scales to draw at. Cursor themes call the size at 100% 24, although
# that is not the size of any one image.
SCALES = (1, 1.25, 1.5, 2, 3)
NOMINAL_SIZE = 24

# The outline's width in screen pixels, as in tools/make-cursors.js.
OUTLINE = {1: 1, 1.25: 1, 1.5: 1, 2: 1, 3: 2}

HAND = ('M6.5 16.5V3.5a2 2 0 0 1 4 0V8.5h1.5q1.5 0 1.5 1h1.5q1.5 0 1.5 1h1q2 0 2 2V17'
        'C19.5 22 16.5 25.5 12.5 25.5C9.5 25.5 7.3 24 5.6 21.3L3.2 17.3Q2.6 16 3.6 15.4Q4.6 14.9 5.6 15.8Z')
KNUCKLES = 'M10.5 8.5V13M13.5 9.5V13M16.5 10.5V13'
UP_ARROW = 'M4.5 .5L8.5 4.5V5.5H5.5V18.5H3.5V5.5H.5V4.5Z'
PENCIL = 'M.7 .7L7 3.6L22.3 18.9L18.8 22.4L3.5 7.1Z'
PENCIL_END = 'M18.8 15.4L15.3 18.9'
QUESTION = 'M16.5 16Q16.5 14 18.5 14T20.5 16Q20.5 17.2 19.5 17.8T18.5 19.5'


def move_arrow():
    """Four arrows from the middle, 23px across."""
    points = []
    for turn in range(4):
        for x, y in ((-1, -1), (-1, -6), (-4, -6), (-4, -7), (0, -11), (4, -7), (4, -6), (1, -6)):
            for _ in range(turn):
                x, y = -y, x
            points.append(f'{x + 11.5} {y + 11.5}')
    return f'M{"L".join(points)}Z'


def outlined(path, extra=''):
    """White, with a black outline. `extra` is only a line."""
    return (f'<path d="{path}" fill="#fff" stroke="#000" stroke-width="OUTLINE" stroke-linejoin="round"/>'
            f'<path d="{extra or "M0 0"}" fill="none" stroke="#000" stroke-width="OUTLINE"/>')


def ring(cx, cy, radius, width, turn):
    """The busy ring: blue, with a lighter part that goes round."""
    def at(angle):
        angle = math.radians(angle)
        return f'{cx + radius * math.cos(angle):.3f} {cy + radius * math.sin(angle):.3f}'
    start = 155 + turn * 360
    return (f'<circle cx="{cx}" cy="{cy}" r="{radius}" fill="#fff" stroke="#000" stroke-opacity=".08" stroke-width="{width + 1}"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{radius}" fill="#fff" stroke="#2a97f3" stroke-width="{width}"/>'
            f'<path d="M{at(start)}A{radius} {radius} 0 0 1 {at(start + 65)}" fill="none" stroke="#25ccff" stroke-width="{width}"/>')


def lines(path, width):
    """
    Black lines. Windows inverts what is behind these, which a cursor can't do
    here, so a thin white edge keeps them visible on dark colours.
    """
    return (f'<path d="{path}" fill="none" stroke="#fff" stroke-opacity=".8" stroke-width="{width + 1}" stroke-linecap="square"/>'
            f'<path d="{path}" fill="none" stroke="#000" stroke-width="{width}" stroke-linecap="butt"/>')


UNAVAILABLE = ('<circle cx="8.5" cy="8.5" r="7" fill="#fff" stroke="#e00000" stroke-width="2"/>'
               '<path d="M3.6 3.6L13.4 13.4" stroke="#e00000" stroke-width="2"/>')
BADGE = '<rect x="13.5" y="13.5" width="10" height="10" fill="#fff" stroke="#000" stroke-width="OUTLINE"/>'
FRAMES = 18

# Name: size, hotspot, drawing (one, or a list to animate), and where WinHT's
# arrow goes on top, if anywhere. All in pixels at 100%.
DRAWN = {
    'pointer': ((24, 28), (8, 2), outlined(HAND, KNUCKLES), None),
    'text': ((11, 19), (5, 9), lines('M2 1.5H4.5M6.5 1.5H9M5.5 2V17M2 17.5H4.5M6.5 17.5H9', 1), None),
    'crosshair': ((27, 27), (13, 13), lines('M13 1V25M1 13H25', 2), None),
    'help': ((25, 27), (1, 1),
             f'<g fill="none" stroke-linecap="round"><path d="{QUESTION}" stroke="#000" stroke-width="4"/>'
             '<circle cx="18.5" cy="23" r="2" fill="#000"/>'
             f'<path d="{QUESTION}" stroke="#fff" stroke-width="1.8"/><circle cx="18.5" cy="23" r="1" fill="#fff"/></g>',
             (0, 0)),
    'wait': ((23, 23), (11, 11), [ring(11.5, 11.5, 8.2, 4.2, i / FRAMES) for i in range(FRAMES)], None),
    'progress': ((24, 29), (1, 9), [ring(15.5, 8, 5.8, 3.6, i / FRAMES) for i in range(FRAMES)], (0, 8)),
    'not-allowed': ((17, 17), (8, 8), UNAVAILABLE, None),
    'fleur': ((23, 23), (11, 11), outlined(move_arrow()), None),
    'up-arrow': ((9, 19), (4, 0), outlined(UP_ARROW), None),
    'pencil': ((24, 24), (0, 0), outlined(PENCIL, PENCIL_END), None),
    'copy': ((24, 24), (1, 1), BADGE + '<path d="M18.5 15.5V21.5M15.5 18.5H21.5" stroke="#000"/>', (0, 0)),
    'alias': ((24, 24), (1, 1), BADGE + '<path d="M16 21.5Q16 17.5 20.5 17.5M18 15L20.7 17.5L18 20" fill="none" stroke="#000"/>', (0, 0)),
}

# WinHT's own cursors, with their hotspots from tools/make-cursors.js.
WINHT = {
    'default': ('arrow', (1, 1)),
    'size_ver': ('resize-ns', (5, 12)),
    'size_hor': ('resize-ew', (12, 5)),
    'size_fdiag': ('resize-nwse', (8, 8)),
    'size_bdiag': ('resize-nesw', (8, 8)),
}

# Other names that apps use for the same cursors. "grabbing" (also "closedhand")
# is what KWin shows while a window is moved. Windows keeps the arrow. Apps use
# the same name for dragging things inside a window, so they get the arrow too.
ALIASES = {
    'default': 'grabbing closedhand arrow left_ptr top_left_arrow context-menu dnd-move move dnd-none size-bdiag size-fdiag size-hor size-ver '
               '4498f0e0c1937ffe01fd06f973665830 9081237383d90e509aa00f00170e968f fcf21c00b30f7e3f83fe0dfd12e71cff',
    'pointer': 'hand1 hand2 pointing_hand 9d800788f1b08800ae810202380a0822 e29285e634086352946a0e7090d73106',
    'text': 'ibeam xterm',
    'crosshair': 'cross tcross cell plus',
    'help': 'left_ptr_help question_arrow whats_this 5c6cd98b3f3ebcb1f9c7f1c204630408 d9ce0ab605698f320427677b458ad60b',
    'wait': 'watch',
    'progress': 'half-busy left_ptr_watch 00000000000000020006000e7e9ffc3f 08e8e1c95fe2fc01f976f1e063a24ccd '
                '3ecb610c1bf2410f44200f48c40d3599',
    'not-allowed': 'circle crossed_circle forbidden no-drop dnd-no-drop 03b6e0fcb3499374a867c041f52298f0',
    'fleur': 'size_all all-scroll',
    'up-arrow': 'center_ptr',
    'pencil': 'draft',
    'copy': 'dnd-copy 1081e37283d90000800003c07f3ef6bf 6407b0e94181790501fd1e167b474872 b66166c04f8c3109214a4fbd64a50fc8',
    'alias': 'link 3085a0e285430894940527032f8b26df 640fb0e74195791501fd1ed57b41487f a2a266d0498c3104214a47bd64ab0fc8',
    'size_ver': 'n-resize s-resize ns-resize row-resize split_v sb_v_double_arrow v_double_arrow top_side bottom_side '
                '00008160000006810000408080010102',
    'size_hor': 'e-resize w-resize ew-resize col-resize split_h sb_h_double_arrow h_double_arrow left_side right_side',
    'size_fdiag': 'nw-resize se-resize nwse-resize top_left_corner bottom_right_corner',
    'size_bdiag': 'ne-resize sw-resize nesw-resize top_right_corner bottom_left_corner',
}


def winht_image(name, scale):
    """A cursor from assets. In-between scales shrink the largest one."""
    if scale in (1, 2, 3):
        image = QImage(str(ROOT / f'assets/cursors/{name}{"" if scale == 1 else f"@{scale}x"}.png'))
        image.setDevicePixelRatio(1)  # Qt reads the "@2x" in the name.
        return image
    image = winht_image(name, 3).convertToFormat(QImage.Format.Format_ARGB32_Premultiplied)
    return image.scaled(round(image.width() * scale / 3), round(image.height() * scale / 3),
                        Qt.AspectRatioMode.IgnoreAspectRatio, Qt.TransformationMode.SmoothTransformation)


def draw(size, body, arrow, scale):
    width, height = (math.ceil(side * scale) for side in size)
    image = QImage(width, height, QImage.Format.Format_ARGB32_Premultiplied)
    image.fill(Qt.GlobalColor.transparent)
    outline = OUTLINE[scale] / scale
    # Shapes are on half pixels, for a 1px outline at 100%. Keep the outline on
    # whole pixels at other scales too.
    shift = (0.5 * scale - OUTLINE[scale] / 2) % 1 / scale
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width / scale} {height / scale}">'
           f'<g transform="translate({-shift} {-shift})">{body.replace("OUTLINE", f"{outline:.4f}")}</g></svg>')
    painter = QPainter(image)
    painter.setRenderHint(QPainter.RenderHint.Antialiasing)
    QSvgRenderer(QByteArray(svg.encode())).render(painter, QRectF(0, 0, width, height))
    if arrow:
        painter.drawImage(round(arrow[0] * scale), round(arrow[1] * scale), winht_image('arrow', scale))
    painter.end()
    return image


def xcursor(images):
    """The Xcursor file format. `images` is (nominal size, hotspot, delay, image)."""
    header = struct.pack('<4sIII', b'Xcur', 16, 0x10000, len(images))
    position = len(header) + 12 * len(images)
    contents, chunks = b'', b''
    for nominal, hotspot, delay, image in images:
        image = image.convertToFormat(QImage.Format.Format_ARGB32_Premultiplied)
        contents += struct.pack('<III', 0xfffd0002, nominal, position + len(chunks))
        chunks += struct.pack('<9I', 36, 0xfffd0002, nominal, 1, image.width(), image.height(), *hotspot, delay)
        chunks += bytes(image.constBits())
    return header + contents + chunks


def main():
    QGuiApplication.instance() or QGuiApplication([])
    shutil.rmtree(OUT, ignore_errors=True)
    (OUT / 'cursors').mkdir(parents=True)
    (OUT / 'index.theme').write_text(
        '[Icon Theme]\nName=WinHT\nComment=White cursors like Windows 11, from WinHT\nInherits=Breeze_Light\n')

    for name in (*WINHT, *DRAWN):
        images = []
        for scale in SCALES:
            nominal = round(NOMINAL_SIZE * scale)
            if name in WINHT:
                asset, hotspot = WINHT[name]
                frames = [winht_image(asset, scale)]
            else:
                size, hotspot, body, arrow = DRAWN[name]
                frames = [draw(size, frame, arrow, scale) for frame in (body if isinstance(body, list) else [body])]
            # The middle of the hotspot's pixel at 100%.
            spot = [int(value * scale + (scale - 1) / 2) if value > 1 else int(value * scale) for value in hotspot]
            images += [(nominal, spot, 50 if len(frames) > 1 else 0, frame) for frame in frames]
        (OUT / 'cursors' / name).write_bytes(xcursor(images))
        for alias in ALIASES.get(name, '').split():
            (OUT / 'cursors' / alias).symlink_to(name)
    print(f'Made {len(WINHT) + len(DRAWN)} cursors in {OUT.relative_to(ROOT)}')


if __name__ == '__main__':
    main()
