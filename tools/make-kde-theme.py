#!/usr/bin/env python3
"""
Makes the KDE Plasma theme in kde/ from WinHT's own colours and sizes.

Every colour comes from the variables in css/desktop.css, and the title bar's
sizes from css/window.css, so run this again after changing either. Needs only
Python 3:

    python3 tools/make-kde-theme.py

For each of light and dark it writes a colour scheme, a window decoration
(tools/kde/decoration with the theme's colours and shadows), a Plasma style (the
taskbar) and a global theme that applies them all. It also writes one style for
apps' buttons, which takes its colours from the colour scheme, and the Start
button's icon. kde/install.sh installs everything.
"""
import itertools
import base64
import json
import math
import re
import runpy
import shutil
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'kde'
WEBSITE = 'https://github.com/winht-project/WinHT'

# WinHT has no colours for these yet. They are Fluent's published "critical",
# "caution" and "success" text colours; visited links are KDE Breeze's.
STATUS = {
    'light': {'Negative': '#c42b1c', 'Neutral': '#9d5d00', 'Positive': '#0f7b0f', 'Visited': '#9b59b6'},
    'dark': {'Negative': '#ff99a4', 'Neutral': '#fce100', 'Positive': '#6ccb5f', 'Visited': '#9b59b6'},
}


# --- Reading the CSS -------------------------------------------------------

def read_variables(css, selector):
    """The custom properties in the rule with exactly this selector."""
    css = re.sub(r'/\*.*?\*/', '', css, flags=re.S)
    block = re.search(r'(?:^|\})\s*' + re.escape(selector) + r'\s*\{(.*?)\}', css, re.S)
    if not block:
        raise SystemExit(f'No "{selector}" rule found')
    return {k: ' '.join(v.split()) for k, v in re.findall(r'(--[\w-]+)\s*:\s*([^;]+);', block[1])}


class Theme:
    def __init__(self, variables):
        self.variables = variables

    def px(self, name):
        return int(re.fullmatch(r'(\d+)px', self.variables[name])[1])

    def colour(self, value):
        """Parses a CSS colour, or a variable's name, to (r, g, b, alpha)."""
        value = value.strip()
        if value.startswith('--'):
            return self.colour(self.variables[value])
        if match := re.fullmatch(r'var\((--[\w-]+)\)', value):
            return self.colour(match[1])
        if value == 'transparent':
            return (0, 0, 0, 0)
        if match := re.fullmatch(r'#([0-9a-f]{3}|[0-9a-f]{6})', value, re.I):
            digits = match[1] if len(match[1]) == 6 else ''.join(d * 2 for d in match[1])
            return (*(int(digits[i:i + 2], 16) for i in (0, 2, 4)), 1)
        if match := re.fullmatch(r'rgb\((\d+) (\d+) (\d+) / ([\d.]+)%\)', value):
            return (*(int(match[i]) for i in (1, 2, 3)), float(match[4]) / 100)
        raise SystemExit(f'Cannot read the colour "{value}"')

    def over(self, value, surface='--window-background'):
        """The solid colour that a translucent one makes on a surface."""
        r, g, b, alpha = self.colour(value)
        back = self.colour(surface)
        if back[3] != 1:
            raise SystemExit(f'{surface} is not solid')
        return tuple(round(c * alpha + s * (1 - alpha)) for c, s in zip((r, g, b), back))

    def shadow(self, name):
        """Parses "0 <y>px <blur>px <colour>"."""
        match = re.fullmatch(r'0 (\d+)px (\d+)px (rgb\(.*\))', self.variables[name])
        return int(match[1]), int(match[2]), self.colour(match[3])


def load():
    desktop = (ROOT / 'css/desktop.css').read_text()
    sizes = read_variables((ROOT / 'css/window.css').read_text(), ':root')
    light = read_variables(desktop, ':root')
    dark = read_variables(desktop, ':root[data-theme="dark"]')
    return {'light': Theme({**sizes, **light}), 'dark': Theme({**sizes, **light, **dark})}


# --- Colour scheme ---------------------------------------------------------

def colour_scheme(mode, name, label, themes):
    theme = themes[mode]

    def group(background, alternate, text, inactive, t=theme, status=STATUS[mode], accent='--accent'):
        accent = t.over(accent)
        return {
            'BackgroundAlternate': alternate,
            'BackgroundNormal': background,
            'DecorationFocus': t.over('--accent'),
            'DecorationHover': t.over('--accent'),
            'ForegroundActive': accent,
            'ForegroundInactive': inactive,
            'ForegroundLink': accent,
            **{f'Foreground{k}': t.over(v) for k, v in status.items()},
            'ForegroundNormal': text,
        }

    def window(t=theme, status=STATUS[mode]):
        return group(t.over('--window-background'), t.over('--layer-fill'),
                     t.over('--text-primary'), t.over('--text-secondary'), t, status)

    titlebar = theme.over('--titlebar-background')
    title = theme.over('--titlebar-text')
    title_inactive = theme.over('--titlebar-text-inactive')
    selection = group(theme.over('--accent'), theme.over('--accent-hover-solid'),
                      theme.over('--accent-text'), theme.over('--accent-text'), accent='--accent-text')
    # Status colours are unreadable on the accent, so selected text is all one colour.
    for role in STATUS[mode]:
        selection[f'Foreground{role}'] = theme.over('--accent-text')

    groups = {
        # Disabled and inactive effects are KDE Breeze's.
        'ColorEffects:Disabled': {
            'Color': (56, 56, 56), 'ColorAmount': 0, 'ColorEffect': 0, 'ContrastAmount': 0.65,
            'ContrastEffect': 1, 'IntensityAmount': 0.1, 'IntensityEffect': 2,
        },
        'ColorEffects:Inactive': {
            'ChangeSelectionColor': 'true', 'Color': (112, 111, 110), 'ColorAmount': 0.025, 'ColorEffect': 2,
            'ContrastAmount': 0.1, 'ContrastEffect': 2, 'Enable': 'false', 'IntensityAmount': 0, 'IntensityEffect': 0,
        },
        'Colors:Button': group(theme.over('--control-fill'), theme.over('--control-fill-hover'),
                               theme.over('--text-primary'), theme.over('--text-secondary')),
        # Surfaces that stay dark in both themes.
        'Colors:Complementary': window(themes['dark'], STATUS['dark']),
        'Colors:Header': group(titlebar, titlebar, title, title_inactive),
        'Colors:Header][Inactive': group(titlebar, titlebar, title_inactive, title_inactive),
        'Colors:Selection': selection,
        'Colors:Tooltip': group(theme.over('--menu-background'), theme.over('--menu-background'),
                                theme.over('--menu-text'), theme.over('--menu-text-disabled')),
        # The same twice, as Windows doesn't stripe its lists.
        'Colors:View': group(theme.over('--card-fill'), theme.over('--card-fill'),
                             theme.over('--text-primary'), theme.over('--text-secondary')),
        'Colors:Window': window(),
        'General': {'ColorScheme': name, 'Name': label, 'shadeSortColumn': 'true'},
        'KDE': {'contrast': 4},
        'WM': {
            'activeBackground': titlebar, 'activeBlend': titlebar, 'activeForeground': title,
            'inactiveBackground': titlebar, 'inactiveBlend': titlebar, 'inactiveForeground': title_inactive,
        },
    }
    return ini(groups)


