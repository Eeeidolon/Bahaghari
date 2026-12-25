"""Heads, arms and legs, painted from nothing. The old sprites are only the example for
size, tones and light, so no part can be missing or cut off.
In a head (0, 0) is the eye, x forward, y down."""
import numpy as np
from scipy import ndimage as nd
import make_layers as m
from make_layers import GRAIN, MID, TONES, X, Y, blank, paint, poly, way
from cut_parts import PAD, rgb

SKIN = ("#4a2413", "#70391d", "#93502a", "#ad6334", "#bf733e", "#cd7f45", "#dd8d4c", "#eba05c")
SHAVED = ("#3b2018", "#553022", "#6d402c", "#7f4c33", "#8d583b", "#99623f", "#a66b45", "#b2764d")
HAIR = {"brown": ("#140b0a", "#261613", "#3a231e", "#4f302a", "#684038", "#825347"), "umber": ("#120b0a", "#221513", "#33201c", "#45302a", "#5a4038", "#70544a"),
        "black": ("#0b090b", "#171216", "#241d22", "#332a30", "#443a41", "#5a4f57"), "grey": ("#2b2627", "#4c4444", "#6d6262", "#8f8382", "#b0a5a0", "#d3cac2"),
        "chestnut": ("#170b08", "#331911", "#50281a", "#6d3924", "#8a4c31", "#a86543"), "red": ("#1d0a08", "#3e150f", "#612217", "#7e3120", "#9b442b", "#b85d3c"), "white": ("#4b4444", "#746a68", "#9c918c", "#beb4ac", "#dcd4ca", "#f3eee4")}
DARK, LINE = "#120a0a", "#4a2413"

def dot(im, x, y, tone, w=1, h=1): # pixels counted from the eye
    im[MID + y:MID + y + h, MID + x:MID + x + w] = (*rgb(tone), 255)

# ------------------------------------------------------------------------ faces
# nose: how far, how high its tip, how wide at the bottom; jaw: chin height, how far forward, how deep behind
FACES = {
    "broad": dict(nose=(9.4, 5, 2.4), chin=(12.8, 6.6), jaw=(-7, 9), brow=2.6, tilt=.5, eye=1),
    "stern": dict(nose=(10, 5.4, 2.4), chin=(13.6, 7.2), jaw=(-7, 10.4), brow=3, tilt=1.6, eye=0),
    "sharp": dict(nose=(10.4, 5, 1.8), chin=(13.4, 6.4), jaw=(-6, 8), brow=2.2, tilt=1.1, eye=1),
    "young": dict(nose=(9, 5, 1.8), chin=(11.8, 5.6), jaw=(-6, 8), brow=1.9, tilt=.2, eye=2),
    "heavy": dict(nose=(10.2, 5.8, 3), chin=(14.2, 7.6), jaw=(-7.5, 11.6), brow=3.2, tilt=1, eye=0),
    "lean": dict(nose=(10.6, 5.6, 1.8), chin=(13.8, 6), jaw=(-5.5, 8), brow=2, tilt=.6, eye=1, cheek=1),
    "soft": dict(nose=(8.8, 5, 1.6), chin=(11.6, 5.4), jaw=(-6, 7.6), brow=1.5, tilt=.1, eye=2, lash=1, lips=1),
    "bright": dict(nose=(8.6, 4.6, 1.6), chin=(11.4, 5.2), jaw=(-6, 7.4), brow=1.4, tilt=-.3, eye=2, lash=1, lips=1),
    "keen": dict(nose=(9.4, 4.8, 1.5), chin=(12, 5.6), jaw=(-6, 7.6), brow=1.7, tilt=.9, eye=1, lash=1, lips=1),
    "strong": dict(nose=(9.4, 5.2, 2.2), chin=(12.8, 6.4), jaw=(-6.6, 9.2), brow=2, tilt=.5, eye=1, lash=1, lips=1),
    "calm": dict(nose=(9, 5.2, 1.8), chin=(12, 5.6), jaw=(-6, 8), brow=1.5, tilt=-.1, eye=1, lash=1, lips=1),
    "wise": dict(nose=(9.8, 5.6, 2.2), chin=(12.6, 6), jaw=(-6, 8.4), brow=2, tilt=.2, eye=0, cheek=1),
}
SHOW = {"calm": ("open", 0, ""), "blink": ("shut", 0, ""), "talk": ("open", 1.6, "talk"), "grit": ("tight", 1, "grit"), "shout": ("open", 3.4, "shout"),
        "hurt": ("wince", 1.4, "grit"), "ko": ("shut", 1, "slack"), "pant": ("shut", 2.2, "talk"), "happy": ("shut", .8, "smile"), "cheer": ("shut", 3, "shout")}

def face(im, f, show, old, beard=False):
    q = FACES[f]; lids, drop, kind = SHOW[show]; nx, ny, nw = q["nose"]; cy, cx = q["chin"]; jx, jy = q["jaw"]; lip = 8.4
    d = drop
    front = [(5, -8.6), (7.7, -7), (8.1, -3), (6.9, -.6), (nx - 1.2, ny - 1.6), (nx, ny), (nx - .4, ny + 1.1), (7.2, ny + 1.9), (7.7, lip - .9), (7.1, lip), (7.5, lip + 1.1 + d), (6.6, lip + 2 + d), (cx + .7, cy - 1.6 + d), (cx - .4, cy + d * .9), (cx - 4, cy + .5 + d * .8), (-2, cy - .8 + d * .4), (jx, jy), (-9, 3), (-9, -5), (-2, -8.6)]
    area = poly(front)
    back = .16 * np.clip((-X - 2.5) / 5, 0, 1)
    light = .70 - back + .16 * np.clip((X - 3) / 5, 0, 1) * (Y < 1) + .07 * (np.hypot(X - 3.5, Y - 5.2) < 2.4) - .20 * np.clip((Y - cy - d * .7 + 2.4 - .10 * X) / 3, 0, 1) - .08 * (Y > 6) * (X < -1)
    paint(im, area, light, SKIN, .12)
    # nose: a lit bridge, a dark nostril
    for k in range(int(nw + .5)): dot(im, int(nx) - 3 - k, int(ny) + 1, SKIN[2] if k == 0 else SKIN[3])
    dot(im, int(nx) - 2, int(ny) - 1, SKIN[7]); dot(im, int(nx) - 2, int(ny), SKIN[6])
    if q.get("cheek") or old: dot(im, 2, 6, SKIN[3]); dot(im, 1, 7, SKIN[3])
    if old: dot(im, -2, 3, SKIN[3]); dot(im, -3, 2, SKIN[3]); dot(im, 4, -5, SKIN[4], 3)
    # eye
    e = q["eye"]; tall = 3 if e else 2
    if lids in ("open", "tight"):
        h = tall if lids == "open" else 2; top = 1 if lids == "open" else 2
        dot(im, 0, top - 1, DARK, 6); dot(im, 1, top, "#f4efe6", 2, h); dot(im, 3, top, "#1c0f0d", 2, h); dot(im, 5, top, "#8d7468" if e else SKIN[2], 1, max(1, h - 1))
        if e == 2: dot(im, 3, top, "#4b2c22")
        dot(im, 1, top + h, SKIN[3], 4); dot(im, 0, top, SKIN[2])
        if q.get("lash"): dot(im, -1, top - 1, DARK); dot(im, -1, top, "#3a1d14")
    elif lids == "shut":
        dot(im, 0, 1, SKIN[4], 6, 2); dot(im, 0, 3, DARK, 5); dot(im, 0, 0, SKIN[3], 6)
        if q.get("lash"): dot(im, -1, 2, DARK)
    else:
        dot(im, 0, 1, SKIN[3], 6, 3); dot(im, 1, 2, DARK, 4); dot(im, 0, 1, DARK); dot(im, 5, 1, DARK); dot(im, 0, 3, SKIN[2]); dot(im, 4, 3, SKIN[2])
    return area, d

