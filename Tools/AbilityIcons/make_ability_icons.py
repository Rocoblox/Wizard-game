"""Ability icons for the 2-Element crafts (owner 2026-12-12): an R15 character doing the ability, in the
ability's own look (a freeze is ice, not fire), like the reference game's ability cards. No Blender.

Each icon: a 512 x 512 rounded card, a background lit in the ability's colours, the R15 body (r15.py) posed for the
move and lit by its effect, and the effect drawn around it. Output: out/<SpellId>.png (+ .svg) and out/_sheet.png.

Run:  python Tools/AbilityIcons/make_ability_icons.py            (all)
      python Tools/AbilityIcons/make_ability_icons.py Freeze      (only those)
"""
import io
import math
import pathlib
import random
import sys

import numpy as np
import resvg_py
from PIL import Image, ImageDraw, ImageFont

import r15
from r15 import INK, Body, Cam, pstr

OUT = pathlib.Path(__file__).resolve().parent / "out"


# ----- shared pieces -----

def card(defs, body, bg=("#1d4a7a", "#0b1026"), glow="#6fd6ff"):
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><defs>'
        f'<radialGradient id="bg" cx="0.5" cy="0.45" r="0.75"><stop offset="0" stop-color="{bg[0]}"/>'
        f'<stop offset="1" stop-color="{bg[1]}"/></radialGradient>'
        '<clipPath id="card"><rect width="512" height="512" rx="40"/></clipPath>'
        '<filter id="blur8" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="8"/></filter>'
        '<filter id="blur20" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="20"/></filter>'
        '<filter id="blur3" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="3"/></filter>'
        '<radialGradient id="vig" cx="0.5" cy="0.5" r="0.72"><stop offset="0.6" stop-color="#000" stop-opacity="0"/>'
        '<stop offset="1" stop-color="#000" stop-opacity="0.55"/></radialGradient>'
        f'{defs}</defs><g clip-path="url(#card)"><rect width="512" height="512" fill="url(#bg)"/>'
        + "".join(f'<polygon points="{256 + 60 * math.cos(a) * 0},{-40} {256 + 700 * math.cos(a)},{560} '
                  f'{256 + 700 * math.cos(a + 0.08)},{560}" fill="{glow}" opacity="0.06"/>'
                  for a in np.linspace(0.3, 2.8, 9))
        + f'{body}<rect width="512" height="512" fill="url(#vig)"/></g>'
        '<rect x="3" y="3" width="506" height="506" rx="38" fill="none" stroke="#ffffff" stroke-opacity="0.18" '
        'stroke-width="3"/></svg>'
    )


def sparkle(x, y, s, color="#ffffff", op=0.95):
    return (f'<path d="M{x},{y - s} Q{x + s * 0.16},{y - s * 0.16} {x + s},{y} Q{x + s * 0.16},{y + s * 0.16} {x},{y + s} '
            f'Q{x - s * 0.16},{y + s * 0.16} {x - s},{y} Q{x - s * 0.16},{y - s * 0.16} {x},{y - s} Z" fill="{color}" '
            f'opacity="{op}"/>')


def snowflake(x, y, s, op=0.9, color="#ffffff"):
    arms = "".join(
        f'<path d="M{x},{y} L{x + s * math.cos(a):.1f},{y + s * math.sin(a):.1f} '
        f'M{x + s * 0.55 * math.cos(a):.1f},{y + s * 0.55 * math.sin(a):.1f} L{x + s * 0.55 * math.cos(a) + s * 0.3 * math.cos(a + 0.8):.1f},{y + s * 0.55 * math.sin(a) + s * 0.3 * math.sin(a + 0.8):.1f} '
        f'M{x + s * 0.55 * math.cos(a):.1f},{y + s * 0.55 * math.sin(a):.1f} L{x + s * 0.55 * math.cos(a) + s * 0.3 * math.cos(a - 0.8):.1f},{y + s * 0.55 * math.sin(a) + s * 0.3 * math.sin(a - 0.8):.1f}"/>'
        for a in [i * math.pi / 3 for i in range(6)])
    return f'<g stroke="{color}" stroke-width="{max(2, s / 6):.1f}" stroke-linecap="round" opacity="{op}">{arms}</g>'


