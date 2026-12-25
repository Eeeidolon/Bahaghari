"""Weapons, shields and armor of every village in four tiers: Plain, Fine, Master, Heirloom.
The shape and the material change with the tier, never only the color. Lengths stay the
same in all tiers, so hands and reach do not change. A new village needs its shapes in
SHAPES and its pattern in `motif`; everything else is shared.
Painted with the tones, light and pixel size of make_layers.py."""
import numpy as np
from scipy import ndimage as nd
import make_layers as m
from make_layers import GRAIN, MID, SIDE, TONES, blank, paint, xx, yy
from cut_parts import PAD, inside, rgb

DARK = "#241009"
FACTIONS = ("olive-rattan", "indigo-clay", "rust-sand")
SHAFT = {"olive-rattan": "wood", "indigo-clay": ("#1f120d", "#33201a", "#4a2e22", "#63402d", "#7d5339", "#966849"), "rust-sand": ("#30120c", "#4b1e14", "#6b2f1e", "#87432b", "#a35a3a", "#bb734c")}
HIDE = {"olive-rattan": ("#4a3216", "#6d4b22", "#916733", "#b48646", "#d2a55c", "#ecc77e"), # rattan
        "indigo-clay": ("#231a1e", "#35282b", "#4b3837", "#654a43", "#815e50", "#9d7660"), # dark lacquered hide
        "rust-sand": ("#331410", "#4f2017", "#6e2f20", "#8c422c", "#a8593b", "#c0744f")} # red leather

class At:
    """A picture whose (0, 0) is where the hand, or the middle of the thing, is."""
    def __init__(self, ox, oy):
        self.ox, self.oy, self.im = ox, oy, blank(); self.x, self.y = xx + .5 - ox, yy + .5 - oy
    def poly(self, points): return inside((SIDE, SIDE), [(x + self.ox - PAD, y + self.oy - PAD) for x, y in points])
    def fill(self, area, light, tones, grain=.12): return paint(self.im, area, np.broadcast_to(light, area.shape), tones, grain)
    def ink(self, area, tone=DARK):
        area = area & (self.im[..., 3] > 0); self.im[area, :3] = rgb(tone)
    def way(self, points):
        far, along, side = m.way([(x + self.ox - MID, y + self.oy - MID) for x, y in points]); return far, along, side
    def part(self, a=(0, 0), b=(20, 0)):
        o = lambda q: (q[0] + self.ox - PAD, q[1] + self.oy - PAD)
        return self.im, o(a), o(b)

def steel(g, area, tip, tier, edge=lambda x, y: y > 0):
    """Dull and dark in Plain; a bright ground edge and a groove from Fine on."""
    x, y = g.x, g.y
    under = nd.distance_transform_edt(~(~area & (edge(x, y) | (x > tip - 1))))
    light = .50 - .02 * y + .05 * np.sin(x * .5) + (.42, .42, .46, .5)[tier] * (under < 2.1) - .2 * ((under > 2.4) & (under < 3.4)) + (-.08, 0, .04, .08)[tier]
    return g.fill(area, light, "steel", .15)

def motif(village, u, v, tier=2):
    """The village's own sign, repeated along a band: u along it, v across it (-1 to 1)."""
    if village == "olive-rattan": return ((u + v * 2.4) % 5 < 1.4) | ((u - v * 2.4) % 5 < 1.4 if tier > 2 else np.zeros_like(u, bool)) # plaiting
    if village == "indigo-clay": return abs((u % 6) - 3) + abs(v) * 3 < 2.1 # diamonds
    return np.where(v > .1, abs((u % 5) - 2.5) < 2.2 * (1 - v), np.hypot((u % 5) - 2.5, v * 2 + .4) < 1.1) # rays

# ---------------------------------------------------------------------- blades
# From the guard to the point, spine then edge, on a length of 36. One line per tier.
BLADES = {
    "olive-rattan": [ # leaves
        [(0, -2), (10, -3), (22, -4.5), (30, -3.5), (36, 0), (28, 3.5), (15, 3), (0, 2)],
        [(0, -2.5), (8, -3), (17, -5.5), (25, -6.5), (31, -4), (36, 1), (28, 4.5), (17, 4.5), (8, 3), (0, 2.5)],
        [(0, -2.5), (7, -2.5), (15, -5.5), (24, -8), (31, -6), (36, -1), (31, 3), (23, 5.5), (14, 5), (6, 3), (0, 2.5)],
        [(0, -2.5), (6, -2.5), (11, -5.5), (16, -4.5), (22, -8.5), (29, -9), (33, -6.5), (31, -4.5), (36, 0), (30, 4), (23, 6.5), (16, 6), (11, 7), (6, 3), (0, 2.5)]],
    "indigo-clay": [ # long and square, wider towards the point
        [(0, -2), (12, -2.5), (30, -3.5), (36, 1), (28, 2.5), (12, 2.2), (0, 2)],
        [(0, -2.5), (12, -2.5), (30, -5), (36, .5), (31, 3), (14, 2.5), (0, 2.5)],
        [(0, -2.5), (12, -3), (26, -5), (32, -7), (32, -4), (36, -2), (34, 3.5), (15, 3), (0, 2.5)],
        [(0, -2.5), (5, -2.5), (6, -4.5), (9, -4.5), (10, -3), (24, -5), (29, -9), (31, -5.5), (36, -8), (35, -2), (36, 3), (30, 4.5), (15, 3), (0, 2.5)]],
    "rust-sand": [ # broad and heavy at the end
        [(0, -2), (10, -2.5), (30, -4), (35, -4), (35, 4), (24, 4), (10, 2.5), (0, 2)],
        [(0, -2.5), (9, -3), (30, -5.5), (36, -5.5), (34, 4.5), (24, 5), (9, 3), (0, 2.5)],
        [(0, -2.5), (8, -3), (26, -6), (36, -8), (33, 0), (34, 5), (24, 6), (9, 3), (0, 2.5)],
        [(0, -2.5), (6, -3), (9, -5.5), (12, -3.5), (24, -6.5), (30, -10), (36, -9), (33, -3), (36, 0), (33, 6), (24, 7), (15, 4.5), (6, 3), (0, 2.5)]],
}
GRIPS = {"olive-rattan": ("wood", "trim", "cloth", "cloth"), "indigo-clay": ("wood", "earth", "cloth", "cloth"), "rust-sand": ("wood", "earth", "cloth", "trim")}

