#!/usr/bin/env python3
"""Draws the figures of the wallpaper's lake camp (lake.frag): the campers and the two in the canoe in each season's clothes,
the leafy tree and the animals, one pixel a dot. Black is nothing; otherwise a dot's light is (byte - 1) / 124, 0 unlit to
2 nearly white, and 255 is an eye, which blinks. That's the picture's red; its green says what the dot is made of, for those
who want its own colour (MADE in lake.frag). Usage: lake.py OUT.png [a bigger copy to look at.png]"""
import math, struct, sys, zlib
from math import cos, floor, hypot, sin, sqrt

EYE = -1
# what things are made of, in the order of MADE in lake.frag
(_, FACE, DARK, FAIR, RED, BLUE, DENIM, CREAM, WOOD, YELLOW, GREEN, ORANGE, GREY, LEAF, BARK, DEER, HORN, SNOW, TEAL, LAMP, PINK, FUR) = range(22)
class Of(float):
    """How lit, and what it's made of, which stays when it gets lighter or darker."""
    def __new__(cls, v, m): o = float.__new__(cls, v); o.m = m; return o
    def __mul__(self, k): return Of(float(self) * k, self.m)
    __rmul__ = __mul__
def of(v, m): return v if v == EYE else Of(v, getattr(v, "m", 0) or m)

class Sheet:
    def __init__(self, w, h): self.w, self.h, self.d = w, h, {}
    def dot(self, x, y, v):
        x, y = floor(x), floor(y)
        if 0 <= x < self.w and 0 <= y < self.h: self.d[x, y] = v
    def box(self, x, y, w, h, v):
        for j in range(floor(y), floor(y + h)):
            for i in range(floor(x), floor(x + w)): self.dot(i, j, v)
    def line(self, a, b, c, d, v):
        n = math.ceil(max(abs(c - a), abs(d - b))) or 1
        for i in range(n + 1): self.dot(a + (c - a) * i / n, b + (d - b) * i / n, v)
    def rows(self, x, y, rows, made):        # "made": of what, and what a digit means instead
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                if c != ".": self.dot(x + i, y + j, 0.04 if c == "x" else EYE if c == "e" else Of(int(c) * 0.2, made.get(c, made[""])))
    def put(self, x, y, other):
        for (i, j), v in other.d.items(): self.dot(x + i, y + j, v)

class View:
    """Part of a sheet, counted from a point of its own."""
    def __init__(self, sheet, x, y, w, h, ox, oy): self.s, self.x, self.y, self.w, self.h, self.ox, self.oy = sheet, x, y, w, h, ox, oy
    def dot(self, x, y, v):
        x, y = floor(x) + self.ox, floor(y) + self.oy
        if not (0 <= x < self.w and 0 <= y < self.h): cut.add((self.x, self.y))
        else: self.s.dot(self.x + x, self.y + y, v)
    box, line, rows = Sheet.box, Sheet.line, Sheet.rows
cut = set()

def clamp(x): return max(0, min(1, x))
def round_(x): return floor(x + 0.5)
def chance(x, y=0):          # the same as h() in lake.frag
    n = (floor(x) * 374761393 + floor(y) * 668265263) & 0xffffffff
    n = ((n ^ n >> 13) * 1274126177) & 0xffffffff
    return (n ^ n >> 16) / 4294967296

