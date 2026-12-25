"""Makes the art of Tag-ani from the village's own pictures: art/village_map/harvest.png.
Rice is cut out of Indigo Clay's field, soil is ploughed from Olive Rattan's rows, and the
baskets and the year's banner are drawn here dot by dot. Run from godot-prototype.
Sheet, 480 x 260: rice 0,0 (six, 48 x 80) - stubble 0,84 (six, 48 x 16) - sheaf 300,0 -
basket 360,0 - banners 300,100 (four, 44 x 96) - soil 0,200 (440 x 56)."""
import numpy as np
from PIL import Image

MAP = "art/village_map/"
INK = (43, 24, 18, 255)
rnd = np.random.default_rng(4)
sheet = Image.new("RGBA", (480, 260))


def outline(im, color=INK):
    """One dark dot all around, like everything else in the village has."""
    a = np.array(im); solid = a[..., 3] > 0; grown = solid.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): grown |= np.roll(np.roll(solid, dy, 0), dx, 1)
    a[grown & ~solid] = color
    return Image.fromarray(a)


def tidy(keep, least):
    """Drops crumbs: groups of fewer than `least` dots that touch nothing."""
    from scipy.ndimage import label
    group, n = label(keep, np.ones((3, 3)))
    size = np.bincount(group.ravel()); size[0] = 0
    return size[group] >= least


row = np.array(Image.open(MAP + "ground1.png").convert("RGB")).astype(int)
R, G, B = row[..., 0], row[..., 1], row[..., 2]
plant = (G > B * 1.55) & (G > 62) & (G > R * .56) & ((G > R * .72) | (R > 150)) & (R - B > 38)
for n, at in enumerate((84, 119, 156, 197, 313, 352)): # six that stand well apart
    x0, x1, y0, y1 = at - 21, at + 21, 375, 448
    keep = plant[y0:y1, x0:x1].copy()
    X, Y = np.meshgrid(np.arange(x1 - x0) - 21, np.arange(y1 - y0))
    keep &= np.abs(X) < 7 + 14 * np.clip((73 - Y) / 30, 0, 1) # its own leaves, not the neighbour's
    r, g, b = (row[y0:y1, x0:x1, c] for c in range(3))
    keep &= (Y > 20) | ((r > 175) & (g > 95) & (b < 120)) # nothing of the fence behind
    keep &= Y > 4
    keep = tidy(keep, 30)
    tuft = np.zeros((80, 48, 4), np.uint8)
    tuft[4:4 + y1 - y0, 3:3 + x1 - x0, :3] = row[y0:y1, x0:x1]; tuft[4:4 + y1 - y0, 3:3 + x1 - x0, 3] = keep * 255
    whole = Image.fromarray(tuft)
    sheet.paste(outline(whole), (n * 48, 0))
    cut = whole.crop((9, 66, 39, 80)); low = Image.new("RGBA", (48, 16)); low.paste(cut, (9, 1))
    b = np.array(low); b[~tidy(b[..., 3] > 0, 12)] = 0; b[..., :3] = np.clip(b[..., :3] * [1.25, 1.02, .8], 0, 255) # dry stalks
    sheet.paste(outline(Image.fromarray(b)), (n * 48, 84))


def dots(w, h): return np.zeros((h, w, 4), np.uint8)


def put(a, mask, color): a[mask] = (*color, 255)


# A sheaf: stalks tied at the waist, ears hanging over.
a = dots(44, 56); Y, X = np.mgrid[:56, :44]; mid = 21.5
wide = np.where(Y < 30, 7 + (30 - Y) * .42, 7 + (Y - 30) * .34)
body = (np.abs(X - mid) < wide) & (Y > 9 + 5 * np.abs(np.sin(X * 1.1))) & (Y < 53)
shade = np.array([(151, 101, 33), (196, 141, 46), (229, 181, 72), (247, 214, 112)])
lean = ((X - mid) / wide * 9).round().astype(int)
light = np.clip(1.6 - (X - mid) / wide * 1.2 + np.array([.9, -.7, .3, -.4, .6])[lean % 5], 0, 3).round().astype(int)
a[body, :3] = shade[light][body]; a[body, 3] = 255
for k in range(46): # the ears
    x, y = int(mid + rnd.normal(0, 8)), int(rnd.uniform(6, 21))
    if abs(x - mid) < 16:
        for d, c in ((0, (255, 226, 120)), (1, (240, 176, 62)), (2, (198, 121, 40))): a[min(55, y + d), x] = (*c, 255)
