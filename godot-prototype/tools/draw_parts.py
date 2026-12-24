"""Draws the new Mandirigmas as vector parts and packs them for the game.
Everything is authored here in code; no old sprite is reused for the puppets.
Units match the old art's pixels. Limbs hang down from their joint, x is forward.
Needs cairosvg, pillow, numpy, scipy. Run from the repository root:
    python3 godot-prototype/tools/draw_parts.py"""
import io, json, os
import cairosvg
import numpy as np
from PIL import Image
from scipy import ndimage as nd

SCALE = 6
OUT = "godot-prototype/art/"
INK = (30, 17, 14)

def shade(shape, base, dark, light, shadow, glow="", detail=""):
    """One cel-shaded form: base colour, a shadow and a highlight clipped to it."""
    shade.n += 1
    i = shade.n
    return (f'<clipPath id="c{i}"><path d="{shape}"/></clipPath><path d="{shape}" fill="{base}"/>'
            f'<g clip-path="url(#c{i})"><path d="{shadow}" fill="{dark}"/>'
            + (f'<path d="{glow}" fill="{light}"/>' if glow else "") + detail + "</g>")
shade.n = 0

def line(d, color, w=.7):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'

def band(y, h, half, base, dark, light, bow=1.2):
    """A wrapped band around a limb, curved so it reads as round."""
    p = f"M{-half},{y} Q0,{y+bow*2} {half},{y} L{half},{y+h} Q0,{y+h+bow*2} {-half},{y+h} Z"
    return shade(p, base, dark, light, f"M{-half-1},{y-2} H{-half*.25} V{y+h+4} H{-half-1} Z",
                 f"M{half*.3},{y-2} H{half*.62} V{y+h+4} H{half*.3} Z")

def limbs(c, arm_w=1.0, leg_w=1.0, bracer="", ankle=""):
    s, d, l, k = c["skin"], c["skin_d"], c["skin_l"], c["skin_k"]
    a, g = arm_w, leg_w
    upper = shade(f"M{-6.4*a},-2 C{-7*a},-8.5 {6*a},-9 {6.6*a},-2 C{7*a},3 {5.4*a},8 {4.5*a},16 C{4.2*a},21 {-4.2*a},21 {-4.3*a},16 C{-5.6*a},9 {-6.8*a},4 {-6.4*a},-2 Z",
        s, d, l, f"M-9,-9 L{-2.6*a},-9 C{-4.4*a},0 {-1.2*a},9 {-1.8*a},22 L-9,22 Z",
        f"M{1.8*a},-6 C{5*a},-5 {5.2*a},0 {3.8*a},4 C{3*a},1 {2.6*a},-3 {1.8*a},-6 Z",
        line(f"M{-3.6*a},5.4 C{-1*a},7.4 {2.4*a},6.4 {4.6*a},3.2", k, .6) + c.get("tattoo_arm", ""))
    fore = shade(f"M{-4.4*a},0 C{-4.6*a},-5.4 {4.6*a},-5.4 {4.6*a},0 C{5.6*a},4 {3.8*a},9 {3*a},14 L{-2.9*a},14 C{-3.8*a},9 {-5.4*a},4 {-4.4*a},0 Z",
        s, d, l, f"M-8,-6 L{-1.6*a},-6 C{-3*a},2 {-1*a},8 {-1*a},16 L-8,16 Z", f"M{1.8*a},-2 C{4*a},1 {3.4*a},5 {2.4*a},8 Z") + bracer
    fist = shade("M-4.2,13.4 C-5.4,15 -5.4,20.4 -3.6,21.4 C-1,22.8 3.4,22.4 4.4,20.6 C5.4,18.6 5.2,14.6 3.6,13.2 C1.4,12 -2.4,12 -4.2,13.4 Z",
        s, d, l, "M-7,11 L-2.4,11 C-3.6,15 -3,19 -1.4,24 L-7,24 Z", "M1.4,13.6 C3.4,14 3.8,15.6 3.6,17 C2.6,16 1.8,15 1.4,13.6 Z",
        line("M-.4,16.2 H4.8 M-.6,18.2 H4.8 M-.6,20.2 H4", k, .55) + line("M-3.4,15 C-1.6,14.6 -.4,15.4 -.6,17.6", k, .6))
    thigh = shade(f"M{-7.6*g},-3 C{-7.6*g},-9 {7.6*g},-9 {7.8*g},-3 C{8.6*g},6 {6.4*g},16 {5.2*g},24 C{4.8*g},29.4 {-4.8*g},29.4 {-5*g},24 C{-6*g},15 {-8*g},6 {-7.6*g},-3 Z",
        s, d, l, f"M-11,-10 L{-2.4*g},-10 C{-4*g},4 {-1.6*g},16 {-2.2*g},31 L-11,31 Z",
        f"M{3*g},0 C{6.4*g},4 {5.4*g},12 {3.6*g},17 C{3.6*g},11 {3.4*g},6 {3*g},0 Z",
        line(f"M{-.6*g},20.6 C{1.4*g},19.4 {3.4*g},19.8 {4.6*g},21.4", k, .6))
    shin = shade(f"M{-5*g},0 C{-5*g},-5.4 {4.9*g},-5.4 {5*g},0 C{5.2*g},7 {3.6*g},15 {3.1*g},23 L{-3.1*g},23 C{-3.6*g},17 {-7.2*g},9 {-5*g},0 Z",
        s, d, l, f"M-9,-6 L{-1.8*g},-6 C{-2.6*g},3 {-3*g},10 {-.9*g},25 L-9,25 Z", f"M{2*g},1 C{4*g},4 {3.4*g},10 {2.4*g},15 Z",
        line(f"M{-1*g},2.4 C{.8*g},4 {3*g},3.6 {4.2*g},2", k, .6)) + ankle
    foot = shade("M-3.6,-3 C-3.8,0 -5.6,3.4 -5.2,6.8 L14,6.8 C15.2,5.2 13.2,3.4 9.6,2.4 C6,1.4 4.2,-.6 3.6,-3 Z",
        s, d, l, "M-7,-4 L-1,-4 C-2,1 1,4.4 15,4.8 L16,8 L-7,8 Z", "M3.6,0 C5.6,2 8.6,2.6 11,3.4 C8,3.8 5,2.8 3.6,0 Z",
        line("M10.6,4.6 V6.8 M12.4,5 V6.8", k, .5)) + \
        f'<path d="M-5.6,6 H14.6 V7.7 H-5.6 Z" fill="{c["sole"]}"/>' + line("M1.2,-.6 L5.6,5.8 M6.4,1.4 L5.6,5.8 M-4.6,3 C-2,2.2 .4,1.2 1.4,-.4", c["sole"], 1.5)
    return {"near_upper": (upper, (0,0), (0,18)), "near_fore": (fore + fist, (0,0), (0,17.4)),
            "thigh": (thigh, (0,0), (0,25)), "shin": (shin, (0,0), (0,23)), "foot": (foot, (0,0), (10,0))}

