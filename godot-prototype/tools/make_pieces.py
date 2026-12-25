"""Paints the piece library the game dresses its people from (scripts/wardrobe.gd):
art/pieces.png, pixel for pixel, and art/pieces.json.
Every piece fits every body of its size, so any mix is a whole person. A new village needs
a color card (village_colors.py), its entry in PACKS and its shapes in gear.py.
Needs pillow, numpy, scipy. Run from the repository root:
    python3 godot-prototype/tools/make_pieces.py"""
import json, random
from multiprocessing import Pool
import numpy as np
from PIL import Image
import figure as f, gear as g, make_layers as m
from cut_parts import PAD
from known import HEADS as KNOWN_HEADS, PEOPLE

OUT = "godot-prototype/art/"
STYLES = ("blade", "spear", "shield", "skirmisher", "heavy", "brawler", "staff", "archer", "javelin")
SIZES = {"even": 1, "heavy": 1.12, "big": 1.22} # heads: a big body has a big head
# Tops; skirts as (cut, front cloth, knot, pattern at the hem, buckle); wraps for arms and legs.
PACKS = {
    "olive-rattan": dict(tops=("vest", "wrap", "sling", "band", "strap", "woven"), shoe=None,
        skirts={"two": ("short", None, "two", 0, None), "one": ("long", None, "one", 1, None), "points": ("points", None, "side", 0, None), "side": ("short", None, "side", 1, None), "leaf": ("points", None, "two", 0, None), "gown": ("robe", None, "one", 1, None)}),
    "indigo-clay": dict(tops=("panel", "wrap", "vest", "sling", "band", "strap"), shoe="earth",
        skirts={"panel": ("long", "panel", "one", 1, "square"), "short": ("short", "panel", "one", 0, "square"), "plain": ("short", None, "one", 1, "square"), "robe": ("long", None, "one", 1, "square"), "gown": ("robe", "panel", "one", 1, "square")}),
    "rust-sand": dict(tops=("sun", "cross", "vest", "sling", "band", "strap"), shoe="earth",
        skirts={"long": ("short", "long", "one", 0, "round"), "sun": ("long", "long", "one", 1, "round"), "short": ("short", None, "one", 1, "round"), "points": ("points", "long", "one", 0, "round"), "gown": ("robe", "long", "one", 1, "round")}),
}
SHADES = (-.03, .03)
WRAPS = ("cloth", "trim", "cream", "earth")
O = m.MID - PAD
W = (O, O)

def wound(limb, start, stop, tones, fat=0):
    """A wrap round an arm or a leg, as a piece of its own."""
    t, s, long, solid = g.on_limb(limb); im = np.zeros_like(limb[0]); area = (g.nd.binary_dilation(solid) if fat else solid) & (t >= start) & (t <= stop)
    half = max(1, abs(s[area]).max()); g.put(im, area, .76 - .36 * (abs(s) / half) ** 2 - .3 * (np.floor(t - start) % 3 == 2), tones)
    ends = solid & ((abs(t - start + .5) < .5) | (abs(t - stop - .5) < .5)); im[ends] = (*g.rgb("#2c170d"), 255)
    return im

