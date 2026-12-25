"""The figures of everyone in the village, from their own full-size sheets
(art/sprites/unified/village, and the three helpers' from the exports). Each gets four
cells: standing front, standing back, the side view without legs, and one leg. The game
moves them by their joints (scripts/villager.gd), so there are no poses to flip between.
art/village/figures.json says where the joints are.
Needs pillow, numpy, scipy, opencv. From godot-prototype: python3 tools/make_walkers.py [ids]"""
import json, os, sys
import cv2
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd

SHEETS, OUT = "../art/sprites/unified/village/", "art/village/"
W, H, FOOT = 208, 232, 222  # one cell, at the full size of the live sheets
VIEWS = (0, 1, 3)  # front, back, right
KNEES = {"indigo-clay-brawler-a": VIEWS, "indigo-clay-spear-a": (0,), "datu-2": (1,)}  # views where they lift a knee high in every pose

STAVES = {"datu-1": (79, 97)}  # carried on the near side
HEMS = {"garden-tender": (3, 53), "healer": (3, 41), "requests": (3, 43), "datu-1": (1, 31)}  # pose, and how far the hem is from the bottom
LEGS = {"datu-1": "indigo-clay-archer-b", "olive-rattan-spear-a": "olive-rattan-archer-b", "olive-rattan-spear-b": "olive-rattan-skirmisher-b",
        "olive-rattan-staff-a": "olive-rattan-heavy-b", "olive-rattan-staff-b": "olive-rattan-skirmisher-b", "indigo-clay-spear-a": "indigo-clay-skirmisher-a",
        "indigo-clay-spear-b": "indigo-clay-archer-b", "indigo-clay-staff-a": "indigo-clay-blade-a", "indigo-clay-staff-b": "indigo-clay-archer-b",
        "rust-sand-spear-a": "rust-sand-archer-b", "rust-sand-spear-b": "rust-sand-shield-a", "rust-sand-staff-a": "rust-sand-archer-a", "rust-sand-staff-b": "rust-sand-shield-b",
        "garden-tender": "olive-rattan-skirmisher-b", "healer": "olive-rattan-skirmisher-b", "requests": "olive-rattan-skirmisher-b"}  # a staff hides part of theirs: a clan mate's, to their height


BOOK = open(SHEETS + "frames.js").read(); DATA = json.loads(BOOK[BOOK.index("{"):BOOK.rindex("}") + 1])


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
    if shaft: staff = np.abs(np.arange(W) - far.argmax()) < 12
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



def runs(row):
    """Stretches of filled pixels, as (first, last)."""
    label, n = nd.label(row); return [(xs[0], xs[-1]) for xs in (np.nonzero(label == i)[0] for i in range(1, n + 1))]


def free_staff(cells, tall):
    """The pose whose staff stands clear in front of the legs, and the staff's columns there."""
    best = None
    for k, c in enumerate(cells):
        last = [r[-1] for r in (runs(c[y, :, 3] > 0) for y in range(FOOT - int(tall * .2), FOOT - int(tall * .07))) if len(r) > 1]
        if not last: continue
        lo, hi = np.median(last, 0); good = [r for r in last if abs(r[0] - lo) < 3 and abs(r[1] - hi) < 3]
        if 4 <= hi - lo <= 20 and (best is None or len(good) > best[0]): best = len(good), k, int(lo) - 1, int(hi) + 1
    return best[1:]


