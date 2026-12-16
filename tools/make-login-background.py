#!/usr/bin/env python3
"""Draws the login screen's own picture, kde/login/winht/background.jpg:
soft ribbons of light on deep blue. Needs numpy and Pillow.
    python3 tools/make-login-background.py [out.jpg]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

W, H = 1920, 1080
# Drawn at half size: every edge is soft, so nothing is lost.
w, h = W // 2, H // 2
y, x = np.mgrid[0:h, 0:w].astype(np.float32)
u, v = x / w, y / h

# Night blue at the top left to a brighter blue at the bottom right.
top = np.array([6, 14, 38], np.float32)
bottom = np.array([18, 72, 160], np.float32)
t = np.clip(0.55 * u + 0.6 * v - 0.1, 0, 1)[..., None]
img = top * (1 - t) + bottom * t

# Ribbons: each is a wave across the screen with a glow on its edge.
ribbons = [
    # centre, amplitude, frequency, phase, thickness, colour, strength
    (0.62, 0.10, 1.6, 0.3, 0.16, (90, 170, 255), 0.55),
    (0.70, 0.12, 1.2, 2.0, 0.10, (140, 210, 255), 0.45),
    (0.55, 0.08, 2.1, 4.1, 0.06, (200, 235, 255), 0.35),
    (0.80, 0.06, 1.4, 1.1, 0.20, (40, 110, 230), 0.50),
]
for centre, amp, freq, phase, thick, colour, strength in ribbons:
    line = centre + amp * np.sin(2 * np.pi * freq * u + phase) - 0.18 * (u - 0.5)
    d = v - line
    # Filled below the line, brightest along it.
    body = np.clip(d / thick, 0, 1) * np.exp(-np.clip(d, 0, None) / (thick * 2.5))
    edge = np.exp(-(d / (thick * 0.18)) ** 2)
    a = np.clip(0.55 * body + edge, 0, 1)[..., None] * strength
    img = img * (1 - a) + np.array(colour, np.float32) * a

# A faint glow at the middle, behind the clock and the picture.
glow = np.exp(-(((u - 0.5) / 0.35) ** 2 + ((v - 0.35) / 0.3) ** 2))[..., None]
img = img + glow * np.array([20, 40, 70], np.float32) * 0.6

small = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
small = small.filter(ImageFilter.GaussianBlur(2))
big = small.resize((W, H), Image.BICUBIC)
# A little grain keeps the gradient from banding.
noise = np.random.default_rng(1).normal(0, 1.6, (H, W, 1)).astype(np.float32)
out = np.clip(np.asarray(big, np.float32) + noise, 0, 255).astype(np.uint8)
dest = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "kde/login/winht/background.jpg"
Image.fromarray(out).save(dest, quality=88)
print("Made", dest)
