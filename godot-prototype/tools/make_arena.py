"""Draws the arena on the fighters' pixel grid: 960 x 640 art pixels, shown at Fighter.ART.
Writes art/arena_back.png (scenery), art/arena_front.png (what stands before the crowd)
and art/crowd.png + crowd.json (villagers). Run from godot-prototype after tools/cut_parts.py.

The scenery comes from art/arena_painting.webp, one colour per art pixel from a short
palette. The painted villagers are covered with leaves; living ones are drawn in the game.
"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
from scipy import ndimage as nd
from scipy.cluster.vq import kmeans2

INK = (8, 6, 8)
W, H = 960, 640
rnd = np.random.default_rng(7)

# --- What stands in front of the crowd: x, top, bottom of posts; the top rail between them.
POSTS = [(28, 238, 302), (55, 210, 267), (91, 92, 238), (139, 167, 212), (173, 112, 201), (186, 155, 199), (253, 100, 181), (264, 141, 181),
    (326, 128, 170), (319, 62, 140), (353, 66, 167), (390, 124, 166), (402, 78, 154), (446, 78, 163), (520, 78, 165), (561, 78, 158), (571, 123, 165),
    (601, 60, 167), (643, 130, 170), (655, 52, 172), (699, 141, 180), (708, 100, 180), (782, 159, 200), (795, 105, 205), (847, 178, 226),
    (890, 201, 255), (895, 97, 205), (926, 240, 293), (52, 134, 215)]
RAILS = [[(18, 402), (11, 380), (8, 350), (12, 325), (19, 290), (28, 246)], [(28, 247), (52, 221)], [(57, 213), (89, 195)], [(94, 191), (137, 176)], [(142, 172), (171, 165)], [(188, 160), (251, 149)], [(267, 147), (324, 139)],
    [(328, 138), (388, 134)], [(404, 129), (559, 129)], [(573, 133), (600, 135)], [(603, 135), (641, 138)], [(657, 139), (697, 145)], [(710, 149), (780, 163)],
    [(798, 168), (845, 184)], [(850, 186), (888, 206)], [(893, 212), (924, 243)], [(927, 247), (937, 280), (943, 320), (948, 352), (947, 380), (942, 402)]]
COVER = [ # roofs, hangings and the drape
    [(140, 78), (146, 73), (240, 62), (243, 68), (275, 92), (262, 98), (255, 106), (170, 110), (160, 114), (116, 107), (120, 98)],
    [(684, 98), (722, 64), (800, 74), (822, 85), (866, 114), (850, 112), (800, 118), (790, 112), (710, 108), (700, 102)],
    [(366, 78), (400, 55), (418, 42), (402, 41), (440, 28), (478, 20), (468, 9), (497, 9), (488, 20), (556, 43), (590, 77), (560, 83), (402, 83)],
    [(416, 78), (442, 78), (442, 118), (416, 118)], [(522, 78), (548, 78), (548, 118), (522, 118)], [(452, 76), (518, 76), (506, 88), (485, 94), (464, 88)]]
# Leaves grow over everything between this line and the rail.
TOP = [(0, 196), (18, 172), (45, 163), (62, 152), (84, 148), (100, 146), (116, 122), (140, 116), (170, 110), (256, 104), (330, 110), (345, 106), (395, 98), (404, 112), (446, 98), (520, 98), (560, 112), (566, 98), (595, 97),
    (640, 104), (700, 108), (712, 110), (795, 112), (826, 106), (838, 106), (872, 120), (886, 152), (905, 168), (930, 190), (946, 218), (960, 232)]
FLAGS = [(52, 138, "rust"), (91, 98, "cream"), (319, 66, "rust"), (353, 70, "cream"), (601, 64, "rust"), (655, 58, "cream"), (895, 104, "rust")]
OLD_FLAGS = [[(54, 139), (84, 160), (70, 200), (55, 170)], [(93, 98), (117, 120), (108, 160), (94, 140)], [(321, 66), (334, 76), (335, 114), (321, 98)], [(355, 74), (369, 84), (369, 118), (356, 104)],
    [(603, 68), (620, 78), (618, 116), (603, 100)], [(657, 58), (686, 70), (673, 114), (658, 92)], [(900, 106), (923, 124), (922, 180), (900, 156)]]

NEAR = [ # the people with their backs to us along the bottom, traced from the painting
    [(10, 474), (20, 470), (28, 474), (32, 488), (31, 498), (24, 503), (34, 512), (39, 525), (28, 528), (10, 522)],
    [(50, 512), (56, 497), (66, 494), (78, 496), (82, 508), (84, 516), (79, 530), (72, 534), (84, 540), (94, 556), (97, 570), (88, 582), (74, 575), (62, 560), (45, 545), (38, 535), (50, 530), (54, 522)],
    [(101, 556), (101, 544), (107, 541), (104, 533), (112, 526), (122, 525), (133, 530), (136, 542), (138, 550), (133, 560), (122, 565), (138, 572), (149, 588), (148, 594), (134, 604), (110, 618), (96, 612), (86, 588), (93, 574), (103, 566)],
    [(172, 570), (180, 550), (193, 541), (224, 541), (232, 546), (228, 560), (216, 572), (212, 580), (228, 594), (238, 610), (238, 640), (160, 640), (161, 610), (170, 594), (186, 586), (186, 579)],
    [(254, 588), (258, 580), (256, 572), (262, 564), (274, 561), (286, 563), (289, 576), (290, 590), (284, 598), (296, 604), (306, 622), (306, 640), (236, 640), (244, 612), (256, 602)],
    [(336, 566), (340, 552), (352, 546), (364, 547), (376, 552), (378, 564), (374, 580), (368, 590), (388, 578), (396, 572), (394, 552), (384, 542), (380, 534), (382, 526), (396, 524), (402, 530), (402, 544), (410, 566), (415, 582), (410, 600), (394, 640), (306, 640), (312, 616), (322, 600), (342, 592), (336, 580)],
    [(430, 584), (436, 580), (434, 572), (442, 566), (456, 564), (468, 568), (471, 582), (470, 594), (460, 602), (474, 608), (482, 614), (486, 640), (409, 640), (414, 622), (428, 606), (430, 594)],
    [(537, 578), (540, 566), (548, 558), (558, 557), (568, 562), (572, 578), (570, 590), (562, 600), (580, 610), (592, 622), (598, 640), (503, 640), (510, 622), (524, 608), (542, 602), (537, 590)],
    [(613, 585), (614, 574), (622, 564), (636, 561), (648, 566), (653, 580), (652, 594), (645, 602), (660, 608), (668, 622), (674, 640), (600, 640), (602, 626), (614, 612), (622, 602), (617, 596)],
    [(689, 576), (692, 564), (702, 560), (712, 562), (720, 570), (722, 584), (716, 594), (728, 604), (738, 620), (740, 640), (673, 640), (678, 620), (690, 606), (694, 596), (690, 586)],
    [(750, 550), (756, 541), (768, 538), (780, 542), (786, 556), (782, 570), (776, 576), (794, 584), (804, 600), (808, 625), (800, 630), (740, 636), (732, 612), (742, 592), (758, 580), (752, 566)],
    [(814, 560), (816, 546), (822, 538), (834, 536), (844, 542), (848, 555), (856, 562), (855, 580), (848, 590), (846, 610), (830, 616), (812, 608), (806, 592), (814, 578), (824, 574), (818, 570)],
    [(873, 495), (908, 491), (918, 500), (922, 518), (910, 520), (904, 530), (918, 538), (926, 552), (905, 560), (895, 580), (868, 590), (860, 580), (866, 560), (880, 540), (890, 532), (882, 515)],
    [(916, 504), (920, 490), (932, 484), (944, 488), (950, 500), (944, 512), (934, 520), (920, 512)]]


def near_row(art):
    """Cuts the bottom row out with ink round each one: they bob over their painted selves."""
    spots = []
    row = Image.new("RGBA", (1400, 130)); x = 0
    for points in NEAR:
        body = shape(points); ink = nd.binary_dilation(body, np.ones((3, 3))) & ~body
        cut = np.zeros((H, W, 4), np.uint8); cut[ink] = (*INK, 255); cut[body] = np.dstack([art, np.full((H, W), 255, np.uint8)])[body]
        ys, xs = np.nonzero(body | ink); box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
        row.paste(Image.fromarray(cut).crop(box), (x, 0)); spots.append([box[0], box[1], box[2] - box[0], box[3] - box[1], x]); x += box[2] - box[0] + 2
    row.crop((0, 0, x, 130)).save("art/crowd_near.png")
    return spots


def rgb(c): return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def shape(points):
    im = Image.new("L", (W, H)); ImageDraw.Draw(im).polygon(points, fill=255)
    return np.array(im) > 0


def palette(im, k, seed):
    """One short palette, with colour counted above brightness so the river stays blue."""
    a = np.array(im).reshape(-1, 3).astype(float)
    y = a.mean(1, keepdims=True); f = np.hstack([y, (a - y) * 1.9])
    pick = f[rnd.choice(len(f), 24000, replace=False)]
    c, _ = kmeans2(pick, k, minit="++", seed=seed, iter=18)
    near = np.zeros(len(f), int)
    for i in range(0, len(f), 40000):
        near[i:i + 40000] = ((f[i:i + 40000, None] - c[None]) ** 2).sum(2).argmin(1)
    out = np.clip(c[:, :1] + c[:, 1:] / 1.9, 0, 255)
    return out[near].round().astype(np.uint8).reshape(H, W, 3)


def painting():
    a = np.array(Image.open("art/arena_painting.webp").convert("RGB"))
    a = np.stack([nd.median_filter(a[..., c], 3) for c in range(3)], -1)
    b = Image.fromarray(a).resize((W, H), Image.BOX).filter(ImageFilter.UnsharpMask(1.2, 130, 2))
    return palette(ImageEnhance.Contrast(b).enhance(1.12), 88, 3)


def rod(im, a, b, half, tones, rings=()):
    """A bamboo pole from a to b with its outline and joints."""
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.array(b, float) - a; long = np.hypot(*d); d /= long
    t = (xx - a[0]) * d[0] + (yy - a[1]) * d[1]; u = -(xx - a[0]) * d[1] + (yy - a[1]) * d[0]
    if abs(d[1]) > abs(d[0]): u = -u * np.sign(d[1])
    on = (t >= -1) & (t <= long + 1) & (abs(u) <= half + 1.6); im[on] = INK
    core = (t >= 0) & (t <= long) & (abs(u) <= half)
    for lo, tone in ((-9, tones[0]), (-half * .35, tones[1]), (half * .4, tones[2])): im[core & (u >= lo)] = rgb(tone)
    for r in np.arange(9, long, 19): im[core & (abs(t - r) < .8)] = rgb(tones[3])
    return on


BAMBOO = ("#ffe27a", "#e39c40", "#9a5420", "#4a220f")


def leaves(source, zone):
    """Fills a zone with dark foliage patched together from the painting's own."""
    out = np.zeros((H, W, 3), np.uint8); done = np.zeros((H, W), bool)
    spots = [(150, 2), (330, 4), (380, 2), (500, 2), (0, 100), (120, 40), (520, 0)]
    for _ in range(5200):
        s = rnd.integers(12, 24); sx, sy = spots[rnd.integers(len(spots))]; sx += rnd.integers(0, 24); sy += rnd.integers(0, 12)
        x, y = rnd.integers(0, W - s), rnd.integers(40, 430 - s)
        if not zone[y:y + s, x:x + s].any(): continue
        yy, xx = np.mgrid[0:s, 0:s] - s / 2 + .5
        blob = np.hypot(xx, yy) + rnd.normal(0, .8, (s, s)) < s / 2
        out[y:y + s, x:x + s][blob] = source[sy:sy + s, sx:sx + s][blob]; done[y:y + s, x:x + s] |= blob
    out[~done] = (14, 24, 20)
    return (out * np.array([.5, .56, .6])).astype(np.uint8)