# ---- people
SKIN = Of(1.4, FACE)
CLOTHES = {      # the first camper's, the second's
    "spring": [dict(top=Of(1.05, GREEN), leg=Of(.62, DENIM), shoe=Of(1.3, CREAM), hair=Of(.4, DARK)), dict(top=Of(.75, PINK), leg=Of(.55, DENIM), shoe=Of(1.2, RED), hair=Of(.7, FAIR), long=1, pattern="stripe", other=Of(1.35, CREAM))],
    "summer": [dict(top=Of(1.5, YELLOW), leg=Of(.7, BLUE), shoe=Of(1, CREAM), hair=Of(.4, DARK), cap=Of(1.1, RED), bare=1, shorts=1), dict(top=Of(.95, TEAL), leg=Of(.6, CREAM), shoe=Of(1, PINK), hair=Of(.7, FAIR), long=1, bare=1, shorts=1)],
    "autumn": [dict(top=Of(.7, ORANGE), leg=Of(.6, DENIM), shoe=Of(1.2, WOOD), hair=Of(.4, DARK), hat=Of(1, GREEN), cuff=Of(1.4, CREAM), scarf=Of(1.5, YELLOW)), dict(top=Of(1.1, RED), leg=Of(.55, DENIM), shoe=Of(1.2, WOOD), hair=Of(.7, FAIR), long=1, pattern="check", other=Of(.5, DARK))],
    "winter": [dict(top=Of(1.1, RED), leg=Of(.62, DENIM), shoe=Of(1.2, WOOD), hair=Of(.4, DARK), hat=Of(.95, BLUE), cuff=Of(1.6, CREAM), bobble=Of(1.7, CREAM), scarf=Of(1.6, YELLOW), pattern="padded", thick=.7),
               dict(top=Of(.75, TEAL), leg=Of(.6, DENIM), shoe=Of(1.3, WOOD), hair=Of(.7, FAIR), hat=Of(.6, PINK), cuff=Of(1.4, CREAM), bobble=Of(1.5, CREAM), scarf=Of(1.3, PINK), pattern="padded", thick=.7, long=1)],
    "rain": [dict(top=Of(1.25, YELLOW), leg=Of(1.1, DENIM), shoe=Of(1.5, GREEN), hair=Of(.25, DARK), hood=Of(.8, YELLOW)), dict(top=Of(.85, RED), leg=Of(.75, DENIM), shoe=Of(1.3, BLUE), hair=Of(.5, FAIR), hood=Of(.95, RED))]}
# where the hip, knee, foot, neck, head, elbow and hand are
CHAIR = [(0, -6.5), (8.5, -7.6), (12.5, -1), (-3.4, -15), (-2.6, -19.8), (1.2, -9.4), (6.4, -10)]
PADDLE = [(0, -6), (0, -6), (0, -6), (1.6, -14), (2.8, -18.6), (5, -9.5), (8.5, -11.5)]

