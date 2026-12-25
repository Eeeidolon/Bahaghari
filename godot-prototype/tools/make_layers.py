"""New mandirigmas from layers: faces, hair, beards, bodies, clothes and weapons.
Faces, hair and arms come from the existing fighters; clothes and new weapons are
painted with the colours, light and pixel size of the same art.
Needs pillow, numpy, scipy. Run from the repository root:
    python3 godot-prototype/tools/make_layers.py [seed]"""
from functools import lru_cache
import json, random, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import cut_parts as c
import village_colors
from cut_parts import MORE, PAD, inside, lum, rgb

OUT = "godot-prototype/art/"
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

# Leather, wood, skin and metal are the same everywhere, dark to light.
TONES = {
    "earth": ("#1d110b", "#301c12", "#46291a", "#5d3823", "#76492d", "#8f5e3b"),
    "olive": tuple(CARD["cool"]), "tan": tuple(CARD["trim"]),
    "cream": ("#55382a", "#80593f", "#a87c56", "#c99c70", "#dcb588", "#ebcca2"),
    "skin": ("#5a2a16", "#7f4021", "#a0562c", "#bb6d38", "#cd7f45", "#dc9155"),
    "wood": ("#2c170d", "#4a2916", "#6e3d22", "#94592f", "#bd7f43", "#d9a558"),
    "steel": ("#38323a", "#5c5459", "#807677", "#9f9592", "#c6bdb5", "#efe8dc"),
    "gold": ("#4a2f12", "#7d5520", "#ad7c33", "#d9a558", "#efc878", "#fae3a4"),
}
HAIR = {"brown": None, "umber": ("#120b0a", "#251614", "#3b2420", "#50332c", "#664339"), "black": ("#0d0a0c", "#1a1417", "#2a2125", "#3a2f33", "#4c4044"), "grey": ("#2b2627", "#544b4b", "#7d7171", "#a39695", "#c9beb9"),
        "chestnut": ("#170b08", "#351a12", "#54291b", "#743c27", "#95543a")}

blank = lambda: np.zeros((SIDE, SIDE, 4), np.uint8)
def poly(points):
    return inside((SIDE, SIDE), [(x + MID - PAD, y + MID - PAD) for x, y in points])

def paint(im, area, light, tones, grain=.28):
    """Colour an area by how much light falls on it (0 to 1), in hard steps."""
    ramp = np.array([rgb(t) for t in TONES.get(tones, tones)])
    step = np.clip(np.floor(light * len(ramp) + GRAIN * grain), 0, len(ramp) - 1).astype(int)
    im[area, :3] = ramp[step][area]; im[area, 3] = 255
    if tones == "olive": # dyed by hand: never one flat shade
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

# ------------------------------------------------------------------------ heads
OLD_EYE = {"olive-rattan-blade-a": ((41, 17, 6, 4), (43, 49, 28), 37)}
def is_skin(im):
    r, b = im[..., 0].astype(int), im[..., 2].astype(int)
    return (r - b > 62) & (im[..., 3] > 0)

@lru_cache(None)
def head(who):
    """A whole head with its eye in the middle, and where its mouth is."""
    if who in OLD_EYE: im, eye, mouth, jaw = c.FIRST[who][0]()["head_calm"][0], *OLD_EYE[who]
    else: im, eye, mouth, jaw = c.other(who, MORE[who])[0]["head_calm"][0], MORE[who]["eye"], MORE[who]["mouth"], MORE[who]["jaw"][0]
    out = blank(); dx, dy = MID - PAD - eye[0], MID - PAD - eye[1]
    h, w = im.shape[:2]; sx, sy = max(0, -dx), max(0, -dy)
    w2, h2 = min(w - sx, SIDE - max(dx, 0)), min(h - sy, SIDE - max(dy, 0))
    out[max(dy, 0):max(dy, 0) + h2, max(dx, 0):max(dx, 0) + w2] = im[sy:sy + h2, sx:sx + w2]
    return out, eye[2:], (mouth[0] - eye[0], mouth[1] - eye[0], mouth[2] - eye[1]), jaw - eye[0]