def ini(groups):
    def text(value):
        return ','.join(map(str, value)) if isinstance(value, tuple) else str(value)
    return '\n'.join(
        f'[{group}]\n' + ''.join(f'{key}={text(value)}\n' for key, value in entries.items())
        for group, entries in groups.items())


# --- Window decoration -----------------------------------------------------

# How far the shadow reaches past the window, and how far in from the window's
# edges it takes to become even. Both must hold the larger, active shadow.
PAD_LEFT, PAD_TOP, PAD_BOTTOM = 48, 36, 60
INSET = 48


def normal_cdf(x):
    return 0.5 * (1 + math.erf(x / math.sqrt(2)))


def shadow_alpha(x, y, sigma, radius):
    """A blurred shape's strength at (x, y) from its corner, whose other edges are far away."""
    across = normal_cdf(x / sigma)
    if not radius:
        return across * normal_cdf(y / sigma)
    total = across * normal_cdf((y - radius) / sigma)
    steps = radius * 4
    for i in range(steps):
        row = (i + 0.5) / steps * radius
        start = radius - math.sqrt(radius ** 2 - (radius - row) ** 2)
        weight = normal_cdf((y - i / steps * radius) / sigma) - normal_cdf((y - (i + 1) / steps * radius) / sigma)
        total += weight * normal_cdf((x - start) / sigma)
    return total


def coverage(x, y, radius, size):
    """How much of a small square pixel is inside the window, near its top-left corner."""
    samples = 4
    inside = 0
    for i in range(samples):
        for j in range(samples):
            px, py = x + (i + 0.5) / samples * size, y + (j + 0.5) / samples * size
            if px < 0 or py < 0:
                continue
            if px < radius and py < radius and math.hypot(radius - px, radius - py) > radius:
                continue
            inside += 1
    return inside / samples ** 2


def png(width, height, alpha, rgb):
    rows = b''.join(
        b'\0' + b''.join(bytes((*rgb, round(255 * alpha(x, y)))) for x in range(width))
        for y in range(height))

    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data))
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(rows, 9)) + chunk(b'IEND', b''))


def shadow_png(theme, name, scale):
    """
    The shadow around a small window, for QML to stretch from its middle.
    It is clear inside the window, as in CSS, so it doesn't darken the
    translucent border.
    """
    drop, blur, (*rgb, strength) = theme.shadow(name)
    sigma, radius, size = blur / 2, theme.px('--window-radius'), 1 / scale
    middle = 8
    window_width, window_height = INSET * 2 + middle, INSET * 2 + middle
    width, height = window_width + PAD_LEFT * 2, window_height + PAD_TOP + PAD_BOTTOM

    def alpha(px, py):
        # In window coordinates, folded onto the top-left corner.
        x, y = px * size - PAD_LEFT, py * size - PAD_TOP
        if x >= window_width / 2:
            x = window_width - x - size
        lower = y >= window_height / 2
        if lower:
            y = window_height - y - size
        # The window's bottom corners are square.
        corner = 0 if lower else radius
        inside = coverage(x, y, corner, size)
        if inside == 1:
            return 0
        depth = y + size / 2 + (drop if lower else -drop)
        return strength * shadow_alpha(x + size / 2, depth, sigma, corner) * (1 - inside)

    return png(width * scale, height * scale, alpha, rgb)


# The caption glyphs in js/window-manager.js, on the same 10x10 grid.
GLYPHS = {
    'minimize': '<path d="M0 4.5h10"/>',
    'maximize': '<rect x=".5" y=".5" width="9" height="9" rx=".35"/>',
    'restore': '<rect x=".5" y="2.5" width="7" height="7" rx=".35"/><path d="M2.5.5h6.65a.35.35 0 0 1 .35.35V7.5"/>',
    'close': '<path d="M.25.25l9.5 9.5M9.75.25l-9.5 9.5"/>',
}


# How far title bars go from grey to the wallpaper's hue. Dark is measured from
# File Explorer on Windows 11; light is an estimate.
MICA = {'light': 0.1, 'dark': 0.2}


def theme_qml(theme, mode):
    """The theme's colours and sizes, for main.qml."""
    def argb(name):
        r, g, b, alpha = theme.colour(name)
        return f'"#{round(alpha * 255):02x}{r:02x}{g:02x}{b:02x}"'

    colours = {
        'border': '--window-border-color',
        'titlebar': '--titlebar-background',
        'title': '--titlebar-text',
        'titleInactive': '--titlebar-text-inactive',
        'captionGlyph': '--caption-glyph',
        'captionHover': '--caption-hover',
        'captionPressed': '--caption-pressed',
        'closeHover': '--caption-close-hover',
        'closePressed': '--caption-close-pressed',
        'closeGlyphColor': '--caption-close-glyph',
        'disabled': '--text-disabled',
    }
    sizes = {
        'radius': theme.px('--window-radius'),
        'borderWidth': theme.px('--window-border-width'),
        'titlebarHeight': theme.px('--titlebar-height'),
        'itemTop': theme.px('--titlebar-item-top'),
        'iconLeft': theme.px('--titlebar-icon-left'),
        'iconGap': theme.px('--titlebar-icon-gap'),
        'captionButtonWidth': theme.px('--caption-button-width'),
        'resizeEdge': theme.px('--resize-edge'),
        'shadowLeft': PAD_LEFT, 'shadowTop': PAD_TOP, 'shadowBottom': PAD_BOTTOM, 'shadowInset': INSET,
    }
    lines = [f'readonly property color {k}: {argb(v)}' for k, v in colours.items()]
    lines += [f'readonly property int {k}: {v}' for k, v in sizes.items()]
    lines.append(f'readonly property real mica: {MICA[mode]}')
    lines += [f'readonly property string {k}Glyph: \'{v}\'' for k, v in GLYPHS.items()]
    body = '\n'.join('    ' + line for line in lines)
    return f'''// Made by tools/make-kde-theme.py from WinHT's CSS. Do not edit.
import QtQuick

QtObject {{
{body}

    function glyphSource(glyph, colour) {{
        const rgb = Qt.rgba(colour.r, colour.g, colour.b, 1).toString();
        return "data:image/svg+xml;utf8," + encodeURIComponent(
            '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10" viewBox="0 0 10 10" fill="none" stroke="'
            + rgb + '" stroke-opacity="' + colour.a + '">' + glyph + '</svg>');
    }}
}}
'''


