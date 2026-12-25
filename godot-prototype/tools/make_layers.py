"""The shared painter: cloth, sashes, chests and skirts in the colors of a village.
make_pieces.py puts everything together. Needs pillow, numpy, scipy."""
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from cut_parts import PAD, inside, rgb

SIDE = 150 # working picture; the middle of it is the waist, or the eye of a head
MID = 70
yy, xx = np.mgrid[:SIDE, :SIDE]
X, Y = xx + .5 - MID, yy + .5 - MID
rng = np.random.default_rng(7)
GRAIN = nd.gaussian_filter(rng.normal(size=(SIDE, SIDE)), .7); GRAIN /= GRAIN.std()

# Cloth and trim come only from the color card of the village (village_colors.py).
VILLAGE = "olive-rattan"
CARD = json.load(open("godot-prototype/tools/village_colors.json"))[VILLAGE]
DRIFT = nd.gaussian_filter(np.random.default_rng(3).normal(size=(SIDE, SIDE)), (5, 2.2)) > 0 # where a cloth turns warmer

def use(village):
    """Everything painted from now on wears the colors of this village."""
    global VILLAGE, CARD
    VILLAGE, CARD = village, json.load(open("godot-prototype/tools/village_colors.json"))[village]
    TONES["cloth"], TONES["trim"] = tuple(CARD["cool"]), tuple(CARD["trim"])

# Leather, wood, skin and metal are the same everywhere, dark to light.
TONES = {
    "earth": ("#1d110b", "#301c12", "#46291a", "#5d3823", "#76492d", "#8f5e3b"),
    "cloth": tuple(CARD["cool"]), "trim": tuple(CARD["trim"]),
    "cream": ("#55382a", "#80593f", "#a87c56", "#c99c70", "#dcb588", "#ebcca2"),
    "skin": ("#5a2a16", "#7f4021", "#a0562c", "#bb6d38", "#cd7f45", "#dc9155"),
    "wood": ("#2c170d", "#4a2916", "#6e3d22", "#94592f", "#bd7f43", "#d9a558"),
    "steel": ("#38323a", "#5c5459", "#807677", "#9f9592", "#c6bdb5", "#efe8dc"),
    "gold": ("#4a2f12", "#7d5520", "#ad7c33", "#d9a558", "#efc878", "#fae3a4"),
}

blank = lambda: np.zeros((SIDE, SIDE, 4), np.uint8)
def poly(points):
    return inside((SIDE, SIDE), [(x + MID - PAD, y + MID - PAD) for x, y in points])

def paint(im, area, light, tones, grain=.28):
    """Colour an area by how much light falls on it (0 to 1), in hard steps."""
    ramp = np.array([rgb(t) for t in TONES.get(tones, tones)])
    step = np.clip(np.floor(light * len(ramp) + GRAIN * grain), 0, len(ramp) - 1).astype(int)
    im[area, :3] = ramp[step][area]; im[area, 3] = 255
    if tones == "cloth": # dyed by hand: never one flat shade
        im[area & DRIFT, :3] = np.array([rgb(t) for t in CARD["warm"]])[step][area & DRIFT]
    return im

def over(low, high):
    out = low.copy(); area = high[..., 3] > 0; out[area] = high[area]
    return out

def way(points):
    """Distance to a line of points, and how far along it the nearest place is."""
    best, along, gone = np.full((SIDE, SIDE), 1e9), np.zeros((SIDE, SIDE)), 0.0
    side = np.zeros((SIDE, SIDE))
    for a, b in zip(points, points[1:]):
        a, b = np.array(a, float), np.array(b, float); long = np.hypot(*(b - a)); d = (b - a) / long
        t = np.clip((X - a[0]) * d[0] + (Y - a[1]) * d[1], 0, long)
        far = np.hypot(X - a[0] - d[0] * t, Y - a[1] - d[1] * t); near = far < best
        best[near] = far[near]; along[near] = (gone + t)[near]
        side[near] = ((X - a[0]) * -d[1] + (Y - a[1]) * d[0])[near]; gone += long
    return best, along, side