def village(name):
    """Everything only this village has."""
    m.use(name); P, out, frames = PACKS[name], {}, {}
    sign = lambda u, v: g.motif(name, u, v)
    for b, B in m.BUILDS.items():
        limbs = {k: getattr(f, k)(b) for k in ("upper", "fore", "shin", "foot")}
        for i, shade in enumerate(SHADES):
            for top in P["tops"]:
                im = m.make_chest(b, top, "cloth", "trim", "trim", shade); out[f"chest/{b}/{top}/{i}"] = im, W
                if i == 0: out[f"front/{b}/{top}"] = facing(im, b), W; out[f"back/{b}/{top}"] = facing(im, b, top in ("vest", "wrap", "panel", "sling", "woven", "sun")), W
            for k, (cut, front, knot, hem, buckle) in P["skirts"].items():
                out[f"skirt/{b}/{k}/{i}"] = m.make_skirt(b, cut, "cloth", "trim", "trim" if name != "indigo-clay" else "earth", knot, shade, sign if hem else None, front, buckle), W
        for k in ("beads", "leaves"): out[f"necklace/{b}/{k}"] = only(lambda im: m.beads(im, b, k), m.torso(b)), W
        out[f"mantle/{b}"] = m.mantle(b, name), W; out[f"cape/{b}"] = m.cape(b, name), W
        reach, tall = B["fore"], 17
        for k in WRAPS:
            out[f"cuff/{b}/{k}"] = wound(limbs["fore"], 3, reach - 4.5, k), limbs["fore"][1]
            out[f"anklet/{b}/{k}"] = wound(limbs["shin"], tall - 11, tall - 3.4, k), limbs["shin"][1]
        for k in ("trim", "gold", "earth"): out[f"armband/{b}/{k}"] = wound(limbs["upper"], 8.5, 11.5, k), limbs["upper"][1]
        for tier in (1, 2, 3):
            for heavy in (0, 1):
                out[f"armor/{b}/{heavy}/{tier}"] = g.chest(name, tier, b, heavy), W; out[f"armor_front/{b}/{heavy}/{tier}"] = facing(g.chest(name, tier, b, heavy), b), W
                for k, limb, draw in (("shoulder", "upper", g.shoulder), ("bracer", "fore", g.bracer)):
                    im = draw(name, tier, limbs[limb], heavy)
                    if im is not None: out[f"{k}/{b}/{heavy}/{tier}"] = im, limbs[limb][1]
        for tier in range(4): out[f"fist/{b}/{tier}"] = g.fist(name, tier, limbs["fore"]), limbs["fore"][1]
    for t in range(4):
        def add(key, part, **frame):
            out[f"{key}/{t}"] = part[0], part[1], (part[2][0] - part[1][0], part[2][1] - part[1][1]); 
            if frame: frames.setdefault(key, []).append(frame)
        p, tip = g.blade(name, t); add("blade", p, tip=tip)
        p, tip = g.blade(name, t, .82, 19, -9.5); add("shield", p, tip=tip)
        p, tip = g.blade(name, t, .68, 17, -8.5); add("skirmisher", p, tip=tip); add("sidearm", p, tip=tip)
        p, tip = g.spear(name, t); add("spear", p, tip=tip)
        p, tip = g.spear(name, t, 15, 4, 2.2); add("javelin", p, tip=tip)
        p, tip = g.staff(name, t); add("staff", p, tip=tip)
        p, more = g.axe(name, t); add("heavy", p, **more)
        p, more = g.bow(name, t); add("archer", p, **more)
        p, more = g.shield(name, t); add("board", p, **more)
        add("quiver", g.quiver(name, t, True)); add("quiver_empty", g.quiver(name, t, False)); add("arrow", g.arrow(name, t))
        add("spare1", g.spares(name, t, 1)); add("spare2", g.spares(name, t, 2))
    return name, out, frames

def facing(im, b, back=None):
    """A chest seen from the front: the side picture pulled straight, its middle in the middle."""
    B = m.BUILDS[b]; mid = B["waist"] * .28; ys, ls, rs = zip(*B["rows"]); out = m.blank(); Y = m.Y[:, 0]
    for r in range(m.SIDE):
        l, h = np.interp(Y[r], ys, ls), np.interp(Y[r], ys, rs)
        if not ys[0] <= Y[r] <= ys[-1] + 1: continue
        half = (h - l) / 2; x = m.X[0]; at = np.where(x < 0, mid + x / half * (mid - l), mid + x / half * (h - mid)); ok = abs(x) <= half + .5
        out[r, ok] = im[r, np.clip((at[ok] + m.MID).astype(int), 0, m.SIDE - 1)]
    if back is not None: # nothing is open on the back
        skin = m.nd.binary_dilation(f_skin(out)) & (out[..., 3] > 0) & (m.Y < -5)
        if back: m.paint(out, skin, .56 + .12 * np.sin(m.X * .7) - .012 * abs(m.X), "cloth", .1)
    return out