def decoration_metadata(name, label, mode):
    return json.dumps({
        'KPackageStructure': 'KWin/Decoration',
        'KPlugin': {
            'Authors': [{'Name': 'winht-project'}],
            'Description': f'Windows 11 title bars from WinHT, {mode}',
            'Id': name, 'Name': label, 'Version': '0.1', 'Website': WEBSITE,
        },
    }, indent=4) + '\n'


# --- Plasma style (the taskbar) --------------------------------------------

# From css/taskbar.css. Plasma draws a button's picture over the taskbar's full
# height, so it includes the space around the 40px button: 4px above and below,
# and 2px each side to make the 4px gaps.
TASKBAR_HEIGHT = 48
# Space inside popups. tools/kde/start counts on this too, as `edge`.
POPUP_MARGIN = 8
BUTTON_TOP, BUTTON_SIDE, BUTTON_RADIUS = 4, 2, 4
# Where Plasma centres a window's icon, with a label and without. Without, the
# buttons are 44px wide, which TaskIcons.qml in tools/kde/start sees to.
ICON_CENTRE, NARROW_CENTRE = 24, 22
# Measured from Windows: the second card's edge, and the gap before it.
GROUP_EDGE, GROUP_GAP = 3, 2
# The sizes of the picture's unstretched edges. The bottom-left corner is just
# wide enough to hold the running indicator, so it stays under the icon, and the
# right edge just holds the corner (and a group's second card). A button that is
# narrower than both edges together makes Plasma draw them over each other, and
# the doubled see-through fill shows as a light line, so they are kept small.
EDGE_TOP, EDGE_BOTTOM = 8, 10
EDGE_RIGHT = BUTTON_SIDE + BUTTON_RADIUS
GROUP_EDGE_RIGHT = BUTTON_SIDE + GROUP_EDGE + GROUP_GAP + BUTTON_RADIUS
MIDDLE = 20


def svg_number(value):
    return f'{value:.3f}'.rstrip('0').rstrip('.')


def svg_paint(colour):
    r, g, b, alpha = colour
    return f'fill="#{r:02x}{g:02x}{b:02x}" fill-opacity="{svg_number(alpha)}"'


class Frame:
    """
    A picture in the nine pieces Plasma stretches to any size. Shapes are drawn
    per piece, since Qt's SVG renderer ignores clipping.
    """
    def __init__(self, prefix, left, top, right, bottom, offset):
        self.prefix, self.offset = prefix, offset
        xs = (0, left, left + MIDDLE, left + MIDDLE + right)
        ys = (0, top, top + MIDDLE, top + MIDDLE + bottom)
        self.width, self.height = xs[3], ys[3]
        names = (('topleft', 'top', 'topright'), ('left', 'center', 'right'), ('bottomleft', 'bottom', 'bottomright'))
        self.boxes = {names[j][i]: (xs[i], ys[j], xs[i + 1], ys[j + 1]) for j in range(3) for i in range(3)}
        self.shapes = {name: [] for name in self.boxes}
        self.hints = []

    def path(self, piece, colour, d):
        if colour[3]:
            self.shapes[piece].append(f'<path {svg_paint(colour)} d="{d}"/>')

    def rect(self, colour, x1, y1, x2, y2):
        """A rectangle, split between the pieces it crosses."""
        for name, (a, b, c, d) in self.boxes.items():
            left, top, right, bottom = max(a, x1), max(b, y1), min(c, x2), min(d, y2)
            if left < right and top < bottom:
                self.path(name, colour, f'M{svg_number(left)} {svg_number(top)}H{svg_number(right)}V{svg_number(bottom)}H{svg_number(left)}z')

    def margins(self, left, top, right, bottom):
        for side, size in (('left', left), ('top', top), ('right', right), ('bottom', bottom)):
            # An element can't be empty, so no margin is a very thin one.
            size = size or 0.001
            width, height = (size, 4) if side in ('left', 'right') else (4, size)
            self.hints.append(f'<rect id="{self.prefix}hint-{side}-margin" x="0" y="-10" width="{width}" height="{height}" opacity="0"/>')

    def svg(self):
        pieces = []
        for name, (x1, y1, x2, y2) in self.boxes.items():
            # The clear rectangle gives the piece its full size.
            pieces.append(f'<g id="{self.prefix}{name}"><rect x="{x1}" y="{y1}" width="{x2 - x1}" height="{y2 - y1}" fill="#000" fill-opacity="0"/>'
                          + ''.join(self.shapes[name]) + '</g>')
        hints = [f'<rect id="{self.prefix}hint-stretch-borders" x="0" y="-10" width="4" height="4" opacity="0"/>', *self.hints]
        return f'<g transform="translate(0 {self.offset})">\n' + '\n'.join(pieces + hints) + '\n</g>'


