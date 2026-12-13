"""Element icons (vault W-050): one detailed 2D icon per Element, professional but somewhat cartoonish.
(Owner 2026-12-12: not built in Blender - the 3D emblems looked too blocky.)

Each icon is hand-drawn vector art (SVG), layered like a game ability icon:
  badge   dark outline ring, bevelled metal rim in the Element's colour with rivets, a dark inner disc with a
          soft radial glow, faint rays, an inner ring and a glossy highlight
  symbol  the Element's picture in its own colours: a base gradient, a shade, highlights, a thick dark
          outline and a drop shadow, plus small accents (sparks, embers, bubbles...)
Rendered with resvg (pip install resvg-py) to Tools/Emblems/icons/<Element>.png (512 x 512, transparent) and
a review sheet icons/_sheet.png. The SVG sources are written next to them.

Run:  python Tools/Emblems/make_icons.py            (all)
      python Tools/Emblems/make_icons.py Fire Frost (only those)
"""
import colorsys
import io
import math
import pathlib
import sys

import resvg_py
from PIL import Image

OUT = pathlib.Path(__file__).resolve().parent / "icons"
SIZE = 512

# Element colours (match src/shared/Pieces.luau)
COLORS = {
    "Strike": "#ffb03b", "Push": "#7f8cff", "Wind": "#8fe8b8", "Fire": "#ff6a2b", "Frost": "#7fdcff",
    "Earth": "#c08a4a", "Water": "#3d8bff", "Orb": "#5d6bff", "Wall": "#b4bac6", "Hook": "#d4a35a",
    "Lightning": "#ffd84a", "Beam": "#4ff0ff", "Dash": "#3fb950", "Rain": "#5aa9e6", "Shadow": "#8b6ad8",
    "Light": "#fff3b8",
}
INK = "#1b1530"  # outline colour
O = f'stroke="{INK}" stroke-width="14" stroke-linejoin="round" stroke-linecap="round" paint-order="stroke"'
O2 = f'stroke="{INK}" stroke-width="9" stroke-linejoin="round" stroke-linecap="round" paint-order="stroke"'


# ----- colour helpers -----

def rgb(h):
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def hexc(c):
    return "#" + "".join(f"{max(0, min(255, round(x * 255))):02x}" for x in c)


def shade(h, light=0.0, sat=1.0):
    """light > 0 towards white, < 0 towards black (HLS lightness), sat multiplies saturation."""
    r, g, b = rgb(h)
    hh, ll, ss = colorsys.rgb_to_hls(r, g, b)
    ll = ll + (1 - ll) * light if light > 0 else ll * (1 + light)
    return hexc(colorsys.hls_to_rgb(hh, ll, min(1, ss * sat)))


def lin(gid, stops, x1=0, y1=0, x2=0, y2=1):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"{f" stop-opacity={chr(34)}{a}{chr(34)}" if a is not None else ""}/>'
                for o, c, *rest in stops for a in [rest[0] if rest else None])
    return f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>'


def rad(gid, stops, cx=0.5, cy=0.5, r=0.5, fx=None, fy=None):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"{f" stop-opacity={chr(34)}{a}{chr(34)}" if a is not None else ""}/>'
                for o, c, *rest in stops for a in [rest[0] if rest else None])
    f = f' fx="{fx}" fy="{fy}"' if fx is not None else ""
    return f'<radialGradient id="{gid}" cx="{cx}" cy="{cy}" r="{r}"{f}>{s}</radialGradient>'


def sparkle(x, y, s, color="#ffffff", op=0.95):
    """A four-pointed twinkle."""
    return (f'<path d="M{x},{y - s} Q{x + s * 0.18},{y - s * 0.18} {x + s},{y} Q{x + s * 0.18},{y + s * 0.18} {x},{y + s} '
            f'Q{x - s * 0.18},{y + s * 0.18} {x - s},{y} Q{x - s * 0.18},{y - s * 0.18} {x},{y - s} Z" fill="{color}" '
            f'opacity="{op}"/>')


def rotate_pts(pts, ang, cx=256, cy=256):
    c, s = math.cos(ang), math.sin(ang)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


def ptstr(pts):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)


# ----- badge -----

