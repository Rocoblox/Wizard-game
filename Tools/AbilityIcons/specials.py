"""Hand-made icon layouts for crafts that don't fit a plain move layout. Function name = spell id; returns SVG."""
import math
import random

import numpy as np

import forms
import poses as PZ
import r15
from fxlib import (INK, TAU, Cam, Earth, Fire, Frost, Light, Lightning, P, Scene, Shadow, Water, Wind, bolt, jag,
                   ring_points, smooth_path, snowflake, sparkle, star, teardrop)

TURN = (0, 60, 0)
FACE_LEFT = (0, -45, 0)


def cam_left(scale=34, cy=420):
    return Cam(yaw=-20, pitch=10, scale=scale, cx=110, cy=cy)


def cam_mid(scale=36, cy=420, cx=256):
    return Cam(yaw=-24, pitch=12, scale=scale, cx=cx, cy=cy)


def tinted(m):
    return m.tint or r15.SKIN


def cloud(x, y, w, h, fill="#ffffff", shade="#c8d2e0", outline=INK, op=1.0, seed=1):
    rnd = random.Random(seed)
    puffs = [(x + w * u, y + h * v, h * r) for u, v, r in
             ((-0.38, 0.1, 0.55), (-0.15, -0.2, 0.75), (0.12, -0.28, 0.85), (0.36, -0.05, 0.62), (0.0, 0.12, 0.7),
              (-0.42, 0.22, 0.42), (0.44, 0.2, 0.45))]
    puffs = [(px + rnd.uniform(-6, 6), py + rnd.uniform(-4, 4), pr) for px, py, pr in puffs]
    g = "".join(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{pr:.1f}"/>' for px, py, pr in puffs)
    g2 = "".join(f'<circle cx="{px:.1f}" cy="{py - pr * 0.18:.1f}" r="{pr * 0.82:.1f}"/>' for px, py, pr in puffs)
    ol = f'<g fill="{outline}" stroke="{outline}" stroke-width="14">{g}</g>' if outline else ""
    return (f'<g opacity="{op}">{ol}<g fill="{shade}">{g}</g><g fill="{fill}">{g2}</g></g>')


def plus(x, y, s, color="#6aff8a"):
    return (f'<path d="M{x - s:.1f},{y:.1f} L{x + s:.1f},{y:.1f} M{x:.1f},{y - s:.1f} L{x:.1f},{y + s:.1f}" stroke="{INK}" '
            f'stroke-width="{s * 0.9 + 5:.1f}" stroke-linecap="round"/>'
            f'<path d="M{x - s:.1f},{y:.1f} L{x + s:.1f},{y:.1f} M{x:.1f},{y - s:.1f} L{x:.1f},{y + s:.1f}" stroke="{color}" '
            f'stroke-width="{s * 0.9:.1f}" stroke-linecap="round"/>')


def ellipse_pts(cam, center, rx, rz=None, y=0.0, n=60):
    return [(x, yy) for x, yy, _ in ring_points(cam, center, rx, n, y, rz)]


def spiral(cx, cy, r0, r1, turns, squash=0.35, n=80, rise=0.0, a0=0.0):
    pts = []
    for i in range(n + 1):
        t = i / n
        a = a0 + t * turns * TAU
        r = r0 + (r1 - r0) * t
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a) * squash - rise * t))
    return pts


def crystal(x, y, h, w, lean=0.0, fill="url(#gem)", glint=True):
    tip = (x + lean * h, y - h)
    pts = [(x - w, y), (x - w * 0.9, y - h * 0.6), tip, (x + w * 0.9, y - h * 0.6), (x + w, y)]
    return (f'<polygon points="{P(pts)}" fill="{fill}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
            f'<polygon points="{P([(x - w * 0.9, y - h * 0.6), tip, (x, y - h * 0.55), (x - w * 0.1, y)])}" fill="#ffffff" opacity="0.35"/>'
            + (sparkle(tip[0] - w * 0.2, tip[1] + h * 0.25, w * 0.5) if glint else ""))


# ======================= Element + move crafts that need their own scene =======================

def BlazeDash():
    return forms.dash(Fire(), trail="ground").render()


def IceSlide():
    m = Frost()
    s = forms.dash(m, trail=None)
    cam = s.cam
    strip = [cam.screen(p)[:2] for p in ((-9, 0, 1.4), (1.5, 0, 1.4), (1.5, 0, -0.9), (-9, 0, -0.9))]
    s.layers["back"].insert(0, f'<polygon points="{P(strip)}" fill="#e8fbff" opacity="0.85" stroke="#ffffff" stroke-width="3"/>'
                               + "".join(f'<path d="M{a:.1f},{b:.1f} L{a + 70:.1f},{b:.1f}" stroke="#7fc8f0" stroke-width="3" opacity="0.8"/>'
                                         for a, b in ((60, strip[0][1] - 12), (150, strip[0][1] - 26), (100, strip[0][1] - 40))))
    return s.render()


def BallLightning():
    m = Lightning()
    s = forms.orb(m)
    v, vp = s.body(PZ.SHOCKED, FACE_LEFT, x=8.5, z=-3, k=0.7, color=m.tint, glow=(m.light, (-1, 0.5, 0.5), 0.4))
    rnd = random.Random(9)
    s.add("top", bolt(jag((330, 230), vp["UpperTorso"], rnd, 7, 18), 7))
    return s.render()


def WindOrb():
    m = Wind()
    s = Scene(cam_left(), m)
    s.body(PZ.PALM, TURN, glow=(m.light, (1, 0.3, 0.4), 0.3))
    v, vp = s.body(PZ.FLUNG, (30, -120, 40), x=7.0, z=-2.0, k=0.62, lift=2.6, glow=(m.light, (0, 1, 0.5), 0.3))
    cx, base = 345, 400
    for i in range(7):
        t = i / 6
        y = base - t * 300
        rx = 30 + t * 110
        s.add("back" if i % 2 else "front",
              m.gust(spiral(cx, y, rx, rx * 0.9, 0.85, 0.28, 30, 0, i * 1.1), 7 + t * 4))
    s.add("back", f'<ellipse cx="{cx}" cy="{base + 4}" rx="80" ry="18" fill="#c8ffe6" opacity="0.4"/>')
    s.add("top", m.particles(7, (220, 60, 490, 380)))
    return s.render()


def BoulderRoll():
    m = Earth()
    s = Scene(cam_left(), m)
    s.body(PZ.PALM, TURN, glow=(m.light, (1, 0.3, 0.4), 0.3))
    s.body(PZ.FLUNG, (0, -50, 25), x=8.6, z=-4.0, k=0.66, lift=1.4)
    bx, by, r = 300, 330, 78
    s.add("front", f'<ellipse cx="{bx}" cy="{by + r - 6}" rx="{r}" ry="16" fill="#000" opacity="0.35"/>'
                   f'<ellipse cx="{bx - 110}" cy="{by + r - 4}" rx="90" ry="26" fill="#c9a070" opacity="0.55" filter="url(#blur8)"/>'
                   + m.rock(bx, by, r, 10)
                   + "".join(f'<path d="M{bx + r * 1.2 * math.cos(a):.1f},{by + r * 1.2 * math.sin(a):.1f} A{r * 1.2:.1f},{r * 1.2:.1f} 0 0 0 '
                             f'{bx + r * 1.2 * math.cos(a - 0.7):.1f},{by + r * 1.2 * math.sin(a - 0.7):.1f}" stroke="#f0d0a0" '
                             f'stroke-width="6" fill="none" stroke-linecap="round" opacity="0.8"/>' for a in (2.2, 3.6))
                   + forms.speed_lines(60, bx - r - 10, (by - 40, by + 20), "#f0d0a0", 0.5, 6))
    s.add("top", m.particles(8, (150, 250, 480, 420)))
    return s.render()


