"""Shared drawing pieces for ability icons: the card, a Scene that layers bodies and effects, and one Material per
Element that knows how to draw that Element's stuff (a ball, a ground spike, a beam, a rope, particles, a burst).
"""
import math
import random

import numpy as np

import r15
from r15 import INK, Body, Cam, pstr

TAU = 2 * math.pi


# ----- small helpers -----

def P(pts):
    return pstr(pts)


def smooth_path(pts, closed=False):
    """Catmull-Rom through the points as cubic beziers."""
    if len(pts) < 3:
        return "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts)
    p = list(pts)
    if closed:
        p = [p[-1]] + p + [p[0], p[1]]
    else:
        p = [p[0]] + p + [p[-1]]
    d = f"M{p[1][0]:.1f},{p[1][1]:.1f}"
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += f" C{c1[0]:.1f},{c1[1]:.1f} {c2[0]:.1f},{c2[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}"
    return d + (" Z" if closed else "")


def sparkle(x, y, s, color="#ffffff", op=0.95):
    return (f'<path d="M{x:.1f},{y - s:.1f} Q{x + s * 0.16:.1f},{y - s * 0.16:.1f} {x + s:.1f},{y:.1f} '
            f'Q{x + s * 0.16:.1f},{y + s * 0.16:.1f} {x:.1f},{y + s:.1f} Q{x - s * 0.16:.1f},{y + s * 0.16:.1f} '
            f'{x - s:.1f},{y:.1f} Q{x - s * 0.16:.1f},{y - s * 0.16:.1f} {x:.1f},{y - s:.1f} Z" fill="{color}" '
            f'opacity="{op}"/>')


def snowflake(x, y, s, op=0.9, color="#ffffff"):
    d = ""
    for a in [i * math.pi / 3 for i in range(6)]:
        mx, my = x + s * 0.55 * math.cos(a), y + s * 0.55 * math.sin(a)
        d += (f"M{x:.1f},{y:.1f} L{x + s * math.cos(a):.1f},{y + s * math.sin(a):.1f} "
              f"M{mx:.1f},{my:.1f} L{mx + s * 0.3 * math.cos(a + 0.8):.1f},{my + s * 0.3 * math.sin(a + 0.8):.1f} "
              f"M{mx:.1f},{my:.1f} L{mx + s * 0.3 * math.cos(a - 0.8):.1f},{my + s * 0.3 * math.sin(a - 0.8):.1f} ")
    return f'<path d="{d}" stroke="{color}" stroke-width="{max(2, s / 6):.1f}" stroke-linecap="round" fill="none" opacity="{op}"/>'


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


def bolt(pts, width=10, color="#ffe14a", core="#ffffff", glow=True):
    d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts)
    g = (f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width * 3.2:.1f}" stroke-linecap="round" '
         f'stroke-linejoin="round" opacity="0.45" filter="url(#blur8)"/>') if glow else ""
    return (g + f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{width + 5:.1f}" stroke-linecap="round" '
            f'stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width:.1f}" stroke-linecap="round" '
            f'stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{core}" stroke-width="{width * 0.4:.1f}" stroke-linecap="round" '
            f'stroke-linejoin="round"/>')


def teardrop(x, y, r, dx, dy, length, wave=0.0, taper=0.75):
    """Outline of a ball at (x, y) moving along (dx, dy), with a tapering tail behind it."""
    ln = math.hypot(dx, dy) or 1
    dx, dy = dx / ln, dy / ln
    px, py = -dy, dx
    pts = []
    for i in range(19):  # front half circle
        a = -math.pi / 2 + math.pi * i / 18
        ca, sa = math.cos(a), math.sin(a)
        pts.append((x + (dx * ca + px * sa) * r, y + (dy * ca + py * sa) * r))
    for i in range(1, 12):  # tail
        t = i / 12
        w = r * (1 - t) ** taper * (1 + wave * math.sin(t * 13))
        pts.append((x - dx * length * t - px * w, y - dy * length * t - py * w))
    pts.append((x - dx * length, y - dy * length))
    for i in range(11, 0, -1):
        t = i / 12
        w = r * (1 - t) ** taper * (1 + wave * math.sin(t * 13 + 1.7))
        pts.append((x - dx * length * t + px * w, y - dy * length * t + py * w))
    return pts


def ground_y(body):
    ys = []
    for f in ("RightFoot", "LeftFoot"):
        for dx in (-0.45, 0.45):
            for dz in (-0.5, 0.6):
                ys.append(body.world(f, (dx, -0.36, dz))[1])
    return min(ys)


def stand(pose, turn=(0, 0, 0), x=0.0, z=0.0, k=1.0, color=r15.SKIN, floor=0.0, lift=0.0):
    b = Body(pose, root=(x, 0, z), turn=turn, color=color, scale=k)
    dy = floor - ground_y(b) + lift
    return Body(pose, root=(x, dy, z), turn=turn, color=color, scale=k)


def ring_points(cam, center, r, n=72, y=0.0, ry=None):
    out = []
    for i in range(n):
        a = i * TAU / n
        out.append(cam.screen((center[0] + r * math.cos(a), y, center[1] + (ry or r) * math.sin(a))))
    return out


# ----- materials -----

