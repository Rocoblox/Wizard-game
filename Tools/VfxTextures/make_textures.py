"""Makes the game's own VFX textures (procedural, no third-party art).

The look follows the reference VFX pack the owner imported into Wizard Test (layered hand-drawn style:
sharp rings, crescents, shards, starburst flashes, flipbook smoke/fire, rock debris, ground cracks),
but every pixel here is generated from code.

    python Tools/VfxTextures/make_textures.py      -> Assets/VfxTextures/*.png

Textures are white/grey with alpha so particles and decals can tint them with Color.
Flipbooks are 1024x1024 in a 4x4 grid (Roblox ParticleEmitter FlipbookLayout Grid4x4).
After changing a texture: upload it again (see README) and put the new id in src/shared/Config/VfxTextures.luau.
"""
import math
import pathlib
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "Assets" / "VfxTextures"


def noise(size, scale, octaves=4, seed=0):
    """Smooth fractal value noise in 0..1."""
    rng = np.random.default_rng(seed)
    total = np.zeros((size, size), np.float32)
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        cells = max(2, int(scale * (2**o)))
        grid = rng.random((cells, cells)).astype(np.float32)
        img = Image.fromarray((grid * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
        total += amp * (np.asarray(img, np.float32) / 255.0)
        norm += amp
        amp *= 0.5
    return total / norm


def save_alpha(alpha, name, rgb=None):
    """alpha: float array 0..1. rgb: optional float array 0..1 (grey) for shading, default white."""
    a = np.clip(alpha, 0, 1)
    if rgb is None:
        rgb = np.ones_like(a)
    g = (np.clip(rgb, 0, 1) * 255).astype(np.uint8)
    img = np.dstack([g, g, g, (a * 255).astype(np.uint8)])
    Image.fromarray(img, "RGBA").save(OUT / f"{name}.png")
    print("wrote", name)


def radial(size):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2
    dx, dy = (x - c) / c, (y - c) / c
    return np.sqrt(dx * dx + dy * dy), np.arctan2(dy, dx)


# ---------- ground ----------


def crack(name, seed, branches=9):
    """Ground cracks like a spider web: bold angular lines out of a broken centre (thick in the middle, thin at
    the tips), joined by broken rings, with a light chipped lip on one side so they read as cut into the ground."""
    size = 1024
    rnd = random.Random(seed)
    dark = Image.new("L", (size, size), 0)
    lip = Image.new("L", (size, size), 0)
    dd, dl = ImageDraw.Draw(dark), ImageDraw.Draw(lip)
    c = size / 2
    rays = []  # points along each main crack, for the rings

    def seg(x, y, nx, ny, w):
        dd.line([(x, y), (nx, ny)], fill=255, width=max(1, int(w)))
        dl.line([(x - 3, y - 3), (nx - 3, ny - 3)], fill=255, width=max(1, int(w * 0.8)))

    def walk(x, y, ang, width, length, depth, out):
        home = ang
        steps = max(2, int(length / 34))
        for i in range(steps):
            ang = ang + rnd.uniform(-0.35, 0.35)
            ang += (home - ang) * 0.35  # keep heading outward: angular, not curly
            step = rnd.uniform(26, 44)
            nx, ny = x + math.cos(ang) * step, y + math.sin(ang) * step
            seg(x, y, nx, ny, width * (1 - i / steps) ** 0.8 + 1.5)
            if out is not None:
                out.append((nx, ny))
            if depth < 1 and i > 1 and rnd.random() < 0.16:
                walk(nx, ny, ang + rnd.choice([-1, 1]) * rnd.uniform(0.45, 0.9), width * 0.55, length * 0.4, depth + 1, None)
            x, y = nx, ny
            if math.hypot(x - c, y - c) > size * 0.47:
                break

    for k in range(branches):
        ang = k / branches * math.tau + rnd.uniform(-0.2, 0.2)
        pts = []
        walk(c + math.cos(ang) * 55, c + math.sin(ang) * 55, ang, rnd.uniform(20, 28), rnd.uniform(380, 470), 0, pts)
        rays.append(pts)
    # broken rings joining neighbouring cracks (spider web), not every gap
    for ring_r in (150, 270):
        for k in range(len(rays)):
            if rnd.random() < 0.65:
                p0 = min(rays[k], key=lambda p: abs(math.hypot(p[0] - c, p[1] - c) - ring_r), default=None)
                p1 = min(rays[(k + 1) % len(rays)], key=lambda p: abs(math.hypot(p[0] - c, p[1] - c) - ring_r), default=None)
                if p0 and p1:
                    mx = (p0[0] + p1[0]) / 2 + rnd.uniform(-14, 14)
                    my = (p0[1] + p1[1]) / 2 + rnd.uniform(-14, 14)
                    w = 7 if ring_r < 200 else 4
                    seg(p0[0], p0[1], mx, my, w)
                    seg(mx, my, p1[0], p1[1], w)
    dark_a = np.asarray(dark, np.float32) / 255
    lip_a = np.asarray(lip, np.float32) / 255
    r, _ = radial(size)
    n = noise(size, 6, 3, seed)
    crater = np.clip((0.15 + 0.06 * n - r) / 0.04, 0, 1)
    halo = np.asarray(dark.filter(ImageFilter.GaussianBlur(10)), np.float32) / 255
    alpha = np.maximum.reduce([dark_a, crater * 0.95, halo * 0.35, lip_a * (1 - dark_a) * 0.4])
    rgb = np.where((dark_a > 0.3) | (crater > 0.3), 0.06, np.where(lip_a > 0.3, 0.75, 0.12))
    alpha *= np.clip((1 - r) / 0.08, 0, 1)
    save_alpha(alpha, name, rgb=rgb)
    # the same cracks, white, for the hot glow that shows for a moment before they cool down
    glow = np.maximum(dark_a, halo * 0.6) * np.clip((1 - r) / 0.08, 0, 1)
    glow = np.maximum(glow, crater * 0.8)
    save_alpha(glow, name + "_glow")


def scorch(name, seed):
    """Burnt ground: an uneven sooty blotch, darkest in the middle, with flecks."""
    size = 512
    r, _ = radial(size)
    n = noise(size, 4, 5, seed)
    edge = 0.62 + 0.28 * (n - 0.5) * 2
    alpha = np.clip((edge - r) / 0.25, 0, 1) ** 1.3
    flecks = (noise(size, 40, 1, seed + 1) > 0.78) * np.clip((0.9 - r) / 0.2, 0, 1)
    alpha = np.clip(alpha * 0.9 + flecks * 0.5, 0, 1)
    save_alpha(alpha, name, rgb=np.zeros_like(alpha) + 0.05)


# ---------- shapes ----------


def ring_sharp(name):
    """Shockwave ring with a hard bright outer edge and a soft inside."""
    size = 512
    r, _ = radial(size)
    outer = np.clip((0.96 - r) / 0.015, 0, 1)
    inner = np.clip((r - 0.62) / 0.34, 0, 1) ** 2.2
    save_alpha(outer * inner, name)


def crescent(name):
    """A slash arc, tapered at both ends."""
    size = 512
    r, a = radial(size)
    span = np.clip(1 - np.abs(a + math.pi / 2) / 1.35, 0, 1)  # the arc on the top half
    band = np.clip(1 - np.abs(r - 0.78) / (0.13 * span + 1e-3), 0, 1)
    save_alpha((band**1.5) * (span**0.6), name)


def shard(name):
    """A thin sharp crystal/shard, pointing up."""
    size = 256
    img = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(img)
    d.polygon([(128, 6), (150, 150), (128, 250), (110, 140)], fill=255)
    d.polygon([(128, 6), (150, 150), (128, 140)], fill=190)  # one darker face
    a = np.asarray(img.filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
    shade = np.asarray(img, np.float32) / 255
    save_alpha((a > 0.02) * a, name, rgb=np.where(shade > 0.9, 1.0, 0.75))


def starburst(name, seed, rays=18):
    """Spiky impact flash: a hot core with uneven rays."""
    size = 512
    rnd = random.Random(seed)
    r, a = radial(size)
    spikes = np.zeros_like(r)
    for i in range(rays):
        ang = i / rays * math.tau + rnd.uniform(-0.1, 0.1)
        length = rnd.uniform(0.55, 1.0)
        width = rnd.uniform(0.03, 0.07)
        da = np.abs((a - ang + math.pi) % math.tau - math.pi)
        spikes = np.maximum(spikes, np.clip(1 - da / (width * (1 - r / length + 0.05)), 0, 1) * (r < length))
    core = np.clip(1 - r / 0.32, 0, 1) ** 1.5
    save_alpha(np.clip(spikes * np.clip(1 - r, 0, 1) ** 0.6 + core, 0, 1), name)


def spark4(name):
    """A sharp 4-point star glint."""
    size = 256
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2
    dx, dy = np.abs(x - c) / c, np.abs(y - c) / c
    cross = np.maximum(np.clip(1 - dx / 0.06 - dy, 0, 1), np.clip(1 - dy / 0.06 - dx, 0, 1))
    r = np.sqrt(dx * dx + dy * dy)
    save_alpha(np.clip(cross + np.clip(1 - r / 0.18, 0, 1) ** 2, 0, 1), name)


def swoosh(name):
    """A curved air streak (wind): thin, bright on the leading end, fading tail."""
    size = 512
    r, a = radial(size)
    t = np.clip((a + math.pi) / (1.6 * math.pi), 0, 1)  # 0..1 along most of the circle
    band = np.clip(1 - np.abs(r - 0.8) / (0.025 + 0.05 * t), 0, 1)
    save_alpha(band * t**1.8, name)


def specs(name):
    size = 64
    r, _ = radial(size)
    save_alpha(np.clip((0.75 - r) / 0.25, 0, 1), name)


# ---------- flipbooks (4x4 = 16 frames, read left to right, top to bottom) ----------


def flipbook(name, frame_fn, cell=256):
    sheet = np.zeros((cell * 4, cell * 4), np.float32)
    shade = np.zeros_like(sheet)
    for i in range(16):
        a, s = frame_fn(i / 15, cell, i)
        row, col = divmod(i, 4)
        sheet[row * cell : (row + 1) * cell, col * cell : (col + 1) * cell] = a
        shade[row * cell : (row + 1) * cell, col * cell : (col + 1) * cell] = s
    save_alpha(sheet, name, rgb=shade)


def smoke_frame(t, cell, i):
    """A puff that grows, breaks up and fades. Shaded lighter on top."""
    r, _ = radial(cell)
    n = noise(cell, 3, 5, 100)  # same noise every frame, so it evolves instead of flickering
    n2 = noise(cell, 6, 3, 200 + i // 4)
    radius = 0.6 + 0.3 * t
    body = np.clip((radius + 0.35 * (n - 0.5) - r) / 0.3, 0, 1)
    breakup = np.clip(n2 * 1.8 - t * 0.8, 0, 1)
    alpha = body * (0.5 + 0.5 * breakup) * (1 - t) ** 0.6
    y = np.mgrid[0:cell, 0:cell][0] / cell
    shade = 0.55 + 0.45 * (1 - y) * (0.6 + 0.4 * n)
    return alpha, shade


def fire_frame(t, cell, i):
    """A flame tongue: wide at the bottom, licking up to a point; over the frames it rises, thins into wisps."""
    y, x = np.mgrid[0:cell, 0:cell].astype(np.float32) / cell
    up = 1 - y  # 0 at the bottom, 1 at the top
    n = noise(cell, 4, 4, 300 + i)
    sway = (n - 0.5) * 0.45 * up
    nx = (x - 0.5 + sway) * 2
    h = up - t * 0.3  # the flame lifts off the bottom over time
    width = np.clip(1 - h / (0.95 - 0.25 * t), 0, 1) ** 0.75 * (0.75 - 0.4 * t)
    flame = np.clip((width - np.abs(nx)) / 0.14, 0, 1) * np.clip((h + 0.04) / 0.3, 0, 1) ** 0.7
    detail = np.clip(n * 1.5 - 0.15, 0, 1)
    alpha = flame * (0.6 + 0.4 * detail) * (1 - t**2.2)
    shade = np.clip(0.55 + 0.7 * flame * (1 - h), 0, 1)  # hotter (brighter) at the root
    return alpha, shade


def rocks():
    """2x2 debris rocks: angular silhouettes with a lit top face."""
    cell = 256
    sheet_a = np.zeros((512, 512), np.float32)
    sheet_s = np.zeros_like(sheet_a)
    rnd = random.Random(7)
    for i in range(4):
        img = Image.new("L", (cell, cell), 0)
        lit = Image.new("L", (cell, cell), 0)
        d, dl = ImageDraw.Draw(img), ImageDraw.Draw(lit)
        pts = []
        k = rnd.randint(6, 8)
        for j in range(k):
            ang = j / k * math.tau + rnd.uniform(-0.25, 0.25)
            rr = rnd.uniform(70, 115)
            pts.append((128 + math.cos(ang) * rr, 128 + math.sin(ang) * rr * 0.85))
        d.polygon(pts, fill=255)
        top = [p for p in pts if p[1] < 128] + [(128 + rnd.uniform(-20, 20), 120)]
        if len(top) >= 3:
            dl.polygon(top, fill=255)
        a = np.asarray(img, np.float32) / 255
        s = 0.45 + 0.4 * (np.asarray(lit, np.float32) / 255) + 0.15 * noise(cell, 10, 2, i)
        row, col = divmod(i, 2)
        sheet_a[row * cell : (row + 1) * cell, col * cell : (col + 1) * cell] = a
        sheet_s[row * cell : (row + 1) * cell, col * cell : (col + 1) * cell] = s
    save_alpha(sheet_a, "rocks_2x2", rgb=sheet_s)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    crack("crack_a", 11)
    crack("crack_b", 23, branches=7)
    scorch("scorch", 5)
    ring_sharp("ring_sharp")
    crescent("crescent")
    shard("shard")
    starburst("starburst", 3)
    spark4("spark4")
    swoosh("swoosh")
    specs("specs")
    flipbook("smoke_4x4", smoke_frame)
    flipbook("fire_4x4", fire_frame)
    rocks()


if __name__ == "__main__":
    main()