def rounded_box(frame, fill, stroke=None, top=None, bottom=None, inset=(BUTTON_SIDE, BUTTON_TOP), radius=BUTTON_RADIUS, right=None):
    """
    A rounded box with CSS's inset shadows: a 1px ring, and 1px lines along the
    top and bottom that follow the corners. `right` is the space on the right, if
    it isn't the same as on the left.
    """
    ix, iy = inset
    l, t, r, b = ix, iy, frame.width - (ix if right is None else right), frame.height - iy
    x1, y1, x2, y2 = frame.boxes['center']
    n = svg_number

    # The fill, leaving the corners to paths.
    for box in ((x1, t, x2, b), (l, y1, r, y2)):
        for piece in ('top', 'bottom', 'left', 'right', 'center'):
            if piece == 'center' and box[0] == l:
                continue
            a, c, d, e = frame.boxes[piece]
            left, top_, right, bottom_ = max(a, box[0]), max(c, box[1]), min(d, box[2]), min(e, box[3])
            vertical = piece in ('left', 'right')
            if left < right and top_ < bottom_ and vertical == (box[0] == l):
                frame.path(piece, fill, f'M{n(left)} {n(top_)}H{n(right)}V{n(bottom_)}H{n(left)}z')

    # Corners: (piece, edge x, edge y, inner x, inner y, x direction, y direction, sweep).
    for piece, ex, ey, cx, cy, dx, dy, sweep in (
            ('topleft', l, t, x1, y1, 1, 1, 1), ('topright', r, t, x2, y1, -1, 1, 0),
            ('bottomleft', l, b, x1, y2, 1, -1, 0), ('bottomright', r, b, x2, y2, -1, -1, 1)):
        outer = f'M{n(ex)} {n(cy)}V{n(ey + dy * radius)}A{radius} {radius} 0 0 {sweep} {n(ex + dx * radius)} {n(ey)}H{n(cx)}'
        frame.path(piece, fill, f'{outer}V{n(cy)}z')
        if stroke:
            inner = radius - 1
            frame.path(piece, stroke, f'{outer}V{n(ey + dy)}H{n(ex + dx * radius)}'
                       f'A{inner} {inner} 0 0 {1 - sweep} {n(ex + dx)} {n(ey + dy * radius)}V{n(cy)}z')
        line = top if dy == 1 else bottom
        if line:
            # Between the edge's curve and the same curve 1px further in.
            meet = radius - math.sqrt(radius ** 2 - 1)
            frame.path(piece, line, f'M{n(ex)} {n(ey + dy * radius)}A{radius} {radius} 0 0 {sweep} {n(ex + dx * radius)} {n(ey)}H{n(cx)}'
                       f'V{n(ey + dy)}H{n(ex + dx * radius)}A{radius} {radius} 0 0 {1 - sweep} {n(ex + dx * meet)} {n(ey + dy * radius)}z')
    if stroke:
        frame.rect(stroke, l, y1, l + 1, y2)
        frame.rect(stroke, r - 1, y1, r, y2)
        frame.rect(stroke, x1, t, x2, t + 1)
        frame.rect(stroke, x1, b - 1, x2, b)
    if top:
        frame.rect(top, x1, t, x2, t + 1)
    if bottom:
        frame.rect(bottom, x1, b - 1, x2, b)


def svg_document(frames):
    height = sum(frame.height + 20 for frame in frames)
    width = max(frame.width for frame in frames)
    return (f'<!-- Made by tools/make-kde-theme.py from WinHT\'s CSS. Do not edit. -->\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">\n'
            + '\n'.join(frame.svg() for frame in frames) + '\n</svg>\n')


class Sheet:
    """Frames stacked down one picture."""
    def __init__(self):
        self.frames, self.y = [], 20

    def add(self, prefix, *edges):
        frame = Frame(f'{prefix}-' if prefix else '', *edges, self.y)
        self.frames.append(frame)
        self.y += frame.height + 20
        return frame

    def svg(self):
        return svg_document(self.frames)


def card_behind(frame, fill, stroke=None, top=None, bottom=None):
    """The edge of a second card, showing to the right of the first."""
    radius, n = BUTTON_RADIUS, svg_number
    t, r, b = BUTTON_TOP, frame.width - BUTTON_SIDE, frame.height - BUTTON_TOP
    l = r - GROUP_EDGE
    _, y1, _, y2 = frame.boxes['right']
    across = l - (r - radius)
    outer = radius - math.sqrt(radius ** 2 - across ** 2)
    inner = radius - math.sqrt((radius - 1) ** 2 - across ** 2)
    meet = radius - math.sqrt(radius ** 2 - 1)
    frame.rect(fill, l, y1, r, y2)
    for piece, edge, d, join, line in (('topright', t, 1, y1, top), ('bottomright', b, -1, y2, bottom)):
        turn, back = (1, 0) if d == 1 else (0, 1)
        curve = f'M{n(l)} {n(edge + d * outer)}A{radius} {radius} 0 0 {turn} {n(r)} {n(edge + d * radius)}'
        frame.path(piece, fill, f'{curve}V{n(join)}H{n(l)}z')
        if stroke:
            frame.path(piece, stroke, f'{curve}H{n(r - 1)}A{radius - 1} {radius - 1} 0 0 {back} {n(l)} {n(edge + d * inner)}z')
            frame.rect(stroke, r - 1, min(edge + d * radius, join), r, max(edge + d * radius, join))
        if line:
            frame.path(piece, line, f'{curve}H{n(r - meet)}A{radius} {radius} 0 0 {back} {n(l)} {n(edge + d * (outer + 1))}z')
    if stroke:
        frame.rect(stroke, r - 1, y1, r, y2)


def tasks_svg(theme, mode, centre=ICON_CENTRE, group=False):
    """
    The taskbar's app buttons, in every state. A group is an app with several
    windows, which looks like two cards.
    """
    colour = theme.colour
    strokes = {'stroke': colour('--taskbar-item-stroke'), 'top': colour('--taskbar-item-stroke-top'),
               'bottom': colour('--taskbar-item-stroke-bottom')}
    grey, accent = colour('--taskbar-indicator'), colour('--taskbar-indicator-active')
    # WinHT has no button that wants attention, so this is Windows' amber.
    amber = colour(STATUS[mode]['Neutral'])
    states = {
        # name: (fill, indicator colour, indicator width)
        'normal': (None, grey, 6),
        'normal-hover': ('--taskbar-item-hover', grey, 6),
        'minimized': (None, grey, 6),
        'minimized-hover': ('--taskbar-item-hover', grey, 6),
        'focus': ('--taskbar-item-active', accent, 16),
        'focus-hover': ('--taskbar-item-active', accent, 16),
        'attention': ('--taskbar-item-active', amber, 16),
        'attention-hover': ('--taskbar-item-hover', amber, 16),
        'launcher-hover': ('--taskbar-item-hover', None, 0),
        # Behind an app that reports progress, such as a download.
        'progress': ((*accent[:3], 0.25), None, 0),
    }
    sheet = Sheet()
    for name, (fill, indicator, width) in states.items():
        # Just wide enough for the 16px running line and the corners.
        frame = sheet.add(name, centre + 8, EDGE_TOP, GROUP_EDGE_RIGHT if group else EDGE_RIGHT, EDGE_BOTTOM)
        if isinstance(fill, str):
            rounded_box(frame, colour(fill), **strokes, right=BUTTON_SIDE + GROUP_EDGE + GROUP_GAP if group else None)
            if group:
                card_behind(frame, colour(fill), **strokes)
        elif fill:
            rounded_box(frame, fill)
        if indicator:
            # 6px or 16px wide and 3px tall, centred under the icon and 1px
            # above the button's bottom edge.
            left, bottom = centre - width / 2, frame.height - BUTTON_TOP - 1
            frame.path('bottomleft', indicator, f'M{left + 1.5} {bottom - 3}h{width - 3}a1.5 1.5 0 0 1 0 3h-{width - 3}a1.5 1.5 0 0 1 0 -3z')
        # Leaves a 24px icon in a 48px taskbar. Plasma centres the icon in a
        # 48px square after the left margin, so the space goes on the right.
        # That also gives labels WinHT's 128px.
        frame.margins(0, 12, 20, 12)
    return sheet.svg()