class Material:
    key = "arcane"
    bg = ("#3a3ea8", "#0a0b26")
    glow = "#b9c2ff"     # rays / glows
    light = "#7f8cff"    # light thrown on bodies
    core, mid, edge, dark = "#ffffff", "#b9c2ff", "#5d6bff", "#1a1e5a"
    tint = None          # body colour change for victims hit by it

    def __init__(self, seed=1):
        self.rnd = random.Random(seed)

    def gid(self, name):
        return f"{self.key}_{name}"

    def defs(self):
        k = self.key
        return (f'<linearGradient id="{k}_up" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="{self.core}"/>'
                f'<stop offset="0.45" stop-color="{self.mid}"/><stop offset="1" stop-color="{self.edge}"/></linearGradient>'
                f'<linearGradient id="{k}_diag" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{self.core}"/>'
                f'<stop offset="0.5" stop-color="{self.mid}"/><stop offset="1" stop-color="{self.edge}"/></linearGradient>'
                f'<radialGradient id="{k}_ball" cx="0.4" cy="0.38" r="0.65"><stop offset="0" stop-color="{self.core}"/>'
                f'<stop offset="0.45" stop-color="{self.mid}"/><stop offset="1" stop-color="{self.edge}"/></radialGradient>'
                f'<linearGradient id="{k}_core" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#ffffff"/>'
                f'<stop offset="1" stop-color="{self.mid}"/></linearGradient>')

    # a ball / projectile moving along (dx, dy)
    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        circ = [(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, TAU, 40)[:-1]]
        trail = ""
        if tail:
            trail = (f'<polygon points="{P(teardrop(x, y, r * 0.9, dx, dy, r * tail, 0.0, 1.3))}" fill="{self.mid}" opacity="0.55"/>'
                     f'<polygon points="{P(teardrop(x, y, r * 0.55, dx, dy, r * tail * 0.8, 0.0, 1.3))}" fill="#ffffff" opacity="0.5"/>')
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.9:.1f}" fill="{self.glow}" opacity="0.35" filter="url(#blur20)"/>'
                + trail +
                f'<polygon points="{P(circ)}" fill="url(#{self.key}_ball)" stroke="{INK}" stroke-width="6" '
                f'stroke-linejoin="round"/>'
                f'<circle cx="{x - r * 0.3:.1f}" cy="{y - r * 0.3:.1f}" r="{r * 0.28:.1f}" fill="#ffffff" opacity="0.85"/>'
                + self.ball_extra(x, y, r, dx, dy))

    def ball_extra(self, x, y, r, dx, dy):
        rnd = self.rnd
        return "".join(sparkle(x + rnd.uniform(-1.6, 1.6) * r, y + rnd.uniform(-1.6, 1.6) * r, rnd.uniform(5, 10),
                               self.core) for _ in range(4))

    # a piece rising from the ground (ring tongues, walls)
    def spike(self, x, y, h, w, lean=0.0, scale=1.0):
        h, w = h * scale, w * scale
        tip = (x + lean * h, y - h)
        pts = [(x - w, y), tip, (x + w, y)]
        return (f'<polygon points="{P(pts)}" fill="url(#{self.key}_up)" stroke="{INK}" stroke-width="{4 * scale + 1:.1f}" '
                f'stroke-linejoin="round"/>'
                f'<path d="M{tip[0]:.1f},{tip[1]:.1f} L{x - w * 0.2:.1f},{y:.1f}" stroke="#ffffff" stroke-width="2.5" opacity="0.7"/>')

    # a straight beam from p0 to p1
    def stream(self, p0, p1, w):
        d = f"M{p0[0]:.1f},{p0[1]:.1f} L{p1[0]:.1f},{p1[1]:.1f}"
        return (f'<path d="{d}" stroke="{self.glow}" stroke-width="{w * 2.6:.1f}" stroke-linecap="round" opacity="0.4" '
                f'filter="url(#blur8)"/>'
                f'<path d="{d}" stroke="{INK}" stroke-width="{w + 8:.1f}" stroke-linecap="round"/>'
                f'<path d="{d}" stroke="{self.edge}" stroke-width="{w:.1f}" stroke-linecap="round"/>'
                f'<path d="{d}" stroke="{self.mid}" stroke-width="{w * 0.65:.1f}" stroke-linecap="round"/>'
                f'<path d="{d}" stroke="#ffffff" stroke-width="{w * 0.25:.1f}" stroke-linecap="round"/>'
                + self.stream_extra(p0, p1, w))

    def stream_extra(self, p0, p1, w):
        rnd = self.rnd
        out = ""
        for i in range(5):
            t = (i + 0.5) / 5
            x, y = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
            out += (f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{w * 0.25:.1f}" ry="{w * 0.85:.1f}" fill="none" '
                    f'stroke="#ffffff" stroke-width="3" opacity="0.55" transform="rotate({math.degrees(math.atan2(p1[1] - p0[1], p1[0] - p0[0])):.0f} {x:.1f} {y:.1f})"/>')
        return out

    # a flexible rope / whip / trail through points
    def rope(self, pts, w):
        d = smooth_path(pts)
        return (f'<path d="{d}" fill="none" stroke="{self.glow}" stroke-width="{w * 2.4:.1f}" stroke-linecap="round" '
                f'opacity="0.35" filter="url(#blur8)"/>'
                f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 7:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<path d="{d}" fill="none" stroke="{self.edge}" stroke-width="{w:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<path d="{d}" fill="none" stroke="{self.mid}" stroke-width="{w * 0.55:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<path d="{d}" fill="none" stroke="#ffffff" stroke-width="{max(2, w * 0.18):.1f}" stroke-linecap="round" '
                f'stroke-linejoin="round" opacity="0.8"/>')

    def particle(self, x, y, s):
        return sparkle(x, y, s, self.core)

    def particles(self, n, box=(30, 30, 480, 300), smin=5, smax=12):
        rnd = self.rnd
        return "".join(self.particle(rnd.uniform(box[0], box[2]), rnd.uniform(box[1], box[3]), rnd.uniform(smin, smax))
                       for _ in range(n))

    def burst(self, x, y, r, n=12):
        rnd = self.rnd
        pts = []
        for i in range(n * 2):
            a = i * TAU / (n * 2)
            rr = r * (1 if i % 2 == 0 else rnd.uniform(0.42, 0.55))
            pts.append((x + rr * math.cos(a), y + rr * math.sin(a) * 0.85))
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.3:.1f}" fill="{self.glow}" opacity="0.4" filter="url(#blur20)"/>'
                f'<polygon points="{P(pts)}" fill="url(#{self.key}_ball)" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
                f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 0.32:.1f}" fill="#ffffff" opacity="0.9"/>')

    def falling(self, x, y, s, dx=-0.35, dy=1.0):
        return self.ball(x, y, s, dx, dy, tail=3.0)

    def wall_piece(self, x, y, h, w, scale):
        return self.spike(x, y, h, w * 0.9, 0, scale)

    def ground_patch(self, pts):
        return (f'<polygon points="{P(pts)}" fill="{self.edge}" opacity="0.35"/>'
                f'<polygon points="{P(pts)}" fill="none" stroke="{self.mid}" stroke-width="4" opacity="0.7"/>')


