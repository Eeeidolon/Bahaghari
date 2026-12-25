"""Turns the live game's own fighter sprites into jointed parts for the prototype.
Repairs pixels that were erased from the sprites, paints what was hidden behind
arms and clothes, and draws extra mouths and eyes into the original faces.
Needs pillow, numpy, scipy. Run from the repository root:
    python3 godot-prototype/tools/cut_parts.py"""
from multiprocessing import Pool
import json, re
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from roster import R as MORE, ARROWS

ROSTER, OUT, SCALE, PAD = "art/sprites/unified/roster/", "godot-prototype/art/", 6, 14
INK = (6, 4, 6)
OUTLINE = 2.0 # pixels, as on the sheets
lum = lambda a: a[..., :3].astype(float) @ (.3, .55, .15)
rgb = lambda h: tuple(int(h[i:i+2], 16) for i in (1, 3, 5))

def inside(shape, points):
    """Pixels whose centre is within a polygon given in sprite coordinates."""
    big = Image.new("L", (shape[1] * 4, shape[0] * 4))
    ImageDraw.Draw(big).polygon([((x + PAD) * 4, (y + PAD) * 4) for x, y in points], fill=255)
    return np.array(big)[2::4, 2::4] > 0

def load(name, box, gaps):
    im = np.pad(np.array(Image.open(ROSTER + name + ".png").convert("RGBA").crop(box)), ((PAD, PAD), (PAD, PAD), (0, 0)))
    clear = im[..., 3] < 128
    zones, _ = nd.label(clear)
    holes = clear & (zones != zones[0, 0])
    for g in gaps: # real daylight between arm and body
        holes &= ~inside(clear.shape, g)
    for _ in range(3): # nicks that broke through the outline
        near = nd.convolve((~clear | holes).astype(int), np.ones((3, 3), int), mode="constant")
        holes |= clear & (near >= 6)
    return im, holes

def nearest(im, want, source):
    idx = nd.distance_transform_edt(~source, return_distances=False, return_indices=True)
    im[want] = im[tuple(idx)][want]
    im[want, 3] = 255

def cut(im, shape, extend=(), depth=2):
    """Keep a polygon, drop its old outline, then paint outwards into `extend`."""
    im = im.copy()
    im[~inside(im.shape, shape)] = 0
    solid = im[..., 3] > 127
    for _ in range(depth):
        edge = solid & nd.binary_dilation(~solid) & (lum(im) < 30)
        solid &= ~edge
    islands, n = nd.label(solid, np.ones((3, 3)))
    if n > 1:
        sizes = nd.sum(solid, islands, range(1, n + 1))
        solid &= np.isin(islands, 1 + np.nonzero(sizes >= 5)[0])
    im[~solid] = 0
    if len(extend):
        area = inside(im.shape, extend) & ~solid
        nearest(im, area, solid & (lum(im) > 48))
    return im

def disc(im, at, r, dark=60):
    y, x = np.mgrid[:im.shape[0], :im.shape[1]]
    area = ((x + .5 - PAD - at[0]) ** 2 + (y + .5 - PAD - at[1]) ** 2 <= r * r) & (im[..., 3] == 0)
    nearest(im, area, (im[..., 3] > 0) & (lum(im) > dark))
    return im

def put(im, x, y, w, h, c):
    im[y + PAD:y + h + PAD, x + PAD:x + w + PAD] = (*(rgb(c) if isinstance(c, str) else c), 255)

MOUTH, DEEP, TEETH, TONGUE = "#5a1a1c", "#2c0c10", "#f3e6d2", "#b8493f"
EXPRESSIONS = {"calm": ("open", 0, ""), "blink": ("shut", 0, ""), "talk": ("open", 2, "talk"), "grit": ("open", 1, "grit"), "shout": ("open", 4, "shout"),
               "hurt": ("wince", 2, "grit"), "ko": ("shut", 1, "slack"), "pant": ("shut", 3, "talk"), "happy": ("shut", 2, "grit"), "cheer": ("shut", 4, "shout")}

def faces(head, split, jaw_from, mouth, eye):
    """Open the jaw by moving everything under the lip line down, then fill the gap."""
    out = {}
    x0, x1 = mouth
    for name, (lids, drop, kind) in EXPRESSIONS.items():
        im = head.copy()
        s, j = split + PAD, jaw_from + PAD
        if drop:
            im[s + drop:, j:] = head[s:-drop, j:]
            im[s:s + drop, j:] = head[s - 1:s, j:]
            put(im, x0, split, x1 - x0, drop, MOUTH)
            put(im, x0, split, 1, drop, DEEP)
            if kind == "grit":
                put(im, x0 + 1, split, x1 - x0 - 1, drop, TEETH)
                for x in range(x0 + 2, x1, 2): put(im, x, split + drop - 1, 1, 1, "#b9a48f")
            elif kind == "shout":
                put(im, x0 + 1, split, x1 - x0 - 1, 1, TEETH)
                put(im, x0 + 1, split + drop - 2, x1 - x0 - 2, 2, TONGUE)
                put(im, x0, split + 1, x1 - x0 - 1, 1, DEEP)
            elif kind == "talk":
                put(im, x0 + 1, split, x1 - x0 - 2, 1, DEEP)
        eye(im, lids)
        out["head_" + name] = im
    return out

