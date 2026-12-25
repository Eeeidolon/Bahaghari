"""Draws the look of the mandirigma screens as pixel art: carved wood, woven mats,
hanging weavings in each faction's colours, shields, beads, icons and portraits.
Run tools/bust.gd first, then from godot-prototype:
    python3 tools/make_ui.py folder-with-busts
Everything is shown at twice its size."""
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


def grain(h, w, base=2, strong=1.0):
    """Planks seen flat on: long wavy fibres in a few flat tones."""
    y, x = np.mgrid[:h, :w]; v = np.zeros((h, w))
    for _ in range(5): v += np.sin(y * rnd.uniform(.5, 1.6) + np.sin(x * rnd.uniform(.03, .09) + rnd.uniform(0, 6)) * rnd.uniform(1, 2.4) + rnd.uniform(0, 6))
    k = np.clip(base + (v > 2.0 * strong).astype(int) - (v < -2.2 * strong).astype(int), 0, 5)
    return np.array(WOOD)[k]


def panel(n, edge, base=1):
    """A board with a raised frame and small carved triangles along it."""
    a = grain(n, n, base, 1.25); y, x = np.mgrid[:n, :n]; d = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y))
    a[d < edge] = WOOD[3]; top = (y < edge) | (x < edge)
    a[d == 1] = np.where(top[d == 1][:, None], WOOD[5], WOOD[2])
    a[d == edge - 1] = WOOD[0]; a[d == edge - 2] = np.where(top[d == edge - 2][:, None], WOOD[2], WOOD[4])
    along = np.where((y < edge) | (y >= n - edge), x, y)
    tooth = (d >= 3) & (d <= edge - 4) & (np.abs((along % 8) - 3.5) < (d - 2) * 1.0)
    a[tooth] = WOOD[1]; a[d == 0] = INK
    corner = (np.minimum(x, n - 1 - x) < edge) & (np.minimum(y, n - 1 - y) < edge) & (d >= 2) & (d <= edge - 3); a[corner] = WOOD[4]
    cx, cy = np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y); m = (edge - 1) / 2; a[corner & (np.abs(cx - m) + np.abs(cy - m) < 2.6)] = WOOD[0]
    a[(cx + cy) < 1] = INK
    return a