def SpikeLine():
    m = Earth()
    s = Scene(cam_left(cy=430), m)
    s.body(PZ.CROUCH_CAST, TURN, glow=(m.light, (0.5, -1, 0.4), 0.3))
    cam = s.cam
    v, vp = s.body(PZ.FLUNG, (0, -50, 20), x=9.0, z=-3.6, k=0.66, lift=3.6)
    for i, t in enumerate(np.linspace(0, 1, 9)):
        wx, wz = 2.0 + t * 7.0, -t * 2.8
        x, y = cam.screen((wx, 0, wz))[:2]
        s.add("front" if i < 8 else "back", m.spike(x, y, 40 + t * 150, 14 + t * 18, 0.08))
        s.add("back", f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{22 + t * 20:.1f}" ry="7" fill="#3a2410" opacity="0.6"/>')
    s.add("top", m.particles(8, (180, 60, 490, 300)))
    return s.render()


def StoneFist():
    m = Earth()
    s = Scene(cam_left(scale=32), m)
    b, pts = s.body(PZ.PULL, TURN, glow=(m.light, (1, 0.2, 0.4), 0.3))
    v, vp = s.body(PZ.STUCK, FACE_LEFT, x=8.0, z=-2.0, k=0.8, lift=0.9)
    hand = s.sc(b.world("LeftHand", (0, -0.4, 0)))
    tor = vp["UpperTorso"]
    s.add("back", m.rope([hand, ((hand[0] + tor[0]) / 2, tor[1] + 40), (tor[0] - 70, tor[1] + 20)], 26))
    hx, hy = tor[0], tor[1] + 10
    palm = [(hx - 85, hy - 50), (hx - 40, hy - 70), (hx - 30, hy + 60), (hx - 85, hy + 55)]
    fist = (f'<polygon points="{P(palm)}" fill="url(#earth_diag)" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
            + "".join(f'<rect x="{hx - 40:.1f}" y="{hy - 58 + i * 30:.1f}" width="{96:.1f}" height="27" rx="12" fill="url(#earth_diag)" '
                      f'stroke="{INK}" stroke-width="5"/>'
                      f'<rect x="{hx - 30:.1f}" y="{hy - 54 + i * 30:.1f}" width="60" height="6" rx="3" fill="#f0d0a0" opacity="0.6"/>'
                      for i in range(4))
            + f'<rect x="{hx - 70:.1f}" y="{hy - 92:.1f}" width="30" height="60" rx="12" fill="url(#earth_diag)" stroke="{INK}" '
              f'stroke-width="5" transform="rotate(30 {hx - 55:.1f} {hy - 62:.1f})"/>')
    s.add("top", fist)
    s.add("top", m.particles(8, (220, 80, 490, 340)))
    return s.render()


def Burrow():
    m = Earth()
    s = Scene(cam_mid(cx=200), m)
    cam = s.cam
    for xx in np.linspace(-6, 1.5, 5):
        x, y = cam.screen((xx, 0, 1.5))[:2]
        s.add("back", m.rock(x, y - 6, 18, 6, 0.6))
    hole = ellipse_pts(cam, (3.0, 0.0), 2.4, 1.6)
    s.add("back", f'<polygon points="{P(hole)}" fill="#1a0e04" stroke="{INK}" stroke-width="6"/>')
    hx, hy = cam.screen((3.0, 0, 0))[:2]
    clip = f'<clipPath id="above"><rect x="0" y="0" width="512" height="{hy + 4:.1f}"/></clipPath>'
    s.defs.append(clip)
    svg, _ = forms.stand(PZ.LEAP, (0, 60, 0), x=3.0, z=0.0, lift=-0.9).draw(cam, glow=(m.light, (0, -1, 0.5), 0.3))
    s.add("body", f'<g clip-path="url(#above)">{svg}</g>')
    s.body(PZ.FLUNG, (40, -40, 20), x=6.2, z=-2.0, k=0.7, lift=4.8)
    s.add("back", m.burst(hx, hy, 70, 9))
    for a in np.linspace(3.5, 6.0, 7):
        s.add("top", m.rock(hx + 140 * math.cos(a), hy + 110 * math.sin(a), random.Random(int(a * 10)).uniform(10, 18), 6))
    return s.render()


def Bubble():
    m = Water()
    s = Scene(cam_left(), m)
    s.body(PZ.THROW, TURN, glow=(m.light, (0.6, 0.8, 0.3), 0.3))
    v, vp = s.body(PZ.STUCK, FACE_LEFT, x=7.0, z=-3, k=0.72, lift=2.4, color=m.tint)
    cx, cy = vp["UpperTorso"][0], vp["UpperTorso"][1] + 20
    s.add("back", f'<ellipse cx="{cx:.1f}" cy="405" rx="70" ry="14" fill="#000" opacity="0.3"/>')
    s.add("front", f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="128" fill="#9fdcff" opacity="0.25"/>'
                   f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="128" fill="none" stroke="{INK}" stroke-width="7"/>'
                   f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="128" fill="none" stroke="#dff6ff" stroke-width="4"/>'
                   f'<path d="M{cx - 92:.1f},{cy - 40:.1f} A100,100 0 0 1 {cx - 30:.1f},{cy - 100:.1f}" stroke="#ffffff" stroke-width="12" '
                   f'fill="none" stroke-linecap="round" opacity="0.85"/>'
                   f'<circle cx="{cx + 70:.1f}" cy="{cy + 70:.1f}" r="10" fill="#ffffff" opacity="0.7"/>')
    for x, y, r in ((cx - 150, cy + 60, 16), (cx + 150, cy - 30, 12), (cx - 130, cy - 120, 10)):
        s.add("top", f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="#bfeaff" fill-opacity="0.3" stroke="#e6fbff" stroke-width="3"/>')
    return s.render()


def ShadowStep():
    m = Shadow()
    s = Scene(cam_mid(scale=34, cx=250), m)
    ghost = (0.35, 0.25, 0.5)
    s.body(PZ.DASH, (22, 60, 0), x=-4.5, layer="back", opacity=0.45, color=ghost, glow=(m.light, (0, 0, 1), 0.4))
    for x, y, r in ((95, 330, 60), (70, 270, 46), (130, 390, 50), (150, 290, 40)):
        s.add("back", f'<circle cx="{x}" cy="{y}" r="{r}" fill="#2a1450" opacity="0.7" filter="url(#blur8)"/>')
    s.add("back", f'<path d="{smooth_path([(150, 250), (250, 170), (330, 230)])}" stroke="#c9a6ff" stroke-width="6" fill="none" '
                  f'stroke-dasharray="4 16" stroke-linecap="round"/>')
    portal = [(360 + 110 * math.cos(a), 395 + 26 * math.sin(a)) for a in np.linspace(0, TAU, 40)[:-1]]
    s.add("back", f'<polygon points="{P(portal)}" fill="#0a0614" stroke="#c9a6ff" stroke-width="6"/>')
    b, pts = s.body(PZ.PALM, (0, 50, 0), x=3.2, z=-0.5, opacity=0.8, glow=(m.light, (0, -1, 0.5), 0.5), rim=("#c9a6ff", 0.5))
    for k in range(5):
        a = 3.3 + k * 0.6
        s.add("front", m.spike(360 + 95 * math.cos(a) * 0.9, 400, 90, 9, math.cos(a) * 0.5))
    s.add("top", m.particles(8, (40, 60, 490, 300)))
    return s.render()


def LightBarrier():
    m = Light()
    s = forms.wall(m)
    for x, y, k in ((60, 200, 14), (130, 150, 11), (40, 300, 10), (170, 230, 9)):
        s.add("top", plus(x, y, k))
    return s.render()


# ======================= Element + Element crafts =======================

class DarkFire(Fire):
    key = "darkfire"
    bg = ("#3a1a5a", "#0a0614")
    glow, light = "#b07aff", "#8a4ae8"
    core, mid, edge, dark = "#f0e0ff", "#8a4ae8", "#2a0a4a", "#0a0418"
    f1, f2, f3, f4 = "#1d0838", "#5a1ea8", "#a066ff", "#f0e0ff"
    ember = ("#c9a6ff", "#4a1a8a")
    tint = (0.75, 0.65, 0.9)


def Steam():
    m = Fire()
    s = Scene(cam_left(), m, [Water()])
    s.body(PZ.PALM, TURN, glow=("#ffb03b", (1, 0.3, 0.4), 0.25))
    v, vp = s.body(PZ.COVER, FACE_LEFT, x=8, z=-2, k=0.8, color=(1, 0.85, 0.75))
    s.add("back", f'<circle cx="340" cy="290" r="150" fill="#ff7a1a" opacity="0.35" filter="url(#blur20)"/>')
    s.add("front", cloud(350, 330, 260, 90, "#f4f4f8", "#b8b4c4", op=0.92, seed=3)
          + cloud(300, 220, 200, 70, "#ffffff", "#c8c4d4", op=0.85, seed=4)
          + cloud(420, 160, 140, 55, "#ffffff", "#c8c4d4", op=0.8, seed=5))
    s.add("top", "".join(f'<path d="M{x},{y} q-10,-18 0,-36 q10,-18 0,-36" stroke="#ffffff" stroke-width="6" fill="none" '
                         f'stroke-linecap="round" opacity="0.8"/>' for x, y in ((250, 150), (330, 110), (420, 100))))
    s.add("top", m.particles(6, (230, 180, 490, 420)))
    return s.render(bg=("#7a4a52", "#160a10"))


def Plasma():
    m = Fire()
    z = Lightning()
    s = forms.orb(m)
    s.mats.append(z)
    rnd = random.Random(4)
    for _ in range(7):
        a = rnd.uniform(0, TAU)
        s.add("top", bolt(jag((340, 190), (340 + 135 * math.cos(a), 190 + 135 * math.sin(a)), rnd, 6, 14), 5, "#ffe14a"))
    s.add("top", sparkle(340, 190, 34))
    return s.render(bg=("#8a2a6a", "#14061a"))


def Firestorm():
    m = Fire()
    s = Scene(cam_mid(scale=32, cy=410), m, [Wind()])
    w = Wind()
    s.body(PZ.BOTH_UP, (0, 20, 0), glow=(m.light, (0, 0.5, 1), 0.35), rim=(m.glow, 0.4))
    for i in range(6):
        t = i / 5
        y = 400 - t * 300
        rx = 120 + t * 90
        pts = spiral(256, y, rx, rx * 0.95, 0.5, 0.3, 24, 0, i * 1.4)
        layer = "back" if i % 2 else "front"
        s.add(layer, m.stream(pts[0], pts[-1], 18) if False else m.rope(pts, 16))
    ring = ellipse_pts(s.cam, (0.0, 0.0), 5.0, 3.4)
    for i, (x, y) in enumerate(ring[::4]):
        s.add("front" if y > 400 else "back", m.spike(x, y, 60, 14, (x - 256) / 500))
    s.add("top", m.particles(10, (30, 40, 490, 380)))
    return s.render()


def Lava():
    m = Fire()
    s = Scene(cam_left(scale=32), m, [Earth()])
    s.defs.append('<radialGradient id="lava" cx="0.5" cy="0.5" r="0.55"><stop offset="0" stop-color="#fff0a0"/>'
                  '<stop offset="0.4" stop-color="#ff8a1a"/><stop offset="1" stop-color="#b0200e"/></radialGradient>')
    s.body(PZ.CROUCH_CAST, TURN, glow=(m.light, (0.6, -1, 0.4), 0.35))
    cam = s.cam
    pool = ellipse_pts(cam, (8.0, -2.0), 4.0, 3.2)
    s.add("back", f'<polygon points="{P(pool)}" fill="#3a1a0a" stroke="{INK}" stroke-width="14" stroke-linejoin="round"/>'
                  f'<polygon points="{P(pool)}" fill="url(#lava)"/>')
    rnd = random.Random(6)
    for _ in range(6):
        x, y = rnd.uniform(250, 470), rnd.uniform(370, 440)
        s.add("back", f'<polygon points="{P([(x + rnd.uniform(-22, 22), y + rnd.uniform(-8, 8)) for _ in range(5)])}" fill="#4a1a08" opacity="0.8"/>')
    for x, y, r in ((300, 395, 10), (420, 420, 8), (380, 380, 12)):
        s.add("back", f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff0a0" stroke="#b0200e" stroke-width="3"/>')
    s.body(PZ.SHOCKED, FACE_LEFT, x=8.0, z=-2.0, k=0.78, lift=0.5, color=m.tint, glow=(m.light, (0, -1, 0.4), 0.5))
    for x in (300, 350, 410):
        s.add("front", m.spike(x, 430, 60, 13, 0))
    s.add("top", m.particles(8, (200, 60, 490, 330)))
    return s.render(bg=("#8a2a10", "#140404"))


def Geyser():
    m = Water()
    f = Fire()
    s = Scene(cam_left(scale=32), m, [f])
    s.body(PZ.PALM, TURN, glow=(m.light, (1, 0.3, 0.4), 0.3))
    gx, gy = 345, 440
    s.add("back", f'<ellipse cx="{gx}" cy="{gy}" rx="80" ry="20" fill="#3a2410" stroke="{INK}" stroke-width="5"/>')
    col = [(gx - 50, gy), (gx - 40, 150), (gx - 70, 120), (gx, 70), (gx + 70, 120), (gx + 40, 150), (gx + 50, gy)]
    s.add("back", f'<path d="{smooth_path(col, True)}" fill="url(#water_up)" stroke="{INK}" stroke-width="7"/>'
                  f'<path d="M{gx - 18},{gy - 20} L{gx - 12},150" stroke="#ffffff" stroke-width="10" stroke-linecap="round" opacity="0.8"/>')
    s.body(PZ.FLUNG, (30, -40, 30), x=7.3, z=-2.0, k=0.65, lift=8.0, color=(0.9, 0.85, 0.9))
    s.add("top", cloud(gx, 70, 170, 50, "#ffffff", "#d0dcea", op=0.85, seed=8))
    for x, y in ((250, 140), (440, 150), (230, 250), (460, 260)):
        s.add("top", m.particle(x, y, 12))
    return s.render(bg=("#3a5a9a", "#120a14"))


def DarkFlame():
    return forms.strike(DarkFire()).render()


def SolarFlare():
    m = Fire()
    lt = Light()
    s = Scene(cam_mid(scale=34, cy=430), m, [lt])
    s.add("back", f'<circle cx="256" cy="230" r="210" fill="#fff3b8" opacity="0.5" filter="url(#blur20)"/>')
    for i in range(16):
        a = i * TAU / 16
        L = 240 if i % 2 else 200
        s.add("back", f'<polygon points="{P([(256 + 70 * math.cos(a - 0.12), 230 + 70 * math.sin(a - 0.12)), (256 + L * math.cos(a), 230 + L * math.sin(a)), (256 + 70 * math.cos(a + 0.12), 230 + 70 * math.sin(a + 0.12))])}" '
                      f'fill="url(#fire_up)" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
    s.add("back", f'<circle cx="256" cy="230" r="120" fill="url(#light_ball)" stroke="{INK}" stroke-width="6"/>')
    s.body(PZ.BOTH_UP, (0, 20, 0), glow=("#ffe680", (0, 0.6, -1), 0.5), rim=("#fff3b8", 0.5))
    ring = ellipse_pts(s.cam, (0.0, 0.0), 5.2, 3.6)
    for x, y in ring[::3]:
        s.add("front" if y > 430 else "back", m.spike(x, y, 50, 12, (x - 256) / 400))
    s.add("top", m.particles(10, (20, 20, 490, 300)))
    return s.render(bg=("#c86a1a", "#1a0a04"))


def CrystalShock():
    m = Frost()
    z = Lightning()
    s = Scene(cam_left(scale=32), m, [z])
    s.body(PZ.CROUCH_CAST, TURN, glow=(m.light, (0.5, -1, 0.4), 0.3))
    cam = s.cam
    tips = []
    for wx, wz, h in ((4.5, 0.5, 120), (6.0, -1.5, 160), (8.2, -0.5, 130), (9.4, -3.0, 110)):
        x, y = cam.screen((wx, 0, wz))[:2]
        s.add("back", crystal(x, y, h, 26, 0.05, "url(#frost_diag)", False))
        tips.append((x, y - h * 0.75))
    s.body(PZ.SHOCKED, FACE_LEFT, x=7.4, z=-3.6, k=0.7, color=z.tint, glow=(z.light, (-1, 0.3, 0.5), 0.45), layer="front")
    rnd = random.Random(5)
    for a, b in zip(tips, tips[1:]):
        s.add("top", bolt(jag(a, b, rnd, 6, 14), 5))
    s.add("top", z.particles(6, (220, 80, 490, 330)) + m.particles(4, (220, 60, 490, 200)))
    return s.render(bg=("#2a5aa8", "#0a0a26"))


def Blizzard():
    m = Frost()
    w = Wind()
    s = Scene(cam_left(scale=30), m, [w])
    s.body(PZ.BOTH_UP, TURN, x=-1.0, glow=(m.light, (0.5, 1, 0.4), 0.3))
    s.body(PZ.COVER, FACE_LEFT, x=7.5, z=-2.5, k=0.82, color=m.tint)
    s.add("back", f'<ellipse cx="350" cy="420" rx="150" ry="34" fill="#e8fbff" opacity="0.8"/>')
    for i in range(5):
        y = 160 + i * 55
        pts = [(180, y + 10), (300, y - 10), (400, y + 15), (520, y)]
        s.add("front", w.gust(pts, 6) if i % 2 else w.gust(pts, 9))
    rnd = random.Random(3)
    for _ in range(22):
        s.add("top", snowflake(rnd.uniform(170, 500), rnd.uniform(40, 440), rnd.uniform(6, 14), rnd.uniform(0.6, 1)))
    return s.render(bg=("#5a8ac0", "#0a1a30"))


def Glacier():
    m = Frost()
    s = Scene(cam_left(scale=30), m)
    s.body(PZ.SLAM, TURN, glow=(m.light, (0.6, -1, 0.4), 0.3))
    cam = s.cam
    for i, t in enumerate(np.linspace(0, 1, 6)):
        wx, wz = 3.0 + t * 8, -t * 3
        x, y = cam.screen((wx, 0, wz))[:2]
        s.add("back", m.spike(x - 20, y, 70 + t * 160, 22 + t * 18, -0.15) + m.spike(x + 16, y + 6, 60 + t * 130, 20 + t * 14, 0.2))
    s.body(PZ.FLUNG, (30, -50, 30), x=10.5, z=-3.5, k=0.68, lift=6.5, color=m.tint)
    s.add("top", m.particles(10, (160, 30, 490, 300)))
    return s.render()


def Freeze():
    m = Frost()
    s = Scene(Cam(yaw=-24, pitch=10, scale=40, cx=256, cy=360), m)
    b, pts = s.body(PZ.FROZEN, (0, 0, 4), color=(0.78, 0.9, 1.0), glow=("#5fd0ff", (0.6, 0.4, 1), 0.28), rim=("#bff4ff", 0.35))
    xs = [p[0] for p in pts.values()]
    ys = [p[1] for p in pts.values()]
    x0, x1, y0, y1 = min(xs) - 70, max(xs) + 70, min(ys) - 78, max(ys) + 60
    cx = (x0 + x1) / 2
    shell = [(x0 + 8, y1), (x0 - 6, y0 + 120), (x0 + 30, y0 + 20), (cx - 20, y0 - 34), (cx + 46, y0 - 8),
             (x1 - 4, y0 + 50), (x1 + 8, y0 + 170), (x1 - 10, y1)]
    inner = (cx + 6, (y0 + y1) / 2 - 20)
    tones = ["#d8fbff", "#9fe6ff", "#6cc8f5", "#bdf2ff", "#88d8ff", "#e8fdff", "#6fc0ee", "#a8ecff"]
    facets = "".join(f'<polygon points="{P([shell[i], shell[(i + 1) % len(shell)], inner])}" fill="{tones[i]}" opacity="0.38"/>'
                     for i in range(len(shell)))
    edges = "".join(f'<path d="M{inner[0]:.1f},{inner[1]:.1f} L{p[0]:.1f},{p[1]:.1f}" stroke="#ffffff" stroke-width="2.5" opacity="0.55"/>'
                    for p in shell)
    s.add("back", f'<circle cx="{cx:.1f}" cy="{(y0 + y1) / 2:.1f}" r="190" fill="#6fd6ff" opacity="0.28" filter="url(#blur20)"/>'
                  f'<ellipse cx="{cx:.1f}" cy="{y1 + 10:.1f}" rx="230" ry="46" fill="#dff8ff" opacity="0.85"/>'
                  f'<ellipse cx="{cx:.1f}" cy="{y1:.1f}" rx="250" ry="70" fill="#dff8ff" opacity="0.25" filter="url(#blur20)"/>')
    s.add("front", f'<polygon points="{P(shell)}" fill="#bff0ff" opacity="0.18"/>' + facets + edges
                   + f'<polygon points="{P(shell)}" fill="none" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
                     f'<polygon points="{P(shell)}" fill="none" stroke="#e6fdff" stroke-width="3" stroke-linejoin="round"/>'
                     f'<path d="M{x0 + 26:.1f},{y0 + 130:.1f} L{x0 + 44:.1f},{y0 + 40:.1f} L{cx - 14:.1f},{y0 - 14:.1f}" fill="none" '
                     f'stroke="#ffffff" stroke-width="7" stroke-linecap="round" opacity="0.85"/>')
    for sx, h, w, tilt in ((x0 - 30, 120, 40, -18), (x0 + 10, 80, 30, -8), (x1 - 20, 140, 46, 14), (x1 + 30, 90, 32, 22),
                           (cx - 40, 60, 34, -4), (cx + 60, 70, 30, 8)):
        s.add("front", m.spike(sx, y1 + 6, h, w / 2, tilt / h))
    s.add("top", "".join(snowflake(x, y, sz, op) for x, y, sz, op in
                         ((70, 90, 20, 0.8), (440, 120, 26, 0.9), (420, 260, 14, 0.6), (90, 250, 16, 0.6), (300, 60, 12, 0.5)))
          + sparkle(cx - 80, y0 + 10, 16) + sparkle(x1 + 18, y0 + 90, 12))
    return s.render()


def Frostbite():
    m = Frost()
    sh = Shadow()
    s = Scene(cam_left(scale=32), m, [sh])
    s.body(PZ.PALM, TURN, glow=(m.light, (1, 0.3, 0.4), 0.3))
    s.add("back", "".join(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{c}" opacity="0.55" filter="url(#blur20)"/>'
                          for x, y, rx, ry, c in ((340, 330, 170, 110, "#2a1a5a"), (380, 240, 130, 90, "#3a4a9a"),
                                                  (300, 400, 160, 60, "#1a1040"))))
    s.body(PZ.COVER, FACE_LEFT, x=8, z=-2.5, k=0.82, color=(0.7, 0.8, 1.0), glow=("#6a7aff", (0, 0, 1), 0.3))
    s.add("front", "".join(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="#4a3a8a" opacity="0.45" filter="url(#blur8)"/>'
                           for x, y, rx, ry in ((300, 420, 150, 40), (420, 380, 90, 50))))
    s.add("front", sh.spike(260, 450, 120, 10, 0.3) + sh.spike(440, 450, 110, 10, -0.3))
    rnd = random.Random(8)
    s.add("top", "".join(snowflake(rnd.uniform(220, 490), rnd.uniform(120, 420), rnd.uniform(7, 13), 0.85, "#cfe6ff") for _ in range(10)))
    return s.render(bg=("#2a2a6a", "#06061a"))


def Prism():
    m = Frost()
    lt = Light()
    s = Scene(cam_left(scale=32), m, [lt])
    s.body(PZ.SKY, TURN, glow=(lt.light, (0.5, 1, 0.3), 0.35))
    cx, cy = 330, 170
    beams = [("#ff6a6a", -0.5), ("#ffd84a", -0.2), ("#6aff8a", 0.1), ("#6ac8ff", 0.4), ("#b07aff", 0.7)]
    for col, a in beams:
        ex, ey = cx + 400 * math.cos(a), cy + 400 * math.sin(a)
        s.add("back", f'<path d="M{cx},{cy} L{ex:.1f},{ey:.1f}" stroke="{col}" stroke-width="26" opacity="0.35" filter="url(#blur8)"/>'
                      f'<path d="M{cx},{cy} L{ex:.1f},{ey:.1f}" stroke="{INK}" stroke-width="16" stroke-linecap="round"/>'
                      f'<path d="M{cx},{cy} L{ex:.1f},{ey:.1f}" stroke="{col}" stroke-width="10" stroke-linecap="round"/>'
                      f'<path d="M{cx},{cy} L{ex:.1f},{ey:.1f}" stroke="#ffffff" stroke-width="3" stroke-linecap="round"/>')
    gem = [(cx, cy - 90), (cx + 62, cy - 20), (cx + 40, cy + 70), (cx - 40, cy + 70), (cx - 62, cy - 20)]
    s.add("front", f'<circle cx="{cx}" cy="{cy}" r="110" fill="#ffffff" opacity="0.4" filter="url(#blur20)"/>'
                   f'<polygon points="{P(gem)}" fill="url(#frost_diag)" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
                   + "".join(f'<path d="M{cx},{cy - 10} L{x:.1f},{y:.1f}" stroke="#ffffff" stroke-width="3" opacity="0.7"/>' for x, y in gem)
                   + f'<polygon points="{P([gem[0], gem[1], (cx, cy - 10)])}" fill="#ffffff" opacity="0.55"/>' + sparkle(cx - 20, cy - 40, 18))
    s.add("top", m.particles(5, (60, 40, 480, 240)))
    return s.render(bg=("#3a6ab8", "#0a0e28"))


def Storm():
    m = Lightning()
    w = Wind()
    s = Scene(cam_left(scale=32), m, [w])
    s.body(PZ.PALM, TURN, glow=(m.light, (1, 0.3, 0.4), 0.3))
    v, vp = s.body(PZ.SHOCKED, FACE_LEFT, x=8.3, z=-2.0, k=0.82, color=m.tint, glow=(m.light, (0, 1, 0.5), 0.45))
    tx, ty = vp["Head"]
    s.add("front", cloud(tx, 95, 200, 70, "#5a5480", "#2a2650", op=1.0, seed=2))
    rnd = random.Random(2)
    s.add("front", bolt(jag((tx - 10, 130), (tx, ty - 10), rnd, 7, 16), 11))
    for i in range(3):
        s.add("back", w.gust(spiral(tx, ty + 60, 120, 110, 0.6, 0.3, 20, 0, i * 2.1), 7))
    s.add("top", m.particles(6, (200, 160, 490, 400)))
    return s.render()


def Magnet():
    m = Lightning()
    e = Earth()
    s = Scene(cam_mid(scale=30, cy=430), m, [e])
    s.body(PZ.SHOCKED, (0, 70, -20), x=-6.5, z=-1, k=0.75, lift=0.8, color=m.tint)
    s.body(PZ.SHOCKED, (0, -70, 20), x=6.5, z=-1, k=0.75, lift=0.8, color=m.tint)
    cx, cy = 256, 210
    mag = (f'<path d="M{cx - 70},{cy - 60} L{cx - 70},{cy + 10} A70,70 0 0 0 {cx + 70},{cy + 10} L{cx + 70},{cy - 60}" fill="none" '
           f'stroke="{INK}" stroke-width="66" stroke-linejoin="round"/>'
           f'<path d="M{cx - 70},{cy - 50} L{cx - 70},{cy + 10} A70,70 0 0 0 {cx + 70},{cy + 10} L{cx + 70},{cy - 50}" fill="none" '
           f'stroke="#d8343a" stroke-width="50"/>'
           f'<rect x="{cx - 95}" y="{cy - 95}" width="50" height="40" fill="#e8ecf4" stroke="{INK}" stroke-width="7"/>'
           f'<rect x="{cx + 45}" y="{cy - 95}" width="50" height="40" fill="#e8ecf4" stroke="{INK}" stroke-width="7"/>'
           f'<path d="M{cx - 86},{cy + 6} A55,55 0 0 0 {cx - 30},{cy + 66}" stroke="#ff9a9a" stroke-width="10" fill="none" stroke-linecap="round"/>')
    rnd = random.Random(1)
    field = "".join(f'<path d="M{cx - 70},{cy - 95} C{cx - 70 - r},{cy - 95 - r * 0.8} {cx + 70 + r},{cy - 95 - r * 0.8} {cx + 70},{cy - 95}" '
                    f'stroke="#ffe14a" stroke-width="4" fill="none" stroke-dasharray="10 10" opacity="0.8"/>' for r in (60, 120))
    s.add("back", f'<circle cx="{cx}" cy="{cy}" r="150" fill="#ffe14a" opacity="0.2" filter="url(#blur20)"/>' + field)
    s.add("front", mag + bolt(jag((cx - 120, cy - 40), (cx - 200, cy + 60), rnd, 5, 10), 5) + bolt(jag((cx + 120, cy - 40), (cx + 200, cy + 60), rnd, 5, 10), 5))
    s.add("front", "".join(f'<path d="M{x1},{y} L{x2},{y}" stroke="#fff6b0" stroke-width="6" stroke-linecap="round" opacity="0.7"/>'
                           for x1, x2, y in ((20, 80, 300), (30, 90, 350), (430, 490, 300), (420, 480, 350))))
    return s.render()


def ChainShock():
    m = Lightning()
    w = Water()
    s = Scene(Cam(yaw=-16, pitch=12, scale=33, cx=118, cy=372), m, [w])
    shocked2 = dict(PZ.SHOCKED, RightShoulder=(10, 0, -60), LeftShoulder=(-25, 0, 90), Neck=(-10, 0, -15))
    t2, p2 = s.body(shocked2, (0, -20, 0), x=8.4, z=-7, k=0.66, color=m.tint, glow=(m.light, (-1, 0.3, 0.5), 0.35),
                    rim=("#fff6b0", 0.5), outline=4)
    t1, p1 = s.body(PZ.SHOCKED, (0, -25, 0), x=5.0, z=-2.0, k=0.82, color=m.tint, glow=(m.light, (-1, 0.3, 0.5), 0.35),
                    rim=("#fff6b0", 0.5), outline=4.5)
    caster_pose = dict(PZ.PUNCH, RightShoulder=(-85, 0, 12), RightWrist=(-20, 0, 0))
    c, p0 = s.body(caster_pose, (0, 48, 0), glow=("#8fd8ff", (1, 0.2, 0.3), 0.3), rim=("#bfe9ff", 0.3))
    cam = s.cam
    hand = s.sc(c.world("RightHand", (0, -0.5, 0)))
    rnd = random.Random(3)
    for b, sc in ((t1, 2.2), (t2, 1.9), (c, 1.6)):
        ctr = b.world("LowerTorso")
        gy = forms.ground_y(b)
        ring = ellipse_pts(cam, (ctr[0], ctr[2]), sc * b.k, y=gy, n=40)
        s.add("back", f'<polygon points="{P(ring)}" fill="url(#water_up)" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    s.add("top", bolt(jag(hand, p1["UpperTorso"], rnd, 10, 22), 11) + bolt(jag(p1["UpperTorso"], p2["UpperTorso"], rnd, 8, 16), 8))
    for base in (p1["UpperTorso"], p2["UpperTorso"]):
        for _ in range(3):
            a = rnd.uniform(0, TAU)
            s.add("top", bolt(jag(base, (base[0] + 45 * math.cos(a), base[1] + 45 * math.sin(a)), rnd, 3, 6), 3, glow=False))
    s.add("top", f'<circle cx="{hand[0]:.1f}" cy="{hand[1]:.1f}" r="26" fill="#fff6b0" opacity="0.8" filter="url(#blur8)"/>'
          + sparkle(hand[0], hand[1], 18) + w.particles(6, (200, 300, 490, 430)))
    return s.render()


def BlackThunder():
    m = Shadow()
    z = Lightning()
    s = Scene(cam_left(scale=32), m, [z])
    s.body(PZ.PALM, TURN, glow=(m.light, (1, 0.3, 0.4), 0.3))
    cam = s.cam
    c = (8.0, -2.0)
    for r, w in ((3.0, 6), (2.2, 3)):
        s.add("back", f'<polygon points="{P(ellipse_pts(cam, c, r, n=60))}" fill="none" stroke="#c9a6ff" stroke-width="{w}"/>')
    for a in np.linspace(0, TAU, 9)[:-1]:
        x, y = cam.screen((c[0] + 2.6 * math.cos(a), 0, c[1] + 2.6 * math.sin(a)))[:2]
        s.add("back", f'<rect x="{x - 6:.1f}" y="{y - 4:.1f}" width="12" height="8" fill="#c9a6ff" transform="rotate(45 {x:.1f} {y:.1f})"/>')
    s.add("back", f'<polygon points="{P(ellipse_pts(cam, c, 3.0, n=60))}" fill="#6a3ac8" opacity="0.3"/>')
    v, vp = s.body(PZ.SHOCKED, FACE_LEFT, x=c[0], z=c[1], k=0.8, color=(0.8, 0.7, 0.95), glow=("#b07aff", (0, 1, 0.5), 0.5))
    rnd = random.Random(12)
    s.add("sky", cloud(350, 30, 260, 70, "#2a1a4a", "#120a24", op=1, seed=9))
    s.add("front", bolt(jag((380, 40), vp["Head"], rnd, 9, 22), 13, "#b07aff", "#1a0a2a"))
    s.add("top", z.particles(4, (240, 260, 490, 440)) + m.particles(5, (200, 80, 490, 300)))
    return s.render(bg=("#3a2a7a", "#07040f"))


def Laser():
    m = Light()
    z = Lightning()
    s = Scene(cam_left(scale=32), m, [z])
    pose = dict(PZ.PUNCH, RightWrist=(-10, 0, 0))
    b, pts = s.body(pose, TURN, glow=(m.light, (1, 0.2, 0.4), 0.45), rim=("#fff3b8", 0.4))
    hand = s.sc(b.world("RightHand", (0, -0.5, 0)))
    end = (540, hand[1] - 60)
    d = f"M{hand[0]:.1f},{hand[1]:.1f} L{end[0]:.1f},{end[1]:.1f}"
    s.add("front", f'<path d="{d}" stroke="#ffe14a" stroke-width="60" opacity="0.35" filter="url(#blur20)"/>'
                   f'<path d="{d}" stroke="{INK}" stroke-width="22" stroke-linecap="round"/>'
                   f'<path d="{d}" stroke="#ffb21a" stroke-width="16" stroke-linecap="round"/>'
                   f'<path d="{d}" stroke="#ffffff" stroke-width="7" stroke-linecap="round"/>'
                   + sparkle(hand[0] + 8, hand[1], 34) + sparkle(hand[0] + 8, hand[1], 16, "#ffe14a"))
    for t in (0.35, 0.6, 0.85):
        x, y = hand[0] + (end[0] - hand[0]) * t, hand[1] + (end[1] - hand[1]) * t
        s.add("front", f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="6" ry="26" fill="none" stroke="#fff6c8" stroke-width="3" opacity="0.8" '
                       f'transform="rotate(-8 {x:.1f} {y:.1f})"/>')
    s.add("top", z.particles(6, (150, 80, 490, 380)))
    return s.render(bg=("#7a5a2a", "#0e0a1a"))


def Sandstorm():
    m = Earth()
    w = Wind()
    s = Scene(cam_left(scale=30), m, [w])
    s.body(PZ.BOTH_UP, TURN, x=-1.0, glow=(m.light, (0.5, 1, 0.4), 0.3))
    s.body(PZ.COVER, FACE_LEFT, x=7.5, z=-2.5, k=0.82, color=(0.95, 0.88, 0.75))
    s.add("back", "".join(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="#d9a868" opacity="0.4" filter="url(#blur20)"/>'
                          for x, y, rx, ry in ((340, 300, 180, 120), (420, 200, 120, 80))))
    for i in range(6):
        y = 130 + i * 52
        pts = [(170, y + 10), (290, y - 12), (390, y + 14), (530, y - 4)]
        d = smooth_path(pts)
        s.add("front", f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{14 + (i % 2) * 4}" stroke-linecap="round"/>'
                       f'<path d="{d}" fill="none" stroke="#f0d09a" stroke-width="{8 + (i % 2) * 4}" stroke-linecap="round"/>')
    rnd = random.Random(4)
    s.add("top", "".join(m.rock(rnd.uniform(190, 500), rnd.uniform(80, 440), rnd.uniform(5, 10), 5) for _ in range(14)))
    return s.render(bg=("#a87a40", "#1a0e04"))


def Hurricane():
    m = Water()
    w = Wind()
    s = Scene(cam_left(scale=30), m, [w])
    s.body(PZ.PALM, TURN, glow=(m.light, (1, 0.3, 0.4), 0.3))
    cx, cy = 340, 250
    s.add("back", f'<circle cx="{cx}" cy="{cy}" r="170" fill="#5ab4ff" opacity="0.25" filter="url(#blur20)"/>')
    for i in range(4):
        pts = spiral(cx, cy, 170 - i * 8, 20, 1.6, 0.75, 60, 0, i * TAU / 4)
        s.add("back", m.rope(pts, 16 - i * 2))
    s.body(PZ.FLUNG, (40, -100, 60), x=8.3, z=-3.0, k=0.62, lift=3.4, color=m.tint, layer="front")
    s.add("top", m.particles(10, (180, 60, 500, 440)))
    return s.render()


def Smoke():
    m = Shadow()
    s = Scene(cam_mid(scale=36, cy=430), m, [Wind()])
    b, pts = s.body(PZ.PALM, (0, 20, 0), opacity=0.6, color=(0.5, 0.45, 0.6))
    hx, hy = pts["Head"]
    s.add("front", cloud(256, 400, 300, 90, "#8a7aa8", "#5a4a7a", op=0.92, seed=1)
          + cloud(150, 260, 160, 70, "#9a90aa", "#6a6080", op=0.85, seed=2)
          + cloud(380, 230, 170, 70, "#9a90aa", "#6a6080", op=0.85, seed=3)
          + cloud(250, 60, 140, 45, "#aaa0b8", "#7a7090", op=0.7, seed=4))
    s.add("top", f'<circle cx="{hx:.1f}" cy="{hy:.1f}" r="46" fill="#e6b8ff" opacity="0.45" filter="url(#blur8)"/>'
                 f'<ellipse cx="{hx - 18:.1f}" cy="{hy:.1f}" rx="13" ry="8" fill="#ffffff"/><ellipse cx="{hx + 18:.1f}" cy="{hy:.1f}" rx="13" ry="8" fill="#ffffff"/>'
                 f'<ellipse cx="{hx - 18:.1f}" cy="{hy:.1f}" rx="13" ry="8" fill="none" stroke="#c9a6ff" stroke-width="3"/><ellipse cx="{hx + 18:.1f}" cy="{hy:.1f}" rx="13" ry="8" fill="none" stroke="#c9a6ff" stroke-width="3"/>')
    return s.render(bg=("#5a4a7a", "#0e0a16"))


def Aurora():
    m = Light()
    s = Scene(cam_mid(scale=36, cy=420), m)
    cols = [("#6affc8", 0), ("#6ac8ff", 26), ("#d08aff", 52)]
    for col, off in cols:
        pts = [(-20, 180 + off), (120, 120 + off), (250, 220 + off), (380, 150 + off), (540, 210 + off)]
        d = smooth_path(pts)
        s.add("back", f'<path d="{d}" fill="none" stroke="{col}" stroke-width="40" opacity="0.35" filter="url(#blur8)"/>'
                      f'<path d="{d}" fill="none" stroke="{col}" stroke-width="16" opacity="0.85" stroke-linecap="round"/>'
                      f'<path d="{d}" fill="none" stroke="#ffffff" stroke-width="4" opacity="0.7" stroke-linecap="round"/>')
    s.body(PZ.DASH, (22, 60, 0), x=0.5, glow=("#6affc8", (-1, 0.2, 0.3), 0.35), rim=("#d08aff", 0.4))
    s.add("back", forms.speed_lines(20, 180, (300, 350, 400), "#bfffe8", 0.5, 6))
    s.add("top", m.particles(10, (20, 40, 490, 420)))
    return s.render(bg=("#1a4a5a", "#060a1a"))


def Mud():
    m = Earth()
    w = Water()
    s = Scene(cam_left(scale=32), m, [w])
    s.defs.append('<radialGradient id="mud" cx="0.4" cy="0.35" r="0.7"><stop offset="0" stop-color="#9a6a3a"/>'
                  '<stop offset="1" stop-color="#4a2a10"/></radialGradient>')
    s.body(PZ.THROW, TURN, glow=(m.light, (0.6, 0.8, 0.3), 0.3))
    cam = s.cam
    puddle = ellipse_pts(cam, (8.0, -2.0), 3.0, 2.4)
    s.add("back", f'<polygon points="{P(puddle)}" fill="url(#mud)" stroke="{INK}" stroke-width="6"/>')
    v, vp = s.body(PZ.STUCK, FACE_LEFT, x=8.0, z=-2.0, k=0.8, color=(0.85, 0.78, 0.7))
    fx, fy = cam.screen((8.0, 0, -2.0))[:2]
    s.add("front", f'<path d="{smooth_path([(fx - 80, fy + 6), (fx - 50, fy - 40), (fx - 10, fy - 20), (fx + 30, fy - 46), (fx + 80, fy + 4)])} Z" '
                   f'fill="url(#mud)" stroke="{INK}" stroke-width="6"/>')
    tor = vp["UpperTorso"]
    s.add("front", "".join(f'<ellipse cx="{tor[0] + dx}" cy="{tor[1] + dy}" rx="{r}" ry="{r * 0.8}" fill="#5a3a18" stroke="{INK}" stroke-width="3"/>'
                           for dx, dy, r in ((-10, -10, 16), (20, 30, 12), (-30, 50, 10))))
    s.add("front", f'<polygon points="{P(teardrop(250, 190, 34, 1, 0.3, 120, 0.15))}" fill="url(#mud)" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    rnd = random.Random(3)
    s.add("top", "".join(f'<circle cx="{rnd.uniform(200, 480):.1f}" cy="{rnd.uniform(120, 300):.1f}" r="{rnd.uniform(5, 10):.1f}" fill="#6a4220" '
                         f'stroke="{INK}" stroke-width="3"/>' for _ in range(9)))
    return s.render(bg=("#6a5a3a", "#120c06"))


def Sinkhole():
    m = Shadow()
    e = Earth()
    s = Scene(cam_left(scale=34), m, [e])
    s.body(PZ.PALM, TURN, glow=(m.light, (1, 0.3, 0.4), 0.3))
    cam = s.cam
    c = (7.5, -1.5)
    hole = ellipse_pts(cam, c, 3.0, 2.2)
    s.add("back", f'<polygon points="{P(ellipse_pts(cam, c, 4.0, 3.0))}" fill="#3a2410" opacity="0.6"/>'
                  f'<polygon points="{P(hole)}" fill="#05020a" stroke="#c9a6ff" stroke-width="6"/>')
    for a in np.linspace(0, TAU, 7)[:-1]:
        p = [cam.screen((c[0] + r * math.cos(a), 0, c[1] + r * 0.75 * math.sin(a)))[:2] for r in (3.0, 3.6, 4.3)]
        s.add("back", f'<path d="M{P(p).replace(" ", " L")}" stroke="{INK}" stroke-width="6" fill="none" stroke-linecap="round"/>')
    hx, hy = cam.screen((c[0], 0, c[1]))[:2]
    s.defs.append(f'<clipPath id="sink"><rect x="0" y="0" width="512" height="{hy + 6:.1f}"/></clipPath>')
    svg, vp = forms.stand(PZ.STUCK, FACE_LEFT, x=c[0], z=c[1], k=0.85, lift=-1.7, color=(0.85, 0.8, 0.95)).draw(cam, glow=("#8b6ad8", (0, -1, 0.5), 0.4))
    s.add("body", f'<g clip-path="url(#sink)">{svg}</g>')
    for dx in (-70, -20, 40, 80):
        s.add("front", m.spike(hx + dx, hy + 4, 90, 9, -dx / 300))
    s.add("top", m.particles(6, (200, 80, 490, 300)))
    return s.render()


def Crystal():
    m = Light()
    e = Earth()
    s = Scene(cam_left(scale=32), m, [e])
    s.defs.append('<linearGradient id="gem" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffffff"/>'
                  '<stop offset="0.4" stop-color="#ffe8a0"/><stop offset="1" stop-color="#e0902a"/></linearGradient>')
    s.body(PZ.CROUCH_CAST, TURN, glow=(m.light, (0.5, -1, 0.4), 0.35))
    cam = s.cam
    for wx, wz, h, w, lean in ((3.5, 0.5, 90, 22, -0.2), (5.5, -1.0, 170, 34, 0.0), (6.3, 0.3, 120, 26, 0.25),
                               (7.8, -2.4, 210, 40, -0.05), (9.0, -1.0, 130, 28, 0.2), (10.2, -3.8, 160, 30, 0.1)):
        x, y = cam.screen((wx, 0, wz))[:2]
        s.add("back", e.rock(x, y + 4, w * 1.1, 6, 0.4) + crystal(x, y, h, w, lean))
    s.add("back", f'<circle cx="360" cy="250" r="170" fill="#fff3b8" opacity="0.3" filter="url(#blur20)"/>')
    s.add("top", m.particles(10, (180, 40, 490, 340)))
    return s.render()


def Ink():
    m = Water()
    sh = Shadow()
    s = Scene(cam_left(scale=32), m, [sh])
    s.body(PZ.THROW, TURN, glow=("#8b6ad8", (0.6, 0.8, 0.3), 0.3))
    v, vp = s.body(PZ.COVER, FACE_LEFT, x=8.0, z=-2.0, k=0.82, color=(0.8, 0.82, 0.9))
    tor = vp["UpperTorso"]
    rnd = random.Random(5)
    splat = []
    for i in range(16):
        a = i * TAU / 16
        r = 70 if i % 2 else rnd.uniform(90, 120)
        splat.append((tor[0] - 10 + r * math.cos(a), tor[1] - 20 + r * math.sin(a) * 0.9))
    s.add("front", f'<path d="{smooth_path(splat, True)}" fill="#0a0614" opacity="0.85" stroke="#4a3a8a" stroke-width="4"/>'
                   f'<ellipse cx="{tor[0] - 40:.1f}" cy="{tor[1] - 50:.1f}" rx="16" ry="10" fill="#6a5aa8" opacity="0.8"/>')
    s.add("front", f'<polygon points="{P(teardrop(230, 200, 30, 1, 0.25, 110, 0.2))}" fill="#0a0614" stroke="#4a3a8a" stroke-width="4" stroke-linejoin="round"/>')
    s.add("top", "".join(f'<circle cx="{rnd.uniform(220, 490):.1f}" cy="{rnd.uniform(110, 420):.1f}" r="{rnd.uniform(5, 13):.1f}" '
                         f'fill="#0a0614" stroke="#4a3a8a" stroke-width="3"/>' for _ in range(12)))
    return s.render(bg=("#2a3a7a", "#06060f"))


def Eclipse():
    m = Light()
    sh = Shadow()
    s = Scene(cam_mid(scale=28, cy=460), m, [sh])
    cx, cy = 256, 125
    for i in range(24):
        a = i * TAU / 24
        L = 150 if i % 2 else 120
        s.add("sky", f'<polygon points="{P([(cx + 92 * math.cos(a - 0.08), cy + 92 * math.sin(a - 0.08)), (cx + L * math.cos(a), cy + L * math.sin(a)), (cx + 92 * math.cos(a + 0.08), cy + 92 * math.sin(a + 0.08))])}" '
                     f'fill="url(#light_up)" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    s.add("sky", f'<circle cx="{cx}" cy="{cy}" r="130" fill="#fff3b8" opacity="0.5" filter="url(#blur20)"/>'
                 f'<circle cx="{cx}" cy="{cy}" r="96" fill="#fff6c8" stroke="{INK}" stroke-width="6"/>'
                 f'<circle cx="{cx + 10}" cy="{cy - 4}" r="88" fill="#0a0614"/>'
                 f'<circle cx="{cx + 10}" cy="{cy - 4}" r="88" fill="none" stroke="#6a3ac8" stroke-width="4"/>')
    s.body(PZ.BOTH_UP, (0, 20, 0), glow=("#ffe680", (0, 1, 0.3), 0.4), rim=("#fff3b8", 0.4))
    ring = ellipse_pts(s.cam, (0.0, 0.0), 4.8, 3.2)
    s.add("back", f'<polygon points="{P(ring)}" fill="#fff3b8" opacity="0.35"/><polygon points="{P(ring)}" fill="none" stroke="#ffffff" stroke-width="5"/>')
    s.add("top", m.particles(10, (20, 200, 490, 460)))
    return s.render(bg=("#3a2a5a", "#08060e"))


def HealingSpring():
    m = Water()
    lt = Light()
    s = Scene(cam_mid(scale=36, cy=420), m, [lt])
    s.defs.append('<radialGradient id="spring" cx="0.5" cy="0.5" r="0.55"><stop offset="0" stop-color="#ffffff"/>'
                  '<stop offset="0.5" stop-color="#9ff0ff"/><stop offset="1" stop-color="#2a9ad8"/></radialGradient>')
    pool = ellipse_pts(s.cam, (0.0, 0.0), 4.6, 3.2)
    s.add("back", f'<polygon points="{P(ellipse_pts(s.cam, (0.0, 0.0), 5.4, 3.9))}" fill="#7a8a9a" stroke="{INK}" stroke-width="6"/>'
                  f'<polygon points="{P(pool)}" fill="url(#spring)" stroke="{INK}" stroke-width="5"/>'
                  f'<circle cx="256" cy="300" r="190" fill="#fff3b8" opacity="0.3" filter="url(#blur20)"/>')
    for r in (1.5, 2.8):
        s.add("back", f'<polygon points="{P(ellipse_pts(s.cam, (0.0, 0.0), r, r * 0.7))}" fill="none" stroke="#ffffff" stroke-width="3" opacity="0.8"/>')
    s.body(dict(PZ.IDLE, RightShoulder=(-20, 0, -40), LeftShoulder=(-20, 0, 40), Neck=(-15, 0, 0)), (0, 20, 0),
           glow=("#9ff0ff", (0, -1, 0.5), 0.35), rim=("#fff3b8", 0.5))
    for x, y, k in ((150, 230, 14), (370, 190, 16), (330, 300, 10), (180, 330, 11), (256, 110, 12)):
        s.add("top", plus(x, y, k))
    s.add("top", lt.particles(10, (60, 60, 460, 400)))
    return s.render(bg=("#2a7a9a", "#061420"))


# ======================= move + move crafts (cast in Arcane) =======================

from fxlib import Arcane  # noqa: E402


_CUR = [None]


def use(m=None):
    """Pick the material for a move + move scene (Arcane unless an Element is given)."""
    _CUR[0] = m or Arcane()
    return _CUR[0]


def A():
    return Arcane()


def slab(x, y, w, h, skew=0.0, fill=None, op=1.0, runes=True):
    """An upright panel standing on (x, y): a glowing wall piece in the current material."""
    fill = fill or f"url(#{_CUR[0].key}_diag)"
    runes = runes and _CUR[0].key == "arcane"  # runes are the Arcane look only
    pts = [(x - w / 2, y), (x - w / 2 + skew, y - h), (x + w / 2 + skew, y - h), (x + w / 2, y)]
    r = ""
    if runes:
        cx, cy = x + skew / 2, y - h / 2
        r = (f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{w * 0.22:.1f}" fill="none" stroke="#ffffff" stroke-width="3" opacity="0.8"/>'
             f'<path d="M{cx:.1f},{cy - w * 0.3:.1f} L{cx:.1f},{cy + w * 0.3:.1f} M{cx - w * 0.2:.1f},{cy:.1f} L{cx + w * 0.2:.1f},{cy:.1f}" '
             f'stroke="#ffffff" stroke-width="3" opacity="0.8"/>')
    return (f'<g opacity="{op}"><polygon points="{P(pts)}" fill="{fill}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
            f'<polygon points="{P([pts[0], pts[1], (pts[1][0] + w * 0.18, pts[1][1]), (pts[0][0] + w * 0.18, pts[0][1])])}" '
            f'fill="#ffffff" opacity="0.3"/>{r}</g>')


def rune_ring(cam, c, r, y=0.0, color=None):
    color = color or _CUR[0].glow
    out = f'<polygon points="{P(ellipse_pts(cam, c, r, y=y))}" fill="{color}" opacity="0.18"/>'
    for rr, w in ((r, 5), (r * 0.72, 3)):
        out += f'<polygon points="{P(ellipse_pts(cam, c, rr, y=y))}" fill="none" stroke="{color}" stroke-width="{w}"/>'
    for a in np.linspace(0, TAU, 9)[:-1]:
        x, yy = cam.screen((c[0] + r * 0.86 * math.cos(a), y, c[1] + r * 0.86 * math.sin(a)))[:2]
        out += f'<rect x="{x - 5:.1f}" y="{yy - 3:.1f}" width="10" height="6" fill="{color}" transform="rotate(45 {x:.1f} {yy:.1f})"/>'
    return out


def dotted(pts, color=None, w=6):
    color = color or _CUR[0].glow
    return (f'<path d="{smooth_path(pts)}" fill="none" stroke="{color}" stroke-width="{w}" stroke-dasharray="4 16" '
            f'stroke-linecap="round" opacity="0.85"/>')


def Mortar(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=440), m)
    b, _ = s.body(PZ.THROW, TURN)
    hand = s.sc(b.world("RightHand", (0, -0.4, 0)))
    cam = s.cam
    land = cam.screen((10.0, 0, -3.0))[:2]
    s.add("back", rune_ring(cam, (10.0, -3.0), 2.4))
    s.add("back", dotted([hand, (300, 40), (land[0] - 10, land[1] - 40)]))
    s.add("front", m.ball(330, 90, 34, 1, 0.9, 2.4))
    s.add("front", m.burst(land[0], land[1] - 10, 50, 10))
    s.body(PZ.FLUNG, FACE_LEFT, x=8.5, z=-5.0, k=0.6, lift=2.6, layer="back")
    s.add("top", m.particles(6, (200, 40, 490, 300)))
    return s.render()


def RapidFire(m=None):
    m = use(m)
    s = Scene(cam_left(scale=34), m)
    b, _ = s.body(PZ.PUNCH, TURN)
    fist = s.sc(b.world("RightHand", (0, -0.45, 0)))
    s.add("front", m.burst(fist[0] + 14, fist[1], 26, 8))
    for i, t in enumerate((0.0, 1.0, 2.0, 3.0)):
        x = fist[0] + 80 + t * 85
        y = fist[1] - 6 - t * 10 + (12 if i % 2 else -12)
        s.add("front", m.ball(x, y, 20 + t * 2, 1, -0.1, 2.4))
    s.add("top", m.particles(6, (220, 80, 490, 330)))
    return s.render()


def ClusterBomb(m=None):
    m = use(m)
    s = Scene(cam_left(scale=32), m)
    s.body(PZ.THROW, TURN)
    cx, cy = 340, 190
    s.add("back", f'<circle cx="{cx}" cy="{cy}" r="150" fill="{m.glow}" opacity="0.3" filter="url(#blur20)"/>')
    for a in np.linspace(0, TAU, 9)[:-1] + 0.2:
        s.add("front", m.ball(cx + 120 * math.cos(a), cy + 110 * math.sin(a), 16, math.cos(a), math.sin(a), 2.6))
    s.add("front", m.ball(cx, cy, 48, 1, 0, 0)
          + "".join(f'<path d="M{cx},{cy} L{cx + 46 * math.cos(a):.1f},{cy + 46 * math.sin(a):.1f}" stroke="#ffffff" stroke-width="4"/>'
                    for a in (0.4, 2.0, 3.6, 5.0)))
    return s.render()


def Turret(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30), m)
    s.body(PZ.PALM, TURN, x=-1.0)
    tx, ty = 290, 420
    tur = (f'<ellipse cx="{tx}" cy="{ty}" rx="56" ry="16" fill="{m.dark}" stroke="{INK}" stroke-width="5"/>'
           f'<rect x="{tx - 30}" y="{ty - 110}" width="60" height="110" fill="url(#{m.key}_diag)" stroke="{INK}" stroke-width="5"/>'
           f'<rect x="{tx - 22}" y="{ty - 104}" width="12" height="96" fill="#ffffff" opacity="0.35"/>'
           f'<rect x="{tx}" y="{ty - 150}" width="80" height="26" rx="8" fill="{m.edge}" stroke="{INK}" stroke-width="5"/>'
           f'<circle cx="{tx}" cy="{ty - 136}" r="38" fill="url(#{m.key}_ball)" stroke="{INK}" stroke-width="6"/>'
           + sparkle(tx - 8, ty - 146, 14))
    s.add("body", tur)
    s.body(PZ.FLUNG, FACE_LEFT, x=9.4, z=-5.0, k=0.6, lift=1.4)
    for i, t in enumerate((0.25, 0.55, 0.85)):
        s.add("front", m.ball(tx + 100 + t * 150, ty - 140 + t * 30, 16, 1, 0.2, 2.2))
    s.add("top", m.particles(6, (60, 40, 490, 260)))
    return s.render()


def Volley(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=440), m)
    b, _ = s.body(PZ.SKY, TURN)
    hand = s.sc(b.world("RightHand", (0, -0.4, 0)))
    cam = s.cam
    s.add("back", rune_ring(cam, (8.5, -2.5), 3.0))
    for i, dx in enumerate((-2.2, -1.0, 0.2, 1.4, 2.4)):
        land = cam.screen((8.5 + dx, 0, -2.5 + (i % 2) * 1.2 - 0.6))[:2]
        top = (hand[0] + 80 + i * 40, 30 + (i % 2) * 20)
        s.add("back", dotted([hand, top, land], w=4))
        t = 0.75
        s.add("front", m.ball(top[0] + (land[0] - top[0]) * t, top[1] + (land[1] - top[1]) * t, 16, land[0] - top[0], land[1] - top[1], 2.4))
    s.add("top", m.particles(6, (200, 40, 490, 300)))
    return s.render()


def Harpoon(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30), m)
    b, _ = s.body(PZ.PUNCH, TURN)
    fist = s.sc(b.world("RightHand", (0, -0.45, 0)))
    v, vp = s.body(PZ.FLUNG, FACE_LEFT, x=9.6, z=-5, k=0.6, lift=1.4, layer="back")
    tip = (vp["UpperTorso"][0] - 24, vp["UpperTorso"][1])
    s.add("front", m.rope([fist, ((fist[0] + tip[0]) / 2, fist[1] + 30), tip], 8))
    ang = math.atan2(tip[1] - fist[1], tip[0] - fist[0])
    c, sn = math.cos(ang), math.sin(ang)
    head = [(tip[0] + c * 40, tip[1] + sn * 40), (tip[0] - sn * 18, tip[1] + c * 18), (tip[0] + c * 6, tip[1] + sn * 6),
            (tip[0] + sn * 18, tip[1] - c * 18)]
    s.add("front", f'<polygon points="{P(head)}" fill="url(#{m.key}_diag)" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    s.add("back", forms.speed_lines(fist[0] + 40, tip[0] - 40, (fist[1] - 40, fist[1] + 50), m.glow, 0.4, 5))
    return s.render()


def Comet(m=None):
    m = use(m)
    s = Scene(cam_mid(scale=36, cy=380, cx=280), m)
    s.add("back", f'<polygon points="{P(teardrop(330, 210, 110, 1, -0.25, 400, 0.12, 1.1))}" fill="{m.glow}" opacity="0.45"/>'
                  f'<polygon points="{P(teardrop(330, 210, 80, 1, -0.25, 320, 0.1, 1.2))}" fill="{m.light}" opacity="0.6"/>'
                  f'<polygon points="{P(teardrop(330, 210, 50, 1, -0.25, 220, 0.0, 1.2))}" fill="#ffffff" opacity="0.6"/>')
    s.body(PZ.FLY, (70, 75, 0), x=0.5, lift=3.0, glow=(m.light, (1, 0, 0.4), 0.5), rim=(m.glow, 0.5))
    s.add("top", m.burst(445, 170, 40, 10) + m.particles(8, (20, 40, 480, 440)))
    return s.render()


def Fissure(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=440), m)
    s.body(PZ.SLAM, TURN)
    cam = s.cam
    rnd = random.Random(4)
    pts = [cam.screen((1.5 + t * 9, 0, -t * 3 + rnd.uniform(-0.4, 0.4)))[:2] for t in np.linspace(0, 1, 12)]
    d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts)
    s.add("back", f'<path d="{d}" stroke="{INK}" stroke-width="20" fill="none" stroke-linejoin="round"/>'
                  f'<path d="{d}" stroke="{m.glow}" stroke-width="30" fill="none" opacity="0.4" filter="url(#blur8)"/>'
                  f'<path d="{d}" stroke="#ffffff" stroke-width="7" fill="none" stroke-linejoin="round"/>')
    ex, ey = pts[-1]
    for k in range(6):
        s.add("front", m.spike(ex + (k - 2.5) * 18, ey + 4, rnd.uniform(70, 130), 14, (k - 2.5) * 0.15))
    s.add("front", m.burst(ex, ey - 10, 40, 10))
    s.add("top", m.particles(6, (200, 60, 490, 300)))
    return s.render()


def BounceBomb(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=440), m)
    s.body(PZ.THROW, TURN)
    cam = s.cam
    hops = [cam.screen((x, 0, z))[:2] for x, z in ((3.5, 0), (6.5, -1.5), (9.5, -3.0))]
    prev = (150, 250)
    for i, (x, y) in enumerate(hops):
        s.add("back", dotted([prev, ((prev[0] + x) / 2, min(prev[1], y) - 110 + i * 20), (x, y)], w=5))
        s.add("back", f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{46 - i * 6}" ry="{14 - i * 2}" fill="none" stroke="{m.glow}" stroke-width="5"/>'
                      f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{70 - i * 8}" ry="{20 - i * 2}" fill="none" stroke="{m.glow}" stroke-width="3" opacity="0.6"/>')
        prev = (x, y)
    s.add("front", m.ball(hops[-1][0] + 40, hops[-1][1] - 120, 40, 1, -0.5, 0))
    s.add("top", m.particles(6, (180, 60, 490, 300)))
    return s.render()


def Fortress(m=None):
    m = use(m)
    s = Scene(cam_mid(scale=30, cy=400), m)
    cam = s.cam
    s.add("back", rune_ring(cam, (0.0, 0.0), 5.2))
    walls = []
    for a in np.linspace(0, TAU, 9)[:-1] + 0.2:
        x, y, z = cam.screen((4.6 * math.cos(a), 0, 4.6 * math.sin(a)))
        walls.append((z, x, y))
    for z, x, y in sorted(walls):
        if z < 0:
            s.add("back", slab(x, y, 70, 150, 0))
    s.body(PZ.BOTH_UP, (0, 20, 0), glow=(m.light, (0, 1, 0.5), 0.35))
    for z, x, y in sorted(walls):
        if z >= 0:
            s.add("front", slab(x, y, 78, 120, 0, op=0.85))
    s.add("top", m.particles(8, (20, 20, 490, 200)))
    return s.render()


def LeapSlam(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=450), m)
    cam = s.cam
    s.add("back", rune_ring(cam, (8.0, -2.0), 3.0))
    s.add("back", dotted([cam.screen((0, 0, 0))[:2], (220, 40), (330, 130)]))
    s.body(PZ.LEAP, (20, 60, 0), x=7.0, z=-2.0, lift=6.0, glow=(m.light, (0, -1, 0.5), 0.35), rim=(m.glow, 0.4))
    gx, gy = cam.screen((8.0, 0, -2.0))[:2]
    s.add("back", f'<ellipse cx="{gx:.1f}" cy="{gy:.1f}" rx="60" ry="18" fill="#000" opacity="0.35"/>')
    s.add("back", forms.speed_lines(0, 0, ()) + "".join(
        f'<path d="M{x},{y} L{x - 20},{y - 70}" stroke="{m.glow}" stroke-width="6" stroke-linecap="round" opacity="0.6"/>'
        for x, y in ((300, 200), (340, 180), (380, 210))))
    s.add("top", m.particles(6, (40, 40, 490, 300)))
    return s.render()


def Crush(m=None):
    m = use(m)
    s = Scene(cam_mid(scale=34, cy=420), m)
    cam = s.cam
    s.add("back", rune_ring(cam, (0.0, 0.0), 4.0))
    s.body(PZ.FLUNG, (0, 80, -30), x=-6.5, z=-1.5, k=0.7, lift=1.6, layer="back")
    s.body(PZ.FLUNG, (0, -80, 30), x=6.5, z=-1.5, k=0.7, lift=1.6, layer="back")
    s.body(PZ.SLAM, (0, 0, 0), glow=(m.light, (0, -1, 0.5), 0.4))
    for x0, x1 in ((20, 110), (492, 402)):
        s.add("front", f'<path d="M{x0},{250} L{x1},{250}" stroke="{INK}" stroke-width="18" stroke-linecap="round"/>'
                       f'<path d="M{x0},{250} L{x1},{250}" stroke="{m.glow}" stroke-width="10" stroke-linecap="round"/>'
                       f'<polygon points="{P([(x1, 232), (x1 + (20 if x1 > x0 else -20), 250), (x1, 268)])}" fill="{m.glow}" stroke="{INK}" stroke-width="4"/>')
    hx, hy = cam.screen((0, 0, 0.6))[:2]
    s.add("front", m.burst(hx, hy, 36, 10))
    return s.render()


def Ram(m=None):
    m = use(m)
    s = Scene(cam_mid(scale=36, cx=200, cy=420), m)
    for dx, op in ((-5.0, 0.18), (-2.6, 0.32)):
        s.body(PZ.DASH, (22, 60, 0), x=dx, layer="back", opacity=op, outline=3)
    b, pts = s.body(dict(PZ.DASH, RightShoulder=(-40, 0, -10), LeftShoulder=(-40, 0, 10)), (25, 60, 0), x=0.5,
                    glow=(m.light, (1, 0.2, 0.4), 0.4))
    s.body(PZ.FLUNG, FACE_LEFT, x=6.5, z=-2.5, k=0.72, lift=2.2)
    tor = pts["UpperTorso"]
    s.add("front", m.burst(tor[0] + 90, tor[1] - 10, 46, 10))
    s.add("back", forms.speed_lines(10, tor[0] - 40, (tor[1] - 60, tor[1], tor[1] + 60), m.glow, 0.5, 7))
    return s.render()


def LaserOrb(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30), m)
    s.body(PZ.SKY, TURN)
    cx, cy = 330, 190
    for a in np.linspace(0, TAU, 7)[:-1] + 0.3:
        s.add("back", m.stream((cx + 50 * math.cos(a), cy + 50 * math.sin(a)), (cx + 165 * math.cos(a), cy + 165 * math.sin(a)), 14))
    s.add("front", m.ball(cx, cy, 52, 1, 0, 0) + f'<circle cx="{cx}" cy="{cy}" r="70" fill="none" stroke="#ffffff" stroke-width="4" '
                   f'stroke-dasharray="10 10" opacity="0.8"/>')
    return s.render()