def weave(x0, y0, x1, y1, a, b, step=2.6):
    """Rattan weave texture."""
    s = ""
    for r, y in enumerate(np.arange(y0, y1, step)):
        for x in np.arange(x0 + (r % 2) * step, x1, step * 2):
            s += f'<path d="M{x:.1f},{y+.3:.1f} h{step*1.5:.1f} v{step-.8:.1f} h{-step*1.5:.1f} Z" fill="{a if r % 2 else b}"/>'
    return s

# ---------------------------------------------------------------- Blade Fighter
B = dict(skin="#b8713f", skin_d="#8a4c2b", skin_l="#d9965c", skin_k="#6b341d", sole="#4a2c1b")
olive, olive_d, olive_l = "#6b7038", "#474c25", "#8c9250"
straw, straw_d, straw_l = "#d8ad63", "#a87a3a", "#f1d391"
gold, gold_d, gold_l = "#e0a93a", "#9c6a1e", "#ffe08a"
tattoo = "#4d2f2b"
B["tattoo_arm"] = line("M-6,9.4 Q0,12 5.6,9.2 M-6,11.6 Q0,14.2 5.6,11.4", tattoo, .8) + line("M-4.4,10.8 l1.6,1.6 l1.6,-1 l1.6,1.2 l1.6,-1.4 l1.6,.6", tattoo, .6)
blade = limbs(B, 1.08, 1.05,
    bracer=band(5.4, 6.6, 4.7, straw, straw_d, straw_l) + line("M-4.4,7.8 Q0,10.2 4.4,7.8 M-4.2,10 Q0,12.4 4.2,10", straw_d, .6),
    ankle=band(17.4, 2.2, 3.9, gold, gold_d, gold_l, .8))