def tassel(g, at, tones, long=9, lean=-1.5):
    """Threads hanging from the end of a grip or the neck of a spear."""
    far, along, side = g.way([at, (at[0] + lean, at[1] + long)])
    area = (far <= 1.3 + along / long * 1.3) & (g.y < at[1] + long) & (g.y > at[1] - 1)
    g.fill(area, .72 - .22 * (np.floor(side) % 2) - .02 * along, tones)
    g.ink(area & (abs(along - 3) < .6), "#4a2f12")

def blade(village, tier, size=1.0, long=25, hand=-7.5):
    """size 1 for two hands, less for one."""
    g = At(MID, MID); x, y = g.x, g.y
    pts = [(a * size, b * (size + 1) / 2) for a, b in BLADES[village][tier]]; tip = 36 * size
    area = g.poly(pts); steel(g, area, tip, tier)
    deep = nd.distance_transform_edt(area)
    if tier >= 2: # cut into the blade, and inlaid in gold on an heirloom
        line = area & (x > 4) & (x < tip * .8) & (deep > 2) & (abs(y - .1 * (tier - 2) + .8) < 1.6)
        sign = line & motif(village, x, (y + .8) / 1.6, tier)
        if tier == 2: g.ink(sign, "#5c5459")
        else: g.fill(line, .3, "steel", 0); g.fill(sign, .72, "gold", 0)
    grip = GRIPS[village][tier]
    hold = (x <= 0) & (x >= -long) & (abs(y) <= (2.1 if tier == 0 else 2.5))
    g.fill(hold, .62 - .17 * y - (.3 * (np.floor(-x) % 4 == 0) if tier else .12 * (np.floor(-x) % 7 == 0)), grip)
    if tier >= 2: g.fill(hold & ((abs(x + long * .33) < 1) | (abs(x + long * .7) < 1)), .8 - .12 * y, "gold")
    guard = {0: ((1.1, 3.2),), 1: ((1.5, 4.6),), 2: ((1.7, 6.2), (3, 3.8)), 3: ((1.7, 7.2), (3.4, 4.4))}[tier]
    for w, h in guard: g.fill((abs(x + .5) <= w) & (abs(y) <= h), .75 - .06 * y, ("wood", "wood", "gold", "gold")[tier])
    if tier == 3: g.fill((abs(x - 2) <= 1.5) & (abs(abs(y) - 6) <= 1.4), .7 - .05 * y, "gold") # its ends turn forward
    if tier == 0: g.fill((abs(x + long) <= 1.2) & (abs(y) <= 2.8), .6 - .1 * y, "wood")
    elif tier == 1: g.fill((abs(x + long) <= 1.7) & (abs(y) <= 3.4), .75 - .1 * y, "wood")
    elif village == "indigo-clay": g.fill((abs(x + long + 1) <= 2.6) & (abs(y) <= 3.4), .75 - .1 * y, "gold"); g.ink((abs(x + long + 1) <= 1) & (abs(y) <= 1.2))
    elif village == "rust-sand": r = np.hypot(x + long + 1.5, y); g.fill(r <= 3.8, .75 - .1 * y, "gold"); g.ink((r <= 1.3))
    else: g.fill(g.poly([(-long + 1, -2.5), (-long - 3, -5), (-long - 5, -1), (-long - 3, 3.5), (-long + 1, 2.5)]), .7 - .08 * y, "gold")
    if tier == 3: tassel(g, (-long - 1.5, 3), "trim" if village != "rust-sand" else "cloth", 9 * (size + 1) / 2)
    return g.part((hand, .5), (tip, .5)), float(tip - hand)