def badge(c):
    rim_hi, rim_lo = shade(c, 0.45), shade(c, -0.45)
    disc_in, disc_out = shade(c, -0.2, 1.1), shade(c, -0.72, 1.1)
    defs = (
        lin("rim", [(0, rim_hi), (0.5, c), (1, rim_lo)], 0.2, 0, 0.8, 1)
        + lin("rimIn", [(0, shade(c, -0.6)), (1, shade(c, 0.25))], 0.2, 0, 0.8, 1)
        + rad("disc", [(0, disc_in), (0.75, disc_out), (1, shade(c, -0.82))], 0.5, 0.42, 0.62)
        + lin("gloss", [(0, "#ffffff", 0.32), (1, "#ffffff", 0)], 0, 0, 0, 1)
        + '<filter id="drop" x="-20%" y="-20%" width="140%" height="150%">'
          '<feDropShadow dx="0" dy="10" stdDeviation="7" flood-color="#000000" flood-opacity="0.5"/></filter>'
        + '<filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="14"/></filter>'
        + '<filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="4"/></filter>'
        + '<clipPath id="discClip"><circle cx="256" cy="256" r="196"/></clipPath>'
    )
    rays = "".join(
        f'<polygon points="{ptstr(rotate_pts([(256, 256), (246, 40), (266, 40)], i * math.pi / 8))}" '
        f'fill="{shade(c, 0.3)}" opacity="0.07"/>' for i in range(16))
    rivets = "".join(
        f'<circle cx="{256 + 222 * math.cos(a):.1f}" cy="{256 + 222 * math.sin(a):.1f}" r="7" fill="{shade(c, 0.55)}" '
        f'stroke="{shade(c, -0.55)}" stroke-width="3"/>'
        for a in [math.radians(-90 + i * 45) for i in range(8)])
    body = (
        f'<circle cx="256" cy="262" r="246" fill="#000000" opacity="0.35" filter="url(#soft)"/>'
        f'<circle cx="256" cy="256" r="244" fill="{INK}"/>'
        f'<circle cx="256" cy="256" r="236" fill="url(#rim)"/>'
        f'<circle cx="256" cy="256" r="236" fill="none" stroke="#ffffff" stroke-opacity="0.35" stroke-width="3"/>'
        + rivets +
        f'<circle cx="256" cy="256" r="206" fill="url(#rimIn)"/>'
        f'<circle cx="256" cy="256" r="198" fill="{INK}"/>'
        f'<circle cx="256" cy="256" r="196" fill="url(#disc)"/>'
        f'<g clip-path="url(#discClip)">{rays}'
        f'<circle cx="256" cy="256" r="176" fill="none" stroke="{shade(c, 0.2)}" stroke-opacity="0.22" '
        f'stroke-width="3" stroke-dasharray="4 10"/>'
        f'<circle cx="256" cy="256" r="150" fill="{c}" opacity="0.16" filter="url(#glow)"/></g>'
    )
    gloss = ('<g clip-path="url(#discClip)"><ellipse cx="236" cy="128" rx="170" ry="92" fill="url(#gloss)"/></g>'
             '<path d="M70,200 A196,196 0 0 1 200,70" fill="none" stroke="#ffffff" stroke-opacity="0.45" '
             'stroke-width="6" stroke-linecap="round"/>')
    return defs, body, gloss


# ----- the 16 symbols: each returns (defs, svg) drawn inside roughly 120..392 -----

def s_strike():
    skin = lin("skin", [(0, "#fff4e0"), (1, "#f0c48a")])
    cuff = lin("cuff", [(0, "#6a5cff"), (1, "#2c2380")])
    burst = rad("burst", [(0, "#fff6c0"), (0.6, "#ffb03b"), (1, "#ff7a1a", 0)])
    star = []
    for i in range(24):
        r = 168 if i % 2 == 0 else 112
        a = i * math.pi / 12 - math.pi / 2
        star.append((256 + r * math.cos(a), 236 + r * math.sin(a)))
    fingers = ""
    for i, x in enumerate((166, 212, 258, 304)):
        h = 100 if i in (1, 2) else 90
        y = 132 if i in (1, 2) else 142
        fingers += (f'<rect x="{x}" y="{y}" width="46" height="{h}" rx="23" fill="url(#skin)" {O}/>'
                    f'<rect x="{x + 9}" y="{y + 10}" width="14" height="{h - 44}" rx="7" fill="#ffffff" opacity="0.7"/>'
                    f'<path d="M{x + 8},{y + h - 30} Q{x + 23},{y + h - 20} {x + 38},{y + h - 30}" fill="none" '
                    f'stroke="#c98d55" stroke-width="5" stroke-linecap="round"/>')
    svg = (
        f'<polygon points="{ptstr(star)}" fill="url(#burst)" opacity="0.9"/>'
        + "".join(f'<path d="M{x1},{y1} L{x2},{y2}" stroke="#fff1b0" stroke-width="7" stroke-linecap="round" '
                  f'opacity="0.85"/>' for x1, y1, x2, y2 in ((96, 150, 136, 172), (92, 236, 136, 236),
                                                          (416, 150, 376, 172), (420, 236, 376, 236)))
        + f'<g filter="url(#drop)">'
        f'<rect x="186" y="318" width="140" height="66" rx="18" fill="url(#cuff)" {O}/>'
        f'<rect x="186" y="318" width="140" height="16" rx="8" fill="#ffd36b" {O2}/>'
        f'<path d="M156,206 C156,186 180,176 200,180 L340,180 C364,180 370,200 368,226 L360,300 '
        f'C356,330 330,344 300,344 L216,344 C184,344 164,328 160,300 Z" fill="url(#skin)" {O}/>'
        f'<path d="M176,300 C186,326 214,334 250,334" fill="none" stroke="#d9a36a" stroke-width="8" '
        f'stroke-linecap="round" opacity="0.7"/>'
        + fingers +
        f'<path d="M152,246 C150,226 168,214 188,218 L310,236 C332,240 334,270 312,276 L196,282 '
        f'C172,284 154,270 152,246 Z" fill="url(#skin)" {O}/>'
        f'<path d="M178,236 L290,248" stroke="#ffffff" stroke-width="9" stroke-linecap="round" opacity="0.75"/>'
        f'<ellipse cx="300" cy="256" rx="14" ry="10" fill="#f7d7c0" stroke="#c98d55" stroke-width="3"/>'
        f'</g>'
        + sparkle(372, 118, 18) + sparkle(130, 320, 12, "#fff1b0")
    )
    return skin + cuff + burst, svg