class Fire(Material):
    key = "fire"
    bg = ("#a3361a", "#1a0608")
    glow, light = "#ffb03b", "#ff7a1a"
    core, mid, edge, dark = "#fff6c0", "#ff9a2a", "#d4200e", "#5a0d06"
    tint = (1.0, 0.78, 0.6)
    f1, f2, f3, f4 = "#e2261c", "#ff7a1a", "#ffc23a", "#fff6c0"
    ember = ("#ffd24a", "#ff5a10")

    def spike(self, x, y, h, w, lean=0.0, scale=1.0):
        h, w = h * scale, w * scale
        tip = (x + lean * h, y - h)
        return (f'<path d="M{x - w:.1f},{y:.1f} C{x - w * 1.1:.1f},{y - h * 0.45:.1f} {tip[0] - w * 0.4:.1f},{y - h * 0.7:.1f} '
                f'{tip[0]:.1f},{tip[1]:.1f} C{tip[0] + w * 0.2:.1f},{y - h * 0.6:.1f} {x + w * 1.1:.1f},{y - h * 0.4:.1f} '
                f'{x + w:.1f},{y:.1f} Z" fill="url(#{self.key}_up)" stroke="{self.dark}" stroke-width="{3.5 * scale + 1:.1f}" '
                f'stroke-linejoin="round"/>'
                f'<path d="M{x - w * 0.45:.1f},{y:.1f} C{x - w * 0.5:.1f},{y - h * 0.3:.1f} {x + lean * h * 0.5:.1f},{y - h * 0.4:.1f} '
                f'{x + lean * h * 0.55:.1f},{y - h * 0.55:.1f} C{x + w * 0.35:.1f},{y - h * 0.3:.1f} {x + w * 0.5:.1f},{y - h * 0.15:.1f} '
                f'{x + w * 0.45:.1f},{y:.1f} Z" fill="url(#{self.key}_core)"/>')

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        ln = math.hypot(dx, dy) or 1
        ux, uy = dx / ln, dy / ln
        t = tail or 0.9  # even a "still" fire ball flickers upward
        if not tail:  # flames stream upward: the ball "moves" down
            ux, uy = 0.0, 1.0
        o = (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 2:.1f}" fill="{self.glow}" opacity="0.4" filter="url(#blur20)"/>'
             f'<polygon points="{P(teardrop(x, y, r * 1.12, ux, uy, r * t * 1.25, 0.22))}" fill="{self.f1}" stroke="{self.dark}" '
             f'stroke-width="6" stroke-linejoin="round"/>'
             f'<polygon points="{P(teardrop(x + ux * r * 0.1, y + uy * r * 0.1, r * 0.85, ux, uy, r * t * 1.0, 0.25))}" fill="{self.f2}"/>'
             f'<polygon points="{P(teardrop(x + ux * r * 0.2, y + uy * r * 0.2, r * 0.6, ux, uy, r * t * 0.7, 0.2))}" fill="{self.f3}"/>'
             f'<circle cx="{x + ux * r * 0.25:.1f}" cy="{y + uy * r * 0.25:.1f}" r="{r * 0.38:.1f}" fill="{self.f4}"/>')
        return o + self.ball_extra(x, y, r, ux, uy)

    def ball_extra(self, x, y, r, dx, dy):
        rnd = self.rnd
        ln = math.hypot(dx, dy) or 1
        dx, dy = dx / ln, dy / ln
        out = ""
        for i in range(5):
            a = math.atan2(-dy, -dx) + rnd.uniform(-0.7, 0.7)
            L = r * rnd.uniform(0.7, 1.3)
            sx, sy = x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.6
            out += (f'<path d="M{sx:.1f},{sy:.1f} Q{sx + math.cos(a) * L * 0.6 + rnd.uniform(-8, 8):.1f},'
                    f'{sy + math.sin(a) * L * 0.6 + rnd.uniform(-8, 8):.1f} {sx + math.cos(a) * L:.1f},{sy + math.sin(a) * L:.1f}" '
                    f'stroke="{self.f3}" stroke-width="{rnd.uniform(4, 8):.1f}" stroke-linecap="round" fill="none" opacity="0.9"/>')
        return out

    def stream(self, p0, p1, w):
        rnd = self.rnd
        ang = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
        ux, uy = math.cos(ang), math.sin(ang)
        out = (f'<path d="M{p0[0]:.1f},{p0[1]:.1f} L{p1[0]:.1f},{p1[1]:.1f}" stroke="{self.glow}" stroke-width="{w * 2.6:.1f}" '
               f'stroke-linecap="round" opacity="0.4" filter="url(#blur8)"/>')
        L = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        n = int(L / (w * 0.55))
        for layer, col, ww in ((0, self.f1, 1.0), (1, self.f2, 0.72), (2, self.f3, 0.45)):
            for i in range(n, -1, -1):
                t = i / n
                cx, cy = p0[0] + ux * L * t, p0[1] + uy * L * t
                rr = w * ww * (0.55 + 0.25 * t) * rnd.uniform(0.85, 1.1)
                st = f' stroke="{self.dark}" stroke-width="5"' if layer == 0 else ""
                out += f'<polygon points="{P(teardrop(cx, cy, rr, ux, uy, rr * 1.8, 0.25))}" fill="{col}"{st} stroke-linejoin="round"/>'
        return out + (f'<path d="M{p0[0]:.1f},{p0[1]:.1f} L{p1[0]:.1f},{p1[1]:.1f}" stroke="{self.f4}" stroke-width="{w * 0.18:.1f}" '
                      f'stroke-linecap="round"/>')

    def particle(self, x, y, s):
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{s * 0.45:.1f}" fill="{self.ember[0]}" stroke="{self.ember[1]}" stroke-width="2"/>')

    def falling(self, x, y, s, dx=-0.35, dy=1.0):  # meteor: a rock on fire
        rnd = self.rnd
        rock = [(x + s * 0.8 * math.cos(a) * rnd.uniform(0.8, 1.1), y + s * 0.8 * math.sin(a) * rnd.uniform(0.8, 1.1))
                for a in np.linspace(0, TAU, 9)[:-1]]
        return (self.ball(x, y, s * 1.5, dx, dy, tail=3.0)
                + f'<polygon points="{P(rock)}" fill="#5a3418" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
                + f'<polygon points="{P([(px * 0.6 + x * 0.4 - s * 0.1, py * 0.6 + y * 0.4 - s * 0.1) for px, py in rock])}" fill="#ff7a1a" opacity="0.8"/>')