band = (np.abs(X - mid) < 7.6) & (Y > 27) & (Y < 33)
put(a, band, (126, 62, 34)); put(a, band & (Y == 28), (176, 96, 52)); put(a, band & (Y == 32), (84, 40, 26))
keep = tidy(a[..., 3] > 0, 20); a[~keep] = 0
sheet.paste(outline(Image.fromarray(a)), (300, 0))

# A woven basket with rice in it.
a = dots(44, 40); Y, X = np.mgrid[:40, :44]
half = 17 - (Y - 14) * .22
pot = (Y >= 14) & (Y < 37) & (np.abs(X - mid) < half)
weave = ((X // 3 + Y // 3) % 2)
tone = np.array([(134, 82, 40), (181, 118, 58), (214, 152, 82)])
a[pot, :3] = tone[np.clip(1 + weave - (X > mid + 7).astype(int) - (Y > 32).astype(int), 0, 2)][pot]; a[pot, 3] = 255
heap = ((X - mid) / 15) ** 2 + ((Y - 14) / 9) ** 2 < 1
heap &= Y < 15
a[heap, :3] = shade[np.clip(3 - (rnd.random(heap.shape) < .3) - (X > mid + 6).astype(int), 0, 3)][heap]; a[heap, 3] = 255
rim = (Y >= 13) & (Y < 17) & (np.abs(X - mid) < 18)
put(a, rim, (206, 146, 78)); put(a, rim & (Y == 16), (134, 82, 40))
sheet.paste(outline(Image.fromarray(a)), (360, 0))

# How the year ended, on a cloth for everyone to see: loved, feared, respected, humbled.
CLOTH = (((236, 178, 62), (188, 120, 38), "sun"), ((176, 48, 36), (118, 28, 28), "teeth"), ((74, 92, 140), (46, 58, 98), "wave"), ((150, 116, 76), (108, 80, 54), "plain"))
for n, (light_, dark, mark) in enumerate(CLOTH):
    a = dots(44, 96); Y, X = np.mgrid[:96, :44]
    pole = (X >= 20) & (X < 24) & (Y > 3) & (Y < 93)
    put(a, pole, (142, 88, 46)); put(a, pole & (X == 20), (196, 134, 74)); put(a, pole & (X == 23), (92, 54, 32))
    bar = (Y >= 9) & (Y < 12) & (X > 5) & (X < 38); put(a, bar, (142, 88, 46)); put(a, bar & (Y == 9), (196, 134, 74))
    end = 58 - np.abs(X - mid) * .55
    cloth = (Y >= 12) & (Y < end) & (X > 8) & (X < 35)
    put(a, cloth, light_); put(a, cloth & (((X + (Y // 9)) % 9) < 2), tuple(int(c * .88) for c in light_)); put(a, cloth & (X > 31), dark)
    put(a, cloth & ((Y < 15) | (Y > end - 4)), dark)
    cx, cy = 21.5, 32; r = np.hypot(X - cx, Y - cy); cream = (250, 226, 164)
    if mark == "sun": put(a, cloth & ((r < 5) | ((r > 6.5) & (r < 10) & (np.abs(np.sin(np.arctan2(Y - cy, X - cx) * 4)) < .45))), cream)
    if mark == "teeth": put(a, cloth & (Y > 24) & (Y < 40) & ((Y - 24) % 8 > np.abs((X - 9) % 8 - 4) * 1.8), cream)
    if mark == "wave": put(a, cloth & (np.abs((Y - 32 + 2.5 * np.sin((X - 9) * .75)) % 7) < 2) & (Y > 24) & (Y < 41), cream)
    if mark == "plain": put(a, cloth & (np.abs(Y - 32) < 2) & (X > 12) & (X < 31), (206, 176, 124))
    sheet.paste(outline(Image.fromarray(a)), (300 + n * 44, 100))

# Ploughed soil: the crumbled edge of Olive Rattan's rows, row over row, darker between them.
edge = np.array(Image.open(MAP + "ground0.png").convert("RGB").crop((158, 371, 430, 381))).astype(float)
h, w, _ = edge.shape; soil = np.zeros((56, 440, 4), np.uint8)
for y in range(56):
    k = (y // 9) % 2; strip = edge[y % 9 + (h - 9) // 2]
    soil[y, :, :3] = np.clip(np.take(strip, (np.arange(440) + (y // 9) * 83) % w, 0) * (.72 + .06 * (y % 9) ** .7), 0, 255)
soil[..., 3] = 255
sheet.paste(Image.fromarray(soil), (0, 200))
sheet.save(MAP + "harvest.png")