def ground_y(body):
    ys = []
    for f in ("RightFoot", "LeftFoot"):
        for dx in (-0.45, 0.45):
            for dz in (-0.5, 0.6):
                ys.append(body.world(f, (dx, -0.36, dz))[1])
    return min(ys)


def stand(pose, turn=(0, 0, 0), x=0.0, z=0.0, k=1.0, color=r15.SKIN, floor=0.0):
    """A body whose lowest foot rests on y = floor."""
    b = Body(pose, root=(x, 0, z), turn=turn, color=color, scale=k)
    dy = floor - ground_y(b)
    return Body(pose, root=(x, dy, z), turn=turn, color=color, scale=k)


def ring_points(cam, center, r, n=72, y=0.0):
    out = []
    for i in range(n):
        a = i * 2 * math.pi / n
        out.append(cam.screen((center[0] + r * math.cos(a), y, center[1] + r * math.sin(a))))
    return out


def jag(p0, p1, rnd, n=9, amp=18):
    (x0, y0), (x1, y1) = p0, p1
    dx, dy = x1 - x0, y1 - y0
    ln = math.hypot(dx, dy) or 1
    nx, ny = -dy / ln, dx / ln
    pts = [(x0, y0)]
    for i in range(1, n):
        t = i / n
        o = rnd.uniform(-amp, amp) * math.sin(math.pi * t) ** 0.5
        pts.append((x0 + dx * t + nx * o, y0 + dy * t + ny * o))
    pts.append((x1, y1))
    return pts


def bolt(pts, width=10, color="#ffe14a", core="#ffffff"):
    d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts)
    return (f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width * 3.2}" stroke-linecap="round" '
            f'stroke-linejoin="round" opacity="0.45" filter="url(#blur8)"/>'
            f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{width + 5}" stroke-linecap="round" '
            f'stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="round" '
            f'stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{core}" stroke-width="{width * 0.4:.1f}" stroke-linecap="round" '
            f'stroke-linejoin="round"/>')


# ----- 1. Freeze (Frost + Water): the target frozen solid in ice -----