# --------------------------------------------------- Olive Rattan blade fighter
def blade():
    im, holes = load("olive-rattan-blade-a", (0, 0, 100, 110), [[(15.5, 53), (20, 53), (20, 64.5), (15.5, 64.5)]])
    nearest(im, holes, (im[..., 3] > 127) & (lum(im) > 18))
    def eye(f, lids):
        if lids == "open": return
        for y in range(17, 21): put(f, 41, y, 6, 1, "#c47b42" if y < 20 else "#b66f3b")
        put(f, 41, 19, 7, 1, "#1b0d0a")
        if lids == "wince":
            put(f, 41, 17, 7, 1, "#4a2616"); put(f, 47, 18, 2, 1, "#1b0d0a"); put(f, 40, 20, 2, 1, "#7d4526")
        else: put(f, 42, 18, 5, 1, "#a7642f")
    head = cut(im, [(11, 0), (56, 0), (56, 38), (43, 38), (42, 31), (37, 28.5), (33, 25), (29, 26), (28, 30), (21, 30), (11, 28)], (), 1)
    p = {k: (v, (33, 31), (33, 11)) for k, v in faces(head, 28, 37, (43, 49), eye).items()}
    p["near_upper"] = disc(disc(cut(im, [(11, 34), (23, 34), (25.5, 37), (25.5, 44), (22, 50), (17, 54), (15, 57), (4, 57), (4, 50), (10, 41)]), (18, 39), 6), (10, 54), 5), (18, 39), (10, 54.5)
    p["near_fore"] = disc(cut(im, [(3, 52), (16, 52), (15.5, 63), (18, 66), (18, 73), (13, 77), (2, 77), (1, 66)]), (10, 54), 5), (10, 54.5), (10, 70)
    p["chest"] = cut(im, [(18, 31), (28, 29.5), (30, 26), (38, 26), (40, 31), (45, 36), (45.5, 52), (44, 61), (20, 61), (20, 52), (22, 47), (26, 42), (26, 36), (18, 34)],
                     [(17, 32), (28, 30), (40, 31), (46, 36), (46, 52), (44, 62), (20, 62), (18, 46)]), (32, 60), (32, 40)
    p["skirt"] = cut(im, [(20, 54), (43, 54), (44, 60), (51, 71), (52, 80), (40, 83), (36, 84), (35, 87), (26, 87), (25, 82), (10, 80), (10, 75.5), (17, 74), (18, 64), (20, 60)],
                     [(20, 55), (43, 55), (46, 63), (50, 74), (42, 78), (26, 79), (13, 77), (17, 66)]), (32, 60), (32, 80)
    p["thigh"] = cut(im, [(36, 84), (51, 84), (51, 90.5), (37, 90.5)], [(36, 60), (52.5, 60), (51.5, 78), (50, 90), (38, 90), (36, 78)]), (44, 66), (44, 83.5)
    p["shin"] = disc(cut(im, [(36, 84), (51, 84), (51, 99), (38, 99)]), (44, 84), 6), (44, 83.5), (45, 99)
    p["foot"] = cut(im, [(37, 97), (52, 97), (61, 101), (61, 107), (37, 107)]), (45, 99), (55, 99)
    knife = cut(im, [(62, 58), (96, 50), (96, 70), (62, 70)])
    # A grip long enough for both fists.
    put(knife, 37, 61, 26, 5, "#6e3d22"); put(knife, 37, 61, 26, 1, "#94592f"); put(knife, 37, 65, 26, 1, "#472413")
    for x in (40, 44, 48, 52): put(knife, x, 61, 1, 5, "#3a1d10")
    put(knife, 60, 59, 3, 9, "#d9a558"); put(knife, 60, 65, 3, 3, "#94592f"); put(knife, 36, 60, 2, 7, "#d9a558")
    p["weapon"] = knife, (54, 63.5), (94, 60.5)
    return p

