"""Portraits of the mandirigmas in their own pixel art, from the front, as they walk in
the village (art/sprites/unified/village). Every head gets the same size and place.
Needs pillow, numpy, scipy. From godot-prototype: python3 tools/make_portraits.py"""
import json
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd

N, INK = 88, (14, 7, 8)
EYES = { # between the eyes, counted from the corner of a square around head and
    # shoulders, and how wide the face is for the size of the body
    "olive-rattan-blade-a": (47, 35, 0.80), "olive-rattan-blade-b": (48, 33, 0.88), "olive-rattan-spear-a": (41, 60, 0.91),
    "olive-rattan-spear-b": (46, 60, 0.94), "olive-rattan-shield-a": (44, 50, 1.00), "olive-rattan-shield-b": (51, 29, 0.91),
    "olive-rattan-skirmisher-a": (45, 43, 1.00), "olive-rattan-skirmisher-b": (48, 38, 0.88), "olive-rattan-heavy-a": (50, 36, 0.91),
    "olive-rattan-heavy-b": (49, 35, 1.02), "olive-rattan-brawler-a": (44, 40, 0.95), "olive-rattan-brawler-b": (45, 33, 0.98),
    "olive-rattan-staff-a": (48, 44, 1.08), "olive-rattan-staff-b": (45, 56, 1.02), "olive-rattan-archer-a": (54, 57, 1.05),
    "olive-rattan-archer-b": (51, 38, 1.06), "olive-rattan-javelin-a": (53, 33, 1.05), "olive-rattan-javelin-b": (50, 50, 1.06),
    "datu-0": (48, 37, 0.94), "indigo-clay-blade-a": (43, 34, 0.88), "indigo-clay-blade-b": (49, 47, 0.97),
    "indigo-clay-spear-a": (55, 61, 0.89), "indigo-clay-spear-b": (42, 48, 1.10), "indigo-clay-shield-a": (42, 25, 1.02),
    "indigo-clay-shield-b": (49, 52, 1.08), "indigo-clay-skirmisher-a": (47, 44, 1.00), "indigo-clay-skirmisher-b": (51, 46, 0.91),
    "indigo-clay-heavy-a": (44, 48, 0.91), "indigo-clay-heavy-b": (43, 56, 1.08), "indigo-clay-brawler-a": (51, 28, 0.93),
    "indigo-clay-brawler-b": (43, 27, 1.00), "indigo-clay-staff-a": (43, 48, 1.02), "indigo-clay-staff-b": (49, 56, 1.11),
    "indigo-clay-archer-a": (43, 40, 1.02), "indigo-clay-archer-b": (46, 49, 1.16), "indigo-clay-javelin-a": (46, 30, 1.00),
    "indigo-clay-javelin-b": (49, 33, 0.97), "datu-1": (51, 49, 0.97), "rust-sand-blade-a": (53, 41, 0.88),
    "rust-sand-blade-b": (47, 37, 0.80), "rust-sand-spear-a": (56, 53, 0.85), "rust-sand-spear-b": (55, 59, 0.85),
    "rust-sand-shield-a": (46, 39, 0.99), "rust-sand-shield-b": (49, 34, 1.11), "rust-sand-skirmisher-a": (50, 43, 1.02),
    "rust-sand-skirmisher-b": (43, 24, 0.85), "rust-sand-heavy-a": (53, 39, 0.99), "rust-sand-heavy-b": (44, 37, 0.97),
    "rust-sand-brawler-a": (43, 44, 1.10), "rust-sand-brawler-b": (47, 56, 0.99), "rust-sand-staff-a": (53, 47, 0.82),
    "rust-sand-staff-b": (39, 53, 0.93), "rust-sand-archer-a": (51, 48, 0.97), "rust-sand-archer-b": (50, 32, 0.85),
    "rust-sand-javelin-a": (49, 45, 1.02), "rust-sand-javelin-b": (50, 39, 1.00), "datu-2": (51, 34, 0.91),
}


def figure(who):
    """The first figure on the sheet, and the corner that EYES counts from."""
    im = Image.open(f"../art/sprites/unified/village/{who}.png").convert("RGBA"); solid = np.array(im)[..., 3] > 128
    label, _ = nd.label(nd.binary_dilation(solid, iterations=2)); found = [(k + 1, b) for k, b in enumerate(nd.find_objects(label)) if b[0].stop - b[0].start > 80]
    k, b = min(found, key=lambda f: f[1][0].start // 90 * 10000 + f[1][1].start); tall = b[0].stop - b[0].start
    a = np.array(im); a[label != k] = 0
    return Image.fromarray(a), b[0].start - 2, (b[1].start + b[1].stop) // 2 - int(tall * .46) // 2, b[0].stop


def portrait(who):
    im, top, left, feet = figure(who); ex, ey = left + EYES[who][0], top + EYES[who][1]
    unit = (feet - ey) / 156 * EYES[who][2] # sheet pixels for each portrait pixel
    above = np.array(im)[:ey, int(ex - 20 * unit):int(ex + 20 * unit), 3] > 128; hair = (ey - np.nonzero(above.any(1))[0][0]) / unit
    line = min(max(48, hair + 3), 62) # tall hair moves the face down a little
    x, y = ex - N / 2 * unit, ey - line * unit
    big = im.transform((N * 4, N * 4), Image.AFFINE, (unit / 4, 0, x, 0, unit / 4, y), Image.BICUBIC); a = np.array(big).astype(float); al = a[..., 3:] / 255
    small = lambda v: v.reshape(N, 4, N, 4, -1).mean((1, 3)); al2 = small(al); colour = small(a[..., :3] * al) / np.maximum(al2, 1e-3); solid = al2[..., 0] > .5
    pic = Image.fromarray(np.clip(colour, 0, 255).astype("uint8")).filter(ImageFilter.UnsharpMask(1, 90, 0))
    out = np.array(pic.quantize(110, Image.MAXCOVERAGE, kmeans=3, dither=0).convert("RGB")); p = np.pad(solid, 1, mode="edge")
    edge = solid & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]); out[edge] = INK
    return Image.fromarray(np.dstack([out, solid * 255]).astype("uint8"))


if __name__ == "__main__":
    order = json.load(open("art/parts.json"))["order"]; sheet = Image.new("RGBA", (10 * N, 6 * N))
    for k, who in enumerate(order): sheet.paste(portrait(who), (k % 10 * N, k // 10 * N))
    sheet.save("art/ui/faces.png", optimize=True)