def person(g, X, Y, who, wears, pose, way, breath=0, nod=0, size=1, paddling=None):
    w, b, far = CLOTHES[wears][who], {}, paddling is not None
    get = w.get
    hip, knee, foot, neck, head, elbow, hand = [(x, y + ((breath * (1 if i < 5 else .6)) if i > 2 else 0) + (nod if i == 4 else 0)) for i, (x, y) in enumerate(pose)]
    if far: elbow, hand = (5 + paddling, -10), (8 + paddling * 2, -11.5)
    thick, pattern, gap = get("thick", 0), get("pattern"), [True]
    def limb(p, q, r0, r1, f):
        x0, y0, x1, y1, R = p[0] * size, p[1] * size, q[0] * size, q[1] * size, max(r0, r1) * size + 1
        dx, dy = x1 - x0, y1 - y0
        length = dx * dx + dy * dy or 1
        for j in range(floor(min(y0, y1) - R), floor(max(y0, y1) + R) + 1):
            for i in range(floor(min(x0, x1) - R), floor(max(x0, x1) + R) + 1):
                u = clamp(((i - x0) * dx + (j - y0) * dy) / length)
                nx, ny, r = i - x0 - dx * u, j - y0 - dy * u, (r0 + (r1 - r0) * u) * size
                d, v = hypot(nx, ny), f(u, i / size, j / size) if callable(f) else f
                if v is None: continue
                if r + .15 < d <= r + 1.15 and gap[0] and (i, j) in b: b[i, j] = .05; continue
                if d <= r + .15: b[i, j] = v * (1.12 if nx / r * .85 - ny / r * .5 > .45 else .8 if nx / r < -.55 or ny / r > .7 else 1)
    def cloth(u, i, j):
        q = floor(j + 40)
        if pattern == "stripe" and q % 4 < 2 or pattern == "check" and (q % 4 == 0 or floor(i + 40) % 4 == 0): return w["other"]
        return w["top"] * (.45 if pattern == "padded" and q % 4 == 0 else 1)
    def sleeve(u, i, j): return w["top"] * (.55 if pattern == "padded" and floor(u * 9) % 3 == 2 else 1.12)
    if get("long"): limb((head[0] - 1.8, head[1]), (neck[0] - 1.6, neck[1] + 3.5), 3, 1.8, w["hair"])
    if not far:
        k, f = (knee[0] - 1.2, knee[1] + .6), (foot[0] - 2.6, foot[1])
        limb(hip, k, 2.6, 2.1, w["leg"] * .7); limb(k, f, 2, 1.4, w["leg"] * .7); limb(f, (f[0] + 2.4, f[1]), 1.5, 1.2, w["shoe"] * .6)
    limb(hip, (neck[0], neck[1] + 1.5), 3.5 + thick, 3 + thick, cloth)
    if not far:
        limb(hip, knee, 2.9, 2.3, lambda u, i, j: SKIN * .9 if get("shorts") and u > .6 else w["leg"])
        limb(knee, foot, 2.1, 1.5, SKIN * .9 if get("shorts") else w["leg"]); limb((foot[0] - .3, foot[1] - .2), (foot[0] + 2.7, foot[1]), 1.7, 1.4, w["shoe"])
    limb(neck, (head[0] * .6 + neck[0] * .4, head[1] * .6 + neck[1] * .4), 1.5, 1.5, SKIN * .8)
    limb((neck[0] - .4, neck[1] + 2.2), elbow, 2 + thick * .7, 1.7 + thick * .7, (lambda u, i, j: w["top"] * 1.1 if u < .55 else SKIN * .9) if get("bare") else sleeve)
    limb(elbow, hand, 1.6 + thick * .6, 1.3 + thick * .4, SKIN * .95 if get("bare") else sleeve)
    limb(hand, hand, 1.5, 1.5, w["cuff"] * .8 if get("hat") and pattern == "padded" else SKIN)
    if get("scarf"):
        limb((neck[0] - 1.6, neck[1] + .4), (neck[0] + 2, neck[1] + .6), 1.7, 1.7, w["scarf"])
        limb((neck[0] + 1.6, neck[1] + 1), (neck[0] + 2.2, neck[1] + 5.5), 1.1, 1.1, w["scarf"] * .85)
    gap[0] = False
    r, (hx, hy), hood = 4.2, head, get("hood")
    if hood: limb((hx - .8, hy), (hx - 1.4, hy + 2), r + 1, r + .6, hood)
    def face(u, i, j):
        q, k = i - hx, j - hy
        return w["hair"] if not hood and (k < -r * .42 or q < -r * .2 and k < r * .35 or q < -r * .55) else SKIN
    fx = hx + (.9 if hood else 0)
    limb((fx, hy), (fx, hy + .5), r - .7 if hood else r, r - .9 if hood else r - .2, face)
    if not hood: limb((hx + r - .1, hy + .8), (hx + r + .1, hy + .8), .7, .6, SKIN)
    if get("cap"):
        limb((hx - .6, hy - 2.1), (hx + .4, hy - 2.1), r - .7, r - .9, lambda u, i, j: w["cap"] if j < hy - 1.4 else None)
        limb((hx + 2, hy - 1.7), (hx + r + 2.6, hy - 1.2), .8, .6, w["cap"] * .8)
    if get("hat"):
        limb((hx - .3, hy - 1.6), (hx - .3, hy - 2.6), r + .2, r - .8, lambda u, i, j: w["hat"] if j < hy - 1.6 else None)
        limb((hx - r + .1, hy - 1.3), (hx + r - .4, hy - 1.3), 1, 1, w["cuff"])
        if get("bobble"): limb((hx - .8, hy - r - 2.2), (hx - .8, hy - r - 2.2), 1.5, 1.5, w["bobble"])
    for i, j in b:           # a thin dark edge, but not under the feet: they stand on the ground
        for p, q in ((1, 0), (-1, 0), (0, -1), (0, 1)):
            if (i + p, j + q) not in b and j + q < 0: g.dot(X + way * (i + p), Y + j + q, .04)
    for (i, j), v in b.items():
        if not far or j <= -4: g.dot(X + way * i, Y + j, v)
    ex, ey = X + way * round_((hx + (1.8 if hood else 1.7)) * size), Y + round_(hy * size)
    g.dot(ex, ey, EYE)
    if size >= 1: g.dot(ex, ey + 1, Of(.45, FACE)); g.dot(X + way * round_(hx + 2.4), Y + round_(hy + 2.6), Of(.55, FACE))
    return X + way * round_(hand[0] * size), Y + round_(hand[1] * size)