torso = "M-14.6,-20 C-14.4,-25.4 -8,-27.4 -3,-28.6 L7.4,-28.4 C11.6,-26.6 14,-24.6 14.2,-20 C14.4,-13 10.6,-7 9.4,2 L-9.4,2 C-9.8,-6 -14,-12 -14.6,-20 Z"
blade["chest"] = (
    shade("M-3.6,-37 L6.4,-37 C6,-32 7,-29 9.4,-27 L-6,-26 C-3.4,-29 -3,-33 -3.6,-37 Z", B["skin"], B["skin_d"], B["skin_l"], "M-8,-38 L7,-38 L6.6,-33.4 C3,-30.4 .6,-31 -.6,-25 L-8,-25 Z") +
    shade(torso, B["skin"], B["skin_d"], B["skin_l"], "M-16,-30 L-6,-30 C-9,-18 -5,-8 -6,4 L-16,4 Z", "M5,-23 C10,-23 11.4,-19 10,-15.4 C7.6,-16 5.6,-19 5,-23 Z",
        line("M-3,-15.4 C0,-12.6 4,-12.8 5.6,-15 C7.4,-12.8 10.6,-13 12.4,-15.6 M5.6,-15 C5.4,-10 4.8,-5 4.6,1 M1.4,-8.6 C3,-7.8 6.4,-7.8 8.4,-8.8 M1.4,-4 C3,-3.2 6.2,-3.2 8,-4.2", B["skin_k"], .65) +
        line("M7.6,-20.6 l1.2,1.8 l1.4,-1.8 l1.2,1.6 M7.4,-18.4 l1.4,1.8 l1.4,-1.8 l1,1.4", tattoo, .65)) +
    # open vest, back panel and the narrow front edge
    shade("M-15.4,-20 C-15,-26.4 -8,-28 -3.6,-29.6 C-2,-22 .4,-12 .6,3 L-10.4,3 C-10.6,-6 -15,-12 -15.4,-20 Z", olive, olive_d, olive_l,
        "M-17,-31 L-9,-31 C-12,-18 -7,-8 -8,4 L-17,4 Z", "M-3,-24 C-1.2,-16 -.6,-8 -.6,0 L-2.4,0 C-2.4,-9 -3,-17 -3,-24 Z",
        line("M-9.6,-22 C-8,-16 -7.6,-8 -5.6,-2 M-5.4,-10 C-5,-6 -4,-3 -3.6,0", olive_d, .7)) +
    shade("M7.6,-28.6 C12,-27 14.6,-25 14.8,-20 C14.8,-13 11.4,-7 10,3 L8,3 C9,-6 12,-16 7.6,-28.6 Z", olive, olive_d, olive_l, "M12.4,-22 L17,-22 L12,4 L9.4,4 Z") +
    line("M-3.6,-29.4 C-2,-22 .4,-12 .6,2.6", straw, 1.7) + line("M7.7,-28.4 C11.8,-16 9,-6 8.2,2.6", straw, 1.3) +
    # carabao-horn and gold necklace
    line("M-3.8,-28.4 C-1,-22.6 5,-22.2 8.2,-27.6", "#33211a", 1) + "".join(f'<path d="M{x},{y} l-.9,3.4 l1.9,-.1 Z" fill="{gold}"/>' for x, y in [(-.6,-24.8),(2,-23.9),(4.7,-24.4)]))
def cloth(c, d, l, trim, trim_d, trim_l, panel):
    return (shade("M-9.6,-1 L9.4,-1 C11.4,6 14.4,12 15.6,19.6 C10,21.6 6,20.4 1,21.4 C-5,22.6 -10,21 -15.4,19.4 C-14.4,12 -10.6,6 -9.6,-1 Z", c, d, l,
        "M-17,-2 L-7,-2 C-9,8 -8,14 -9.4,24 L-17,24 Z M4,2 C4.6,10 3.4,16 4,24 L8,24 C6.6,15 5.4,8 4,2 Z", "M8.4,3 C10,8 11.6,13 12.2,19 L10,19 C10,13 9,8 8.4,3 Z",
        f'<path d="M-17,16 C-8,19.4 8,19 17,16 L17,24 L-17,24 Z" fill="{trim}"/>' + line("M-17,16 C-8,19.4 8,19 17,16", trim_d, .7) + line("M-8.6,3 C-10,8 -11,12 -11.8,16 M-3.4,4 C-3.8,9 -4.8,13 -5,17.4", d, .7)) + panel)
blade["skirt"] = (cloth(olive, olive_d, olive_l, straw, straw_d, straw_l,
    shade("M-1.4,1 L6.6,1 C7.4,9 8.4,18 8,27.6 L-2,28.4 C-1.4,18 -1.8,9 -1.4,1 Z", straw, straw_d, straw_l, "M-3,0 L.8,0 C.4,10 1.2,20 .8,30 L-3,30 Z", "M4.6,3 C5.4,10 6,17 6,25 L4.6,25 C4.6,17 4.6,10 4.6,3 Z",
        line("M-2,21.6 L8.4,20.8 M-2,24.8 L8.4,24", olive_d, 1) + line("M-1,23.2 l1.4,-1 l1.4,1 l1.4,-1 l1.4,1 l1.4,-1 l1.4,.8", olive_d, .7))) +
    band(-3.4, 5.6, 10.2, straw, straw_d, straw_l, .9) + line("M-10,-.4 Q0,1.8 10,-.4", straw_d, .7) +
    shade("M-1.4,-2.6 C-1.8,-5 7,-5 6.8,-2.2 C7.2,1.6 6.6,4.4 3,4.4 C-1,4.4 -1.4,1.6 -1.4,-2.6 Z", straw, straw_d, straw_l, "M-3,0 C0,4 4,3 8,1 L8,6 L-3,6 Z", "", line("M.8,-3.4 C1.6,-1 1.6,1.4 .6,3.4 M4.4,-3.6 C4,-1 4.2,1 5,3", straw_d, .7)))
