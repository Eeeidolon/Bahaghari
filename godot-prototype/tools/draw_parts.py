"""Draws the Mandirigmas as jointed parts and packs them for the game.
Everything is authored here in code; no old sprite is reused for the puppets.
One unit is one finished pixel: the game draws the puppet on a small pixel grid
with the palette written to parts.json. Limbs hang down from their joint, x is forward.
Needs cairosvg, pillow, numpy, scipy. Run from the repository root:
    python3 godot-prototype/tools/draw_parts.py"""
import io, json, re
import cairosvg
import numpy as np
from PIL import Image
from scipy import ndimage as nd

SCALE = 6
OUT = "godot-prototype/art/"
INK = "#1c1018"
count = 0

def shade(shape, tones, shadow="", glow="", deep="", extra=""):
    """Flat base with hard-edged shadow, deep shadow and highlight, like hand-placed pixels.
    tones = (light, base, dark, deepest)"""
    global count
    count += 1
    p = lambda d, c: f'<path d="{d}" fill="{c}"/>' if d else ""
    return (f'<clipPath id="c{count}"><path d="{shape}"/></clipPath>' + p(shape, tones[1]) +
            f'<g clip-path="url(#c{count})">' + p(shadow, tones[2]) + p(deep, tones[3]) + p(glow, tones[0]) + extra + "</g>")

def line(d, color, w=1.0):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="square" stroke-linejoin="miter"/>'

def rect(x, y, w, h, c):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}"/>'

def band(y, h, half, t):
    """Wrapped band around a limb: dark back edge, bright front edge."""
    return rect(-half, y, half * 2, h, t[1]) + rect(-half, y, half * .8, h, t[2]) + rect(half * .3, y, half * .4, h, t[0])

def limbs(skin, bracer, ankle, w=1.0, sandal="#5a3324", tattoo=""):
    upper = shade(f"M{-6*w},-2 C{-6.4*w},-7.5 {5.6*w},-8 {6.2*w},-2 C{6.4*w},3 {5.2*w},8 {4.7*w},14 C{4.4*w},18 {-4.4*w},18 {-4.6*w},14 C{-5.4*w},8 {-6*w},3 {-6*w},-2 Z", skin,
        f"M-9,-9 L{-1.5*w},-9 C{-3.4*w},-1 {-.6*w},4 {-1.6*w},19 L-9,19 Z M-9,5 C-3,8 2,8 7,4.5 L7,7.5 C2,9.5 -3,9.5 -9,8 Z",
        f"M{.6*w},-6.5 H{4*w} L{5*w},-1 L{2.6*w},1.6 L{.6*w},-2 Z", f"M-9,-3 L{-4.4*w},-3 L{-3.4*w},19 L-9,19 Z", tattoo)
    fore = shade(f"M{-4.7*w},0 C{-5*w},-5 {4.9*w},-5 {4.9*w},0 C{5.7*w},4 {4.6*w},8 {4*w},11 L{-4*w},11 C{-4.7*w},8 {-5.7*w},4 {-4.7*w},0 Z", skin,
        f"M-8,-6 L{-1.2*w},-6 L{-1.4*w},12 L-8,12 Z", f"M{1.6*w},-1 L{4*w},0 L{4*w},4 L{2*w},5 Z") + bracer + \
        shade("M-4.8,9.6 C-6,11 -6.2,17.6 -4.4,19 C-1.6,20.6 3.8,20.4 5.2,18.6 C6.4,16.6 6.2,11 4.6,9.4 C2,8.2 -2.8,8.2 -4.8,9.6 Z", skin,
        "M-8,7 L-2.4,7 L-2.4,21 L-8,21 Z M-8,17.6 H8 V21 H-8 Z", "M0,9.6 H4 V12.4 H0 Z", "", line("M.8,13.4 H7 M.8,16.2 H7", skin[2], 1))
    thigh = shade(f"M{-7.2*w},-2 C{-7*w},-8 {7*w},-8 {7.2*w},-2 C{7.6*w},5 {6.4*w},11 {5.7*w},17 C{5.2*w},22 {-5.2*w},22 {-5.5*w},17 C{-6.2*w},11 {-7.6*w},5 {-7.2*w},-2 Z", skin,
        f"M-10,-9 L{-1.6*w},-9 L{-2*w},23 L-10,23 Z", f"M{2.6*w},4 L{5.4*w},5 L{4.6*w},13 L{2.6*w},13 Z", f"M-10,-9 H10 V-1 H-10 Z")
    shin = shade(f"M{-5.5*w},0 C{-5.4*w},-5.4 {5.4*w},-5.4 {5.5*w},0 C{5.8*w},5 {4.6*w},10 {4.2*w},15.5 L{-4.2*w},15.5 C{-4.8*w},11 {-7*w},5 {-5.5*w},0 Z", skin,
        f"M-9,-6 L{-1.4*w},-6 L{-1.4*w},17 L-9,17 Z", f"M{1.6*w},-2 L{4*w},-1 L{3.6*w},5 L{1.6*w},6 Z", f"M-9,3 L{-4.4*w},3 L{-3.4*w},17 L-9,17 Z") + ankle
    foot = shade("M-4.6,-4 C-4.8,-1 -6.4,3 -5.8,6.8 L13.4,6.8 C14.4,4 12.4,2 8.8,1 C6,0 4.6,-2 4.6,-4 Z", skin,
        "M-8,-5 L-1.4,-5 L-1,3 L6,4.4 L16,4.4 V8 H-8 Z", "M4,-1 L9,1.6 L8,3 L4,2 Z") + rect(-6, 5.4, 20, 1.9, sandal) + line("M1.4,-1 L5.4,5.6 M-5,1.6 H1.6", sandal, 1.6)
    return {"near_upper": [upper, (0,0), (0,14.5)], "near_fore": [fore, (0,0), (0,14.6)], "thigh": [thigh, (0,0), (0,17.5)],
            "shin": [shin, (0,0), (0,15.5)], "foot": [foot, (0,0), (10,0)]}