def LaserGate(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30), m)
    s.body(PZ.PALM, TURN, x=-1.0)
    cam = s.cam
    p1 = cam.screen((5.0, 0, 1.0))[:2]
    p2 = cam.screen((10.0, 0, -5.0))[:2]
    v, vp = s.body(PZ.SHOCKED, FACE_LEFT, x=7.6, z=-2.0, k=0.72, layer="body")
    for x, y in (p2,):
        s.add("back", slab(x, y, 34, 200, runes=False) + sparkle(x + 2, y - 206, 16))
    for i in range(4):
        y1, y2 = p1[1] - 40 - i * 45, p2[1] - 40 - i * 42
        s.add("front", f'<path d="M{p1[0]:.1f},{y1:.1f} L{p2[0]:.1f},{y2:.1f}" stroke="{m.glow}" stroke-width="14" opacity="0.4" filter="url(#blur3)"/>'
                       f'<path d="M{p1[0]:.1f},{y1:.1f} L{p2[0]:.1f},{y2:.1f}" stroke="#ff5a8a" stroke-width="6"/>'
                       f'<path d="M{p1[0]:.1f},{y1:.1f} L{p2[0]:.1f},{y2:.1f}" stroke="#ffffff" stroke-width="2"/>')
    s.add("front", slab(p1[0], p1[1], 40, 220, runes=False) + sparkle(p1[0] + 2, p1[1] - 226, 18))
    s.add("top", m.particles(6, (200, 60, 490, 300)))
    return s.render()