def brow(im, f, show, tones):
    q = FACES[f]; w = q["brow"]; t = q["tilt"] + {"shout": 1.2, "grit": 1.2, "hurt": -1.2, "ko": -.6, "happy": -.8, "cheer": -.8, "pant": -.4}.get(show, 0)
    up = {"happy": -.7, "cheer": -1, "hurt": .4}.get(show, 0)
    far, along, _ = way([(-.6, -1.9 - t * .6 + up), (3, -2.6 + up), (7, -1.8 + t * .55 + up)])
    paint(im, (far <= w / 2) & (X < 7.6), .12 + .1 * (along < 3), tones, 0)

def mouth(im, f, show, beard):
    q = FACES[f]; _, d, kind = SHOW[show]; y = 8
    n = int(np.ceil(d))
    if kind in ("", "slack"):
        dot(im, 3, y, SKIN[1] if not beard else "#3a1712", 4); 
        if q.get("lips"): dot(im, 4, y + 1, "#b0563c", 3); dot(im, 5, y - 1, "#a04c34", 2)
        elif not beard: dot(im, 4, y + 2, SKIN[3], 2)
        if kind == "slack": dot(im, 4, y + 1, "#3a1014", 3)
    elif kind == "smile":
        dot(im, 2, y - 1, SKIN[1]); dot(im, 3, y, "#f3e6d2", 4); dot(im, 3, y + 1, "#5a1a1c", 4)
    elif kind == "grit":
        dot(im, 2, y, "#3a1014", 5, 2); dot(im, 3, y, "#f3e6d2", 4, 1 if n < 2 else 2); dot(im, 4, y, "#b9a48f"); dot(im, 6, y, "#b9a48f")
    elif kind == "talk":
        dot(im, 3, y, "#2c0c10", 4, n); dot(im, 4, y + n - 1, "#8c3a34", 2)
    elif kind == "shout":
        dot(im, 2, y, "#2c0c10", 5, n + 1); dot(im, 3, y, "#f3e6d2", 4); dot(im, 3, y + n, "#b8493f", 3)

# ------------------------------------------------------------------------- hair
class Hair:
    def __init__(self, tones): self.tones, self.low, self.top = tones, blank(), blank() # behind the ear and face, and before them
    def lay(self, im, area, light, edge=True, tones=None):
        if edge:
            rim = nd.binary_dilation(area) & ~area & (im[..., 3] > 0); im[rim, :3] = rgb(self.tones[0])
        paint(im, area, light, tones or self.tones, .16)
    def cap(self, points, flow=(.5, 1.0), im=None, step=.62, base=.56):
        area = poly(points); u = X * flow[0] + Y * flow[1]
        light = base + .13 * np.sin(u * 1.5 + .4 * np.sin(X * .3)) + .10 * np.sin(u * .55 + 1) - .026 * (Y + 6) - .012 * abs(X + 3)
        self.lay(self.low if im is None else im, area, light)
    def lock(self, points, wide, thin=.3, im=None, shine=0.0):
        far, along, side = way(points); long = along.max() or 1; t = along / long
        half = np.interp(t, (0, .25, 1), (wide * .8, wide, thin))
        light = .60 + shine - .24 * side / wide * np.sign(points[-1][0] - points[0][0] or 1) * -1 - .014 * (Y + 4) - .10 * t + .10 * np.sin(side * 2.4)
        self.lay(self.low if im is None else im, far <= half, light)
    def curl(self, x, y, r, im=None):
        far = np.hypot(X - x, Y - y); light = .56 - .075 * (X - x) * .6 - .085 * (Y - y) - .012 * (y + 5) + .12 * (abs(far - r * .55) < .6)
        self.lay(self.low if im is None else im, far <= r, light)
    def tie(self, a, b, half, tones, im=None):
        im = self.low if im is None else im; far, along, side = way([a, b]); area = far <= half
        rim = nd.binary_dilation(area) & (im[..., 3] > 0) & ~area; im[rim, :3] = rgb(DARK); paint(im, area, .74 - .12 * side, tones, .05)

CAP = [(8.6, -8), (7.4, -5.8), (4, -7.2), (.5, -5.6), (-2, -1.5), (-4.5, 1), (-6, 2), (-7, 8), (-12, 9), (-16, 4), (-17.5, -2), (-16.5, -8), (-13, -12.5), (-7, -15.4), (0, -15.6), (5.6, -13)]
SHORT = [(8.4, -8), (7.6, -6.4), (4, -7.6), (.5, -6.4), (-2.5, -2), (-4.5, 1), (-6, 2), (-7.5, 6.5), (-12, 7), (-14.8, 2), (-15.6, -3), (-14.6, -8), (-11, -12), (-6, -14), (0, -14), (5.4, -12)]
SKULL = [(7.6, -8), (8, -4), (2, 2), (-6, 9), (-11, 8), (-14, 2), (-14.6, -3), (-13.6, -7.6), (-10.4, -11.4), (-6, -13), (0, -13), (5, -11.6)]

