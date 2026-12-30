#!/usr/bin/env python3
"""Draws the letters of the wallpaper's "Drawn in letters" look (letters.frag): our own shapes, so it needs no font.
Each pixel of the picture holds how far it is from the letter's edge (grey is the edge, brighter is inside), which the
shader turns into a sharp letter of any size. Usage: letters.py OUT.png; it prints how much ink each letter has."""
import math, struct, sys, zlib

W, H, REACH = 64, 112, 12        # one letter, and how far the distances go (letters.frag knows these too)

def ring(x, y, rx, ry, start=0, end=360, w=4.5):
    at = [(x + rx * math.cos(math.radians(a)), y + ry * math.sin(math.radians(a))) for a in [start + (end - start) * i / 40 for i in range(41)]]
    return [(*a, *b, w) for a, b in zip(at, at[1:])]

LETTERS = {      # strokes with round ends: from x, y to x, y, half as wide as
    " ": [],
    ".": [(32, 80, 32, 80, 7.5)],
    ":": [(32, 46, 32, 46, 7.5), (32, 76, 32, 76, 7.5)],
    "-": [(15, 60, 49, 60, 5.5)],
    "=": [(13, 49, 51, 49, 5.2), (13, 70, 51, 70, 5.2)],
    "+": [(10, 60, 54, 60, 5.5), (32, 38, 32, 82, 5.5)],
    "*": [(32 - 22 * math.sin(a), 58 - 22 * math.cos(a), 32 + 22 * math.sin(a), 58 + 22 * math.cos(a), 5.5) for a in (0, math.pi / 3, -math.pi / 3)],
    "#": [(25, 32, 20, 86, 4.8), (44, 32, 39, 86, 4.8), (9, 49, 56, 49, 4.8), (8, 69, 55, 69, 4.8)],
    "%": [*ring(18, 43, 9.5, 11.5, w=4.8), *ring(46, 75, 9.5, 11.5, w=4.8), (49, 31, 15, 87, 4.8)],
    "@": [*ring(31.5, 59, 22.5, 30, 60, 360, 4.8), *ring(33, 60, 9.5, 12, w=4.8), (54, 59, 54, 66, 4.8), *ring(48, 66, 6, 8, 0, 180, 4.8), (42, 48, 42, 66, 4.8)],
}

def inside(x, y, strokes):
    best = -REACH
    for x0, y0, x1, y1, w in strokes:
        dx, dy = x1 - x0, y1 - y0
        t = max(0, min(1, ((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy or 1)))
        best = max(best, w - math.hypot(x - x0 - t * dx, y - y0 - t * dy))
    return min(best, REACH)

def chunk(name, data): return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))

field = [[inside(x + 0.5, y + 0.5, s) for s in LETTERS.values() for x in range(W)] for y in range(H)]
for i, c in enumerate(LETTERS): print(repr(c), "%.1f%%" % (100 * sum(min(1, max(0, d + 0.5)) for row in field for d in row[i * W:(i + 1) * W]) / W / H))
rows = b"".join(b"\0" + bytes(round(127.5 + 127.5 * d / REACH) for d in row) for row in field)
with open(sys.argv[1], "wb") as f:
    f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W * len(LETTERS), H, 8, 0, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))