# ---------------------------------------------------------------------- shafts
# Points of a spear head, right half, from the shaft (0) to the point (1); last the width.
POINTS = {
    "olive-rattan": [[(0, .3), (.3, 1), (1, 0)], [(0, .3), (.12, .5), (.4, 1), (1, 0)], [(0, .4), (.1, .4), (.42, 1), (.7, .62), (1, 0)], [(0, .4), (.06, 1), (.16, .5), (.45, 1.1), (.75, .6), (1, 0)]],
    "indigo-clay": [[(0, .5), (.22, .9), (.72, .72), (1, 0)], [(0, .4), (.18, 1), (.7, .8), (1, 0)], [(0, .4), (.1, .4), (.14, 1.15), (.24, .75), (.72, .75), (1, 0)], [(0, .4), (.05, .4), (.02, 1.5), (.2, 1.3), (.3, .7), (.72, .9), (1, 0)]],
    "rust-sand": [[(0, .4), (.4, .9), (.7, .8), (1, 0)], [(0, .4), (.5, 1), (.72, .9), (1, 0)], [(0, .5), (.12, .5), (.08, 1.2), (.3, .7), (.58, 1), (1, 0)], [(0, .5), (-.05, 1.5), (.14, .75), (.22, 1.4), (.36, .7), (.6, 1.1), (1, 0)]],
}
def shaft(g, village, top, bottom, half, tier):
    x, y = g.x, g.y; pole = (abs(x) <= half) & (y > top) & (y <= bottom)
    rings = np.floor(y) % (17 if tier else 23) == 0
    g.fill(pole, .60 - .17 * x + .05 * np.sin(y * .35) - .22 * rings, SHAFT[village], .1)

def head(g, village, tier, base, tall, half, x0=0.0):
    pts = POINTS[village][tier]; up = lambda t: base - t * tall
    area = g.poly([(x0 + w * half, up(t)) for t, w in pts] + [(x0 - w * half, up(t)) for t, w in pts[::-1]])
    rim = nd.distance_transform_edt(area); x = g.x - x0
    g.fill(area, .62 - .1 * x + (.2, .26, .3, .34)[tier] * (rim < 1.6) * (x < 1) - .28 * (abs(x) < .8) * (rim > 1.5) - (.1, 0, 0, 0)[tier], "steel", .12)
    if tier == 3: g.fill(area & (abs(x) < 1.1) & (rim > 1.5) & (np.floor(g.y) % 4 != 0), .75, "gold", 0)

def spear(village, tier, tall=19, half=5.0, pole=2.5):
    g = At(75, 118); shaft(g, village, -88, 0, pole, tier); x, y = g.x, g.y; base = -86
    collar = lambda lo, hi, tones, more=1.0, light=.7: g.fill((abs(x) <= pole + more) & (y > base + lo) & (y <= base + hi), light - .12 * x - .28 * (np.floor(y) % 2 == 0), tones)
    if tier == 0: collar(0, 5, "earth", .6)
    if tier == 1: collar(0, 9, "trim", .8); collar(38, 50, "trim", .4)
    if tier >= 2:
        collar(4, 12, "cloth", .8, .8); g.fill((abs(x) <= pole + 1.4) & (abs(y - base - 2) <= 2), .78 - .1 * x, "gold"); g.fill((abs(x) <= pole + 1.2) & (abs(y - base - 13) <= 1), .78 - .1 * x, "gold")
        g.fill((abs(x) <= pole + .8) & (y > -5) & (y <= 0), .7 - .1 * x, "gold")
        band = (abs(x) <= pole) & (y > base + 34) & (y < base + 56); g.fill(band, .4, "trim", 0); g.ink(band & motif(village, y, x / pole, tier))
    head(g, village, tier, base, tall, half)
    if tier == 3:
        tassel(g, (pole + 1.5, base + 12), "trim" if village != "rust-sand" else "cloth", 13, 1.5); tassel(g, (-pole - 1.5, base + 12), "cloth" if village != "rust-sand" else "trim", 10, -1.5)
    return g.part((.5, 0), (.5, -105)), 105.0

def staff(village, tier):
    g = At(75, 118); x, y = g.x, g.y; top = -103 if tier < 2 else -92
    shaft(g, village, top, 0, 2.6 + .3 * (tier > 0), tier)
    ring = lambda at, h, tones, more=1.2: g.fill((abs(x) <= 2.6 + more) & (abs(y - at) <= h), .76 - .12 * x - .25 * (np.floor(y) % 2 == 0) * (h > 3), tones)
    ring(-3, 3, "earth" if tier < 2 else "gold", .9)
    if tier == 0: ring(-98, 5, "earth", .7)
    if tier == 1:
        ring(-92, 5, "trim", .8); r = np.hypot(x / 1.05, y + 100); g.fill(r <= 5, .72 - .06 * (x + y + 100), SHAFT[village]); g.ink((abs(r - 3.2) < .5))
    if tier >= 2: ring(-88, 4, "cloth", .9); ring(-83, 1, "gold", 1.2); ring(-93, 1.4, "gold", 1.6); ring(-45, 1, "gold", .8); ring(-60, 1, "gold", .8)
    if tier >= 2 and village == "olive-rattan": # a bird's crest cut from wood
        hook = [(-2.5, -92), (-4, -101), (-1, -109), (6, -112), (12, -108), (13, -102), (9, -104), (5, -104), (3.5, -99), (3, -92)]
        a = g.poly(hook); g.fill(a, .66 - .03 * x, "wood"); g.fill(np.hypot(x - 3.5, y + 107.5) < 1.2, .9, "gold", 0)
        if tier == 3:
            for k, (dx, dy) in enumerate(((-9, -103), (-8, -109), (-3, -114))): far, along, _ = g.way([(-2, -100 - k * 3), (dx, dy)]); g.fill(far < 1.6, .78 - .05 * along, ("gold", "trim", "gold")[k])
    if tier >= 2 and village == "indigo-clay": # a square frame round a stone
        r = np.maximum(abs(x), abs(y + 100)) if tier == 2 else abs(x) + abs(y + 102)
        big = 6.5 if tier == 2 else 10.5; g.fill(r <= big, .74 - .05 * (x + y + 100), "gold"); g.ink(r <= big - 2.2)
        g.fill(r <= big - (4 if tier == 2 else 4.6), .7 - .08 * (x + y + 100), ("#2a2540", "#3f3a63", "#5a558a", "#7d7ab0", "#a6a5d2", "#d6d6f0"))
        if tier == 3: tassel(g, (8, -96), "cloth", 12, 1); tassel(g, (-8, -96), "trim", 12, -1)
    if tier >= 2 and village == "rust-sand": # the sun
        r = np.hypot(x, y + 101); turn = np.arctan2(y + 101, x); ray = 7 + (2.2 if tier == 2 else 3.8) * (np.cos(turn * 8) > .1)
        g.fill(r <= ray, .74 - .04 * (x + y + 101), "gold")
        if tier == 2: g.im[r < 3.4] = 0
        else: g.ink(r < 5); g.fill(r < 4, .8 - .08 * (x + y + 101), ("#5a1a10", "#8c2c18", "#bb4722", "#dd6c30", "#f39a4a", "#ffd07a"))
    if tier == 3 and village != "indigo-clay": tassel(g, (4, -88), "cloth" if village == "rust-sand" else "trim", 13, 1.5)
    return g.part((.5, 0), (.5, -104)), 104.0