FRONT = [(-4, 1), (-3, -1), (-1, -2), (3, -2), (9, -2), (14, -2), (14, 24), (-4, 24)]
OLIVE = "olive-rattan-"
FACES = {k: OLIVE + v for k, v in {"broad": "blade-b", "young": "skirmisher-a", "soft": "spear-b", "strong": "heavy-b", "wise": "brawler-a", "stern": "brawler-b",
    "calm": "staff-b", "bright": "archer-a", "keen": "shield-a", "sharp": "blade-a"}.items()}
# Who wore it, and whether its shaved sides belong to it.
HAIRS = {k: (OLIVE + v, s) for k, (v, s) in {"curls": ("blade-b", 0), "wild": ("skirmisher-a", 0), "tied": ("spear-b", 0), "bun": ("archer-a", 0), "cloud": ("brawler-a", 0),
    "crest": ("brawler-b", 1), "tail": ("shield-a", 0), "knot": ("heavy-a", 0), "swept": ("blade-a", 0), "braid": ("javelin-a", 0), "topknot": ("archer-b", 0), "crown": ("heavy-b", 0), "bald": ("shield-b", 1)}.items()}
BEARDS = {"short": "indigo-clay-shield-a", "long": OLIVE + "heavy-a", "point": OLIVE + "blade-a"}

def clean(im, dark=26):
    """Drop the old outline and specks; the new outline is added when packing."""
    solid = im[..., 3] > 0
    for _ in range(2): solid &= ~(nd.binary_dilation(~solid) & (lum(im) < dark))
    zones, n = nd.label(solid, np.ones((3, 3)))
    if n > 1:
        sizes = nd.sum(solid, zones, range(1, n + 1)); solid &= np.isin(zones, 1 + np.nonzero(sizes >= 6)[0])
    im = im.copy(); im[~solid] = 0
    return im

def recolour(im, tones, area=None):
    if not tones: return im
    area = im[..., 3] > 0 if area is None else area
    ramp = np.array([rgb(t) for t in tones]); level = lum(im)
    low, high = np.percentile(level[area], (4, 97)) if area.any() else (0, 1)
    step = np.clip((level - low) / (high - low) * len(ramp), 0, len(ramp) - 1).astype(int)
    im = im.copy(); im[area, :3] = ramp[step][area]
    return im

@lru_cache(None)
def skull():
    im = clean(head("indigo-clay-brawler-b")[0], 40)
    solid = im[..., 3] > 0
    c.nearest(im, solid & (Y < 1) & (X > -6) & (lum(im) < 95), solid & (lum(im) > 110)) # no brow
    im[(X > -4) & (Y > -1)] = 0
    return im