def chair(g, x, y, way):
    def bar(a, b, c, d, v): v = Of(v, GREY); g.line(x + way * a, y + b, x + way * c, y + d, v); g.line(x + way * a + 1, y + b, x + way * c + 1, y + d, v)
    for j in range(16): g.box(x + way * (-3.6 - j * .26) - 1, y - 5 - j, 3, 1, Of(.55 if j % 4 else .4, BLUE))
    bar(-5, -6, 7, -7, .7); bar(-5, -5, 7, -6, .45); bar(-5, 0, 7, -6, .75); bar(7, 0, -5, -6, .6)

def camper(g, who, wears, breath, nod):
    """In a camping chair, from where they sit on the ground, with what's in their hands."""
    way = -1 if who else 1
    shadow(g, way * 3, 1, 12, .05)
    chair(g, 0, 0, way)
    x, y = person(g, 0, 0, who, wears, CHAIR, way, breath, nod)
    if wears == "rain":
        x -= way * 2
        for j in range(7):
            w = 11 * sqrt(1 - ((6 - j) / 7) ** 2); i = -w
            while i <= w: g.dot(x + i, j - 33, Of((1.05 if floor((i / w + 1) * 2.5) % 2 else .6) - (.15 if j == 6 else 0), CREAM if floor((i / w + 1) * 2.5) % 2 else TEAL)); i += 1
        g.dot(x, -34, Of(1, GREY)); g.box(x, -26, 1, 16, Of(.5, GREY))
    elif who: g.line(x, y, -24, -15, Of(.8, WOOD)); g.box(-25, -17, 3, 3, Of(1.8, CREAM))         # a marshmallow over the fire
    else: g.box(x, y - 3, 3, 4, Of(1.7, RED))                                         # a mug

def paddler(g, who, wears, q):
    x, y = person(g, 0, 5, who, wears, PADDLE, 1, size=.72, paddling=q)
    g.line(x - 1, y - 3, x + 3 - q * 3, 6, Of(.9, WOOD)); g.box(x + 2 - q * 3, 5, 3, 2, Of(1.1, WOOD))

# ---- a leafy tree: in blossom, full, turning, bare
def tree(g, season, H=84, s=8):
    bare = season == 3
    def branch(X, Y, a, l, n):
        x, y = X + cos(a) * l, Y + sin(a) * l
        g.line(X, Y, x, y, Of(.42 if bare else .3, BARK))
        if n > 3: g.line(X + 1, Y, x + 1, y, Of(.24, BARK))
        if bare: tips.append((x, y - 1))
        if n > 1: branch(x, y, a - .42 - .2 * chance(n, s), l * .72, n - 1); branch(x, y, a + .45, l * .7, n - 1)
    tips = []
    g.box(-1, -H / 2, 3, H / 2, Of(.3, BARK)); branch(0, -H * .4, -1.57, H * .2, 5)
    for x, y in tips: g.dot(x, y, Of(.75, SNOW))
    if bare: return
    R = H * .2
    for cx, cy, k in ((0, -.66, 1.1), (-.27, -.56, .85), (.28, -.58, .85), (-.15, -.82, .9), (.17, -.84, .9), (0, -.98, .7)):
        j = -R * k
        while j <= R * k:
            i = -R * k * 1.15
            while i <= R * k * 1.15:
                q, d = chance(i + s * 7, j + cx * 50), hypot(i / 1.15, j) / (R * k)
                if d < .72 + .4 * q and q > (.36 if season == 2 else .2) + (.25 if j > R * k * .45 else 0):
                    leaf = Of((.7 + .75 * (q > .55), .34 + .3 * q, .5 + .75 * q)[season], LEAF)
                    g.dot(cx * H + i, cy * H + j, leaf * (.5 + .75 * clamp(-j / (R * k) * .7 + .35 - i / (R * k) * .25)) * (1 if i > 0 else 1.15))
                i += 1
            j += 1

# ---- rounded parts with a dark edge, for the deer and the angler: from x, y to x, y, how thick at either end, how lit
def rounded(g, way, size, parts, up=0, made=DEER):
    for edge in (True, False):
        for a, b, c, d, p, q, v in parts:
            x0, y0, x1, y1, R = a * size, b * size, c * size, d * size, max(p, q) * size + 2
            dx, dy = x1 - x0, y1 - y0
            for y in range(floor(min(y0, y1) - R), floor(max(y0, y1) + R) + 1):
                for x in range(floor(min(x0, x1) - R), floor(max(x0, x1) + R) + 1):
                    u = clamp(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy or 1))
                    if hypot(x - x0 - dx * u, y - y0 - dy * u) > (p + (q - p) * u) * size + (1.05 if edge else .1): continue
                    if not edge: g.dot(way * x, y - up, of(v(x / size, y / size) if callable(v) else v, made))
                    elif y <= 0: g.dot(way * x, y - up, .04)
