"""Draws the look of the mandirigma screens: carved wood, woven mats, hanging weavings
in each faction's colours, shields, beads and icons, all with smooth edges. The
portraits stay in the fighters' own pixels.
Run tools/bust.gd first, then from godot-prototype:
    python3 tools/make_ui.py folder-with-busts
One art unit is two screen pixels. Wood is drawn at 2 pixels a unit, the rest at 4."""
import json, sys
import numpy as np
from PIL import Image
from icons import ICONS

rnd = np.random.default_rng(5)
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
INK = rgb("1c0f0a")
WOOD = [rgb(c) for c in ("2e170d", "4a2816", "633820", "7c4a2a", "9c6238", "c08a50")]
# dark, main, light, thread
CLOTH = [[rgb(c) for c in v] for v in (("343d1c", "566430", "8a9447", "ecd08a"), ("252c49", "3f4b74", "7280ad", "e2a25c"), ("531e14", "8a3a26", "bd5f38", "f0c27c"))]
MAT = [rgb(c) for c in ("8f6c3c", "b08a50", "c9a566", "dcbd80")]


def save(name, a):
    if a.shape[2] == 3: a = np.dstack([a, np.full(a.shape[:2], 255.)])
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f"art/ui/{name}.png", optimize=True)


def field(w, h, dense, fine=3):
    """Coordinates in art units for a picture drawn `fine` times larger than needed."""
    y, x = np.mgrid[:h * dense * fine, :w * dense * fine]
    return (x + .5) / (dense * fine), (y + .5) / (dense * fine)


def shrink(a, fine=3):
    """Average down, which gives every edge its smooth outline."""
    h, w = a.shape[0] // fine, a.shape[1] // fine
    if a.shape[2] == 3: return a.reshape(h, fine, w, fine, 3).mean((1, 3))
    solid = a[..., 3:] / 255; rgb_ = (a[..., :3] * solid).reshape(h, fine, w, fine, 3).mean((1, 3)); alpha = solid.reshape(h, fine, w, fine, 1).mean((1, 3))
    return np.dstack([rgb_ / np.maximum(alpha, 1e-4), alpha * 255])


