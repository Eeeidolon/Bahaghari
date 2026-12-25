"""Counts the pixels of every body part in the pictures from limbs.gd.
python3 tests/limbs.py folder"""
import collections, glob, gzip, json, os, sys
import numpy as np
from scipy import ndimage as nd
from PIL import Image

folder = sys.argv[1]
W, H, N = 200, 190, 10
rows, counts = [], []
edges = collections.defaultdict(lambda: np.zeros(3))
for path in sorted(p for p in glob.glob(folder + "/*.json") if "rows" not in p):
    d = json.load(open(path))
    ids = d["ids"]
    tag = os.path.basename(path)[:-5]
    rows += d["shots"]
    for page in range(-(-len(d["shots"]) // (N * N))):
        im = np.frombuffer(gzip.open(f"{folder}/{tag}_{page:03d}.gz").read(), np.uint8).reshape(N * H, N * W)
        code = np.where((im % 12 == 0) & (im <= 12 * len(ids)), im // 12, 0)
        look = None
        if os.path.exists(f"{folder}/{tag}_{page:03d}_look.png"):
            real = np.asarray(Image.open(f"{folder}/{tag}_{page:03d}_look.png").convert("RGBA")).astype(int)
            solid = real[..., 3] > 127
            look = nd.distance_transform_edt(solid), solid, real[..., :3].max(-1) < 40
        for i in range(min(N * N, len(d["shots"]) - page * N * N)):
            cell = code[i // N * H:(i // N + 1) * H, i % N * W:(i % N + 1) * W]
            if look is not None: # colour right at the edge has no outline; one pixel in, a thin one
                away, solid, dark = (v[i // N * H:(i // N + 1) * H, i % N * W:(i % N + 1) * W] for v in look)
                edges[d["shots"][page * N * N + i][0]] += [(away == 1)[solid].sum(), (solid & ~dark & (away == 1)).sum(), (solid & ~dark & (away > 1) & (away < 2)).sum()]
            counts.append(np.bincount(cell.ravel(), minlength=len(ids) + 1)[1:len(ids) + 1])
counts = np.array(counts)
np.save(folder + "/counts.npy", counts)
json.dump(rows, open(folder + "/rows.json", "w"))
usual = {}
who = np.array([r[0] for r in rows])
for f in sorted(set(who)):
    usual[f] = np.percentile(counts[who == f], 90, axis=0)
bad = collections.defaultdict(list)
standing = 0
for r, c in zip(rows, counts):
    if r[3] > 0.3 or r[4] > 0.3 or (r[0] + r[1]).count("shield") and "archer" in r[0]: # lying, weapon let go, or a move archers never use
        continue
    standing += 1
    for k, part in enumerate(ids):
        need = {"far_fist": 0.2, "near_fist": 0.2, "head": 0.5}.get(part, 0)
        if part == "near_fist" and "-shield-" in r[0] or part == "near_fist" and r[0] == "datu-0":
            continue # behind the shield it carries
        if need and c[k] < need * usual[r[0]][k]:
            bad[(r[0].split("-", 2)[-1][:-2] if not r[0].startswith("datu") else r[0], r[1], part)].append((r[0], r[2], c[k] / max(1, usual[r[0]][k])))
def longest(hits): # the longest stretch any one fighter goes without the part
    best = 0
    for f in {h[0] for h in hits}:
        t = sorted(h[1] for h in hits if h[0] == f); run = 1
        for q, w in zip(t, t[1:] + [1e9]):
            best = max(best, run); run = run + 1 if w - q < 61 else 1
    return best * 60
bad = {k: v for k, v in bad.items() if longest(v) >= 180}
for key, hits in sorted(bad.items(), key=lambda kv: -longest(kv[1])):
    worst = min(hits, key=lambda h: h[2])
    print(*key, f"for {longest(hits)} ms, frames {len(hits)} fighters {len({h[0] for h in hits})} times {min(h[1] for h in hits):.0f}..{max(h[1] for h in hits):.0f} worst {worst[0]} {worst[1]:.0f} {worst[2]:.2f}")
print("standing frames", standing, "of", len(rows), "groups", len(bad))
if edges:
    share = {k: (v[1] / v[0], v[2] / v[0]) for k, v in edges.items()}
    print("edge without outline: %.2f%%, thin outline: %.2f%%" % tuple(100 * sum(v[k] for v in edges.values()) / sum(v[0] for v in edges.values()) for k in (1, 2)))
    for k, v in sorted(share.items(), key=lambda kv: -sum(kv[1]))[:8]: print("  %s none %.1f%% thin %.1f%%" % (k, v[0] * 100, v[1] * 100))