def oval(g, X, Y, a, b, v):
    for j in range(-math.ceil(b), math.ceil(b) + 1):
        for i in range(-math.ceil(a), math.ceil(a) + 1):
            if hypot(i / a, j / b) <= 1: g.dot(X + i, Y + j, v(i / a, j / b) if callable(v) else v)
def shadow(g, x, y, w, v):
    for j in range(-1, 3):
        for i in range(-w, w + 1):
            if hypot(i / w, (j - .5) / 2) < 1: g.dot(x + i, y + j, v)

# ---- a grown deer and its spotted fawn; the hind hoof's at 0, 0. "up" goes from 0, grazing, to 1, looking round
def deer(g, way, size, up, ear, fawn):
    def at(a, b): return a + (b - a) * up
    nx, ny, hx, hy = at(20, 17.5), at(-5, -23), at(23.5, 22.5), at(-1.8, -22)        # the top of the neck, and the nose
    coat = lambda x, y: .7 if y > -9.6 else 1.6 if fawn and chance(x / 2, floor(y / 2) + 9) > .72 else .95
    antlers = [(nx, ny - 1.5, nx - 2, ny - 7, .5, .4, Of(1.35, HORN)), (nx - 2, ny - 7, nx + 1, ny - 10.5, .4, .4, Of(1.35, HORN)), (nx - 1.2, ny - 4.6, nx + 2, ny - 6.8, .4, .4, Of(1.35, HORN)),
               (nx + 1.2, ny - 1.5, nx + 4, ny - 5.5, .4, .4, Of(1.2, HORN)), (nx + 4, ny - 5.5, nx + 4.5, ny - 9, .4, .4, Of(1.2, HORN))]
    shadow(g, way * round_(7 * size), 0, round_(13 * size), .06)
    rounded(g, way, size, [
        (2.5, -10, 3.5, -5, 1.3, .8, .62), (3.5, -5, 2.8, 0, .8, .7, .62), (12, -10, 12.6, -5, 1.2, .8, .62), (12.6, -5, 12.2, 0, .8, .7, .62),      # the far legs
        (-2, -14, -3.4, -11, 1.3, .8, Of(1.6, CREAM)), (0, -12.5, 13, -13, 4, 3.7, coat),                                                                  # tail, body
        (0, -9.5, -.8, -5, 1.8, .9, .95), (-.8, -5, 0, 0, .9, .8, .95), (14.5, -10, 15, -5, 1.5, .9, .95), (15, -5, 14.8, 0, .9, .8, .95),        # the near legs
        (13, -14, nx, ny, 2.9, 1.8, .95), *([] if fawn else antlers),
        (nx - .5, ny - .8, nx - 3.6, ny - 2.6 - ear, 1, .6, 1.2), (nx, ny, hx, hy, 2, 1.3, 1.05), (hx + .8, hy + .1, hx + .8, hy + .1, .6, .6, .1)])     # ear, head, nose
    g.dot(way * round_((nx + .9) * size), round_((ny - .6) * size), EYE)

# ---- a snowman in a hat and scarf, with twigs for arms
def snowman(g):
    shadow(g, 0, 1, 13, .12)
    for k in (-1, 1): g.line(k * 6, -17, k * 13, -22, Of(.55, BARK)); g.line(k * 11, -20.5, k * 12, -24, Of(.55, BARK)); g.line(k * 11, -20.5, k * 14, -20, Of(.55, BARK))
    for y, a, b in ((-6, 9, 7), (-16, 6.6, 5.8), (-25, 5, 4.6)):
        oval(g, 0, y, a + 1, b + 1, .05); oval(g, 0, y, a, b, lambda p, q: Of(1.75 - .5 * clamp(-p * .6 + q * .7), SNOW))
    for y in (-19, -16, -13): g.dot(0, y, .04)
    g.box(-5, -21, 11, 2, Of(.95, RED)); g.box(2, -19, 2, 5, Of(.8, RED))                                       # scarf
    g.dot(-2, -26, .03); g.dot(2, -26, .03); g.box(1, -24, 4, 1, Of(.95, ORANGE))                         # face
    g.box(-6, -30, 13, 1, .05); g.box(-5, -29, 11, 1, Of(.5, GREY)); g.box(-3, -35, 7, 6, Of(.5, GREY)); g.box(-3, -31, 7, 1, Of(1.1, RED))      # hat