# ------------------------------------------------------------------- faces
# Three-quarter view, both eyes and the mouth visible so expressions read small.
WHITE, TONGUE, MOUTH = "#fff6e4", "#d2574e", "#4a1420"

def eyes(kind, iris, brow, lash):
    near, far = 4.2, 13.2
    if kind in ("open", "angry"):
        s = ""
        for x, w in ((near, 5.4), (far, 4)):
            s += rect(x - w/2, -16.4, w, 5, WHITE) + rect(x - w/2 + w*.42, -16.4, w*.5, 5, iris) + rect(x - w/2 + w*.42, -16.2, 1.2, 1.4, WHITE) + rect(x - w/2 - .4, -17.4, w + .8, 1.5, lash)
        return s + (line("M.4,-21 L7,-18.9 M11.6,-18.9 L15.8,-20.8", brow, 2) if kind == "angry" else line("M.6,-20.4 L6.4,-20.8 M11.6,-20.8 L15.4,-20.2", brow, 1.8))
    if kind == "blink":
        return line("M1.6,-13.4 H7 M11.4,-13.4 H15", lash, 1.5) + line("M.6,-20 L6.4,-20 M11.6,-20 L15.4,-19.6", brow, 1.8)
    if kind == "wince":
        return line("M1.6,-16.4 L6.4,-14 L1.6,-11.8 M15.8,-16.4 L11.8,-14 L15.8,-11.8", lash, 1.5) + line("M.4,-18.4 L6.6,-20.4 M11.4,-20.4 L15.6,-18.6", brow, 1.8)
    if kind == "happy":
        return line("M1.4,-12.6 L4.2,-15.2 L7,-12.6 M11.2,-12.6 L13.2,-15.2 L15.4,-12.6", lash, 1.5) + line("M.6,-21 L6.4,-21.6 M11.6,-21.6 L15.4,-21", brow, 1.8)
    return line("M1.6,-13.8 L4.2,-12.2 L7,-13 M11.2,-13 L13.2,-12.2 L15.4,-13.8", lash, 1.5) + line("M.6,-18.6 L6.2,-20.2 M11.6,-20.2 L15.4,-18.8", brow, 1.8)