def scenery():
    art = painting()
    line = [p for r in RAILS for p in r]
    zone = shape(TOP + [(W, 402)] + line[::-1] + [(0, 402)])
    for f in OLD_FLAGS: zone |= shape(f)
    front = np.zeros((H, W), bool)
    # The fence and everything inside the ring.
    front |= shape([(0, 640), (0, 402)] + line + [(W, 402), (W, 640)])
    for c in COVER: front |= shape(c)
    for x, top, bottom in POSTS: front[top:bottom, x - 4:x + 5] = True
    dark = leaves(art, nd.binary_dilation(zone, iterations=3))
    ragged = nd.gaussian_filter(rnd.normal(0, 1, (H, W)), 2) * 9
    grown = nd.distance_transform_edt(~zone) < 1 + np.clip(ragged, 0, 4)
    back = art.copy(); back[grown & ~front] = dark[grown & ~front]
    # Clean poles over the painted hands and shirts.
    for r in RAILS:
        for a, b in zip(r, r[1:]): front |= rod(art, a, b, 2.4, BAMBOO)
    back[front] = art[front]
    ring = np.dstack([art, front.astype(np.uint8) * 255])
    ring[~front] = 0
    return back, ring, art


# --- Villagers ---------------------------------------------------------------

DATA = json.load(open("art/parts.json"))
SIX, SMALL = 6, 0.62 # stored size of the parts; villagers stand further off than the fighters
CW, CH, AT = 60, 82, (28, 62)
CLOTH = [("#e2c48c", "#b98f55", "#7a5630"), ("#5b5672", "#403b56", "#28243a"), ("#6f7337", "#4f5327", "#31351a"), ("#a04a30", "#75301f", "#481a13"),
    ("#c98c35", "#9a6222", "#603a14"), ("#6d4a37", "#4c3125", "#2e1c16"), ("#4b6a5c", "#344b41", "#1f2e28"), ("#8c3a4a", "#642734", "#3e1620")]