# Axe heads: the back of the blade is at the shaft, the edge to the right.
AXES = {
    "olive-rattan": [[(3, 4), (12, 2), (18, -1), (21, 8), (19, 17), (12, 14), (3, 13)], [(3, 3), (10, 2), (17, -3), (22, 5), (22, 13), (18, 21), (12, 14), (3, 13)],
        [(3, 3), (10, 2), (15, -6), (21, -2), (24, 8), (22, 17), (16, 25), (14, 17), (9, 13), (3, 13)], [(3, 2), (9, 2), (12, -8), (18, -10), (18, -5), (24, 0), (25, 9), (23, 18), (19, 23), (18, 29), (13, 26), (11, 15), (3, 14)]],
    "indigo-clay": [[(3, 3), (14, 0), (21, -1), (22, 8), (21, 16), (13, 13), (3, 12)], [(3, 3), (10, 1), (17, -6), (22, 0), (23, 10), (19, 20), (14, 13), (3, 12)],
        [(3, 3), (9, 0), (12, -11), (20, -6), (24, 4), (23, 15), (16, 26), (15, 16), (10, 12), (3, 12)], [(3, 2), (8, 0), (8, -12), (14, -17), (20, -9), (24, -1), (22, 6), (25, 12), (21, 22), (13, 30), (14, 18), (9, 13), (3, 13)]],
    "rust-sand": [[(3, 2), (18, -1), (21, 1), (21, 15), (17, 17), (3, 12)], [(3, 2), (12, 1), (22, -4), (23, 18), (13, 14), (3, 13)],
        [(3, 2), (12, 0), (22, -8), (22, 3), (24, 6), (22, 10), (23, 22), (13, 15), (3, 14)], [(3, 1), (9, 0), (14, -9), (18, -4), (24, -10), (23, -1), (26, 7), (23, 14), (25, 24), (18, 18), (15, 24), (9, 15), (3, 14)]],
}
def axe(village, tier):
    g = At(66, 128); x, y = g.x, g.y; long = 88; top = -long
    shaft(g, village, top + 1, 0, 3 + .2 * tier, tier); y = y + long
    area = g.poly([(a, b + top) for a, b in AXES[village][tier]]); back = area & (x < 3.2)
    rim = nd.distance_transform_edt(~(~area & (x > 12)))
    g.fill(area, .48 - .012 * y + (.3, .36, .4, .42)[tier] * (rim < 3) - .2 * ((rim >= 3) & (rim < 4)) + .05 * np.sin(x), "steel", .15)
    if tier >= 2:
        band = area & (rim > 4.5) & (x > 6); sign = band & motif(village, y, (x - 11) / 5, tier)
        if tier == 2: g.ink(sign, "#5c5459")
        else: g.fill(sign, .72, "gold", 0)
    if village == "rust-sand" and tier >= 1 or tier == 3: # a spike or a hook at the back
        spike = g.poly([(-3, 5 + top), (-9 - tier, 3 + top - tier), (-8, 8 + top), (-3, 11 + top)]); g.fill(spike, .62 - .03 * y, "steel" if tier < 3 else "gold")
    socket = (abs(x) <= 4.4) & (y > 1) & (y < 15)
    g.fill(socket, .5 - .05 * x - .3 * ((y > 7) & (y < 8)), "steel" if tier < 2 else "gold", .15)
    if tier >= 2: g.ink(socket & (np.hypot(x, y - 8) < 2.2)); g.fill(np.hypot(x, y - 8) < 1.3, .9, "trim", 0)
    wrap = {0: ((15, 22, "earth"),), 1: ((15, 27, "trim"), (54, 66, "trim")), 2: ((15, 27, "cloth"), (50, 66, "cloth")), 3: ((15, 29, "cloth"), (48, 68, "trim"))}[tier]
    for lo, hi, tones in wrap: g.fill((abs(x) <= 3.8) & (y >= lo) & (y < hi), .66 - .08 * x - .3 * (np.floor(y) % 3 == 0), tones)
    if tier >= 2:
        for at in ((28, 48, 67) if tier == 2 else (30, 47, 69)): g.fill((abs(x) <= 4.4) & (abs(y - at) <= 1), .78 - .08 * x, "gold")
        g.fill((abs(x) <= 4.2) & (y > long - 6) & (y <= long), .72 - .08 * x, "gold")
    if tier == 3: tassel(g, (-5, top + 31), "trim" if village != "rust-sand" else "cloth", 12, -1)
    return g.part((.5, 0), (.5, top)), {"tip": float(long - 10), "edge": 22.0}