def side_parts(cells, who, shaft):
    """The body without legs, and the front leg from the widest stride."""
    top = np.nonzero(cells[0][..., 3].any(1))[0][0]; tall = FOOT - top; best = None; free = None
    if who in HEMS:
        k, up = HEMS[who]; hem = H - up; c = cells[k]; leg = c.copy(); leg[:hem + 2] = 0; keep = None
        if who in STAVES: keep = slice(*STAVES[who]); leg[:, :keep.stop + 12] = 0
        return close(c, hem, keep, c), tidy(leg), hem, tall, k
    if shaft and who not in STAVES: free = free_staff(cells, tall)
    for k, c in enumerate(cells):
        body = c[..., 3] > 0
        if who in STAVES: body[:, slice(*STAVES[who])] = False
        elif shaft: # the staff ends on the instep; take it off above that
            right = int(np.median([np.nonzero(body[y])[0][-1] for y in range(FOOT - int(tall * .3), FOOT - int(tall * .2))])); body[:FOOT - int(tall * .085), right - (free[2] - free[1]) + 1:] = False
        for y in range(FOOT - int(tall * .06), FOOT - int(tall * .42), -1): # the gap between the legs ends at the hem
            if len([r for r in runs(body[y]) if r[1] - r[0] > 4]) < 2: break
        hem = y + 1; part, n = nd.label(body[hem + 2:FOOT + 1]); found = []
        for i in range(1, n + 1):
            ys, xs = np.nonzero(part == i)
            if ys.max() + hem + 2 > FOOT - tall * .07 and len(ys) > 60: found.append((xs.mean(), i))
        if len(found) < 2: continue
        found.sort(); score = found[-1][0] - found[0][0] + (FOOT - hem) * .8
        if best is None or score > best[0]: best = score, k, hem, part, found
    if best is None: return None
    _, k, hem, part, found = best; c = cells[k]; leg = np.zeros_like(c); m = np.zeros((H, W), bool); m[hem + 2:FOOT + 1] = part == found[-1][1]; leg[m] = c[m]; line = dark(c)
    if shaft and who not in STAVES: # the shin's own edge where the staff was
        for y in range(hem + 2, FOOT - int(tall * .085)):
            xs = np.nonzero(leg[y, :, 3])[0]
            if len(xs): leg[y, xs[-1] - 1:xs[-1] + 1, :3] = line
        body, keep, k = cells[free[0]], slice(free[1], free[2] + 1), free[0]
        return close(body, hem, keep, body), leg, hem, tall, k
    legs = np.zeros((H, W), bool); legs[hem + 2:FOOT + 1] = np.isin(part, [f[1] for f in found]); legs[hem - 4:hem + 2] = legs[hem + 2:hem + 8].any(0) # and the stumps under the hem
    keep = slice(*STAVES[who]) if who in STAVES else None
    return close(c, hem, keep, c, legs), leg, hem, tall, k


def dark(c):
    return np.percentile(c[c[..., 3] > 0][:, :3], 2, axis=0).astype("uint8")


def close(c, hem, keep, whole, legs=None):
    """Takes the legs off and gives the hem an outline of its own."""
    body = c.copy(); gone = legs
    if gone is None: gone = np.zeros((H, W), bool); gone[hem + 2:] = True
    gone = gone & (c[..., 3] > 0)
    if keep is not None: gone[:, keep] = False
    body[gone] = 0; edge = gone & nd.binary_dilation(body[..., 3] > 0, np.ones((3, 1)))
    if keep is not None: edge[:, max(0, keep.start - 2):keep.stop + 2] = False
    for y, x in zip(*np.nonzero(edge)): # the same cloth in deep shade
        above = next((body[j, x, :3] for j in (y - 1, y - 2, y - 3) if whole[j, x, 3] and not gone[j, x]), dark(whole)); body[y, x] = [*(above * .4).astype("uint8"), 255]
    return tidy(body)


def joints(leg, y0, tall):
    """The ankle (where the shin meets the foot), the middle of the shin at its top, and
    the undersides of heel and toe: the foot may be drawn tilted."""
    solid = leg[..., 3] > 0; rows = {y: r for y in range(y0, FOOT + 1) if (r := np.nonzero(solid[y])[0]).size}
    thin = np.median([np.ptp(rows[y]) for y in list(rows)[:4]])
    foot = next((y for y in rows if y > FOOT - tall * .2 and all(np.ptp(rows[j]) > thin * 1.3 + 2 for j in range(y, min(y + 4, max(rows) + 1)) if j in rows)), FOOT - int(tall * .08))
    foot = min(foot, FOOT - int(tall * .06)); foot = max(foot, y0 + 2); row = rows[foot]; shin = [y for y in rows if y < foot] or [y0]
    # The sole: the underside from heel to toe, without the steep backs of both.
    down = np.nonzero(solid[foot:].any(0))[0]; low = [(int(x), int(foot + np.nonzero(solid[foot:, x])[0][-1])) for x in down]; hull = []
    for p in low:
        while len(hull) > 1 and (hull[-1][0] - hull[-2][0]) * (p[1] - hull[-2][1]) - (hull[-1][1] - hull[-2][1]) * (p[0] - hull[-2][0]) >= 0: hull.pop()
        hull.append(p)
    flat_ = [e for e in zip(hull, hull[1:]) if abs(e[1][1] - e[0][1]) < .62 * (e[1][0] - e[0][0])]; (x0, y0_), (x1, y1_) = flat_[0][0], flat_[-1][1]
    return [float(rows[shin[-1]].mean()), int(foot), float(rows[y0].mean()), x0, y0_, x1, y1_]