class Frost(Material):
    key = "frost"
    bg = ("#2a78b8", "#07122c")
    glow, light = "#bff0ff", "#5fd0ff"
    core, mid, edge, dark = "#ffffff", "#9fe6ff", "#2f8fd0", "#0d3a66"
    tint = (0.78, 0.9, 1.0)

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        if not tail:  # a big faceted ice ball
            pts = [(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, TAU, 9)[:-1]]
            facets = "".join(f'<polygon points="{P([pts[i], pts[(i + 1) % 8], (x - r * 0.2, y - r * 0.2)])}" '
                             f'fill="{c}" opacity="0.55"/>' for i, c in enumerate(["#ffffff", "#bff0ff", "#6cc8f5", "#9fe6ff"] * 2))
            return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.8:.1f}" fill="{self.glow}" opacity="0.35" filter="url(#blur20)"/>'
                    f'<polygon points="{P(pts)}" fill="url(#frost_ball)" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
                    + facets + snowflake(x - r * 0.2, y - r * 0.2, r * 0.35, 0.9))
        # an ice spear: long crystal along the direction
        ln = math.hypot(dx, dy) or 1
        dx, dy = dx / ln, dy / ln
        px, py = -dy, dx
        L = r * 3.4
        pts = [(x + dx * r * 1.4, y + dy * r * 1.4), (x + px * r * 0.55, y + py * r * 0.55),
               (x - dx * L, y - dy * L), (x - px * r * 0.55, y - py * r * 0.55)]
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.8:.1f}" fill="{self.glow}" opacity="0.3" filter="url(#blur20)"/>'
                f'<polygon points="{P(pts)}" fill="url(#frost_diag)" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
                f'<polygon points="{P([pts[0], pts[1], pts[2]])}" fill="#ffffff" opacity="0.5"/>'
                + "".join(snowflake(x - dx * L * t + self.rnd.uniform(-14, 14), y - dy * L * t + self.rnd.uniform(-14, 14),
                                    self.rnd.uniform(6, 10), 0.8) for t in (0.6, 0.9, 1.2)))

    def stream_extra(self, p0, p1, w):
        rnd = self.rnd
        out = ""
        for i in range(7):
            t = (i + 0.5) / 7
            x, y = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
            out += self.spike(x + rnd.uniform(-6, 6), y + w * 0.4, w * rnd.uniform(0.7, 1.1), w * 0.22, rnd.uniform(-0.3, 0.3))
        return out + "".join(snowflake(p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t - w, 9, 0.8)
                             for t in (0.3, 0.7))

    def particle(self, x, y, s):
        return snowflake(x, y, s * 1.3, 0.85)

    def falling(self, x, y, s, dx=-0.35, dy=1.0):  # hail chunk
        rnd = self.rnd
        pts = [(x + s * math.cos(a) * rnd.uniform(0.75, 1.1), y + s * math.sin(a) * rnd.uniform(0.75, 1.1))
               for a in np.linspace(0, TAU, 7)[:-1]]
        tail = f'<path d="M{x:.1f},{y:.1f} L{x - dx * s * 4:.1f},{y - dy * s * 4:.1f}" stroke="#dff8ff" stroke-width="{s * 0.9:.1f}" stroke-linecap="round" opacity="0.45"/>'
        return (tail + f'<polygon points="{P(pts)}" fill="url(#frost_diag)" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
                f'<polygon points="{P([pts[0], pts[1], (x, y)])}" fill="#ffffff" opacity="0.6"/>')

    def ground_patch(self, pts):
        return (f'<polygon points="{P(pts)}" fill="#dff8ff" opacity="0.75"/>'
                f'<polygon points="{P(pts)}" fill="none" stroke="#ffffff" stroke-width="4" opacity="0.8"/>')


