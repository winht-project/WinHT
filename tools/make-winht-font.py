#!/usr/bin/env python3
"""Builds WinHT Sans, the theme's font, from Microsoft's Selawik 1.01.

Selawik has Segoe UI's widths, but no hinting, no no-break spaces and only
part of Latin Extended-A. This adds those from Selawik's own shapes, then hints
every weight with ttfautohint. Nothing comes from Segoe UI.

Selawik's licence (SIL OFL 1.1) reserves the name "Selawik", so the changed
font is called WinHT Sans.

  pip install fonttools ttfautohint-py
  python3 tools/make-winht-font.py            writes kde/fonts/
"""
import hashlib
import io
import os
import sys
import tempfile
import urllib.request
import zipfile

from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import Glyph
import ttfautohint

URL = 'https://github.com/microsoft/Selawik/releases/download/1.01/Selawik_Release.zip'
LICENSE = 'https://raw.githubusercontent.com/microsoft/Selawik/%s/LICENSE.txt' % '89362e84731d1f5777fa078fd4d5ebbd339e4378'
SHA256 = '3f62c51e05e3b5a1e6241cf92a371f0be2ea1183aa87b30718bbd40832a8d423'
FAMILY = 'WinHT Sans'
VERSION = '1.01.1'
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'kde', 'fonts')
# Selawik's file, the new file.
WEIGHTS = {
    'selawkl.ttf': 'winhtsans-light.ttf',
    'selawksl.ttf': 'winhtsans-semilight.ttf',
    'selawk.ttf': 'winhtsans-regular.ttf',
    'selawksb.ttf': 'winhtsans-semibold.ttf',
    'selawkb.ttf': 'winhtsans-bold.ttf',
}

# Lowercase letters: base glyph, then Selawik's combining mark, placed by its anchors.
LOWER = {
    0x0109: ('c', 'uni0302'), 0x0115: ('e', 'uni0306'), 0x011D: ('g', 'uni0302'),
    0x0125: ('h', 'uni0302'), 0x0129: ('dotlessi', 'tildecomb'), 0x012D: ('dotlessi', 'uni0306'),
    0x014F: ('o', 'uni0306'), 0x015D: ('s', 'uni0302'), 0x0169: ('u', 'tildecomb'),
    0x016D: ('u', 'uni0306'),
}
# Capitals: base glyph, then a capital that already has the accent, and its base.
# Selawik's capital accents are flatter than the combining marks, so they are
# taken from those letters.
CIRCUMFLEX, BREVE, TILDE = ('Ecircumflex', 'E'), ('Abreve', 'A'), ('Otilde', 'O')
UPPER = {
    0x0108: ('C', CIRCUMFLEX), 0x0114: ('E', BREVE), 0x011C: ('G', CIRCUMFLEX),
    0x0124: ('H', CIRCUMFLEX), 0x0128: ('I', TILDE), 0x012C: ('I', BREVE),
    0x0134: ('J', CIRCUMFLEX), 0x014E: ('O', BREVE), 0x015C: ('S', CIRCUMFLEX),
    0x0168: ('U', TILDE), 0x016C: ('U', BREVE),
}
# Spaces: width as a share of the em, or the width of a glyph. Times in some
# languages put a narrow no-break space (U+202F) before AM and PM.
SPACES = {
    0x00A0: 'space', 0x2002: 1 / 2, 0x2003: 1, 0x2004: 1 / 3, 0x2005: 1 / 4,
    0x2006: 1 / 6, 0x2007: 'zero', 0x2008: 'period', 0x2009: 1 / 5, 0x200A: 1 / 10,
    0x202F: 1 / 5, 0x205F: 2 / 9,
    # Invisible characters, so they don't pull in another font.
    0x200B: 0, 0x200C: 0, 0x200D: 0, 0x2060: 0, 0xFEFF: 0,
}
# Copies of a glyph: soft hyphen, hyphen, non-breaking hyphen.
COPIES = {0x00AD: 'hyphen', 0x2010: 'hyphen', 0x2011: 'hyphen'}


def download():
    data = urllib.request.urlopen(URL).read()
    if hashlib.sha256(data).hexdigest() != SHA256:
        sys.exit('The Selawik download has changed; check it before building.')
    return zipfile.ZipFile(io.BytesIO(data))


class Anchors:
    """Selawik's mark-to-base anchors, from its GPOS table."""

    def __init__(self, font):
        sub = font['GPOS'].table.LookupList.Lookup[0].SubTable[0]
        self.sub = sub
        self.bases = sub.BaseCoverage.glyphs
        self.marks = sub.MarkCoverage.glyphs

    def mark(self, name):
        record = self.sub.MarkArray.MarkRecord[self.marks.index(name)]
        return record.Class, (record.MarkAnchor.XCoordinate, record.MarkAnchor.YCoordinate)

    def base(self, name, mark_class):
        anchor = self.sub.BaseArray.BaseRecord[self.bases.index(name)].BaseAnchor[mark_class]
        return anchor.XCoordinate, anchor.YCoordinate


def contours(font, name):
    """A simple glyph's outline, split into its contours."""
    pen = RecordingPen()
    font.getGlyphSet()[name].draw(pen)
    out, current = [], []
    for op in pen.value:
        current.append(op)
        if op[0] in ('closePath', 'endPath'):
            out.append(current)
            current = []
    return out


def ymin(contour):
    return min(pt[1] for _, args in contour for pt in args)


def draw(contour, pen, dx=0, dy=0):
    pen = TransformPen(pen, (1, 0, 0, 1, dx, dy))
    for op, args in contour:
        getattr(pen, op)(*args)