def SkyBeam(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=440), m)
    s.body(PZ.SKY, TURN)
    cam = s.cam
    gx, gy = cam.screen((8.0, 0, -2.0))[:2]
    s.add("back", rune_ring(cam, (8.0, -2.0), 2.4))
    s.body(PZ.SHOCKED, FACE_LEFT, x=8.0, z=-2.0, k=0.7)
    s.add("front", m.stream((gx + 40, -40), (gx, gy - 6), 54) + m.burst(gx, gy - 6, 46, 10))
    s.add("sky", cloud(gx + 30, 20, 220, 60, "#5a5ea8", "#2a2e6a", op=1, seed=6))
    return s.render()


def TractorBeam(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30), m)
    b, _ = s.body(PZ.PULL, TURN)
    hand = s.sc(b.world("LeftHand", (0, -0.4, 0)))
    v, vp = s.body(PZ.FLUNG, (0, -70, 20), x=9.5, z=-3.0, k=0.7, lift=1.4, layer="back")
    tor = vp["UpperTorso"]
    cone = [hand, (tor[0] + 10, tor[1] - 90), (tor[0] + 30, tor[1] + 90)]
    s.add("front", f'<polygon points="{P(cone)}" fill="{m.glow}" opacity="0.35" stroke="#ffffff" stroke-width="3" stroke-linejoin="round"/>')
    for t in (0.3, 0.55, 0.8):
        x = hand[0] + (tor[0] - hand[0]) * t
        y = hand[1] + (tor[1] - hand[1]) * t
        h = 90 * t
        s.add("front", f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{8 + 6 * t:.1f}" ry="{h:.1f}" fill="none" stroke="#ffffff" stroke-width="4" opacity="0.8"/>')
    s.add("front", "".join(f'<path d="M{x},{y} L{x - 40},{y}" stroke="#ffffff" stroke-width="6" stroke-linecap="round" opacity="0.7"/>'
                           f'<polygon points="{P([(x - 44, y - 9), (x - 58, y), (x - 44, y + 9)])}" fill="#ffffff" opacity="0.8"/>'
                           for x, y in ((470, 200), (480, 300))))
    return s.render()


def Lance(m=None):
    m = use(m)
    s = Scene(cam_mid(scale=34, cx=180, cy=420), m)
    for dx, op in ((-5.0, 0.16), (-2.6, 0.3)):
        s.body(PZ.DASH, (22, 60, 0), x=dx, layer="back", opacity=op, outline=3)
    pose = dict(PZ.DASH, RightShoulder=(-80, 0, 10), RightElbow=(-5, 0, 0))
    b, pts = s.body(pose, (22, 60, 0), x=0.5, glow=(m.light, (1, 0.2, 0.4), 0.4))
    hand = s.sc(b.world("RightHand", (0, -0.45, 0)))
    s.add("front", m.stream(hand, (560, hand[1] - 50), 30))
    s.add("back", forms.speed_lines(10, pts["UpperTorso"][0] - 40, (pts["UpperTorso"][1] - 60, pts["UpperTorso"][1] + 60), m.glow, 0.5, 7))
    return s.render()


def Dome(m=None):
    m = use(m)
    s = Scene(cam_mid(scale=34, cy=420), m)
    cam = s.cam
    s.body(PZ.BOTH_UP, (0, 20, 0), glow=(m.light, (0, 1, 0.5), 0.35))
    gx, gy = cam.screen((0, 0, 0))[:2]
    R = 175
    hexes = ""
    for row in range(-4, 5):
        for col in range(-5, 6):
            x = gx + col * 38 + (row % 2) * 19
            y = gy - 30 + row * 33
            if (x - gx) ** 2 + ((y - gy) * 1.0) ** 2 < (R - 10) ** 2 and y < gy:
                hexes += (f'<polygon points="{P([(x + 17 * math.cos(a), y + 17 * math.sin(a)) for a in np.linspace(0, TAU, 7)[:-1] + math.pi / 6])}" '
                          f'fill="none" stroke="#ffffff" stroke-width="2" opacity="0.45"/>')
    s.add("front", f'<path d="M{gx - R},{gy} A{R},{R} 0 0 1 {gx + R},{gy} A{R},{R * 0.3} 0 0 1 {gx - R},{gy} Z" fill="{m.glow}" opacity="0.3" '
                   f'stroke="#ffffff" stroke-width="5"/>' + hexes
                   + f'<path d="M{gx - R + 30},{gy - 60} A{R - 30},{R - 30} 0 0 1 {gx - 40},{gy - R + 20}" stroke="#ffffff" stroke-width="10" '
                     f'fill="none" stroke-linecap="round" opacity="0.7"/>')
    for x, y, dx, dy in ((470, 120, -1, 0.6), (60, 140, 1, 0.6)):
        s.add("top", Fire().ball(x, y, 18, dx, dy, 2.2) + f'<path d="M{x + dx * 30:.1f},{y + dy * 30 + 20:.1f} l{-dx * 20:.1f},20" stroke="#ffffff" stroke-width="5" stroke-linecap="round"/>')
    s.mats.append(Fire())
    return s.render()


def GiantDrop(m=None):
    m = use(m)
    s = Scene(cam_left(scale=28, cy=450), m)
    s.body(PZ.SKY, TURN, x=-1.0)
    cam = s.cam
    gx, gy = cam.screen((9.0, 0, -3.0))[:2]
    s.add("back", rune_ring(cam, (9.0, -3.0), 3.4))
    s.body(PZ.COVER, FACE_LEFT, x=9.0, z=-3.0, k=0.7)
    s.add("front", m.ball(gx + 10, 80, 105, 0.1, 1, 0.8)
          + "".join(f'<path d="M{gx + dx},{-10} L{gx + dx},{40}" stroke="#ffffff" stroke-width="6" stroke-linecap="round" opacity="0.6"/>'
                    for dx in (-90, 110)))
    return s.render()


def Vortex(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30), m)
    s.body(PZ.PALM, TURN)
    cx, cy = 340, 230
    for i in range(3):
        s.add("back", m.rope(spiral(cx, cy, 170, 18, 1.3, 0.8, 50, 0, i * TAU / 3), 9))
    s.add("front", m.ball(cx, cy, 40, 1, 0, 0))
    s.body(PZ.FLUNG, (20, -150, 40), x=9.0, z=-5.0, k=0.5, lift=2.6, layer="front")
    s.body(PZ.FLUNG, (-20, 40, -30), x=6.4, z=-6.0, k=0.45, lift=5.0, layer="front")
    return s.render()