def strip(im, points, half, tones, within=None, stitch=0, light=.72):
    """A band of cloth with a dark edge below it, the way hems and sashes are drawn."""
    far, along, side = way(points)
    keep = np.ones((SIDE, SIDE), bool) if within is None else within
    dark = (far <= half + 1) & keep & (im[..., 3] > 0)
    im[dark, :3] = (im[dark, :3] * .42).astype(np.uint8)
    glow = light - .3 * side / half * np.sign(points[-1][0] - points[0][0] or 1) + .1 * np.sin(along * .9)
    if stitch: glow = glow - .3 * (np.floor(along) % stitch == 0)
    return paint(im, (far <= half) & keep, glow, tones)

# ----------------------------------------------------------------------- bodies
# near, far, neck: joints from the waist. Rows of the chest: height, left, right.
BUILDS = {
    "slim": dict(near=(-11, -18), far=(10, -17.5), neck=(1, -27), upper=15.5, fore=14.5, waist=10, hem=15, head=1,
        rows=[(-31, -1, 4), (-27, -7, 8), (-23, -11, 12), (-18, -12, 13), (-10, -10, 11), (1, -10, 10)]),
    "medium": dict(near=(-14, -20), far=(13, -19), neck=(2, -29), upper=16.5, fore=15.5, waist=12, hem=17.5, head=1,
        rows=[(-33, -1, 6), (-29, -9, 11), (-25, -14, 16), (-19, -15, 18), (-10, -12, 15), (1, -12, 13)]),
    "big": dict(near=(-17, -21), far=(17, -20), neck=(2, -31), upper=17.5, fore=16.5, waist=17, hem=23, head=1.22,
        rows=[(-35, -3, 8), (-31, -13, 15), (-26, -18, 21), (-19, -20, 23), (-9, -18, 21), (1, -17, 18)]),
}
def outline(b, grow=0.0):
    rows = BUILDS[b]["rows"]
    return poly([(l - grow, y) for y, l, r in rows] + [(r + grow, y) for y, l, r in rows[::-1]])

def across(b):
    """0 at the back edge of the body, 1 at the front, row by row."""
    ys, ls, rs = zip(*BUILDS[b]["rows"])
    l, r = np.interp(Y, ys, ls), np.interp(Y, ys, rs)
    return np.clip((X - l) / (r - l), 0, 1)

def torso(b):
    u = across(b); im = blank(); area = outline(b)
    light = .38 + .42 * np.sin(np.clip(u, 0, 1) * 2.6) - .0055 * (Y + 30)
    broad = BUILDS[b]["waist"]
    mid = broad * .28
    far, _, _ = way([(-broad * .7, -17.5), (mid - 2, -15.5), (mid, -17), (mid + 2, -15.5), (broad * .95, -18)]) # under the chest
    light -= .24 * (far < .8) + .1 * ((far < 2) & (Y > -16.5))
    light -= .16 * ((abs(X - mid - (Y + 17) * .05) < .7) & (Y > -27))
    light -= .16 * (abs(way([(-broad * .6, -28.5), (mid, -26), (broad * .8, -28.5)])[0]) < .7)
    for y in (-10.5, -5.5): light -= .1 * ((abs(Y - y) < .6) & (abs(X - mid) < broad * .55))
    return paint(im, area, light, "skin", .2)

def cloth(b, tones, area, lean=.25, base=.5):
    u = across(b)
    fold = np.sin((X + Y * lean) * .85 + GRAIN * .35) * .11 + np.sin((X - Y * .6) * .33) * .09
    light = base - .2 + .4 * np.sin(np.clip(u, 0, 1) * 2.7) + fold - .10 * ((Y > -14) & (Y < -8)) - .14 * (u < .12)
    return paint(blank(), area, light, tones)