ARMS = { # upper and lower arm of the near and the far side, degrees from straight down, forwards positive
    "rest": ((18, 62), (28, 80)), "open": ((40, 112), (62, 128)), "shut": ((52, 118), (50, 118)),
    "up": ((-148, -168), (128, 152)), "high": ((-166, 174), (144, 172)), "gasp": ((34, 150), (46, 150))}
FRAMES = [("calm", "rest"), ("blink", "rest"), ("happy", "open"), ("happy", "shut"), ("cheer", "up"), ("cheer", "high"), ("talk", "gasp")]


def part(who, name, cloth=None):
    m = DATA["parts"][who][name]; x, y = m["fill"]; w, h = m["size"]
    im = np.array(ATLAS[who])[y:y + h, x:x + w].copy()
    if cloth is not None:
        c = im[..., :3].astype(float); hi, lo = c.max(2), c.min(2); light = c.mean(2)
        skin = (c[..., 0] > c[..., 1] * 1.28) & (c[..., 1] > c[..., 2] * 1.12) & (light > 78)
        tone = np.where(light > 120, 0, np.where(light > 62, 1, 2)); ramp = np.array([rgb(t) for t in cloth])
        on = (im[..., 3] > 0) & ~skin & (light > 22); im[..., :3][on] = ramp[tone][on]
    return Image.fromarray(im), np.array(m["a"], float), np.array(m["b"], float)