# ------------------------------------------------------------------------ bows
def bow(village, tier):
    """The hand is at (0, 0); the string runs down the left side."""
    g = At(80, 66); x, y = g.x, g.y; tall = 46; low = 38
    bend = {"olive-rattan": lambda t: 5 - 15 * t ** 2 + (0, 0, 2, 4)[tier] * np.sin(t * np.pi * 2) * -1, "indigo-clay": lambda t: 4 * np.cos(t * 4.2) - 3 - 7 * t - (0, 0, 1, 2)[tier] * np.sin(t * 6),
            "rust-sand": lambda t: 3 + 4 * np.sin(t * 2.9) - 15 * t ** 1.6}[village]
    base = bend(0.0); ends = []
    for s, reach in ((-1, tall), (1, low)):
        ts = np.linspace(0, 1, 15); pts = [(bend(t) - base, s * t * reach) for t in ts]
        if tier: pts += [(pts[-1][0] + (2, 3.2, 4.2)[tier - 1], pts[-1][1] + s * (1.5, 2, 3)[tier - 1])] # tips that curl forward
        far, along, side = g.way(pts); t = along / reach
        limb = (far <= (2.6, 2.7, 2.9, 3.1)[tier] - 1.0 * t.clip(0, 1)) & (y * s > -1)
        g.fill(limb, .6 - .13 * side * -s - .22 * (np.floor(along) % (12 if village != "olive-rattan" else 9) == 0), SHAFT[village])
        near = lambda a, b: limb & (along > a) & (along < b)
        if tier == 1: g.fill(near(18, 24), .7 - .3 * (np.floor(along) % 2 == 0), "trim")
        if tier >= 2:
            g.fill(near(12, 20), .75 - .3 * (np.floor(along) % 3 == 0), "cloth"); g.fill(near(20, 22) | near(10, 12), .8, "gold"); g.fill(limb & (along > reach - 6), .72 - .1 * side, "gold")
            g.ink(near(24, 34) & motif(village, along, side / 2.4, tier), "#241009")
        if tier == 3:
            cx, cy = pts[-1]; g.fill(np.hypot(x - cx, y - cy) <= 2.6, .75 - .06 * (x - cx + y - cy), "gold"); g.ink(np.hypot(x - cx, y - cy) < .9)
        ends.append([float(pts[14][0] - 1), float(pts[14][1])])
    g.fill((abs(x) <= 3.2) & (abs(y) <= 7), .64 - .1 * x - .3 * (np.floor(y) % 3 == 0), ("earth", "earth", "cloth", "cloth")[tier])
    if tier >= 2: g.fill((abs(x) <= 3.8) & (abs(abs(y) - 8) <= 1), .8 - .08 * x, "gold")
    if tier == 3: tassel(g, (-1, 30), "trim" if village != "rust-sand" else "cloth", 9, -2)
    return g.part((0, 0), (20, 0)), {"tip": 7.0, "string": ends}

def arrow(village, tier=1):
    g = At(40, 60); x, y = g.x, g.y # held at its end
    g.fill((abs(y) <= 1) & (x > -1) & (x < 27), .66 - .2 * y, SHAFT[village] if village != "indigo-clay" else "wood")
    g.fill(g.poly([(-3, -3.5), (6, -3.5), (9, 0), (6, 3.5), (-3, 3.5), (0, 0)]), .68 - .08 * y - .28 * (abs(y) < .8) - .15 * (np.floor(x) % 3 == 0), {"olive-rattan": "trim", "indigo-clay": "cream", "rust-sand": "cream"}[village])
    g.fill(g.poly([(25, -3), (30, -3), (37, 0), (30, 3), (25, 3)]), .66 - .1 * y, "steel")
    return g.part((0, 0), (20, 0))

def quiver(village, tier, full):
    g = At(MID, MID); a, z = np.array((-7.0, -4.0)), np.array((-18.0, -30.0)); d = (z - a) / np.hypot(*(z - a)); n = np.array((-d[1], d[0]))
    far, along, side = g.way([tuple(a), tuple(z)]); L = np.hypot(*(z - a))
    if full:
        for k, off in enumerate((-3.2, 0, 3.2)):
            p = z + n * off - d * 2; q = z + n * off + d * (7 + k % 2 * 2); f2, al, si = g.way([tuple(p), tuple(q)])
            g.fill((f2 <= 1.7) & (al > 2), .74 - .3 * (abs(si) < .6) - .1 * si, "cream" if village != "olive-rattan" else "trim")
            g.ink((f2 > 1.2) & (f2 <= 1.8) & (al < 2))
    t = (g.x - a[0]) * d[0] + (g.y - a[1]) * d[1]
    tube = (abs(side) <= 4.2 + t * .04) & (t >= -1) & (t <= L)
    g.fill(tube, .58 - .06 * side - (.16 * (np.floor(t * .8 + side * .5) % 3 == 0) if village == "olive-rattan" else 0), HIDE[village] if tier else "earth")
    for lo, hi, tones in ((L - 4, L, ("earth", "trim", "gold", "gold")[tier]), (4, 6, ("earth", "trim", "cloth", "gold")[tier])): g.fill(tube & (t > lo) & (t <= hi), .74 - .08 * side, tones)
    if tier >= 2: g.fill(tube & (t > 8) & (t < 21) & motif(village, t, side / 4, tier), .7, "trim" if tier == 2 else "gold", 0)
    if not full: g.ink(tube & (t > L - 1.2))
    return g.part((0, 0), (0, -20))

