"""Water flipbooks for the Phase C water spells (Docs/VfxReference/PHASE_C_BRIEF.md), procedural (numpy).

    python Tools/VfxTextures/make_water.py [splash] [drops]   -> Assets/VfxTextures/*.png (+ _preview/)

  splash   water_splash_8x8.png   8x8 OneShot (128 px frames). A real splash seen from the side: on frame one it is
                                  already a full-size dense white sheet of water bursting up and out of the bottom
                                  middle (a crown: two horns of water at the sides, a column in the middle), which
                                  tears into jets and streaking droplets that arc over and fall back with gravity,
                                  thinning to a sparse rain of drops. Thick water is white (foam), thin sheets and
                                  single drops are light grey, so a blue tint shows on the edges and the foam stays
                                  white. The origin (where the water comes from) is low in the cell (about 72 % down):
                                  put the particle centre about a third of its size above the surface.
  drops    water_drops_2x2.png    2x2 (FlipbookMode Random, 128 px frames): a round drop with a bright rim and a
                                  specular glint, a stretched falling drop (tear), a cluster of small drops, and a
                                  flat splat ring. For droplets that fall with gravity.

Why not the old SprayBurst (blender_spray.py): it starts as a tiny dot (fades *in*, against look rule 2), it is one
flat white fuzz with no thick/thin shading (nothing for a tint to work on) and only 16 frames.
"""
import math
import pathlib
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from make_textures2 import blur  # noqa: E402
from pack_flipbook2 import bleed, preview  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "Assets" / "VfxTextures"
PREV = OUT / "_preview"


def save(name, grey, alpha, cells):
    alpha = np.clip(alpha, 0, 1)
    rgb = np.repeat(np.clip(grey, 0, 1)[..., None], 3, axis=2)
    s = alpha.shape[0] // cells
    for r in range(cells):
        for c in range(cells):
            sl = (slice(r * s, (r + 1) * s), slice(c * s, (c + 1) * s))
            rgb[sl] = bleed(rgb[sl], alpha[sl])
    img = Image.fromarray((np.dstack([rgb, alpha]) * 255 + 0.5).astype(np.uint8), "RGBA")
    img.save(OUT / f"{name}.png", optimize=True)
    PREV.mkdir(exist_ok=True)
    preview(img, PREV / f"{name}.png")
    print("wrote", name, img.size)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------------------------------------- splash

