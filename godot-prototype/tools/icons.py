"""The skill, attribute, attack and class icons, as shapes for make_ui.py."""
import math
from PIL import Image, ImageDraw
B, N = 640, 80 # drawn large, saved small
P = lambda *v: [(x * B / 100, y * B / 100) for x, y in v]


class Pen:
    def __init__(s): s.im = Image.new("L", (B, B)); s.d = ImageDraw.Draw(s.im)
    def poly(s, *v, on=255): s.d.polygon(P(*v), fill=on); return s
    def line(s, *v, w=7, on=255):
        q = P(*v); s.d.line(q, fill=on, width=int(w * B / 100), joint="curve"); r = w * B / 200
        for x, y in (q[0], q[-1]): s.d.ellipse((x - r, y - r, x + r, y + r), fill=on)
        return s
    def dot(s, x, y, r, ry=None, on=255): ry = ry or r; s.d.ellipse([k * B / 100 for k in (x - r, y - ry, x + r, y + ry)], fill=on); return s
    def ring(s, x, y, r, w, a=0, b=360): return s.line(*[(x + r * math.cos(math.radians(a + (b - a) * k / 60)), y + r * math.sin(math.radians(a + (b - a) * k / 60))) for k in range(61)], w=w)
    def turn(s, deg): s.im = s.im.rotate(deg, Image.BICUBIC); s.d = ImageDraw.Draw(s.im); return s
    def add(s, other): s.im.paste(255, (0, 0), other.im); return s
    def cut(s, other): s.im.paste(0, (0, 0), other.im); return s


def curve(*v, n=24):
    """Smooth line through the points."""
    out = []; q = [v[0], *v, v[-1]]
    for i in range(1, len(q) - 2):
        for k in range(n):
            t = k / n; out.append(tuple(.5 * (2 * q[i][c] + (q[i + 1][c] - q[i - 1][c]) * t + (2 * q[i - 1][c] - 5 * q[i][c] + 4 * q[i + 1][c] - q[i + 2][c]) * t * t + (3 * q[i][c] - q[i - 1][c] - 3 * q[i + 1][c] + q[i + 2][c]) * t ** 3) for c in (0, 1)))
    return out + [v[-1]]


def spiral(x, y, a, turns, r0, r1): return [(x + (r0 + (r1 - r0) * k / 70) * math.cos(a + turns * 2 * math.pi * k / 70), y + (r0 + (r1 - r0) * k / 70) * math.sin(a + turns * 2 * math.pi * k / 70)) for k in range(71)]
def blade(): return Pen().poly(*curve((47, 66), (44, 44), (50, 24), (66, 8)), *curve((66, 8), (66, 30), (60, 48), (57, 66))).line((38, 68), (66, 68), w=6).line((52, 70), (52, 90), w=8)
def spearhead(): return Pen().poly((50, 8), (63, 32), (54, 44), (46, 44), (37, 32)).line((50, 44), (50, 92), w=6)
def fist():
    p = Pen().poly(*curve((14, 44), (50, 42), (86, 44), (87, 62), (75, 78), (74, 94)), (32, 94), *curve((30, 78), (14, 64), (14, 44)))
    for x in (22, 41, 60, 78): p.line((x, 24), (x, 46), w=17)
    for x in (31.5, 50.5, 69): p.line((x, 20), (x, 45), w=3, on=0)
    return p.line(*curve((14, 58), (40, 56), (56, 58), (58, 68), (48, 72)), w=4.5, on=0)
def shield(): return Pen().poly((18, 18), (50, 10), (82, 18), (80, 52), (68, 74), (50, 90), (32, 74), (20, 52))
def arrow(): return Pen().line((50, 24), (50, 84), w=5).poly((50, 6), (62, 28), (50, 23), (38, 28)).poly((47, 70), (36, 80), (36, 94), (47, 84)).poly((53, 70), (64, 80), (64, 94), (53, 84))
def axe(): return Pen().line((40, 12), (40, 92), w=8).poly((44, 18), *curve((62, 12), (80, 26), (80, 46), (64, 58)), (44, 44))
def flame(): return Pen().poly(*curve((50, 6), (58, 26), (74, 44), (74, 68), (62, 86), (50, 92), (38, 86), (26, 68), (28, 48), (38, 38), (40, 24), (50, 6))).poly(*curve((50, 52), (60, 66), (58, 80), (50, 86), (42, 80), (41, 66), (50, 52)), on=0)
def heart(): return Pen().poly(*curve((50, 30), (62, 16), (80, 18), (88, 36), (78, 58), (50, 88), (22, 58), (12, 36), (20, 18), (38, 16), (50, 30)))
def sun():
    p = Pen()
    for k in range(8): p.add(Pen().poly((50, 4), (57, 34), (43, 34)).turn(45 * k))
    return p.dot(50, 50, 21).dot(50, 50, 10, on=0)
