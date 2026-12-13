"""Looks for two Elements mixed (a Reaction), used by the 3-Element crafts: Reaction + move.

mix_for(["Fire", "Frost"]) -> a Material that draws like its main Element in the Reaction's colours, with the second
Element added as an accent (sparks, arcs, curls, rocks...). It keeps the main Element's key so its gradients still work.
"""
import math
import random

import numpy as np

from fxlib import (INK, P, TAU, Earth, Fire, Frost, Light, Lightning, Shadow, Water, Wind, bolt, jag, sparkle)
from specials import DarkFire, cloud


class SteamBase(Wind):
    """Steam: puffy white clouds instead of air curls."""
    core, mid, edge, dark = "#ffffff", "#ece8f2", "#b8b4c4", "#4a4458"
    glow, light = "#ffd0b0", "#ff9a5a"

    def puff(self, x, y, r, seed=1):
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.6:.1f}" fill="{self.glow}" opacity="0.3" filter="url(#blur20)"/>'
                + cloud(x, y, r * 2.2, r * 1.2, self.core, self.edge, op=0.96, seed=seed))

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        out = ""
        if tail:
            for k in (3, 2, 1):
                out += self.puff(x - dx * r * 0.9 * k, y - dy * r * 0.9 * k, r * (0.35 + 0.12 * (3 - k)), seed=k + 20)
        return out + self.puff(x, y, r * 0.75, seed=5)

    def stream(self, p0, p1, w):
        out = (f'<path d="M{p0[0]:.1f},{p0[1]:.1f} L{p1[0]:.1f},{p1[1]:.1f}" stroke="{self.glow}" stroke-width="{w * 2.2:.1f}" '
               f'opacity="0.35" filter="url(#blur8)" stroke-linecap="round"/>')
        for i in range(6):
            t = i / 5
            out += self.puff(p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t, w * (0.45 + 0.35 * t), seed=i + 40)
        return out

    def burst(self, x, y, r, n=12):
        return self.puff(x, y, r * 0.6, seed=9)

    def spike(self, x, y, h, w, lean=0.0, scale=1.0):
        return self.puff(x + lean * h * scale * 0.5, y - h * scale * 0.45, max(10, w * scale * 1.1), seed=int(x) % 50)

    def wall_piece(self, x, y, h, w, scale):
        return self.puff(x, y - h * scale * 0.5, w * scale * 0.85, seed=int(x) % 50)

    def rope(self, pts, w):
        out = ""
        for i, (x, y) in enumerate(pts):
            out += self.puff(x, y, w * 0.9, seed=i + 60)
        return out

    def falling(self, x, y, s, dx=-0.35, dy=1.0):
        return (f'<path d="M{x:.1f},{y:.1f} L{x - dx * s * 4:.1f},{y - dy * s * 4:.1f}" stroke="#ffffff" stroke-width="{s * 0.5:.1f}" '
                f'stroke-linecap="round" opacity="0.45"/>' + self.puff(x, y, s * 0.8, seed=int(x) % 50))

    def particle(self, x, y, s):
        return (f'<path d="M{x:.1f},{y + s:.1f} q{-s * 0.6:.1f},{-s:.1f} 0,{-s * 2:.1f}" stroke="#ffffff" stroke-width="{max(2, s * 0.35):.1f}" '
                f'fill="none" stroke-linecap="round" opacity="0.8"/>')


class Prism_(Frost):
    """Prism: clear ice that splits light into a rainbow."""

    def stream(self, p0, p1, w):
        out = super().stream(p0, p1, w * 0.8)
        ang = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
        nx, ny = -math.sin(ang), math.cos(ang)
        for i, c in enumerate(RAINBOW):
            o = (i - 2) * w * 0.16
            out += (f'<path d="M{p0[0] + nx * o:.1f},{p0[1] + ny * o:.1f} L{p1[0] + nx * o * 2.2:.1f},{p1[1] + ny * o * 2.2:.1f}" '
                    f'stroke="{c}" stroke-width="{max(2, w * 0.12):.1f}" stroke-linecap="round" opacity="0.85"/>')
        return out

    def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
        out = ""
        for i, c in enumerate(RAINBOW):
            a = math.atan2(dy, dx) + math.pi + (i - 2) * 0.16
            out += (f'<path d="M{x:.1f},{y:.1f} L{x + r * 3.2 * math.cos(a):.1f},{y + r * 3.2 * math.sin(a):.1f}" stroke="{c}" '
                    f'stroke-width="{max(3, r * 0.14):.1f}" stroke-linecap="round" opacity="0.8"/>')
        return out + super().ball(x, y, r, dx, dy, tail)