def tabbar_svg(theme):
    """
    The highlight behind the Start button while its menu is open. Plasma uses
    the same picture for the current tab in its popups.
    """
    fill, stroke, top, bottom = (theme.colour(f'--taskbar-item-{name}')
                                 for name in ('active', 'stroke', 'stroke-top', 'stroke-bottom'))
    sheet = Sheet()
    for edge in ('south', 'north', 'east', 'west'):
        frame = sheet.add(f'{edge}-active-tab', 8, 8, 8, 8)
        rounded_box(frame, fill, stroke, top, bottom, inset=(0, BUTTON_TOP))
        frame.margins(4, 4, 4, 4)
    return sheet.svg()


def viewitem_svg(mode):
    """
    The highlight behind desktop icons, and behind items in Plasma's popups.

    Windows puts 14% white behind an icon on the desktop when hovered, and 27%
    when selected. White can't be seen on the light theme's popups, so there it is
    a light grey that looks the same over a dark wallpaper.
    """
    white = {'hover': (255, 255, 255, 0.137), 'selected': (255, 255, 255, 0.275)}
    grey = {'hover': (175, 175, 175, 0.2), 'selected': (175, 175, 175, 0.4)}
    fills = white if mode == 'dark' else grey
    sheet = Sheet()
    for prefix, fill in (('normal', (0, 0, 0, 0)), ('hover', fills['hover']),
                         ('selected', fills['selected']), ('selected+hover', fills['selected'])):
        frame = sheet.add(prefix, 5, 5, 5, 5)
        rounded_box(frame, fill, inset=(0, 0), radius=3)
    return sheet.svg()


# The taskbar's colour where KDE can blur what is behind it. Fitted to Windows'
# dark taskbar and KDE's over the same wallpaper (Bloom, dark), along the bar.
TASKBAR_GLASS = {'light': ((241, 241, 241), 0.8), 'dark': ((33, 33, 33), 0.75)}


def panel_svg(theme, glass=None):
    """The taskbar itself: a fill, with a border and a fainter line along the top."""
    fill, border, inner = map(theme.colour, ('--taskbar-background', '--taskbar-border', '--taskbar-border-inner'))
    if glass:
        fill = (*glass[0], glass[1])
    sheet = Sheet()
    # "thick" only sets margins: with its own 4px, Plasma starts the Start
    # button 12px from the left, as Windows does.
    for prefix, side in (('', 4), ('thick', 8)):
        frame = sheet.add(prefix, 8, 4, 8, 4)
        frame.rect(fill, 0, 0, frame.width, frame.height)
        frame.rect(border, 0, 0, frame.width, 1)
        frame.rect(inner, 0, 1, frame.width, 2)
        frame.margins(side, BUTTON_TOP, side, BUTTON_TOP)
    return sheet.svg()


# How far popups' shadows reach, and how far along the edges the corners do.
POPUP_PAD, POPUP_CORNER = 20, 28


# How solid popups are where KDE can blur what is behind them. Windows' menu over
# a blue wallpaper measures about 0.72, but Windows also evens out the brightness
# and KDE doesn't, so this is a little more, to keep text easy to read.
GLASS = {'light': 0.85, 'dark': 0.8}


def popup_svg(theme, opacity=1):
    """The background of the Start menu, calendar and other popups: a menu with a window's corners."""
    sheet = Sheet()
    radius = theme.px('--window-radius')
    box = {'inset': (0, 0), 'radius': radius}
    frame = sheet.add('', radius, radius, radius, radius)
    rounded_box(frame, (*theme.over('--menu-background'), opacity), theme.colour('--menu-border'), **box)
    frame.margins(POPUP_MARGIN, POPUP_MARGIN, POPUP_MARGIN, POPUP_MARGIN)
    rounded_box(sheet.add('mask', radius, radius, radius, radius), (0, 0, 0, 1), **box)

    # The shadow, as pictures: Qt's SVG renderer has no blur.
    drop, blur, (*rgb, strength) = theme.shadow('--menu-shadow')
    pad, corner, scale, middle = POPUP_PAD, POPUP_CORNER, 2, 8
    size = 2 * corner + middle

    def alpha(x, y):
        x, lower = (size - x if x > size / 2 else x), y > size / 2
        y = size - y if lower else y
        outside = 1 - coverage(x - 0.25, y - 0.25, radius, 0.5)
        return strength * outside * shadow_alpha(x, y + (drop if lower else -drop), blur / 2, radius)

    pieces = []
    spans = {'left': (-pad, corner), 'right': (size - corner, size + pad), 'top': (-pad, corner), 'bottom': (size - corner, size + pad)}
    edges = {'left': (-pad, 0), 'right': (size, size + pad), 'top': (-pad, 0), 'bottom': (size, size + pad)}
    along = (corner, corner + middle)
    for name, across, down in (
            ('topleft', spans['left'], spans['top']), ('top', along, edges['top']), ('topright', spans['right'], spans['top']),
            ('left', edges['left'], along), ('right', edges['right'], along),
            ('bottomleft', spans['left'], spans['bottom']), ('bottom', along, edges['bottom']), ('bottomright', spans['right'], spans['bottom'])):
        width, height = across[1] - across[0], down[1] - down[0]
        picture = png(width * scale, height * scale, lambda px, py: alpha(across[0] + (px + .5) / scale, down[0] + (py + .5) / scale), rgb)
        data = base64.b64encode(picture).decode()
        pieces.append(f'<image id="shadow-{name}" x="{across[0] + pad}" y="{down[0] + pad + sheet.y}" width="{width}" height="{height}" '
                      f'href="data:image/png;base64,{data}" xlink:href="data:image/png;base64,{data}"/>')
    for side in ('left', 'top', 'right', 'bottom'):
        pieces.append(f'<rect id="shadow-hint-{side}-margin" x="0" y="0" width="{pad}" height="{pad}" opacity="0"/>')
    document = sheet.svg().replace('<svg ', '<svg xmlns:xlink="http://www.w3.org/1999/xlink" ')
    return document.replace('</svg>', '\n'.join(pieces) + '\n</svg>')


# The Start menu's colours, and the CSS variables they come from.
START_COLOURS = {
    'text': '--text-primary', 'textSecondary': '--text-secondary', 'accent': '--accent', 'accentText': '--accent-text',
    'hover': '--control-fill', 'pressed': '--control-fill-pressed', 'focusRing': '--focus-ring', 'scroll': '--text-disabled',
    'taskbarHover': '--taskbar-item-hover', 'taskbarPressed': '--taskbar-item-pressed', 'taskbarStroke': '--taskbar-item-stroke',
    'taskbarStrokeTop': '--taskbar-item-stroke-top',
}