def hair_curls(h):
    h.cap(SHORT)
    for x, y, r in [(-13, 7, 3), (-15.5, 3, 3.4), (-16.5, -2, 3.5), (-15, -7, 3.5), (-11.5, -11, 3.6), (-7, -13.4, 3.6), (-2, -14, 3.5), (3, -13, 3.4), (7, -10.4, 3), (-11, 2, 3.2), (-12, -3.5, 3.4), (-8, -8, 3.6), (-3, -9.4, 3.4), (2, -9.8, 3.1), (6.6, -7.4, 2.5), (-6.4, -3, 2.8)]: h.curl(x, y, r)
def hair_cloud(h):
    for x, y, r in [(-14, 10, 3.6), (-18, 5, 4.2), (-20, -1, 4.4), (-19, -8, 4.6), (-15, -14, 4.8), (-8.5, -17, 4.8), (-1, -17.6, 4.8), (6, -15, 4.4), (10, -10, 3.8), (-13, 4, 4.4), (-14, -4, 5), (-9, -10, 5), (-2, -11, 4.6), (4.4, -10, 3.8), (8.4, -7, 2.8), (-7, -3, 3.6)]: h.curl(x, y, r)
def hair_wild(h):
    h.cap(CAP, (.7, .8))
    for a, b, c, w in [((-10, 3), (-16, 6), (-21, 11), 3.2), ((-11, -1), (-18, 2), (-25, 4), 3.4), ((-11, -5), (-18, -4), (-25, -5), 3.4), ((-10, -9), (-16, -11), (-22, -13), 3.4), ((-7, -11), (-11, -16), (-15, -20), 3.2), ((-2, -12), (-3, -17), (-5, -21), 3), ((3, -11), (6, -15), (8, -18), 2.8)]: h.lock([a, b, c], w)
    for a, b, c, w in [((-3, -12), (3, -12), (10, -5), 2.8), ((-4, -9), (0, -8), (3, -2.8), 2.6), ((2, -11), (8, -9), (12, -3), 2.4)]: h.lock([a, b, c], w, im=h.top)
def hair_swept(h):
    h.cap(CAP, (.45, 1))
    for a, b, c, w in [((3, -9), (-6, -6), (-20, 8), 3), ((5, -11), (-6, -10), (-23, 2), 3.2), ((6, -12), (-6, -14), (-23, -6), 3), ((-6, 1), (-12, 6), (-18, 11), 2.8)]: h.lock([a, b, c], w)
    h.lock([(-2, -13), (5, -13.6), (9.5, -7)], 2.4, im=h.top)
def hair_bun(h):
    h.cap(SHORT, (.35, 1.1)); h.curl(-18.5, -4, 5.2); h.curl(-19.5, -5, 3); h.tie((-14.6, -7), (-13.8, -1), 1, "trim")
def hair_topknot(h):
    h.cap(SHORT, (.8, .7)); h.curl(-12.5, -16.5, 5); h.curl(-13, -17.5, 2.8); h.tie((-13.6, -11.6), (-8.4, -14.2), 1.1, "trim")
def hair_tail(h):
    h.cap(SHORT, (.55, 1))
    for a, b, c, w in [((-13, -11), (-20, -12), (-26, 2), 3.6), ((-13, -9), (-20, -5), (-23, 9), 3.8), ((-13, -12), (-19, -17), (-28, -11), 3.2), ((-13, -8), (-17, -1), (-17, 10), 3)]: h.lock([a, b, c], w)
    h.tie((-14.4, -13), (-11.4, -6.6), 1.3, "trim")
def hair_braid(h):
    h.cap(SHORT, (.55, 1))
    for k in range(8): h.curl(-15 - 2.4 * np.sin(k * .5), 2 + k * 3.7, 3.7 - k * .2)
    h.tie((-14.4, 29), (-18, 29), 1.2, "trim"); h.lock([(-16, 30), (-16, 35)], 2, 1)
def hair_crest(h):
    h.cap([(8.4, -9), (7.6, -6.6), (2, -9.4), (-6, -9.6), (-12, -5), (-14, 3), (-17.6, 6), (-20.5, 0), (-20, -8), (-15, -14.6), (-7, -18.6), (1, -18.8), (6.6, -15)], (1, .35), step=.9)
    for a, b, w in [((-13, -9), (-20.5, -12), 2.4), ((-9, -12), (-14, -18), 2.6), ((-4, -13), (-6, -20.5), 2.6), ((2, -13), (3, -20), 2.6), ((-14, -4), (-22, -5), 2.4), ((-15, 1), (-22, 3), 2.2)]: h.lock([a, b], w, .8)
def hair_crop(h): h.cap([(8, -8), (7.4, -6.6), (3, -7.4), (.6, -6), (-1.6, -2), (-3.4, 1), (-5.5, 1.5), (-7.5, 5), (-11, 6.4), (-14, 2), (-15, -3), (-14, -8), (-10.6, -12), (-6, -13.8), (0, -13.8), (5, -12)], (1.4, .5), base=.44)
def hair_long(h):
    for a, b, c, w in [((-10, -2), (-16, 8), (-15, 27), 4), ((-8, 0), (-11, 10), (-10, 24), 3.6), ((-12, -4), (-20, 6), (-21, 24), 3.8)]: h.lock([a, b, c], w, .8)
    h.cap(CAP, (.5, .9)); h.lock([(2, -12), (-6, -9), (-14, 6)], 3)
    h.lock([(-1, -10), (-2.6, -4), (-4, 4)], 1.6, im=h.top)
def hair_bob(h):
    h.cap([(8.6, -8), (7.8, -4.4), (2, -5.4), (-1, -3), (-3.4, 3), (-4, 11), (-9, 13), (-16, 12), (-18.6, 4), (-18.4, -4), (-15.6, -10.6), (-9, -15.4), (0, -15.8), (5.8, -13)], (.95, .3))
    h.lock([(-1, -11), (-3.4, -3), (-4.4, 9)], 2.4, 1.4, im=h.top)
def hair_locs(h):
    for k, x in enumerate((-20, -17, -14, -11, -8)): h.lock([(-8 + k * .5, -9 + k), (x, 2 + k), (x - 1 + k * .4, 18 - abs(k - 2) * 2.2)], 2, 1.4)
    h.cap(SHORT, (.8, .6))
    for a, b, c in [((-2, -13), (-10, -9), (-15.5, 4)), ((3, -12), (-6, -6), (-10.5, 5)), ((6, -10), (-1, -6), (-5, 3))]: h.lock([a, b, c], 1.8, 1.4)
def hair_half(h):
    for a, b, c, w in [((-9, -2), (-15, 8), (-14, 22), 3.8), ((-8, 0), (-10.5, 9), (-9.4, 19), 3.2)]: h.lock([a, b, c], w, .8)
    hair_bun_top(h)