def mouth(kind, skin, lip):
    if kind == "calm":  return line("M7.4,-5.2 H12", lip, 1.3)
    if kind == "talk":  return f'<path d="M7,-6.6 H12.6 V-4 L11,-2.8 H8.4 L7,-4 Z" fill="{MOUTH}"/>' + rect(7.8, -6.4, 4, 1.1, WHITE)
    if kind == "grit":  return rect(5.8, -7.4, 8, 4.4, INK) + rect(6.6, -6.6, 6.4, 2.8, WHITE) + line("M8.8,-6 V-4.4 M11,-6 V-4.4", "#c9b7a4", .8)
    if kind == "shout": return f'<path d="M5.4,-8.4 H14.2 L13.4,-1.4 L11.6,.2 H8 L6.2,-1.4 Z" fill="{MOUTH}"/>' + rect(6.4, -8.2, 6.8, 1.9, WHITE) + rect(7.8, -2.6, 4.2, 2, TONGUE)
    if kind == "ow":    return f'<path d="M6.8,-7 L9.6,-8 L13,-6.8 L12.6,-2.6 L9.6,-1.8 L7,-2.8 Z" fill="{MOUTH}"/>' + rect(8, -4, 3.4, 1.4, TONGUE)
    if kind == "grin":  return f'<path d="M5.4,-8 H14 L12.4,-3.4 L10.6,-2.4 H8.6 L6.6,-3.6 Z" fill="{MOUTH}"/>' + rect(6.2, -7.8, 7, 2.2, WHITE)
    return line("M8,-4.6 L10,-5.2 L12,-4.4", lip, 1.3)

EXPRESSIONS = {"calm": ("angry", "calm"), "blink": ("blink", "calm"), "talk": ("angry", "talk"), "grit": ("angry", "grit"), "shout": ("angry", "shout"),
               "hurt": ("wince", "ow"), "ko": ("closed", "slack"), "pant": ("closed", "talk"), "happy": ("happy", "grin"), "cheer": ("happy", "shout")}
JAW = {"shout": 2.2, "cheer": 2.2, "hurt": 1, "grin": .6, "happy": .6, "talk": .5, "pant": .5}

def heads(skin, iris, brow, lip, back, front, beard="", earring=""):
    out = {}
    for name, (e, m) in EXPRESSIONS.items():
        j = JAW.get(name, 0)
        face = shade(f"M-9,-16 C-10,-27 -2,-33 6,-32 C14,-31 17.6,-26 17.2,-18 C17.4,-13 17,-8 15,{-4+j} C13,{-.6+j} 9.6,{1.4+j} 6.6,{1.2+j} C1.4,{.8+j} -3,-3 -5,-7 C-8,-9 -9,-12 -9,-16 Z", skin,
            f"M-12,-34 L-1.4,-34 L-1.8,-8 L3,-1.6 L7,{-.6+j} L13,{-1+j} L16,-6 L20,-6 V6 H-12 Z M-2,-24.6 H20 V-22 H-2 Z", "M8.4,-13 L10.6,-9.8 L8.4,-9.8 Z M-.4,-10.6 H4 V-8.6 H-.4 Z",
            f"M-12,-34 L-4.6,-34 L-4.8,-6 L1,{0+j} L1,6 H-12 Z")
        face += line("M10.8,-11.6 L11.8,-9 H9.4", skin[2], 1.1)
        ear = shade("M-8,-16.4 C-8.4,-19.4 -3.4,-19.4 -3,-16 C-2.8,-13 -4,-9.6 -5.6,-9.4 C-7.4,-9.6 -7.8,-13 -8,-16.4 Z", skin, "M-6.4,-16 H-4 V-12 H-6.4 Z") + earring
        chin = f'<g transform="translate(0,{j})">{beard}</g>' if beard else ""
        out["head_" + name] = [back + face + chin + eyes(e, iris, brow, INK) + mouth(m, skin, lip) + ear + front, (2,0), (2,-20)]
    return out

