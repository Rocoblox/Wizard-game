"""Icon layouts for the eight moves an Element can be cast as (Strike, Push, Beam, Orb, Wall, Rain, Hook, Dash).
Each takes a Material and returns a Scene (more can be added before rendering)."""
import math
import random

import numpy as np

import poses as PZ
from fxlib import INK, Cam, Scene, ground_y, ring_points, P, sparkle, smooth_path, stand

CASTER_TURN = (0, 60, 0)


def speed_lines(x0, x1, ys, color="#ffffff", op=0.5, w=5):
    return "".join(f'<path d="M{x0:.1f},{y:.1f} L{x1:.1f},{y:.1f}" stroke="{color}" stroke-width="{w}" stroke-linecap="round" '
                   f'opacity="{op}"/>' for y in ys)


def victim_color(m):
    return m.tint or (0.93, 0.94, 0.96)


def strike(m, scale=36):
    """Punch that throws the Element forward as a fast projectile."""
    s = Scene(Cam(yaw=-20, pitch=10, scale=scale, cx=130, cy=410), m)
    b, pts = s.body(PZ.PUNCH, CASTER_TURN)
    fist = s.sc(b.world("RightHand", (0, -0.45, 0)))
    bx, by = fist[0] + 190, fist[1] - 22
    s.add("back", f'<circle cx="{bx:.1f}" cy="{by:.1f}" r="140" fill="{m.glow}" opacity="0.18" filter="url(#blur20)"/>')
    s.add("front", m.burst(fist[0] + 16, fist[1], 30, 8))
    s.add("front", m.ball(bx, by, 50, 1, -0.12, tail=2.6))
    s.add("front", speed_lines(fist[0] + 40, bx - 70, (by - 60, by + 58), m.glow, 0.45))
    s.add("top", m.particles(6, (260, 80, 480, 330)))
    return s


def push(m):
    """Ground pound: slam the ground and the Element bursts out in a ring."""
    s = Scene(Cam(yaw=-38, pitch=14, scale=44, cx=250, cy=350), m)
    b, pts = s.body(PZ.SLAM, (0, 0, 0), glow=(m.light, (0, -1, 0.4), 0.45), rim=(m.glow, 0.35))
    fist = b.world("RightHand", (0, -0.4, 0))
    center = (fist[0], fist[2])
    rnd = random.Random(7)
    cam = s.cam
    ring = ring_points(cam, center, 4.6)
    zc = cam.screen((center[0], 0, center[1]))
    s.add("back", f'<circle cx="256" cy="300" r="200" fill="{m.light}" opacity="0.28" filter="url(#blur20)"/>')
    s.add("back", m.ground_patch([(x, y) for x, y, _ in ring_points(cam, center, 6.0)]))
    inner = [(x, y) for x, y, _ in ring_points(cam, center, 2.4)]
    s.add("back", f'<polygon points="{P(inner)}" fill="{m.glow}" opacity="0.4" filter="url(#blur8)"/>'
                  f'<polygon points="{P(inner)}" fill="none" stroke="#ffffff" stroke-width="5" opacity="0.8"/>')
    for a in np.linspace(0, 2 * math.pi, 9)[:-1] + 0.2:
        p = [cam.screen((center[0] + r * math.cos(a + rnd.uniform(-0.12, 0.12)), 0, center[1] + r * math.sin(a)))[:2]
             for r in (0.4, 1.4, 2.4, 3.6)]
        d = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in p)
        s.add("back", f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>'
                      f'<path d="{d}" fill="none" stroke="{m.glow}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>')
    for i, (x, y, z) in enumerate(ring):
        if i % 2:
            continue
        piece = m.spike(x, y, rnd.uniform(56, 96), rnd.uniform(14, 20), (x - zc[0]) / 900, 0.85 if z < zc[2] else 1.0)
        s.add("back" if z < zc[2] else "front", piece)
    s.add("back", f'<circle cx="{zc[0]:.1f}" cy="{zc[1]:.1f}" r="46" fill="#ffffff" opacity="0.6" filter="url(#blur8)"/>')
    s.add("sky", m.particles(10, (30, 30, 480, 260)))
    return s