# WinHT has no Start menu, so these are measured from Windows 11 screenshots.
# Each is (what it is on, light, dark). They are painted as see-through black or
# white that gives the colour on the solid one below, so the glass shows.
START_MEASURED = {
    'startTint': ('--menu-background', '#e3e3e3', '#2c2c2c'), 'startBand': ('startTint', '#dadada', '#242424'),
    'startLine': ('startBand', '#cdcdcd', '#212121'), 'startField': ('startBand', '#ffffff', '#1f1f1f'),
    'startFieldStroke': ('startBand', '#cdcdcd', '#363636'), 'startHint': ('startField', '#616161', '#969696'),
    'card': ('startTint', '#eaeaea', '#333333'), 'cardStroke': ('startTint', '#d6d6d6', '#252525'),
}


def start_layer(theme, name, index):
    """The black or white, and how much of it, that turns one grey into another."""
    def grey(name):
        return int(START_MEASURED[name][index][1:3], 16) if name in START_MEASURED else round(theme.over(name)[0])
    below, wanted = grey(START_MEASURED[name][0]), grey(name)
    if wanted <= below:
        return (0, 0, 0, 1 - wanted / below)
    return (255, 255, 255, (wanted - below) / (255 - below))


def start_colours(themes):
    def qml(colour):
        r, g, b, alpha = colour
        return f'"#{round(alpha * 255):02x}{r:02x}{g:02x}{b:02x}"'
    lines = [f'    readonly property color {name}: dark ? {qml(themes["dark"].colour(source))} : {qml(themes["light"].colour(source))}'
             for name, source in START_COLOURS.items()]
    lines += [f'    readonly property color {name}: dark ? {qml(start_layer(themes["dark"], name, 2))} : {qml(start_layer(themes["light"], name, 1))}'
              for name in START_MEASURED]
    return f'''// Made by tools/make-kde-theme.py from WinHT's CSS. Do not edit.
import QtQuick
import org.kde.kirigami as Kirigami

Item {{
    // Follows the Plasma style, as the menu's background does.
    property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property int radius: {themes['light'].px('--window-radius') - 1}
''' + '\n'.join(lines) + '\n}\n'


def plasma_style_metadata(name, label, mode):
    return json.dumps({
        'KPackageStructure': 'Plasma/Theme',
        'KPlugin': {
            'Authors': [{'Name': 'winht-project'}],
            'Description': f'Windows 11 taskbar from WinHT, {mode}',
            'Id': name, 'Name': label, 'Version': '0.1', 'Website': WEBSITE,
        },
        'X-Plasma-API': '6.0',
    }, indent=4) + '\n'