# ------------------------------------------------------------ Blade Fighter
SKIN_B = ("#e8a266", "#c0713f", "#8c4433", "#5f2a2c")
GREEN = ("#8fb04a", "#55803a", "#2f5a3b", "#1d3b35")
STRAW = ("#ffe59a", "#e3b455", "#a8733a", "#6f4530")
GOLD = ("#fff0a0", "#f2b632", "#b5701f", "#74401f")
HAIR_B = ("#75504a", "#46292e", "#2c1a24", "#1f121c")
STEEL = ("#ffffff", "#c3d2d8", "#7c8fa3", "#4c5a75")
tattoo = line("M-7,6.6 H7", "#3d2a45", 1.1) + line("M-7,10 L-4,8.8 L-1,10 L2,8.8 L5,10 L8,8.8", "#3d2a45", 1.1)
blade = limbs(SKIN_B, band(1.6, 7, 5.6, STRAW) + rect(-5.6, 3.6, 11.2, 1.2, STRAW[3]) + rect(-5.6, 6.2, 11.2, 1.2, STRAW[3]), band(9.6, 3.6, 5.2, GOLD), 1.06, tattoo=tattoo)

def weave(x0, y0, x1, y1, t):
    return "".join(rect(x0 + c * 3, y0 + r * 3, 2, 2, t[0] if (r + c) % 2 else t[2]) for r in range(int((y1 - y0) / 3)) for c in range(int((x1 - x0) / 3)))

blade["chest"] = [
    shade("M-3.6,-27 H8 L8.4,-19 H-5 Z", SKIN_B, "M-6,-30 H10 V-21.6 H-6 Z", "", "M-6,-30 H0 V-18 H-6 Z") +
    shade("M-15.4,-15 C-15.4,-20 -9,-22.4 -4,-22.6 H8 C12.6,-21.8 14.6,-19 14.6,-14.6 C14.6,-8 11.4,-3 10.6,3 H-10.6 C-11,-3 -15.2,-9 -15.4,-15 Z", GREEN,
        "M-18,-26 H-6.6 L-5,-8 L-3,4 H-18 Z M-6,-5 H16 V4 H-6 Z", "M6.6,-19 H11 L11.4,-13 L8,-11 Z", "M-18,-26 H-11 L-8,4 H-18 Z") +
    # woven rattan breastplate with a gold rim
    shade("M-9.4,-18.6 H11.4 L10.4,-7 L7,-3.4 H-5.6 L-9,-7.4 Z", STRAW, "M-12,-20 H-4 L-2.4,-2 H-12 Z M-12,-7.6 H14 V-2 H-12 Z", "", "", weave(-8, -17, 11, -4, STRAW)) +
    line("M-9.4,-18.4 H11.4 L10.4,-7 L7,-3.6 H-5.6 L-9,-7.4 Z", GOLD[2], 1.3) +
    # chest disc and neck cord
    line("M-3.6,-21.6 L2,-15.8 L8,-21.6", "#7a2f2c", 1.4) + '<circle cx="2.2" cy="-13.4" r="3.7" fill="%s"/><circle cx="2.8" cy="-14" r="2.4" fill="%s"/><circle cx="3.4" cy="-14.8" r="1" fill="%s"/>' % (GOLD[2], GOLD[1], GOLD[0]) +
    # shoulder roll
    shade("M-17,-15.6 C-17,-21.6 -10,-23 -6,-21.6 L-7.4,-14.6 C-10.6,-13.4 -14.6,-13.4 -17,-15.6 Z", STRAW, "M-18,-17 H-5 V-12 H-18 Z", "M-13,-21 H-8.4 V-19 H-13 Z"), (0,0), (0,-20)]

def skirt(t, hem, stripes, panel, belt):
    return [shade("M-10.6,-2 H10.4 C12,5 14.6,10 16,17.6 L9,20 L1,18.6 L-8,20 L-16,17.4 C-15,10 -12.4,5 -10.6,-2 Z", t,
        "M-18,-3 H-5 L-7.6,22 H-18 Z M5,2 L8,22 H3 Z", "M8.6,3 L10.6,3 L12.6,13 H10 Z", "M-18,-3 H-9.4 L-13,22 H-18 Z",
        f'<path d="M-18,13.4 L-8,16 L1,14.6 L9,16 L18,13.4 V22 H-18 Z" fill="{hem[1]}"/><path d="M-18,13.4 L-8,16 L-8,22 H-18 Z" fill="{hem[2]}"/>' + stripes) + panel + belt, (0,0), (0,20)]