def f_skin(im):
    r, b = im[..., 0].astype(int), im[..., 2].astype(int); return (r - b > 85) & (im[..., 3] > 0) & (im[..., 0] < 236)

def only(draw, under):
    """What `draw` adds on top of a picture."""
    before = under.copy(); after = draw(under.copy()); after[(before == after).all(-1)] = 0
    return after

def bodies():
    out = {}
    for b in m.BUILDS:
        for k in ("upper", "fore", "thigh", "shin", "foot", "neck"):
            im, a, z = getattr(f, k)(b); out[f"{k}/{b}"] = im, a, (z[0] - a[0], z[1] - a[1])
        im, a, z = f.foot_front(b); out[f"foot_front/{b}"] = im, a, (10, 0)
        m.use("olive-rattan"); im, a, z = f.foot(b, "earth"); out[f"sandal/{b}"] = im, a, (10, 0)
    return out

# ------------------------------------------------------------------------ heads
WOMEN, MEN = [k for k, v in f.FACES.items() if v.get("lash")] + ["wise"], [k for k, v in f.FACES.items() if not v.get("lash")]
HERS = ("curls", "cloud", "bun", "tail", "braid", "crest", "long", "bob", "locs", "half", "fringe", "double", "topknot", "swept")
HIS = ("curls", "cloud", "wild", "swept", "bun", "topknot", "tail", "crest", "crop", "crop", "long", "locs", "half", "fringe", "bald", "wrap", "braid")

def head_recipe(r, size, name):
    woman = r.random() < (.5 if size == "even" else .4); old = r.random() < .18
    q = dict(f=r.choice(WOMEN if woman else MEN), hair=r.choice(HERS if woman else HIS), colour=r.choice(("grey", "white", "grey") if old else ("brown", "brown", "black", "black", "umber", "chestnut")), old=old)
    if not woman and r.random() < (.75 if q["hair"] == "bald" or size != "even" else .5): q["whiskers"] = r.choice(("short", "point", "mustache", "stubble") + (("full", "long", "braid", "full") if old or size != "even" else ("short",)))
    if q["hair"] not in ("wrap", "crest", "cloud", "bald", "curls") and r.random() < .3: q["band"] = r.choice(("trim", "trim", "cloth"))
    if r.random() < (.7 if woman else .25): q["ring"] = True
    if q["hair"] in ("swept", "wild", "crop", "bun", "long", "braid", "tail", "fringe") and r.random() < .10 and size == "even": q["hat"] = "salakot"; q.pop("band", None)
    elif name == "olive-rattan" and q["hair"] in ("bun", "bob", "long", "crop", "braid") and r.random() < .25: q["hat"] = "leaves"
    elif name == "rust-sand" and q["hair"] in ("bun", "locs", "long", "crop", "braid") and r.random() < .15: q["hat"] = "feathers"
    return q, "w" if woman else "m"

def heads(job):
    name, size, seed, count, mine = job; m.use(name); r = random.Random(seed); out, seen = [], set()
    todo = [(q, "") for q in mine] if mine is not None else None
    while len(out) < count:
        q, who = todo[len(out)] if todo is not None else head_recipe(r, size, name); look = tuple(sorted((k, str(v)) for k, v in q.items() if k not in ("ring", "old")))
        if todo is None and look in seen: continue
        seen.add(look); all_ = {}; s = SIZES[size]
        for k, im in f.head(**q).items():
            a = (O - 5, O + 13); part = (im, a, (a[0], a[1] - 20))
            if k == "head_calm" and s > 1: all_["small"] = part[:2]
            all_[k[5:]] = m.larger(part, s)[:2] if s > 1 else part[:2]
        for k, draw in (("front", f.front), ("back", f.behind_view)): all_[k] = draw(**q), (O, O + 13)
        out.append((all_, q, who))
    return name, size, out