class LavaBase(Earth):
    """Lava: dark crusted rock with glowing cracks."""

    def wall_piece(self, x, y, h, w, scale):  # dark crust blocks with glowing seams
        out = f'<rect x="{x - w * 1.5:.1f}" y="{y - h:.1f}" width="{w * 3:.1f}" height="{h:.1f}" fill="#ff7a1a" opacity="0.9"/>'
        rows = 4
        for r in range(rows):
            yy = y - (r + 1) * h / rows
            off = (r % 2) * w * 0.5
            for c in (-1, 0, 1):
                bx = x + c * w + off - w * 0.5
                out += (f'<rect x="{bx:.1f}" y="{yy:.1f}" width="{w * 0.86:.1f}" height="{h / rows * 0.84:.1f}" rx="{5 * scale:.1f}" '
                        f'fill="#3a1a0e" stroke="{INK}" stroke-width="{2 * scale + 1:.1f}"/>')
        return (f'<rect x="{x - w * 1.6:.1f}" y="{y - h - 6:.1f}" width="{w * 3.2:.1f}" height="{h + 6:.1f}" fill="#ff8a1a" opacity="0.35" '
                f'filter="url(#blur8)"/>' + out)

    def rock(self, x, y, r, n=8, flat=1.0):
        rnd = self.rnd
        pts = [(x + r * rnd.uniform(0.85, 1.1) * math.cos(a), y + r * flat * rnd.uniform(0.85, 1.1) * math.sin(a))
               for a in np.linspace(0, TAU, n + 1)[:-1]]
        crust = [(x + (px - x) * 0.55 + r * 0.2, y + (py - y) * 0.45 + r * 0.25) for px, py in pts[: max(3, n // 2)]]
        a0 = rnd.uniform(0, TAU)
        cracks = ""
        for k in range(3):
            a = a0 + k * 2.1 + rnd.uniform(-0.4, 0.4)
            mx, my = x + r * 0.4 * math.cos(a + 0.4), y + r * 0.4 * flat * math.sin(a + 0.4)
            cracks += (f'<path d="M{x + r * 0.1:.1f},{y:.1f} L{mx:.1f},{my:.1f} L{x + r * 0.85 * math.cos(a):.1f},{y + r * 0.85 * flat * math.sin(a):.1f}" '
                       f'stroke="#fff0a0" stroke-width="{max(1.5, r * 0.07):.1f}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
        return (f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * 1.5:.1f}" fill="#ff6a1a" opacity="0.35" filter="url(#blur8)"/>'
                f'<polygon points="{P(pts)}" fill="url(#earth_diag)" stroke="{INK}" stroke-width="{max(3, r * 0.08):.1f}" stroke-linejoin="round"/>'
                + cracks +
                f'<polygon points="{P(crust)}" fill="#3a1a0a" opacity="0.75"/>')


RAINBOW = ("#ff6a6a", "#ffd84a", "#6aff8a", "#6ac8ff", "#b07aff")


def _accent(acc, x, y, r, n, rnd):
    """The second Element around a point."""
    if isinstance(acc, SteamBase):
        return "".join(acc.puff(x + r * rnd.uniform(-1.3, 1.3), y + r * rnd.uniform(-1.4, 0.6), max(7, r * 0.22), rnd.randint(1, 99))
                       for _ in range(max(1, n // 2)))
    if isinstance(acc, Lightning):
        out = ""
        for _ in range(max(2, n // 2)):
            a = rnd.uniform(0, TAU)
            out += bolt(jag((x + r * 0.6 * math.cos(a), y + r * 0.6 * math.sin(a)),
                            (x + r * 1.5 * math.cos(a), y + r * 1.5 * math.sin(a)), rnd, 4, max(4, r * 0.12)),
                        max(3, r * 0.06), acc.mid, glow=False)
        return out
    if isinstance(acc, Wind):
        out = ""
        for k in range(2):
            a = rnd.uniform(0, TAU)
            out += acc.curl(x + r * 1.2 * math.cos(a), y + r * 1.0 * math.sin(a), max(10, r * 0.35), 1.2,
                            max(4, r * 0.08), a, 1 if k else -1)
        return out
    if isinstance(acc, Earth):
        return "".join(acc.rock(x + r * rnd.uniform(-1.4, 1.4), y + r * rnd.uniform(-1.3, 1.1), max(5, r * rnd.uniform(0.1, 0.18)), 6)
                       for _ in range(n))
    return "".join(acc.particle(x + r * rnd.uniform(-1.5, 1.5), y + r * rnd.uniform(-1.4, 1.2), max(5, r * rnd.uniform(0.12, 0.22)))
                   for _ in range(n))


def make_mix(name, main_cls, acc_cls, **palette):
    class Mix(main_cls):
        def __init__(self, seed=1):
            super().__init__(seed)
            self.acc = acc_cls(seed + 7)
            self.arnd = random.Random(seed + 3)
            for k, v in palette.items():
                setattr(self, k, v)

        def defs(self):
            return super().defs() + self.acc.defs()

        def ball(self, x, y, r, dx=1.0, dy=0.0, tail=2.2):
            return super().ball(x, y, r, dx, dy, tail) + _accent(self.acc, x, y, r, 8 if getattr(self, "acc_more", False) else 5, self.arnd)

        def stream(self, p0, p1, w):
            out = super().stream(p0, p1, w)
            for t in (0.3, 0.6, 0.9):
                out += _accent(self.acc, p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t, w * 1.2, 2, self.arnd)
            return out

        def rope(self, pts, w):
            out = super().rope(pts, w)
            for p in pts[1::max(1, len(pts) // 3)]:
                out += _accent(self.acc, p[0], p[1], w * 1.6, 2, self.arnd)
            return out

        def spike(self, x, y, h, w, lean=0.0, scale=1.0):
            out = super().spike(x, y, h, w, lean, scale)
            if getattr(self, "acc_more", False):  # rocks at the foot of every piece
                rr = max(6, w * scale * 0.55)
                out += self.acc.rock(x - w * scale * 0.5, y - rr * 0.4, rr, 7) + self.acc.rock(x + w * scale * 0.6, y - rr * 0.3, rr * 0.75, 6)
            elif self.arnd.random() < 0.35:
                out += _accent(self.acc, x + lean * h * scale * 0.7, y - h * scale * 0.7, w * scale * 1.2, 1, self.arnd)
            return out

        def burst(self, x, y, r, n=12):
            return super().burst(x, y, r, n) + _accent(self.acc, x, y, r, 3, self.arnd)

        def falling(self, x, y, s, dx=-0.35, dy=1.0):
            return super().falling(x, y, s, dx, dy) + _accent(self.acc, x, y, s, 2, self.arnd)

        def wall_piece(self, x, y, h, w, scale):
            out = super().wall_piece(x, y, h, w, scale)
            if self.arnd.random() < 0.4:
                out += _accent(self.acc, x, y - h * scale * 0.6, w * scale * 1.3, 1, self.arnd)
            return out

        def particle(self, x, y, s):
            if self.arnd.random() < 0.45:
                if isinstance(self.acc, Wind) and not isinstance(self.acc, SteamBase):  # a little air curl, not a leaf
                    return self.acc.curl(x, y, max(6, s * 0.9), 1.1, max(2.5, s * 0.3), self.arnd.uniform(0, TAU))
                return self.acc.particle(x, y, s)
            if isinstance(self, Wind) and not isinstance(self, SteamBase):  # sand / dust grain
                return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{s * 0.45:.1f}" fill="{self.mid}" stroke="{INK}" stroke-width="2"/>'
            if isinstance(self, Prism_):
                c = RAINBOW[int(x + y) % 5]
                return sparkle(x, y, s, c)
            return super().particle(x, y, s)

    Mix.__name__ = name
    return Mix


# palette pieces
REACTIONS = {
    ("Fire", "Frost"): make_mix("Steam", SteamBase, Fire, core="#ffffff", mid="#ece8f2", edge="#a8a2b8", dark="#4a4458",
                                glow="#ffc8a0", light="#ff9a5a", bg=("#7a4a52", "#160a10")),
    ("Fire", "Lightning"): make_mix("Plasma", Lightning, Fire, core="#ffffff", mid="#ff9af0", edge="#c03ad8", dark="#4a0a5a",
                                    glow="#ff8af0", light="#e05aff", spark="#ffd0f8", bg=("#8a2a6a", "#14061a")),
    ("Fire", "Wind"): make_mix("Firestorm", Fire, Wind),
    ("Earth", "Fire"): make_mix("Lava", LavaBase, Fire, core="#fff0a0", mid="#ff8a1a", edge="#b0200e", dark="#3a1a0a",
                                glow="#ffb03b", light="#ff6a1a", bg=("#8a2a10", "#140404"), tint=(1.0, 0.75, 0.6)),
    ("Fire", "Water"): make_mix("Geyser", Water, SteamBase, glow="#ffe0c0", light="#9fcfff", bg=("#3a5a9a", "#120a14")),
    ("Fire", "Shadow"): make_mix("DarkFlame", DarkFire, Shadow),
    ("Fire", "Light"): make_mix("SolarFlare", Fire, Light, core="#ffffff", mid="#ffd84a", edge="#ff9a1a", glow="#fff3b8",
                                light="#ffcf4a", bg=("#c88a1a", "#1a1004"), f1="#ff9a1a", f2="#ffc83a", f3="#ffe680",
                                f4="#ffffff", ember=("#ffffff", "#ffd84a")),
    ("Frost", "Lightning"): make_mix("CrystalShock", Frost, Lightning, bg=("#2a5aa8", "#0a0a26"), tint=(1.0, 0.97, 0.82)),
    ("Frost", "Wind"): make_mix("Blizzard", Frost, Wind, bg=("#5a8ac0", "#0a1a30")),
    ("Earth", "Frost"): make_mix("Glacier", Frost, Earth, mid="#a8e6f0", edge="#2a7aa0", bg=("#3a7a9a", "#08161c"), acc_more=True),
    ("Frost", "Water"): make_mix("Freeze", Water, Frost, core="#ffffff", mid="#c8f6ff", edge="#5ab8e8", dark="#14507a",
                                 glow="#e8fdff", light="#9fe6ff", bg=("#3a9ad0", "#06182c"), tint=(0.8, 0.92, 1.0)),
    ("Frost", "Shadow"): make_mix("Frostbite", Frost, Shadow, mid="#b49aff", edge="#5a2ac8", dark="#1a0a4a", glow="#c0a0ff",
                                  light="#8a6aff", bg=("#3a1a6a", "#08041a"), tint=(0.75, 0.7, 1.0)),
    ("Frost", "Light"): make_mix("Prism", Prism_, Light, mid="#e0f4ff", edge="#7aa8ff", glow="#fff6d8", bg=("#3a6ab8", "#0a0e28")),
    ("Lightning", "Wind"): make_mix("Storm", Lightning, Wind, mid="#e0ecff", edge="#7a9aff", glow="#cfe0ff", light="#a8c0ff",
                                  spark="#e8f0ff", bg=("#3a3e52", "#0a0a12"), tint=(0.88, 0.92, 1.0)),
    ("Earth", "Lightning"): make_mix("Magnet", Lightning, Earth, core="#ffffff", mid="#ff9a9a", edge="#d8343a", dark="#4a0a10",
                                     glow="#ffe14a", light="#ff6a5a", bg=("#6a2a3a", "#12060a"), tint=(1.0, 0.85, 0.85)),
    ("Lightning", "Water"): make_mix("ChainShock", Lightning, Water, bg=("#1f4fa8", "#06102a")),
    ("Earth", "Wind"): make_mix("Sandstorm", Wind, Earth, core="#fff6e0", mid="#f0d09a", edge="#c8964a", dark="#4a3010",
                                glow="#ffe0a8", light="#e0b070", bg=("#a87a40", "#1a0e04")),
    ("Earth", "Water"): make_mix("Mud", Water, Earth, core="#c89a6a", mid="#8a5a2a", edge="#4a2a10", dark="#2a1404",
                                 glow="#d9a868", light="#b08050", bg=("#6a5a3a", "#120c06"), tint=(0.85, 0.75, 0.65)),
    ("Earth", "Light"): make_mix("Crystal", Frost, Earth, core="#ffffff", mid="#ffe8a0", edge="#e0902a", dark="#5a3a00",
                                 glow="#fff3b8", light="#ffd060", bg=("#a88a2a", "#1a1406"), tint=None),
    ("Lightning", "Shadow"): make_mix("BlackThunder", Lightning, Shadow, core="#e4deff", mid="#b9aaff", edge="#7850e6",
                                      dark="#08060e", glow="#b9aaff", light="#785ae6", spark="#e4deff",
                                      bg=("#2a1a5a", "#06040e"), tint=(0.8, 0.72, 1.0)),
    ("Light", "Lightning"): make_mix("Laser", Light, Lightning, core="#ffece1", mid="#ff4623", edge="#e1120c", dark="#100202",
                                     glow="#ff6a4a", light="#ff2d19", spark="#ffd0c0", bg=("#6a0a0a", "#100202"),
                                     tint=(1.0, 0.55, 0.5)),
    ("Water", "Wind"): make_mix("Hurricane", Wind, Water, core="#f5fcff", mid="#cde8f5", edge="#4696c8", dark="#1a2e3e",
                                glow="#cde8f5", light="#6eafd7", bg=("#2a5a7a", "#081420"), tint=(0.85, 0.92, 1.0)),
    ("Shadow", "Wind"): make_mix("Smoke", Wind, Shadow, core="#e4e2ee", mid="#b9b6c8", edge="#787096", dark="#16161c",
                                 glow="#b9b6c8", light="#8278a5", bg=("#3a3848", "#0a0a0e"), tint=(0.75, 0.73, 0.8)),
    ("Light", "Wind"): make_mix("Aurora", Wind, Light, core="#ebfff5", mid="#96ebff", edge="#50f5aa", dark="#0e2830",
                                glow="#96ebff", light="#6ef0be", bg=("#0e4a4a", "#04101a"), tint=(0.75, 1.0, 0.88)),
    ("Earth", "Shadow"): make_mix("Sinkhole", Earth, Shadow, core="#ded6ff", mid="#a58ce1", edge="#6846b2", dark="#100c10",
                                  glow="#a58ce1", light="#7856d2", bg=("#3a2a5a", "#08060c"), tint=(0.78, 0.72, 0.95)),
    ("Shadow", "Water"): make_mix("Ink", Water, Shadow, core="#c8ccf0", mid="#766ec4", edge="#3a3276", dark="#07070c",
                                  glow="#766ec4", light="#5a50aa", bg=("#22204a", "#05050a"), tint=(0.6, 0.6, 0.85)),
    ("Light", "Water"): make_mix("HealingSpring", Water, Light, core="#fffff2", mid="#cdf4ff", edge="#60ceff", dark="#123a58",
                                 glow="#ffe296", light="#ffe296", bg=("#2a7aa8", "#081a2a"), tint=(0.95, 1.0, 1.0)),
    ("Light", "Shadow"): make_mix("Eclipse", Shadow, Light, glow="#ffe680", bg=("#3a2a5a", "#08060e")),
}


def mix_for(elements):
    return REACTIONS[tuple(sorted(elements))]()