def spares(village, tier, count):
    """Javelins strapped across the back, their points above the shoulder."""
    g = At(MID, MID); d = np.array((-.42, -.91))
    for k in range(count)[::-1]:
        a = np.array((-5.0 - k * 6, -2.0 + k)); z = a + d * 36; far, along, side = g.way([tuple(a), tuple(z)])
        g.fill(far <= 2.1, .62 - .16 * side - .2 * (np.floor(along) % 13 == 0), SHAFT[village])
        # Its head, turned along the shaft.
        u = (g.x - z[0]) * d[0] + (g.y - z[1]) * d[1]; v = -(g.x - z[0]) * d[1] + (g.y - z[1]) * d[0]
        pts = POINTS[village][tier]; ts, ws = zip(*pts); order = np.argsort(ts)
        wide = np.interp(u / 13, np.array(ts)[order], np.array(ws)[order], -1, -1) * 4
        area = (abs(v) <= wide) & (u >= 0); g.fill(area, .62 - .1 * v - .25 * (abs(v) < .7), "steel")
        g.fill((abs(v) <= 2.8) & (u > -5) & (u <= 0), .72 - .1 * v - .25 * (np.floor(u) % 2 == 0), ("earth", "trim", "cloth", "gold")[tier])
        for at in (12, 24): g.fill((far <= 2.7) & (abs(along - at) <= 1.4), .5 - .1 * side, "earth")
    return g.part((0, 0), (0, -20))

# --------------------------------------------------------------------- shields
def shield(village, tier):
    g = At(MID, MID); x, y = g.x, g.y; turn = np.arctan2(y, x)
    if village == "olive-rattan": # coiled and plaited
        rx, ry = (17, 21); r = np.hypot(x / rx, y / ry)
        if tier == 3: r = r / (1 + .07 * np.cos(turn * 4))
        a2 = np.arctan2(y / ry, x / rx)
        light = .5 + .2 * np.sin((r * (4.2 + .4 * tier) + (a2 / (2 * np.pi) if tier else 0)) * 2 * np.pi) + .12 * np.sin(a2 * 22) - .16 * x / rx - .12 * y / ry
        g.fill(r <= 1, light, HIDE[village], .2); edge, flat = r, HIDE[village]
        if tier == 1: g.fill((abs(r - .55) < .07), .55, "cloth", 0)
        if tier >= 2:
            petal = (r < .74) & (r > .24) & (abs(np.sin(a2 * (4 if tier == 2 else 3))) * r < .30 * (1 - abs(r - .5) * 2.2)); g.ink(nd.binary_dilation(petal)); g.fill(petal, .72 - .1 * x / rx, "cloth" if tier == 2 else "gold")
    elif village == "indigo-clay": # hardwood, taller than wide
        rx, ry = (15, 22); r = np.maximum(np.maximum(abs(x) / rx, abs(y) / ry), (abs(x) / rx + abs(y) / ry) / (1.45 if tier else 1.8))
        if tier == 3: r = np.maximum(np.maximum(abs(x) / rx, abs(y) / 25), (abs(x) / rx + abs(y) / 25) / 1.32) + .1 * (abs(y) > 18) * (abs(x) < 3)
        g.fill(r <= 1, .5 + .1 * np.sin(x * 1.5) - .14 * x / rx - .1 * y / ry - .1 * (np.floor(x / 5) % 2), SHAFT[village], .2); edge = r
        gem = abs(x) / 9 + abs(y) / 14
        if tier == 1: g.fill(abs(gem - .8) < .13, .6 - .1 * x / rx, "trim")
        if tier >= 2:
            g.fill((r < .78), .42 - .1 * x / rx, "cloth"); g.fill((abs(gem - 1.0) < .13), .7 - .1 * x / rx, "trim"); g.fill((abs(gem - .55) < .13), .6, "trim")
            g.fill((abs(abs(x) - 9.5) + abs(abs(y) - 14.5) < 2.4) & (r < .8), .7, "trim" if tier == 2 else "gold")
    else: # hide stretched over a hoop
        rx, ry = (18, 20); r = np.hypot(x / rx, y / ry)
        if tier == 3: r = r - .1 * (abs(np.cos(turn * 4)) > .86)
        g.fill(r <= 1, .46 + .05 * GRAIN - .16 * x / rx - .12 * y / ry, HIDE[village], .2); edge = r
        if tier == 1: g.fill(abs(r - .5) < .07, .6, "trim"); [g.fill(np.hypot(x - 14 * np.cos(k), y - 15.5 * np.sin(k)) < 1.3, .7, "trim", 0) for k in np.arange(8) * np.pi / 4]
        if tier >= 2:
            ray = abs(((turn / (np.pi / 4)) + .5) % 1 - .5) * 2; sun = (r > .3) & (r < .76) & (ray < .5 * (1 - (r - .3) / .46)); g.ink(nd.binary_dilation(sun)); g.fill(sun, .72 - .1 * x / rx, "trim" if tier == 2 else "gold")
            if tier == 3: ray2 = abs((turn / (np.pi / 4)) % 1 - .5) * 2; g.fill((r > .42) & (r < .72) & (ray2 < .3 * (1 - (r - .42) / .3)), .6, "trim")
    inner = (.90, .85, .84, .83)[tier]; lip = (edge <= 1) & (edge > inner); g.ink((edge > inner - .05) & (edge <= inner))
    g.fill(lip, .7 - .22 * x / rx - .16 * y / ry - (.25 * (np.floor(turn * 7) % 3 == 0) if tier < 2 else 0), ("earth", "wood", "steel", "gold")[tier], .1)
    if tier >= 2: # rivets
        for k in np.arange(8) * np.pi / 4 + np.pi / 8:
            far = np.hypot(x - np.cos(k) * rx * .92, y - np.sin(k) * ry * .92); g.fill((far < 1.2) & lip, .95, "gold" if tier == 2 else "cream", 0)
    boss = (3.4, 4.4, 5, 6.2)[tier]
    r2 = np.maximum(abs(x), abs(y)) if village == "indigo-clay" and tier < 3 else abs(x) + abs(y) * .8 if village == "indigo-clay" else np.hypot(x, y)
    if village == "indigo-clay": boss *= .8 if tier < 3 else 1.15
    if tier or village != "indigo-clay":
        g.ink(r2 < boss + 1); g.fill(r2 < boss, .76 - .07 * (x + y), ("wood", "wood", "steel", "gold")[tier])
    if tier == 3: # carved: an eye that looks back
        g.ink(np.hypot(x, y * 1.3) < 3); g.fill(np.hypot(x - .4, y * 1.3) < 1.7, .9, "cream", 0)
    solid = g.im[..., 3] > 0; ys, xs = np.nonzero(solid)
    return g.part((0, 0), (0, -20)), {"shield": float(xs.max() + 1 - g.ox), "carry": max(0.0, float((ys.max() - ys.min()) / 2 - 22))}