def icon_freeze():
    cam = Cam(yaw=-24, pitch=10, scale=40, cx=256, cy=360)
    pose = {"RightShoulder": (-35, 0, -55), "RightElbow": (-70, 0, 0), "RightWrist": (0, 0, 0),
            "LeftShoulder": (-25, 0, 75), "LeftElbow": (-55, 0, 0),
            "RightHip": (-28, 0, -6), "RightKnee": (45, 0, 0), "LeftHip": (12, 0, 8), "LeftKnee": (10, 0, 0),
            "Waist": (8, 10, 0), "Neck": (-14, -12, 0)}
    body = stand(pose, turn=(0, 0, 4), color=(0.78, 0.9, 1.0))
    bsvg, pts = body.draw(cam, glow=("#5fd0ff", (0.6, 0.4, 1), 0.28), rim=("#bff4ff", 0.35))
    xs = [p[0] for p in pts.values()]
    ys = [p[1] for p in pts.values()]
    x0, x1, y0, y1 = min(xs) - 70, max(xs) + 70, min(ys) - 78, max(ys) + 60
    cx = (x0 + x1) / 2
    # a tall faceted ice crystal around the body
    shell = [(x0 + 8, y1), (x0 - 6, y0 + 120), (x0 + 30, y0 + 20), (cx - 20, y0 - 34), (cx + 46, y0 - 8),
             (x1 - 4, y0 + 50), (x1 + 8, y0 + 170), (x1 - 10, y1)]
    inner = (cx + 6, (y0 + y1) / 2 - 20)
    facets = ""
    tones = ["#d8fbff", "#9fe6ff", "#6cc8f5", "#bdf2ff", "#88d8ff", "#e8fdff", "#6fc0ee", "#a8ecff"]
    for i in range(len(shell)):
        a, b = shell[i], shell[(i + 1) % len(shell)]
        facets += f'<polygon points="{pstr([a, b, inner])}" fill="{tones[i % len(tones)]}" opacity="0.38"/>'
    edges = "".join(f'<path d="M{inner[0]:.1f},{inner[1]:.1f} L{p[0]:.1f},{p[1]:.1f}" stroke="#ffffff" '
                    f'stroke-width="2.5" opacity="0.55"/>' for p in shell)
    shards = ""
    rnd = random.Random(4)
    for sx, h, w, tilt in ((x0 - 30, 120, 40, -18), (x0 + 10, 80, 30, -8), (x1 - 20, 140, 46, 14), (x1 + 30, 90, 32, 22),
                           (cx - 40, 60, 34, -4), (cx + 60, 70, 30, 8)):
        tip = (sx + tilt, y1 - h)
        poly = [(sx - w / 2, y1 + 6), tip, (sx + w / 2, y1 + 6)]
        shards += (f'<polygon points="{pstr(poly)}" fill="url(#shard)" stroke="{INK}" stroke-width="6" '
                   f'stroke-linejoin="round"/>'
                   f'<path d="M{tip[0]:.1f},{tip[1]:.1f} L{sx:.1f},{y1 + 4:.1f}" stroke="#ffffff" stroke-width="3" '
                   f'opacity="0.7"/>')
    defs = ('<linearGradient id="shard" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f2feff"/>'
            '<stop offset="0.5" stop-color="#8ee0ff"/><stop offset="1" stop-color="#2f8fd0"/></linearGradient>'
            '<linearGradient id="frost" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e8fbff"/>'
            '<stop offset="1" stop-color="#7cc8f0"/></linearGradient>')
    floor = (f'<ellipse cx="{cx:.1f}" cy="{y1 + 10:.1f}" rx="230" ry="46" fill="url(#frost)" opacity="0.85"/>'
             f'<ellipse cx="{cx:.1f}" cy="{y1 + 10:.1f}" rx="230" ry="46" fill="none" stroke="#ffffff" '
             f'stroke-width="4" opacity="0.6"/>'
             + "".join(f'<path d="M{cx:.1f},{y1 + 10:.1f} L{cx + 210 * math.cos(a):.1f},{y1 + 10 + 40 * math.sin(a):.1f}" '
                       f'stroke="#5aa8d8" stroke-width="3" opacity="0.6"/>' for a in np.linspace(0, 2 * math.pi, 11)[:-1]))
    shell_svg = (f'<polygon points="{pstr(shell)}" fill="#bff0ff" opacity="0.18"/>' + facets + edges
                 + f'<polygon points="{pstr(shell)}" fill="none" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
                 f'<polygon points="{pstr(shell)}" fill="none" stroke="#e6fdff" stroke-width="3" stroke-linejoin="round"/>'
                 f'<path d="M{x0 + 26:.1f},{y0 + 130:.1f} L{x0 + 44:.1f},{y0 + 40:.1f} L{cx - 14:.1f},{y0 - 14:.1f}" '
                 f'fill="none" stroke="#ffffff" stroke-width="7" stroke-linecap="round" opacity="0.85"/>')
    flakes = "".join(snowflake(x, y, s, op) for x, y, s, op in
                     ((70, 90, 20, 0.8), (440, 120, 26, 0.9), (420, 260, 14, 0.6), (90, 250, 16, 0.6), (300, 60, 12, 0.5)))
    sparks = sparkle(cx - 80, y0 + 10, 16) + sparkle(x1 + 18, y0 + 90, 12) + sparkle(x0 + 20, y1 - 60, 10)
    mist = f'<ellipse cx="{cx:.1f}" cy="{y1:.1f}" rx="250" ry="70" fill="#dff8ff" opacity="0.25" filter="url(#blur20)"/>'
    body_all = (f'<circle cx="{cx:.1f}" cy="{(y0 + y1) / 2:.1f}" r="190" fill="#6fd6ff" opacity="0.28" filter="url(#blur20)"/>'
                + floor + mist + bsvg + shell_svg + shards + flakes + sparks)
    return card(defs, body_all, bg=("#2a78b8", "#07122c"), glow="#bff0ff")


# ----- 2. Flame Ring (Fire + Push): slam the ground, a ring of fire bursts outward -----