def place(canvas, piece, at, towards):
    """Turns a stored part about its first joint and lays it down, with ink round it."""
    im, a, b = piece; k = SMALL / SIX
    turn = np.arctan2(*(towards[::-1])) - np.arctan2(*((b - a)[::-1])); c, s = np.cos(turn), np.sin(turn)
    big = 4 # samples each way in a pixel
    kk = 1 / (k * big); ox, oy = at[0] * big, at[1] * big
    m = (c * kk, s * kk, a[0] - (c * ox + s * oy) * kk, -s * kk, c * kk, a[1] - (-s * ox + c * oy) * kk)
    f = np.array(im.transform((CW * big, CH * big), Image.AFFINE, m, Image.NEAREST)).astype(float)
    f = f.reshape(CH, big, CW, big, 4); al = f[..., 3:] / 255
    cover = al.mean((1, 3))[..., 0]; col = (f[..., :3] * al).sum((1, 3)) / np.maximum(al.sum((1, 3)), .001)
    solid = cover > .5
    ink = nd.binary_dilation(solid, np.ones((3, 3))) & ~solid
    canvas[ink] = (*INK, 255); canvas[solid] = np.dstack([col, np.full((CH, CW), 255)])[solid]


def way(degrees): return np.array([np.sin(np.radians(degrees)), np.cos(np.radians(degrees))])