def hip(body, hem, shaft):
    """The middle of the clothes just above the hem."""
    wide = [max(runs(body[y, :, 3] > 0), key=lambda r: r[1] - r[0]) for y in range(hem - 14, hem - 5)]; return float(np.median([sum(r) / 2 for r in wide]))


def fill_up(leg, hem, tall):
    """A thigh behind the skirt: the shin's rows carried on upward."""
    out = leg.copy(); wide = {y: r for y in range(hem + 2, FOOT - int(tall * .085)) if (r := np.nonzero(leg[y, :, 3])[0]).size > 5}
    if not wide: wide = {y: r for y in range(hem + 2, FOOT) if (r := np.nonzero(leg[y, :, 3])[0]).size > 5}
    thin = min(np.ptp(r) for r in wide.values()); limit = max(thin * 1.4, tall * .1)
    y0 = next(y for y in wide if all(np.ptp(wide[j]) <= limit for j in range(y, min(y + 3, max(wide) + 1)) if j in wide)); row = leg[y0 + 1]
    out[:y0] = 0
    for y in range(y0 - 1, y0 - int(tall * .2), -1): out[y] = row
    return out, y0


def whole_staff(out, cells):
    """Seen from the front or behind: the staff from the pose that shows all of it."""
    top = np.nonzero(cells[0][..., 3].any(1))[0][0]; tall = FOOT - top; high = range(FOOT - int(tall * .3), FOOT + 4); best = None
    far = np.mean([(c[FOOT - int(tall * .24):FOOT - 5, :, 3] > 0).mean(0) for c in cells], 0) * (np.abs(np.arange(W) - W / 2) > tall * .14); at = int(far.argmax())
    for c in cells:
        found = {y: r for y in high for r in runs(c[y, :, 3] > 0) if r[0] <= at <= r[1] and 5 <= r[1] - r[0] <= 18}
        if best is None or len(found) > len(best[1]): best = c, found
    c, found = best; lo, hi = (int(np.median([r[k] for r in found.values()])) for k in (0, 1)); own = {y: r for y, r in found.items() if abs(r[0] - lo) < 4 and abs(r[1] - hi) < 4}
    right = at > W / 2
    for y in high:
        near = [r for r in runs(out[y, :, 3] > 0) if r[1] >= lo - 2 and r[0] <= hi + 2]
        if y not in own and y < max(own): y0 = min(own, key=lambda j: abs(j - y)); a, b = own[y0]; strip = c[y0, a:b + 1]
        elif y in own: a, b = own[y]; strip = c[y, a:b + 1]
        else: a, b, strip = lo, hi, None
        for r in near:
            if r[1] - r[0] < 20: out[y, r[0]:r[1] + 1] = 0 # what there was of it
        if strip is not None: out[y, a:b + 1] = strip
    return tidy(out)


def figure(who, cells, shaft):
    out = []; info = {"staff": bool(shaft)}
    for v in (0, 1):
        c = cells[v] if shaft else both_feet(cells[v], False)[0]; c = standing(c, v, shaft, v in KNEES.get(who, ())); out.append(whole_staff(c, cells[v]) if shaft else c)
    parts = side_parts(cells[2], who, shaft)
    if parts is None: raise SystemExit(who + ": no stride to take a leg from")
    body, leg, hem, tall, k = parts
    if who in LEGS: # another's leg, to their own height
        lender = LEGS[who]; _, leg, h2, t2, _ = side_parts(steady(poses(Image.open(SHEETS + lender + ".png").convert("RGBA"), DATA[lender]["rows"][3])), lender, False)
        k2 = tall / t2 * (.9 if who in HELPERS else 1); a = leg.astype("float32"); a[..., :3] *= a[..., 3:] / 255
        a = cv2.warpAffine(a, np.float32([[k2, 0, W / 2 * (1 - k2)], [0, k2, FOOT * (1 - k2)]]), (W, H), flags=cv2.INTER_LINEAR); m = a[..., 3] > 127
        leg = np.zeros((H, W, 4), "uint8"); leg[m, :3] = np.clip(a[m, :3] / (a[m, 3:] / 255), 0, 255); leg[m, 3] = 255; joint_hem = int(FOOT - (FOOT - h2) * k2)
    else: joint_hem = hem
    thigh, y0 = fill_up(leg, joint_hem, tall); leg[:y0] = 0; info |= {"tall": int(tall), "hem": int(hem), "top": int(y0), "ankle": joints(leg, y0, tall), "from": int(k), "hip": hip(body, hem, shaft)}
    if who in HELPERS: info["size"] = .86 # these three were drawn larger
    return np.hstack(out + [body, thigh]), info