class Lightning(Material):
    key = "zap"
    bg = ("#3b3486", "#0b0a22")
    glow, light = "#ffe14a", "#ffe14a"
    core, mid, edge, dark = "#ffffff", "#fff07a", "#ffae1a", "#5a3a00"
    tint = (1.0, 0.97, 0.82)
    spark = "#fff6b0"

    def ball_extra(self, x, y, r, dx, dy):
        rnd = self.rnd
        out = ""
        for _ in range(6):
            a = rnd.uniform(0, TAU)
            out += bolt(jag((x, y), (x + r * 1.9 * math.cos(a), y + r * 1.9 * math.sin(a)), rnd, 4, r * 0.25), 3.5, color=self.glow, glow=False)
        return out

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        if not tail:
            return super().ball(x, y, r, dx, dy, 0)
        ang = math.atan2(dy, dx)
        shape = [(1.3, 0.05), (0.1, -0.55), (0.25, -0.1), (-1.4, -0.45), (-0.2, 0.55), (-0.35, 0.12)]
        c, s_ = math.cos(ang), math.sin(ang)
        pts = [(x + (u * c - v * s_) * r * 1.2, y + (u * s_ + v * c) * r * 1.2) for u, v in shape]
        rnd = self.rnd
        trail = "".join(bolt(jag((x - c * r * 1.2, y - s_ * r * 1.2 + o), (x - c * r * 4, y - s_ * r * 4 + o * 1.8), rnd, 5, 8), 4, color=self.glow, glow=False)
                        for o in (-18, 0, 18))
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.9:.1f}" fill="{self.glow}" opacity="0.45" filter="url(#blur20)"/>' + trail
                + f'<polygon points="{P(pts)}" fill="url(#zap_diag)" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
                + sparkle(x + c * r * 0.2, y + s_ * r * 0.2, r * 0.35))

    def spike(self, x, y, h, w, lean=0.0, scale=1.0):
        rnd = self.rnd
        return (f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{w * 1.4:.1f}" ry="{w * 0.4:.1f}" fill="{self.spark}" opacity="0.6" filter="url(#blur3)"/>'
                + bolt(jag((x, y), (x + lean * h * scale, y - h * scale), rnd, 5, w * 0.7), max(3, w * 0.45 * scale), color=self.glow, glow=False))

    def stream(self, p0, p1, w):
        rnd = self.rnd
        out = (f'<path d="M{p0[0]:.1f},{p0[1]:.1f} L{p1[0]:.1f},{p1[1]:.1f}" stroke="{self.glow}" stroke-width="{w * 2.4:.1f}" '
               f'opacity="0.35" filter="url(#blur8)" stroke-linecap="round"/>')
        for k, ww in ((0, w * 0.5), (1, w * 0.25), (2, w * 0.2)):
            out += bolt(jag(p0, p1, rnd, 12, w * 0.6), ww, color=self.glow, glow=False)
        return out

    def rope(self, pts, w):
        rnd = self.rnd
        out = ""
        for i in range(len(pts) - 1):
            out += bolt(jag(pts[i], pts[i + 1], rnd, 4, w * 0.5), w * 0.55, color=self.glow, glow=i == 0)
        return out

    def particle(self, x, y, s):
        return sparkle(x, y, s, self.spark)

    def falling(self, x, y, s, dx=-0.35, dy=1.0):  # a lightning strike from the sky to this point
        rnd = self.rnd
        return (bolt(jag((x + rnd.uniform(-40, 40), -20), (x, y), rnd, 9, 22), s * 0.55, self.glow)
                + f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{s * 2.4:.1f}" ry="{s * 0.8:.1f}" fill="{self.spark}" opacity="0.8" filter="url(#blur8)"/>')


class Wind(Material):
    key = "wind"
    bg = ("#2f8a6a", "#06201a")
    glow, light = "#c8ffe6", "#8fe8b8"
    core, mid, edge, dark = "#ffffff", "#c8f7df", "#5fc79a", "#0f4030"
    tint = None

    def curl(self, x, y, r, turns=1.3, w=8, a0=0.0, flip=1):
        pts = []
        n = 30
        for i in range(n + 1):
            t = i / n
            a = a0 + flip * t * turns * TAU
            rr = r * (1 - t * 0.75)
            pts.append((x + rr * math.cos(a), y + rr * math.sin(a) * 0.8))
        d = smooth_path(pts)
        return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 6:.1f}" stroke-linecap="round"/>'
                f'<path d="{d}" fill="none" stroke="url(#wind_diag)" stroke-width="{w:.1f}" stroke-linecap="round"/>'
                f'<path d="{d}" fill="none" stroke="#ffffff" stroke-width="{w * 0.3:.1f}" stroke-linecap="round" opacity="0.8"/>')

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        out = f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.7:.1f}" fill="{self.glow}" opacity="0.3" filter="url(#blur20)"/>'
        ang = math.atan2(dy, dx)
        if tail:
            for k in range(3):
                off = (k - 1) * r * 0.55
                px, py = -math.sin(ang) * off, math.cos(ang) * off
                L = r * tail * (1.2 - abs(k - 1) * 0.3)
                out += self.gust([(x + px - math.cos(ang) * L, y + py - math.sin(ang) * L),
                                  (x + px - math.cos(ang) * L * 0.4, y + py - math.sin(ang) * L * 0.4 + 4),
                                  (x + px, y + py)], 7)
        out += (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="url(#wind_ball)" stroke="{INK}" stroke-width="6" opacity="0.92"/>'
                + self.curl(x, y, r * 0.8, 1.5, max(5, r * 0.14), ang))
        return out

    def gust(self, pts, w):
        d = smooth_path(pts)
        return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 6:.1f}" stroke-linecap="round"/>'
                f'<path d="{d}" fill="none" stroke="#e6fff4" stroke-width="{w:.1f}" stroke-linecap="round"/>')

    def spike(self, x, y, h, w, lean=0.0, scale=1.0):
        h *= scale
        pts = [(x, y), (x + w * 0.8, y - h * 0.35), (x - w * 0.6, y - h * 0.65), (x + w * 0.2 + lean * h, y - h)]
        return self.gust(pts, max(4, 6 * scale))

    def stream(self, p0, p1, w):
        rnd = self.rnd
        ang = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
        nx, ny = -math.sin(ang), math.cos(ang)
        out = (f'<path d="M{p0[0]:.1f},{p0[1]:.1f} L{p1[0]:.1f},{p1[1]:.1f}" stroke="{self.glow}" stroke-width="{w * 2.2:.1f}" '
               f'opacity="0.35" filter="url(#blur8)" stroke-linecap="round"/>')
        for k in range(5):
            off = (k - 2) * w * 0.32
            pts = []
            for i in range(9):
                t = i / 8
                wob = math.sin(t * 9 + k) * w * 0.12
                pts.append((p0[0] + (p1[0] - p0[0]) * t + nx * (off * (0.4 + t) + wob),
                            p0[1] + (p1[1] - p0[1]) * t + ny * (off * (0.4 + t) + wob)))
            out += self.gust(pts, rnd.uniform(5, 9))
        for t in (0.35, 0.7):
            out += self.curl(p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t, w * 0.55, 1.2, 6, ang)
        return out

    def rope(self, pts, w):
        return self.gust(pts, w * 0.55) + "".join(self.curl(x, y, 12, 1.1, 4) for x, y in pts[1:-1:2])

    def particle(self, x, y, s):
        a = self.rnd.uniform(0, TAU)
        return (f'<g transform="translate({x:.1f},{y:.1f}) rotate({math.degrees(a):.0f}) scale({s / 12:.2f})">'
                f'<path d="M0,-12 C9,-6 9,6 0,12 C-9,6 -9,-6 0,-12 Z" fill="#7fd06a" stroke="{INK}" stroke-width="3"/>'
                f'<path d="M0,-9 L0,10" stroke="#2c6e2a" stroke-width="2"/></g>')

    def burst(self, x, y, r, n=12):
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.2:.1f}" fill="{self.glow}" opacity="0.35" filter="url(#blur20)"/>'
                + "".join(self.curl(x + r * 0.5 * math.cos(a), y + r * 0.4 * math.sin(a), r * 0.55, 1.1, 7, a)
                          for a in np.linspace(0, TAU, 5)[:-1]))

    def falling(self, x, y, s, dx=-0.0, dy=1.0):  # a down arrow of air
        pts = [(x, y - s * 5), (x + s * 0.3, y - s * 2.5), (x, y)]
        return (self.gust(pts, s * 0.7)
                + f'<polygon points="{P([(x - s * 1.1, y - s * 1.2), (x + s * 1.1, y - s * 1.2), (x, y + s * 0.4)])}" '
                  f'fill="#e6fff4" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')

    def ground_patch(self, pts):
        return f'<polygon points="{P(pts)}" fill="#c8ffe6" opacity="0.25"/>'