def villager(who, cloth):
    body = DATA["bodies"][who]; parts = DATA["parts"][who]; hip = np.array(AT, float); rows = []
    chest, neck = part(who, "chest", cloth), part(who, "neck")
    upper, fore = part(who, "near_upper", cloth), part(who, "near_fore")
    for face, arms in FRAMES:
        im = np.zeros((CH, CW, 4)); near, far = ARMS[arms]
        lift = np.array([0, -1.0 if face == "cheer" else 0])
        def arm(joint, angles):
            at = hip + np.array(joint) * SMALL + lift; reach = SMALL * (1.35 if face == "cheer" else 1.0)
            elbow = at + way(angles[0]) * body["upper"] * reach
            return [(upper, at, way(angles[0])), (fore, elbow, way(angles[1]))]
        for p in arm(body["far"], far): place(im, *p)
        place(im, chest, hip + lift, np.array([0, -1.0]))
        low = int(AT[1] + lift[1]) - 3 # the shirt goes on down behind the fence, however high they jump
        xs = np.nonzero(im[low, :, 3] > 0)[0]; a, b = xs.min(), xs.max()
        for x in range(a, b + 1):
            tone = INK if x in (a, b) else rgb(cloth[0 if x < a + 4 else (2 if x > b - 5 else 1)])
            im[low + 1:, x] = (*tone, 255)
        joint = hip + np.array(body["neck"]) * SMALL + lift
        behind = arms in ("up", "high")
        if behind:
            for p in arm(body["near"], near): place(im, *p)
        place(im, neck, joint + (0, 2), np.array([0, -1.0]))
        place(im, part(who, "head_" + face), joint, np.array([.05, -1.0]))
        if not behind:
            for p in arm(body["near"], near): place(im, *p)
        a = im[..., :3].round().astype(np.uint8)
        rows.append(np.dstack([a, im[..., 3].astype(np.uint8)]))
    return np.hstack(rows)


def main():
    back, front, art = scenery()
    Image.fromarray(back).save("art/arena_back.png"); Image.fromarray(front).save("art/arena_front.png")
    global ATLAS
    who = [i for i in DATA["parts"] if not i.startswith("datu")]
    who = [who[i] for i in rnd.permutation(len(who))][:36]
    ATLAS = {i: Image.open(f"art/{i}_parts.png").convert("RGBA") for i in who}
    sheet = np.vstack([villager(i, CLOTH[n % len(CLOTH)]) for n, i in enumerate(who)])
    im = Image.fromarray(sheet); im.save("art/crowd.png")
    json.dump({"cell": [CW, CH], "foot": AT, "people": len(who), "rails": RAILS, "flags": FLAGS, "near": near_row(art)}, open("art/crowd.json", "w"))
    print(im.size)


if __name__ == "__main__": main()
