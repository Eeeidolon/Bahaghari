"""Where the head is on every village figure, so that a random mandirigma can walk the
village with the head of one and the body of another (scripts/wardrobe.gd). Writes masks
to art/village/heads.png and where the chin sits and how large the face is to art/village/heads.json.
Needs pillow, numpy, scipy, opencv. From godot-prototype: python3 tools/make_village_heads.py

One line each: front | back | side. A view is the row of the chin, then what applies:
l, r: nothing left or right of this column is head (weapons, shields)
y, a, b: below row y the head is only between columns a and b (shoulders)
t: nothing above this row; h: hair or a beard goes on down to this row; p: a pointed beard, half as wide as this at the chin; m: the middle of the face, where hair hides it"""
import json
import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from make_portraits import EYES

VIEWS = """
olive-rattan-blade-a|82|80|82 y74 a98
olive-rattan-blade-b|82|79|80 y74 a95
olive-rattan-spear-a|98 r122|100 l88|99 y84 a93 r125
olive-rattan-spear-b|103 r121 h120|100 l87 h122|98 y88 a96 r129 h122
olive-rattan-shield-a|104|92|100 y92 a107
olive-rattan-shield-b|86 l84 r134|64 l84 r135|90 y66 a108
olive-rattan-skirmisher-a|91|91|93 y88 a96
olive-rattan-skirmisher-b|74 h110|74 h118|77 y74 a108 h114
olive-rattan-heavy-a|93 y68 a92 b125 l91|72 r120|93 y72 a116 l96
olive-rattan-heavy-b|97 l87 h102|90 r126 h118|93 y85 a114 l92
olive-rattan-brawler-a|89|84|95 y88 a107
olive-rattan-brawler-b|88|86|99 y85 a103
olive-rattan-staff-a|79 r132 h116 p15 m103|64 l75|104 y72 a112 r141
olive-rattan-staff-b|87 r123|92 l83|90 y86 a94 r133
olive-rattan-archer-a|87 l87 r134 t28|80 l78 r124 t28|90 y86 a103 l82 t30
olive-rattan-archer-b|100 l88 r134|91 l82 r122|102 y70 a106 l83
olive-rattan-javelin-a|85 l92 h122|88 r117 h118|88 y85 a105 l101 h120
olive-rattan-javelin-b|95 l81|98 r122|102 y88 a103 l86
indigo-clay-blade-a|89|89|89 y88 a90
indigo-clay-blade-b|83|78|83 y77 a107
indigo-clay-spear-a|90 r125|84 l87|93 y84 a90 r121
indigo-clay-spear-b|112 r121|100 r122|106 y97 a99 r129 t64
indigo-clay-shield-a|99 l82 r127|70|99 y77 a107 l95
indigo-clay-shield-b|87|82|89 y82 a100
indigo-clay-skirmisher-a|88|85|86 y82 a91
indigo-clay-skirmisher-b|81|75|86 y82 a102
indigo-clay-heavy-a|98 r117 h112|80 l92 h118|96 y90 a111 l92 h114
indigo-clay-heavy-b|90 r116|93 l90|96 y82 a120 l102
indigo-clay-brawler-a|76|68|78 y72 a102
indigo-clay-brawler-b|84|73|83 y75 a100
indigo-clay-staff-a|98 r124 h120|100 l87 h122|94 y92 a96 r127 h120
indigo-clay-staff-b|87 r131 h113 p19 m104|87 l82|98 y80 a112 r128
indigo-clay-archer-a|104 y76 a93 b127 r153|100 y76 a82 b122 l64 r148|98 y73 a95 l72
indigo-clay-archer-b|98 l84 r140|78 l75 r123 h112|93 y71 a102 r138
indigo-clay-javelin-a|91 l90|85 l87|93 y88 a107 l98
indigo-clay-javelin-b|100 l83|85 r126|97 y88 a98 l93
rust-sand-blade-a|73|73 h88|80 y76 a106
rust-sand-blade-b|68 h100 m103|68 h106|71 y68 a97 h104
rust-sand-spear-a|88 r135|88 r131|90 y84 a98 r137
rust-sand-spear-b|95 r122 h109|100 r121 h112|101 y88 a104 r125 t44 h106
rust-sand-shield-a|80|71|82 y76 a107
rust-sand-shield-b|84 h116|74 h97|85 y80 a103 h108
rust-sand-skirmisher-a|85|84|84 y78 a101
rust-sand-skirmisher-b|91 l86 r127|64|90 y76 a112
rust-sand-heavy-a|93 y76 a94 b130 l92|83 r120|88 y63 a103 l81
rust-sand-heavy-b|83 y72 a84 b117 r122|67 l95|93 y72 a118 l104
rust-sand-brawler-a|98|94|97 y88 a107
rust-sand-brawler-b|93 h100|92 h116|83 y80 a103 h110
rust-sand-staff-a|83 l92 r125|74 r122|87 y71 a104 r127
rust-sand-staff-b|87 r115 h110|85 r110 h122|87 y82 a97 r119 h120
rust-sand-archer-a|77 l89 r133|71 l80 r118|82 y56 a103 l89
rust-sand-archer-b|73 l89 r130|64 r123 h76|74 y46 a101 l91
rust-sand-javelin-a|85 l90|78 r114|85 y80 a102 l98
rust-sand-javelin-b|91 l82|81 r117|95 y88 a103 l99
"""
W, H = 208, 125
BARE = {"indigo-clay-staff-b": 0, "indigo-clay-archer-b": 1}
ring = np.ones((3, 3), bool)