def hawk(): return Pen().poly(*curve((14, 60), (20, 34), (42, 18), (64, 20), (80, 34), (90, 52), (84, 66)), (80, 54), (66, 52), *curve((58, 62), (56, 78), (62, 92)), (42, 84), (30, 90), (28, 76), (16, 78)).dot(62, 37, 5.5, on=0).line((50, 27), (68, 31), w=3, on=0)
def carabao(): return Pen().poly(*curve((36, 38), (20, 36), (8, 24), (6, 8)), *curve((6, 8), (22, 24), (38, 26), (50, 26), (62, 26), (78, 24), (94, 8)), *curve((94, 8), (92, 24), (80, 36), (64, 38)), (68, 56), (62, 82), (50, 92), (38, 82), (32, 56)).dot(41, 52, 3.6, on=0).dot(59, 52, 3.6, on=0).line((44, 80), (45, 81), w=5, on=0).line((56, 80), (55, 81), w=5, on=0)
def foot():
    p = Pen().poly(*curve((34, 46), (56, 40), (70, 52), (62, 68), (62, 84), (50, 96), (36, 88), (40, 70), (30, 58), (34, 46)))
    for x, y, r in ((24, 28, 9), (45, 18, 8), (64, 20, 7), (82, 32, 7)): p.dot(x, y, r)
    return p
def eye(): return Pen().poly(*curve((6, 50), (28, 28), (50, 22), (72, 28), (94, 50)), *curve((94, 50), (72, 72), (50, 78), (28, 72), (6, 50))).dot(50, 50, 20, on=0).dot(50, 50, 11)
def feather(): return Pen().poly(*curve((26, 78), (24, 52), (42, 24), (78, 8)), *curve((78, 8), (80, 40), (60, 66), (34, 80))).line((14, 92), (62, 30), w=3.4, on=0).line((14, 92), (32, 70), w=5).line((58, 58), (48, 52), w=3, on=0).line((38, 44), (42, 54), w=3, on=0)
def claws():
    p = Pen()
    for x in (0, 22, 44): p.poly(*curve((22 + x, 8 + x * .1), (32 + x, 40), (22 + x, 92 - x * .2)), *curve((22 + x, 92 - x * .2), (20 + x, 44), (22 + x, 8 + x * .1)))
    return p.turn(-18)
def mountain(): return Pen().poly((2, 92), (28, 40), (40, 56), (62, 8), (98, 92)).poly((62, 8), (74, 36), (66, 48), (60, 38), (50, 46), (49, 36), on=0).poly((62, 4), (71, 25), (62, 32), (54, 24))
def drop(): return Pen().poly(*curve((50, 6), (64, 34), (76, 60), (68, 84), (50, 92), (32, 84), (24, 60), (36, 34), (50, 6))).ring(50, 62, 15, 5, 100, 170) if 0 else Pen().poly(*curve((50, 6), (64, 34), (76, 60), (68, 84), (50, 92), (32, 84), (24, 60), (36, 34), (50, 6))).line(*curve((37, 62), (40, 74), (49, 80)), w=5, on=0)
def payback(): return Pen().add(shield()).cut(Pen().poly((50, 22), (62, 46), (54, 45), (54, 78), (46, 78), (46, 45), (38, 46)))
def stance(): return Pen().add(shield()).cut(Pen().line((50, 12), (50, 88), w=5)).cut(Pen().line((20, 42), (80, 42), w=5))
def candle(): return Pen().poly((38, 52), (62, 48), (62, 92), (38, 92)).poly(*curve((50, 6), (60, 24), (57, 38), (50, 42), (43, 38), (40, 24), (50, 6))).line((22, 92), (78, 92), w=7)
def back(): return Pen().ring(50, 52, 30, 9, -40, 240).poly((58, 10), (88, 26), (62, 48))
def wind(): return Pen().line(*curve((8, 40), (40, 40), (62, 38), (68, 24), (56, 14), (46, 22)), w=7).line(*curve((8, 56), (54, 56), (82, 54), (92, 40), (82, 28), (72, 34)), w=7).line(*curve((18, 72), (44, 72), (62, 74), (64, 86), (52, 92), (44, 84)), w=7)
def typhoon(): return Pen().line(*spiral(50, 50, 0, .8, 12, 42), w=9).line(*spiral(50, 50, math.pi, .8, 12, 42), w=9).dot(50, 50, 15).dot(50, 50, 6.5, on=0)
def bow(): return Pen().line(*curve((34, 8), (62, 24), (72, 50), (62, 76), (34, 92)), w=8).line((34, 8), (34, 92), w=2.6).line((16, 50), (84, 50), w=4).poly((94, 50), (80, 42), (80, 58))
def staff(): return Pen().line((50, 8), (50, 92), w=8).line((41, 16), (59, 16), w=6).line((41, 84), (59, 84), w=6).turn(-40)
def knives():
    k = lambda: Pen().poly(*curve((46, 58), (43, 36), (50, 10)), *curve((50, 10), (58, 36), (55, 58))).line((40, 61), (61, 61), w=5).line((50, 63), (50, 84), w=7)
    return Pen().add(k().turn(38)).add(k().turn(-38))