def thrifty(sheet):
    """No more colours than pixel art needs."""
    solid = sheet[..., 3] > 0; im = Image.fromarray(sheet[solid][None, :, :3]); sheet[solid, :3] = np.array(im.quantize(96, Image.MAXCOVERAGE, kmeans=3, dither=0).convert("RGB"))[0]
    sheet[solid, 3] = 255; return sheet


def helper(who):
    """The three helpers only exist at half size: six steps in each view."""
    im = Image.open(HELPERS[who]).convert("RGBA"); views = []
    for v in range(3):
        row = []
        for k in range(6):
            c = im.crop((k * 104, v * 116, k * 104 + 104, v * 116 + 116)); a = np.array(c).astype(float); a[..., :3] *= a[..., 3:] / 255
            a = cv2.resize(a, (W, H), interpolation=cv2.INTER_CUBIC); m = a[..., 3] > 127; b = np.zeros((H, W, 4), "uint8"); b[m, :3] = np.clip(a[m, :3] / (a[m, 3:] / 255), 0, 255); b[m, 3] = 255
            row.append(place(b, W // 2, np.nonzero(m.any(1))[0][-1]))
        views.append(steady(row + row[:2]))
    return views


# Neighbours, cut from the full-size people the live village was drawn from: the sheet, the row,
# how far the hem is from the soles (a part of the height), and for the children other cloth.
SOURCES = "../art/sprites/unified/sources/citizens-%s.png"
CITIZENS = {"elder": ("a", 0, .185, None), "potter": ("a", 2, .185, None), "fisher": ("b", 0, .25, None), "weaver": ("b", 1, .165, None),
            "child-a": ("b", 1, .165, "red"), "child-b": ("b", 0, .25, "moss")}


def citizen(who):
    """Five standing views in a row; front, side and back are the first, third and last."""
    page, row, up, cloth = CITIZENS[who]; im = np.array(Image.open(SOURCES % page).convert("RGBA")); solid = im[..., 3] > 110
    label, n = nd.label(nd.binary_dilation(solid, iterations=2)); found = [(s, i + 1) for i, s in enumerate(nd.find_objects(label)) if (label[s] == i + 1).sum() > 4000]
    found.sort(key=lambda f: f[0][0].start); five = sorted(found[row * 5:row * 5 + 5], key=lambda f: f[0][1].start); cells = []
    high = max(s[0].stop - s[0].start for s, _ in five) - 4; k = 208 / high
    for s, i in (five[0], five[4], five[2]):
        a = im[s].astype("float32"); a[(label[s] != i) | ~solid[s]] = 0
        if cloth: a = child(a, cloth)
        a[..., :3] *= a[..., 3:] / 255; a = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); m = a[..., 3] > 127
        b = np.zeros(a.shape, "uint8"); b[m, :3] = np.clip(a[m, :3] / (a[m, 3:] / 255), 0, 255); b[m, 3] = 255
        rows = np.nonzero(m.any(1))[0]; cols = np.nonzero(m[rows[0]:rows[-1] // 2].any(0))[0]; cells.append(place(b, (cols[0] + cols[-1]) // 2, rows[-1]))
    front, back, body = cells; tall = FOOT - np.nonzero(body[..., 3].any(1))[0][0]; hem = int(FOOT - tall * up)
    lender = "olive-rattan-skirmisher-b"; _, leg, h2, t2, _ = side_parts(steady(poses(Image.open(SHEETS + lender + ".png").convert("RGBA"), DATA[lender]["rows"][3])), lender, False)
    k2 = tall / t2 * .92; a = leg.astype("float32"); a[..., :3] *= a[..., 3:] / 255
    a = cv2.warpAffine(a, np.float32([[k2, 0, W / 2 * (1 - k2)], [0, k2, FOOT * (1 - k2)]]), (W, H), flags=cv2.INTER_LINEAR); m = a[..., 3] > 127
    leg = np.zeros((H, W, 4), "uint8"); leg[m, :3] = np.clip(a[m, :3] / (a[m, 3:] / 255), 0, 255); leg[m, 3] = 255
    thigh, y0 = fill_up(leg, int(FOOT - (FOOT - h2) * k2), tall); leg[:y0] = 0; shut = close(body, hem, None, body)
    info = {"staff": False, "tall": int(tall), "hem": hem, "top": int(y0), "ankle": joints(leg, y0, tall), "from": 0, "hip": hip(shut, hem, False), "size": .64 if cloth else .9}
    return np.hstack([front, back, shut, thigh]), info


def child(a, cloth):
    """The same hand's drawing with a child's build, a larger head on a shorter body, in other cloth."""
    solid = a[..., 3] > 0; hsv = cv2.cvtColor(a[..., :3].astype("uint8"), cv2.COLOR_RGB2HSV).astype(int); high, wide = a.shape[:2]; y = np.arange(high)[:, None]
    hue, full, light = (hsv[..., k] for k in range(3)); r, b = a[..., 0], a[..., 2]
    if cloth == "red": m = solid & (b >= r - 6) & (light > 32) & (y > high * .3)  # blue and green cloth
    else: m = solid & (hue > 10) & (hue < 26) & (full < 125) & (light > 90) & (y > high * .3) & (y < high * .8)  # undyed cloth, not skin
    if cloth == "red": hsv[m, 0] = 6; hsv[m, 1] = np.clip(full[m] * 1.1 + 95, 0, 170); hsv[m, 2] = np.clip(light[m] * 1.35, 0, 255)
    else: hsv[m, 0] = 34; hsv[m, 1] = np.clip(full[m] * 1.05, 0, 255); hsv[m, 2] = light[m] * .68
    a[..., :3] = cv2.cvtColor(hsv.astype("uint8"), cv2.COLOR_HSV2RGB); neck = high * .32; tall = int(neck + (high - neck) * .74)
    ys = np.arange(tall); back = np.where(ys < neck, ys, neck + (ys - neck) / .74); slim = 1 - .16 * np.clip((ys - neck) / (high * .05), 0, 1); mid = wide / 2 # the shoulders narrow gradually
    xs = (np.arange(wide)[None] - mid) / slim[:, None] + mid; ok = (xs >= 0) & (xs < wide); out = a[np.clip(back.astype(int), 0, high - 1)[:, None], np.clip(xs.astype(int), 0, wide - 1)].copy(); out[~ok] = 0
    return out


HELPERS = {"garden-tender": "tools/helpers/garden-tender.png", "healer": "tools/helpers/healer.png", "requests": "tools/helpers/requests.png"}

if __name__ == "__main__":
    data = DATA; os.makedirs(OUT, exist_ok=True)
    book = OUT + "figures.json"; figures = json.load(open(book)) if os.path.exists(book) else {}
    for who in sys.argv[1:] or list(data) + list(HELPERS) + list(CITIZENS):
        shaft = who == "datu-1" or "-spear-" in who or "-staff-" in who
        if who in CITIZENS:
            sheet, figures[who] = citizen(who); Image.fromarray(thrifty(sheet)).save(OUT + who + ".png", optimize=True); print(who, figures[who]); continue
        if who in HELPERS: cells = helper(who)
        else:
            im = Image.open(SHEETS + who + ".png").convert("RGBA"); cells = [steady(poses(im, data[who]["rows"][v])) for v in VIEWS]
        sheet, figures[who] = figure(who, cells, shaft); Image.fromarray(thrifty(sheet)).save(OUT + who + ".png", optimize=True); print(who, figures[who])
    json.dump(figures, open(book, "w"), separators=(",", ":"))