def RollingOrb(m=None):
    m = use(m)
    s = Scene(cam_mid(scale=30, cx=200, cy=420), m)
    b, pts = s.body(dict(PZ.LEAP, Waist=(30, 0, 0)), (40, 60, 0), x=0.5, lift=0.8)
    tor = pts["UpperTorso"]
    cx, cy, R = tor[0] + 10, tor[1] + 30, 140
    s.add("front", f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{R}" fill="{m.glow}" opacity="0.25" stroke="{INK}" stroke-width="8"/>'
                   f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{R}" fill="none" stroke="{m.core}" stroke-width="4"/>'
                   f'<path d="M{cx - 100:.1f},{cy - 40:.1f} A110,110 0 0 1 {cx - 30:.1f},{cy - 112:.1f}" stroke="#ffffff" stroke-width="12" fill="none" '
                   f'stroke-linecap="round" opacity="0.8"/>'
                   + "".join(f'<path d="M{cx + (R + 14) * math.cos(a):.1f},{cy + (R + 14) * math.sin(a):.1f} A{R + 14},{R + 14} 0 0 0 '
                             f'{cx + (R + 14) * math.cos(a - 0.6):.1f},{cy + (R + 14) * math.sin(a - 0.6):.1f}" stroke="#ffffff" stroke-width="6" '
                             f'fill="none" stroke-linecap="round" opacity="0.7"/>' for a in (2.4, 3.8)))
    s.body(PZ.FLUNG, FACE_LEFT, x=7.8, z=-3.0, k=0.6, lift=2.8)
    s.add("back", forms.speed_lines(0, cx - R - 10, (cy - 60, cy + 40), m.glow, 0.5, 7))
    return s.render()