def add(font, code, name, glyph, width):
    glyf = font['glyf']
    glyf[name] = glyph  # Also adds it to the glyph order.
    font.setGlyphOrder(list(glyf.glyphOrder))
    glyf.glyphOrder = font.getGlyphOrder()
    font['hmtx'][name] = (width, 0)  # Side bearings are set once all glyphs are in.
    for table in font['cmap'].tables:
        if table.isUnicode() and (code <= 0xFFFF or table.format == 12):
            table.cmap[code] = name


def extend(font):
    glyf, hmtx = font['glyf'], font['hmtx']
    anchors = Anchors(font)
    em = font['head'].unitsPerEm
    cap = font['OS/2'].sCapHeight
    xheight = font['OS/2'].sxHeight

    for code, (base, mark) in LOWER.items():
        cls, (mx, my) = anchors.mark(mark)
        bx, by = anchors.base(base, cls)
        # Selawik's anchor on h is at the x-height, so the accent would hit the stem.
        glyf[base].recalcBounds(glyf)
        if glyf[base].yMax > xheight * 1.1:
            by += glyf[base].yMax - xheight
        pen = TTGlyphPen(font.getGlyphSet())
        pen.addComponent(base, (1, 0, 0, 1, 0, 0))
        pen.addComponent(mark, (1, 0, 0, 1, bx - mx, by - my))
        add(font, code, 'uni%04X' % code, pen.glyph(), hmtx[base][0])

    for code, (base, (source, source_base)) in UPPER.items():
        # The accent is whatever sits above the capitals.
        accent = [c for c in contours(font, source) if ymin(c) > cap * 0.95]
        cls = anchors.mark('uni0302')[0]
        dx = anchors.base(base, cls)[0] - anchors.base(source_base, cls)[0]
        pen = TTGlyphPen(None)
        for contour in contours(font, base):
            draw(contour, pen)
        for contour in accent:
            draw(contour, pen, dx)
        add(font, code, 'uni%04X' % code, pen.glyph(), hmtx[base][0])

    # Minus: a bar of the equals sign, as wide as plus and on its middle.
    plus = glyf['plus']
    plus.recalcBounds(glyf)
    bar = min(contours(font, 'equal'), key=ymin)
    pts = [pt for _, args in bar for pt in args]
    bar_mid = (min(p[1] for p in pts) + max(p[1] for p in pts)) / 2
    pen = TTGlyphPen(None)
    dx = (hmtx['plus'][0] - hmtx['equal'][0]) / 2
    draw(bar, pen, round(dx), round((plus.yMin + plus.yMax) / 2 - bar_mid))
    add(font, 0x2212, 'uni2212', pen.glyph(), hmtx['plus'][0])

    for code, width in SPACES.items():
        width = hmtx[width][0] if isinstance(width, str) else round(em * width)
        add(font, code, 'uni%04X' % code, Glyph(), width)

    for code, source in COPIES.items():
        pen = TTGlyphPen(font.getGlyphSet())
        pen.addComponent(source, (1, 0, 0, 1, 0, 0))
        add(font, code, 'uni%04X' % code, pen.glyph(), hmtx[source][0])

    for name in font.getGlyphOrder():
        glyf[name].recalcBounds(glyf)
        width = hmtx[name][0]
        hmtx[name] = (width, glyf[name].xMin if glyf[name].numberOfContours else 0)


def rename(font):
    name = font['name']
    for record in name.names:
        text = record.toUnicode()
        if record.nameID in (1, 3, 4, 16):
            record.string = text.replace('Selawik', FAMILY)
        elif record.nameID == 6:
            record.string = text.replace('Selawik', FAMILY.replace(' ', ''))
        elif record.nameID == 5:
            record.string = 'Version %s' % VERSION
    # Microsoft's trademark notice and web pages are about Selawik, not this.
    name.names = [r for r in name.names if r.nameID not in (7, 11, 12)]
    for nid, text in (
        (0, name.getDebugName(0) + ' Changes © 2026 WinHT contributors.'),
        (8, 'WinHT, from Selawik by Microsoft Corporation'),
        (10, 'Selawik with hinting, no-break spaces and more Latin letters, for the WinHT theme.'),
        (11, 'https://github.com/winht-project/WinHT'),
    ):
        name.setName(text, nid, 3, 1, 0x409)
        name.setName(text, nid, 1, 0, 0)
    font['OS/2'].achVendID = 'WNHT'
    # Selawik Semilight says it is Light (300), so the two were one weight.
    if font['name'].getDebugName(17) == 'Semilight' or font['name'].getDebugName(2) == 'Semilight':
        font['OS/2'].usWeightClass = 350
    font['head'].fontRevision = float(VERSION.rsplit('.', 1)[0])
    # The signature no longer matches the changed font.
    if 'DSIG' in font:
        del font['DSIG']


def main():
    os.makedirs(OUT, exist_ok=True)
    archive = download()
    with tempfile.TemporaryDirectory() as temp:
        for source, target in WEIGHTS.items():
            member = next(n for n in archive.namelist() if n.endswith('/' + source) or n == source)
            font = TTFont(io.BytesIO(archive.read(member)))
            extend(font)
            rename(font)
            plain = os.path.join(temp, target)
            font.save(plain)
            ttfautohint.ttfautohint(
                in_file=plain, out_file=os.path.join(OUT, target),
                windows_compatibility=True, default_script='latn', fallback_script='latn',
            )
            print('wrote', target)
    # The release has no licence file, so it comes from the source repository.
    with open(os.path.join(OUT, 'OFL.txt'), 'wb') as licence:
        licence.write(urllib.request.urlopen(LICENSE).read())


if __name__ == '__main__':
    main()