blade["skirt"] = skirt(GREEN, STRAW, line("M-13,17 h1 M-9,18 h1 M8,18 h1 M12,17 h1", STRAW[3], 1.4),
    shade("M-3,1 H6.6 L8,23.4 L2.4,26 L-3.6,23.4 Z", ("#f2795a", "#c8413c", "#8a2738", "#5e1c30"), "M-5,0 H-.4 L-.4,28 H-5 Z", "M3.4,4 H5 L6,20 H4 Z", "",
        line("M-4,11 L-1,13.4 L2,11 L5,13.4 L8,11", GOLD[1], 1.3) + line("M-4,20 H9", GOLD[1], 1.5)),
    band(-3.6, 6, 11.4, STRAW) + rect(-11.4, 1.2, 22.8, 1.2, STRAW[3]) + shade("M-2.6,-4.6 H6.4 V3.6 H-2.6 Z", GOLD, "M-3,1 H7 V4 H-3 Z", "M-.6,-3.4 H3 V-1.4 H-.6 Z"))
beard = '<path d="M5.6,-1.6 L8,-3 H12.4 L14.6,-4 L13.4,.6 L10,3.6 L6.6,2 Z" fill="%s"/>' % HAIR_B[1] + line("M7,-7.4 L10,-8 L13,-7.4", HAIR_B[1], 1.2)
back_b = shade("M-2,-32 C-14,-31 -17,-20 -14.6,-11 L-17.4,-5 L-12.6,-6.4 L-13,.4 L-8.4,-2.4 L-6.4,3 L-2,-3 L0,-14 Z", HAIR_B, "M-20,-13 H2 V6 H-20 Z", "M-11,-25 L-8,-27 L-9.6,-14 L-12,-12 Z", "M-9,-12 H2 V6 H-7 Z")
front_b = shade("M-10.6,-18 C-13,-31 -3,-37.4 6.6,-36.4 C15,-35.6 20,-30 18.4,-22 L15.6,-25 L-1,-24.6 L-3,-17.6 L-5.4,-10.6 L-8.4,-12 Z", HAIR_B, "M-14,-24 L-3,-26 L-3,-8 H-14 Z M10,-37 H22 V-24 H13 Z", "M-3,-34 L5,-35 L10,-33.4 L3,-32 L-4,-30.6 Z") + \
    shade("M-11,-22.4 C-3,-26.4 9,-27.8 18.6,-26.4 L18,-21.2 C9,-22.4 -2,-21 -10.4,-17.2 Z", GREEN, "M-12,-20 L-4,-23 L-3,-17 L-12,-14 Z", "M6,-27 H12 V-25 H6 Z", "", line("M-9.6,-19.6 L-6.6,-21.6 L-4,-20.6 L-1,-23 L2,-21.8 L5,-24.2 L8,-22.8 L11,-24.8 L14,-23.2 L17,-24.6", GOLD[1], 1.3))
blade.update(heads(SKIN_B, "#3b1d1c", HAIR_B[1], "#6d2c2c", back_b, front_b, beard))
# loose ends of the head cloth, simulated as a ribbon
blade["tails"] = [shade("M2,-4 C-6,-7 -14,-3 -23,-7.6 L-21,-3.4 L-25,-1.4 C-16,2.4 -8,0 2,1 Z", GREEN, "M-26,-3 C-14,-1 -8,-3 3,-1 V4 H-26 Z", "", "", line("M-19,-8 V2", GOLD[1], 1.3)) +
    shade("M2,-1 C-5,1 -10,6 -18,7 L-15.4,9.6 L-17.4,13.4 C-9,12 -3,7 3,3 Z", GREEN, "M-20,12 C-10,9 -4,5 4,1 V16 H-20 Z", "", "", line("M-14.6,5 V14", GOLD[1], 1.3)), (0,0), (-22,2)]