def make_chest(b, top, tones, trim, sash, shade=0.0):
    B = BUILDS[b]; w = B["waist"]; im = torso(b); area = outline(b); n = B["neck"][0]
    if top == "vest": # a deep opening between two trimmed edges
        v = (n + 4.5, -15); left, right = (n - 5, -34), (n + 9, -33)
        gap = poly([left, v, right, (n + 9, -40), (n - 5, -40)])
        im = over(im, cloth(b, tones, area & ~gap, base=.66 + shade))
        strip(im, [left, v], 1.1, trim, area); strip(im, [v, right], 1.1, trim, area, light=.62)
        strip(im, [v, (v[0] - .5, 2)], .8, trim, area, light=.5)
    elif top == "wrap": # one side folded over the other
        left, low = (n - 7, -34), (w * .8, -6); right = (n + 10, -33)
        gap = poly([left, (n + 6, -17), right, (n + 9, -40), (n - 6, -40)])
        im = over(im, cloth(b, tones, area & ~gap, .1, .66 + shade))
        strip(im, [right, (n + 6, -17)], 1, trim, area, light=.55); strip(im, [left, (n + 6, -17), low], 1.5, trim, area)
    elif top == "sling": # bare on one shoulder
        a, z = (-w * .75, -32), (w * 1.3, -15)
        cover = poly([a, z, (w * 1.6, 3), (-w * 1.8, 3), (-w * 1.8, -25)])
        im = over(im, cloth(b, tones, area & cover, .5, .66 + shade)); strip(im, [a, z], 1.7, trim, area)
    elif top == "band":
        cover = area & (Y > -22 + X * .05) & (Y < -11 + X * .05)
        l = .62 + .16 * np.sin(Y * 1.25 + X * .12) - .25 * (across(b) < .2) - .1 * (across(b) > .85)
        im = over(im, paint(blank(), cover, l, trim)); strip(im, [(-w * 2, -11), (w * 2, -10.4)], .8, "earth", area, light=.5)
    elif top == "woven": # plaited strips, light over dark
        gap = poly([(n - 7, -40), (n - 6, -30), (n + 2, -25), (n + 9, -30), (n + 10, -40)])
        p, q = np.floor((X + Y * .45) / 4).astype(int), np.floor((Y - X * .25) / 4).astype(int)
        inner = np.minimum(((X + Y * .45) / 4) % 1, ((Y - X * .25) / 4) % 1)
        l = .26 + .16 * ((p + q) % 2) + .34 * np.sin(across(b) * 2.6) - .3 * (inner < .24)
        im = over(im, paint(blank(), area & ~gap, l, "trim", .1))
        strip(im, [(n - 7, -34), (n - 5, -29), (n + 2, -25), (n + 8, -29), (n + 10, -34)], 1.3, trim, area)
        strip(im, [(-w * 2, -6), (w * 2, -5)], 1.2, "earth", area)
    elif top == "panel": # a closed tunic with a bordered front
        gap = poly([(n - 6, -40), (n - 5, -31), (n + 2, -26), (n + 8, -31), (n + 9, -40)]); mid = w * .3
        im = over(im, cloth(b, tones, area & ~gap, .1, .66 + shade)); strip(im, [(n - 6, -34), (n - 5, -30.5), (n + 2, -25.5), (n + 8, -30.5), (n + 10, -34)], 1.2, trim, area)
        band = area & (abs(X - mid) < 4.4) & (Y > -23) & (Y < -4); im[nd.binary_dilation(band) & area, :3] = rgb("#1d110b"); paint(im, band, .60 - .05 * (X - mid), trim, .1)
        paint(im, band & (abs(X - mid) + abs((Y + 1) % 7 - 3.5) < 2.8), .3, tones, 0)
    elif top == "cross": # two leather straps and a ring
        for a, z in (((-w * .8, -32), (w * 1.1, -5)), ((w * .95, -32), (-w * .9, -5))): strip(im, [a, z], 1.9, "earth", area, 4, .6)
        far = np.hypot(X - w * .12, Y + 18.6); im[(far < 4.2) & area, :3] = rgb("#1d110b"); paint(im, far < 3.3, .78 - .06 * (Y + 18), "gold", .1); im[far < 1.4, :3] = rgb("#46291a")
    elif top == "sun": # a wrapped cloth with the sun on it
        cover = area & (Y > -24 + X * .08); im = over(im, cloth(b, tones, cover, .2, .66 + shade)); strip(im, [(-w * 2, -24 - w * .16), (w * 2, -24 + w * .16)], 1.4, trim, area)
        dx, dy = X - w * .3, Y + 14; r = np.hypot(dx, dy); paint(im, cover & (r < 3.4 + 1.8 * (np.cos(np.arctan2(dy, dx) * 8) > .2)), .72 - .04 * (dx + dy), trim, .05); im[cover & (r < 1.4), :3] = rgb("#5a2a16")
    elif top == "strap":
        strip(im, [(-w * .8, -32), (w * 1.05, -4)], 2, "earth", area, 4, .6)
    if top != "strap" and top != "band" and b == "big": pass
    strip(im, [(-w * 2, -2), (w * 2, -2)], 2.4, sash, area)
    return im