# ---- in a storm: two faces out of one striped blanket, with a lamp between them
def huddle(g, left, right):
    oval(g, 0, -3, 14, 8.5, .04); oval(g, 0, -3, 13, 7.5, lambda p, q: (Of(.62, RED) if floor((p + 2) * 7) % 3 else Of(1.1, CREAM)) * (1 - .25 * clamp(q)))
    for (x, y), v in list(g.s.d.items()):
        if g.x <= x < g.x + g.w and g.y + g.oy < y < g.y + g.h: g.s.d[x, y] = of(min(v, .3), getattr(v, "m", 0))      # into the shadow at their feet
    for k, nod, hair in ((-1, left, Of(.42, DARK)), (1, right, Of(.72, FAIR))):
        x, y = k * 6, -13 + nod
        oval(g, x, y, 5.4, 5.2, .04)
        if k > 0: oval(g, x, y + 2, 5, 5, hair)
        oval(g, x, y, 4.4, 4.2, lambda p, q: hair if q < -.35 or abs(p) > .85 and q < .3 or q < -.1 and p * k > .45 else Of(1.45, FACE))
        for o in (-2, 1): g.box(x + o + (1 if k < 0 else 0), y, 1, 2, EYE)
        g.box(x - (0 if k < 0 else 1), y + 3, 2, 1, Of(.5, FACE))
    g.box(-1, -7, 3, 4, Of(1.8, LAMP)); g.box(-3, -6, 2, 2, Of(1.4, FACE)); g.box(2, -6, 2, 2, Of(1.4, FACE))

# ---- fishing through the ice, on a wooden crate. "up": the rod and its fish, 0 to 1; "bite": None, or where the float is
def angler(g, up, bite):
    hole, tip, bob, y = -15, -19 - round_(5 * up) + (0 if bite is None else 1), bite or 0, -3 * up
    oval(g, hole, 1, 5.5, 2.4, Of(1.1, SNOW)); oval(g, hole, 1, 4, 1.4, .02); shadow(g, 0, 1, 8, .08)
    g.box(-4, -8, 12, 9, .03); g.box(-3, -7, 10, 7, Of(.42, WOOD)); g.box(-3, -4, 10, 1, .1); g.box(-3, -7, 10, 1, Of(.8, WOOD)); g.box(-3, -7, 1, 7, Of(.62, WOOD)); g.box(6, -7, 1, 7, Of(.62, WOOD))      # the crate
    rounded(g, -1, 1, [(-1.5, -8.6, 5.6, -8.6, 1.6, 1.4, Of(.75, DENIM)), (6.4, -8, 7.2, -1, 1.3, 1.1, Of(.75, DENIM)), (7.2, .6, 9, .6, .9, .9, Of(.4, WOOD)), (-2, -10.5, -.4, -16, 2.7, 2.3, Of(1, GREEN)),       # legs, boot, coat
                       (.8, -20, .8, -20, 2.5, 2.5, Of(1.6, FACE)), (-.4, -22.6, 1.2, -22.6, 2.2, 2, Of(.75, RED)), (.2, -25.4, .2, -25.4, .9, .9, Of(1.8, CREAM)), (-1.4, -17.6, 2, -17.6, .8, .8, Of(1.5, YELLOW)),   # face, hat, scarf
                       (0, -15, 4, -12.4 + y, 1.3, 1, Of(1.2, GREEN)), (5, -12.6 + y, 5, -12.6 + y, .9, .9, Of(.4, RED))], up=2)                                                          # arm, glove
    g.dot(-2, -22, EYE); g.line(-5, -15 + y, hole, tip, Of(1, WOOD)); g.line(hole, tip, hole, bob - 9 * up, Of(.6, GREY))
    if up > .1: y = -round_(9 * up); g.box(hole - 1, y, 3, 5, Of(1.7, GREY)); g.box(hole, y + 5, 1, 1, Of(1.7, GREY)); g.box(hole - 1, y + 6, 3, 1, Of(1.7, GREY))      # a fish
    else: g.dot(hole, -1 + bob, Of(1.8, RED))