class Earth(Material):
    key = "earth"
    bg = ("#7a5a30", "#1a1006")
    glow, light = "#ffcf8a", "#d9a868"
    core, mid, edge, dark = "#e8c08a", "#b0804a", "#6a4520", "#2a1808"
    tint = None

    def rock(self, x, y, r, n=8, flat=1.0):
        rnd = self.rnd
        pts = [(x + r * math.cos(a) * rnd.uniform(0.78, 1.08), y + r * flat * math.sin(a) * rnd.uniform(0.78, 1.08))
               for a in np.linspace(0, TAU, n + 1)[:-1] + rnd.uniform(0, 0.5)]
        light = [p for p in pts if p[1] < y]
        return (f'<polygon points="{P(pts)}" fill="url(#earth_diag)" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
                f'<polygon points="{P([(x - r * 0.1, y - r * 0.05)] + light)}" fill="#f0d0a0" opacity="0.35"/>'
                f'<path d="M{x - r * 0.3:.1f},{y + r * 0.1:.1f} L{x + r * 0.05:.1f},{y + r * 0.3:.1f} L{x + r * 0.1:.1f},{y + r * 0.6:.1f}" '
                f'stroke="{self.dark}" stroke-width="3" fill="none" opacity="0.7"/>')

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        rnd = self.rnd
        out = ""
        if tail:
            ang = math.atan2(dy, dx)
            for i in range(6):
                t = (i + 1) / 6
                out += (f'<circle cx="{x - math.cos(ang) * r * tail * t:.1f}" cy="{y - math.sin(ang) * r * tail * t + rnd.uniform(-8, 8):.1f}" '
                        f'r="{r * (0.6 - t * 0.4):.1f}" fill="#c9a070" opacity="{0.5 - t * 0.3:.2f}"/>')
        return out + self.rock(x, y, r, 9) + self.particle(x - r, y + r * 0.8, 8) + self.particle(x - r * 1.5, y - r * 0.5, 6)

    def spike(self, x, y, h, w, lean=0.0, scale=1.0):
        h, w = h * scale, w * scale
        tip = (x + lean * h, y - h)
        pts = [(x - w, y), (x - w * 0.5, y - h * 0.5), tip, (x + w * 0.6, y - h * 0.4), (x + w, y)]
        return (f'<polygon points="{P(pts)}" fill="url(#earth_diag)" stroke="{INK}" stroke-width="{4 * scale + 1:.1f}" stroke-linejoin="round"/>'
                f'<polygon points="{P([tip, (x + w * 0.6, y - h * 0.4), (x + w, y), (x + w * 0.1, y)])}" fill="{self.dark}" opacity="0.35"/>')

    def stream(self, p0, p1, w):  # a line of rock spikes bursting along the ground
        out = ""
        for i in range(8):
            t = (i + 0.5) / 8
            x, y = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
            out += self.spike(x, y, w * (0.9 + t * 1.6), w * (0.35 + t * 0.3), 0.1)
        return out

    def rope(self, pts, w):  # a chain of stones
        out = ""
        for i in range(len(pts) - 1):
            for t in np.linspace(0, 1, 4)[:-1]:
                out += self.rock(pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t,
                                 w * 0.6, 6)
        return out

    def particle(self, x, y, s):
        return self.rock(x, y, s * 0.7, 5)

    def burst(self, x, y, r, n=12):
        rnd = self.rnd
        out = f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{r * 1.4:.1f}" ry="{r * 0.6:.1f}" fill="#c9a070" opacity="0.6" filter="url(#blur8)"/>'
        for a in np.linspace(math.pi * 1.05, math.pi * 1.95, 6):
            out += self.rock(x + math.cos(a) * r, y + math.sin(a) * r * 0.7, rnd.uniform(8, 14), 6)
        return out

    def falling(self, x, y, s, dx=-0.35, dy=1.0):
        return self.ball(x, y, s * 1.5, dx, dy, tail=2.5)

    def wall_piece(self, x, y, h, w, scale):  # stacked stone blocks
        out = ""
        rows = 4
        for r in range(rows):
            yy = y - (r + 1) * h / rows
            off = (r % 2) * w * 0.5
            for c in (-1, 0, 1):
                bx = x + c * w + off - w * 0.5
                out += (f'<rect x="{bx:.1f}" y="{yy:.1f}" width="{w * 0.96:.1f}" height="{h / rows * 0.94:.1f}" rx="{4 * scale:.1f}" '
                        f'fill="url(#earth_diag)" stroke="{INK}" stroke-width="{3 * scale + 1:.1f}"/>')
        return out

    def ground_patch(self, pts):
        return f'<polygon points="{P(pts)}" fill="#3a2410" opacity="0.6"/>'


class Water(Material):
    key = "water"
    bg = ("#1f5fb8", "#06102a")
    glow, light = "#9fdcff", "#5ab4ff"
    core, mid, edge, dark = "#e6f8ff", "#5ab4ff", "#1a52c8", "#08245a"
    tint = (0.8, 0.9, 1.0)

    def ball_extra(self, x, y, r, dx, dy):
        rnd = self.rnd
        out = (f'<path d="M{x - r * 0.7:.1f},{y + r * 0.15:.1f} Q{x - r * 0.3:.1f},{y - r * 0.05:.1f} {x:.1f},{y + r * 0.15:.1f} '
               f'T{x + r * 0.7:.1f},{y + r * 0.15:.1f}" stroke="#ffffff" stroke-width="4" fill="none" opacity="0.75"/>')
        return out + "".join(self.particle(x + rnd.uniform(-1.8, 1.8) * r, y + rnd.uniform(-1.6, 1.6) * r, rnd.uniform(6, 10))
                             for _ in range(5))

    def spike(self, x, y, h, w, lean=0.0, scale=1.0):  # a splash tongue with a white crest
        h, w = h * scale, w * scale
        tip = (x + lean * h + w * 0.6, y - h)
        d = (f"M{x - w:.1f},{y:.1f} C{x - w:.1f},{y - h * 0.6:.1f} {tip[0] - w * 1.2:.1f},{tip[1]:.1f} {tip[0]:.1f},{tip[1]:.1f} "
             f"C{tip[0] - w * 0.2:.1f},{tip[1] + h * 0.25:.1f} {x + w:.1f},{y - h * 0.3:.1f} {x + w:.1f},{y:.1f} Z")
        return (f'<path d="{d}" fill="url(#water_up)" stroke="{INK}" stroke-width="{4 * scale + 1:.1f}" stroke-linejoin="round"/>'
                f'<path d="M{x - w * 0.6:.1f},{y - h * 0.3:.1f} C{x - w * 0.5:.1f},{y - h * 0.7:.1f} {tip[0] - w:.1f},{tip[1] + 4:.1f} '
                f'{tip[0] - 2:.1f},{tip[1] + 3:.1f}" stroke="#ffffff" stroke-width="{3 * scale + 1:.1f}" fill="none" stroke-linecap="round"/>')

    def stream_extra(self, p0, p1, w):
        rnd = self.rnd
        ang = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
        nx, ny = -math.sin(ang), math.cos(ang)
        pts = [(p0[0] + (p1[0] - p0[0]) * t + nx * math.sin(t * 14) * w * 0.15,
                p0[1] + (p1[1] - p0[1]) * t + ny * math.sin(t * 14) * w * 0.15) for t in np.linspace(0, 1, 30)]
        return (f'<path d="{smooth_path(pts)}" stroke="#ffffff" stroke-width="{w * 0.14:.1f}" fill="none" opacity="0.9"/>'
                + "".join(self.particle(p0[0] + (p1[0] - p0[0]) * t + nx * rnd.choice([-1, 1]) * w * rnd.uniform(0.7, 1.2),
                                        p0[1] + (p1[1] - p0[1]) * t + ny * rnd.choice([-1, 1]) * w * rnd.uniform(0.7, 1.2), 8)
                          for t in np.linspace(0.1, 0.95, 7)))

    def particle(self, x, y, s):
        return (f'<path transform="translate({x:.1f},{y:.1f}) scale({s / 14:.2f})" d="M0,-14 C5,-6 9,0 9,5 C9,10 5,14 0,14 '
                f'C-5,14 -9,10 -9,5 C-9,0 -5,-6 0,-14 Z" fill="url(#water_ball)" stroke="{INK}" stroke-width="3"/>')

    def falling(self, x, y, s, dx=-0.2, dy=1.0):
        return (f'<path d="M{x:.1f},{y:.1f} L{x - dx * s * 5:.1f},{y - dy * s * 5:.1f}" stroke="#bfe6ff" stroke-width="3" opacity="0.6"/>'
                + self.particle(x, y, s * 1.3))

    def wall_piece(self, x, y, h, w, scale):  # a falling sheet of water
        d = f"M{x - w * 0.55:.1f},{y - h:.1f} L{x + w * 0.55:.1f},{y - h:.1f} L{x + w * 0.6:.1f},{y:.1f} L{x - w * 0.6:.1f},{y:.1f} Z"
        lines = "".join(f'<path d="M{x + o * w:.1f},{y - h + 6:.1f} L{x + o * w:.1f},{y - 6:.1f}" stroke="#ffffff" stroke-width="2.5" '
                        f'opacity="0.7" stroke-dasharray="18 10"/>' for o in (-0.3, 0.0, 0.3))
        return (f'<path d="{d}" fill="url(#water_up)" opacity="0.92" stroke="{INK}" stroke-width="{3 * scale + 1:.1f}"/>' + lines)