def mix(a, b, t): return a + (b - a) * np.clip(t, 0, 1)[..., None]
def ease(lo, hi, v): t = np.clip((v - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)


def grain(x, y, size, base):
    """Long wavy fibres that join up with themselves every `size`."""
    v = np.zeros_like(x); q = 2 * np.pi / size
    for _ in range(9): v += np.sin(y * q * rnd.integers(5, 34) + np.sin(x * q * rnd.integers(1, 3) + rnd.uniform(0, 6)) * rnd.uniform(.6, 2.2) + rnd.uniform(0, 6)) * rnd.uniform(.5, 1)
    return mix(WOOD[base], WOOD[base + 1], .22 + v * .085)


def panel(n, edge, base=1):
    """A board with a rounded raised frame and small carved triangles along it."""
    x, y = field(n, n, 2); a = grain(x, y, n - 2 * (edge + 5), base) # the part that repeats starts 5 inside the frame
    ex, ey = np.minimum(x, n - x), np.minimum(y, n - y); d = np.minimum(ex, ey); low = (x + y) > n
    a = a * (1 - .45 * (1 - ease(edge, edge + 5, d)))[..., None] # shade under the frame
    frame = d < edge; round_ = np.sin(np.clip(d / edge, 0, 1) * np.pi); side = np.where(ex < ey, x > n / 2, y > n / 2)
    wood = mix(WOOD[2], WOOD[4], .25 + round_ * .6) * np.where(side, .84, 1.06)[..., None]
    along = np.where(ey < ex, x, y) - edge - 5; reach = (d - edge * .24) / (edge * .46); tooth = (reach > 0) & (reach < 1) & (np.abs((along % 8) - 4) < reach * 3.5)
    wood[tooth] = WOOD[1]
    post = (ex < edge) & (ey < edge); wood[post] = mix(WOOD[3], WOOD[4], round_)[post]; m = edge / 2; peg = np.hypot(ex - m, ey - m)
    wood[post & (peg < edge * .19)] = WOOD[0]; wood[post & (peg >= edge * .19) & (peg < edge * .27)] = WOOD[5]
    a[frame] = wood[frame]; a[(d >= edge - .8) & (d < edge)] = WOOD[0]; out = np.dstack([a, np.full(a.shape[:2], 255.)])
    r = 3.; cx, cy = np.maximum(r - ex, 0), np.maximum(r - ey, 0); off = r - np.hypot(cx, cy); off = np.where((ex < r) & (ey < r), off, d)
    out[off < .9, :3] = INK; out[off < 0, 3] = 0
    return shrink(out)


def button(face, low, high):
    n, r = 24, 4.; x, y = field(n, n, 2); ex, ey = np.minimum(x, n - x), np.minimum(y, n - y)
    d = np.where((ex < r) & (ey < r), r - np.hypot(r - ex, r - ey), np.minimum(ex, ey))
    a = mix(mix(face, high, np.full_like(x, .22)), mix(face, low, np.full_like(x, .35)), y / n)
    a = mix(a, high, (1 - ease(.9, 2.2, d)) * (y < n / 2) * .8); a = mix(a, low, (1 - ease(.9, 2.6, d)) * (y >= n / 2) * .9); a[d < .9] = INK
    out = np.dstack([a, np.full(a.shape[:2], 255.)]); out[d < 0, 3] = 0
    return shrink(out)


def banig(tint):
    """A mat of flat strips, over two and under two, with coloured diamonds."""
    n = 96; x, y = field(n, n, 4, 2); s = 4; u, v = (x // s).astype(int), (y // s).astype(int); over = (u + v) % 4 < 2
    across = np.where(over, y % s, x % s) / s; a = mix(np.array(MAT[1]), MAT[3], np.where(over, .62, .30) + (np.sin(across * np.pi) - .6) * .45)
    ends = np.where(over, ((x + y // s * s) % 8) / 8, ((y + x // s * s - 8) % 8) / 8); a *= (.86 + .14 * np.sin(np.clip(ends, 0, 1) * np.pi) ** .5)[..., None]
    a *= (.72 + .28 * ease(0, .16, np.minimum(across, 1 - across)))[..., None]
    d = np.abs((u % 24) - 11.5) + np.abs((v % 24) - 11.5); band = ((d > 8) & (d < 10.5)) | (d < 3); a[band] = a[band] * .5 + tint[1] * .5
    return shrink(a, 2)


def weaving(c, kind):
    """A hanging cloth, 100 by 292: a plain middle where the skills sit, patterned borders, a fringe."""
    dark, main, light, thread = c; h, w = 292, 100; x, y = field(w, h, 4, 2); body = 280; ex = np.minimum(x, w - x)
    weft = .5 + .5 * np.sin(y * np.pi * 2) * np.sign(np.sin(x * np.pi)); a = mix(main * .93, main * 1.05, weft)
    a *= (1.04 - .10 * np.cos(x / w * np.pi * 6) * .5 - .10 * (np.abs(x - w / 2) / (w / 2)) ** 2)[..., None] # soft folds
    edge = ex < 13.5; a[edge] = mix(dark * .95, dark * 1.06, weft)[edge]
    m = ex - 7; t = y - 14
    if kind == 0:
        k = np.abs((t % 12) - 6) + np.abs(m); inside = (ex > 1.8) & (ex < 12.2); a[inside & (k < 4.6)] = light; a[inside & (k < 2.2)] = thread
    elif kind == 1:
        k = (t % 11.8) / 11.8; inside = (ex > 2.4) & (ex < 11.6) & (k < .84); a[inside & (np.abs(m) < 4.5 * (1 - k / .84))] = light; a[inside & (np.abs(m) < 2.2 * (1 - k / .5))] = thread
    else:
        for sign, tone in ((1, light), (-1, thread)):
            k = np.abs(((t + sign * m * 1.1) % 11.8) - 5.9); a[(ex > 2) & (ex < 12) & (k < 1.15)] = tone
    for at in (1.4, 12.8): a[np.abs(ex - at) < .5] = thread
    for top in (0, body - 14): # patterned bands
        z = y - top; band = (z >= 0) & (z < 14); a[band] = mix(dark * .95, dark * 1.06, weft)[band]
        k = np.abs(((x - 1) % 14) - 7) + np.abs(z - 7); a[band & (k < 5.6)] = light; a[band & (k < 2.8)] = thread; a[band & ((np.abs(z - 1) < .5) | (np.abs(z - 13) < .5))] = thread
    out = np.dstack([a, np.full(a.shape[:2], 255.)]); under = y >= body; out[under, 3] = 0
    strand = (x % 3.125); long = body + 8.5 + 1.6 * np.sin(np.floor(x / 3.125) * 2.4); wide = 1.05 * np.clip((long - y) / 2, 0, 1) ** .5
    tuft = under & (np.abs(strand - 1.56) < wide); out[tuft] = np.dstack([mix(thread * 1.05, thread * .66, np.abs(strand - 1.3) / 1.3), np.full(x.shape, 255.)])[tuft]
    knot = under & (y < body + 2) & (np.abs(strand - 1.56) < 1.35); out[knot, :3] = light; out[knot, 3] = 255
    out[((x < .6) | (x > w - .6) | (y < .6)) & ~under, :3] = INK
    return shrink(out, 2)


def shield(n, state, c):
    """A round carved shield with a rim of studs. state: 0 closed, 1 can be learned, 2 learned."""
    x, y = field(n, n, 4); x, y = x - n / 2, y - n / 2; r = np.hypot(x, y); R = n / 2 - 1.2; big = n > 20
    rim = [WOOD[2], WOOD[4], rgb("dfa235")][state]; face = [WOOD[1] * .82, WOOD[2], c[1] * .80][state]; lit = [WOOD[3], rgb("f0c27c"), rgb("ffe9a4")][state]; deep = [WOOD[0], WOOD[1], rgb("8a5218")][state]
    out = np.zeros((*r.shape, 4)); out[..., :3] = INK; shadow = np.hypot(x, y - .7); out[..., 3] = 120 * (1 - ease(R - .4, R + .9, shadow)) # a soft shadow on the cloth
    wide = 4.4 if big else 3.0; light = np.clip(-(x + y) / (r + 1e-6) / 1.414, -1, 1); tube = np.sin(np.clip((R - .7 - r) / (wide - .7), 0, 1) * np.pi)
    ring = mix(mix(np.broadcast_to(rim, (*r.shape, 3)), lit, np.clip(light, 0, 1) * tube * .95), deep, np.clip(-light, 0, 1) * .7 + (1 - tube) * .35)
    turn = np.degrees(np.arctan2(y, x)); every = 30 if big else 45; off = np.radians((turn % every) - every / 2) * r; stud = np.hypot(off, r - (R - wide / 2 - .2)); s = .95 if big else .6
    ring = np.where((stud < s + .35)[..., None], deep, ring); ring = np.where((stud < s)[..., None], lit, ring)
    inner = R - wide; dish = mix(face * 1.18, face * .72, r / inner) * (1 - .30 * np.clip(light, 0, 1) * ease(inner * .55, inner, r))[..., None]
    if big: dish = mix(dish, lit, (1 - ease(0, .35, np.abs(r - inner + 1.5))) * .28)
    col = np.where((r > inner)[..., None], ring, dish); col = np.where((np.abs(r - inner) < .4)[..., None], INK, col); col = np.where((r > R - .7)[..., None], INK, col)
    on = r <= R; out[on] = np.dstack([col, np.full(r.shape, 255.)])[on]
    return shrink(out)


def pip(tone):
    """A bead on the attribute rows: glass in the given colour, or an empty hollow."""
    n = 10; x, y = field(n, n, 4); x, y = x - n / 2, y - n / 2; r = np.hypot(x, y); R = 4.4; out = np.zeros((*r.shape, 4)); on = r < R
    if tone is None: col = mix(WOOD[0] * .62, WOOD[0] * 1.15, (y / R + 1) / 2); col[r > R - .55] = WOOD[2]
    else:
        col = mix(tone * 1.22, tone * .62, np.hypot(x + 1, y + 1.3) / 5.2); col = mix(col, rgb("fff6dc"), 1 - ease(.5, 1.3, np.hypot(x + 1.3, y + 1.6))); col[r > R - .6] = INK
    out[on] = np.dstack([col, np.full(r.shape, 255.)])[on]
    return shrink(out)


def glow(n=40):
    x, y = field(n, n, 4, 1); r = np.hypot(x - n / 2, y - n / 2); v = np.where(r < n * .36, 1, 1 - ease(n * .36, n / 2, r))
    return np.dstack([np.full((*r.shape, 3), 255.), v * 255])


def icons(n):
    n *= 4; sheet = np.zeros((n * 6, n * 8, 4)); sheet[..., :3] = 255
    for k, make in enumerate(ICONS.values()):
        im = np.array(make().im.resize((n - 4, n - 4), Image.LANCZOS)); y, x = k // 8 * n + 2, k % 8 * n + 2; sheet[y:y + n - 4, x:x + n - 4, 3] = im
    return sheet


def faces(folder):
    """Head and shoulders of everyone, in their own colours and pixels."""
    W = 60; order = json.load(open("art/parts.json"))["order"]; sheet = Image.new("RGBA", (10 * W, 6 * W))
    for k, who in enumerate(order):
        im = np.array(Image.open(f"{folder}/{who}.png").convert("RGBA")); solid = im[..., 3] > 127; top = np.nonzero(solid.any(1))[0][0]
        cols = np.nonzero(solid[top:top + 34].any(0))[0]; left = int(np.clip((cols[0] + cols[-1]) / 2 - W / 2, 64 - W * .66, 64 - W * .40))
        im = np.pad(im, ((0, 40), (20, 20), (0, 0)))[max(0, top - 4):, left + 20:][:W, :W]
        sheet.paste(Image.fromarray(im), (k % 10 * W, k // 10 * W))
    sheet.save("art/ui/faces.png", optimize=True)


if __name__ == "__main__":
    save("panel", panel(162, 12)); save("frame", panel(90, 8, 0)); save("glow", glow())
    save("button", button(WOOD[3], WOOD[1], WOOD[5])); save("button_on", button(rgb("c98a34"), rgb("8a5420"), rgb("f3cf86"))); save("button_off", button(WOOD[1], WOOD[0], WOOD[2]))
    save("pip", pip(None)); save("pip_gold", pip(rgb("f2b83c")))
    for f in range(3):
        save(f"pip{f}", pip([rgb("93a044"), rgb("7488c4"), rgb("cf6238")][f]))
        save(f"banig{f}", banig(CLOTH[f]))
        for p in range(3): save(f"weave{f}{p}", weaving(CLOTH[f], p))
        for s in range(3): save(f"shield{f}{s}", shield(31, s, CLOTH[f])); save(f"bead{f}{s}", shield(19, s, CLOTH[f]))
    save("icons", icons(18)); faces(sys.argv[1])
    print(list(ICONS))