def hair_bun_top(h): h.cap(SHORT, (.5, 1)); h.curl(-13.5, -14.5, 4.4); h.tie((-13.6, -10.4), (-9.6, -13), 1, "trim")
def hair_fringe(h):
    h.cap([(9, -7), (8.6, -4.4), (5, -3.6), (0, -3.8), (-2, -1), (-4, 4), (-6, 10), (-12, 11), (-16.6, 5), (-17.4, -3), (-15.4, -10), (-9, -14.8), (0, -15), (6, -12.6)], (1.2, .15))
def hair_double(h):
    h.cap(SHORT, (.6, .9))
    for k in range(4): h.curl(-15.5 - 4.4 * np.sin(k * 1.05), -10 + 5.2 * k * .9, 3.5) if k else h.curl(-14, -13, 3.6)
    h.curl(-15.5, 4.5, 3); h.im = None
def hair_loop(h): # one long braid, bound up in a ring
    h.cap(SHORT, (.55, 1))
    for k in range(13):
        a = .5 + k * .46; h.curl(-19.5 + 7.2 * np.cos(a), -9 + 8 * np.sin(a), 2.9)
    for k in range(4): h.curl(-17.4 - k * .5, 2 + k * 4, 2.9 - k * .25)
    h.tie((-14.6, -9), (-13, -3.6), 1.2, "trim")
def hair_wavy(h):
    for k, (x, y) in enumerate(((-13, 12), (-17, 9), (-21, 6), (-24, 1), (-25, -5))): h.lock([(-9, -6 - k * .8), ((x - 10) / 2, y * .4 - 4), (x + 2, y + 2), (x - 3, y + 12 - k * 1.6)], 3, .5)
    h.cap(CAP, (.45, 1)); h.lock([(5, -11), (-4, -10), (-14, 2)], 2.6)
def hair_bald(h): pass
def hair_hood(h, tones="cream"):
    area = poly([(9.4, -7), (8, -12), (2, -16), (-6, -16.6), (-14, -12.6), (-18, -5), (-18, 4), (-16, 12), (-10, 17), (-3, 15.6), (-5.6, 9), (-6, 2), (-3, -3), (2, -6.4)])
    paint(h.low, area, .66 + .10 * np.sin(np.hypot(X - 2, Y - 2) * .8) - .014 * (Y + 4) + .008 * X, tones, .1)
    inner = area & nd.binary_dilation(poly([(8.4, -6.6), (2, -6), (-3, -3), (-6, 2), (-5.6, 9), (-3, 15.6), (12, 15), (12, -6.6)]), iterations=2); paint(h.low, inner, .12, tones, 0)
def hair_cap(h, tones="earth"): # a stitched leather cap
    hair_nape(h); area = poly([(8.6, -5.6), (8, -10), (3, -14.6), (-5, -15.6), (-12, -12.4), (-16, -6), (-16.4, 0), (-10, -1), (-2, -4)])
    paint(h.low, area, .62 - .02 * (Y + 9) + .012 * X - .3 * (abs(X + 3 + .05 * Y * Y * .4) < .6), tones, .15); strip = area & (Y > -8 - .2 * X * .6); paint(h.low, strip, .7 - .25 * (np.floor(X) % 4 == 0), tones, 0)
def hair_wrap(h, tones="cloth"): # a cloth wound round the head
    hair_nape(h)
    for k, (a, b, c) in enumerate([((8.4, -8), (-4, -6), (-15.6, -1)), ((8, -11), (-4, -9.6), (-16, -5)), ((6, -13.8), (-4, -13.4), (-15, -9.6)), ((2, -16), (-5, -16.6), (-11, -13))]):
        far, along, side = way([a, b, c]); area = far <= 2.7
        rim = nd.binary_dilation(area) & (h.low[..., 3] > 0) & ~area; h.low[rim, :3] = rgb("#1d110b"); paint(h.low, area, .62 + .07 * side + .08 * np.sin(along * .8) + .03 * k, tones, .1)
def hair_nape(h): h.cap([(-3, -3), (-4.5, 1), (-7, 8), (-11, 8.6), (-14.4, 3), (-15, -4)], (.6, .8), base=.5)
STYLES = {k[5:]: v for k, v in globals().items() if k.startswith("hair_") and k not in ("hair_nape", "hair_bun_top")}

def beard(h, kind, d, f):
    im = blank(); cy = FACES[f]["chin"][0] + d
    along_jaw = [(-7, 3), (-3.4, 5), (0, 7), (2.4, 6.4), (7.4, 6.6), (8, 7.8), (7.8, 10 + d)]
    if kind == "stubble": area = poly([(-7, 3), (-3, 6), (1, 8), (2.4, 6.8), (7.4, 6.8), (7.4, 10 + d), (6.4, cy + 1), (-1, cy + 1), (-7, 9)])
    elif kind == "short": area = poly(along_jaw + [(7, cy + 1.6), (3, cy + 3), (-3, cy + .6), (-7, 9)])
    elif kind == "full": area = poly(along_jaw + [(9, cy + 2), (6, cy + 6), (1, cy + 5), (-4, cy + 1), (-8, 8.6)])
    elif kind == "long": area = poly(along_jaw + [(9.4, cy + 3), (8.4, cy + 10), (5, cy + 16), (2, cy + 9), (-3, cy + 3), (-8, 8.6)])
    elif kind == "point": area = poly([(3, 10.4 + d), (7.6, 10.4 + d), (8, cy + 2), (6, cy + 6), (3, cy + 2)]) | poly([(2, 6.6), (7.6, 6.6), (8.2, 7.8), (2, 7.8)])
    elif kind == "mustache": area = poly([(.5, 7), (3, 6.2), (7.6, 6.4), (8.4, 7.8), (4, 8.2), (1.6, 10.4), (.6, 10)])
    elif kind == "braid": area = poly(along_jaw + [(8, cy + 2), (4, cy + 3), (-3, cy + .6), (-7, 9)]) | (abs(X - 5.4) < 2.2 - .5 * (np.floor(Y) % 4 == 0)) & (Y > cy) & (Y < cy + 12)
    light = .50 + .14 * np.sin(X * 1.1 + Y * .35) + .02 * (X - 2) - .012 * (Y - 8)
    h.lay(im, area, light)
    if kind == "stubble": paint(im, area, .30 + .03 * X - .02 * (Y - 8), SKIN, .1)
    if kind == "braid": paint(im, (abs(X - 5.4) < 2.4) & (abs(Y - cy - 9) < 1), .8, "gold", 0)
    return im