# ----------------------------------------------------------------------- armor
def chest(village, tier, b, heavy):
    """Lies over the clothes. Light armor covers the ribs, heavy armor the whole chest."""
    if tier == 0: return None
    B = m.BUILDS[b]; w = B["waist"]; n = B["neck"][0]; im = blank(); X, Y = m.X, m.Y; area = m.outline(b); u = m.across(b)
    gap = m.poly([(n - 7, -40), (n - 6, -30), (n + 2, -24.5), (n + 9, -30), (n + 10, -40)])
    round_ = .34 * np.sin(np.clip(u, 0, 1) * 2.6)
    if heavy: cover = area & ~gap & (Y < -4.5)
    else: cover = area & (Y > -25 + X * .1) & (Y < -8) | area & (abs(way_x(X, Y, n, w)) < 2.4) & (Y < -12)
    if village == "olive-rattan": # plaited
        p, q = np.floor((X + Y * .45) / 4).astype(int), np.floor((Y - X * .25) / 4).astype(int); inner = np.minimum(((X + Y * .45) / 4) % 1, ((Y - X * .25) / 4) % 1)
        light = .2 + .16 * ((p + q) % 2) + round_ - .3 * (inner < .24)
    elif village == "indigo-clay": # small square plates in rows
        light = .30 + round_ + .12 * ((Y % 6) < 2) - .34 * ((Y % 6) > 4.9) - .24 * (((X + (np.floor(Y / 6) % 2) * 2.5) % 5) < .9)
    else: # one thick hide, creased where it bends
        light = .30 + round_ - .22 * (abs(Y + 17 - .012 * X ** 2) < .7) + .06 * np.sin(X * .5)
    paint(im, cover, light, HIDE[village], .12)
    if heavy: edge = [(n - 7, -34), (n - 5, -29), (n + 2, -24), (n + 8, -29), (n + 10, -34)]
    else: edge = [(-w * 2, -25 - w * .2), (w * 2, -25 + w * .2)]
    trim = ("earth", "earth", "gold", "gold")[tier]
    strip = lambda pts, half, tones, **k: m.strip(im, pts, half, tones, cover, **k)
    strip(edge, 1.1 + .2 * tier, trim if tier > 1 else "trim"); low = -6 if heavy else -9.5; strip([(-w * 2, low), (w * 2, low + .5)], 1.2, trim if tier > 1 else "trim")
    if village == "rust-sand": # round studs
        for cx in np.arange(-w + 4, w * 1.4, 6):
            far = np.hypot(X - cx, Y + (10 if heavy else 12.5)); im[(far < 2.2) & cover, :3] = rgb(DARK); paint(im, (far < 1.4) & cover, .8, "trim" if tier < 2 else "gold", 0)
    cx, cy = w * .3 + 1, -17.5 if heavy else -17
    if tier >= 2: # the village's sign on the chest
        size = 4.2 if tier == 2 else 5.4; dx, dy = X - cx, Y - cy; r = np.hypot(dx, dy); turn = np.arctan2(dy, dx)
        shape = {"olive-rattan": abs(dy) / size + (dx / size * 1.35) ** 2 < 1, "indigo-clay": abs(dx) + abs(dy) < size * 1.15, "rust-sand": r < size * (.72 + .3 * (np.cos(turn * 8) > .2))}[village]
        im[nd.binary_dilation(shape) & cover, :3] = rgb(DARK); paint(im, shape & cover, .74 - .05 * (dx + dy), "gold" if tier == 3 else "steel", .08)
        core = {"olive-rattan": abs(dx) < .7, "indigo-clay": abs(dx) + abs(dy) < 2, "rust-sand": r < 1.8}[village]; im[shape & core & cover, :3] = rgb("#5a2a16")
    if tier == 3: # a second, patterned edge
        v = (Y - (low - 4.5)) / 2; band = cover & (abs(v) < 1); paint(im, band, .45, "cloth", 0); paint(im, band & motif(village, X, v, 3), .78, "gold", 0)
    im[..., 3][~cover] = 0
    return im