def crown(): return Pen().poly((12, 30), (32, 50), (50, 16), (68, 50), (88, 30), (80, 78), (20, 78)).line((20, 88), (80, 88), w=6)
def lock(): return Pen().ring(50, 42, 17, 8, 180, 360).line((33, 42), (33, 54), w=8).line((67, 42), (67, 54), w=8).poly((22, 50), (78, 50), (78, 90), (22, 90)).dot(50, 66, 6, on=0).line((50, 68), (50, 78), w=4, on=0)
def mallet(): return Pen().line((50, 40), (50, 92), w=8).poly((20, 12), (80, 12), (84, 26), (80, 42), (20, 42), (16, 26)).line((34, 13), (34, 41), w=3, on=0).line((66, 13), (66, 41), w=3, on=0)

def wall():
    p = Pen()
    for r in range(4):
        for c in range(-1, 4): x = c * 30 + (15 if r % 2 else 0) + 5; p.poly((x, 12 + r * 20), (x + 25, 12 + r * 20), (x + 25, 28 + r * 20), (x, 28 + r * 20))
    return p
def target(): return Pen().dot(50, 50, 42).dot(50, 50, 31, on=0).dot(50, 50, 20).dot(50, 50, 8, on=0)
def skull(): return Pen().dot(50, 40, 34, 31).poly((32, 60), (68, 60), (66, 90), (34, 90)).dot(37, 42, 9, on=0).dot(63, 42, 9, on=0).poly((50, 52), (56, 64), (44, 64), on=0).line((44, 76), (44, 92), w=4, on=0).line((56, 76), (56, 92), w=4, on=0)
def hand(): return Pen().line((32, 50), (32, 22), w=10).line((45, 50), (45, 12), w=10).line((58, 50), (58, 14), w=10).line((71, 54), (71, 26), w=9).line((20, 48), (36, 72), w=11).poly((28, 46), (76, 46), (74, 74), (64, 92), (42, 92), (30, 74))
def bolt(): return Pen().poly((60, 4), (22, 54), (46, 54), (36, 96), (80, 40), (54, 40))
def wave(): return Pen().poly(*curve((6, 88), (14, 50), (40, 20), (74, 22), (88, 44)), *curve((88, 44), (72, 36), (60, 46), (64, 62), (94, 70)), (94, 88)).line(*curve((22, 80), (34, 54), (50, 42)), w=5, on=0)
def moon(): return Pen().dot(46, 50, 40).dot(62, 40, 33, on=0).add(Pen().dot(74, 40, 7))
def snake(): return Pen().line(*curve((20, 90), (70, 88), (74, 72), (34, 66), (28, 50), (64, 44), (66, 28)), w=12).dot(60, 22, 14, 11).line((48, 20), (32, 16), w=4).dot(62, 19, 3.4, on=0)
def croc(): return Pen().poly((4, 46), (40, 30), (52, 18), (66, 26), (96, 34), (96, 74), (60, 72), (10, 84), (8, 74), (52, 58), (8, 56)).poly((20, 55), (26, 66), (32, 56), on=0).poly((36, 56), (42, 63), (48, 57), on=0).dot(58, 33, 4.4, on=0)
def star(): return Pen().poly(*[(50 + (44 if k % 2 == 0 else 13) * math.sin(k * math.pi / 4), 50 - (44 if k % 2 == 0 else 13) * math.cos(k * math.pi / 4)) for k in range(8)])
def quake(): return Pen().poly((4, 40), (96, 40), (96, 92), (4, 92)).line((50, 36), (40, 54), (58, 64), (46, 94), w=9, on=0).line((40, 54), (22, 62), w=6, on=0).poly((50, 32), (36, 8), (64, 8))
def tree(): return Pen().dot(50, 30, 26, 22).dot(28, 42, 18, 15).dot(72, 42, 18, 15).poly((43, 44), (57, 44), (58, 74), (78, 92), (22, 92), (42, 74))
def rain():
    p = Pen()
    for x, y in ((24, 10), (56, 6), (82, 20), (36, 48), (66, 50)): p.poly((x, y), (x + 9, y + 24), (x + 6, y + 36), (x - 6, y + 36), (x - 9, y + 24))
    return p

ICONS = {"talas": eye, "liksi": feather, "bagsik": claws, "loob_": flame, "lakas": fist, "tatag": mountain,
    "dugo": drop, "lawin": hawk, "loob": heart, "dalubhasa": sun, "tindig": stance, "ganti": payback, "kalabaw": carabao, "hininga": candle,
    "paa": foot, "bawi": back, "bugso": wind, "bagyo": typhoon,
    "cut": lambda: blade().turn(-30), "thrust": lambda: spearhead().turn(-40), "blunt": lambda: mallet().turn(-30), "unarmed": fist, "shot": lambda: arrow().turn(-45),
    "blade": lambda: blade().turn(-30), "spear": lambda: spearhead().turn(-40), "shield": shield, "skirmisher": knives, "heavy": lambda: axe().turn(-15), "brawler": fist, "staff": staff, "archer": bow, "javelin": lambda: arrow().turn(-45), "datu": crown, "lock": lock,
    "wall": wall, "target": target, "skull": skull, "hand": hand, "bolt": bolt, "wave": wave, "moon": moon, "snake": snake, "croc": croc, "star": star, "quake": quake, "tree": tree, "rain": rain}