def head(f, hair, colour="brown", whiskers=None, band=None, ring=None, hat=None, old=False, extra=None, wrap="cloth"):
    """All ten expressions of one head."""
    tones = HAIR[colour]; h = Hair(tones)
    if hair == "wrap": hair_wrap(h, wrap)
    elif hair == "hood": hair_hood(h, wrap if wrap != "cloth" else "cream")
    elif hair: STYLES[hair](h)
    out = {}
    for show in SHOW:
        im = blank(); d = SHOW[show][1]
        bare = hair in ("crest", "bald", None)
        if bare: paint(im, poly(SKULL), .74 + .10 * np.clip((X - 1) / 6, -1, 1) - .02 * (Y + 6) - .012 * abs(X + 3), SHAVED if hair == "crest" or old is None else SKIN, .1)
        else: im = m.over(im, h.low)
        if bare: im = m.over(im, h.low)
        face(im, f, show, old)
        if (not bare or hair == "crest") and hair != "hood": # the hairline comes down over the brow and the temple
            line = h.low.copy(); line[(Y > -5.4 + .25 * np.clip(3 - X, 0, 9)) & (X > -5.4)] = 0
            line[(X > -3) & (Y > -4)] = 0
            im = m.over(im, line)
        brow(im, f, show, tones if colour not in ("grey", "white") else HAIR["grey"])
        if whiskers: im = m.over(im, beard(h, whiskers, d, f))
        mouth(im, f, show, whiskers in ("stubble", "short", "full", "long", "mustache", "braid"))
        if hair == "hood": out["head_" + show] = im; continue # it covers the ear
        far = np.hypot((X + 8) / 2.9, (Y - 3) / 3.9)
        im[(far <= 1.32) & (im[..., 3] > 0) & ((X < -5) | (Y > 5)) & (far > 1), :3] = rgb("#3a1d14")
        paint(im, far <= 1, .82 - .05 * (X + 8) - .03 * (Y - 3), SKIN, .05); im[np.hypot((X + 7.6) / 1.2, (Y - 3) / 2.1) <= 1, :3] = rgb(SKIN[1])
        im = m.over(im, h.top)
        if band:
            solid = im[..., 3] > 0; im = m.strip(im, [(-20, -1), (-12, -5), (-2, -7.6), (11, -7.4)], 1.8, band, solid, light=.72)
        if hat == "salakot": # woven, wide, one point
            brim = poly([(16, -4.5), (17.5, -6.5), (8, -11.5), (-3, -19), (-14, -11.5), (-24, -4.5), (-22, -3), (-4, -6), (10, -5)])
            im[(Y < -5) & ~brim & (X > -30) & ((Y < -8) | (X > 7))] = 0
            rim = nd.binary_dilation(brim) & (im[..., 3] > 0) & ~brim; im[rim, :3] = rgb(DARK)
            paint(im, brim, .70 - .02 * (X + 3) - .18 * (np.floor(np.hypot(X + 3, (Y + 19) * 1.9) * .42) % 2) - .22 * (Y > -6.4), "trim", .12); paint(im, np.hypot(X + 3, Y + 19) < 1.8, .8, "gold", 0)
        if hat == "circlet":
            solid = im[..., 3] > 0; im = m.strip(im, [(-20, -1), (-12, -5), (-2, -7.8), (11, -7.6)], 1.9, "gold", solid, light=.74)
            gem = abs(X - 6) + abs(Y + 9) < 3.4; im[nd.binary_dilation(gem), :] = (*rgb(DARK), 255); paint(im, gem, .8 - .1 * (Y + 9), "gold", 0)
        if hat in ("leaves", "feathers"): # behind the band
            fan = blank(); at = (-9, -8)
            for a in ((-2.75, -2.35, -1.95, -1.6) if hat == "leaves" else (-2.6, -2.2)):
                long = 13 if hat == "leaves" else 17; tip = (at[0] + np.cos(a) * long, at[1] + np.sin(a) * long); far, along, side = way([at, tip]); t = along / long
                leaf = far <= .5 + 2.3 * np.sin(np.clip(t, 0, 1) * 2.7 + .2).clip(0)
                rim = nd.binary_dilation(leaf) & (fan[..., 3] > 0) & ~leaf; fan[rim, :3] = rgb(DARK); paint(fan, leaf, .74 - .12 * abs(side) - .25 * (abs(side) < .5), "trim", .08)
            im = m.over(fan, im)
        if ring:
            far = np.hypot(X + 8, Y - 9.6); paint(im, (far <= 2.9) & (far > 1.3), .72 - .08 * (Y - 9.6), "gold", 0); im[far <= 1.3] = (*rgb(DARK), 255)
        if extra: im = extra(im, show)
        solid = im[..., 3] > 0; gaps = nd.binary_fill_holes(solid) & ~solid; im[gaps] = (*rgb(tones[0]), 255)
        out["head_" + show] = im
    return out

# ----------------------------------------------------------------------- limbs
def limb(long, widths, ramp=SKIN, bulge=None, size=60):
    """Runs straight down from (0, 0). Widths: (along, half width behind, in front)."""
    im = np.zeros((size, 40, 4), np.uint8); y, x = np.mgrid[:size, :40]; ox, oy = 20, 14; x, y = x + .5 - ox, y + .5 - oy
    t, l, r = zip(*widths); lo, hi = np.interp(y, t, l, 0, 0), np.interp(y, t, r, 0, 0); area = (x >= -lo) & (x <= hi) & (y >= t[0]) & (y <= t[-1])
    u = np.where(area, (x + lo) / np.maximum(lo + hi, 1), 0)
    light = .34 + .46 * np.sin(np.clip(u, 0, 1) * 2.75 - .15) - .10 * (u > .9)
    for (cx, cy, rx, ry, s) in bulge or (): light = light + s * np.clip(1 - np.hypot((x - cx) / rx, (y - cy) / ry), 0, 1)
    put(im, area, light, ramp)
    return im, x, y, area, (ox - PAD, oy - PAD)

def put(im, area, light, tones):
    ramp = np.array([rgb(v) for v in TONES.get(tones, tones)] if isinstance(tones, str) else [rgb(v) for v in tones]); step = np.clip((np.broadcast_to(light, area.shape) * len(ramp)).astype(int), 0, len(ramp) - 1)
    im[area, :3] = ramp[step][area]; im[area, 3] = 255