def splash():
    """Jets, not fuzz: ~40 ligaments of water (a crown of two horns, a central column, a low skirt), each a chain
    of particles thrown the same way at different speeds (so it draws one continuous curved jet, thick and white at
    its root, a big drop at its tip). Over time the chains break into separate drops that fall with gravity."""
    rng = np.random.default_rng(11)
    S = 256  # working size of one frame (downsampled to 128)
    FR = 64
    T0, T1 = 0.1, 0.64  # simulated seconds at the first / last frame (frame one is already full size)
    G = 19.0 * 2.25  # gravity (half-cell units / s^2); x and y run -1..1 over the cell
    OY = -0.5  # where the water comes from (low in the cell)

    jets = []  # (angle from vertical in degrees, max speed, thickness)
    for side in (-1, 1):
        for _ in range(11):  # the crown horns
            jets.append((side * rng.uniform(14, 40), rng.uniform(3.4, 4.4), rng.uniform(0.8, 1.2)))
        for _ in range(6):  # the low skirt
            jets.append((side * rng.uniform(55, 76), rng.uniform(2.2, 3.1), rng.uniform(0.9, 1.3)))
    for _ in range(7):  # the central column
        jets.append((rng.uniform(-7, 7), rng.uniform(4.8, 6.2), rng.uniform(1.0, 1.5)))

    vx, vy, size, brk = [], [], [], []
    for ang, vmax, th in jets:
        m = 70
        frac = np.sort(rng.uniform(0.18, 1.0, m))
        a = np.radians(ang + rng.normal(0, 2.2, m))
        v = vmax * frac
        vx.append(np.sin(a) * v)
        vy.append(np.cos(a) * v)
        sz = th * (1.5 - 0.9 * frac)  # thick at the root
        sz[-2:] = th * 2.4  # a heavy drop at the tip
        size.append(sz)
        brk.append(rng.uniform(0, 1, m))  # when this piece of the chain separates
    vx = np.concatenate(vx)
    vy = np.concatenate(vy)
    size = np.concatenate(size)
    brk = np.concatenate(brk)
    # loose spray between the jets
    n = 900
    a = np.radians(rng.uniform(-70, 70, n))
    v = rng.uniform(1.2, 4.0, n)
    vx = np.concatenate([vx, np.sin(a) * v]) * 1.5
    vy = np.concatenate([vy, np.cos(a) * v]) * 1.5
    size = np.concatenate([size, rng.uniform(0.35, 0.7, n)])
    brk = np.concatenate([brk, rng.uniform(0, 0.4, n)])

    cells = 8
    sheet_grey = np.zeros((128 * cells, 128 * cells), np.float32)
    sheet_alpha = np.zeros_like(sheet_grey)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    nx = (xx / (S - 1)) * 2 - 1
    ny = 1 - (yy / (S - 1)) * 2
    edge = smooth(1.0, 0.82, np.maximum(np.abs(nx), np.abs(ny)))  # soft fade at the cell border, no hard cut

    def to_px(x, y):
        return (x * 0.5 + 0.5) * (S - 1), (0.5 - y * 0.5) * (S - 1)

    for f in range(FR):
        k = f / (FR - 1)
        t = T0 + (T1 - T0) * k
        layers = [np.zeros((S, S), np.float32) for _ in range(3)]  # fine / mid / big drops
        ss = 7
        for j in range(ss):
            tt = max(t - 0.02 * j / (ss - 1), 0.0)  # motion-blur shutter
            x = vx * tt
            y = OY + vy * tt - 0.5 * G * tt * tt
            # broken-off pieces: a chain thins out (pieces vanish) as it breaks up, the rest are drops
            keep = (brk > 0.7 * k) | (size > 1.9)
            landed = (y < OY - 0.02) & (vy - G * tt < 0)
            px, py = to_px(x, y)
            ok = keep & ~landed & (px > 1) & (px < S - 2) & (py > 1) & (py < S - 2)
            w = size / ss * (1.0 - 0.4 * k)
            for li, (lo, hi) in enumerate(((0, 0.8), (0.8, 1.7), (1.7, 9))):
                sel = ok & (size >= lo) & (size < hi)
                np.add.at(layers[li], (py[sel].astype(int), px[sel].astype(int)), w[sel])
        shrink = 1 - 0.35 * k
        d = blur(layers[0], 1.1 * shrink) * 2.6 + blur(layers[1], 1.7 * shrink) * 2.2 + blur(layers[2], 2.6 * shrink) * 2.0
        # the foam mass at the root in the first frames
        cx, cy = to_px(0.0, OY + 0.1 + 0.12 * k)
        rr = (0.22 + 0.2 * k) * S / 2
        foam = np.exp(-(((xx - cx) / (rr * 1.5)) ** 2 + ((yy - cy) / rr) ** 2) * 2.0) * max(0.0, 1 - k * 2.2) * 1.6
        dens = d + foam
        mist = blur(dens, 6 + 6 * k) * 0.45 * (1 - k) ** 1.5
        alpha = 1 - np.exp(-dens * 1.7)
        alpha = np.maximum(alpha, np.clip(mist, 0, 0.18))
        if k > 0.8:
            alpha *= 1 - smooth(0.8, 1.0, k)
        alpha *= edge
        # shading: thick water white (foam), thin sheets and single drops light grey (the tint shows there)
        grey = 0.6 + 0.4 * smooth(0.3, 2.4, dens)
        gy, gx = np.gradient(blur(dens, 1.5))
        grey += np.clip((gy + gx * 0.6) * 0.6, -0.14, 0.14)  # light from the top left
        grey = np.where(dens < 0.04, 0.8, grey)
        a = alpha.reshape(128, 2, 128, 2).mean(axis=(1, 3))
        g = grey.reshape(128, 2, 128, 2).mean(axis=(1, 3))
        r0, c0 = (f // cells) * 128, (f % cells) * 128
        sheet_alpha[r0 : r0 + 128, c0 : c0 + 128] = a
        sheet_grey[r0 : r0 + 128, c0 : c0 + 128] = g
    save("water_splash_8x8", sheet_grey, sheet_alpha, cells)


# ------------------------------------------------------------------------------------------------- drops

def drops():
    S = 256
    rng = np.random.default_rng(5)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    x = (xx - S / 2) / (S / 2)
    y = (yy - S / 2) / (S / 2)

    def drop(cx, cy, rx, ry, glint=True):
        """A water drop: clear middle, bright rim, a hard glint up-left. Returns (grey, alpha)."""
        d = np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2)
        body = smooth(1.0, 0.86, d)
        rim = np.exp(-((d - 0.86) / 0.09) ** 2)
        a = body * 0.55 + rim * 0.45
        g = 0.7 + 0.3 * rim
        if glint:
            gd = np.sqrt(((x - cx + rx * 0.35) / (rx * 0.22)) ** 2 + ((y - cy + ry * 0.38) / (ry * 0.16)) ** 2)
            gl = smooth(1.0, 0.4, gd)
            a = np.maximum(a, gl)
            g = np.maximum(g, gl)
        return g, np.clip(a, 0, 1)

    frames = []
    # 0: round drop
    frames.append(drop(0, 0.05, 0.62, 0.66))
    # 1: falling tear: round bottom, a tail streaking up
    g, a = drop(0, 0.32, 0.36, 0.4)
    tail = smooth(0.13, 0.02, np.abs(x) / np.clip(0.35 * (y + 0.85) / 1.15, 0.02, None) * 0.13) * smooth(-0.88, -0.4, y)
    tail *= y < 0.3
    a = np.maximum(a, tail * 0.75)
    g = np.maximum(g, tail * 0.85)
    frames.append((g, a))
    # 2: cluster of small drops
    g = np.zeros((S, S), np.float32)
    a = np.zeros((S, S), np.float32)
    for _ in range(7):
        cx, cy = rng.uniform(-0.55, 0.55, 2)
        r = rng.uniform(0.12, 0.26)
        g2, a2 = drop(cx, cy, r, r * 1.08)
        g = np.where(a2 > a, g2, g)
        a = np.maximum(a, a2)
    frames.append((g, a))
    # 3: flat splat ring (a drop hitting the ground), seen a little from above
    d = np.sqrt((x / 0.8) ** 2 + (y / 0.42) ** 2)
    ring = np.exp(-((d - 0.8) / 0.12) ** 2)
    ang = np.arctan2(y, x)
    ring *= 0.6 + 0.4 * np.cos(ang * 9) ** 2
    a = np.clip(ring + smooth(0.6, 0.2, d) * 0.25, 0, 1)
    g = 0.72 + 0.28 * ring
    frames.append((g, a))

    grey = np.zeros((S, S), np.float32)
    alpha = np.zeros((S, S), np.float32)
    for i, (g, a) in enumerate(frames):
        a = a.reshape(128, 2, 128, 2).mean(axis=(1, 3))
        g = g.reshape(128, 2, 128, 2).mean(axis=(1, 3))
        a[:4, :] = 0
        a[-4:, :] = 0
        a[:, :4] = 0
        a[:, -4:] = 0
        r0, c0 = (i // 2) * 128, (i % 2) * 128
        grey[r0 : r0 + 128, c0 : c0 + 128] = g
        alpha[r0 : r0 + 128, c0 : c0 + 128] = a
    save("water_drops_2x2", grey, alpha, 2)


if __name__ == "__main__":
    which = sys.argv[1:] or ["splash", "drops"]
    if "splash" in which:
        splash()
    if "drops" in which:
        drops()
