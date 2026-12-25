"""Builds the small Indigo Clay and Rust Sand villages out of the live game's own pictures
of them: houses, gate, palisade, farm and training yard are cut out and set closer
together, on the same factions' ground. From godot-prototype: python3 tools/make_faction_villages.py [sheet.png]
Olive Rattan's village comes from export_village.cjs."""
import json, os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '../..')
PLANS = json.loads(subprocess.check_output(['node', '-e', '''
global.Image=class{};global.BahaghariArt={};global.BahaghariOliveVillage={};require('./faction-villages.js');
console.log(JSON.stringify(BahaghariOliveVillage.plans))'''], cwd=ROOT))
W, H = 1000, 562


def load(faction, name):
    return np.array(Image.open(f'{ROOT}/art/scenery/{faction}/{name}.png').convert('RGB')).astype(int)


def grassy(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (g > r * 0.8) & (b < g * np.where(r > 150, 0.38, 0.56))


def earthy(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 165) & (abs(g / np.maximum(r, 1) - 0.56) < 0.09) & (abs(b / np.maximum(r, 1) - 0.32) < 0.09)


def cut(pic, poly, scale=2, tight=True, earth=9, holes=(), keep=()):
    """The picture inside an outline (in ground units), without the grass around the thing itself.
    Bare earth is only taken off close to the outline: planks have nearly its colour."""
    pts = [(x * scale, y * scale) for x, y in poly]
    l, t = [int(max(0, min(p[k] for p in pts) - 5)) for k in (0, 1)]
    r, b = int(min(1536, max(p[0] for p in pts) + 5)), int(min(1024, max(p[1] for p in pts) + 5))
    m = Image.new('L', (r - l, b - t)); d = ImageDraw.Draw(m)
    d.polygon([(x - l, y - t) for x, y in pts], fill=255)
    if tight:
        m = m.filter(ImageFilter.MaxFilter(7)); d = ImageDraw.Draw(m) # the outlines were drawn a little too close
    for hole in holes:
        d.polygon([(x * scale - l, y * scale - t) for x, y in hole], fill=0)
    m = np.array(m) > 0
    rgb = pic[t:b, l:r]
    if tight:
        inner = nd.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1]
        soft = m & (grassy(rgb) | earthy(rgb) & (inner < earth))
        for a, u, c, w in keep:
            soft[max(0, u - t):w - t, max(0, a - l):c - l] = False
        seed = m & (inner < 3)
        m = m & ~nd.binary_propagation(seed & soft, mask=soft, structure=np.ones((3, 3)))
        lab, n = nd.label(nd.binary_opening(m, np.ones((3, 3))))
        if n:
            size = nd.sum(lab > 0, lab, range(1, n + 1))
            m &= nd.binary_dilation(np.isin(lab, 1 + np.flatnonzero(size > max(size) * 0.05)), np.ones((3, 3)))
    return Image.fromarray(np.dstack([rgb, m * 255]).astype(np.uint8), 'RGBA')


def rect(l, t, r, b):
    return [(l, t), (r, t), (r, b), (l, b)]