def Cage(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=440), m)
    s.body(PZ.SKY, TURN, x=-1.0)
    cam = s.cam
    c = (8.5, -2.0)
    s.add("back", rune_ring(cam, c, 2.6))
    corners = [(c[0] + dx, c[1] + dz) for dx, dz in ((-2, -2), (2, -2), (2, 2), (-2, 2))]
    back = [p for p in corners if p[1] < c[1]]
    front = [p for p in corners if p[1] >= c[1]]
    for p in back:
        x, y = cam.screen((p[0], 0, p[1]))[:2]
        s.add("back", slab(x, y + 10, 46, 230, runes=False, op=0.8))
    s.body(PZ.STUCK, FACE_LEFT, x=c[0], z=c[1], k=0.75)
    for p in front:
        x, y = cam.screen((p[0], 0, p[1]))[:2]
        s.add("front", slab(x, y, 50, 230, runes=False, op=0.75)
              + f'<path d="M{x},{y - 300} L{x},{y - 250}" stroke="#ffffff" stroke-width="6" stroke-linecap="round" opacity="0.7"/>')
    s.add("top", m.particles(5, (200, 40, 490, 200)))
    return s.render()


def Pin(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30), m)
    b, _ = s.body(PZ.PULL, TURN)
    hand = s.sc(b.world("LeftHand", (0, -0.4, 0)))
    s.add("back", slab(450, 470, 110, 420, -10, runes=True))
    v, vp = s.body(dict(PZ.FLUNG, Waist=(10, 0, 0)), (0, -90, 0), x=10.0, z=-3.0, k=0.72, lift=1.4)
    tor = vp["UpperTorso"]
    s.add("front", m.rope([hand, ((hand[0] + tor[0]) / 2, hand[1] + 30), (tor[0] - 20, tor[1])], 10))
    s.add("front", m.burst(tor[0] + 40, tor[1] - 10, 44, 10))
    s.add("front", "".join(f'<path d="M{x1},{y1} L{x2},{y2}" stroke="{INK}" stroke-width="5"/>' for x1, y1, x2, y2 in
                           ((440, 160, 470, 120), (450, 260, 490, 270), (430, 330, 470, 360))))
    return s.render()


