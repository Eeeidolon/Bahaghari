"""The color card of each village, measured from the clothes of its fighters, and
a check that new clothes stay on it. Run from the repository root:
    python3 godot-prototype/tools/village_colors.py   # writes tools/village_colors.json"""
import json, os
import numpy as np
from PIL import Image

ART, CARD = "godot-prototype/art/", "godot-prototype/tools/village_colors.json"
light = lambda v: v @ (.3, .55, .15)

def clothes(data, who):
    """Every pixel of a fighter's chest and skirt."""
    sheet = np.array(Image.open(f"{ART}{who}_parts.png").convert("RGBA")); out = []
    for part in ("chest", "skirt"):
        m = data["parts"][who][part]; (x, y), (w, h) = m["fill"], m["size"]
        bit = sheet[y + 3:y + h:6, x + 3:x + w:6]; out.append(bit[bit[..., 3] > 0][:, :3])
    return np.concatenate(out).astype(float)

def dyed(v, village):
    """Only the cloth in the village's own color."""
    r, g, b = v.T
    if village == "olive-rattan": keep = (g >= r * .74) & (g < r * 1.2) & (b < g * .72) & (r < 128)
    elif village == "indigo-clay": keep = (b >= r * .86) & (r < 120)
    else: keep = (r > g * 1.75) & (g < b * 1.75) & (r < 175)
    return v[keep & (light(v) > 28)]

def trims(v):
    r, g, b = v.T
    return v[(light(v) > 85) & (g > r * .66) & (g < r * .9) & (b > g * .5)]

def ramp(v, stops=((0, .06), (.06, .22), (.22, .42), (.42, .64), (.64, .88), (.88, 1))):
    v = v[np.argsort(light(v))]
    return ["#%02x%02x%02x" % tuple(np.median(v[int(len(v) * a):max(int(len(v) * b), int(len(v) * a) + 1)], 0).astype(int)) for a, b in stops]

def look(v):
    """Brightness and hue of a cloth, as three plain numbers."""
    r, g, b = v[light(v) > 40].T
    return [float(np.median(light(v))), float(np.median(g / r)), float(np.median(b / r))]

def main():
    data = json.load(open(ART + "parts.json")); card = {}
    for village in ("olive-rattan", "indigo-clay", "rust-sand"):
        people = [w for w in data["order"] if w.startswith(village)]
        # Cloth that was painted in to fill gaps is no example of the real one.
        flat = {(107, 99, 49), (86, 80, 38), (64, 57, 27), (124, 53, 40), (100, 40, 31), (74, 28, 24)}
        real = {w: np.array([p for p in clothes(data, w) if tuple(p.astype(int)) not in flat]) for w in people}
        cloth = {w: dyed(v, village) for w, v in real.items()}; cloth = {w: v for w, v in cloth.items() if len(v) > 60}
        every = np.concatenate(list(cloth.values())); hue = every[:, 1] / every[:, 0] if village != "rust-sand" else every[:, 2] / every[:, 0]
        low, high = np.percentile(hue, (35, 65)); looks = np.array([look(v) for v in cloth.values()])
        card[village] = {"warm": ramp(every[hue <= low]), "cool": ramp(every[hue >= high]), "trim": ramp(np.concatenate([trims(v) for v in real.values()])),
            "from": np.percentile(looks, 10, 0).round(3).tolist(), "to": np.percentile(looks, 90, 0).round(3).tolist(), "people": len(cloth)}
        print(village, json.dumps(card[village]))
    json.dump(card, open(CARD, "w"), indent=1)

if __name__ == "__main__":
    main()