def beads(im, b, kind):
    B = BUILDS[b]; n, w = B["neck"][0], B["waist"]
    line = [(n - 7, -30), (n - 3, -24.5), (n + 3, -22.5), (n + 8, -25), (n + 10, -30)]
    far, along, side = way(line); area = im[..., 3] > 0
    if kind == "beads":
        centre = (along % 5) - 2.5
        ball = np.hypot(centre, far) <= 2.3
        im[(np.hypot(centre, far) <= 3.1) & area, :3] = rgb("#241009")
        paint(im, ball & area, .68 - (Y - np.interp(X, *zip(*line))) * .1 - centre * .05, "trim")
    else: # a fringe of dry leaves
        for reach, base, shift in ((8.5, .5, 1.6), (4.5, .72, 0)):
            tooth = abs(((along + shift) % 3.2) / 3.2 - .5) * 2 # 0 in the middle of a leaf
            leaf = (side > -1.5) & (side < reach - tooth * 2.6) & (far < 10)
            edge = (side > -1.5) & (side < reach - tooth * 2.6 + 1.2) & (far < 11) & area
            im[edge, :3] = rgb("#2c170d")
            paint(im, leaf & area, base + .12 - tooth * .3 - .02 * side, "trim", .08)
        strip(im, line, 1.1, "earth", area, light=.6)
    return im