blade["weapon"] = [
    shade("M-5,-2.2 C-8,-5 -12.4,-4.6 -13,-1 L-9.6,-.4 L-10.6,3.4 C-8,4.2 -6,3.4 -5,2.2 L4,2.2 V-2.2 Z", ("#b06a44", "#7e4433", "#54292b", "#3a1c25"), "M-14,.4 H5 V5 H-14 Z") + rect(3, -4.2, 3.2, 8.6, GOLD[1]) + rect(3, 1, 3.2, 3.4, GOLD[2]) +
    shade("M6,-3 C16,-3.4 26,-5.6 36,-10 L36.6,-6.6 L40.4,-8 C40,-1 36,5.4 29,6 C21,6.2 13,4.4 6,3 Z", STEEL, "M6,-4 C18,-4.4 28,-7 38,-11 V-6.6 C28,-2.6 18,-.6 6,-.4 Z", "M8,1.6 C18,3.4 26,4.6 30,4.2 C35,3.4 38,-1 39.4,-6 L42,-6 V8 H8 Z", "M6,-4 L24,-6 L24,-3.6 L6,-1.8 Z"), (0,0), (30,0)]

# ------------------------------------------------------------- Spearfighter
SKIN_S = ("#f4b27a", "#d0834e", "#9a5040", "#6b3034")
RUST = ("#e8674a", "#b23a3a", "#7a2438", "#4d1a30")
CREAM = ("#fff8dc", "#efd3a0", "#b98d6c", "#7c5a56")
BRONZE = ("#ffd98a", "#d58f3c", "#8f5230", "#5d332b")
TEAL = ("#8fe3cf", "#36a39a", "#1f6b75", "#17465a")
HAIR_S = ("#d0603c", "#8c3230", "#5a1f2e", "#3a1526")
spear = limbs(SKIN_S, band(1.4, 7.4, 5, RUST) + band(1.4, 1.6, 5.2, BRONZE) + band(7.6, 1.6, 5, BRONZE), "".join(rect(-h, y, 2*h, 1.7, CREAM[1]) + rect(-h, y, h*.8, 1.7, CREAM[2]) for y, h in ((3,5.6),(6,5.3),(9,5),(12,4.7))), .92)
spear["chest"] = [
    shade("M-9.6,-18 H9.4 C11.6,-13 10,-9 8.4,-6.6 C8,-3 8.6,0 9,3 H-9 C-8.6,0 -8.6,-3 -9.4,-6 C-11,-10 -11,-14 -9.6,-18 Z", SKIN_S, "M-14,-20 H-3 L-4,4 H-14 Z", "M3,-5 H6 V1 H4 Z", "M-14,-9 H14 V-6.4 H-14 Z M-14,-20 H-7 V4 H-14 Z", line("M2,-3 V-1.4", SKIN_S[2], 1.2)) +
    shade("M-12,-16 C-6,-19 6,-19 11,-16 C12.8,-12 11,-9 8.8,-6.6 L-9.4,-6.6 C-12,-9 -12.8,-12.6 -12,-16 Z", RUST, "M-14,-20 H-4 L-3,-5 H-14 Z M-14,-9.6 H14 V-5 H-14 Z", "M3,-15 H8.6 L8,-12 H4 Z", "M-14,-20 H-8 V-5 H-14 Z") +
    rect(-9.6, -8, 18.6, 1.7, BRONZE[1]) + "".join(rect(x, -6.6, 1.6, 2.2, TEAL[1]) for x in (-6, -2, 2, 6)) +
    shade("M-13.4,-17.4 C-14,-24.6 -6,-26.6 1,-26 C8,-26.6 12.8,-24 12.4,-19 C11,-14.6 5,-13.4 1.6,-13.4 C-5,-13.4 -11,-14 -13.4,-17.4 Z", CREAM, "M-15,-19 C-6,-16 6,-16.4 14,-20 V-12 H-15 Z", "M-7,-22.6 L4,-22 L9,-23.4 V-21.4 L3,-20 L-7,-20.6 Z", "M-15,-27 H-9 L-7,-12 H-15 Z", line("M-9,-16.6 L-6,-14 M4,-15 L6,-13 M9.6,-17.6 L11,-15.6", TEAL[1], 1.4)), (0,0), (0,-20)]