def flame(x, y, h, w, lean=0.0, scale=1.0):
    h, w = h * scale, w * scale
    tip = (x + lean * h, y - h)
    return (f'<path d="M{x - w:.1f},{y:.1f} C{x - w * 1.1:.1f},{y - h * 0.45:.1f} {tip[0] - w * 0.4:.1f},{y - h * 0.7:.1f} '
            f'{tip[0]:.1f},{tip[1]:.1f} C{tip[0] + w * 0.2:.1f},{y - h * 0.6:.1f} {x + w * 1.1:.1f},{y - h * 0.4:.1f} '
            f'{x + w:.1f},{y:.1f} Z" fill="url(#flameG)" stroke="#5a0d06" stroke-width="{3.5 * scale + 1:.1f}" '
            f'stroke-linejoin="round"/>'
            f'<path d="M{x - w * 0.45:.1f},{y:.1f} C{x - w * 0.5:.1f},{y - h * 0.3:.1f} {x + lean * h * 0.5:.1f},{y - h * 0.4:.1f} '
            f'{x + lean * h * 0.55:.1f},{y - h * 0.55:.1f} C{x + w * 0.35:.1f},{y - h * 0.3:.1f} {x + w * 0.5:.1f},{y - h * 0.15:.1f} '
            f'{x + w * 0.45:.1f},{y:.1f} Z" fill="url(#flameCore)"/>')


def icon_flame_ring():
    cam = Cam(yaw=-38, pitch=14, scale=44, cx=250, cy=350)
    pose = {"Waist": (28, -15, 0), "Neck": (-26, 12, 0),
            "RightShoulder": (-35, 0, -6), "RightElbow": (-5, 0, 0),
            "LeftShoulder": (55, 0, 50), "LeftElbow": (-55, 0, 0),
            "RightHip": (-75, 0, -10), "RightKnee": (85, 0, 0), "RightAnkle": (-10, 0, 0),
            "LeftHip": (15, 0, 14), "LeftKnee": (95, 0, 0), "LeftAnkle": (-5, 0, 0)}
    body = stand(pose, turn=(0, 0, 0))
    bsvg, pts = body.draw(cam, glow=("#ff7a1a", (0, -1, 0.4), 0.45), rim=("#ffb03b", 0.4))
    fist = body.world("RightHand", (0, -0.4, 0))
    center = (fist[0], fist[2])
    rnd = random.Random(7)
    ring = ring_points(cam, center, 4.6)
    zc = cam.screen((center[0], 0, center[1]))
    back, front = "", ""
    for i, (x, y, z) in enumerate(ring):
        if i % 2:
            continue
        h = rnd.uniform(56, 96)
        lean = (x - zc[0]) / 900
        f = flame(x, y, h, rnd.uniform(14, 20), lean, scale=0.85 if z < zc[2] else 1.0)
        if z < zc[2]:
            back += f
        else:
            front += f
    shock = ring_points(cam, center, 4.6)
    shock2 = ring_points(cam, center, 2.4)
    ground = (f'<polygon points="{pstr([(x, y) for x, y, _ in ring_points(cam, center, 6.5)])}" fill="#3a1408" opacity="0.65"/>'
              f'<polygon points="{pstr([(x, y) for x, y, _ in shock])}" fill="#ff6a1a" opacity="0.35" filter="url(#blur8)"/>'
              f'<polygon points="{pstr([(x, y) for x, y, _ in shock2])}" fill="#ffd36b" opacity="0.4" filter="url(#blur8)"/>'
              f'<polygon points="{pstr([(x, y) for x, y, _ in shock2])}" fill="none" stroke="#fff0b0" stroke-width="5" opacity="0.9"/>')
    cracks = ""
    for a in np.linspace(0, 2 * math.pi, 9)[:-1] + 0.2:
        p = [cam.screen((center[0] + r * math.cos(a + rnd.uniform(-0.12, 0.12)), 0, center[1] + r * math.sin(a)))[:2]
             for r in (0.4, 1.4, 2.4, 3.6)]
        d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in p)
        cracks += (f'<path d="{d}" fill="none" stroke="#1a0600" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>'
                   f'<path d="{d}" fill="none" stroke="#ffb03b" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>')
    impact = (f'<circle cx="{zc[0]:.1f}" cy="{zc[1]:.1f}" r="46" fill="#fff3b0" opacity="0.8" filter="url(#blur8)"/>'
              + "".join(f'<path d="M{zc[0]:.1f},{zc[1]:.1f} L{zc[0] + 80 * math.cos(a):.1f},{zc[1] - 70 * abs(math.sin(a)):.1f}" '
                        f'stroke="#fff3b0" stroke-width="5" stroke-linecap="round" opacity="0.85"/>'
                        for a in np.linspace(0.3, math.pi - 0.3, 6)))
    embers = "".join(f'<circle cx="{rnd.uniform(40, 470):.1f}" cy="{rnd.uniform(40, 300):.1f}" r="{rnd.uniform(2.5, 6):.1f}" '
                     f'fill="#ffd36b" stroke="#ff5a10" stroke-width="2" opacity="{rnd.uniform(0.6, 1):.2f}"/>' for _ in range(16))
    defs = ('<linearGradient id="flameG" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#ffcf3a"/>'
            '<stop offset="0.45" stop-color="#ff7a1a"/><stop offset="1" stop-color="#d4200e"/></linearGradient>'
            '<linearGradient id="flameCore" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#ffffff"/>'
            '<stop offset="1" stop-color="#ffe066"/></linearGradient>')
    body_all = (f'<circle cx="256" cy="300" r="200" fill="#ff5a1a" opacity="0.3" filter="url(#blur20)"/>'
                + embers + ground + cracks + back + impact + bsvg + front)
    return card(defs, body_all, bg=("#a3361a", "#1a0608"), glow="#ffb03b")