def beam(m):
    """Both hands push a long beam of the Element across the card."""
    s = Scene(Cam(yaw=-20, pitch=10, scale=34, cx=110, cy=410), m)
    b, pts = s.body(PZ.BEAM, CASTER_TURN, glow=(m.light, (1, 0.2, 0.4), 0.35))
    h1 = s.sc(b.world("RightHand", (0, -0.4, 0)))
    h2 = s.sc(b.world("LeftHand", (0, -0.4, 0)))
    hx, hy = (h1[0] + h2[0]) / 2 + 10, (h1[1] + h2[1]) / 2
    end = (560, hy - 40)
    s.add("front", m.stream((hx, hy), end, 46))
    s.add("front", m.burst(hx, hy, 40, 10))
    s.add("top", m.particles(6, (200, 120, 490, 360)))
    return s


def orb(m, r=82):
    """Throw a big slow ball of the Element."""
    s = Scene(Cam(yaw=-20, pitch=10, scale=34, cx=130, cy=420), m)
    b, pts = s.body(PZ.THROW, CASTER_TURN, glow=(m.light, (0.6, 0.8, 0.3), 0.3))
    hand = s.sc(b.world("RightHand", (0, -0.4, 0)))
    ox, oy = 340, 190
    arc = [(hand[0], hand[1] - 10), ((hand[0] + ox) / 2, min(hand[1], oy) - 70), (ox - r * 0.8, oy - 10)]
    s.add("back", f'<path d="{smooth_path(arc)}" fill="none" stroke="{m.glow}" stroke-width="6" stroke-dasharray="4 16" '
                  f'stroke-linecap="round" opacity="0.8"/>')
    s.add("front", m.ball(ox, oy, r, 1, 0.2, tail=0))
    s.add("top", m.particles(7, (220, 60, 490, 360)))
    return s


def wall(m):
    """Raise a wall of the Element in front of you."""
    s = Scene(Cam(yaw=-20, pitch=14, scale=32, cx=110, cy=420), m)
    b, pts = s.body(PZ.PALM, CASTER_TURN, x=-0.5, glow=(m.light, (1, 0.3, 0.4), 0.3))
    cam = s.cam
    rnd = random.Random(5)
    pieces = []
    a0, a1 = (2.6, 0, -0.6), (9.4, 0, -6.0)  # wall line running across the view, receding to the right
    for t in np.linspace(0, 1, 17):
        wp = tuple(a0[i] + (a1[i] - a0[i]) * t for i in range(3))
        x, y, z = cam.screen(wp)
        pieces.append((z, x, y))
    pieces.sort()
    s.add("back", m.ground_patch([cam.screen(p)[:2] for p in ((2.0, 0, -1.4), (3.2, 0, 0.2), (10.0, 0, -5.2), (8.8, 0, -6.8))]))
    s.add("back", f'<circle cx="360" cy="260" r="170" fill="{m.glow}" opacity="0.2" filter="url(#blur20)"/>')
    for z, x, y in pieces:
        k = 1.0 + z / 9
        s.add("front", m.wall_piece(x, y, rnd.uniform(215, 250) * k, 40 * k, k))
    s.add("top", m.particles(6, (220, 40, 490, 300)))
    return s