class Shadow(Material):
    key = "shadow"
    bg = ("#4a2a7a", "#0a0614")
    glow, light = "#c9a6ff", "#8b6ad8"
    core, mid, edge, dark = "#3a1f6a", "#1d0f3a", "#0a0614", "#000000"
    tint = (0.72, 0.66, 0.85)

    def defs(self):
        return super().defs() + ('<radialGradient id="shadow_rim" cx="0.5" cy="0.5" r="0.5"><stop offset="0.6" stop-color="#140a28"/>'
                                 '<stop offset="0.9" stop-color="#6a3ac8"/><stop offset="1" stop-color="#c9a6ff"/></radialGradient>')

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        out = f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.9:.1f}" fill="#8b6ad8" opacity="0.35" filter="url(#blur20)"/>'
        if tail:
            out += self.rope([(x - dx * r * tail * 1.4, y - dy * r * tail * 1.4 + 18), (x - dx * r * tail * 0.7, y - 10), (x, y)], r * 0.9)
        out += (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="url(#shadow_rim)" stroke="{INK}" stroke-width="6"/>'
                f'<ellipse cx="{x - r * 0.28:.1f}" cy="{y - r * 0.05:.1f}" rx="{r * 0.14:.1f}" ry="{r * 0.09:.1f}" fill="#e6b8ff"/>'
                f'<ellipse cx="{x + r * 0.22:.1f}" cy="{y - r * 0.05:.1f}" rx="{r * 0.14:.1f}" ry="{r * 0.09:.1f}" fill="#e6b8ff"/>')
        return out

    def spike(self, x, y, h, w, lean=0.0, scale=1.0):  # a shadow tendril
        h *= scale
        rnd = self.rnd
        pts = [(x, y), (x + w * 0.8, y - h * 0.3), (x - w * 0.6, y - h * 0.65), (x + lean * h + rnd.uniform(-6, 6), y - h)]
        return self.rope(pts, max(6, w * 0.8 * scale))

    def stream(self, p0, p1, w):
        d = f"M{p0[0]:.1f},{p0[1]:.1f} L{p1[0]:.1f},{p1[1]:.1f}"
        rnd = self.rnd
        ang = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
        nx, ny = -math.sin(ang), math.cos(ang)
        wisps = ""
        for t in np.linspace(0.1, 0.9, 6):
            x, y = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
            s = rnd.choice([-1, 1])
            wisps += self.rope([(x, y + s * w * 0.3), (x + 20, y + s * w * 0.8), (x + 44, y + s * w * 0.7)], 5)
        return (f'<path d="{d}" stroke="#8b6ad8" stroke-width="{w * 2.6:.1f}" stroke-linecap="round" opacity="0.4" filter="url(#blur8)"/>'
                f'<path d="{d}" stroke="#c9a6ff" stroke-width="{w + 10:.1f}" stroke-linecap="round"/>'
                f'<path d="{d}" stroke="#5a2aa8" stroke-width="{w + 2:.1f}" stroke-linecap="round"/>'
                f'<path d="{d}" stroke="#0a0614" stroke-width="{w * 0.7:.1f}" stroke-linecap="round"/>' + wisps)

    def rope(self, pts, w):
        d = smooth_path(pts)
        return (f'<path d="{d}" fill="none" stroke="#8b6ad8" stroke-width="{w * 2.2:.1f}" stroke-linecap="round" opacity="0.35" filter="url(#blur8)"/>'
                f'<path d="{d}" fill="none" stroke="#c9a6ff" stroke-width="{w + 6:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<path d="{d}" fill="none" stroke="#2a1450" stroke-width="{w:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<path d="{d}" fill="none" stroke="#5a2aa8" stroke-width="{max(2, w * 0.25):.1f}" stroke-linecap="round" opacity="0.8"/>')

    def particle(self, x, y, s):
        return sparkle(x, y, s, "#d8c0ff")

    def burst(self, x, y, r, n=12):
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.3:.1f}" fill="#8b6ad8" opacity="0.45" filter="url(#blur20)"/>'
                + "".join(self.spike(x, y, r * 1.1, 10, math.cos(a) * 0.9) for a in np.linspace(0.3, math.pi - 0.3, 5))
                + f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 0.4:.1f}" fill="url(#shadow_rim)" stroke="{INK}" stroke-width="4"/>')

    def falling(self, x, y, s, dx=-0.35, dy=1.0):  # dark stars
        return (f'<path d="M{x:.1f},{y:.1f} L{x - dx * s * 4:.1f},{y - dy * s * 4:.1f}" stroke="#8b6ad8" stroke-width="{s * 0.8:.1f}" '
                f'stroke-linecap="round" opacity="0.5"/>' + sparkle(x, y, s * 1.4, "#2a1450", 1) + sparkle(x, y, s * 0.8, "#c9a6ff", 1))

    def wall_piece(self, x, y, h, w, scale):  # a hanging dark veil
        d = (f"M{x - w * 0.6:.1f},{y - h:.1f} L{x + w * 0.6:.1f},{y - h:.1f} C{x + w * 0.7:.1f},{y - h * 0.5:.1f} "
             f"{x + w * 0.3:.1f},{y - h * 0.3:.1f} {x + w * 0.55:.1f},{y:.1f} L{x - w * 0.55:.1f},{y:.1f} "
             f"C{x - w * 0.2:.1f},{y - h * 0.4:.1f} {x - w * 0.8:.1f},{y - h * 0.6:.1f} {x - w * 0.6:.1f},{y - h:.1f} Z")
        return f'<path d="{d}" fill="#1d0f3a" opacity="0.88" stroke="#8b6ad8" stroke-width="{3 * scale + 1:.1f}"/>'


class Light(Material):
    key = "light"
    bg = ("#a88a2a", "#1a1406")
    glow, light = "#fff3b8", "#ffe680"
    core, mid, edge, dark = "#ffffff", "#fff2a0", "#ffb21a", "#5a3a00"
    tint = None

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        if not tail:
            return super().ball(x, y, r, dx, dy, 0)
        ang = math.atan2(dy, dx)
        c, s_ = math.cos(ang), math.sin(ang)
        L = r * 3.2

        def tr(u, v):
            return (x + (u * c - v * s_), y + (u * s_ + v * c))
        head = [tr(r * 1.1, 0), tr(-r * 0.2, -r * 0.6), tr(0, 0), tr(-r * 0.2, r * 0.6)]
        shaft = f'M{tr(0, 0)[0]:.1f},{tr(0, 0)[1]:.1f} L{tr(-L, 0)[0]:.1f},{tr(-L, 0)[1]:.1f}'
        fl = "".join(f'<polygon points="{P([tr(-L + k * 18, 0), tr(-L - 16 + k * 18, sgn * 20), tr(-L + 10 + k * 18, sgn * 4)])}" '
                     f'fill="#fff6c8" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>' for k in (0, 1) for sgn in (-1, 1))
        return (f'<path d="{shaft}" stroke="{self.glow}" stroke-width="{r:.1f}" opacity="0.45" filter="url(#blur8)"/>'
                f'<path d="{shaft}" stroke="{INK}" stroke-width="13" stroke-linecap="round"/>'
                f'<path d="{shaft}" stroke="#ffe680" stroke-width="7" stroke-linecap="round"/>' + fl
                + f'<polygon points="{P(head)}" fill="url(#light_ball)" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
                + sparkle(*tr(r * 0.2, 0), r * 0.5))

    def ball_extra(self, x, y, r, dx, dy):
        out = ""
        for i in range(8):
            a = i * TAU / 8
            out += (f'<path d="M{x + math.cos(a) * r * 1.15:.1f},{y + math.sin(a) * r * 1.15:.1f} '
                    f'L{x + math.cos(a) * r * (1.6 if i % 2 else 1.9):.1f},{y + math.sin(a) * r * (1.6 if i % 2 else 1.9):.1f}" '
                    f'stroke="#fff6c8" stroke-width="5" stroke-linecap="round" opacity="0.9"/>')
        return out + sparkle(x, y, r * 0.5, "#ffffff")

    def spike(self, x, y, h, w, lean=0.0, scale=1.0):  # a pillar of light
        h, w = h * scale, w * scale * 0.5
        return (f'<rect x="{x - w * 2:.1f}" y="{y - h:.1f}" width="{w * 4:.1f}" height="{h:.1f}" fill="{self.glow}" opacity="0.35" filter="url(#blur8)"/>'
                f'<rect x="{x - w:.1f}" y="{y - h:.1f}" width="{w * 2:.1f}" height="{h:.1f}" rx="{w:.1f}" fill="url(#light_up)" '
                f'stroke="{INK}" stroke-width="{3 * scale + 1:.1f}"/>'
                + sparkle(x, y - h, w * 1.8, "#ffffff"))

    def particle(self, x, y, s):
        return sparkle(x, y, s, "#fffbe0")

    def falling(self, x, y, s, dx=-0.35, dy=1.0):  # falling star
        return (f'<path d="M{x:.1f},{y:.1f} L{x - dx * s * 5:.1f},{y - dy * s * 5:.1f}" stroke="#fff3b8" stroke-width="{s * 0.9:.1f}" '
                f'stroke-linecap="round" opacity="0.6"/>' + star(x, y, s * 1.4))

    def wall_piece(self, x, y, h, w, scale):  # a glowing panel
        return (f'<rect x="{x - w * 0.5:.1f}" y="{y - h:.1f}" width="{w:.1f}" height="{h:.1f}" rx="6" fill="#fff6c8" opacity="0.55" '
                f'stroke="#fff3b8" stroke-width="{3 * scale + 1:.1f}"/>'
                f'<path d="M{x - w * 0.3:.1f},{y - h * 0.8:.1f} L{x + w * 0.1:.1f},{y - h * 0.9:.1f}" stroke="#ffffff" stroke-width="5" '
                f'stroke-linecap="round" opacity="0.8"/>')


class Arcane(Material):
    """Moves without an Element (move + move crafts) are cast in Arcane."""
    key = "arcane"

    def particle(self, x, y, s):
        return sparkle(x, y, s, "#dfe3ff")


def star(x, y, s, fill="url(#light_ball)", stroke=INK):
    pts = []
    for i in range(10):
        r = s if i % 2 == 0 else s * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((x + r * math.cos(a), y + r * math.sin(a)))
    return f'<polygon points="{P(pts)}" fill="{fill}" stroke="{stroke}" stroke-width="3.5" stroke-linejoin="round"/>'


MATERIALS = {"Fire": Fire, "Frost": Frost, "Lightning": Lightning, "Wind": Wind, "Earth": Earth, "Water": Water,
             "Shadow": Shadow, "Light": Light, "Arcane": Arcane}


# ----- the scene and the card -----

class Scene:
    def __init__(self, cam, mat, mats=()):
        self.cam = cam
        self.m = mat
        self.mats = [mat] + [m for m in mats if m.key != mat.key]
        self.layers = {k: [] for k in ("sky", "back", "body", "front", "top")}
        self.defs = []

    def add(self, layer, svg):
        self.layers[layer].append(svg)

    def body(self, pose, turn=(0, 60, 0), x=0.0, z=0.0, k=1.0, color=r15.SKIN, glow=None, rim=None, lift=0.0,
             layer="body", opacity=1.0, outline=5.0, floor=0.0):
        b = stand(pose, turn=turn, x=x, z=z, k=k, color=color, lift=lift, floor=floor)
        if glow is None:
            glow = (self.m.light, (0.8, 0.2, 0.5), 0.25)
        svg, pts = b.draw(self.cam, glow=glow, rim=rim, outline=outline)
        if opacity < 1:
            svg = f'<g opacity="{opacity}">{svg}</g>'
        self.add(layer, svg)
        return b, pts

    def sc(self, p):
        return self.cam.screen(p)[:2]

    def render(self, bg=None):
        m = self.m
        bg = bg or m.bg
        defs = "".join(x.defs() for x in self.mats) + "".join(self.defs)
        rays = "".join(f'<polygon points="256,-40 {256 + 700 * math.cos(a):.1f},560 {256 + 700 * math.cos(a + 0.08):.1f},560" '
                       f'fill="{m.glow}" opacity="0.06"/>' for a in np.linspace(0.3, 2.8, 9))
        body = "".join("".join(self.layers[k]) for k in ("sky", "back", "body", "front", "top"))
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
            f'{defs}</defs><g clip-path="url(#card)"><rect width="512" height="512" fill="url(#bg)"/>{rays}'
            f'{body}<rect width="512" height="512" fill="url(#vig)"/></g>'
            '<rect x="3" y="3" width="506" height="506" rx="38" fill="none" stroke="#ffffff" stroke-opacity="0.18" '
            'stroke-width="3"/></svg>')
