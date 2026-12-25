"""Turns the live game's own fighter sprites into jointed parts for the prototype.
Repairs pixels that were erased from the sprites, paints what was hidden behind
arms and clothes, and draws extra mouths and eyes into the original faces.
Needs pillow, numpy, scipy. Run from the repository root:
    python3 godot-prototype/tools/cut_parts.py"""
import json
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROSTER, OUT, SCALE, PAD = "art/sprites/unified/roster/", "godot-prototype/art/", 6, 14
INK = (6, 4, 6)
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

def disc(im, at, r):
    y, x = np.mgrid[:im.shape[0], :im.shape[1]]
    area = ((x + .5 - PAD - at[0]) ** 2 + (y + .5 - PAD - at[1]) ** 2 <= r * r) & (im[..., 3] == 0)
    nearest(im, area, (im[..., 3] > 0) & (lum(im) > 60))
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

def main():
    path = OUT + "parts.json"
    frames, meta = json.load(open(path))["original_frames"], {}
    for who, parts in (("blade", blade()), ("spear", spear())):
        meta[who], layers = {}, []
        for name, (im, a, b) in parts.items():
            solid = im[..., 3] > 127
            ys, xs = np.nonzero(solid); t, l = max(0, ys.min() - 3), max(0, xs.min() - 3)
            im, solid = im[t:ys.max() + 4, l:xs.max() + 4], solid[t:ys.max() + 4, l:xs.max() + 4]
            up = lambda v: v.repeat(SCALE, 0).repeat(SCALE, 1)
            fill = up(im.copy())
            edge = np.zeros_like(fill); edge[..., :3] = INK
            edge[..., 3] = np.where(nd.distance_transform_edt(~up(solid)) <= 1.6 * SCALE, 255, 0)
            at = lambda p: [(p[0] + PAD - l) * SCALE, (p[1] + PAD - t) * SCALE]
            meta[who][name] = {"size": [fill.shape[1], fill.shape[0]], "a": at(a), "b": at(b)}
            layers += [(name, "fill", fill), (name, "ink", edge)]
        W = 2000; x = y = row = 0; spots = []
        for name, kind, im in sorted(layers, key=lambda v: -v[2].shape[0]):
            h, w = im.shape[:2]
            if x + w > W: x, y, row = 0, y + row + 8, 0
            meta[who][name][kind] = [x, y]; spots.append((im, x, y)); x += w + 8; row = max(row, h)
        atlas = np.zeros((y + row, W, 4), np.uint8)
        for im, x, y in spots: atlas[y:y + im.shape[0], x:x + im.shape[1]] = im
        Image.fromarray(atlas).save(OUT + who + "_parts.png", optimize=True)
        for limb in ("upper", "fore"): meta[who]["far_" + limb] = meta[who]["near_" + limb]
    json.dump({"parts": meta, "original_frames": frames}, open(path, "w"), indent=1, default=float)

if __name__ == "__main__":
    main()