def s_push():
    skin = lin("skin", [(0, "#f4f6ff"), (1, "#b8c0f0")])
    wave = lin("wave", [(0, "#c8f4ff"), (1, "#6aa0ff")])
    cuff = lin("cuff", [(0, "#4b56d8"), (1, "#20266e")])
    rings = "".join(
        f'<circle cx="256" cy="236" r="{r}" fill="none" stroke="url(#wave)" stroke-width="{w}" opacity="{o}" '
        f'stroke-dasharray="{d}"/>' for r, w, o, d in ((176, 10, 0.45, "60 26"), (150, 14, 0.7, "90 30"),
                                                       (126, 8, 0.9, "400 0")))
    fingers = ""
    for x, y, h in ((186, 120, 120), (224, 98, 142), (262, 104, 136), (300, 128, 112)):
        fingers += (f'<rect x="{x}" y="{y}" width="34" height="{h}" rx="17" fill="url(#skin)" {O}/>'
                    f'<rect x="{x + 7}" y="{y + 10}" width="9" height="{h - 50}" rx="4.5" fill="#ffffff" opacity="0.8"/>'
                    f'<path d="M{x + 7},{y + h * 0.45} L{x + 27},{y + h * 0.45}" stroke="#9aa3d8" stroke-width="4" '
                    f'stroke-linecap="round"/>')
    svg = (
        rings
        + "".join(sparkle(256 + 170 * math.cos(a), 236 + 170 * math.sin(a), 10, "#dff6ff")
                  for a in (0.3, 1.4, 2.6, 3.7, 5.0))
        + f'<g filter="url(#drop)">'
        f'<rect x="192" y="332" width="128" height="56" rx="16" fill="url(#cuff)" {O}/>'
        f'<rect x="192" y="332" width="128" height="14" rx="7" fill="#9fdcff" {O2}/>'
        + fingers +
        f'<path d="M178,232 L338,232 C346,262 344,300 330,320 C316,340 290,346 256,346 C220,346 196,340 184,320 '
        f'C170,298 170,262 178,232 Z" fill="url(#skin)" {O}/>'
        f'<path d="M150,252 C138,236 150,214 168,222 L206,262 L196,300 Z" fill="url(#skin)" {O}/>'
        f'<path d="M212,268 C232,290 268,296 300,282" fill="none" stroke="#9aa3d8" stroke-width="5" '
        f'stroke-linecap="round"/>'
        f'<path d="M226,306 C246,316 276,316 296,306" fill="none" stroke="#9aa3d8" stroke-width="5" '
        f'stroke-linecap="round"/>'
        f'<circle cx="256" cy="280" r="34" fill="#bff0ff" opacity="0.35" filter="url(#soft)"/>'
        f'</g>'
    )
    return skin + wave + cuff, svg


def s_wind():
    g = lin("gust", [(0, "#ffffff"), (1, "#bdf5dc")], 0, 0, 1, 0)
    leaf = lin("leaf", [(0, "#a6e86a"), (1, "#3f9c3a")])
    paths = [
        ("M104,196 C190,196 262,198 304,178 C338,162 340,120 306,116 C278,113 270,144 292,150", 30),
        ("M120,262 C220,264 306,266 352,244 C392,224 390,180 352,180 C322,180 316,214 340,220", 34),
        ("M110,326 C190,326 252,328 290,350 C320,368 312,404 282,400 C258,396 262,370 282,370", 28),
    ]
    svg = '<g filter="url(#drop)">'
    for d, w in paths:
        svg += (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 14}" stroke-linecap="round"/>'
                f'<path d="{d}" fill="none" stroke="url(#gust)" stroke-width="{w}" stroke-linecap="round"/>'
                f'<path d="{d}" fill="none" stroke="#ffffff" stroke-width="{w * 0.28:.0f}" stroke-linecap="round" '
                f'opacity="0.9" transform="translate(0,-6)" stroke-dasharray="80 40"/>')
    svg += (f'<g transform="translate(380,318) rotate(-35)"><path d="M0,-30 C26,-18 26,18 0,34 C-26,18 -26,-18 0,-30 Z" '
            f'fill="url(#leaf)" {O2}/><path d="M0,-24 L0,30" stroke="#2c6e2a" stroke-width="4"/>'
            f'<path d="M0,-4 L12,-14 M0,10 L-12,0" stroke="#2c6e2a" stroke-width="3"/></g></g>')
    svg += "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#e6fff4" opacity="0.8"/>'
                   for x, y, r in ((150, 160, 6), (176, 226, 4), (412, 270, 5), (160, 372, 5), (216, 294, 3)))
    return g + leaf, svg