def Bulldozer(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30), m)
    b, _ = s.body(PZ.PALM, TURN, x=-0.5)
    cam = s.cam
    x, y = cam.screen((4.5, 0, -0.5))[:2]
    s.add("front", slab(x + 40, y, 120, 260, -20, op=0.92))
    s.add("back", forms.speed_lines(x - 40, x + 10, (y - 200, y - 120, y - 40), m.glow, 0.5, 6))
    s.body(PZ.FLUNG, FACE_LEFT, x=9.0, z=-2.0, k=0.62, lift=2.4, layer="front")
    s.body(PZ.FLUNG, (0, -70, -30), x=10.5, z=-5.0, k=0.55, lift=1.0, layer="back")
    s.add("front", m.burst(x + 120, y - 120, 30, 8))
    return s.render()


def SkyLift(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=440), m)
    b, _ = s.body(dict(PZ.SKY, RightShoulder=(-150, 0, -10)), TURN)
    hand = s.sc(b.world("RightHand", (0, -0.4, 0)))
    cam = s.cam
    gx, gy = cam.screen((8.0, 0, -2.0))[:2]
    s.add("back", f'<polygon points="{P([(gx - 60, gy), (gx - 90, -20), (gx + 90, -20), (gx + 60, gy)])}" fill="{m.glow}" opacity="0.3"/>'
                  + rune_ring(cam, (8.0, -2.0), 2.0))
    v, vp = s.body(PZ.FLUNG, FACE_LEFT, x=8.0, z=-2.0, k=0.72, lift=5.0)
    tor = vp["UpperTorso"]
    s.add("front", m.rope([hand, ((hand[0] + tor[0]) / 2, min(hand[1], tor[1]) - 60), (tor[0] - 20, tor[1])], 9))
    s.add("front", "".join(f'<path d="M{gx + dx},{gy - 40} L{gx + dx},{gy - 120}" stroke="#ffffff" stroke-width="6" stroke-linecap="round" opacity="0.7"/>'
                           f'<polygon points="{P([(gx + dx - 10, gy - 116), (gx + dx, gy - 136), (gx + dx + 10, gy - 116)])}" fill="#ffffff" opacity="0.8"/>'
                           for dx in (-70, 70)))
    return s.render()