hair, hair_d, hair_l = "#3a241d", "#22130f", "#67432f"
def face(c, lip, brow_w=1.5):
    return shade("M-4.6,-1 C-3.8,-5 -7,-9 -7.4,-15 C-7.6,-23 -1,-26.6 4.4,-26 C8.6,-25.4 10.6,-22 10.7,-18.8 C10.7,-17.6 10.5,-17 10.8,-16.2 C11.6,-14.4 13.4,-12.6 13.2,-11.7 C13,-11 11.8,-11 11.6,-10.6 C11.5,-10 12.2,-9.5 12,-8.9 C11.9,-8.4 11.4,-8.4 11.5,-7.9 C11.8,-7.4 11.6,-6.7 11,-6.4 C10.8,-5.4 11.4,-4.6 10.4,-3.2 C9,-1.6 6.6,-1.8 4.4,-3 C2.6,-3.8 2.4,-1.8 3,-.4 Z",
        c["skin"], c["skin_d"], c["skin_l"], "M-9,-28 L-2,-28 C-2.6,-16 -.4,-8.4 4,-5 C6.4,-3.4 9,-3.6 11,-4.4 L11,2 L-9,2 Z",
        "M8.8,-21.6 C10.2,-20 9.9,-18.4 9.9,-17.4 C9.4,-18.6 8.8,-20 8.8,-21.6 Z M10.4,-15 C11.2,-13.8 12,-13 12.2,-12.4 C11.4,-12.8 10.6,-13.8 10.4,-15 Z M3.6,-12.6 C6,-13.4 8,-12.6 8.6,-11 C7,-10 4.6,-10.6 3.6,-12.6 Z",
        line("M12,-9 C11,-9 10,-8.8 9.2,-8.5", lip, .9) + line("M11,-11.4 C10.4,-11.8 10.4,-12.5 10.8,-12.9", c["skin_k"], .6)) + \
        '<path d="M5.7,-15.6 C6.8,-17.2 8.8,-17.2 9.7,-15.8 C8.8,-14.5 6.8,-14.4 5.7,-15.6 Z" fill="#fbf3e6"/><path d="M7.5,-16.7 C9,-17 9.4,-16 9.2,-15.1 C8.8,-14.5 7.8,-14.5 7.5,-15 Z" fill="#2a1510"/>' + \
        line("M5.3,-15.7 C6.6,-17.6 8.8,-17.5 9.9,-16.2", "#1d0f0c", .9) + line("M4.8,-18.5 C6.4,-19.8 8.6,-19.4 10.2,-18.1", hair_d, brow_w) + \
        shade("M-1.8,-15.6 C-2.8,-18 .8,-19 1.6,-16.4 C2,-14.6 .8,-12 -.4,-11.6 C-1.4,-11.6 -1.4,-13.4 -1.8,-15.6 Z", c["skin"], c["skin_d"], c["skin_l"], "M-1,-16.6 C.6,-17 .8,-15 0,-13 Z")