# ----- 3. Chain Shock (Lightning + Water): lightning jumps from player to player -----

def icon_chain_shock():
    cam = Cam(yaw=-16, pitch=12, scale=33, cx=118, cy=372)
    caster_pose = {"Waist": (6, -20, 0), "Neck": (0, 15, 0),
                   "RightShoulder": (-85, 0, 12), "RightElbow": (-4, 0, 0), "RightWrist": (-20, 0, 0),
                   "LeftShoulder": (30, 0, 30), "LeftElbow": (-45, 0, 0),
                   "RightHip": (-30, 0, -4), "RightKnee": (25, 0, 0), "LeftHip": (22, 0, 10), "LeftKnee": (18, 0, 0)}
    caster = stand(caster_pose, turn=(0, 48, 0))
    shocked = {"RightShoulder": (-15, 0, -70), "RightElbow": (-40, 0, 0), "LeftShoulder": (-10, 0, 78),
               "LeftElbow": (-35, 0, 0), "RightHip": (0, 0, -18), "RightKnee": (20, 0, 0), "LeftHip": (0, 0, 20),
               "LeftKnee": (15, 0, 0), "Neck": (-18, 0, 10), "Waist": (-8, 0, 0)}
    shocked2 = dict(shocked, RightShoulder=(10, 0, -60), LeftShoulder=(-25, 0, 90), Neck=(-10, 0, -15))
    t1 = stand(shocked, turn=(0, -25, 0), x=5.0, z=-2.0, k=0.82, color=(1.0, 0.97, 0.82))
    t2 = stand(shocked2, turn=(0, -20, 0), x=8.4, z=-7, k=0.66, color=(1.0, 0.97, 0.82))
    s2, p2 = t2.draw(cam, glow=("#ffe14a", (-1, 0.3, 0.5), 0.35), rim=("#fff6b0", 0.5), outline=4)
    s1, p1 = t1.draw(cam, glow=("#ffe14a", (-1, 0.3, 0.5), 0.35), rim=("#fff6b0", 0.5), outline=4.5)
    s0, p0 = caster.draw(cam, glow=("#8fd8ff", (1, 0.2, 0.3), 0.3), rim=("#bfe9ff", 0.3))
    hand = cam.screen(caster.world("RightHand", (0, -0.5, 0)))[:2]
    c1 = p1["UpperTorso"]
    c2 = p2["UpperTorso"]
    rnd = random.Random(3)
    bolts = bolt(jag(hand, c1, rnd, 10, 22), 11) + bolt(jag(c1, c2, rnd, 8, 16), 8)
    for base, n in ((c1, 3), (c2, 3)):
        for k in range(n):
            a = rnd.uniform(0, 2 * math.pi)
            r = rnd.uniform(34, 56)
            bolts += bolt(jag(base, (base[0] + r * math.cos(a), base[1] + r * math.sin(a)), rnd, 3, 6), 3)
    puddles = ""
    for b, s in ((t1, 2.2), (t2, 1.9), (caster, 1.6)):
        c = b.world("LowerTorso")
        ring = ring_points(cam, (c[0], c[2]), s * b.k, 40, y=ground_y(b))
        puddles += (f'<polygon points="{pstr([(x, y) for x, y, _ in ring])}" fill="url(#water)" stroke="{INK}" '
                    f'stroke-width="5" stroke-linejoin="round"/>')
        r2 = ring_points(cam, (c[0], c[2]), s * b.k * 0.62, 40, y=ground_y(b))
        puddles += f'<polygon points="{pstr([(x, y) for x, y, _ in r2])}" fill="none" stroke="#dff6ff" stroke-width="3" opacity="0.7"/>'
    splash = ""
    for (cx, cy) in (cam.screen((5.0, ground_y(t1), -2.0))[:2], cam.screen((8.4, ground_y(t2), -7))[:2]):
        for k in range(6):
            a = math.radians(rnd.uniform(200, 340))
            r = rnd.uniform(26, 50)
            splash += (f'<ellipse cx="{cx + r * math.cos(a):.1f}" cy="{cy + r * math.sin(a) * 0.9:.1f}" rx="5" ry="8" '
                       f'fill="#9fdcff" stroke="{INK}" stroke-width="3" transform="rotate({math.degrees(a) + 90:.0f} '
                       f'{cx + r * math.cos(a):.1f} {cy + r * math.sin(a) * 0.9:.1f})"/>')
    hand_glow = (f'<circle cx="{hand[0]:.1f}" cy="{hand[1]:.1f}" r="26" fill="#fff6b0" opacity="0.8" filter="url(#blur8)"/>'
                 + sparkle(hand[0], hand[1], 18, "#ffffff"))
    defs = ('<linearGradient id="water" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6cc4ff"/>'
            '<stop offset="1" stop-color="#1f5fc8"/></linearGradient>')
    clouds = "".join(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="#2a2450" opacity="0.8"/>'
                     for x, y, rx, ry in ((90, 40, 160, 60), (300, 20, 180, 56), (470, 60, 120, 50)))
    body_all = (clouds + '<circle cx="330" cy="250" r="170" fill="#ffe14a" opacity="0.16" filter="url(#blur20)"/>'
                + puddles + splash + s2 + s1 + s0 + bolts + hand_glow
                + sparkle(420, 140, 14, "#fff6b0") + sparkle(250, 120, 10, "#fff6b0"))
    return card(defs, body_all, bg=("#3b3486", "#0b0a22"), glow="#ffe14a")