# ---- the small animals; the hare's light is the rabbit's times 1.33
ANIMALS = {
    "heron": ["..555.......", "885x5.......", "....5.......", "....5.......", "....55......", "...55555555.", "...666666666", "....666666..", "......4.....", "......4.....", "......4.4...", "......4.....", "......4....."],
    "fox": ["..............5.5....", "..............555....", "..............5x555..", ".77..........5555557x", "7776....5555555588...", ".6665555555555558....", "..66555555555555.....", "......55555555.......", "......44.....44......", "......4.4....4.4.....", "......4.4....4.4....."],
    "duck": ["......66..", "......6x88", "8.....6...", ".5666666..", "..56666..."],
    "duckling": ["..66", "6666", ".66."],
    "owl": ["6...6", "66666", "6e6e6", "66866", "77777", "67776", ".777.", ".4.4."],
    "sitting": [".....66..", ".....66..", "....6666.", "....66x66", "..6666666", ".6666666.", "866666666", ".66666.66"],
    "listening": ["....6.66.", ".....666.", "....6666.", "....66x66", "..6666666", ".6666666.", "866666666", ".66666.66"],
    "leaping": [".......66...", "........66..", "..6666666666", ".66666666x66", "8666666666..", "66.......66.", "6..........6"],
    "landing": ["......66..", ".....66...", "..6666666.", ".66666x666", "8666666666", ".66....66."]}

PELT = {"heron": {"": GREY, "8": YELLOW, "4": YELLOW}, "fox": {"": ORANGE, "7": CREAM, "8": CREAM, "4": WOOD}, "duck": {"": WOOD, "8": YELLOW}, "duckling": {"": YELLOW},
        "owl": {"": SNOW, "8": YELLOW, "4": YELLOW}}

out = Sheet(352, 556)
for r, wears in enumerate(CLOTHES):              # campers, 44 by 40: breathing out and in, then with the head down
    for i in range(8):
        who = i // 4
        camper(View(out, i * 44, r * 40, 44, 40, 28 if who else 15, 36), who, wears, .35 if i % 2 else -.35, .7 if i % 4 > 1 else 0)
for r, wears in enumerate(["spring", "summer", "autumn", "winter"]):     # paddlers, 28 by 30, six moments of a stroke
    for i in range(12): paddler(View(out, i * 28, 200 + r * 30, 28, 30, 8, 22), i // 6, wears, i % 6 * .4 - 1)
for s in range(4): tree(View(out, s * 88, 320, 88, 100, 42, 99), s)
x = 0
for name, rows in ANIMALS.items():
    View(out, x, 421, len(rows[0]), len(rows), 0, 0).rows(0, 0, rows, PELT.get(name, {"": FUR, "8": CREAM}))
    print("%s: at %d, 421, %d by %d" % (name, x, len(rows[0]), len(rows))); x += len(rows[0]) + 1
for i in range(7):       # the deer, 44 by 40: five from grazing to looking round, then the first and the last with an ear flicking; the fawn, 28 by 20
    up, ear = (i / 4, 0) if i < 5 else (i - 5, 1)
    deer(View(out, i * 44, 430, 44, 40, 9, 37), 1, 1, up, ear, False)
    deer(View(out, i * 28, 470, 28, 20, 19, 17), -1, .6, up, ear, True)
snowman(View(out, 200, 470, 30, 40, 15, 36))
for i in range(4): huddle(View(out, i * 32, 490, 32, 28, 16, 20), i % 2, i // 2)
for i in range(9): angler(View(out, i * 34, 520, 34, 36, 22, 31), max(0, i - 3) / 5, i - 2 if 0 < i < 4 else None)       # waiting, three of a bite, five of the fish coming up
if cut: print("cut off:", sorted(cut))

def chunk(name, data): return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))
def save(name, scale=1):
    def byte(v): return 255 if v == EYE else max(1, min(249, round_(1 + 124 * v)))
    def dot(v): return (0, 0, 0) if v is None else (byte(v), getattr(v, "m", 0), 0)
    rows = b"".join((b"\0" + b"".join(bytes(dot(out.d.get((x // scale, y)))) for x in range(out.w * scale))) * scale for y in range(out.h))
    with open(name, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", out.w * scale, out.h * scale, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))
save(sys.argv[1])
if len(sys.argv) > 2: save(sys.argv[2], 4)