def main():
    pieces, index = [], {"known": PEOPLE, "pieces": {}, "heads": {}, "frames": {}, "builds": {b: {k: B[k] for k in ("near", "far", "neck", "upper", "fore", "waist")} for b, B in m.BUILDS.items()},
        "packs": {k: {"tops": list(P["tops"]), "skirts": list(P["skirts"]), "shoe": bool(P["shoe"])} for k, P in PACKS.items()}}
    def keep(key, im, a, bone=None):
        ys, xs = np.nonzero(im[..., 3] > 127); t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        pieces.append([key, im[t:b, l:r], [float(a[0] + PAD - l), float(a[1] + PAD - t)] + ([float(v) for v in bone] if bone else [])])
    for k, (im, a, z) in bodies().items(): keep(k, im, a, z)
    jobs = [(v, s, 100 + 10 * i + j, n, None) for i, v in enumerate(PACKS) for j, (s, n) in enumerate((("even", 64), ("heavy", 18), ("big", 26)))]
    for (v, s), known in KNOWN_HEADS.items(): jobs.append((v, s, 0, len(known), [q for _, q in known]))
    with Pool(4) as pool:
        for name, out, frames in pool.imap(village, PACKS):
            index["frames"][name] = frames
            for k, v in out.items(): keep(f"{name}/{k}", *v)
        for job, (name, size, out) in zip(jobs, pool.imap(heads, jobs, 1)):
            for i, (all_, q, who) in enumerate(out):
                id_ = f"{name}/{size}/{i}" if job[4] is None else "known/" + KNOWN_HEADS[name, size][i][0]
                calm, a = all_["calm"]; keep(f"head/{id_}", calm, a); ys, xs = np.nonzero(calm[..., 3] > 127); patches = {}
                for show, (im, _) in all_.items():
                    if show == "calm": continue
                    if show in ("small", "front", "back"): keep(f"head/{id_}/{show}", im, _); continue
                    ys, xs = np.nonzero((im != calm).any(-1)); box = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
                    pieces.append([f"head/{id_}/{show}", box, [float(a[0] + PAD - xs.min()), float(a[1] + PAD - ys.min())]])
                index["heads"][id_] = {"woman": bool(f.FACES[q["f"]].get("lash")) if job[4] is not None else who == "w", "hair": q["hair"], "colour": q["colour"], "beard": q.get("whiskers") or "", "hat": q.get("hat") or "", "band": q.get("band") or ""}
    # Shelves, tallest first. Alike pictures are stored once.
    width, x, y, row, spots, known = 1400, 0, 0, 0, [], {}
    for key, im, more in sorted(pieces, key=lambda p: -p[1].shape[0]):
        im = im.copy(); im[im[..., 3] < 128] = 0; same = im.tobytes() + bytes(im.shape[0:1])
        if same not in known:
            h, w = im.shape[:2]
            if x + w > width: x, y, row = 0, y + row + 1, 0
            known[same] = [x, y, w, h]; spots.append((im, x, y)); x += w + 1; row = max(row, h)
        index["pieces"][key] = known[same] + [round(v, 2) for v in more]
    sheet = np.zeros((y + row, width, 4), np.uint8)
    for im, x, y in spots: sheet[y:y + im.shape[0], x:x + im.shape[1]] = im
    Image.fromarray(sheet).save(OUT + "pieces.png", optimize=True)
    json.dump(index, open(OUT + "pieces.json", "w"), separators=(",", ":"))
    print(sheet.shape, len(index["pieces"]), "pieces", len(index["heads"]), "heads")

if __name__ == "__main__": main()