def head(im, words, view):
    chin, *rest = words.split(); chin = int(chin); q = {v[0]: int(v[1:]) for v in rest}
    a = np.array(im).astype(float); solid = a[..., 3] > 110; ys, xs = np.mgrid[:H, :W]
    room = (xs >= q.get("l", 0)) & (xs <= q.get("r", W)) & (ys >= q.get("t", 0))
    room &= (ys < q.get("y", chin)) | ((xs >= q.get("a", 0)) & (xs <= q.get("b", W)))
    mask = solid & room & (ys <= chin)
    label, n = nd.label(mask, ring); size = nd.sum(mask, label, range(1, n + 1)); mask = label == 1 + int(np.argmax(size))
    rows = mask[chin - 10:chin - 2] if view == 2 else mask[chin - 24:chin - 12]
    middle = q.get("m", np.mean([np.nonzero(r)[0][[0, -1]].mean() for r in rows if r.any()]))
    if "p" in q:
        mask |= solid & (ys > chin - 2) & (abs(xs - middle) < q["p"] * np.clip((q["h"] - ys) / (q["h"] - chin), 0, 1) ** .6)
    elif "h" in q: # hair in the colours it has on top, as far as it hangs together
        top = np.nonzero(mask.any(1))[0][0]; crown = a[..., :3][mask & (ys < top + 14) & (ys > top + 1)]
        crown = crown[crown.sum(1) > 90]; crown = crown[np.sqrt(((crown - np.median(crown, 0)) ** 2).sum(1)) < 60]
        tones = crown[np.random.default_rng(1).choice(len(crown), min(300, len(crown)), False)]
        near = np.sqrt(((a[:, :, None, :3] - tones[None, None]) ** 2).sum(-1)).min(-1) < 11
        room = solid & (ys > chin - 16) & (ys <= q["h"]) & (xs >= q.get("l", 0) - 6) & (xs <= q.get("r", W - 6) + 6)
        lock = nd.binary_opening(near & room, ring); label, n = nd.label(lock | mask, ring); lock = (label == label[mask][0]) & lock
        mask = mask | lock; mask |= nd.binary_dilation(lock, ring, 2) & room & (a[..., :3].sum(-1) < 110); mask |= nd.binary_closing(mask, ring) & room
    return mask, chin, middle


def gone(im, mask, chin):
    """What to take off a body: the head, and crumbs of it that would be left in the air."""
    solid = np.array(im)[..., 3] > 0; out = nd.binary_dilation(mask, ring); out[chin + 1:] &= mask[chin + 1:]; out[chin] = False; rest = solid & ~out
    label, n = nd.label(rest, ring)
    for k, box in enumerate(nd.find_objects(label)):
        if box[0].stop < H - 1 and (label == k + 1).sum() < 150: out |= label == k + 1
    return out


def bare(who, view, mask, chin):
    """A view without its long beard or hair: the clothes go on where it was."""
    a = np.array(Image.open(f"art/village/{who}.png").convert("RGBA")); cell = a[:H, view * W:view * W + W]
    hole = nd.binary_dilation(mask, ring, 4) & (cell[..., 3] > 0)
    if who == "indigo-clay-archer-b": # the whole ponytail
        ys, xs = np.mgrid[:H, :W]; hole |= (cell[..., 3] > 0) & (ys > 74) & (ys < 116) & (abs(xs - 102) < 19 - (ys - 74) * 0.27)
    cell[..., :3] = cv2.inpaint(cell[..., :3].copy(), hole.astype("uint8") * 255, 3, cv2.INPAINT_TELEA); return Image.fromarray(a), hole & (np.mgrid[:H, :W][0] > chin)


if __name__ == "__main__":
    lines = [l.split("|") for l in VIEWS.strip().splitlines()]; where = {}
    sheet = np.zeros((H * 18, W * 9, 4), "uint8"); off = sheet.copy()
    for k, (who, *views) in enumerate(lines):
        im = Image.open(f"art/village/{who}.png").convert("RGBA"); where[who] = {"at": [k // 18 * 3 * W, k % 18 * H], "chin": [], "unit": 0, "top": 0}
        for v, words in enumerate(views):
            cell = im.crop((v * W, 0, v * W + W, H)); mask, chin, middle = head(cell, words, v); y, x = k % 18 * H, (k // 18 * 3 + v) * W
            off[y:y + H, x:x + W][gone(cell, mask, chin)] = 255
            sheet[y:y + H, x:x + W][mask] = 255; where[who]["chin"].append([round(middle, 1), chin])
        if who in BARE:
            v = BARE[who]; y, x = where[who]["at"][1], where[who]["at"][0] + v * W
            fixed, hole = bare(who, v, sheet[y:y + H, x:x + W, 3] > 0, where[who]["chin"][v][1]); fixed.save(f"art/village/{who}_bare.png", optimize=True); off[y:y + H, x:x + W][hole] = 0
        chin = where[who]["chin"][0][1]; where[who]["unit"] = round((222 - chin + 19) / 156 * EYES[who][2], 3) # cell pixels for each portrait pixel
        where[who]["top"] = int(np.nonzero(sheet[k % 18 * H:k % 18 * H + H, k // 18 * 3 * W:k // 18 * 3 * W + W, 3].any(1))[0][0])
    Image.fromarray(off).save("art/village/bodies.png", optimize=True)
    Image.fromarray(sheet).save("art/village/heads.png", optimize=True); json.dump(where, open("art/village/heads.json", "w"))