def s_fire():
    defs = (lin("f1", [(0, "#ffcf4a"), (1, "#e2261c")]) + lin("f2", [(0, "#fff07a"), (1, "#ff8a1e")])
            + lin("f3", [(0, "#ffffff"), (1, "#ffe066")]))
    outer = ("M256,92 C270,140 318,150 338,198 C348,176 346,160 340,146 C384,186 398,246 380,294 "
             "C362,346 312,382 256,382 C196,382 146,346 132,290 C120,244 136,204 162,180 C162,212 174,230 190,236 "
             "C180,196 196,150 230,128 C226,160 236,178 252,186 C246,150 248,118 256,92 Z")
    mid = ("M258,170 C272,206 312,224 320,268 C328,316 296,354 256,354 C214,354 186,322 190,282 "
           "C194,252 210,236 222,226 C222,250 232,262 244,266 C238,232 244,196 258,170 Z")
    core = ("M256,244 C268,268 292,282 290,312 C288,336 272,346 256,346 C238,346 222,334 222,312 "
            "C222,290 240,276 246,262 C248,274 252,278 256,280 C254,268 252,256 256,244 Z")
    svg = (
        '<circle cx="256" cy="270" r="130" fill="#ff7a1a" opacity="0.35" filter="url(#glow)"/>'
        f'<g filter="url(#drop)"><path d="{outer}" fill="url(#f1)" {O}/>'
        f'<path d="{mid}" fill="url(#f2)"/>'
        f'<path d="{core}" fill="url(#f3)"/>'
        f'<path d="M206,170 C196,200 196,232 214,262" fill="none" stroke="#ffe08a" stroke-width="9" '
        f'stroke-linecap="round" opacity="0.8"/></g>'
        + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#ffd24a" stroke="#ff7a1a" stroke-width="3"/>'
                  for x, y, r in ((346, 112, 9), (164, 128, 7), (378, 160, 5), (128, 196, 5), (300, 96, 5)))
    )
    return defs, svg


def s_frost():
    defs = lin("ice", [(0, "#ffffff"), (1, "#8fdcff")]) + lin("iceD", [(0, "#bff0ff"), (1, "#3aa6e0")])
    arm = ('<polygon points="256,256 246,150 256,96 266,150" fill="url(#ice)" {O}/>'
           '<polygon points="256,256 256,96 266,150" fill="url(#iceD)" opacity="0.85"/>'
           '<polygon points="252,178 216,148 206,154 246,190" fill="url(#ice)" {O2}/>'
           '<polygon points="260,178 296,148 306,154 266,190" fill="url(#iceD)" {O2}/>'
           '<polygon points="253,132 230,114 224,120 250,142" fill="url(#ice)" {O2}/>'
           '<polygon points="259,132 282,114 288,120 262,142" fill="url(#iceD)" {O2}/>').format(O=O, O2=O2)
    svg = ('<circle cx="256" cy="256" r="150" fill="#9fe8ff" opacity="0.3" filter="url(#glow)"/>'
           '<g filter="url(#drop)">'
           + "".join(f'<g transform="rotate({i * 60} 256 256)">{arm}</g>' for i in range(6))
           + f'<polygon points="{ptstr([(256 + 40 * math.cos(a), 256 + 40 * math.sin(a)) for a in [i * math.pi / 3 + math.pi / 6 for i in range(6)]])}" '
             f'fill="url(#iceD)" {O}/>'
           + f'<polygon points="{ptstr([(256 + 22 * math.cos(a), 256 + 22 * math.sin(a)) for a in [i * math.pi / 3 + math.pi / 6 for i in range(6)]])}" '
             f'fill="#ffffff" opacity="0.9"/></g>'
           + sparkle(372, 132, 16) + sparkle(140, 372, 12) + sparkle(390, 360, 9))
    return defs, svg


def s_earth():
    defs = (lin("rockL", [(0, "#d9a868"), (1, "#9a6a36")]) + lin("rockD", [(0, "#8a5a2c"), (1, "#5a3818")])
            + lin("grass", [(0, "#9be86a"), (1, "#3f9c3a")]))
    svg = (
        '<g filter="url(#drop)">'
        f'<polygon points="118,352 210,150 290,352" fill="url(#rockL)" {O}/>'
        '<polygon points="210,150 290,352 236,352 224,240" fill="url(#rockD)"/>'
        f'<polygon points="214,352 306,184 394,352" fill="url(#rockL)" {O}/>'
        '<polygon points="306,184 394,352 340,352 318,262" fill="url(#rockD)"/>'
        f'<path d="M184,210 L210,150 L238,212 L226,204 L214,222 L204,202 L194,216 Z" fill="url(#grass)" {O2}/>'
        f'<path d="M284,236 L306,184 L330,238 L318,230 L306,246 L296,228 Z" fill="url(#grass)" {O2}/>'
        '<path d="M180,280 L196,300 L188,322" fill="none" stroke="#5a3818" stroke-width="5" stroke-linecap="round"/>'
        '<path d="M354,286 L340,306 L350,326" fill="none" stroke="#5a3818" stroke-width="5" stroke-linecap="round"/>'
        f'<rect x="104" y="342" width="304" height="34" rx="14" fill="url(#grass)" {O}/>'
        '<rect x="118" y="346" width="200" height="8" rx="4" fill="#d6ffb0" opacity="0.7"/>'
        f'<polygon points="146,372 166,346 194,352 200,378" fill="url(#rockL)" {O2}/>'
        f'<polygon points="330,376 342,352 372,354 380,378" fill="url(#rockD)" {O2}/></g>'
        f'<polygon points="372,132 392,118 404,138 384,150" fill="url(#rockL)" {O2}/>'
        f'<polygon points="124,166 138,150 152,166 136,178" fill="url(#rockD)" {O2}/>'
    )
    return defs, svg