ICONS = {"Freeze": ("Freeze", icon_freeze), "FlameRing": ("Flame Ring", icon_flame_ring),
         "ChainShock": ("Chain Shock", icon_chain_shock)}


def main():
    OUT.mkdir(exist_ok=True)
    ids = sys.argv[1:] or list(ICONS)
    imgs = []
    for sid in ids:
        svg = ICONS[sid][1]()
        (OUT / f"{sid}.svg").write_text(svg, encoding="utf-8")
        png = bytes(resvg_py.svg_to_bytes(svg_string=svg, width=512, height=512))
        (OUT / f"{sid}.png").write_bytes(png)
        imgs.append((ICONS[sid][0], Image.open(io.BytesIO(png)).convert("RGBA")))
    cell, pad = 320, 24
    sheet = Image.new("RGBA", (len(imgs) * (cell + pad) + pad, cell + 2 * pad + 40), (22, 24, 36, 255))
    dr = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arialbd.ttf", 26)
    except OSError:
        font = ImageFont.load_default()
    for i, (name, im) in enumerate(imgs):
        x = pad + i * (cell + pad)
        sheet.alpha_composite(im.resize((cell, cell), Image.LANCZOS), (x, pad))
        dr.text((x + cell / 2, pad + cell + 22), name, fill=(240, 240, 250), font=font, anchor="mm")
    sheet.save(OUT / "_sheet.png")
    print("rendered", len(imgs))


main()