def make_head(face, hair, colour, beard=None, band=None, ring=None, hat=False):
    front, eye, mouth, jaw = head(FACES[face])
    im = skull().copy()
    if hair:
        who, shaved = HAIRS[hair]; worn = head(who)[0]
        im[(worn[..., 3] == 0) & ((X < -4) | (Y < -2))] = 0
    part = clean(front.copy(), 14); part[~poly(FRONT)] = 0
    part[(Y < 0) & (X > 6.5) & ~is_skin(part)] = 0 # a lock of its old hair
    for _ in range(2): # the old outline in front of the brow
        there = part[..., 3] > 0
        part[there & nd.binary_dilation(~there) & (X > 6.5) & (Y < 5) & (lum(part) < 45)] = 0
    if face == "sharp": part[(Y > 11.5) & (lum(part) < 70)] = 0
    im = over(im, part)
    if hair:
        ear = poly([(-12.5, 0), (-7, 0), (-7, 10), (-12.5, 12)])
        locks = worn.copy(); locks[(poly(FRONT) & ~((Y < (-3 if hair == 'topknot' else 1)) & (X > 6.5) & ~is_skin(worn))) | ear | ((Y > 5) & (X > -8))] = 0
        gold = is_skin(locks) & (lum(locks) > 120)
        bare = is_skin(locks); bits, n = nd.label(bare, np.ones((3, 3)))
        if n: bare &= nd.sum(bare, bits, range(n + 1))[bits] >= 15 # lone warm pixels are light on the hair
        if not shaved: locks[bare & ~(gold & (X < -9))] = 0
        locks = clean(locks, 12)
        tint = HAIR[colour]
        im = over(im, recolour(locks, tint, (locks[..., 3] > 0) & ~bare))
    if beard:
        whose = head(BEARDS[beard])[0].copy()
        whose[(Y < 6) & (X > -3) | (Y < 3) | (X < -9) | is_skin(whose)] = 0
        whose = clean(whose, 14)
        soft = nd.uniform_filter(whose.astype(float), (3, 2, 1)); full = nd.uniform_filter((whose[..., 3] > 0).astype(float), (3, 2))
        kept = whose[..., 3] > 0; whose[kept, :3] = (soft[..., :3] / np.maximum(full, .1)[..., None])[kept].clip(0, 255)
        im = over(im, recolour(whose, HAIR[colour]))
    if band: # follows the skull round the brow
        solid = im[..., 3] > 0
        im = strip(im, [(-19, 1), (-12, -3), (-2, -6), (12, -6.5)], 1.7, band, solid, light=.75)
    if hat: # the brim is woven, the hair stands out above it
        whose = head(OLIVE + "javelin-b")[0].copy()
        whose[(Y > .5) | (Y < -9) | (lum(whose) < 85)] = 0
        im[(Y < -8) & (X > 8.5)] = 0
        im = over(im, clean(whose, 14))
    if ring:
        far = np.hypot(X + 10, Y - 10.5)
        paint(im, (far <= 3) & (far > 1.4), .7 - Y * 0 - (Y - 10.5) * .08, "gold")
        im[far <= 1.4] = (20, 10, 8, 255)
    solid = im[..., 3] > 0 # nothing may show through a head
    gaps = nd.binary_fill_holes(solid) & ~solid
    if gaps.any(): c.nearest(im, gaps, solid & (lum(im) < 120) if hair else solid)
    lids = c.lids((MID - PAD, MID - PAD, *eye))
    o = MID - PAD
    # Under a beard the mouth opens between the hairs.
    out = c.faces(im, mouth[2] + o, max(jaw, -4) + o, (mouth[0] + o, mouth[1] + o), lids)
    for v in out.values(): v[:, MID + 13:] = im[:, MID + 13:]
    return out