def s_water():
    defs = (lin("waterG", [(0, "#d8f6ff"), (0.45, "#5ab4ff"), (1, "#1a52c8")])
            + lin("wave", [(0, "#8fe2ff"), (1, "#2a7ae0")]))
    drop = ("M256,92 C292,150 352,206 352,276 C352,334 308,378 256,378 C204,378 160,334 160,276 "
            "C160,206 220,150 256,92 Z")
    svg = (
        '<circle cx="256" cy="270" r="140" fill="#5ab4ff" opacity="0.3" filter="url(#glow)"/>'
        f'<g filter="url(#drop)"><path d="{drop}" fill="url(#waterG)" {O}/>'
        '<clipPath id="dc"><path d="' + drop + '"/></clipPath>'
        '<g clip-path="url(#dc)"><path d="M150,300 C190,280 222,320 258,300 C294,280 322,316 362,296 L362,390 L150,390 Z" '
        'fill="url(#wave)" opacity="0.9"/>'
        '<path d="M150,300 C190,280 222,320 258,300 C294,280 322,316 362,296" fill="none" stroke="#e6fbff" '
        'stroke-width="7" stroke-linecap="round"/></g>'
        '<path d="M210,180 C196,206 186,230 186,262" fill="none" stroke="#ffffff" stroke-width="14" '
        'stroke-linecap="round" opacity="0.85"/>'
        '<circle cx="192" cy="292" r="9" fill="#ffffff" opacity="0.85"/></g>'
        + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#bfeaff" fill-opacity="0.35" stroke="#e6fbff" '
                  f'stroke-width="4"/>' for x, y, r in ((374, 170, 14), (392, 222, 8), (134, 190, 10), (120, 300, 7)))
    )
    return defs, svg


def s_orb():
    defs = (rad("orb", [(0, "#ffffff"), (0.35, "#b9a8ff"), (0.8, "#4a3ad0"), (1, "#22186e")], 0.42, 0.38, 0.62)
            + lin("ring", [(0, "#ffe9a8"), (1, "#d49a2a")], 0, 0, 1, 0))
    svg = (
        '<circle cx="256" cy="256" r="150" fill="#7a6aff" opacity="0.4" filter="url(#glow)"/>'
        '<g filter="url(#drop)">'
        f'<path d="M118,268 A142,48 -18 0 1 394,244" fill="none" stroke="{INK}" stroke-width="30" stroke-linecap="round"/>'
        '<path d="M118,268 A142,48 -18 0 1 394,244" fill="none" stroke="url(#ring)" stroke-width="16" '
        'stroke-linecap="round"/>'
        f'<circle cx="256" cy="256" r="104" fill="url(#orb)" {O}/>'
        '<path d="M196,238 C214,196 270,190 296,220 C318,246 300,286 266,286 C238,286 230,258 252,250" fill="none" '
        'stroke="#e8e0ff" stroke-width="9" stroke-linecap="round" opacity="0.75"/>'
        '<path d="M300,300 C280,322 238,326 214,306" fill="none" stroke="#a090ff" stroke-width="6" '
        'stroke-linecap="round" opacity="0.7"/>'
        '<ellipse cx="222" cy="206" rx="26" ry="16" fill="#ffffff" opacity="0.85" transform="rotate(-30 222 206)"/>'
        f'<path d="M394,244 A142,48 -18 0 1 118,268" fill="none" stroke="{INK}" stroke-width="30" stroke-linecap="round"/>'
        '<path d="M394,244 A142,48 -18 0 1 118,268" fill="none" stroke="url(#ring)" stroke-width="16" '
        'stroke-linecap="round"/>'
        '<path d="M150,286 A142,48 -18 0 0 300,302" fill="none" stroke="#fff6d0" stroke-width="5" '
        'stroke-linecap="round" opacity="0.8"/>'
        f'<circle cx="372" cy="292" r="16" fill="url(#ring)" {O2}/></g>'
        + sparkle(150, 150, 16) + sparkle(372, 150, 11, "#e0d8ff") + sparkle(160, 370, 9)
    )
    return defs, svg


def s_wall():
    defs = lin("stone", [(0, "#eef0f4"), (1, "#9aa0ae")]) + lin("stoneD", [(0, "#c4c9d4"), (1, "#7a8090")])
    stones = ""
    rows = [(140, [(126, 76), (210, 92), (310, 76)]), (204, [(126, 52), (186, 90), (284, 102)]),
            (268, [(126, 86), (220, 82), (310, 76)]), (332, [(126, 60), (194, 104), (306, 80)])]
    k = 0
    for y, cells in rows:
        for x, w in cells:
            g = "stone" if k % 3 else "stoneD"
            stones += (f'<rect x="{x}" y="{y}" width="{w}" height="56" rx="10" fill="url(#{g})" {O2}/>'
                       f'<rect x="{x + 8}" y="{y + 6}" width="{w - 22}" height="8" rx="4" fill="#ffffff" opacity="0.7"/>')
            k += 1
    merlons = "".join(f'<rect x="{x}" y="100" width="46" height="46" rx="8" fill="url(#stone)" {O2}/>'
                      f'<rect x="{x + 7}" y="106" width="30" height="7" rx="3.5" fill="#ffffff" opacity="0.7"/>'
                      for x in (122, 196, 270, 344))
    svg = (f'<g filter="url(#drop)"><rect x="118" y="134" width="276" height="262" rx="14" fill="#5a606e" {O}/>'
           + merlons + stones +
           '<path d="M246,214 L258,236 L250,252 L262,272" fill="none" stroke="#4a4f5c" stroke-width="5" '
           'stroke-linecap="round"/>'
           '<path d="M150,330 C160,318 176,322 182,332" fill="#6fcf5a" stroke="#2f7a2a" stroke-width="3"/>'
           '<path d="M340,268 C348,258 362,260 366,270" fill="#6fcf5a" stroke="#2f7a2a" stroke-width="3"/></g>')
    return defs, svg


