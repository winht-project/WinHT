'use strict';
/*
 * Draws the pointer and resize cursors in assets/cursors at 1x, 2x and 3x.
 * The shapes are our own: white arrows with a black outline, sized to match
 * Windows 11's (measured from C:\Windows\Cursors). Windows draws each size separately
 * rather than scaling one shape, so each scale has its own proportions.
 * Needs Node and Playwright:
 *
 *   node tools/make-cursors.js
 */
const { chromium } = require('playwright');
const path = require('path');

// Each scale's design, in device pixels. Straight arrows: size, white shaft
// width, half-width and bottom of each white arrowhead. Diagonal arrows: size
// (a square), and where the top-left arrowhead's corner, slanted edge and
// shaft edges are. The outline is drawn outside the white; at 1x it is
// slightly transparent on straight arrows, as in Windows.
const DESIGNS = {
  1: {
    straight: { width: 9, height: 23, shaft: 1, head: 3.5, headBase: 5 },
    diagonal: { size: 17, corner: 1, slant: 7.5, shaft: 0.5 },
    outline: 1, outlineOpacity: 0.74,
  },
  2: {
    straight: { width: 19, height: 46, shaft: 3, head: 6.5, headBase: 9 },
    diagonal: { size: 34, corner: 1, slant: 14.5, shaft: 2.5 },
    outline: 1, outlineOpacity: 1,
  },
  3: {
    straight: { width: 33, height: 71, shaft: 5, head: 10.5, headBase: 15 },
    diagonal: { size: 51, corner: 2, slant: 20.5, shaft: 2.5 },
    outline: 2, outlineOpacity: 1,
  },
};

// Each cursor's size and hotspot in CSS pixels. Keep the hotspots in step
// with css/window.css.
const CURSORS = {
  arrow: { width: 13, height: 20, hotspot: [1, 1], shape: 'arrow' },
  'resize-ns': { width: 11, height: 25, hotspot: [5, 12], shape: 'straight', vertical: true },
  'resize-ew': { width: 25, height: 11, hotspot: [12, 5], shape: 'straight', vertical: false },
  'resize-nwse': { width: 17, height: 17, hotspot: [8, 8], shape: 'diagonal', mirror: false },
  'resize-nesw': { width: 17, height: 17, hotspot: [8, 8], shape: 'diagonal', mirror: true },
};

/** The white part of a vertical double arrow, centred on 0,0. */
function straightPath({ width, height, shaft, head, headBase }) {
  const y = height / 2;
  const tip = headBase - head;
  const s = shaft / 2;
  return `M0 ${tip - y}L${head} ${headBase - y}H${s}V${y - headBase}H${head}L0 ${y - tip}` +
    `L${-head} ${y - headBase}H${-s}V${headBase - y}H${-head}Z`;
}

/**
 * The white part of a top-left to bottom-right double arrow. Each arrowhead
 * has its square corner at `corner` from the edge, and its slanted edge on
 * x + y = slant; the shaft is the band |x - y| < shaft.
 */
function diagonalPath({ size, corner: a, slant, shaft: d }) {
  const b = size - a;
  const far = 2 * size - slant; // The far arrowhead's slanted edge: x + y = far.
  const points = [
    [a, a], [slant - a, a], [(slant + d) / 2, (slant - d) / 2], [(far + d) / 2, (far - d) / 2],
    [b, a + far - b - a], [b, b], [far - b, b], [(far - d) / 2, (far + d) / 2],
    [(slant - d) / 2, (slant + d) / 2], [a, slant - a],
  ];
  return `M${points.map(([x, y]) => `${x} ${y}`).join('L')}Z`;
}

// The pointer, in CSS pixels with the tip at 0,0: a straight left edge, a
// notch, and a tail. About 11x18, like Windows' 12x19 arrow with its outline.
const ARROW = [[0, 0], [0, 15], [3.6, 11.7], [6.1, 17.3], [8.3, 16.3], [5.9, 10.9], [10.7, 10.9]];

function arrowPath(scale) {
  return `M${ARROW.map(([x, y]) => `${x * scale} ${y * scale}`).join('L')}Z`;
}

/** Puts the arrow's centre in the hotspot pixel, with its edges on whole pixels. */
function centre(hotspot, scale, extent) {
  return Math.floor(hotspot * scale + scale / 2 - extent / 2) + extent / 2;
}

function svg(cursor, scale) {
  const design = DESIGNS[scale];
  let d;
  let place;
  if (cursor.shape === 'arrow') {
    d = arrowPath(scale);
    // The tip sits on the hotspot; the outline goes outside it.
    place = `transform="translate(${cursor.hotspot[0] * scale} ${cursor.hotspot[1] * scale})"`;
  } else if (cursor.shape === 'straight') {
    const { width, height } = design.straight;
    const [extentX, extentY] = cursor.vertical ? [width, height] : [height, width];
    const cx = centre(cursor.hotspot[0], scale, extentX);
    const cy = centre(cursor.hotspot[1], scale, extentY);
    d = straightPath(design.straight);
    place = `transform="translate(${cx} ${cy}) rotate(${cursor.vertical ? 0 : 90})"`;
  } else {
    d = diagonalPath(design.diagonal);
    place = cursor.mirror ? `transform="translate(${design.diagonal.size} 0) scale(-1 1)"` : '';
  }
  // Windows keeps the sharp corners where a straight arrowhead meets its
  // shaft, but not the narrow 45-degree points of a diagonal arrowhead.
  const opacity = cursor.shape === 'straight' ? design.outlineOpacity : 1;
  const miterLimit = cursor.shape === 'diagonal' ? 1.5 : 4;
  // A 1px diagonal shaft blurs when smoothed; Windows draws it as hard pixels.
  const edges = cursor.shape === 'diagonal' && scale === 1 ? 'shape-rendering="crispEdges"' : '';
  // The stroke is centred on the edge; the fill then covers its inner half.
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${cursor.width * scale}" height="${cursor.height * scale}" ${edges}>
    <path d="${d}" ${place} fill="none" stroke="#000" stroke-opacity="${opacity}" stroke-width="${design.outline * 2}" stroke-miterlimit="${miterLimit}"/>
    <path d="${d}" ${place} fill="#fff"/>
  </svg>`;
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const [name, cursor] of Object.entries(CURSORS)) {
    for (const scale of [1, 2, 3]) {
      await page.setContent(`<body style="margin:0">${svg(cursor, scale)}</body>`);
      const suffix = scale === 1 ? '' : `@${scale}x`;
      const file = path.join(__dirname, '..', 'assets', 'cursors', `${name}${suffix}.png`);
      await page.locator('svg').screenshot({ path: file, omitBackground: true });
    }
  }
  await browser.close();
})();