blade["head"] = (
    shade("M-6,-24 C-14,-20 -15.4,-11 -13.6,-5 C-14.8,-3.4 -15.6,-2.4 -17,-1.6 C-13,-.6 -11,-1.4 -9.6,-2.4 C-9.6,-.6 -10,.6 -10.6,1.8 C-7,1.4 -4,-1 -3,-4 L0,-14 Z", hair, hair_d, hair_l,
        "M-18,-6 C-10,-6 -6,-8 -2,-14 L0,4 L-18,4 Z", "M-10,-18 C-12.4,-13 -12,-9 -11,-5.4 C-10,-9 -9.6,-13 -10,-18 Z", line("M-6.6,-18 C-8.6,-12 -8,-7 -9.4,-2.6 M-3.4,-14 C-5,-9 -5,-5 -7,-.6", hair_l, .7)) +
    face(B, "#7a3a28", 1.7) +
    # goatee and jaw stubble
    f'<path d="M7.4,-3.4 C8.6,-6 10.2,-6.4 11.3,-6.2 C11.2,-5 11.8,-3.8 10.8,-1.6 C9.8,.4 8,.6 7.4,-.2 C6.8,-1.4 6.8,-2.4 7.4,-3.4 Z" fill="{hair}"/>' + line("M8.6,-10.4 C9.8,-10.9 11,-10.7 11.8,-10.2", hair, 1) +
    shade("M-9.4,-15 C-11,-25 -4,-30.4 3.4,-29.8 C8.6,-29.4 12.6,-26 12.2,-21.4 C9,-22.4 5,-22 2.2,-21.4 C3,-19.4 1.6,-17.6 -.4,-17.6 C-2.4,-17 -2.6,-13 -4,-9.6 C-6.4,-10.6 -8.6,-12 -9.4,-15 Z", hair, hair_d, hair_l,
        "M-12,-18 C-6,-16 -2,-18 3,-22 L4,-8 L-12,-8 Z", "M-3,-27.6 C1,-29 6,-28.4 9,-26 C5,-26.4 0,-26.6 -3,-27.6 Z", line("M-7,-22 C-3,-26 2,-26.6 7,-25.4 M-7.4,-17 C-6,-20 -3,-22 0,-22.6", hair_l, .6)) +
    # putong: folded head cloth with a knot at the back
    shade("M-9.4,-17.4 C-10.4,-19 -10.4,-21 -9.8,-22.8 C-4,-22 4,-23.6 12,-24.4 C12.8,-23 12.6,-21.4 12.2,-20 C5,-19.4 -3,-17.6 -9.4,-17.4 Z", olive_l, olive, "#b1b670", "M-12,-19.4 C-4,-18.6 5,-21 13,-21.4 L13,-17 L-12,-16 Z", "",
        line("M-9.8,-20.4 l1.8,-1 l1.8,1 l1.8,-1.1 l1.8,.9 l1.8,-1.2 l1.8,.8 l1.8,-1.2 l1.8,.8 l1.8,-1.1 l1.8,.7 l1.8,-1 l1.8,.5", straw_l, .8)) +
    shade("M-9,-22 C-13,-24 -18,-22.4 -20.4,-19 C-17,-19.6 -15.4,-19 -14,-18.4 C-16.6,-16.4 -17.6,-14 -17.6,-11.6 C-13.4,-12.6 -10.4,-15 -8.8,-18.4 Z", olive_l, olive, "#b1b670", "M-21,-18 C-15,-20 -12,-19 -8,-19 L-9,-10 L-21,-10 Z"), (0,0), (0,-20))
blade["chest"] = (blade["chest"], (0,0), (0,-20))
blade["skirt"] = (blade["skirt"], (0,0), (0,20))
steel, steel_d, steel_l = "#a9b0b4", "#6f787f", "#eef3f2"
blade["weapon"] = (
    shade("M-7,-1.7 C-9,-4 -13,-4.4 -14.4,-2 C-12,-1.4 -11.6,-.4 -11.8,.8 C-13.4,1.4 -14,2.6 -13.4,4 C-10.6,4.2 -8.4,3 -7,1.8 L5,1.8 L5,-1.7 Z", "#6a4128", "#442614", "#93613c", "M-16,.6 L6,.4 L6,5 L-16,5 Z", "", line("M-5,-2 V2 M-2.6,-2 V2 M-.2,-2 V2 M2.2,-2 V2", straw, .8)) +
    shade("M4,-3.6 L6.6,-3.8 L6.8,4 L4.2,4.2 Z", gold, gold_d, gold_l, "M4,1 L7,1 L7,5 L4,5 Z") +
    shade("M6.4,-2.2 C18,-3 32,-4.4 44,-7 L45,-4.4 L48.6,-5.4 C48,0 44.6,4.4 39,4.8 C28,4.6 16,3 6.4,2.4 Z", steel, steel_d, steel_l, "M6,-3 C20,-3.6 34,-5 46,-8 L46,-4.6 C34,-1.6 18,-.4 6,-.2 Z", "M8,1.4 C20,2 32,3.4 39,3.6 C43,3.2 46.4,.4 47.6,-3 C48.4,1 44,5 39,5 C28,5 16,3.4 8,2.8 Z",
        line("M10,.4 C20,.4 32,-.2 41,-2", steel_l, .5)), (0,0), (36,0))