def s_hook():
    defs = (lin("steel", [(0, "#ffffff"), (0.5, "#c3cad8"), (1, "#6a7488")], 0, 0, 1, 1)
            + lin("rope", [(0, "#f0d08a"), (1, "#a8742e")]))
    prong = ('<path d="M256,300 C256,340 300,360 330,330 C344,316 346,296 338,282" fill="none" stroke="{ink}" '
             'stroke-width="40" stroke-linecap="round"/>'
             '<path d="M256,300 C256,340 300,360 330,330 C344,316 346,296 338,282" fill="none" stroke="url(#steel)" '
             'stroke-width="24" stroke-linecap="round"/>'
             '<polygon points="320,292 352,250 362,300" fill="url(#steel)" {O2}/>').format(ink=INK, O2=O2)
    svg = (
        '<g filter="url(#drop)">'
        '<path d="M256,150 C230,120 180,128 160,104 C150,92 156,80 168,84" fill="none" stroke="#5a3a14" '
        'stroke-width="22" stroke-linecap="round"/>'
        '<path d="M256,150 C230,120 180,128 160,104 C150,92 156,80 168,84" fill="none" stroke="url(#rope)" '
        'stroke-width="12" stroke-linecap="round" stroke-dasharray="10 6"/>'
        f'<circle cx="256" cy="154" r="24" fill="none" stroke="{INK}" stroke-width="30"/>'
        '<circle cx="256" cy="154" r="24" fill="none" stroke="url(#steel)" stroke-width="16"/>'
        f'<rect x="240" y="172" width="32" height="140" rx="14" fill="url(#steel)" {O}/>'
        '<rect x="247" y="180" width="8" height="118" rx="4" fill="#ffffff" opacity="0.85"/>'
        + prong
        + f'<g transform="translate(512,0) scale(-1,1)">{prong}</g>'
        + '<path d="M256,300 L256,352" stroke="' + INK + '" stroke-width="38" stroke-linecap="round"/>'
        '<path d="M256,300 L256,352" stroke="url(#steel)" stroke-width="22" stroke-linecap="round"/>'
        f'<polygon points="236,346 256,388 276,346" fill="url(#steel)" {O2}/>'
        f'<rect x="230" y="210" width="52" height="22" rx="8" fill="url(#rope)" {O2}/></g>'
        + sparkle(330, 196, 12) + sparkle(178, 250, 9)
    )
    return defs, svg


def s_lightning():
    defs = lin("bolt", [(0, "#ffffff"), (0.4, "#fff07a"), (1, "#ffae1a")], 0, 0, 0.6, 1)
    bolt = "M286,88 L168,270 L246,270 L208,420 L352,218 L270,218 L318,88 Z"
    svg = (
        '<path d="' + bolt + '" fill="#ffe14a" opacity="0.55" filter="url(#glow)"/>'
        f'<g filter="url(#drop)"><path d="{bolt}" fill="url(#bolt)" {O}/>'
        '<path d="M290,104 L200,256" stroke="#ffffff" stroke-width="10" stroke-linecap="round" opacity="0.9"/>'
        '<path d="M270,218 L340,218" stroke="#e08a10" stroke-width="6" stroke-linecap="round" opacity="0.7"/></g>'
        '<path d="M150,170 L176,188 L160,200 L186,220" fill="none" stroke="#fff6b0" stroke-width="6" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M368,280 L346,300 L362,310 L338,334" fill="none" stroke="#fff6b0" stroke-width="6" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
        + sparkle(362, 130, 16, "#fffbe0") + sparkle(146, 330, 11, "#fffbe0")
    )
    return defs, svg


def s_beam():
    defs = (lin("beam", [(0, "#4ff0ff", 0.0), (0.12, "#4ff0ff"), (1, "#1a9cff")], 0, 0, 1, 0)
            + lin("core", [(0, "#ffffff"), (1, "#c9fbff")], 0, 0, 1, 0)
            + rad("src", [(0, "#ffffff"), (0.5, "#9ff8ff"), (1, "#1aa0e0")]))
    circle = "".join(
        f'<rect x="{150 + 66 * math.cos(a) - 4:.1f}" y="{256 + 66 * math.sin(a) - 9:.1f}" width="8" height="18" '
        f'rx="2" fill="#bffaff" transform="rotate({math.degrees(a) + 90:.0f} {150 + 66 * math.cos(a):.1f} '
        f'{256 + 66 * math.sin(a):.1f})"/>' for a in [i * math.pi / 6 for i in range(12)])
    svg = (
        '<rect x="160" y="216" width="250" height="80" rx="40" fill="#4ff0ff" opacity="0.45" filter="url(#glow)"/>'
        '<g filter="url(#drop)">'
        f'<path d="M170,220 L404,232 C418,240 418,272 404,280 L170,292 Z" fill="url(#beam)" {O}/>'
        '<path d="M170,244 L408,250 L408,262 L170,268 Z" fill="url(#core)"/>'
        + "".join(f'<ellipse cx="{x}" cy="256" rx="12" ry="{r}" fill="none" stroke="#dffcff" stroke-width="5" '
                  f'opacity="0.8"/>' for x, r in ((250, 52), (310, 46), (366, 40)))
        + f'<circle cx="150" cy="256" r="82" fill="none" stroke="{INK}" stroke-width="22"/>'
        '<circle cx="150" cy="256" r="82" fill="none" stroke="#7ff4ff" stroke-width="10"/>'
        + circle +
        f'<circle cx="150" cy="256" r="48" fill="url(#src)" {O}/>'
        '<circle cx="136" cy="240" r="12" fill="#ffffff" opacity="0.9"/></g>'
        + sparkle(330, 170, 13, "#e6feff") + sparkle(360, 344, 10, "#e6feff")
    )
    return defs, svg