# --------------------------------------------------- Indigo Clay spear fighter
def spear():
    im, holes = load("indigo-clay-spear-b", (0, 0, 72, 110), [[(15.5, 56), (18.5, 56), (18.5, 65), (15.5, 65)]])
    yy, xx = np.mgrid[:im.shape[0], :im.shape[1]]; yy, xx = yy - PAD, xx - PAD
    # The indigo cloth was erased from this sprite; dye it back in with soft folds.
    cloth = [rgb(c) for c in ("#574f60", "#494253", "#3d3747", "#2f2a39")]
    fold = (np.sin(xx * .75 + yy * .22) + (yy - 50) / 14 * ((yy > 40) & (yy < 58)) + .55 * (yy > 64)) + np.where(yy < 22, -1.0, 0)
    step = np.clip(np.floor(fold + 1.6), 0, 3).astype(int)
    im[holes, :3] = np.array(cloth)[step][holes]
    im[holes, 3] = 255
    beard = holes & (xx >= 31) & (yy >= 20) & (yy < 43) & (xx - 31 > (yy - 34) * .9)
    im[beard, :3] = np.array([rgb("#2b211f"), rgb("#362a26")])[(xx + 2 * yy) % 3 // 2][beard]
    hair = holes & (xx >= 20) & (xx < 31) & (yy >= 21) & (yy < 31)
    im[hair, :3] = rgb("#241b1b")
    # The ear had been dyed with the cloth.
    ear = (xx >= 27) & (xx <= 30) & (yy >= 22) & (yy <= 29)
    tone = np.clip(lum(im) / 105, .35, 1.05)[..., None] * rgb("#d0844a")
    im[ear, :3] = tone[ear].clip(0, 255)
    def eye(f, lids):
        if lids == "open": return
        for y in range(23, 26): put(f, 37, y, 5, 1, "#c97a42")
        put(f, 37, 25, 5, 1, "#1b0d0a")
        if lids == "wince": put(f, 36, 24, 2, 1, "#5c2f1a"); put(f, 41, 24, 2, 1, "#1b0d0a"); put(f, 37, 23, 5, 1, "#4a2616")
    head = cut(im, [(17, 8), (47, 8), (49, 24), (52, 38), (50, 42), (42, 42), (37, 40), (32, 34), (30, 31), (20, 31), (20, 21), (17, 18)], (), 1)
    p = {k: (v, (31, 33), (31, 13)) for k, v in faces(head, 32, 31, (40, 46), eye).items()}
    p["tails"] = cut(im, [(9, 20), (21, 18), (22, 28), (19, 31), (9, 34)], (), 1), (21, 23), (9, 27)
    p["near_upper"] = disc(disc(cut(im, [(9, 36), (21, 36), (26.5, 40), (27, 49), (25, 55), (19, 56), (16, 59), (2, 59), (2, 50), (6, 42)]), (17, 43), 7), (9, 58), 5.5), (17, 43), (9, 58)
    p["near_fore"] = disc(cut(im, [(2, 57), (15.5, 57), (15.5, 65), (17, 69), (17, 77), (4, 79), (1, 66)]), (9, 58), 5.5), (9, 58), (10, 71.5)
    p["chest"] = cut(im, [(17, 33), (24, 31), (30, 30), (36, 38), (44, 42), (45, 50), (43, 64), (20, 64), (20, 56), (27, 50), (27, 42), (22, 37)],
                     [(15, 35), (24, 31), (31, 31), (37, 38), (45, 42), (46, 50), (44, 64), (19, 64), (17, 50)]), (31, 61), (31, 41)
    p["skirt"] = cut(im, [(18, 56), (43, 56), (45, 65), (54, 79), (54, 86), (47, 90), (42, 88), (41, 92), (30, 92), (28, 87), (11, 86), (10, 77), (17, 73), (17, 66)],
                     [(19, 58), (43, 58), (46, 67), (52, 79), (46, 84), (30, 88), (12, 82), (16, 70)]), (31, 61), (31, 81)
    p["thigh"] = cut(im, [(40, 90), (50, 90), (50, 94), (41, 94)], [(37, 62), (54, 62), (53, 80), (51, 94), (39, 94), (37, 80)]), (45, 68), (45, 85.5)
    p["shin"] = disc(cut(im, [(38, 89), (51, 89), (52, 100), (38, 100)], [(39, 84), (51, 84), (51, 92), (39, 92)]), (45, 85), 6), (45, 84.5), (46, 100)
    p["foot"] = cut(im, [(37, 98), (52, 98), (59, 101), (59, 107), (37, 107)]), (46, 99.5), (56, 99.5)
    pole = im.copy() # the hands covered part of the shaft: repeat a clean stretch
    pole[48 + PAD:64 + PAD] = im[66 + PAD:82 + PAD]
    pole[63 + PAD:102 + PAD, :59 + PAD] = 0
    p["weapon"] = cut(pole, [(54, 0), (71, 0), (71, 24), (65, 25), (65, 108), (58, 108), (58, 25), (54, 24)]), (61.5, 106), (61.5, 6)
    return p

# ------------------------------------------------------------- everybody else
SHEETS = json.loads(re.search(r"DangalRoster=(\{.*\})", open(ROSTER + "atlas.js").read(), re.S)[1])
INDIGO = [rgb(c) for c in ("#574f60", "#494253", "#3d3747", "#2f2a39")]

def frame(name, index, gaps=(), paint=()):
    """One pose, repaired twice: every hole filled, and only small nicks filled
    (for arms and heads, where a bigger hole is real daylight)."""
    x, y, w, h, _ = SHEETS[name]["frames"][index]
    im = np.pad(np.array(Image.open(ROSTER + name + ".png").convert("RGBA").crop((x, y, x + w, y + h))), ((PAD, PAD), (PAD, PAD), (0, 0)))
    for shape, colour in paint: # lost for good: painted back by hand
        lost = inside(im.shape, shape) & (im[..., 3] < 128)
        shade = np.array([rgb(colour), tuple(int(c * 1.25) for c in rgb(colour))])
        yy, xx = np.nonzero(lost); im[yy, xx, :3] = shade[((xx + 2 * yy) % 3 == 0).astype(int)]; im[lost, 3] = 255
    clear = im[..., 3] < 128
    closed = nd.binary_fill_holes(nd.binary_closing(~clear, np.ones((3, 3)), 2))
    holes = clear & closed
    for g in gaps: holes &= ~inside(clear.shape, g)
    zones, n = nd.label(holes)
    sizes = np.concatenate([[0], nd.sum(holes, zones, range(1, n + 1))]) if n else np.zeros(1)
    whole, nicks = im.copy(), im.copy()
    good = ~clear & (lum(im) > 18)
    nearest(nicks, holes & (sizes[zones] <= 30), good)
    nearest(whole, holes, good)
    if name.startswith("indigo") or name == "datu-1": # its indigo cloth was erased: dye it back in
        yy, xx = np.mgrid[:im.shape[0], :im.shape[1]]
        fold = np.sin(xx * .75 + yy * .22) + .4 * np.sin(yy * .3)
        cloth = holes & (sizes[zones] > 3)
        whole[cloth, :3] = np.array(INDIGO)[np.clip(np.floor(fold + 1.7), 0, 3).astype(int)][cloth]
    return whole, nicks

def crisp(name, index, paint=()):
    """The same pose with its true outline: only pinholes are closed, so loose
    hair keeps the gaps between its locks."""
    im = frame(name, index, (), paint)[1]
    x, y, w, h, _ = SHEETS[name]["frames"][index]
    raw = np.pad(np.array(Image.open(ROSTER + name + ".png").convert("RGBA").crop((x, y, x + w, y + h)))[..., 3] > 127, PAD)
    for shape, _ in paint: raw |= inside(im.shape, shape) & (im[..., 3] > 0)
    solid = raw.copy()
    for _ in range(3): solid |= nd.convolve(solid.astype(int), np.ones((3, 3), int), mode="constant") >= 6
    zones, n = nd.label(~solid)
    sizes = np.concatenate([[0], nd.sum(~solid, zones, range(1, n + 1))])
    solid |= sizes[zones] <= 30
    im[~solid] = 0
    return im

FOLDS = {"olive": ("#6b6331", "#565026", "#40391b"), "indigo": ("#574f60", "#494253", "#3d3747"), "rust": ("#7c3528", "#64281f", "#4a1c18"),
         "brown": ("#6d4630", "#573524", "#40261b"), "tan": ("#d3a05a", "#b17f41", "#835a2c"), "skin": ("#c77d46", "#b26d3b", "#925630")}

def folds(im, area, tones):
    yy, xx = np.mgrid[:im.shape[0], :im.shape[1]]
    step = np.clip(np.floor(np.sin(xx * .8 + yy * .12) + .35 * np.sin(yy * .5) + 1.6), 0, 2).astype(int)
    im[area, :3] = np.array([rgb(c) for c in FOLDS.get(tones, tones)])[step][area]; im[area, 3] = 255
    return im

def garment(im, shape, fill, tones):
    """A piece of clothing. What an arm or shield had covered becomes plain folds."""
    out = cut(im, shape, fill)
    return folds(out, (out[..., 3] > 0) & (cut(im, shape)[..., 3] == 0), tones) if tones else out

def rod(im, a, along, long, half, tones, end=0.0):
    """A round shaft or tube painted behind whatever is already there."""
    along = np.array(along, float) / np.hypot(*along)
    yy, xx = np.mgrid[:im.shape[0], :im.shape[1]]
    rel = np.stack([xx + .5 - PAD - a[0], yy + .5 - PAD - a[1]], -1)
    t, u = rel @ along, rel @ np.array([-along[1], along[0]])
    wide = half - end * np.clip(t / long, 0, 1)
    wide = np.where(t > long - wide * .5, wide * .7, wide)
    area = (t >= 0) & (t <= long) & (abs(u) <= wide) & (im[..., 3] == 0)
    im[area, :3] = np.array([rgb(c) for c in tones])[np.where(u > wide * .35, 0, np.where(u > -wide * .4, 1, 2))[area]]; im[area, 3] = 255
    return t, u

def hull(points):
    pts = sorted(set(points)); out = []
    for order in (pts, pts[::-1]):
        side = []
        for q in order:
            while len(side) > 1 and (side[-1][0] - side[-2][0]) * (q[1] - side[-2][1]) - (side[-1][1] - side[-2][1]) * (q[0] - side[-2][0]) <= 0: side.pop()
            side.append(q)
        out += side[:-1]
    return out

def inset(shape, by):
    cx, cy = (sum(p[i] for p in shape) / len(shape) for i in (0, 1))
    return [(cx + (x - cx) * by, cy + (y - cy) * by) for x, y in shape]

def capsule(im, a, b, ra, rb):
    for t in np.linspace(0, 1, 9): disc(im, (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), ra + (rb - ra) * t)
    return im

def lids(box):
    x, y, w, h = box
    def draw(f, kind):
        if kind == "open": return
        near = f[y + h + PAD:y + h + 3 + PAD, x + PAD:x + w + PAD].reshape(-1, 4)
        near = near[(near[:, 3] > 0)]; near = near[np.argsort(lum(near))][len(near) // 2:, :3]
        skin = np.median(near, 0) if len(near) else np.array(rgb("#c47b42"))
        put(f, x, y, w, h, tuple(int(c) for c in skin))
        put(f, x, y + h - 1, w, 1, "#1b0d0a")
        put(f, x, y + (0 if kind == "wince" else h - 2), w, 1, tuple(int(c * (.4 if kind == "wince" else .84)) for c in skin))
        if kind == "wince": put(f, x + w - 1, y + 1, 1, 1, "#1b0d0a")
    return draw

def knife(nicks, d, style):
    """A drawn blade with a new grip where the fist was."""
    root, end = (np.array(v, float) for v in d["blade"])
    im = cut(nicks, d["weapon"], (), 1)
    along = (end - root) / np.linalg.norm(end - root); across = np.array([-along[1], along[0]])
    long = 25 if style == "blade" else 19 # room for one fist or two, with guard and pommel in sight
    yy, xx = np.mgrid[:im.shape[0], :im.shape[1]]
    rel = np.stack([xx + .5 - PAD - root[0], yy + .5 - PAD - root[1]], -1)
    t, u = rel @ along, rel @ across
    grip = (t <= 0) & (t >= -long) & (abs(u) <= 2.4)
    im[grip] = (*rgb("#6e3d22"), 255)
    im[grip & (u < -1.2)] = (*rgb("#94592f"), 255); im[grip & ((u > 1.3) | (np.floor(t) % 4 == 0))] = (*rgb("#472413"), 255)
    im[(abs(t + .5) <= 1.5) & (abs(u) <= 5.4)] = (*rgb("#d9a558"), 255); im[(abs(t + long) <= 1.6) & (abs(u) <= 3.4)] = (*rgb("#d9a558"), 255)
    hand = root - along * (7.5 if style == "blade" else 9.5)
    return (im, tuple(hand), tuple(end)), np.linalg.norm(end - hand)

def other(name, d):
    whole, nicks = frame(name, 0, d.get("gaps", ()), d.get("paint", ()))
    W, p, style = d["W"], {}, d["style"]
    turned, turned_nicks = (frame(name, d["torso"][0]) if "torso" in d else (whole, nicks))
    TW = d["torso"][1] if "torso" in d else W
    for shape, tones in d.get("cloth", ()): # garment that a hand or beard covered
        turned = folds(turned.copy(), inside(turned.shape, shape), tones)
    up = lambda q, n: (q[0], q[1] - n)
    x0, x1, lip = d["mouth"]
    hair = crisp(name, 0, d.get("paint", ()))
    head = cut(hair, d["head"], (), 1)
    for at, r in d.get("round", ()): disc(head, at, r, 26) # hair that rested on the shoulders
    for k, v in faces(head, lip, d["jaw"][0], (x0, x1), lids(d["eye"])).items():
        beyond = d["jaw"][1] + PAD # hair hanging past the jaw stays where it is
        v[:, beyond:] = head[:, beyond:]
        p[k] = v, d["N"], up(d["N"], 20)
    if "tails" in d:
        shape, a, on, hangs = d["tails"]
        im = cut(hair, shape, (), 1)
        if "tail_round" in d: disc(im, *d["tail_round"], 26)
        if hangs: # stored lying down so the same cloth code can swing it
            im = np.rot90(im, -1).copy(); a = (im.shape[1] - 2 * PAD - a[1], a[0])
        p["tails"] = im, a, (a[0] - 10, a[1])
    limbs = frame(name, d["arm"])[1] if "arm" in d else (whole if d.get("sleeve") else nicks)
    S, E, H = d.get("A", d["S"]), d["E"], d["H"]
    p["near_upper"] = capsule(disc(cut(limbs, d["upper"]), E, 5), S, E, 6, 5), S, E
    p["near_fore"] = disc(cut(limbs, d["fore"]), E, 5), E, H
    if "fist" in d: # a closed hand from another pose
        index, at, end, shape = d["fist"]
        p["near_fore"] = disc(cut(frame(name, index)[1], shape), at, 5), at, end
    p["chest"] = garment(turned, d["chest"], d.get("chest_fill") or inset(hull(d["chest"]), .97), d.get("chest_folds")), TW, up(TW, 20)
    p["skirt"] = garment(turned, d["skirt"], inset(hull(d["skirt"]), .95), d.get("skirt_folds")), TW, (TW[0], TW[1] + 20)
    if "back" in d: # the end of a cape that hangs behind the arm
        shape, covered = d["back"]
        im = whole.copy()
        for area, tones in covered: folds(im, inside(im.shape, area), tones)
        p["back"] = cut(im, shape), W, up(W, 20)
    if "mantle" in d:
        own = d.get("mantle_frame")
        p["mantle"] = cut(turned if own else whole, d["mantle"], (), 1), TW if own else W, up(TW if own else W, 20)
    hem, l, r, knee, ankle, al, ar, toe, ground = d["leg"]
    kx, ax = (l + r) / 2, (al + ar) / 2
    shin = cut(nicks, [(l, max(knee - 1, hem)), (r, max(knee - 1, hem)), (ar, ankle), (al, ankle)])
    p["shin"] = capsule(shin, (kx, knee), (ax, ankle), 6, 5.5), (kx, knee), (ax, ankle)
    p["shin"][0][int(ankle) + 4 + PAD:] = 0 # the foot covers the rest
    thigh = cut(nicks, [(l, min(hem, knee - 2)), (r, min(hem, knee - 2)), (r, knee + 6), (l, knee + 6)]) if hem < knee + 1 else p["shin"][0].copy()
    thigh[int(knee) + 6 + PAD:] = 0 # nothing may stick out past a bent knee
    p["thigh"] = capsule(thigh, (kx, knee - 19), (kx, knee), 7.5, 6.5), (kx, knee - 19), (kx, knee)
    p["foot"] = cut(nicks, [(al - 1, ankle - 1), (ar, ankle - 1), (toe, ankle + 1), (toe, ground + 2), (al - 1, ground + 2)]), (ax, ankle), (ax + 10, ankle)
    edge = 0.0
    if "axe" in d: # drawn level in an attack pose: stand it up and lengthen the handle for two hands
        index, shape, axis, start, stop, extra, (bite, middle) = d["axe"]
        level = cut(frame(name, index)[1], shape, (), 1)
        width = level.shape[1] - 2 * PAD
        im = np.pad(np.rot90(level, 1), ((0, extra), (0, 0), (0, 0))).copy()
        top, bottom = width - stop, width - start
        for y in range(bottom, bottom + extra): im[y + PAD, int(axis) - 5 + PAD:int(axis) + 6 + PAD] = im[top + (y - top) % (bottom - top) + PAD, int(axis) - 5 + PAD:int(axis) + 6 + PAD]
        bottom += extra - 1
        p["weapon"] = im, (axis, bottom), (axis, 0)
        tip, edge = bottom - (width - middle), bite - axis
    elif "bow" in d:
        upper, lower, grip, top, low = d["bow"]
        im = cut(nicks, upper, (), 1); under = cut(nicks, lower, (), 1)
        im[under[..., 3] > 0] = under[under[..., 3] > 0]
        im[(im[..., :3].max(-1).astype(int) - im[..., :3].min(-1) < 34) & (lum(im) > 70), 3] = 0 # scraps of the old string
        bits, count = nd.label(im[..., 3] > 0, np.ones((3, 3)))
        for k in range(1, count + 1):
            if (bits == k).sum() < 12: im[bits == k, 3] = 0
        ys, xs = np.nonzero(im[..., 3] > 0) # the fist hid the grip: bind it again
        ends = [np.array([xs[ys == y].mean() - PAD + .5, y - PAD + .5]) for y in (ys[ys < grip[1] + PAD].max() - 2, ys[ys > grip[1] + PAD].min() + 2)]
        yy, xx = np.mgrid[:im.shape[0], :im.shape[1]]
        for y in range(int(ends[0][1]), int(ends[1][1]) + 1):
            x = np.interp(y, [ends[0][1], grip[1], ends[1][1]], [ends[0][0], grip[0], ends[1][0]])
            for dx in range(-3, 3): put(im, int(round(x)) + dx, y, 1, 1, "#472413" if dx == -3 or y % 4 == 0 else ("#94592f" if dx > 0 else "#6e3d22"))
        p["weapon"] = im, grip, (grip[0] + 20, grip[1])
        tip = 7.0
    elif "shaft" in d:
        x, first, last, clean, bottom = d["shaft"]
        pole = nicks.copy() # the hands covered part of the shaft: repeat a clean stretch
        pole[first + PAD:last + PAD] = nicks[clean + PAD:clean + last - first + PAD]
        p["weapon"] = cut(pole, d["weapon"], (), 1), (x, bottom), (x, 0)
        tip = bottom
        if "edge" in d: tip, edge = bottom - d["edge"][1], d["edge"][0] - x
    elif "blade" in d:
        p["weapon"], tip = knife(nicks, d, style)
    else: tip = 8.0 # bare or wrapped fists
    if style == "javelin": # the short blade for when no javelin is left
        own = MORE[name.rsplit("-", 2)[0] + "-skirmisher-a"]
        p["sidearm"], short = knife(frame(name.rsplit("-", 2)[0] + "-skirmisher-a", 0)[1], own, "skirmisher")
        for key, shape in zip(("spare2", "spare1"), d["spares"]):
            im = cut(nicks, shape, (), 1) # whole shafts, strapped together across the back
            shafts = d["shafts"][:1 if key == "spare1" else 2]
            for start, along in shafts: rod(im, start, along, 52, 2.2, d["wood"])
            straps = im.copy()
            for start, along in shafts:
                for at in (24, 38):
                    spot = np.array(start) + np.array(along) / np.hypot(*along) * at
                    band = np.zeros_like(im); t, u = rod(band, spot, along, 4, 3.4, ("#7a4a2c", "#5d3520", "#3a1f13"))
                    straps[band[..., 3] > 0] = band[band[..., 3] > 0]
            # Close against the back: the shafts go in behind the shoulder, and the body covers them.
            (x, y), (dx, dy) = shafts[0]
            shift = d["S"][0] - (4 if key == "spare2" else 0) - (x + dx * (d["S"][1] + 4 - y) / dy)
            p[key] = straps, (W[0] - shift, W[1]), (W[0] - shift, W[1] - 20)
    if style == "archer":
        full, bare = d["quiver"]
        p["quiver"] = cut(nicks, full, inset(hull(full), .97), 1), W, up(W, 20)
        p["quiver_empty"] = cut(nicks, bare, inset(hull(bare), .98), 1), W, up(W, 20)
        for key in ("quiver", "quiver_empty"): # the shoulder hid its lower half
            rod(p[key][0], *d["tube"], ("#6a4229", "#533121", "#38201a"), 1.6)
        source, index, shape, nock, point, y = ARROWS[name.rsplit("-", 2)[0]]
        p["arrow"] = cut(frame(source, index)[1], shape, (), 1), (nock, y), (point, y)
    if "shield" in d:
        shape, c = d["shield"]
        p["shield"] = cut(whole, shape, (), 1), c, (c[0], c[1] - 20)
    rel = lambda q: [q[0] - W[0], q[1] - W[1]]
    length = lambda a, b: float(np.clip(np.hypot(a[0] - b[0], a[1] - b[1]), 14.5, 17.5))
    body = {"style": style, "near": rel(d["S"]), "far": rel(d["F"]), "neck": rel(d["N"]), "upper": length(S, E), "fore": length(E, H), "tip": float(tip)}
    if "hang" in d: body["hang"] = d["hang"]
    if edge: body["edge"] = float(edge)
    if style == "javelin": body["short"] = float(short)
    if "bow" in d: body["string"] = [[d["bow"][k][i] - d["bow"][2][i] for i in (0, 1)] for k in (3, 4)]
    if "tails" in d:
        base = d["N"] if d["tails"][2] == "head" else W
        body["tail"] = {"on": d["tails"][2], "hangs": d["tails"][3], "at": [d["tails"][1][0] - base[0], d["tails"][1][1] - base[1]]}
    if "shield" in d:
        ys, xs = np.nonzero(p["shield"][0][..., 3]); body["shield"] = float(xs.max() + 1 - PAD - d["shield"][1][0])
        body["carry"] = max(0, (ys.max() - ys.min()) / 2 - 22) # tall shields hang lower
    return p, body

FIRST = {
    "olive-rattan-blade-a": (blade, {"style": "blade", "near": [-14, -21], "far": [12, -19], "neck": [1, -28.5], "upper": 17, "fore": 15.5, "tip": 39.5}),
    "indigo-clay-spear-b": (spear, {"style": "spear", "near": [-14, -18], "far": [12, -16], "neck": [0, -28], "upper": 17, "fore": 13.5, "tip": 105,
        "tail": {"on": "head", "hangs": 0, "at": [-10, -10]}})}
SWAPS = {26: {6: 5, 8: 7, 10: 9}, 43: {12: 0}, 44: {8: 7}, 45: {8: 7}} # clean stand-ins used by the live game

PICKER = [i for k, f in enumerate(("olive-rattan", "indigo-clay", "rust-sand")) for i in [f"{f}-{c}-{v}" for c in ("blade", "spear", "shield", "skirmisher", "heavy", "brawler", "staff", "archer", "javelin") for v in "ab"] + [f"datu-{k}"]]

def neck(who, parts):
    """Skin between the jaw and the collar, which the head and chest cut away."""
    if who in MORE:
        x, y, w, h = MORE[who]["eye"]
        near = parts["head_calm"][0][y + h + PAD:y + h + 4 + PAD, x + PAD:x + w + PAD].reshape(-1, 4)
    else: near = parts["near_upper"][0].reshape(-1, 4)
    near = near[near[:, 3] > 0]; near = near[np.argsort(lum(near))][len(near) // 2:, :3]
    skin = np.median(near, 0)
    im = np.zeros((20 + 2 * PAD, 12 + 2 * PAD, 4), np.uint8)
    for y in range(1, 17): # narrows to a point like an open collar
        half = 5 if y < 11 else 5 - (y - 10) * .8
        for x in range(12):
            if abs(x + .5 - 6) <= half: im[y + PAD, x + PAD] = (*(skin * (.92 if x < 5 else .8 if x < 8 else .68)).astype(int), 255)
    return im, (6, 14), (6, 6)

def pack(parts):
    """Outlines every part and lays them all on one picture."""
    meta, layers = {}, []
    for name, (im, a, b) in parts.items():
        solid = im[..., 3] > 127
        ys, xs = np.nonzero(solid); t, l = max(0, ys.min() - 3), max(0, xs.min() - 3)
        im, solid = im[t:ys.max() + 4, l:xs.max() + 4], solid[t:ys.max() + 4, l:xs.max() + 4]
        up = lambda v: v.repeat(SCALE, 0).repeat(SCALE, 1)
        fill = up(im.copy())
        edge = np.zeros_like(fill); edge[..., :3] = INK
        edge[..., 3] = np.where(nd.distance_transform_edt(~up(solid)) <= OUTLINE * SCALE, 255, 0)
        if name == "neck": edge[(10 + PAD - t) * SCALE:, :, 3] = 0 # runs into the chest without a line
        at = lambda p: [(p[0] + PAD - l) * SCALE, (p[1] + PAD - t) * SCALE]
        meta[name] = {"size": [fill.shape[1], fill.shape[0]], "a": at(a), "b": at(b)}
        layers += [(name, "fill", fill), (name, "ink", edge)]
    W = 2000; x = y = row = 0; spots = []
    for name, kind, im in sorted(layers, key=lambda v: -v[2].shape[0]):
        h, w = im.shape[:2]
        if x + w > W: x, y, row = 0, y + row + 8, 0
        meta[name][kind] = [x, y]; spots.append((im, x, y)); x += w + 8; row = max(row, h)
    atlas = np.zeros((y + row, W, 4), np.uint8)
    for im, x, y in spots: atlas[y:y + im.shape[0], x:x + im.shape[1]] = im
    for limb in ("upper", "fore"): meta["far_" + limb] = meta["near_" + limb]
    return meta, Image.fromarray(atlas)

def one(who):
    parts, body = (FIRST[who][0](), FIRST[who][1]) if who in FIRST else other(who, MORE[who])
    lender = MORE.get(who, {}).get("upper_from") # a whole bare arm, where the sheet only shows a covered one
    if lender: parts["near_upper"] = other(lender, MORE[lender])[0]["near_upper"]
    lender = MORE.get(who, {}).get("fore_from") # a forearm and fist, where the sheet shows no hand
    if lender: parts["near_fore"] = other(lender, MORE[lender])[0]["near_fore"]
    parts["neck"] = neck(who, parts)
    swap = SWAPS.get(SHEETS[who]["number"], {})
    frames = [SHEETS[who]["frames"][swap.get(i, i)] for i in range(24)]
    Image.open(ROSTER + who + ".png").convert("RGBA").crop((0, 0, 1536, max(f[1] + f[3] for f in frames))).quantize(200, Image.Quantize.FASTOCTREE).save(OUT + who + "_original.png", optimize=True)
    meta, atlas = pack(parts)
    atlas.save(OUT + who + "_parts.png", optimize=True)
    return meta, body, frames

def main():
    names = [*FIRST, *MORE]
    with Pool() as pool: done = dict(zip(names, pool.map(one, names)))
    meta, bodies, frames = ({who: done[who][k] for who in names} for k in range(3))
    faces_sheet = Image.new("RGBA", (10 * 112, 6 * 112))
    for i, who in enumerate(PICKER):
        x, y, w, h, _ = SHEETS[who]["frames"][0]
        whole, _ = frame(who, 0, MORE.get(who, {}).get("gaps", ()), MORE.get(who, {}).get("paint", ()))
        face = Image.fromarray(whole).crop((PAD, PAD, PAD + min(w, 110), PAD + h))
        faces_sheet.paste(face, (i % 19 % 10 * 112 + (112 - face.width) // 2, (i // 19 * 2 + i % 19 // 10) * 112 + 110 - h), face)
    faces_sheet.quantize(250, Image.Quantize.FASTOCTREE).save(OUT + "portraits.png", optimize=True)
    json.dump({"order": PICKER, "parts": meta, "bodies": bodies, "original_frames": frames}, open(OUT + "parts.json", "w"), separators=(",", ":"), default=float)

if __name__ == "__main__":
    main()
