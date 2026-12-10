#!/usr/bin/env python3
"""Draws the Maple Shapes & Colours icon: four bold shapes on birch paper.

Writes scripts/assets/icon-source.png (1024 px) and copies it to the AppIcon and
Logo image sets. Run from the project root:  python3 scripts/assets/make_icon.py
"""
import math
import shutil
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SIZE = 1024
S = 4  # supersample for smooth edges
W = SIZE * S

PAPER = (251, 246, 236)
INK = (43, 29, 20)
RED = (229, 57, 53)
BLUE = (30, 136, 229)
YELLOW = (253, 216, 53)
GREEN = (67, 160, 71)


def star(cx, cy, r_out, r_in, points=5):
    pts = []
    for i in range(points * 2):
        r = r_out if i % 2 == 0 else r_in
        a = -math.pi / 2 + i * math.pi / points
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


img = Image.new("RGB", (W, W), PAPER)
d = ImageDraw.Draw(img)
line = 26 * S
q = W / 4  # quadrant centres at q and 3q
r = 165 * S

# Red circle (top left)
d.ellipse([q - r, q - r, q + r, q + r], fill=RED, outline=INK, width=line)
# Blue square (top right)
d.rounded_rectangle([3 * q - r, q - r, 3 * q + r, q + r], radius=28 * S, fill=BLUE, outline=INK, width=line)
# Yellow triangle (bottom left)
tri = [(q, 3 * q - r * 1.08), (q + r * 1.12, 3 * q + r * 0.9), (q - r * 1.12, 3 * q + r * 0.9)]
d.polygon(tri, fill=YELLOW)
d.line(tri + tri[:2], fill=INK, width=line, joint="curve")
# Green star (bottom right)
st = star(3 * q, 3 * q + 12 * S, r * 1.12, r * 0.5)
d.polygon(st, fill=GREEN)
d.line(st + st[:2], fill=INK, width=line, joint="curve")

out = img.resize((SIZE, SIZE), Image.LANCZOS)
src = ROOT / "scripts/assets/icon-source.png"
out.save(src)
shutil.copy(src, ROOT / "MapleShapes/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
shutil.copy(src, ROOT / "MapleShapes/Assets.xcassets/Logo.imageset/Logo.png")
print("wrote", src)