def make_skirt(b, cut, tones, trim, sash, knot, shade=0.0, sign=None, front=None, buckle=None):
    B = BUILDS[b]; w, h = B["waist"], B["hem"]; im = blank()
    long = {"short": 21, "long": 26, "points": 24, "robe": 34}[cut]
    hem = lambda x: long - 2.6 * (abs(x) / h) ** 2 * 1.5 + {"short": 0, "robe": .5 * np.sin(x * .6), "long": .6 * np.sin(x * .5), "points": 3 * np.cos(x / h * 4.7)}[cut]
    edge = [(-w - 1, -5), (-w - 1, 1), (-w - 3.5, 8)] + [(x, hem(x)) for x in np.linspace(-h, h, 17)] + [(w + 3.5, 8), (w + 1, 1), (w + 1, -5)]
    area = poly(edge)
    f = np.clip((Y + 9) / (long + 9), .2, 1.1); u = X / f / h # folds run out from the waist
    fold = u * 7.2 + .5 * np.sin(u * 4)
    light = .69 + shade + .17 * np.sin(fold * 1.0) + .13 * np.sin(fold * 2.3 + 1) + .11 * u - .12 * (Y < 6) - .16 * (abs(u) > .86)
    paint(im, area, light, tones)
    for x in ((-.42, .12, .58) if b != "big" else (-.55, -.2, .16, .6)): # deep folds
        im[area & (abs(u - x) * h * f < .55) & (Y > 6 + 6 * abs(x)), :3] = rgb(TONES[tones][0])
    line = [(x, hem(x) - 2) for x in np.linspace(-h - 2, h + 2, 19)]
    if cut == "points":
        far, along, side = way(line)
        strip(im, line, 1.4, trim, area, light=.6)
    else:
        strip(im, line, 2, trim, area, light=.66)
        for x in (-.42, .12, .58): im[area & (abs(u - x) * h * f < .55) & (Y > 6), :3] = (im[area & (abs(u - x) * h * f < .55) & (Y > 6), :3] * .6).astype(np.uint8)
    if sign: # the village's pattern above the hem
        line = [(x, hem(x) - 4.6) for x in np.linspace(-h - 2, h + 2, 19)]; far, along, side = way(line)
        band = area & (far <= 2.2) & (Y > 4); paint(im, band & sign(along, -side / 2.2), .62 - .1 * u, trim, .1)
    if front: # a cloth hanging down before the skirt
        mid = w * .28; low = long + (1 if front == "panel" else 3); half = (4.2 if front == "panel" else 5.2) + (Y + 2) * .10
        flap = (abs(X - mid - (Y * .05)) <= half) & (Y > -1) & (Y < low - (0 if front == "panel" else abs(X - mid) * .35))
        im[nd.binary_dilation(flap) & (Y < low + 1), :] = (*rgb("#1d110b"), 255); dx = X - mid - Y * .05
        if front == "panel": # framed squares
            paint(im, flap, .66 - .04 * dx, trim, .1); inner = flap & (abs(dx) < half - 1.5) & (Y < low - 1.6); paint(im, inner, .5 + shade - .03 * dx, tones, .1)
            paint(im, inner & (abs(abs(dx) + abs((Y - 1) % 8 - 4) - 2.4) < .8), .7, trim, 0)
        else: # long and light, the sun at its end
            paint(im, flap, .70 + .12 * np.sin(dx * 1.3 + Y * .05) - .03 * dx - .006 * Y, trim, .1); r = np.hypot(dx, Y - low + 6.5)
            paint(im, flap & (r < 2 + 1.5 * (np.cos(np.arctan2(Y - low + 6.5, dx) * 8) > .2)), .5, tones, 0); paint(im, flap & (abs(Y - low + 11.5) < .6), .5, tones, 0)
    # Sash, knot and its loose ends.
    strip(im, [(-w - 3, -1), (0, 0), (w + 3, -1.5)], 2.6, sash, area)
    at = w * .28
    if buckle:
        r = np.maximum(abs(X - at), abs(Y)) if buckle == "square" else np.hypot(X - at, Y)
        im[(r <= 4.6) & area, :3] = rgb("#1d110b"); paint(im, r <= 3.7, .82 - .06 * (X - at + Y), "gold", .05); im[r <= 1.6, :3] = rgb("#46291a")
        return im
    for dx, length, lean in {"two": ((-2, 19, -1.5), (3, 15, 3)), "one": ((0, 21, .5),), "side": ((w * .45, 14, 3), (w * .45 - 4, 11, 0))}[knot]:
        a = (at + dx, 2); z = (at + dx + lean, 2 + length * (.85 if cut == "short" else 1))
        far, along, side = way([a, z]); wide = 1.7 + along / length * .6
        tail = (far <= wide) & (along > 0) & (Y < z[1])
        im[(far <= wide + 1) & (Y < z[1] + 1) & area, :3] = rgb("#1d110b")
        paint(im, tail, .8 - .14 * side - .22 * (along < 3) - .3 * (abs(side + .2) < .5) * (along > 6), sash)
    knob = at + (w * .45 - 2 if knot == "side" else 0)
    far = np.hypot((X - knob) / 1.15, Y)
    im[(far <= 4) & area, :3] = rgb("#1d110b"); paint(im, far <= 3.1, .86 - .1 * (Y + 1) - .06 * (X - knob), sash)
    return im

def twice(im):
    """Double the pixels but keep slanted edges smooth."""
    v = np.pad(im, ((1, 1), (1, 1), (0, 0))); same = lambda a, b: (a == b).all(-1)
    m, t, l, r, d = v[1:-1, 1:-1], v[:-2, 1:-1], v[1:-1, :-2], v[1:-1, 2:], v[2:, 1:-1]
    out = im.repeat(2, 0).repeat(2, 1)
    for (y, x), one, two, no, non in (((0, 0), t, l, r, d), ((0, 1), t, r, l, d), ((1, 0), d, l, r, t), ((1, 1), d, r, l, t)):
        pick = same(one, two) & ~same(one, no) & ~same(two, non)
        out[y::2, x::2][pick] = one[pick]
    return out