# ---------------------------------------------------------------- Spearfighter
S = dict(skin="#c27c4a", skin_d="#935432", skin_l="#e2a56c", skin_k="#70391f", sole="#4d2a1c")
rust, rust_d, rust_l = "#8f3a26", "#5e2219", "#b95c3a"
sand, sand_d, sand_l = "#dfb880", "#b18450", "#f6dfb2"
bronze, bronze_d, bronze_l = "#b8793a", "#75451d", "#eebb70"
spear = limbs(S, .88, .95,
    bracer=band(5.2, 7, 4, rust, rust_d, rust_l) + band(5, 1.3, 4.2, bronze, bronze_d, bronze_l) + band(11, 1.3, 3.6, bronze, bronze_d, bronze_l),
    ankle="".join(band(y, 2.4, h, sand, sand_d, sand_l, .9) for y, h in [(8.4,5.2),(11.4,4.7),(14.4,4.2),(17.4,3.8)]))
spear["chest"] = (
    shade("M-3.4,-35 L4.6,-35 C4.4,-30 5.4,-27.6 8,-25.6 L-6,-25 C-3.4,-27.4 -3,-31 -3.4,-35 Z", S["skin"], S["skin_d"], S["skin_l"], "M-8,-36 L6,-36 L5,-31.4 C2,-29 0,-29 -1,-24 L-8,-24 Z") +
    shade("M-11.6,-19 C-11.4,-23.6 -7,-25.2 -3,-26.4 L6,-26.2 C9.4,-24.8 11,-22.6 11.2,-19 C12.6,-15 11.4,-11.4 8.8,-9.4 C7.6,-6 8,-2 8.6,2 L-8.6,2 C-8,-3 -8.4,-7 -9.6,-10 C-11.2,-13 -11.8,-16 -11.6,-19 Z", S["skin"], S["skin_d"], S["skin_l"],
        "M-13,-28 L-5,-28 C-7,-18 -4,-8 -5,4 L-13,4 Z", "M3.6,-7 C6.4,-7.4 7,-3 6.4,1 C5,-1 4,-4 3.6,-7 Z", line("M3.8,-8 C3.4,-4 3.4,-2 3.6,1", S["skin_k"], .6)) +
    shade("M-11.8,-20 C-8,-22.4 -5,-22 -2,-22.4 C3,-21.6 7,-21.6 11.4,-20 C12.8,-15 11.4,-11 8.6,-8.6 C3,-7 -4,-7.2 -9.4,-9 C-11.6,-13 -12.2,-16 -11.8,-20 Z", rust, rust_d, rust_l,
        "M-14,-24 L-5,-24 C-7,-18 -5,-12 -5.4,-5 L-14,-5 Z M-6,-9.6 C0,-8.6 7,-9 12,-12 L12,-6 L-6,-6 Z", "M4,-20 C8,-20 10,-17.6 9.8,-15 C7.4,-15.4 5,-17.4 4,-20 Z",
        line("M-10,-18 C-3,-13.6 4,-13 11.4,-15.4 M-10,-14 C-4,-10.6 3,-10.4 10,-12", rust_d, .75)) +
    line("M-9.4,-9.2 C-4,-7.4 3,-7.2 8.6,-8.8", bronze, 1.5) +
    # scarf wrapped at the neck
    shade("M-12.6,-22 C-13,-27.6 -6,-31 0,-30.4 C6,-31 10.6,-28.6 10.8,-24.6 C10.8,-21.4 6,-19 1,-19.2 C-5,-18.6 -11,-19 -12.6,-22 Z", sand, sand_d, sand_l,
        "M-14,-23.4 C-6,-20 4,-20.4 12,-24 L12,-17 L-14,-17 Z M-4,-31 C1,-28 6,-28 9,-29 L6,-33 L-4,-33 Z", "M-8,-27 C-3,-25 4,-25 9,-26.6 C6,-23.4 -4,-23.4 -8,-27 Z",
        line("M-11.6,-24.6 C-5,-21.6 4,-22 10,-24.4 M-9,-28 C-3,-25.8 4,-25.8 9.8,-27.2", sand_d, .75)))
spear["skirt"] = (cloth(rust, rust_d, rust_l, bronze, bronze_d, bronze_l,
    shade("M-6,1 L6.4,1 C8.4,9 9.4,16 8.6,24 L2,31 L-6.6,24.6 C-5.6,16 -6.6,9 -6,1 Z", sand, sand_d, sand_l, "M-8,0 L-3,0 C-4,10 -2,20 -3,32 L-8,32 Z", "M3.6,3 C5,10 5.6,16 5.4,22 L4,22 C4,15 3.8,9 3.6,3 Z",
        "".join(line(f"M-7,{y} l2.6,2 l2.6,-2 l2.6,2 l2.6,-2 l2.6,2 l2.6,-2 l2.6,2", rust, .9) for y in (9.4, 17.4)) + line("M-7,14.4 H9 M-7,22.6 L2,29.4 L9,22.4", rust, .8) +
        "".join(f'<path d="M{x},24.4 l1.2,-1.4 l1.2,1.4 l-1.2,1.4 Z" fill="{rust}"/>' for x in (-2.6, .8, 4.2)))) +
    band(-3.2, 5, 9.4, bronze, bronze_d, bronze_l, .9) + "".join(f'<circle cx="{x}" cy="{.4 + (1 - abs(x)/9) * .9:.1f}" r="1.25" fill="{gold_l}"/>' for x in (-6.6,-2.2,2.2,6.6)), (0,0), (0,20))