class Place:
    """One village being put together. Everything is in pictures' pixels, two to a ground unit."""

    def __init__(self, faction):
        self.pic, self.land = load(faction, 'village'), load(faction, 'ground')
        self.ground = np.zeros((H, W, 3), int)
        self.pieces, self.solid = [], []
        rng = np.random.default_rng(7)
        self.rough = nd.gaussian_filter(rng.standard_normal((H // 2, W // 2)), 1.1)
        self.rough = np.kron(self.rough / self.rough.std(), np.ones((2, 2)))

    def lay(self, box, dx, dy, edge=9, src=None):
        """Copies ground so that `box` of the village is filled from (x - dx, y - dy); its edge is ragged like grass."""
        l, t, r, b = box
        y, x = np.mgrid[0:H, 0:W]
        far = lambda d, at_edge: np.where(at_edge, 99, d)
        inside = np.minimum.reduce([far(x - l, l <= 0), far(r - 1 - x, r >= W), far(y - t, t <= 0), far(b - 1 - y, b >= H)])
        on = inside > (edge * (1 + 0.6 * self.rough) if edge else -1)
        on &= (inside >= 0)
        sy, sx = np.clip(y - dy, 0, 1023), np.clip(x - dx, 0, 1535)
        self.ground[on] = (self.land if src is None else src)[sy[on], sx[on]]

    def on_ground(self, image, x, y):
        a = np.array(image); h, w = a.shape[:2]
        t, l = max(0, -y), max(0, -x)
        a = a[t:min(h, H - y), l:min(w, W - x)]
        spot = self.ground[y + t:y + t + a.shape[0], x + l:x + l + a.shape[1]]
        spot[a[..., 3] > 0] = a[..., :3][a[..., 3] > 0]

    def take(self, poly, **how):
        """A cut-out and the corner it came from."""
        c = cut(self.pic, poly, scale=1, **how)
        return c, int(max(0, min(p[0] for p in poly) - 5)), int(max(0, min(p[1] for p in poly) - 5))

    def put(self, parts, depth, fade=0, tree=False, target=False):
        """Pictures at their corners, drawn as one thing that people stand behind or before."""
        whole = Image.new('RGBA', (W, H))
        for image, x, y in parts:
            layer = Image.new('RGBA', (W, H)); layer.paste(image, (x, y)); whole.alpha_composite(layer)
        l, t, r, b = whole.getbbox()
        self.pieces.append({'image': whole.crop((l, t, r, b)), 'at': [l, t], 'depth': depth, 'fade': fade, 'tree': tree, 'target': target})

    def move(self, poly, dx, dy, depth, fade=0, target=False, tree=False, **how):
        c, x, y = self.take(poly, **how)
        self.put([(c, x + dx, y + dy)], depth + dy, fade + dy if fade else 0, tree, target)

    def save(self, n, info, open_at):
        out = os.path.join(HERE, '../art/village_map')
        x = y = shelf = 0
        for p in sorted(self.pieces, key=lambda p: -p['image'].height):
            w, h = p['image'].size
            if x + w > W:
                x, y, shelf = 0, y + shelf + 2, 0
            p['from'] = [x, y, w, h]; x += w + 2; shelf = max(shelf, h)
        atlas = Image.new('RGBA', (W, y + shelf))
        for p in self.pieces:
            atlas.paste(p.pop('image'), p['from'][:2])
        atlas.save(f'{out}/pieces{n}.png', optimize=True)
        Image.fromarray(self.ground.astype(np.uint8)).save(f'{out}/ground{n}.png', optimize=True)
        my, mx = np.mgrid[0:H // 2, 0:W // 2] * 2 + 1
        ok = open_at(mx, my)
        for l, t, r, b in self.solid:
            ok &= ~((mx > l) & (mx < r) & (my > t) & (my < b))
        Image.fromarray((ok * 255).astype(np.uint8)).save(f'{out}/walk{n}.png')
        json.dump({'pieces': self.pieces, **info}, open(f'{out}/village{n}.json', 'w'))


def spots(**at):
    names = {'healer': 'Healing House', 'requests': 'Gathering Place', 'train': 'Training Yard', 'farm': 'Farm', 'arena': 'Arena Gate'}
    return {k: {'name': names[k], 'at': at[k][0], 'sign': at[k][1]} for k in names}


def units(poly):
    return [(x * 2, y * 2) for x, y in poly]


def indigo():
    """Gathering Place on the left, Healing House by the stream and its bridge, rice below."""
    v = Place('indigo-clay'); plan = PLANS['indigo-clay']
    house = {b['id']: b for b in plan['buildings']}
    v.lay((0, 0, W, H), -300, -330, 0)
    v.lay((640, 0, W, H), -536, -330)
    v.lay((548, 120, 900, 330), -412, -300) # trodden earth before the house
    v.lay((520, 400, 772, 520), -500, 170) # and in the yard
    # The palisade, whole posts at the foot instead of bushes.
    up, gate = -14, -300
    fence = np.zeros((130, W, 4), np.uint8)
    for x in range(W):
        fence[:26, x, :3] = v.pic[:26, 930 + x % 600]
        fence[26:, x, :3] = v.pic[26:130, 546 + x % 62]
    fence[..., 3] = 255
    fence[124:, :, 3] = 0
    fence[74:, 700 + gate:836 + gate] = 0
    v.on_ground(Image.fromarray(np.dstack([v.pic[40:168, 700:836], np.full((128, 136), 255)]).astype(np.uint8)), 400, 28)
    flag, fx, fy = v.take(rect(890, 44, 932, 116))
    v.put([(Image.fromarray(fence), 0, up)] + [(flag, x, fy + up) for x in (590, 900)], 104)
    v.move([(650, 0), (884, 0), (884, 30), (876, 40), (876, 170), (660, 170), (660, 40), (650, 30)], gate, -12, 150, 74, holes=[rect(716, 74, 820, 172)])
    roof = [q for q in house['requests']['poly'] if not (150 < q[0] < 240 and q[1] < 195)]
    at = roof.index([146, 205]) + 1
    v.move(units(roof[:at] + [[150, 184], [234, 184], [236, 190]] + roof[at:]), -180, -330, 570, 464, keep=[(306, 369, 468, 392)])
    v.move(units(house['healer']['poly'][:-3]) + [(1268, 630), (1170, 630), (1170, 614), (1000, 614), (990, 574), (990, 484)], -400, -330, 566, 464, keep=[(1174, 570, 1258, 626)])
    # The rice field: the back row of the farm, open towards the path.
    v.lay((26, 380, 396, 500), -1026, 160, 5)
    fx = -860
    v.on_ground(cut(v.pic, rect(912, 740, 1236, 818), scale=1, earth=0), 907 + fx, 735 - 362)
    c, x, y = v.take(rect(916, 696, 1240, 742)); v.put([(c, x + fx, y - 362)], 376)
    c, x, y = v.take(rect(916, 738, 1240, 818)); v.put([(c, x + fx, y - 362)], 452, tree=True)
    c, x, y = v.take(rect(886, 884, 1236, 930))
    v.put([(c, x + fx, y - 430)], 500)
    # The yard: a rail and two things to hit.
    c, x, y = v.take(rect(920, 696, 1166, 742)); v.put([(c, x - 386, y - 346)], 392)
    v.move(rect(1064, 200, 1130, 296), -495, 172, 292, target=True, earth=99)
    v.move(rect(1172, 204, 1242, 296), -470, 172, 292, target=True, earth=99)
    v.solid += [[8, 100, 380, 250], [572, 100, 896, 250], [24, 250, 110, 276], [294, 250, 372, 276], [588, 250, 652, 276], [758, 250, 880, 280],
        [355, 90, 416, 158], [520, 90, 580, 158], [20, 366, 380, 456], [0, 484, 396, 503], [534, 384, 782, 396], [568, 448, 636, 466], [704, 448, 760, 466]]
    v.save(1, {'spawn': [470, 320], 'farmer': {'work': [250, 471], 'home': [440, 440]},
        'garden': [0, 340, 400, 170], 'gate': [440, 100, 56, 44],
        'steps': {'healer': [[706, 280], [706, 238], [706, 222]], 'requests': [[202, 282], [202, 224]]}, 'wide': {'healer': 44, 'requests': 76},
        'house': {'healer': [572, 50, 318, 232], 'requests': [4, 40, 376, 242]},
        'places': spots(healer=([706, 290], [731, 74]), requests=([202, 294], [192, 81]), train=([640, 488], [655, 372]), farm=([426, 472], [200, 362]), arena=([468, 166], [468, 76]))},
        lambda x, y: (x > 14) & (y < 502) & ((y > 118) | (y > 60) & (abs(x - 468) < 44)) & (x < np.where(y > 420, 752, np.where(y > 300, 768, 850))))


def rust():
    """The Gathering Place above, the Healing House below it by the sun stones, the farm on the right."""
    v = Place('rust-sand'); plan = PLANS['rust-sand']
    house = {b['id']: b for b in plan['buildings']}
    v.lay((0, 0, W, H), -20, -244, 0)
    v.lay((524, 150, 690, 290), -420, 40) # the way to the gate
    v.lay((700, 190, W, 300), -150, -100) # the practice ground
    v.lay((420, 505, W, H), -260, -374, 5) # the stream along the bottom
    up = -10
    posts = [*range(1160, 1190), *range(1288, 1334), *range(1382, 1422)] # without the bushes and banners
    fence = np.zeros((208, W, 4), np.uint8)
    for x in range(W):
        fence[:44, x, :3] = v.pic[:44, 1160 + x % 370]
        fence[44:, x, :3] = v.pic[44:208, posts[(x + 20) % len(posts)]]
    fence[..., 3] = 255
    fence[196:, :, 3] = 0
    gate = -410
    fence[96:, 970 + gate:1082 + gate] = 0
    v.on_ground(Image.fromarray(np.dstack([v.pic[60:206, 964:1090], np.full((146, 126), 255)]).astype(np.uint8)), 964 + gate, 56)
    flag, fx, fy = v.take(rect(1336, 88, 1380, 168))
    v.put([(Image.fromarray(fence), 0, up)] + [(flag, x, fy + up) for x in (756, 902)], 180)
    v.move([(896, 0), (1154, 0), (1154, 100), (1122, 110), (1122, 212), (926, 212), (926, 110), (896, 100)], gate, -4, 196, 92, holes=[rect(983, 92, 1068, 214)])
    v.move(units(house['requests']['poly']), -16, -240, 470, 370)
    v.move(units(house['healer']['poly'][:-5]) + [(340, 740), (64, 740), (50, 700), (50, 616)], -16, -244, 684, 582)
    # The farm, with fewer plants to a row and open towards the sun stones.
    fx, fy = -110, -290
    whole = cut(v.pic, units(plan['garden']['poly']), scale=1, earth=0)
    x0, y0 = 653, 583
    # Each row is closed up where both sides of the gap look most alike.
    a = np.array(whole).astype(int); rows = [(0, 38), (38, 98), (98, 132), (132, 168), (168, a.shape[0])]
    def apart(row, s, skip):
        return abs(a[row[0]:row[1], s - 3:s + 3] - a[row[0]:row[1], s + skip - 3:s + skip + 3]).sum()
    joins = {skip: [min(range(90, 380), key=lambda s: apart(row, s, skip)) for row in rows] for skip in range(150, 186)}
    skip = min(joins, key=lambda k: sum(apart(row, s, k) for row, s in zip(rows, joins[k])))
    short = np.zeros((a.shape[0], a.shape[1] - skip, 4), np.uint8)
    for (t, b), s in zip(rows, joins[skip]):
        short[t:b, :s], short[t:b, s:] = a[t:b, :s], a[t:b, s + skip:]
    def farm(l, t, r, b): # in the shortened farm's own pixels
        part = np.zeros_like(short); part[t:b, l:r] = short[t:b, l:r]
        return [(Image.fromarray(part), x0 + fx, y0 + fy)]
    wide = short.shape[1]
    v.on_ground(farm(44, 14, wide - 30, 217)[0][0], x0 + fx, y0 + fy)
    v.put(farm(34, 0, wide, 37), 612 + fy)
    v.put(farm(wide - 48, 37, wide, 177), 758 + fy)
    v.put(farm(34, 155, wide, 219), 792 + fy)
    v.move(rect(950, 284, 1024, 396), -176, -128, 392, target=True, earth=99)
    v.move(rect(1074, 284, 1156, 390), -174, -122, 386, target=True, earth=99)
    v.solid += [[36, 150, 430, 230], [36, 230, 196, 266], [306, 230, 430, 266], [24, 306, 336, 470], [24, 466, 170, 480], [250, 466, 336, 480],
        [520, 150, 566, 200], [656, 150, 712, 200], [790, 250, 830, 266], [908, 250, 966, 266],
        [586, 306, 990, 386], [586, 426, 990, 470], [580, 480, 1000, 503], [972, 300, 1000, 500], [586, 310, 990, 324]]
    v.save(2, {'spawn': [560, 270], 'farmer': {'work': [700, 408], 'home': [536, 400]},
        'garden': [580, 296, 420, 210], 'gate': [580, 130, 60, 60],
        'steps': {'healer': [[212, 484], [205, 446], [199, 432]], 'requests': [[252, 274], [252, 226]]}, 'wide': {'healer': 40, 'requests': 56},
        'house': {'healer': [14, 300, 336, 190], 'requests': [12, 60, 444, 210]},
        'places': spots(healer=([212, 494], [176, 304]), requests=([252, 284], [236, 81]), train=([860, 284], [860, 132]), farm=([560, 408], [790, 312]), arena=([610, 212], [610, 84]))},
        lambda x, y: (x > 14) & (x < W - 14) & (y < 502) & ((y > 204) | (y > 90) & (abs(x - 610) < 40)))


if __name__ == '__main__':
    indigo()
    rust()