def larger(part, by):
    """A bigger picture made of more pixels, not of bigger ones."""
    im, a, z = part; fine = twice(twice(im)); h, w = im.shape[:2]
    rows, cols = (np.minimum(((np.arange(int(n * by)) + .5) / by * 4).astype(int), n * 4 - 1) for n in (h, w))
    move = lambda q: tuple((v + PAD) * by - PAD for v in q)
    a2 = move(a)
    return fine[rows][:, cols], a2, (a2[0] + z[0] - a[0], a2[1] + z[1] - a[1])

def leaves(im, area, top, rows, wide):
    """Rows of long dry leaves, fanning out from a point above; the lowest row first."""
    far, turn = np.hypot(X - top[0], Y - top[1]), np.arctan2(X - top[0], Y - top[1])
    for k, r in enumerate(rows):
        n = max(8, round(2 * np.pi * r / wide)); u = (turn / (2 * np.pi) * n + (k % 2) * .5) % 1 - .5 # -.5 to .5 across one leaf
        tip = r - 7.5 * (abs(u) * 2) ** 1.6; row = area & (far < tip) & (far > r - 13)
        im[nd.binary_dilation(row) & area & ~row] = (*rgb("#2c170d"), 255)
        paint(im, row, .74 - .05 * (r - far) * .55 - .24 * (abs(u) > .38) - .16 * (abs(u) < .07) + .10 * u + .004 * X, "trim", .08)

def mantle(b, village):
    """Over the shoulder and the upper chest."""
    B = BUILDS[b]; im = blank(); sx, sy = B["near"]; n = B["neck"][0]; far = np.hypot((X - sx) / 1.0, (Y - sy - 1) / 1.15)
    area = poly([(n - 7, -36), (n + 6, -33), (B["far"][0] + 3, -26), (B["far"][0] + 1, -19), (n, -16), (sx + 6, -13), (sx - 7, -9), (sx - 8, -20), (sx - 3, -29)]) | (far < 8.5)
    area &= ~poly([(n - 4, -40), (n - 3, -31), (n + 3, -27.5), (n + 9, -31), (n + 9, -40)])
    if village == "olive-rattan": # rows of leaves
        leaves(im, area, (n - 1, -44), np.arange(38, 9, -6.2), 4.6)
        im[..., 3][area] = 255; gap = area & (im[..., :3].sum(-1) == 0); im[gap, :3] = rgb("#4a2f16")
        return im
    paint(im, area, .60 + .13 * np.sin((X * .5 - Y) * .75) + .012 * (X + 5) - .012 * (Y + 22), "cloth" if village != "rust-sand" else "cloth", .2)
    deep = nd.distance_transform_edt(area); rim = area & (deep <= 2.4) & (Y > sy - 4); im[area & (deep > 2.4) & (deep < 3.5) & (Y > sy - 4), :3] = rgb("#1d110b"); paint(im, rim, .70 - .2 * (np.floor(X) % 4 == 0) * (village == "indigo-clay"), "trim", .1)
    neckline = area & nd.binary_dilation(poly([(n - 4, -40), (n - 3, -31), (n + 3, -27.5), (n + 9, -31), (n + 9, -40)]), iterations=2); paint(im, neckline, .72, "trim", .1)
    return im

def cape(b, village):
    """Hangs behind the back."""
    B = BUILDS[b]; im = blank(); w = B["waist"]; sx, sy = B["near"]
    area = poly([(-2, -31), (sx - 2, sy - 7), (sx - 6, sy + 6), (-w - 9, 2), (-w - 12, 20), (-w - 4, 22.5), (-w + 4, 21), (2, 23), (4, -10)])
    light = .52 + .17 * np.sin((X + Y * .28) * .8) + .012 * (X + 20) - .004 * Y
    if village == "olive-rattan":
        leaves(im, area, (2, -60), np.arange(86, 20, -7), 4.8)
        gap = area & (im[..., 3] == 0); paint(im, gap, .2, "trim"); return im
    paint(im, area, light, "cloth", .2); deep = nd.distance_transform_edt(area)
    edge = area & (Y > 14) & (deep <= 2.6); im[area & (Y > 13) & (deep > 2.6) & (deep < 3.7), :3] = rgb("#1d110b"); paint(im, edge, .66, "trim", .1)
    return im