THICK = {"slim": .90, "medium": 1.0, "big": 1.22}
def upper(b):
    L, k = m.BUILDS[b]["upper"], THICK[b]; w = lambda *v: [(a, p * k, q * k) for a, p, q in v]
    im, x, y, area, (ox, oy) = limb(L, w((-6.4, 1.5, 1.5), (-5.6, 3.4, 3.4), (-4, 5, 5), (0, 6.1, 6), (5, 5.6, 5.8), (9, 4.7, 5.4), (L, 4.3, 4.4), (L + 3.4, 3.2, 3.2), (L + 4.4, 1.4, 1.4)),
        bulge=((1 * k, 0, 5, 6, .16), (1.5, 9, 3.6, 5, .10)))
    put(im, area & (abs(y - 6.2 - .05 * x * x) < .55) & (x > -3 * k) & (x < 5 * k), .30, SKIN) # below the shoulder muscle
    return im, (ox, oy), (ox, oy + L)

def fore(b):
    L, k = m.BUILDS[b]["fore"], THICK[b]; w = lambda *v: [(a, p * k, q * k) for a, p, q in v]
    im, x, y, area, (ox, oy) = limb(L, w((-4.2, 1.4, 1.4), (-3.2, 3.4, 3.2), (0, 4.4, 4.2), (4, 4.9, 4.7), (9, 4, 3.9), (L - 4.6, 3.3, 3.2), (L - 3, 3.4, 3.4)), bulge=((1, 3, 4, 6, .10),))
    k2 = (k + 1) / 2; far = np.maximum(abs(x - .3) / (5 * k2), abs(y - L - .3) / (4.7 * k2)) * .62 + np.hypot((x - .3) / (5 * k2), (y - L - .3) / (4.7 * k2)) * .5
    hand = far <= 1; put(im, hand, .80 - .04 * abs(x - 1) - .035 * (y - L), SKIN)
    for cx in (-2.4, 0, 2.4): put(im, hand & (abs(x - cx * k2) < .55) & (y > L + 1.4), .34, SKIN)
    put(im, hand & (abs(y - L - .9) < .5) & (x > -3.4) & (x < 3.4), .42, SKIN)
    thumb = np.hypot((x - 2.4) / 2.7, (y - L + 1.5) / 1.7) <= 1; put(im, thumb, .86, SKIN); put(im, hand & (abs(y - L - .5) < .5) & (x > .6) & (x < 4.8), .22, SKIN)
    return im, (ox, oy), (ox, oy + L)

def thigh(b):
    k = {"slim": .92, "medium": 1.0, "big": 1.14}[b]; w = lambda *v: [(a, p * k, q * k) for a, p, q in v]
    im, x, y, area, (ox, oy) = limb(19, w((-6.6, 2, 2), (-5, 5, 5), (0, 6.8, 6.8), (8, 6.6, 6.6), (19, 5.4, 5.8), (23, 4, 4.4), (24.4, 1.6, 2)), bulge=((2, 19, 3.4, 3.4, .14),))
    return im, (ox, oy), (ox, oy + 19)

def shin(b):
    k = {"slim": .92, "medium": 1.0, "big": 1.16}[b]; w = lambda *v: [(a, p * k, q * k) for a, p, q in v]
    im, x, y, area, (ox, oy) = limb(17, w((-5.8, 1.6, 1.8), (-4.4, 4, 4.4), (0, 5.2, 5.2), (4, 5.7, 4.6), (9, 5, 4.2), (14, 3.8, 3.7), (19, 3.7, 3.7), (21, 3, 3)), bulge=((1.6, -1, 3.2, 3, .16), (-3, 5, 3, 5, -.06)))
    put(im, area & (abs(y - 3) < .5) & (x > -1) & (x < 3.4), .42, SKIN)
    return im, (ox, oy), (ox, oy + 17)

def foot(b, shoe=None):
    k = 1.0 if b != "big" else 1.1; im = np.zeros((44, 48, 4), np.uint8); y, x = np.mgrid[:44, :48]; ox, oy = 18, 16; x, y = (x + .5 - ox) / k, y + .5 - oy
    top = np.interp(x, (-5.4, -4.6, -3.4, 3, 4.4, 7, 10.8, 12.4), (2.6, .6, -4, -4, -.4, 1.6, 3, 4.8)); area = (x >= -5.4) & (x <= 12.4) & (y >= top) & (y <= 6.8) & ~((y > 6) & (abs(x - 1.6) < 1.6))
    put(im, area, .86 - .035 * (y + 3) - .10 * (x < -3) - .10 * (y > 5.4) - .06 * (abs(x - 1.8) < 2.4) * (y > 3.4), SKIN)
    put(im, area & (y < top + 1.4) & (x > 3.6), .96, SKIN) # light along the instep
    for cx in (6.6, 8.6, 10.6): put(im, area & (abs(x - cx) < .5) & (y > 3.6), .20, SKIN)
    put(im, area & (np.hypot(x + .4, y + .2) < 1.7), .95, SKIN); put(im, area & (abs(x + .4) < 1.5) & (abs(y - 2) < .5), .36, SKIN) # the ankle bone
    if shoe:
        put(im, area & (y > 5.4), .30, "earth"); put(im, area & (abs(x - 4.6 - (y - 2) * .3) < 1), .60 - .04 * y, shoe); put(im, area & (abs(y - .2 - .25 * x) < .9) & (x < 4.6), .56, shoe)
    return im, (ox - PAD, oy - PAD), (ox - PAD + 10, oy - PAD)

def neck(b):
    k = {"slim": .95, "medium": 1.05, "big": 1.35}[b]; im = np.zeros((34, 30, 4), np.uint8); y, x = np.mgrid[:34, :30]; ox, oy = 15, 15; x, y = x + .5 - ox, y + .5 - oy
    half = np.where(y < 3, 5.2 * k, 5.2 * k - (y - 3) * .9); area = (abs(x) <= half) & (y > -7) & (y < 9)
    put(im, area, .50 + .012 * x / k + .10 * (y > 1), SKIN)
    return im, (ox - PAD, oy - PAD), (ox - PAD, oy - PAD - 8)

# ------------------------------------------------------ heads from the front and the back
# For the village and nowhere else, so with less detail: what hangs beside or behind the
# face, how low the hairline is, and what stands on top.
def two(h, pts, wide, thin=.5):
    for s in (-1, 1): h.lock([(s * x, y) for x, y in pts], wide, thin)