def s_dash():
    defs = (lin("boot", [(0, "#ffe08a"), (1, "#c27a1a")]) + lin("wing", [(0, "#ffffff"), (1, "#c8e6ff")])
            + lin("sole", [(0, "#7a4a1a"), (1, "#3e2408")]))
    feathers = "".join(
        f'<path d="M{x},{y} C{x - 60},{y - 18} {x - 96},{y - 4} {x - 110},{y + 6} C{x - 80},{y + 18} {x - 40},{y + 22} '
        f'{x},{y + 18} Z" fill="url(#wing)" {O2}/>' for x, y in ((214, 150), (214, 182), (214, 214)))
    svg = (
        "".join(f'<path d="M{x1},{y} L{x2},{y}" stroke="#bff5c8" stroke-width="{w}" stroke-linecap="round" '
                f'opacity="0.85"/>' for x1, x2, y, w in ((96, 160, 270, 10), (84, 150, 306, 12), (106, 166, 342, 9)))
        + '<g filter="url(#drop)">' + feathers +
        f'<path d="M206,132 L290,132 L296,262 C340,268 380,286 386,318 L388,340 L184,340 L186,300 '
        f'C192,280 204,266 206,246 Z" fill="url(#boot)" {O}/>'
        f'<rect x="196" y="120" width="110" height="34" rx="12" fill="#6a4ac8" {O2}/>'
        '<rect x="204" y="124" width="70" height="8" rx="4" fill="#b9a8ff" opacity="0.9"/>'
        + "".join(f'<path d="M{226 + i * 0},{180 + i * 26} L274,{188 + i * 26}" stroke="#8a4a10" stroke-width="6" '
                  f'stroke-linecap="round"/>' for i in range(3))
        + f'<rect x="176" y="336" width="218" height="34" rx="12" fill="url(#sole)" {O}/>'
        '<path d="M300,276 C330,280 360,292 370,314" fill="none" stroke="#fff4c8" stroke-width="8" '
        'stroke-linecap="round" opacity="0.8"/>'
        '<rect x="214" y="160" width="10" height="90" rx="5" fill="#fff4c8" opacity="0.8"/></g>'
        + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#d9f7c8" opacity="0.7"/>'
                  for x, y, r in ((150, 380, 12), (122, 366, 9), (176, 392, 7)))
        + sparkle(380, 150, 14)
    )
    return defs, svg


def s_rain():
    defs = (lin("cloud", [(0, "#ffffff"), (1, "#b6c6dc")]) + lin("cloudD", [(0, "#9aaec8"), (1, "#6a7e9c")])
            + lin("dropG", [(0, "#d8f6ff"), (1, "#2a7ae0")]))
    puffs = [(186, 210, 56), (250, 172, 72), (320, 200, 58), (360, 238, 40), (150, 248, 40)]
    cloud_shape = "".join(f'<circle cx="{x}" cy="{y}" r="{r}"/>' for x, y, r in puffs) + \
        '<rect x="150" y="218" width="212" height="70" rx="35"/>'
    drops = ""
    for x, y, s in ((186, 322, 1.0), (250, 344, 1.15), (318, 318, 0.95), (214, 392, 0.7), (290, 398, 0.75)):
        drops += (f'<path transform="translate({x},{y}) scale({s})" d="M0,-30 C10,-12 20,0 20,12 C20,24 11,32 0,32 '
                  f'C-11,32 -20,24 -20,12 C-20,0 -10,-12 0,-30 Z" fill="url(#dropG)" {O2}/>'
                  f'<ellipse cx="{x - 6 * s:.1f}" cy="{y + 4 * s:.1f}" rx="{4 * s:.1f}" ry="{8 * s:.1f}" fill="#ffffff" '
                  f'opacity="0.85"/>')
    svg = (
        '<g filter="url(#drop)">'
        f'<g fill="{INK}" stroke="{INK}" stroke-width="16">{cloud_shape}</g>'
        f'<g fill="url(#cloudD)">{cloud_shape}</g>'
        f'<g fill="url(#cloud)" transform="translate(0,-10)" clip-path="url(#cc)">{cloud_shape}</g>'
        '<clipPath id="cc"><rect x="100" y="80" width="312" height="190"/></clipPath>'
        '<ellipse cx="236" cy="150" rx="40" ry="18" fill="#ffffff" opacity="0.9"/>'
        + drops + '</g>'
        + sparkle(392, 150, 12, "#e6f4ff")
    )
    return defs, svg


