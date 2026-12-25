"""Everyone's walk through the village, from their own village sheets
(art/sprites/unified/village): steadied, stepping with both feet, and with a drawn
in-between after every pose; the last column stands. Three views; walking left is walking right mirrored.
Needs pillow, numpy, scipy, opencv. From godot-prototype: python3 tools/make_walkers.py [ids]"""
import json, os, sys
import cv2
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd

SHEETS, OUT = "../art/sprites/unified/village/", "art/village/"
W, H, FOOT = 208, 232, 222  # working cell at the size of the sheets
VIEWS = (0, 1, 3)  # front, back, right
KNEES = {"indigo-clay-brawler-a": VIEWS, "indigo-clay-spear-a": (0,), "datu-2": (1,)}  # views where they lift a knee high in every pose


def poses(im, info):
    """The eight poses of a view, each clear of stray bits, standing on FOOT."""
    out = []
    for k in range(8):
        x, y = round(k * info["cw"]), round(info["row"] * info["ch"])
        a = np.array(im.crop((x, y, round(x + info["cw"]), round(y + info["ch"])))); solid = a[..., 3] > 110
        label, n = nd.label(nd.binary_dilation(solid, iterations=2)); size = nd.sum(solid, label, range(1, n + 1))
        keep = np.isin(label, 1 + np.nonzero(size > size.max() * .02)[0]) & solid; a[~keep] = 0; a[keep, 3] = 255
        rows = np.nonzero(keep.any(1))[0]; cols = np.nonzero(keep[rows[0]:rows[0] + (rows[-1] - rows[0]) // 2].any(0))[0]
        out.append(place(a, (cols[0] + cols[-1]) // 2, rows[-1]))
    return out


def place(a, cx, foot):
    cell = np.zeros((H, W, 4), "uint8"); dx, dy = W // 2 - cx, FOOT - foot
    ys, xs = np.nonzero(a[..., 3]); ys2, xs2 = ys + dy, xs + dx; ok = (ys2 >= 0) & (ys2 < H) & (xs2 >= 0) & (xs2 < W)
    cell[ys2[ok], xs2[ok]] = a[ys[ok], xs[ok]]
    return cell


def moved(a, dx, dy=0):
    return cv2.warpAffine(a, np.float32([[1, 0, dx], [0, 1, dy]]), (W, len(a)), flags=cv2.INTER_NEAREST)


def flat(a):
    """The figure over the ground colour, for comparing."""
    m = a[..., 3:] / 255
    return (a[..., :3] * m + np.array([70, 130, 200]) * (1 - m)).astype("uint8")


def steady(cells):
    """Heads and shoulders stay in line from pose to pose."""
    top = min(np.nonzero(c[..., 3].any(1))[0][0] for c in cells); half = (top + FOOT) // 2
    grey = [cv2.cvtColor(flat(c), cv2.COLOR_RGB2GRAY).astype("float32") for c in cells]; out = [cells[0]]
    for k in range(1, 8):
        best = min(((np.abs(moved(grey[k], dx, dy)[top:half, 20:-20] - grey[0][top:half, 20:-20]).mean(), abs(dx), dx) for dx in range(-14, 15) for dy in range(-8, 9, 2)))
        out.append(moved(cells[k], best[2]))
    return out


def feet(c):
    """Which side the standing foot is on, from -1 to 1."""
    rows = c[FOOT - 7:FOOT + 1, :, 3] > 0; xs = np.nonzero(rows)[1]
    return (xs.mean() - W / 2) / 12


def both_feet(cells, shaft):
    """Seen from the front or behind, many sheets only ever step with one foot. The
    second half of the walk then gets the first half's legs, mirrored."""
    side = [feet(c) for c in cells]; first, second = np.mean(side[:4]), np.mean(side[4:])
    if first * second < 0 and abs(first - second) > .5:
        return cells, False
    top = np.nonzero(cells[0][..., 3].any(1))[0][0]; tall = FOOT - top
    side = np.abs(np.arange(W) - W / 2 + .5); near = side < tall * (.135 if shaft else .26)
    full = np.mean([(c[int(FOOT - tall * .24):FOOT - 5, :, 3] > 0).mean(0) for c in cells], 0) * (side > tall * .14)
    old = slice(None) if not shaft else near | ((np.arange(W) < W / 2) == (full.argmax() >= W / 2)) # everything but the staff's side
    own = [c.copy() for c in cells]
    for c in own: c[:, ~near] = 0 # the walk without a spear or staff
    flip = [c[:, ::-1] for c in own]
    def cost(y, by): # where the mirrored legs join best
        c = 0
        for k in range(4):
            a, b = own[k + 4][y - 2:y + 2], moved(flip[k][y - 2:y + 2], by) if by else flip[k][y - 2:y + 2]; one, two = a[..., 3] > 0, b[..., 3] > 0; both = one & two
            c += (one ^ two).sum() + (np.abs(a[both][:, :3].astype(int) - b[both][:, :3]).mean() * .5 if both.any() else 9e3)
        return c + abs(by) * 1.5
    seam, by = min(((y, d) for y in range(int(FOOT - tall * .28), int(FOOT - tall * .07), 2) for d in range(-24, 25, 2)), key=lambda t: cost(*t)); out = cells[:4]
    for k in range(4):
        c = cells[k + 4].copy(); legs = moved(flip[k], by); c[seam:, old] = 0; use = (legs[..., 3] > 0) & near; use = nd.binary_opening(use, np.ones((6, 6))) & use; use[:seam] = False; c[use] = legs[use]; out.append(tidy(c))
    return out, True


def standing(cells, view, shaft, high=False):
    """Both feet on the ground: the planted leg twice, mirrored from the front and
    behind, a step back and in shade from the side."""
    top = np.nonzero(cells[0][..., 3].any(1))[0][0]; tall = FOOT - top; side = np.arange(W) - W / 2 + .5; best = None
    far = np.mean([(c[int(FOOT - tall * .24):FOOT - 5, :, 3] > 0).mean(0) for c in cells], 0) * (np.abs(side) > tall * .14); staff = np.zeros(W, bool)
    if shaft: staff = np.abs(np.arange(W) - far.argmax()) < 7
    near = (np.abs(side) < tall * .3) & ~staff
    if shaft: near &= (side < far.argmax() - W / 2) == (far.argmax() > W / 2)
    for c in cells:
        ground = np.nonzero(c[FOOT - 4:FOOT + 1, :, 3].any(0) & near)[0]
        if len(ground) < 8 or np.ptp(ground) > tall * .3: continue
        lo, hi = ground[0], ground[-1]; mid = (lo + hi) / 2 - W / 2
        for y in range(int(FOOT - tall * (.36 if high else .24)), int(FOOT - tall * (.27 if high else .1)), 2):
            leg = np.zeros_like(c); leg[y - 2:, lo - 1:hi + 2] = c[y - 2:, lo - 1:hi + 2]; leg[:, staff] = 0; wide = c[y - 2:y + 2]
            for apart in range(6, 22, 2):
                if view == 3:
                    back = moved(leg, -apart); shade = back.copy(); shade[..., :3] = shade[..., :3] * .72; both = np.where(leg[..., 3:] > 0, leg, shade); worse = abs(apart - 12) * 2
                else:
                    step = moved(leg, round((apart if mid > 0 else -apart) - mid)); both = np.where(step[..., 3:] > 0, step, step[:, ::-1]); worse = abs(apart - (hi - lo) / 2 - 1) * 4
                one, two = (wide[..., 3] > 0) & near, (both[y - 2:y + 2][..., 3] > 0) & near; m = one & two
                score = (one ^ two).sum() * (.5 if view == 3 else 1) + (np.abs(wide[m][:, :3].astype(int) - both[y - 2:y + 2][m][:, :3]).mean() * .4 if m.any() else 9e3) + worse
                if best is None or score < best[0]: best = score, c, both, y
    if best is None: return cells[0]
    _, c, both, y = best; out = c.copy(); out[y:, ~staff] = 0; use = (both[..., 3] > 0) & ~staff; use[:y] = False; out[use] = both[use]
    return tidy(out)


def tidy(c):
    """Without crumbs."""
    label, n = nd.label(nd.binary_dilation(c[..., 3] > 0)); size = nd.sum(c[..., 3] > 0, label, range(1, n + 1)); c[~np.isin(label, 1 + np.nonzero(size > size.max() * .02)[0])] = 0
    return c


def between(a, b):
    """The pose halfway from a to b, or None when it would smear."""
    ga, gb = (cv2.cvtColor(flat(c), cv2.COLOR_RGB2GRAY) for c in (a, b)); dis = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); dis.setFinestScale(0)
    gx, gy = np.meshgrid(np.arange(W, dtype="float32"), np.arange(H, dtype="float32")); warped = []
    for one, two, c in ((ga, gb, a), (gb, ga, b)):
        f = cv2.medianBlur(dis.calc(one, two, None), 5); f = -f / 2 # small moves: the way back is about the same
        pre = c.astype("float32"); pre[..., :3] *= pre[..., 3:] / 255
        warped.append(cv2.remap(pre, gx + f[..., 0], gy + f[..., 1], cv2.INTER_LINEAR))
    torn = (np.abs(warped[0][..., 3] - warped[1][..., 3]) > 128)[FOOT - 60:]; torn = nd.binary_opening(torn, np.ones((3, 3))).sum()
    if torn > 70: return None
    alpha = (warped[0][..., 3] + warped[1][..., 3]) / 2; pick = np.abs(warped[0] - warped[1]).sum(2) > 150
    mix = (warped[0] + warped[1]) / 2; mix[pick] = np.where(warped[0][pick][:, 3:] >= warped[1][pick][:, 3:], warped[0][pick], warped[1][pick])
    solid = alpha > 120; out = np.zeros((H, W, 4), "uint8"); out[solid, :3] = np.clip(mix[solid, :3] / np.maximum(mix[solid, 3:] / 255, .3), 0, 255); out[solid, 3] = 255
    return tidy(out)


def small(c):
    """Half size, with crisp edges and a dark outline."""
    a = c.astype(float); al = a[..., 3:] / 255; pool = lambda v: v.reshape(H // 2, 2, W // 2, 2, -1).mean((1, 3)); m = pool(al); col = pool(a[..., :3] * al) / np.maximum(m, 1e-3)
    solid = m[..., 0] >= .5; out = np.zeros((H // 2, W // 2, 4), "uint8"); out[..., :3] = np.array(Image.fromarray(np.clip(col, 0, 255).astype("uint8")).filter(ImageFilter.UnsharpMask(1, 60, 0))); out[..., 3] = solid * 255; out[~solid] = 0
    return out


def thrifty(sheet):
    """No more colours than pixel art needs."""
    solid = sheet[..., 3] > 0; im = Image.fromarray(sheet[solid][None, :, :3]); few = np.array(im.quantize(72, Image.MAXCOVERAGE, kmeans=3, dither=0).convert("RGB"))[0]
    sheet[solid, :3] = few; return sheet


def walker(who, data):
    im = Image.open(SHEETS + who + ".png").convert("RGBA"); rows = []; fixed = []; missed = 0
    for v in VIEWS:
        info = data[who]["rows"][v]; cells = steady(poses(im, info)); shaft = who == "datu-1" or "-spear-" in who or "-staff-" in who
        if v != 3:
            cells, did = both_feet(cells, shaft); fixed.append(did)
        full = []
        for k in range(8):
            mid = between(cells[k], cells[(k + 1) % 8]); missed += mid is None; full += [cells[k], cells[k] if mid is None else mid]
        full.append(standing(cells, v, shaft, v in KNEES.get(who, ())))
        rows.append(np.hstack([small(c) for c in full]))
    return thrifty(np.vstack(rows)), fixed + [missed]


if __name__ == "__main__":
    s = open(SHEETS + "frames.js").read(); data = json.loads(s[s.index("{"):s.rindex("}") + 1]); os.makedirs(OUT, exist_ok=True)
    for who in sys.argv[1:] or data:
        sheet, fixed = walker(who, data); Image.fromarray(sheet).save(OUT + who + ".png", optimize=True); print(who, sheet.shape, fixed, os.path.getsize(OUT + who + ".png"))