spear["chest"] = (spear["chest"], (0,0), (0,-20))
sh, sh_d, sh_l = "#54251c", "#331310", "#8d4630"
hair_d = sh_d
spear["head"] = (
    shade("M-5,-25 C-12,-23 -14,-16 -12.6,-11 C-14,-10.4 -15.4,-10.4 -16.8,-10.8 C-15,-8 -13,-7 -11,-7 C-11.4,-5.6 -12.2,-4.6 -13.4,-3.8 C-9,-3 -5,-4 -3,-7 L0,-16 Z", sh, sh_d, sh_l, "M-18,-9 C-10,-9 -5,-11 -2,-16 L0,0 L-18,0 Z", "M-9,-20 C-11,-16 -10.6,-13 -10,-10 C-8.6,-13 -8.6,-17 -9,-20 Z") +
    f'<g transform="translate(.5,-1) scale(.95)">{face(S, "#93402f", 1.2)}</g>' +
    shade("M-9.6,-14 C-13,-16 -14.6,-19 -15,-22 C-13,-21 -11.6,-20.8 -10.6,-21 C-9,-28.6 -1,-31.6 5,-30 C6.6,-30.8 8,-31 9.6,-30.6 C8.8,-29.8 8.8,-29.2 9,-28.4 C12.6,-26 13.4,-22 11.8,-18.6 C10.8,-20.6 9,-22 7,-22.4 C7,-20.8 6,-19.4 4.6,-18.8 C4.4,-20.4 3.6,-21.4 2.4,-21.8 C2.4,-19 .8,-17.4 -.8,-17.4 C-2.4,-16 -2.6,-13 -3.4,-10 C-6,-10.6 -8.4,-12 -9.6,-14 Z", sh, sh_d, sh_l,
        "M-16,-19 C-8,-16 -2,-18 3,-22 L3,-8 L-16,-8 Z", "M-4,-28 C0,-30 6,-29.4 9.6,-25.6 C6,-26.6 0,-27 -4,-28 Z", line("M-8,-20 C-5,-25.4 1,-27 6,-25.6 M-9,-16.4 C-7,-19.4 -4,-22 -1,-23.4 M3,-24.6 C6,-24.6 9,-23 10.8,-20.4", sh_l, .7)) +
    f'<circle cx="-.4" cy="-10.6" r="1.3" fill="{gold}"/>', (0,0), (0,-20))
spear["tails"] = (
    shade("M2,-3.4 C-10,-7 -22,-3 -33,-7 C-38,-8.6 -43,-7 -48,-3.4 C-44,-3.4 -42.6,-2.6 -41.6,-1.4 C-44,-.6 -45.4,1 -46,2.8 C-36,1.4 -24,4.6 -12,3 L2,3 Z", sand, sand_d, sand_l, "M-50,0 C-36,-3 -22,3 2,0 L2,6 L-50,6 Z", "M-8,-3.4 C-20,-2.8 -30,-4.4 -38,-5.4 C-28,-6.4 -16,-3.6 -8,-3.4 Z", line("M-40.6,-6.6 L-39,1.4 M-37.6,-7.2 L-36,1.6", rust, 1)) +
    shade("M2,-1 C-8,2 -16,8 -28,10.6 C-34,12 -37,15 -39.4,19.6 C-36.6,18.2 -34.6,18.4 -33,19.2 C-34,21 -34,22.8 -33.4,24.6 C-27,16.6 -14,14.4 -5,8 L4,2 Z", sand, sand_d, sand_l, "M-40,24 C-30,14 -14,12 3,2 L6,8 L-20,24 Z", "M-6,3.4 C-14,8.4 -22,10.8 -30,13 C-22,9.4 -14,6 -6,3.4 Z", line("M-33.4,12.8 L-29.6,19.2 M-30.6,11.8 L-26.6,17", rust, 1)), (0,0), (-45,2))