def behind(h, hair):
    if hair in ("curls", "cloud"):
        r = 4 if hair == "curls" else 5.4; R = (11, 11) if hair == "curls" else (14.5, 14)
        for a in np.linspace(2.75, 6.68, 11): h.curl(np.cos(a) * R[0], -2 + np.sin(a) * R[1], r)
    elif hair == "wild":
        for a in np.linspace(3.0, 6.4, 10): h.lock([(np.cos(a) * 6, -4 + np.sin(a) * 6), (np.cos(a) * 17, -4 + np.sin(a) * 15)], 3.2)
    elif hair in ("long", "half", "wavy"): two(h, [(7, -8), (12, 4), (11, 22 if hair != "half" else 16)], 4, 1)
    elif hair == "locs": [two(h, [(5, -10), (9 + k * 2, 2), (9 + k * 2, 16 - k)], 1.9, 1.3) for k in range(3)]
    elif hair in ("bob", "fringe"): two(h, [(6, -10), (11, 0), (9.5, 11)], 4, 3)
    elif hair == "tail": h.lock([(-2, -12), (-12, -17), (-16, -4)], 3.6); h.lock([(2, -13), (-8, -20), (-17, -13)], 3.2)
    elif hair in ("topknot", "half"): h.curl(0, -18, 5)
    elif hair == "bun": h.curl(0, -14.5, 5.4)
    elif hair == "loop": [h.curl(-12 + 7 * np.cos(k * .55), -13 + 7 * np.sin(k * .55), 2.8) for k in range(12)]
    elif hair == "double": [h.curl(s * 9.5, -13, 4.4) for s in (-1, 1)]
    elif hair == "swept": two(h, [(5, -10), (12, -3), (13, 8)], 3, .6)

def front(f, hair, colour="brown", whiskers=None, band=None, ring=None, hat=None, old=False, extra=None, wrap="cloth"):
    tones = HAIR[colour]; h = Hair(tones); im = blank(); q = FACES[f]; cy = q["chin"][0]
    bare = hair in ("crest", "bald", None); behind(h, hair if hair != "half" else "long")
    if hair == "half": h.curl(0, -18, 4.4)
    im = m.over(im, h.low); jaw = 5.4 + (cy - 11) * .5
    for s in (-1, 1): e = np.hypot((X - s * 9.6) / 2.2, (Y - 3) / 3.6) <= 1; paint(im, e, .6, SKIN, 0)
    area = poly([(-8, -9), (0, -12.6), (8, -9), (9.4, -2), (8.8, 4), (jaw + 1.6, 9), (3.2, cy), (-3.2, cy), (-jaw - 1.6, 9), (-8.8, 4), (-9.4, -2)])
    paint(im, area, .74 - .10 * (abs(X) > 6.6) - .14 * (Y > cy - 2) - .06 * (X < -4), SHAVED if False else SKIN, .08)
    if hair == "crest": paint(im, area & (Y < -1) & (abs(X) > 5), .6, SHAVED, .1)
    c = Hair(tones); low = {"fringe": -1.6, "bob": -3.4, "wrap": -4.6, "hood": -6}.get(hair, -5.4)
    if not bare and hair not in ("hood", "wrap", "cap"):
        c.cap([(-10.4, 2), (-11.4, -5), (-8, -12.6), (0, -15.4), (8, -12.6), (11.4, -5), (10.4, 2), (8.6, 0), (8, low), (3, low - (2.4 if hair not in ("fringe", "bob") else 0)), (-3, low - (1 if hair not in ("fringe", "bob") else 0)), (-8, low + .6), (-8.6, 0)], (1.1, .3))
        if hair == "curls" or hair == "cloud": [c.curl(x, -10.4 - (abs(x) < 6) * 1.6, 3.2) for x in (-8, -4, 0, 4, 8)]
        if hair == "wild": [c.lock([(x * .5, -13), (x, low + 1)], 2.4) for x in (-8, -3, 2, 7)]
    if hair == "crest": c.cap([(-3.6, -8), (-4, -18), (0, -20.5), (4, -18), (3.6, -8), (0, -6.4)], (1.4, .1))
    if hair == "wrap":
        for k in range(4): # each round a little higher, leaning the other way
            far, along, side = way([(-10.4 + k * 1.2, -5.4 - k * 2.6 + (k % 2) * 1.6), (0, -7.6 - k * 2.9), (10.4 - k * 1.2, -4 - k * 2.6 - (k % 2) * 1.6)]); a = far <= 2.5
            c.low[nd.binary_dilation(a) & (c.low[..., 3] > 0), :3] = rgb("#1d110b"); paint(c.low, a, .64 + .06 * side - .02 * X, wrap, .08)
    if hair == "cap": paint(c.low, poly([(-10, -3), (-9.6, -10), (0, -15.6), (9.6, -10), (10, -3)]), .62 - .02 * X, "earth", .1)
    if hair == "hood": paint(c.low, poly([(-13, 14), (-13.6, -4), (-8, -14), (0, -17), (8, -14), (13.6, -4), (13, 14), (7, 16), (8.6, 4), (7, -6), (0, -9), (-7, -6), (-8.6, 4), (-7, 16)]), .66 - .02 * X, wrap if wrap != "cloth" else "cream", .1)
    im = m.over(im, c.low)
    brow_ = HAIR["grey"] if colour in ("grey", "white") else tones
    for s in (-1, 1):
        x = -6 if s < 0 else 2; lean = q["tilt"] > .7
        dot(im, x, 0, brow_[0], 4, 2 if q["brow"] > 2.4 else 1); 
        if lean: dot(im, x + (3 if s < 0 else 0), 1, brow_[0], 1, 1)
        t = 2; dot(im, x, t, DARK, 4); dot(im, x, t + 1, "#f4efe6", 4, 2 if q["eye"] else 1); dot(im, x + (1 if s < 0 else 1), t + 1, "#1c0f0d", 2, 2 if q["eye"] else 1); dot(im, x, t + (3 if q["eye"] else 2), SKIN[3], 4)
    dot(im, -1, 5, SKIN[4], 1, 2); dot(im, -1, 7, SKIN[2], 3)
    if whiskers:
        lowest = {"stubble": 1, "short": 2, "full": 5, "long": 13, "point": 6, "mustache": 0, "braid": 11}[whiskers]
        if whiskers == "mustache": a = poly([(-5, 9), (0, 7.4), (5, 9), (4, 10.4), (0, 9), (-4, 10.4)])
        elif whiskers == "point": a = poly([(-3, 11), (3, 11), (2, cy + 6), (-2, cy + 6)]) | poly([(-4.4, 9), (0, 7.4), (4.4, 9), (0, 9.2)])
        else: a = poly([(-9, 2), (-7, 6.4), (-3, 8), (0, 7.6), (3, 8), (7, 6.4), (9, 2), (8.6, 9), (4 if lowest < 8 else 3, cy + lowest), (-4 if lowest < 8 else -3, cy + lowest), (-8.6, 9)])
        Hair(tones).lay(im, a, .50 + .14 * np.sin(X * 1.2) - .015 * (Y - 8))
    dot(im, -2, 9, SKIN[1] if not whiskers else "#3a1712", 5); 
    if q.get("lips"): dot(im, -1, 10, "#b0563c", 3)
    if ring: [paint(im, (np.hypot(X - s * 10, Y - 8.6) <= 2.5) & (np.hypot(X - s * 10, Y - 8.6) > 1), .75, "gold", 0) for s in (-1, 1)]
    return trimmings(im, band, hat, False)