spear["skirt"] = skirt(RUST, BRONZE, line("M-14,17 h1.6 M-10,18 h1.6 M9,18 h1.6 M13,17 h1", RUST[3], 1.4),
    shade("M-6,1 H7 L9.4,20 L1.6,28 L-7.4,20 Z", CREAM, "M-9,0 H-2 L-3,30 H-9 Z", "M4,3 H6 L7,17 H5 Z", "",
        line("M-9,8 L-6,10.6 L-3,8 L0,10.6 L3,8 L6,10.6 L9,8", RUST[1], 1.5) + line("M-9,14 L-6,16.6 L-3,14 L0,16.6 L3,14 L6,16.6 L10,14", TEAL[1], 1.5) + line("M-8,19.6 L1.6,26.6 L10,19.6", RUST[1], 1.5)),
    band(-3.4, 5.4, 10.8, BRONZE) + "".join(rect(x, -1.8, 2.2, 2.4, TEAL[0] if x > 0 else TEAL[1]) for x in (-8.6, -4.2, .2, 4.6, 8)))
back_s = shade("M0,-33 C-12,-33 -16,-24 -14.4,-16 L-20,-15 L-15,-10.4 L-18.6,-5.6 L-11.6,-5.8 L-12,-.6 L-6,-4 L-1,-10 Z", HAIR_S, "M-22,-14 H2 V2 H-22 Z", "M-12,-24 L-8,-28 L-9,-18 L-13,-16 Z", "M-10,-10 H2 V2 H-8 Z")
front_s = shade("M-9,-15 L-15,-18.6 L-11.4,-21 L-17,-27 L-9.6,-27.6 L-10.6,-35 L-3,-32.6 L1,-39 L6,-35.4 L13,-38 L13.6,-33 C19.4,-30.6 20.4,-25 18.4,-18.6 L15.4,-23.4 L13,-20 L10.6,-24.4 L7.6,-19.6 L4,-24.6 L.6,-20 L-1.4,-22 L-3,-16 L-5,-9.6 L-8,-10.6 Z", HAIR_S,
        "M-19,-24 L-4,-27 L-2,-8 H-19 Z M8,-28 L20,-30 V-17 H10 Z M-1,-24 H6 V-18 H-1 Z", "M-4,-31 L2,-34.6 L9,-33 L4,-31 L1,-27.6 L-1,-30 L-5,-27 Z") + \
    shade("M-8.6,-28 C-13,-33 -13.6,-39 -11,-45 C-6.6,-41 -4.8,-35 -5.4,-29 Z", TEAL, "M-14,-46 L-9.4,-28 L-16,-28 Z", "M-10,-41 L-7.4,-35 L-8.6,-35 Z") + rect(-9, -30, 4.4, 2.4, BRONZE[1])
spear.update(heads(SKIN_S, "#5a2a1c", HAIR_S[2], "#a3403c", back_s, front_s, "", rect(-6.8, -9.4, 2.6, 3.4, GOLD[1])))
spear["tails"] = [
    shade("M2,-5 C-8,-9 -18,-4 -28,-9 C-33,-11 -38,-9 -43,-5 L-37.6,-4 L-40,1.6 C-31,0 -20,4 -10,2 L2,2 Z", CREAM, "M-44,0 C-32,-4 -20,1 3,-2 V6 H-44 Z", "", "", line("M-35,-12 V4 M-31.6,-12 V4", TEAL[1], 1.5)) +
    shade("M2,-1 C-7,2 -14,7 -24,9 C-29,10 -32,13 -34,17 L-28.6,16.6 L-28,21.6 C-22,15 -12,13 -4,7 L4,2 Z", CREAM, "M-36,21 C-24,12 -12,10 4,1 V10 L-20,24 H-36 Z", "", "", line("M-28,8 L-24.6,19 M-24.6,7 L-21.4,17", TEAL[1], 1.5)), (0,0), (-40,2)]