def rain(m, victim=True):
    """Call the Element down from the sky onto the aimed spot."""
    s = Scene(Cam(yaw=-22, pitch=16, scale=30, cx=120, cy=440), m)
    b, pts = s.body(PZ.SKY, CASTER_TURN, x=-1.0, glow=(m.light, (0.3, 1, 0.3), 0.3))
    cam = s.cam
    center = (6.0, -1.0)
    ring = [(x, y) for x, y, _ in ring_points(cam, center, 3.0)]
    s.add("back", m.ground_patch(ring))
    s.add("back", f'<polygon points="{P(ring)}" fill="none" stroke="#ff4a3a" stroke-width="5" stroke-dasharray="16 10" opacity="0.85"/>')
    if victim:
        s.body(PZ.COVER, (0, -40, 0), x=center[0], z=center[1], k=0.85, color=victim_color(m),
               glow=(m.light, (0, 1, 0.3), 0.3), layer="body")
    rnd = random.Random(11)
    hits = [(center[0] + dx, center[1] + dz) for dx, dz in ((-1.6, 0.8), (1.4, -0.6), (0.2, 1.8), (-0.6, -1.9))]
    for hx, hz in hits:
        gx, gy = cam.screen((hx, 0, hz))[:2]
        s.add("back", f'<ellipse cx="{gx:.1f}" cy="{gy:.1f}" rx="30" ry="10" fill="{m.glow}" opacity="0.8" filter="url(#blur3)"/>'
                      + m.particle(gx - 14, gy - 12, 8) + m.particle(gx + 16, gy - 8, 7))
    falls = [(300, 60), (380, 130), (450, 40), (330, 200), (430, 230), (260, 150)]
    for fx, fy in falls:
        s.add("front", m.falling(fx, fy, rnd.uniform(16, 22)))
    s.add("sky", f'<ellipse cx="380" cy="0" rx="230" ry="90" fill="{m.edge}" opacity="0.45" filter="url(#blur20)"/>')
    return s


def hook(m):
    """Lash the Element out, grab a player and pull them in."""
    s = Scene(Cam(yaw=-20, pitch=10, scale=32, cx=110, cy=420), m)
    b, pts = s.body(PZ.PULL, CASTER_TURN, x=0, glow=(m.light, (1, 0.2, 0.4), 0.3))
    v, vp = s.body(PZ.FLUNG, (0, -55, 15), x=7.0, z=-1.0, k=0.9, lift=0.6, color=victim_color(m),
                   glow=(m.light, (-1, 0.3, 0.5), 0.35))
    hand = s.sc(b.world("LeftHand", (0, -0.4, 0)))
    tor = vp["UpperTorso"]
    mid = ((hand[0] + tor[0]) / 2, (hand[1] + tor[1]) / 2 + 30)
    s.add("front", m.rope([hand, mid, (tor[0] - 30, tor[1] + 6)], 18))
    loop = [(tor[0] + 40 * math.cos(a), tor[1] + 10 + 16 * math.sin(a)) for a in np.linspace(math.pi, 3 * math.pi, 14)]
    s.add("front", m.rope(loop, 14))
    s.add("back", speed_lines(tor[0] + 40, tor[0] + 150, (tor[1] - 50, tor[1], tor[1] + 50), m.glow, 0.45, 6))
    s.add("top", m.particles(6, (180, 80, 490, 330)))
    return s


def dash(m, trail="rope"):
    """Zip forward, the Element streaming behind you."""
    s = Scene(Cam(yaw=-20, pitch=12, scale=36, cx=250, cy=420), m)
    for dx, op in ((-5.2, 0.18), (-2.8, 0.32)):
        s.body(PZ.DASH, (22, 60, 0), x=dx, layer="back", opacity=op, glow=(m.light, (0, 0, 1), 0.5), outline=3)
    b, pts = s.body(PZ.DASH, (22, 60, 0), x=0.5, glow=(m.light, (-1, 0.2, 0.3), 0.35), rim=(m.glow, 0.3))
    tor = pts["UpperTorso"]
    if trail == "rope":
        s.add("back", m.rope([(-40, tor[1] + 50), (tor[0] - 180, tor[1] + 20), (tor[0] - 60, tor[1] + 10)], 40))
    elif trail == "ground":
        cam = s.cam
        rnd = random.Random(2)
        for xx in np.linspace(-7, -0.5, 9):
            gx, gy = cam.screen((xx, 0, 0.4))[:2]
            s.add("back", m.spike(gx, gy, rnd.uniform(40, 80), 15, 0.1, 0.9))
    s.add("back", speed_lines(20, tor[0] - 40, (tor[1] - 70, tor[1] - 10, tor[1] + 60, tor[1] + 120), m.glow, 0.5, 6))
    s.add("top", m.particles(6, (40, 80, 480, 360)))
    return s


FORMS = {"Strike": strike, "Push": push, "Beam": beam, "Orb": orb, "Wall": wall, "Rain": rain, "Hook": hook, "Dash": dash}