def BomberRun(m=None):
    m = use(m)
    s = Scene(cam_mid(scale=34, cx=330, cy=420), m)
    cam = s.cam
    for i, xx in enumerate((-8.0, -5.5, -3.0)):
        gx, gy = cam.screen((xx, 0, 0.5))[:2]
        s.add("back", m.ball(gx + 20, gy - 120 + i * 20, 18, -0.2, 1, 2.6) + m.burst(gx, gy, 28 + i * 4, 8))
    b, pts = s.body(PZ.DASH, (22, 60, 0), x=0.5, glow=(m.light, (-1, 0.2, 0.3), 0.35))
    tor = pts["UpperTorso"]
    s.add("back", forms.speed_lines(10, tor[0] - 40, (tor[1] - 60, tor[1] + 60), m.glow, 0.5, 7))
    s.add("top", m.particles(8, (20, 40, 490, 300)))
    return s.render()


def Grapple(m=None):
    m = use(m)
    s = Scene(cam_left(scale=30, cy=470), m)
    ax, ay = 430, 90
    s.add("back", slab(470, 200, 90, 220, 0, runes=False))
    b, pts = s.body(dict(PZ.FLY, RightShoulder=(-150, 0, 0)), (40, 60, 0), x=2.0, lift=3.2,
                    glow=(m.light, (1, 0.5, 0.4), 0.35))
    hand = s.sc(b.world("RightHand", (0, -0.4, 0)))
    s.add("front", m.rope([hand, ((hand[0] + ax) / 2, (hand[1] + ay) / 2), (ax, ay)], 8)
          + f'<polygon points="{P([(ax - 18, ay + 10), (ax, ay - 26), (ax + 18, ay + 10)])}" fill="url(#{m.key}_diag)" stroke="{INK}" stroke-width="5"/>'
          + m.burst(ax, ay - 6, 20, 8))
    s.add("back", dotted([(40, 460), (120, 380), (hand[0] - 60, hand[1] + 80)]))
    return s.render()