def way_x(X, Y, n, w): # the two straps of a light breastplate
    return np.minimum(abs(X - (n - 8) - (Y + 30) * .1), abs(X - (n + 9) + (Y + 30) * .1))

def on_limb(limb):
    im, a, z = limb; a, z = np.array(a, float) + PAD, np.array(z, float) + PAD; long = np.hypot(*(z - a)); d = (z - a) / long
    y, x = np.mgrid[:im.shape[0], :im.shape[1]]
    return (x + .5 - a[0]) * d[0] + (y + .5 - a[1]) * d[1], -(x + .5 - a[0]) * d[1] + (y + .5 - a[1]) * d[0], long, im[..., 3] > 0

def shoulder(village, tier, limb, heavy):
    """A guard over the top of the arm. The part keeps its size, so it moves with it."""
    if tier < 2: return None
    t, s, long, solid = on_limb(limb); im = np.zeros_like(limb[0]); reach = (6.5, 9.5)[heavy] + (tier == 3) * 1.5
    grown = nd.binary_dilation(solid, iterations=2 if heavy else 1); half = max(1, abs(s[solid & (t < reach)]).max())
    cap = grown & (t < reach - .05 * s ** 2) & (t > -7)
    light = .74 - .34 * (abs(s) / half) ** 2 - .3 * (np.floor(t + .05 * s ** 2) % 4 == 3) - .02 * t
    if village == "olive-rattan": light = light - .14 * (np.floor(s + t) % 3 == 0)
    cloth = lambda area, l, tones: put(im, area, l, tones)
    cloth(cap, light, HIDE[village])
    lip = cap & (t > reach - .05 * s ** 2 - 2); cloth(lip, .74 - .3 * (abs(s) / half) ** 2, "gold" if tier == 3 else "steel" if heavy else "trim")
    if tier == 3 or heavy:
        far = np.hypot(t + .5, s); im[(far < 2.9) & cap, :3] = rgb(DARK); cloth((far < 2) & cap, .85 - .05 * s, "gold")
    return im

def bracer(village, tier, limb, heavy):
    if tier < (1 if heavy else 2): return None
    t, s, long, solid = on_limb(limb); im = np.zeros_like(limb[0]); stop = long - 4.2
    if tier < 3: return None if not heavy and tier < 3 else _guard(im, village, tier, t, s, solid, 4 if tier == 2 else 6, stop)
    return _guard(im, village, tier, t, s, solid, 2.5 if heavy else 5, stop)

def _guard(im, village, tier, t, s, solid, start, stop):
    area = nd.binary_dilation(solid) & (t >= start) & (t <= stop); half = max(1, abs(s[area]).max())
    put(im, area, .72 - .36 * (abs(s) / half) ** 2 - .22 * (np.floor(t) % 4 == 0), HIDE[village])
    ends = area & ((t < start + 1.6) | (t > stop - 1.6)); put(im, ends, .76 - .3 * (abs(s) / half) ** 2, ("earth", "trim", "steel", "gold")[tier])
    if tier == 3: put(im, area & (abs(t - (start + stop) / 2) < 1.7) & motif(village, s + 1, (t - (start + stop) / 2) / 1.8, 3), .8, "gold")
    return im

def put(im, area, light, tones):
    ramp = np.array([rgb(v) for v in TONES.get(tones, tones)]); step = np.clip((np.broadcast_to(light, area.shape) * 6).astype(int), 0, 5)
    im[area, :3] = ramp[step][area]; im[area, 3] = 255

def fist(village, tier, limb):
    """What a Brawler fights with: wraps, bound hide, metal knuckles, a carved gauntlet."""
    t, s, long, solid = on_limb(limb); im = np.zeros_like(limb[0]); start = long - (7, 9, 10, 12)[tier]
    area = (nd.binary_dilation(solid, iterations=1 + (tier == 3)) if tier else solid) & (t > start); half = max(1, abs(s[area]).max())
    base = .72 - .3 * (abs(s) / half) ** 2
    if tier == 0: put(im, area, base - .3 * (np.floor(t + s * .4) % 3 == 0), "cream")
    else: put(im, area, base - .26 * (np.floor(t * .8 + s * .5) % 3 == 0) * (tier < 3), HIDE[village])
    if tier: put(im, area & (t < start + 1.8), base + .05, ("trim", "trim", "gold", "gold")[tier])
    if tier >= 1: # knuckles
        front = area & (t > long + (3.2 if tier < 3 else 2)); put(im, front, base + .1 - .3 * (np.floor(s) % 3 == 0), ("trim", "trim", "steel", "gold")[tier])
    if tier == 3: put(im, area & (abs(t - long + 2) < 1.8) & motif(village, s + 1, (t - long + 2) / 1.8, 3), .8, "gold")
    return im