def s_shadow():
    defs = (lin("moon", [(0, "#f4eeff"), (1, "#b6a2f0")]) + lin("smoke", [(0, "#4a2f8a"), (1, "#1a0f38")])
            + rad("eye", [(0, "#ffffff"), (0.4, "#e6b8ff"), (1, "#8a4ad8")]))
    moon = "M300,110 C220,110 156,174 156,254 C156,334 220,398 300,398 C240,370 210,316 210,254 C210,192 240,138 300,110 Z"
    svg = (
        '<circle cx="250" cy="256" r="150" fill="#8b6ad8" opacity="0.3" filter="url(#glow)"/>'
        '<g filter="url(#drop)">'
        '<path d="M120,360 C160,330 200,372 240,340 C276,312 300,350 340,330 C370,316 392,330 404,344 '
        'C380,380 330,396 280,392 C220,402 160,392 120,360 Z" fill="url(#smoke)" ' + O + '/>'
        f'<path d="{moon}" fill="url(#moon)" {O}/>'
        '<path d="M186,200 C178,226 176,262 184,290" fill="none" stroke="#ffffff" stroke-width="10" '
        'stroke-linecap="round" opacity="0.8"/>'
        '<circle cx="196" cy="320" r="10" fill="#d8c8ff" opacity="0.7"/><circle cx="182" cy="180" r="6" '
        'fill="#d8c8ff" opacity="0.7"/>'
        + "".join(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 12}" stroke-linecap="round"/>'
                  f'<path d="{d}" fill="none" stroke="#6c4cc4" stroke-width="{w}" stroke-linecap="round"/>'
                  f'<path d="{d}" fill="none" stroke="#c8b0ff" stroke-width="4" stroke-linecap="round" opacity="0.6"/>'
                  for d, w in (("M250,300 C300,300 330,270 330,236 C330,206 302,196 288,214 C278,228 292,244 306,236", 16),
                               ("M256,226 C290,200 318,160 304,132 C296,116 274,120 276,138", 12)))
        + '<ellipse cx="300" cy="356" rx="12" ry="8" fill="url(#eye)"/><ellipse cx="332" cy="352" rx="12" ry="8" fill="url(#eye)"/>'
        '<circle cx="300" cy="356" r="20" fill="#f0c8ff" opacity="0.6" filter="url(#soft)"/>'
        '<circle cx="330" cy="352" r="20" fill="#f0c8ff" opacity="0.6" filter="url(#soft)"/>'
        '</g>'
        + sparkle(352, 140, 14, "#efe6ff") + sparkle(380, 236, 9, "#efe6ff") + sparkle(320, 250, 7, "#efe6ff")
    )
    return defs, svg


def s_light():
    defs = (rad("sun", [(0, "#ffffff"), (0.45, "#fff2a0"), (1, "#ffb21a")], 0.42, 0.38, 0.65)
            + lin("ray", [(0, "#fff8c8"), (1, "#ffb21a")]))
    rays = ""
    for i in range(12):
        a = i * math.pi / 6
        ln = 168 if i % 2 == 0 else 138
        pts = rotate_pts([(256, 256 - 92), (256 + 24, 256 - 100), (256, 256 - ln), (256 - 24, 256 - 100)], a)
        rays += f'<polygon points="{ptstr(pts)}" fill="url(#ray)" {O2}/>'
    svg = (
        '<circle cx="256" cy="256" r="160" fill="#ffe680" opacity="0.5" filter="url(#glow)"/>'
        f'<g filter="url(#drop)">{rays}'
        f'<circle cx="256" cy="256" r="88" fill="url(#sun)" {O}/>'
        '<circle cx="256" cy="256" r="66" fill="none" stroke="#ffffff" stroke-width="5" opacity="0.6" '
        'stroke-dasharray="10 12"/>'
        '<ellipse cx="228" cy="222" rx="26" ry="16" fill="#ffffff" opacity="0.9" transform="rotate(-30 228 222)"/></g>'
        + sparkle(380, 130, 14) + sparkle(130, 380, 12) + sparkle(392, 372, 9)
    )
    return defs, svg


SYMBOLS = {
    "Strike": s_strike, "Push": s_push, "Wind": s_wind, "Fire": s_fire, "Frost": s_frost, "Earth": s_earth,
    "Water": s_water, "Orb": s_orb, "Wall": s_wall, "Hook": s_hook, "Lightning": s_lightning, "Beam": s_beam,
    "Dash": s_dash, "Rain": s_rain, "Shadow": s_shadow, "Light": s_light,
}


def icon_svg(element):
    bdefs, body, gloss = badge(COLORS[element])
    sdefs, sym = SYMBOLS[element]()
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">'
            f'<defs>{bdefs}{sdefs}</defs>{body}<g clip-path="url(#discClip)">{sym}</g>{gloss}</svg>')


def render(element):
    svg = icon_svg(element)
    (OUT / f"{element}.svg").write_text(svg, encoding="utf-8")
    png = bytes(resvg_py.svg_to_bytes(svg_string=svg, width=SIZE, height=SIZE))
    (OUT / f"{element}.png").write_bytes(png)
    return Image.open(io.BytesIO(png)).convert("RGBA")


def main():
    OUT.mkdir(exist_ok=True)
    names = sys.argv[1:] or list(COLORS)
    imgs = [render(n) for n in names]
    cols, cell = 4, 256
    rows = math.ceil(len(imgs) / cols)
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (30, 32, 44, 255))
    for i, im in enumerate(imgs):
        sheet.alpha_composite(im.resize((cell, cell), Image.LANCZOS), ((i % cols) * cell, (i // cols) * cell))
    sheet.save(OUT / "_sheet.png")
    print("rendered", len(imgs))


main()