spear["weapon"] = (
    shade("M0,-1.5 L100,-1.5 L100,1.5 L0,1.5 Z", "#7d4b2c", "#50291a", "#a97146", "M-1,.3 H101 V3 H-1 Z", "M0,-1 H100 V-.4 H0 Z", "".join(line(f"M{x},-2 l.8,4", "#50291a", .7) for x in range(9, 98, 13))) +
    shade("M-3,-1.9 L7,-1.9 L7,1.9 L-3,1.9 Z", bronze, bronze_d, bronze_l, "M-4,.4 H8 V3 H-4 Z") +
    shade("M88,-2.4 L101,-2.4 L101,2.4 L88,2.4 Z", rust_l, rust_d, sand_l, "M87,.5 H102 V3 H87 Z", "", line("M90,-3 V3 M92.4,-3 V3 M94.8,-3 V3 M97.2,-3 V3 M99.4,-3 V3", sand, .9)) +
    shade("M100,-1.8 C103,-2.4 104.6,-6 108,-5.8 C113,-5.4 119,-2 123,0 C119,2 113,5.4 108,5.8 C104.6,6 103,2.4 100,1.8 Z", steel, steel_d, steel_l, "M99,0 H124 V7 H99 Z", "M104.6,-3 C108,-6 114,-4 120,-1 C114,-2.4 109,-3 104.6,-3 Z", line("M101,0 H120", steel_l, .6)) +
    # tied hair-tassel
    shade("M87,1.4 C86,5 84.6,8 85.6,11.6 C87.4,10.6 88,9.6 88.6,8.4 C89,10 89.8,11 91,11.6 C91.4,8 90.8,5 91,1.4 Z", rust, rust_d, rust_l, "M84,1 L88,1 L87,13 L84,13 Z"), (0,0), (100,0))
for f in (blade, spear):
    f["far_upper"], f["far_fore"] = f["near_upper"], f["near_fore"]

def raster(svg):
    x0, y0, w, h = -60, -50, 200, 100
    doc = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x0} {y0} {w} {h}" width="{w*SCALE*2}" height="{h*SCALE*2}">{svg}</svg>'
    im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=doc.encode()))).convert("RGBA")
    big = np.array(im).astype(float)
    alpha = big[..., 3:] / 255
    big[..., :3] *= alpha
    small = big.reshape(h * SCALE, 2, w * SCALE, 2, 4).mean((1, 3))
    a = small[..., 3:]
    small[..., :3] = np.where(a > 0, small[..., :3] / np.maximum(a / 255, 1e-6), 0)
    return small, -x0, -y0

def main():
    meta = {}
    for who, parts in (("blade", blade), ("spear", spear)):
        meta[who] = {}; layers = []
        for name, (svg, a, b) in parts.items():
            if name.startswith("far_"):
                continue
            art, ox, oy = raster(svg)
            solid = art[..., 3] > 127
            ys, xs = np.nonzero(solid); pad = 10
            t, l = ys.min() - pad, xs.min() - pad
            art = art[t:ys.max() + pad + 1, l:xs.max() + pad + 1]; solid = solid[t:ys.max() + pad + 1, l:xs.max() + pad + 1]
            idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
            body = np.dstack([art[..., :3][tuple(idx)], art[..., 3]]).clip(0, 255).astype(np.uint8)
            dist = nd.distance_transform_edt(~solid)
            ink = np.zeros_like(body); ink[..., :3] = INK
            ink[..., 3] = (np.clip((.8 if name == "weapon" else 1.05) * SCALE - dist, 0, 1) * 255).astype(np.uint8)
            meta[who][name] = {"size": [body.shape[1], body.shape[0]], "a": [(a[0] + ox) * SCALE - l, (a[1] + oy) * SCALE - t],
                               "b": [(b[0] + ox) * SCALE - l, (b[1] + oy) * SCALE - t]}
            layers += [(name, "fill", body), (name, "ink", ink)]
        W = 1600; x = y = row = 0; spots = []
        for name, kind, im in sorted(layers, key=lambda v: -v[2].shape[0]):
            h, w = im.shape[:2]
            if x + w > W: x, y, row = 0, y + row + 6, 0
            meta[who][name][kind] = [x, y]; spots.append((im, x, y)); x += w + 6; row = max(row, h)
        atlas = np.zeros((y + row, W, 4), np.uint8)
        for im, x, y in spots:
            atlas[y:y + im.shape[0], x:x + im.shape[1]] = im
        Image.fromarray(atlas).save(OUT + who + "_parts.png", optimize=True)
        for limb in ("upper", "fore"):
            meta[who]["far_" + limb] = meta[who]["near_" + limb]
    old = {"blade": "olive-rattan-blade-a", "spear": "rust-sand-spear-a"}
    text = open("art/sprites/unified/roster/atlas.js").read()
    frames = {who: json.JSONDecoder().raw_decode(text, text.index(f'"{f}":') + len(f) + 3)[0]["frames"] for who, f in old.items()}
    json.dump({"parts": meta, "original_frames": frames}, open(OUT + "parts.json", "w"), indent=1, default=float)

main()