def button(face, low, high):
    n = 24; a = np.zeros((n, n, 3)); y, x = np.mgrid[:n, :n]; d = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y)); a[:] = face
    a[d == 0] = INK; a[(d == 1) & (y < n // 2)] = high; a[(d == 1) & (y >= n // 2)] = low; a[(y == n - 3) & (d >= 1)] = low
    out = np.dstack([a, np.full((n, n), 255.)]); out[(np.minimum(x, n - 1 - x) + np.minimum(y, n - 1 - y)) < 2] = 0
    return out


def banig(tint=None):
    """A mat of flat strips, over two and under two, with coloured diamonds."""
    n = 96; a = np.zeros((n, n, 3)); y, x = np.mgrid[:n, :n]; s = 4
    u, v = x // s, y // s; over = (u + v) % 4 < 2
    a[:] = MAT[2]; a[~over] = MAT[1]; a[over & (y % s == s - 1)] = MAT[0]; a[~over & (x % s == s - 1)] = MAT[0]; a[over & (y % s == 0)] = MAT[3]
    d = np.abs((u % 24) - 11.5) + np.abs((v % 24) - 11.5); band = ((d > 8) & (d < 10.5)) | (d < 3)
    a[band] = a[band] * .45 + tint[1] * .55
    return a


def weaving(c, kind):
    """A hanging cloth, 100 by 262: a plain middle where the skills sit, patterned borders, a fringe."""
    dark, main, light, thread = c; h, w = 262, 100; a = np.zeros((h, w, 4)); y, x = np.mgrid[:h, :w]; body = 250
    a[..., :3] = main; a[(x + y) % 2 == 0, :3] = main * .94; a[(y % 4 == 0), :3] *= .95
    a[..., 3] = 255; ex = np.minimum(x, w - 1 - x)
    a[ex < 13, :3] = dark; a[(ex == 13) | (ex == 1), :3] = thread; a[(ex == 11), :3] = light
    m = [np.abs((y % 12) - 5.5) + np.abs(ex - 6) , np.where((y % 10) < 9 - np.abs(ex - 6) * 1.5, 0, 9), np.abs(((y + ex * 1) % 10) - 4.5)][kind]
    motif = (ex > 1) & (ex < 11) & ((m < 4.2) if kind == 0 else (m < 2)); a[motif, :3] = light
    if kind == 0: a[motif & (m < 2), :3] = thread
    if kind == 1: a[motif & (np.abs(ex - 6) < 1.5) & (y % 10 < 4), :3] = thread
    if kind == 2: a[(ex > 1) & (ex < 11) & (np.abs(((y - ex) % 10) - 4.5) < 1), :3] = thread
    for top, big in ((0, 1), (body - 14, 0)): # patterned bands
        z = y - top; band = (z >= 0) & (z < 14); a[band, :3] = dark; a[(z == 0) | (z == 13), :3] = thread
        k = np.abs((x % 14) - 6.5) + np.abs(z - 6.5); a[band & (k < 5.5), :3] = light; a[band & (k < 2.5), :3] = thread
    under = y >= body; a[under, 3] = 0; tuft = under & (x % 4 < 2) & (y < body + 9 + (x // 4) % 3); a[tuft] = [*thread, 255]; a[tuft & (y > body + 7), :3] = light
    a[(x == 0) | (x == w - 1)] = [*INK, 255]; a[(y >= body) & ((x == 0) | (x == w - 1)), 3] = 0; a[0, :, :3] = INK
    return a


def shield(n, state, c):
    """A round carved shield with a rim of studs. state: 0 closed, 1 can be learned, 2 learned."""
    y, x = np.mgrid[:n, :n] - (n - 1) / 2; r = np.hypot(x, y); R = n / 2 - .5; a = np.zeros((n, n, 4)); turn = np.degrees(np.arctan2(y, x)) % 360
    rim = [WOOD[2], WOOD[4], rgb("e0a83c")][state]; face = [WOOD[0], WOOD[1], c[0]][state]; lit = [WOOD[3], rgb("f0c27c"), rgb("ffe08a")][state]
    a[r <= R] = [*INK, 255]; a[r <= R - 1] = [*rim, 255]; a[(r <= R - 1) & (r > R - 2) & (x + y < 0)] = [*lit, 255]
    if n > 20: a[(r <= R - 1.8) & (r > R - 3.4) & (turn % 30 < 11)] = [*(WOOD[0] if state < 2 else rgb("8a4a18")), 255]
    inner = R - (4.2 if n > 20 else 2.6); a[r <= inner + .8] = [*INK, 255]; a[r <= inner] = [*face, 255]
    a[(r <= inner) & (r > inner - 1) & (x + y > 0)] = [*(face * 1.0 + (rim - face) * .3), 255]
    return a


def icons(n):
    sheet = np.zeros((n * 7, n * 8, 4))
    for k, make in enumerate(ICONS.values()):
        im = np.array(make().im.resize((n * 4, n * 4), Image.LANCZOS)).reshape(n, 4, n, 4).mean((1, 3)) / 255
        sheet[k // 8 * n:k // 8 * n + n, k % 8 * n:k % 8 * n + n] = np.dstack([np.full((n, n, 3), 255.), (im > .42) * 255.])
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
    save("panel", panel(72, 12)); save("frame", panel(48, 8, 0))
    save("button", button(WOOD[3], WOOD[1], WOOD[5])); save("button_on", button(rgb("c98a34"), rgb("8a5420"), rgb("f3cf86"))); save("button_off", button(WOOD[1], WOOD[0], WOOD[2]))
    for f in range(3):
        save(f"banig{f}", banig(CLOTH[f]))
        for p in range(3): save(f"weave{f}{p}", weaving(CLOTH[f], p))
        for s in range(3): save(f"shield{f}{s}", shield(31, s, CLOTH[f])); save(f"bead{f}{s}", shield(19, s, CLOTH[f]))
    save("icons", icons(18)); save("icons_small", icons(12)); faces(sys.argv[1])
    print(list(ICONS))