def start_icon():
    """
    WinHT's Start icon, 24px in a 32px square because Plasma draws it at 32px.
    KDE swaps the class's colour for the colour scheme's accent.
    """
    path = re.search(r"start: '<svg viewBox=\"36 36 184 184\"[^>]*>(<path [^>]*/>)</svg>'", (ROOT / 'js/icons.js').read_text())
    if not path:
        raise SystemExit('No Start icon found in js/icons.js')
    scale = 24 / 184
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">
<style type="text/css" id="current-color-scheme">.ColorScheme-Highlight {{ color: #0067c0; }}</style>
<g class="ColorScheme-Highlight" fill="currentColor" transform="translate(4 4) scale({scale:.6f}) translate(-36 -36)">{path[1]}</g>
</svg>
'''


# --- App style (buttons and menus) ---------------------------------------------------

# Plasma's Union engine styles apps with CSS. It can't tell light from dark, and
# a global theme can't choose between two Union styles. So there is one style,
# and each colour is a mix of colours from the current colour scheme, with
# amounts that give WinHT's colour in both themes.
SCHEME_COLOURS = {
    # name in the CSS: (arguments to custom-color(), colour here)
    'window': (('window', 'background', 'normal'), '--window-background'),
    'text': (('window', 'foreground', 'text'), '--text-primary'),
    'fill': (('button', 'background', 'normal'), '--control-fill'),
    'fill-hover': (('button', 'background', 'alternate'), '--control-fill-hover'),
    'accent': (('selection', 'background', 'normal'), '--accent'),
    'accent-text': (('selection', 'foreground', 'text'), '--accent-text'),
    'view': (('view', 'background', 'normal'), '--card-fill'),
}


def solve(matrix, values):
    """Solves a small set of linear equations, or returns None."""
    size = len(values)
    rows = [list(row) + [value] for row, value in zip(matrix, values)]
    for i in range(size):
        pivot = max(range(i, size), key=lambda r: abs(rows[r][i]))
        if abs(rows[pivot][i]) < 1e-9:
            return None
        rows[i], rows[pivot] = rows[pivot], rows[i]
        for r in range(size):
            if r != i:
                factor = rows[r][i] / rows[i][i]
                rows[r] = [a - factor * b for a, b in zip(rows[r], rows[i])]
    return [rows[i][size] / rows[i][i] for i in range(size)]


def find_mix(target, colours):
    """
    The shares of up to four colours that come closest to the target. Each
    colour is the light theme's red, green and blue, then the dark theme's.
    """
    best = (1e9, None)
    for count in (1, 2, 3, 4):
        for names in itertools.combinations(colours, count):
            # Least squares, with shares that add up to 1.
            base, others = colours[names[0]], [colours[name] for name in names[1:]]
            steps = [[a - b for a, b in zip(other, base)] for other in others]
            goal = [a - b for a, b in zip(target, base)]
            shares = solve([[sum(a * b for a, b in zip(u, v)) for v in steps] for u in steps],
                           [sum(a * b for a, b in zip(u, goal)) for u in steps])
            if shares is None:
                continue
            shares = [1 - sum(shares), *shares]
            if min(shares) < 0:
                continue
            mixed = [sum(share * colours[name][i] for share, name in zip(shares, names)) for i in range(6)]
            error = max(abs(a - b) for a, b in zip(mixed, target))
            if error < best[0] - 0.01:
                best = (error, list(zip(names, shares)))
        if best[0] <= 0.5:
            break
    return best


def mix_css(shares):
    """Nested mix() calls for a list of (colour name, share)."""
    literal = {'black': '#000000', 'white': '#ffffff'}
    css, total = None, 0
    for name, share in shares:
        colour = literal.get(name, f'var(--winht-{name})')
        total += share
        css = colour if css is None else f'mix({css}, {colour}, {share / total:.4f})'
    return css


def app_style_colours(themes):
    """The CSS variables for button and menu colours."""
    modes = list(themes.values())

    def both(colour):
        return [channel for theme in modes for channel in colour(theme)]

    def on(*layers):
        """Paints translucent colours over each other, on the window's background."""
        def colour(theme):
            result = theme.over('--window-background')
            for layer in layers:
                r, g, b, alpha = theme.colour(layer)
                result = tuple(c * alpha + s * (1 - alpha) for c, s in zip((r, g, b), result))
            return result
        return colour

    def accent_pressed(theme):
        return mix_percentage(theme, '--accent-pressed')

    def accent_text_pressed_share(theme):
        """
        How much of the accent shows through pressed text, with the rest of the
        light theme's white text. The dark theme's black text adds nothing.
        """
        value = theme.variables['--accent-text-pressed']
        accent, text = theme.over('--accent'), theme.over('--accent-text')
        match = re.fullmatch(r'color-mix\(in srgb-linear, var\(--accent-text\) (\d+)%, var\(--accent\)\)', value)
        if match:
            share = int(match[1]) / 100

            def linear(c):
                return c / 255 / 12.92 if c / 255 <= 0.04045 else ((c / 255 + 0.055) / 1.055) ** 2.4

            def gamma(c):
                return 255 * (c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055)
            target = [gamma(share * linear(t) + (1 - share) * linear(a)) for t, a in zip(text, accent)]
        else:
            r, g, b, alpha = theme.colour(value)
            target = [c * alpha + p * (1 - alpha) for c, p in zip((r, g, b), accent_pressed(theme))]
        # Least squares over red, green and blue.
        steps = [a - t for a, t in zip(accent, text)]
        share = sum(s * (c - t) for s, c, t in zip(steps, target, text)) / sum(s * s for s in steps)
        print(f'  accent-text-pressed: within {max(abs(t + share * s - c) for t, s, c in zip(text, steps, target)):.1f}')
        return share

    pressed_shares = {id(theme): accent_text_pressed_share(theme) for theme in modes}

    wanted = {
        'stroke-top': on('--control-stroke-top'),
        'stroke': on('--control-stroke'),
        'stroke-bottom': on('--control-stroke-bottom'),
        'stroke-flat': on('--control-stroke-flat'),
        'fill-pressed': on('--control-fill-pressed'),
        'fill-disabled': on('--control-fill-disabled'),
        'text-pressed': on('--control-fill-pressed', '--text-secondary'),
        'text-disabled': on('--control-fill-disabled', '--text-disabled'),
        'focus': on('--focus-ring'),
        'accent-hover': lambda theme: mix_percentage(theme, '--accent-hover'),
        'accent-pressed': accent_pressed,
        'accent-stroke': on('--accent', '--accent-stroke'),
        # Multiplied by the accent below, which darkens it by a different amount in each theme.
        'accent-stroke-shade': lambda theme: (255 * (1 - theme.colour('--accent-stroke-bottom')[3]),) * 3,
        # Also multiplied by the accent, for the part of it in pressed text.
        'accent-text-shade': lambda theme: (255 * pressed_shares[id(theme)],) * 3,
        'accent-disabled': on('--accent-disabled'),
        'accent-text-disabled': on('--accent-text-disabled'),
        # Flat buttons, such as a toolbar's, look like WinHT's menu items.
        'flat-hover': on('--menu-hover'),
        'menu-background': on('--menu-background'),
        'menu-border': on('--menu-border'),
        'menu-text-disabled': on('--menu-text-disabled'),
        'menu-hover': on('--menu-background', '--menu-hover'),
        'menu-separator': on('--menu-separator'),
        # A text box in use, measured from File Explorer's search box. WinHT has none.
        'field-focus': lambda theme: (31,) * 3 if theme is themes['dark'] else (255,) * 3,
        'field-stroke': lambda theme: (47,) * 3 if theme is themes['dark'] else theme.over('--control-stroke-flat'),
    }
    colours = {name: both(lambda theme, v=value: theme.over(v)) for name, (_, value) in SCHEME_COLOURS.items()}
    colours |= {'black': [0] * 6, 'white': [255] * 6}

    lines = []
    for name, (arguments, _) in SCHEME_COLOURS.items():
        quoted = ', '.join(f'"{argument}"' for argument in ('kcolorscheme', 'active', *arguments))
        lines.append(f'    --winht-{name}: custom-color({quoted});')
    # Only accent colours may lean on the accent: its text turns white or black with the accent
    # chosen, which turned dark mode's text boxes white with a dark accent.
    plain = {key: value for key, value in colours.items() if not key.startswith('accent')}
    for name, colour in wanted.items():
        error, shares = find_mix(both(colour), colours if name.startswith('accent') else plain)
        if name == 'field-focus' and error > 4:
            # No mix without the accent reaches Windows' #1f1f1f and #ffffff; the view's own
            # background (#2b2b2b and nearly white) is close and always readable.
            error, shares = 0, [('view', 1)]
        if error > 4:
            raise SystemExit(f'No mix of scheme colours is close to {name} (out by {error:.1f})')
        print(f'  {name}: within {error:.1f}')
        lines.append(f'    --winht-{name}: {mix_css(shares)};')
    # Black or white. No mix reaches it, but the text colour times itself does.
    lines.append('    --winht-menu-text: modify-color(var(--winht-text) multiply var(--winht-text));')
    lines.append('    --winht-accent-stroke-bottom: modify-color(var(--winht-accent) multiply var(--winht-accent-stroke-shade));')
    # The edges fade with the fill on hover.
    lines.append(f'    --winht-accent-hover-stroke: mix(var(--winht-accent-hover), #ffffff, {modes[0].colour("--accent-stroke")[3]:.4f});')
    lines.append('    --winht-accent-hover-stroke-bottom: modify-color(var(--winht-accent-hover) multiply var(--winht-accent-stroke-shade));')
    lines.append('    --winht-accent-text-pressed: modify-color(modify-color(var(--winht-accent) multiply var(--winht-accent-text-shade)) '
                 f'add mix(var(--winht-accent-text), #000000, {pressed_shares[id(themes["light"])]:.4f}));')
    return '/* Made by tools/make-kde-theme.py from WinHT\'s CSS. Do not edit. */\n:root {\n' + '\n'.join(lines) + '\n}\n'


def mix_percentage(theme, name):
    """A colour that the CSS makes by fading the accent, on the window's background."""
    match = re.fullmatch(r'color-mix\(in srgb, var\(--accent\) (\d+)%, transparent\)', theme.variables[name])
    share = int(match[1]) / 100
    return tuple(a * share + b * (1 - share)
                 for a, b in zip(theme.over('--accent'), theme.over('--window-background')))


# --- Global theme ----------------------------------------------------------

def global_theme(name, label, mode, decoration):
    """Only what WinHT provides, so applying it leaves icons and fonts alone."""
    metadata = {
        'KPackageStructure': 'Plasma/LookAndFeel',
        'KPlugin': {
            'Authors': [{'Name': 'winht-project'}],
            'Description': f'Windows 11 look from WinHT, {mode}',
            'Id': f'winht.{mode}.desktop', 'Name': label, 'Version': '0.1', 'Website': WEBSITE,
        },
        'X-Plasma-APIVersion': '2',
    }
    defaults = ini({
        'kdeglobals][General': {'ColorScheme': name},
        'kdeglobals][KDE': {'widgetStyle': 'Union'},
        'kdeglobals][Icons': {'Theme': f'WinHT-{mode}'},
        'kcminputrc][Mouse': {'cursorTheme': 'WinHT'},
        'plasmarc][Theme': {'name': decoration},
        'kwinrc][org.kde.kdecoration2': {
            'library': 'org.kde.kwin.aurorae', 'theme': decoration,
        },
    })
    return json.dumps(metadata, indent=4) + '\n', defaults


def desktop_layout():
    """
    What System Settings loads if "Desktop and window layout" is ticked. A theme
    without a layout would get KDE's own, losing WinHT's taskbar.
    """
    return ''.join(file.read_text() for file in (
        ROOT / 'tools/kde/desktop-layout.js', OUT / 'taskbar-buttons.js', OUT / 'taskbar.js'))


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def main():
    themes = load()
    for theme in themes.values():
        # The accent's hover colour, which the CSS makes by fading the accent to 90%.
        match = re.fullmatch(r'color-mix\(in srgb, var\(--accent\) (\d+)%, transparent\)', theme.variables['--accent-hover'])
        r, g, b, _ = theme.colour('--accent')
        theme.variables['--accent-hover-solid'] = f'rgb({r} {g} {b} / {match[1]}%)'

    for folder in ('color-schemes', 'decorations', 'desktoptheme', 'icons', 'look-and-feel', 'plasmoids', 'union'):
        shutil.rmtree(OUT / folder, ignore_errors=True)
    for mode, theme in themes.items():
        name, label = f'WinHT{mode.title()}', f'WinHT {mode.title()}'
        write(OUT / 'color-schemes' / f'{name}.colors', colour_scheme(mode, name, label, themes))

        decoration = f'winht-{mode}'
        package = OUT / 'decorations' / decoration
        write(package / 'metadata.json', decoration_metadata(decoration, label, mode))
        for file in sorted((ROOT / 'tools/kde/decoration').iterdir()):
            write(package / 'contents/ui' / file.name, file.read_text())
        write(package / 'contents/ui/Theme.qml', theme_qml(theme, mode))
        for state, shadow in (('active', '--window-shadow-active'), ('inactive', '--window-shadow')):
            for scale, suffix in ((1, ''), (2, '@2x')):
                image = shadow_png(theme, shadow, scale)
                (package / f'contents/ui/shadow-{state}{suffix}.png').write_bytes(image)

        package = OUT / 'desktoptheme' / decoration
        write(package / 'metadata.json', plasma_style_metadata(decoration, label, mode))
        write(package / 'widgets/tasks.svg', tasks_svg(theme, mode))
        write(package / 'widgets/winht-narrow-tasks.svg', tasks_svg(theme, mode, NARROW_CENTRE))
        write(package / 'widgets/winht-group-tasks.svg', tasks_svg(theme, mode, group=True))
        write(package / 'widgets/winht-narrow-group-tasks.svg', tasks_svg(theme, mode, NARROW_CENTRE, group=True))
        write(package / 'widgets/tabbar.svg', tabbar_svg(theme))
        write(package / 'widgets/viewitem.svg', viewitem_svg(mode))
        # Plasma has three versions of the panel. It uses the "translucent" one, with
        # what is behind it blurred, when the panel is set to translucent and KDE can blur.
        for folder in ('', 'solid/', 'translucent/'):
            write(package / f'{folder}widgets/panel-background.svg',
                  panel_svg(theme, TASKBAR_GLASS[mode] if folder == 'translucent/' else None))
        # It uses the "translucent" one only where it can blur.
        for folder in ('', 'opaque/', 'solid/', 'translucent/'):
            write(package / f'{folder}dialogs/background.svg', popup_svg(theme, GLASS[mode] if folder == 'translucent/' else 1))

        metadata, defaults = global_theme(name, label, mode, decoration)
        package = OUT / 'look-and-feel' / f'winht.{mode}.desktop'
        write(package / 'metadata.json', metadata)
        write(package / 'contents/defaults', defaults)
        write(package / 'contents/layouts/org.kde.plasma.desktop-layout.js', desktop_layout())
        print(f'Made {label}')
    write(OUT / 'icons/winht-start.svg', start_icon())
    runpy.run_path(str(ROOT / 'tools/make-kde-icons.py'))['make'](OUT / 'icons')

    shutil.copytree(ROOT / 'tools/kde/start', OUT / 'plasmoids/winht.start')
    write(OUT / 'plasmoids/winht.start/contents/ui/Colours.qml', start_colours(themes))
    # The Start button's menu sends this to Plasma.
    write(OUT / 'plasmoids/winht.start/contents/ui/TaskButtons.js',
          "// Made by tools/make-kde-theme.py from kde/taskbar-buttons.js. Do not edit.\n.pragma library\n"
          f"const code = {json.dumps((OUT / 'taskbar-buttons.js').read_text())};\n")

    package = OUT / 'union/winht'
    write(package / 'metadata.json', json.dumps({
        'input-type': 'css', 'name': 'WinHT', 'description': 'Windows 11 buttons and menus from WinHT. Follows the colour scheme.',
        'version': '0.1', 'url': WEBSITE, 'authors': ['winht-project'],
    }, indent=4) + '\n')
    write(package / 'contents/css/style.css', (ROOT / 'tools/kde/union-style.css').read_text())
    write(package / 'contents/css/button.css', (ROOT / 'tools/kde/union-button.css').read_text())
    write(package / 'contents/css/menu.css', (ROOT / 'tools/kde/union-menu.css').read_text())
    write(package / 'contents/css/field.css', (ROOT / 'tools/kde/union-field.css').read_text())
    write(package / 'contents/css/files.css', (ROOT / 'tools/kde/union-files.css').read_text())
    write(package / 'contents/css/colours.css', app_style_colours(themes))


if __name__ == '__main__':
    main()