# ----------------------------------------------------------------------- bodies
# near, far, neck: joints from the waist. Rows of the chest: height, left, right.
BUILDS = {
    "slim": dict(near=(-11, -18), far=(10, -17.5), neck=(1, -27), upper=15.5, fore=14.5, waist=10, hem=17, head=1,
        rows=[(-31, -1, 4), (-27, -7, 8), (-23, -11, 12), (-18, -12, 13), (-10, -10, 11), (1, -10, 10)], arm=("rust-sand-shield-b", OLIVE + "spear-a"), leg=OLIVE + "skirmisher-a"),
    "medium": dict(near=(-14, -20), far=(13, -19), neck=(2, -29), upper=16.5, fore=15.5, waist=12, hem=20, head=1,
        rows=[(-33, -1, 6), (-29, -9, 11), (-25, -14, 16), (-19, -15, 18), (-10, -12, 15), (1, -12, 13)], arm=(OLIVE + "blade-b", OLIVE + "blade-b"), leg=OLIVE + "blade-b"),
    "big": dict(near=(-17, -21), far=(17, -20), neck=(2, -31), upper=17.5, fore=16.5, waist=17, hem=25, head=1.22,
        rows=[(-35, -3, 8), (-31, -13, 15), (-26, -18, 21), (-19, -20, 23), (-9, -18, 21), (1, -17, 18)], arm=("rust-sand-heavy-a", "rust-sand-heavy-a"), leg=OLIVE + "shield-b"),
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
        im = over(im, paint(blank(), area & ~gap, l, "tan", .1))
        strip(im, [(n - 7, -34), (n - 5, -29), (n + 2, -25), (n + 8, -29), (n + 10, -34)], 1.3, trim, area)
        strip(im, [(-w * 2, -6), (w * 2, -5)], 1.2, "earth", area)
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
        paint(im, ball & area, .68 - (Y - np.interp(X, *zip(*line))) * .1 - centre * .05, "tan")
    else: # a fringe of dry leaves
        for reach, base, shift in ((8.5, .5, 1.6), (4.5, .72, 0)):
            tooth = abs(((along + shift) % 3.2) / 3.2 - .5) * 2 # 0 in the middle of a leaf
            leaf = (side > -1.5) & (side < reach - tooth * 2.6) & (far < 10)
            edge = (side > -1.5) & (side < reach - tooth * 2.6 + 1.2) & (far < 11) & area
            im[edge, :3] = rgb("#2c170d")
            paint(im, leaf & area, base + .12 - tooth * .3 - .02 * side, "tan", .08)
        strip(im, line, 1.1, "earth", area, light=.6)
    return im

def make_skirt(b, cut, tones, trim, sash, knot, shade=0.0):
    B = BUILDS[b]; w, h = B["waist"], B["hem"]; im = blank()
    long = {"short": 21, "long": 26, "points": 24}[cut]
    hem = lambda x: long - 2.6 * (abs(x) / h) ** 2 * 1.5 + {"short": 0, "long": .6 * np.sin(x * .5), "points": 3 * np.cos(x / h * 4.7)}[cut]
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
    # Sash, knot and its loose ends.
    strip(im, [(-w - 3, -1), (0, 0), (w + 3, -1.5)], 2.6, sash, area)
    at = w * .28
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

# ------------------------------------------------------------------- arms, legs
@lru_cache(None)
def limbs(who):
    """Arms and legs in the skin of the faces, whatever village they came from."""
    parts = c.other(who, MORE[who])[0]
    for k in ("near_upper", "near_fore", "shin", "foot"):
        im = parts[k][0].copy(); area = is_skin(im) & (lum(im) > 95) & (lum(im) < 158)
        if area.sum() < 20: continue
        shift = np.array(rgb("#c1763f")) / np.median(im[area][:, :3], 0); every = is_skin(im)
        im[every, :3] = (im[every, :3] * shift).clip(0, 255).astype(np.uint8); parts[k] = im, *parts[k][1:]
    return parts

def bound(limb, start, stop, tones, fat=1.0, only_skin=False):
    """A wrap wound round an arm or leg, and bare skin where the old one was."""
    im, a, z = limb; im = im.copy()
    a, z = np.array(a, float) + PAD, np.array(z, float) + PAD
    d = (z - a) / np.hypot(*(z - a)); y, x = np.mgrid[:im.shape[0], :im.shape[1]]
    t = (x + .5 - a[0]) * d[0] + (y + .5 - a[1]) * d[1]; s = -(x + .5 - a[0]) * d[1] + (y + .5 - a[1]) * d[0]
    solid = im[..., 3] > 0
    old = solid & (~is_skin(im) | (lum(im) > 158)) & (lum(im) > 30) & (t < np.hypot(*(z - a)) - 2) | solid & (t < 5) & (lum(im) < 60)
    c.nearest(im, old, solid & is_skin(im) & (lum(im) > 100))
    # Skin turns away from the light at both edges.
    if tones:
        area = (t >= start) & (t <= stop) & solid
        area = nd.binary_dilation(area) & (t >= start) & (t <= stop) if fat > 1 else area
        half = max(1, abs(s[area]).max()) if area.any() else 1
        ramp = np.array([rgb(v) for v in TONES[tones]])
        light = .74 - .38 * (abs(s) / half) ** 2 - .3 * (np.floor(t - start) % 3 == 2) + .08 * np.sign(d[1]) * -s / half
        step = np.clip((light * 6).astype(int), 0, 5); im[area, :3] = ramp[step][area]; im[area, 3] = 255
        ends = solid & (((t > start - 1) & (t < start)) | ((t > stop) & (t < stop + 1)))
        im[ends, :3] = (im[ends, :3] * .4).astype(np.uint8)
    return im, limb[1], limb[2]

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

def make_thigh(b):
    half = {"slim": 6, "medium": 7, "big": 8}[b]; im = np.zeros((48, 40, 4), np.uint8)
    y, x = np.mgrid[:48, :40]; cx, top = 20, 14
    t = np.clip(y + .5 - top, 0, 19); wide = half - t / 19 * 1.2
    area = np.hypot(x + .5 - cx, y + .5 - top - t) <= wide
    light = .30 + .02 * t + .25 * np.sin((x + .5 - cx) / half * 1.2 + .9)
    step = np.clip(np.floor(light * 6 + GRAIN[:48, :40] * .15), 0, 5).astype(int)
    im[area, :3] = np.array([rgb(v) for v in TONES["skin"]])[step][area]; im[area, 3] = 255
    return im, (cx - PAD, top - PAD), (cx - PAD, top + 19 - PAD)

# --------------------------------------------------------------------- weapons
STEEL = {
    # outline from the guard (0, 0) to the point, spine above, edge below
    "leaf": ([(0, -2.5), (8, -3.5), (17, -5.5), (24, -6), (29, -3.5), (33, 1), (25, 4), (15, 4.5), (7, 3), (0, 2.5)], 33, 1),
    "straight": ([(0, -2.5), (12, -3), (24, -3.5), (31, -4), (36, .5), (28, 3.5), (12, 3), (0, 2.5)], 35, 0),
    "crescent": ([(0, -2.5), (9, -2), (18, -4), (26, -9), (30, -13), (30, -6), (26, 0), (18, 4), (8, 4), (0, 2.5)], 29, -9),
}
def make_blade(shape, grip, two):
    points, tip, rise = STEEL[shape]; size = 1 if two else .82
    pts = [(x * size, y * size) for x, y in points]
    im = blank(); area = poly(pts); deep = nd.distance_transform_edt(area)
    under = nd.distance_transform_edt(~(~area & ((Y > 0) | (X > tip * size - 1))))
    light = .50 - .02 * Y + .05 * np.sin(X * .5) + .42 * (under < 2.1) - .2 * ((under > 2.4) & (under < 3.4))
    paint(im, area, light, "steel", .15)
    long = 25 if two else 19
    hold = (X <= 0) & (X >= -long) & (abs(Y) <= 2.5)
    paint(im, hold, .62 - .17 * Y - .3 * (np.floor(-X) % 4 == 0), grip, .1)
    paint(im, (abs(X + .5) <= 1.5) & (abs(Y) <= 5.4), .75 - .06 * Y, "gold", .1)
    paint(im, (abs(X + long) <= 1.7) & (abs(Y) <= 3.4), .75 - .1 * Y, "gold", .1)
    hand = -7.5 if two else -9.5
    o = MID - PAD
    return (im, (hand + o, .5 + o), (tip * size + o, rise * size + o)), float(np.hypot(tip * size - hand, rise * size))

def make_shield(kind):
    im = blank(); rx, ry = {"spiral": (18, 21), "star": (15, 23)}[kind]
    r = np.hypot(X / rx, Y / ry); turn = np.arctan2(Y / ry, X / rx)
    face = r <= 1
    if kind == "spiral": light = .52 + .2 * np.sin((r * 5.2 + turn / (2 * np.pi)) * 2 * np.pi) + .12 * np.sin(turn * 22) # coiled and stitched
    else:
        light = .50 + .13 * np.sin(X * 1.5) - .06 * (np.floor(X / 5) % 2) # planks
    paint(im, face, light - .16 * (X / rx) - .12 * (Y / ry) + .04, "tan" if kind == "spiral" else "wood", .2)
    if kind == "star": # a diamond painted on it
        gem = abs(X) / 9 + abs(Y) / 15
        im[(gem < 1.12) & face, :3] = rgb("#2c170d"); paint(im, gem < 1, .66 - .03 * Y - .02 * X, "tan", .2)
        im[(gem < .6), :3] = rgb("#2c170d"); paint(im, gem < .5, .6 - .03 * Y, "olive", .2)
    rim = face & (r > .84); im[(r > .79) & (r <= .84), :3] = rgb("#2c170d")
    paint(im, rim, .72 - .22 * X / rx - .16 * Y / ry - .25 * (np.floor(turn * 7) % 3 == 0), "wood", .15)
    if kind == "spiral":
        im[np.hypot(X, Y) < 5, :3] = rgb("#2c170d"); paint(im, np.hypot(X, Y) < 4, .72 - .07 * (X + Y), "wood", .1)
    o = MID - PAD
    return (im, (o, o), (o, o - 20)), {"shield": float(rx), "carry": max(0, ry - 22)}

def make_axe(shape, wrap):
    whole = limbs(OLIVE + "heavy-a")["weapon"]; im, a, z = whole
    im = im.copy(); axis = int(a[0]) + PAD; top = int(z[1]) + PAD
    out = blank(); ox, oy = MID - 25, 40 # shaft runs up from its foot
    body = c.MORE[OLIVE + "heavy-a"]
    foot = int(a[1]) + PAD; pole = im[foot - 45:foot + 1, axis - 5:axis + 6]
    long = foot - top
    for k in range(long - 2):
        out[oy + long - k, ox - 5:ox + 6] = pole[45 - k % 40]
    x, y = xx + .5 - ox, yy + .5 - oy
    head = {"moon": [(3, 3), (10, 2), (17, -3), (22, 4), (23, 13), (20, 21), (15, 25), (15, 18), (10, 13), (3, 13)],
            "wedge": [(3, 2), (12, 1), (21, -2), (22, 9), (21, 20), (12, 14), (3, 13)]}[shape]
    area = inside(out.shape, [(px + ox - PAD, py + oy - PAD) for px, py in head])
    rim = nd.distance_transform_edt(~(~area & (x > 12)))
    paint(out, area, .5 - .012 * y + .36 * (rim < 3) - .2 * ((rim >= 3) & (rim < 4)) + .05 * np.sin(x), "steel", .15)
    paint(out, (abs(x) <= 4.4) & (y > 1) & (y < 15), .5 - .05 * x - .3 * ((y > 7) & (y < 8)), "steel", .15) # the socket
    paint(out, (abs(x) <= 3.4) & (y >= 15) & (y < 25), .6 - .06 * x - .3 * (np.floor(y) % 3 == 0), wrap, .1)
    return (out, (ox - PAD + .5, oy + long - PAD), (ox - PAD + .5, oy - PAD)), {"tip": float(long - 10), "edge": 22.0}

# --------------------------------------------------------------------- recipes
CLASSES = { # chance of each build, and the tops that leave the arms free
    "heavy": dict(slim=0, medium=0, big=1), "shield": dict(slim=2, medium=5, big=3), "brawler": dict(slim=0, medium=6, big=4),
    "blade": dict(slim=3, medium=7, big=0), "javelin": dict(slim=3, medium=7, big=0), "staff": dict(slim=7, medium=3, big=0),
    "spear": dict(slim=7, medium=3, big=0), "archer": dict(slim=7, medium=3, big=0), "skirmisher": dict(slim=7, medium=3, big=0)}
# Heavy Fighters stand out by their size. Everyone else is nearly as tall as the next.
TALL = {"heavy": 1.17, "shield": 1.03, "brawler": 1.02, "blade": 1.01, "javelin": 1.0, "spear": 1.0, "staff": .99, "archer": .99, "skirmisher": .98}
WOMEN, MEN = ("soft", "strong", "calm", "bright", "keen", "wise"), ("broad", "young", "stern", "sharp")
HERS, HIS = ("curls", "tied", "bun", "cloud", "crest", "tail", "braid"), ("curls", "wild", "cloud", "crest", "tail", "knot", "swept", "topknot", None)

def recipe(r, style, build=None):
    build = build or r.choices(*zip(*CLASSES[style].items()))[0]
    woman = r.random() < .5
    old = r.random() < .22
    face = r.choice(WOMEN if woman else MEN)
    hair = r.choice(HERS if woman else HIS)
    colour = "grey" if old else r.choice(("brown", "brown", "black", "chestnut"))
    beard = None if woman or face == "young" or r.random() < .45 else r.choice(("short", "long") if (old or build == "big") and style != "archer" else ("short", "point"))
    if hair is None and not beard: beard = "short"
    tones, trim = "olive", "tan" # everyone wears the village's own colors; brown is for leather
    top = r.choice(("vest", "wrap", "sling", "band" if woman else "strap", "woven" if style in ("shield", "heavy") else "vest"))
    q = dict(style=style, build=build, tall=round(TALL[style] + (r.uniform(-.02, .04) if style == "heavy" else r.choice((-.045, 0, .05)) + r.uniform(-.008, .008)), 3), face=face, hair=hair, colour=colour, beard=beard, band=trim if hair not in ("tail", "crest", "topknot") and r.random() < .3 else None,
        hat=False, ring=woman and r.random() < .7, top=top, tones=tones, trim=trim, sash=trim, shade=round(r.uniform(-.04, .04), 3), neck=r.choice((None, None, "beads", "leaves")),
        skirt=r.choice(("short", "long", "points")), skirt_tones=tones, knot=r.choice(("two", "one", "side")),
        cuff=r.choice(("olive", "tan", "tan", "cream", "earth")), anklet=r.choice(("olive", "tan", "tan", "cream", "earth")), armband=r.choice((None, None, "tan", "gold")),
        grip=r.choice(("wood", "earth", "olive")), weapon=r.randrange(99))
    if style != "archer" and hair in ("curls", "wild", "swept", "cloud") and not q["band"] and r.random() < .25: q["hat"] = True
    if q["colour"] == "brown" and hair in ("cloud", "topknot"): q["colour"] = "umber" # those two were drawn grey
    return q

def make(q):
    b, style = q["build"], q["style"]; B = BUILDS[b]; o = MID - PAD
    W, up = (o, o), (o, o - 20); p = {}
    N = (-5 + o, 13 + o)
    for k, v in make_head(q["face"], q["hair"], q["colour"], q["beard"], q["band"], q["ring"], q["hat"]).items(): p[k] = larger((v, N, (N[0], N[1] - 20)), B["head"] if style != "heavy" else 1.12) if B["head"] > 1 else (v, N, (N[0], N[1] - 20))
    chest = make_chest(b, q["top"], q["tones"], q["trim"], q["sash"], q["shade"])
    if q["neck"]: chest = beads(chest, b, q["neck"])
    p["chest"] = chest, W, up
    p["skirt"] = make_skirt(b, q["skirt"], q["skirt_tones"], q["trim"], q["sash"], q["knot"], q["shade"]), W, (o, o + 20)
    upper, fore = limbs(B["arm"][0])["near_upper"], limbs(B["arm"][1])["near_fore"]
    p["near_upper"] = bound(upper, 8, 10.5, q["armband"])
    reach = np.hypot(fore[1][0] - fore[2][0], fore[1][1] - fore[2][1])
    p["near_fore"] = bound(fore, 3, reach - 4.5, q["cuff"])
    leg = limbs(B["leg"])
    p["thigh"] = make_thigh(b)
    shin = leg["shin"]; tall = np.hypot(shin[1][0] - shin[2][0], shin[1][1] - shin[2][1])
    p["shin"] = bound(shin, tall - 9, tall + 2, q["anklet"]); p["foot"] = leg["foot"]
    body = {"style": style, "near": list(B["near"]), "far": list(B["far"]), "neck": list(B["neck"]), "upper": B["upper"], "fore": B["fore"], "tip": 8.0, "tall": q["tall"]}
    k = q["weapon"]; village = [f"{OLIVE}{style}-{v}" for v in "ab"]
    if style in ("blade", "shield", "skirmisher"):
        p["weapon"], body["tip"] = make_blade(list(STEEL)[k % 3], q["grip"], style == "blade")
    if style == "shield":
        p["shield"], more = make_shield(("spiral", "star")[k // 3 % 2]); body.update(more)
    if style == "heavy":
        p["weapon"], more = make_axe(("moon", "wedge")[k % 2], q["grip"]); body.update(more)
    if style in ("spear", "staff", "archer", "javelin"):
        whole, frame = c.other(village[k % 2], MORE[village[k % 2]])
        for key in ("weapon", "arrow", "spare1", "spare2", "quiver", "quiver_empty"):
            if key in whole: p[key] = whole[key]
        for key in ("tip", "string"): 
            if key in frame: body[key] = frame[key]
        if style == "javelin": p["sidearm"], body["short"] = make_blade(list(STEEL)[k % 3], q["grip"], False)
    p["neck"] = c.neck("", {"near_upper": p["near_upper"]})
    if B["head"] > 1: p["neck"] = larger(p["neck"], 1.25)
    return p, body

def on_card(parts):
    """Is the cloth as bright and as green as what the village wears now?"""
    pixels = np.concatenate([parts[k][0][parts[k][0][..., 3] > 0][:, :3] for k in ("chest", "skirt")]).astype(float)
    return all(a * .96 <= x <= b * 1.04 for x, a, b in zip(village_colors.look(village_colors.dyed(pixels, VILLAGE)), CARD["from"], CARD["to"]))

def someone(r, style, build=None):
    """A new person whose clothes pass the color check."""
    while True:
        q = recipe(r, style, build); parts, body = make(q)
        if on_card(parts): return q, parts, body

def main():
    seed = int(sys.argv[1]) if len(sys.argv) > 1 else 1
    styles = sys.argv[2].split(",") if len(sys.argv) > 2 else ["archer", "skirmisher", "blade", "javelin", "heavy", "shield"]
    r = random.Random(seed); out = {"parts": {}, "bodies": {}, "recipes": {}}
    seen = set()
    for i, style in enumerate(styles):
        style, build = style.split(":") if ":" in style else (style, ("slim", "medium", "big")[i // 2] if len(styles) == 6 else None)
        for _ in range(60): # no two alike in one group, as long as there is choice
            q, parts, body = someone(r, style, build)
            if q["hair"] not in seen and ("t", q["top"]) not in seen: break
        seen |= {q["hair"], ("t", q["top"]) if i % 5 else None}; who = f"new-{i}"
        meta, atlas = c.pack(parts); atlas.save(f"{OUT}{who}_parts.png")
        out["parts"][who], out["bodies"][who], out["recipes"][who] = meta, body, q
        print(who, {k: v for k, v in q.items() if v})
    json.dump(out, open(OUT + "new_people.json", "w"), default=float)

if __name__ == "__main__":
    main()