WOOD = ("#c98450", "#91523a", "#5f2f30", "#41202a")
spear["weapon"] = [
    shade("M0,-1.7 H86 V1.7 H0 Z", WOOD, "M-1,.2 H90 V3 H-1 Z", "", "", "".join(rect(x, -2, 1.3, 4, WOOD[3]) for x in range(12, 72, 12))) + rect(-3, -2.2, 8, 4.4, BRONZE[1]) + rect(-3, .4, 8, 1.8, BRONZE[2]) +
    rect(73, -2.7, 14, 5.4, RUST[1]) + rect(73, .6, 14, 2.1, RUST[2]) + "".join(rect(x, -2.7, 1.6, 5.4, GOLD[1]) for x in (75, 79, 83)) +
    shade("M86,-2.4 L90,-7 L97,-5.6 L106,0 L97,5.6 L90,7 L86,2.4 Z", STEEL, "M84,0 H108 V8 H84 Z", "M90,-5 L97,-4 L103,-.6 H90 Z", "M84,3.6 H96 V8 H84 Z") +
    shade("M72,1.6 L70,10 L73.4,8.4 L75.4,12 L77.6,8.6 L80.4,10.4 L79.4,1.6 Z", RUST, "M68,1 H74 V13 H68 Z", "M76,3 H78 V7 H76 Z"), (0,0), (86,0)]

def raster(svg):
    x0, y0, w, h = -60, -60, 190, 100
    doc = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x0} {y0} {w} {h}" width="{w*SCALE*2}" height="{h*SCALE*2}">{svg}</svg>'
    big = np.array(Image.open(io.BytesIO(cairosvg.svg2png(bytestring=doc.encode()))).convert("RGBA")).astype(float)
    big[..., :3] *= big[..., 3:] / 255
    small = big.reshape(h * SCALE, 2, w * SCALE, 2, 4).mean((1, 3))
    a = small[..., 3:]
    small[..., :3] = np.where(a > 0, small[..., :3] / np.maximum(a / 255, 1e-6), 0)
    return small, -x0, -y0

def main():
    meta, palettes = {}, {}
    ink = tuple(int(INK[i:i+2], 16) for i in (1, 3, 5))
    for who, parts in (("blade", blade), ("spear", spear)):
        meta[who], layers = {}, []
        palettes[who] = sorted({c for svg, _, _ in parts.values() for c in re.findall(r"#[0-9a-f]{6}", svg)} | {INK})
        for name, (svg, a, b) in parts.items():
            art, ox, oy = raster(svg)
            solid = art[..., 3] > 127
            ys, xs = np.nonzero(solid); pad = 10
            t, l = max(0, ys.min() - pad), max(0, xs.min() - pad)
            art, solid = art[t:ys.max() + pad, l:xs.max() + pad], solid[t:ys.max() + pad, l:xs.max() + pad]
            idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
            body = np.dstack([art[..., :3][tuple(idx)], art[..., 3]]).clip(0, 255).astype(np.uint8)
            dist = nd.distance_transform_edt(~solid)
            edge = np.zeros_like(body); edge[..., :3] = ink
            edge[..., 3] = np.where(dist <= 1.12 * SCALE, 255, 0)
            meta[who][name] = {"size": [body.shape[1], body.shape[0]], "a": [(a[0] + ox) * SCALE - l, (a[1] + oy) * SCALE - t],
                               "b": [(b[0] + ox) * SCALE - l, (b[1] + oy) * SCALE - t]}
            layers += [(name, "fill", body), (name, "ink", edge)]
        W = 2000; x = y = row = 0; spots = []
        for name, kind, im in sorted(layers, key=lambda v: -v[2].shape[0]):
            h, w = im.shape[:2]
            if x + w > W: x, y, row = 0, y + row + 8, 0
            meta[who][name][kind] = [x, y]; spots.append((im, x, y)); x += w + 8; row = max(row, h)
        atlas = np.zeros((y + row, W, 4), np.uint8)
        for im, x, y in spots:
            atlas[y:y + im.shape[0], x:x + im.shape[1]] = im
        Image.fromarray(atlas).save(OUT + who + "_parts.png", optimize=True)
        for limb in ("upper", "fore"):
            meta[who]["far_" + limb] = meta[who]["near_" + limb]
    frames = json.load(open(OUT + "parts.json"))["original_frames"]
    json.dump({"parts": meta, "palettes": palettes, "original_frames": frames}, open(OUT + "parts.json", "w"), indent=1, default=float)
    print({k: len(v) for k, v in palettes.items()})

main()