def trimmings(im, band, hat, back):
    solid = im[..., 3] > 0
    if band or hat == "circlet": im = m.strip(im, [(-12, -4.6), (0, -6.6), (12, -4.6)], 1.8, "gold" if hat == "circlet" else band, solid & (abs(X) < 12.4), light=.72)
    if hat == "circlet" and not back: gem = abs(X) + abs(Y + 7) < 3.4; paint(im, gem, .8, "gold", 0)
    if hat in ("leaves", "feathers"):
        fan = blank()
        for a in ((-2.2, -1.85, -1.57, -1.3, -.95) if hat == "leaves" else (-1.9, -1.4)):
            far, along, side = way([(0, -9), (np.cos(a) * 17, -9 + np.sin(a) * 14)]); paint(fan, far <= .6 + 2.1 * np.sin(np.clip(along / 15, 0, 1) * 2.7 + .2).clip(0), .74 - .2 * (abs(side) < .5), "trim", .08)
        im = m.over(fan, im)
    if hat == "salakot":
        brim = poly([(-21, -3), (-19, -6), (0, -20), (19, -6), (21, -3), (0, -1.5)]); im[(Y < -5) & ~brim] = 0; paint(im, brim, .72 - .015 * X - .18 * (np.floor(np.hypot(X, (Y + 20) * 1.7) * .42) % 2), "trim", .1)
    return im

def behind_view(f, hair, colour="brown", whiskers=None, band=None, ring=None, hat=None, old=False, extra=None, wrap="cloth"):
    tones = HAIR[colour]; h = Hair(tones); im = blank()
    for s in (-1, 1): paint(im, np.hypot((X - s * 9.6) / 2.2, (Y - 3) / 3.6) <= 1, .5, SKIN, 0)
    whole = poly([(-10, 4), (-11, -4), (-8, -12.4), (0, -14.6), (8, -12.4), (11, -4), (10, 4), (6, 11), (0, 12.6), (-6, 11)])
    paint(im, whole, .62 - .1 * (abs(X) > 7) - .1 * (Y > 8), SHAVED if hair == "crest" else SKIN, .1)
    if hair == "hood": paint(im, poly([(-13, 15), (-13.6, -4), (-8, -14), (0, -17), (8, -14), (13.6, -4), (13, 15), (0, 18)]), .62 + .1 * np.sin(X * .5), wrap if wrap != "cloth" else "cream", .1); return im
    if hair == "wrap":
        h.cap([(-9.6, 0), (9.6, 0), (7, 8), (-7, 8)]); im = m.over(im, h.low)
        for k in range(5):
            far, along, side = way([(-10.6 + k * 1.1, -1 - k * 3.1), (0, .4 - k * 3.3), (10.6 - k * 1.1, -2.4 - k * 3)]); a = far <= 2.7
            im[nd.binary_dilation(a) & (im[..., 3] > 0), :3] = rgb("#1d110b"); paint(im, a, .62 + .06 * side, wrap, .08)
        return trimmings(im, band, hat, True)
    if hair == "crest": h.cap([(-3.6, 8), (-4.4, -18), (0, -20.5), (4.4, -18), (3.6, 8)], (1.4, .1))
    elif hair not in ("bald", None):
        behind(h, hair if hair != "half" else "long"); h.cap([(-10.4, 4), (-11.6, -5), (-8, -12.8), (0, -15.6), (8, -12.8), (11.6, -5), (10.4, 4), (6, 9.4), (-6, 9.4)], (1.1, .2))
        if hair in ("curls", "cloud"): [h.curl(x, y, 3.6 if hair == "curls" else 4.4) for x, y in ((-8, 3), (0, 6), (8, 3), (-9, -4), (-3, -1), (4, -2), (9, -5), (-6, -9), (1, -8), (7, -10))]
        if hair in ("long", "wavy", "half", "swept", "tail"): [h.lock([(x * .4, -9), (x, 4), (x * .9, {"swept": 11, "tail": 13}.get(hair, 23 - abs(x) * .3))], 3.2, 1) for x in (-8, 8, -4, 4, 0)]
        if hair in ("braid", "loop"): [h.curl(0, 4 + k * 3.5, 3.4 - k * .16) for k in range(8 if hair == "braid" else 4)]
        if hair == "locs": [h.lock([(x * .5, -9), (x, 4), (x, 18 - abs(x) * .4)], 1.9, 1.3) for x in (-10, -6, -2, 2, 6, 10)]
        if hair in ("bun", "double"): [h.curl(x, -3 if hair == "bun" else -9, 5) for x in ((0,) if hair == "bun" else (-8, 8))]
        if hair in ("topknot", "half"): h.curl(0, -15, 5)
        if hair == "wild": [h.lock([(x * .5, -8), (x * 1.1, 6 + abs(x) * -.2)], 3) for x in (-9, 9, -4, 4, 0)]
    im = m.over(im, h.low)
    if hair == "cap": paint(im, poly([(-10.6, 0), (-9.6, -10), (0, -15.6), (9.6, -10), (10.6, 0)]), .60 - .02 * X, "earth", .1)
    return trimmings(im, band, hat, True)

def foot_front(b):
    im = np.zeros((40, 40, 4), np.uint8); y, x = np.mgrid[:40, :40]; ox, oy = 20, 14; x, y = x + .5 - ox, y + .5 - oy
    half = np.interp(y, (-4, 1, 5, 6.8), (3.4, 3.8, 5.2, 5)); area = (abs(x) <= half) & (y >= -4) & (y <= 6.8); put(im, area, .84 - .03 * (y + 3), SKIN)
    for cx in (-3, -.6, 1.8): put(im, area & (abs(x - cx) < .5) & (y > 4), .22, SKIN)
    return im, (ox - PAD, oy - PAD), (ox - PAD + 10, oy - PAD)
