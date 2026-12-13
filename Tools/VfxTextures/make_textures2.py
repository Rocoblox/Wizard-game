"""Second set of procedural VFX textures for the portfolio-reel overhaul (Docs/VfxReference/VFX_OVERHAUL_PLAN.md).

    python Tools/VfxTextures/make_textures2.py [name ...]     -> Assets/VfxTextures/*.png (+ _preview.png)

  electric   electric_splash_4x4.png   branching electric splash burst, 4x4 OneShot (256 px frames)
  star       star_flash4.png           crisp 4-point star flash, thin long rays, hot core (512)
  slash      slash_gradient.png        slash/trail strip: hard bright head on the right, thin streaky tail (1024x256)
  rune       rune_circle.png           magic circle / area warning ring, thin lines, no letters (1024)
  glow       glow_soft.png             soft radial glow with a tight hot core (512)
  embers     ember_specks_2x2.png      2x2 flipbook of ember / spark shapes (256 px frames)

All white/greyscale with alpha (tinted in game). Brighter grey = hotter; the hot cores are pure white and fully
opaque. Transparent pixels carry the colour of their neighbours (bleed) because Roblox has no premultiplied alpha,
and flipbook frames are padded inside their cells.
"""
import math
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from pack_flipbook2 import bleed, preview  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "Assets" / "VfxTextures"
PREV = ROOT / "Assets" / "VfxTextures" / "_preview"


def blur(img, sigma):
    """Gaussian blur through the FFT (wraps around; callers keep content away from the edges)."""
    h, w = img.shape
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    k = np.exp(-2 * (math.pi**2) * (sigma**2) * (fx * fx + fy * fy))
    return np.real(np.fft.ifft2(np.fft.fft2(img) * k)).astype(np.float32)


def grid(size):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2
    return (x - c) / c, (y - c) / c


def save(name, grey, alpha, cells=1):
    """grey/alpha 0..1 float arrays. Bleeds colour per cell, writes the PNG and a checker preview."""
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
    preview(img if img.size[0] == img.size[1] else img.resize((img.size[0], img.size[0])), PREV / f"{name}.png")
    print("wrote", name, img.size)


def lines_mask(size, segs, ss=4):
    """Anti-aliased polyline mask. segs: list of (points[(x,y) in px], width px, value)."""
    big = Image.new("F", (size * ss, size * ss), 0.0)
    d = ImageDraw.Draw(big)
    for pts, wdt, val in segs:
        p = [(x * ss, y * ss) for x, y in pts]
        wi = max(1, int(round(wdt * ss)))
        d.line(p, fill=float(val), width=wi, joint="curve")
        for x, y in p:  # round caps
            r = wi / 2
            d.ellipse([x - r, y - r, x + r, y + r], fill=float(val))
    return np.asarray(big.resize((size, size), Image.BOX), np.float32)


# ---------- 5. ElectricSplash (4x4, 256 px frames) ----------


def bolt(rng, a, b, rough, depth):
    """Midpoint displacement between points a and b: a jagged lightning path."""
    pts = [np.array(a, np.float32), np.array(b, np.float32)]
    for _ in range(depth):
        new = [pts[0]]
        for p, q in zip(pts[:-1], pts[1:]):
            m = (p + q) / 2
            d = q - p
            n = np.array([-d[1], d[0]])
            m = m + n * rng.normal(0, rough)
            new += [m, q]
        pts = new
        rough *= 0.55
    return pts


def electric():
    S = 256
    pad = 8
    inner = S - 2 * pad
    c = inner / 2
    rng0 = np.random.default_rng(7)
    # main arms: fixed directions and lengths, re-jittered every frame (electricity flickers)
    arms = []
    for i in range(7):
        ang = i / 7 * 2 * math.pi + rng0.uniform(-0.35, 0.35)
        arms.append((ang, rng0.uniform(0.72, 0.98)))
    sheet_a = np.zeros((1024, 1024), np.float32)
    sheet_g = np.zeros((1024, 1024), np.float32)
    for f in range(16):
        rng = np.random.default_rng(100 + f)
        grow = min(1.0, (f + 1) / 3)  # full length by frame 3
        life = max(0.0, 1 - max(0, f - 3) / 12)  # thins out from frame 4 to 15
        keep = 1.0 if f < 6 else max(0.0, 1 - (f - 5) / 10)  # fraction of segments left (breaks up)
        segs = []
        for ang, ln in arms:
            R = c * 0.84 * ln * grow
            end = (c + math.cos(ang) * R, c + math.sin(ang) * R)
            path = bolt(rng, (c, c), end, 0.18, 5)
            w = 1.0 + 2.2 * life
            for j in range(len(path) - 1):
                if rng.random() > keep and j > 2:
                    continue
                t = j / (len(path) - 1)
                segs.append(([tuple(path[j]), tuple(path[j + 1])], w * (1 - 0.6 * t), 1.0))
            # branches
            for _ in range(3):
                k = rng.integers(len(path) // 4, len(path) - 2)
                p = path[k]
                bang = ang + rng.choice([-1, 1]) * rng.uniform(0.35, 0.9)
                bl = R * rng.uniform(0.25, 0.5) * (1 - k / len(path) * 0.5)
                bend = (p[0] + math.cos(bang) * bl, p[1] + math.sin(bang) * bl)
                bp = bolt(rng, p, bend, 0.2, 4)
                for j in range(len(bp) - 1):
                    if rng.random() > keep * 0.9:
                        continue
                    segs.append(([tuple(bp[j]), tuple(bp[j + 1])], w * 0.6 * (1 - j / len(bp)), 0.85))
                    # tiny twigs
                    if rng.random() < 0.15:
                        q = bp[j]
                        tang = bang + rng.uniform(-1.2, 1.2)
                        tl = bl * 0.25
                        tp = bolt(rng, q, (q[0] + math.cos(tang) * tl, q[1] + math.sin(tang) * tl), 0.25, 3)
                        segs.append((list(map(tuple, tp)), 0.9, 0.7))
        core = lines_mask(inner, segs)
        core = np.clip(core, 0, 1)
        if f < 4:
            x, y = np.mgrid[0:inner, 0:inner].astype(np.float32)
            rr = np.hypot(x - c, y - c) / c
            flash = (1 - f / 4) * np.exp(-((rr / 0.16) ** 2)) + (1 - f / 4) * 0.35 * np.exp(-((rr / 0.45) ** 2))
        else:
            flash = 0
        glow = blur(np.pad(core, pad), 2.0) * 1.3 + blur(np.pad(core, pad), 7.0) * 1.6
        glow = glow[pad:-pad, pad:-pad]
        alpha = np.clip(core + glow * 1.0 * (0.55 + 0.45 * life) + flash, 0, 1)
        grey = np.clip(0.62 + 0.38 * np.clip(core * 1.5 + flash, 0, 1), 0, 1)  # glow a bit dimmer than the core
        r0, c0 = (f // 4) * S + pad, (f % 4) * S + pad
        sheet_a[r0 : r0 + inner, c0 : c0 + inner] = alpha
        sheet_g[r0 : r0 + inner, c0 : c0 + inner] = grey
    save("electric_splash_4x4", sheet_g, sheet_a, cells=4)


# ---------- 8. StarFlash4 (512) ----------


def star():
    S = 512
    x, y = grid(S)
    r = np.hypot(x, y)
    ax, ay = np.abs(x), np.abs(y)

    def ray(along, across, length, width):
        t = np.clip(along / length, 0, 1)
        w = width * (1 - t) ** 1.2 + 0.002  # narrows to a needle
        prof = np.exp(-((across / w) ** 2))
        fall = (1 - t) ** 1.25
        return prof * fall * (along < length)

    rays = 1.15 * (ray(ax, y, 0.97, 0.016) + ray(ay, x, 0.97, 0.016))
    # four faint short diagonal glints between the main rays
    d1, d2 = (x + y) / math.sqrt(2), (x - y) / math.sqrt(2)
    diag = 0.35 * (ray(np.abs(d1), d2, 0.38, 0.012) + ray(np.abs(d2), d1, 0.38, 0.012))
    core = np.exp(-((r / 0.045) ** 2))
    halo = 0.55 * np.exp(-((r / 0.14) ** 2)) + 0.18 * np.exp(-((r / 0.32) ** 2))
    alpha = np.clip(core * 1.2 + halo + rays + diag, 0, 1)
    alpha *= np.clip(np.minimum(np.minimum(1 - ax, 1 - ay) / 0.01, 1), 0, 1)
    grey = np.clip(0.7 + 0.3 * np.clip(core * 2 + rays * 0.8, 0, 1), 0, 1)
    save("star_flash4", grey, alpha)


# ---------- 9. SlashGradient (1024x256) ----------


def slash():
    W, H = 1024, 256
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u = x / (W - 1)  # 0 tail .. 1 head
    v = (y - (H - 1) / 2) / ((H - 1) / 2)  # -1..1 across
    rng = np.random.default_rng(3)
    # body: a band that is full height at the head and thins to a thread at the tail
    half = 0.08 + 0.82 * u**1.4
    band = np.clip((half - np.abs(v)) / (0.06 + 0.25 * half), 0, 1)
    along = u**2.2  # brightness fades toward the tail
    # hard leading edge: a bright rim just before the head, then a crisp cut
    head = np.exp(-(((u - 0.955) / 0.018) ** 2)) * (u < 0.985)
    cut = np.clip((0.988 - u) / 0.004, 0, 1)
    # streak lines: thin horizontal threads of different lengths and brightness
    streak = np.zeros_like(u)
    for _ in range(14):
        vv = rng.uniform(-0.75, 0.75)
        start = rng.uniform(0.0, 0.6)
        wdt = rng.uniform(0.008, 0.025)
        amp = rng.uniform(0.35, 1.0)
        on = np.clip((u - start) / 0.25, 0, 1)
        streak += amp * on * np.exp(-(((v - vv * (0.3 + 0.7 * u)) / wdt) ** 2))
    streak = np.clip(streak, 0, 1) * u**0.8
    # breakup noise so the tail frays instead of fading evenly
    n = np.asarray(
        Image.fromarray((rng.random((40, 6)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32
    )
    n = n / 255.0
    fray = np.clip(1 - (1 - u) * (1.2 - n), 0, 1)
    alpha = np.clip((band * along * 0.75 * fray + streak * 0.6 + head * band * 1.0) * cut, 0, 1)
    alpha *= np.clip((1 - np.abs(v)) / 0.05, 0, 1)
    grey = np.clip(0.65 + 0.35 * np.clip(head * 1.4 + streak * 0.5 + along * 0.3, 0, 1), 0, 1)
    save("slash_gradient", grey, alpha)


# ---------- 10. RuneCircle (1024) ----------


def rune():
    S = 1024
    ss = 3
    B = S * ss
    img = Image.new("F", (B, B), 0.0)
    d = ImageDraw.Draw(img)
    c = B / 2

    def ring(r, w, val=1.0):
        r *= c
        d.ellipse([c - r, c - r, c + r, c + r], outline=val, width=max(1, int(w * ss)))

    def arc(r, a0, a1, w, val=1.0):
        r *= c
        d.arc([c - r, c - r, c + r, c + r], a0, a1, fill=val, width=max(1, int(w * ss)))

    def pt(r, ang):
        return (c + math.cos(ang) * r * c, c + math.sin(ang) * r * c)

    def poly(r, n, rot, w, val=1.0):
        p = [pt(r, rot + i * 2 * math.pi / n) for i in range(n)]
        d.line(p + [p[0]], fill=val, width=max(1, int(w * ss)), joint="curve")
        return p

    ring(0.965, 5)
    ring(0.93, 2)
    # tick marks between the outer rings
    for i in range(120):
        a = i / 120 * 2 * math.pi
        ln = 0.02 if i % 5 else 0.035
        d.line([pt(0.93, a), pt(0.93 - ln, a)], fill=0.8, width=2 * ss)
    ring(0.86, 2.5)
    # band of abstract glyphs: small geometric marks (circles, bars, chevrons, dots), no real letters
    rng = np.random.default_rng(11)
    for i in range(36):
        a = (i + 0.5) / 36 * 2 * math.pi
        kind = i % 4
        p = pt(0.8, a)
        s = 0.022 * c
        if kind == 0:  # diamond with a dot
            da = 0.022
            q = [pt(0.835, a), pt(0.8, a + da), pt(0.765, a), pt(0.8, a - da)]
            d.line(q + [q[0]], fill=0.9, width=2 * ss, joint="curve")
            d.ellipse([p[0] - s * 0.3, p[1] - s * 0.3, p[0] + s * 0.3, p[1] + s * 0.3], fill=0.9)
        elif kind == 1:  # three dots stacked along the radius
            for rr in (0.77, 0.8, 0.83):
                q = pt(rr, a)
                d.ellipse([q[0] - s * 0.28, q[1] - s * 0.28, q[0] + s * 0.28, q[1] + s * 0.28], fill=0.9)
        elif kind == 2:  # two short parallel arcs
            da = math.degrees(0.03)
            ad = math.degrees(a)
            arc(0.815, ad - da, ad + da, 2, 0.9)
            arc(0.785, ad - da * 0.6, ad + da * 0.6, 2, 0.9)
        else:  # small filled triangle pointing outward
            da = rng.uniform(0.014, 0.018)
            d.polygon([pt(0.835, a), pt(0.775, a - da), pt(0.775, a + da)], fill=0.9)
    ring(0.74, 2.5)
    # broken inner arcs
    for i in range(6):
        a0 = i * 60 + 8
        arc(0.68, a0, a0 + 44, 4)
    # two overlapping squares (a plain 8-point star, not a religious symbol), small circles on the corners
    sq1 = poly(0.6, 4, 0, 2.5)
    sq2 = poly(0.6, 4, math.pi / 4, 2.5)
    ring(0.42, 2)
    for p in sq1 + sq2:
        s = 0.03 * c
        d.ellipse([p[0] - s, p[1] - s, p[0] + s, p[1] + s], outline=1.0, width=2 * ss)
        d.ellipse([p[0] - s * 0.35, p[1] - s * 0.35, p[0] + s * 0.35, p[1] + s * 0.35], fill=1.0)
    ring(0.3, 2)
    ring(0.27, 1.2, 0.7)
    poly(0.27, 6, 0, 1.5, 0.8)
    for i in range(12):
        a = i / 12 * 2 * math.pi
        d.line([pt(0.3, a), pt(0.42 if i % 2 else 0.36, a)], fill=0.75, width=2 * ss)
    ring(0.08, 3)
    lines = np.asarray(img.resize((S, S), Image.BOX), np.float32)
    lines = np.clip(lines, 0, 1)
    glow = blur(lines, 3.0) * 1.4 + blur(lines, 10.0) * 1.2
    x, y = grid(S)
    r = np.hypot(x, y)
    fill = 0.06 * np.clip((0.97 - r) / 0.02, 0, 1)  # faint disc so the zone reads as an area
    alpha = np.clip(lines + glow * 0.45 + fill, 0, 1) * np.clip((1.0 - r) / 0.015, 0, 1)
    grey = np.clip(0.7 + 0.3 * lines, 0, 1)
    save("rune_circle", grey, alpha)


# ---------- 11. GlowSoft (512) ----------


def glow():
    S = 512
    x, y = grid(S)
    r = np.hypot(x, y)
    core = np.exp(-((r / 0.05) ** 2))
    mid = np.exp(-((r / 0.2) ** 2))
    wide = 1 / (1 + (r / 0.3) ** 2) ** 1.2
    win = np.clip(1 - r, 0, 1) ** 1.2  # reaches exactly 0 at the edge: no square cut
    alpha = np.clip(core * 1.0 + mid * 0.5 + wide * 0.5, 0, 1) * win
    grey = np.clip(0.75 + 0.25 * np.clip(core * 1.5 + mid * 0.3, 0, 1), 0, 1)
    save("glow_soft", grey, alpha)


# ---------- 12. EmberSpecks (2x2, 256 px frames) ----------


def embers():
    S = 256
    pad = 8
    inner = S - 2 * pad
    x, y = grid(inner)
    r = np.hypot(x, y)
    rng = np.random.default_rng(5)
    cells = []
    # 0: round hot ember with a glow
    a0 = np.exp(-((r / 0.12) ** 2)) * 1.3 + 0.5 * np.exp(-((r / 0.32) ** 2)) + 0.15 * np.exp(-((r / 0.6) ** 2))
    g0 = 0.7 + 0.3 * np.exp(-((r / 0.12) ** 2))
    cells.append((a0, g0))
    # 1: stretched spark streak (vertical; Roblox stretches it along velocity)
    s1 = np.exp(-((x / 0.05) ** 2)) * np.clip(1 - np.abs(y) / 0.85, 0, 1) ** 1.3
    a1 = s1 * 1.4 + 0.35 * np.exp(-((x / 0.16) ** 2)) * np.clip(1 - np.abs(y) / 0.9, 0, 1) ** 2
    g1 = 0.7 + 0.3 * np.exp(-((x / 0.05) ** 2)) * np.clip(1 - np.abs(y) / 0.6, 0, 1)
    cells.append((a1, g1))
    # 2: jagged burning flake (irregular polygon, hot glowing edge, darker middle)
    ang = np.arctan2(y, x)
    rad = 0.24
    for k, amp in ((2, 0.05), (3, 0.05), (7, 0.025), (13, 0.012)):
        rad = rad + amp * np.sin(k * ang + rng.uniform(0, 6.28))
    mott = np.asarray(
        Image.fromarray((rng.random((14, 14)) * 255).astype(np.uint8)).resize((inner, inner), Image.BICUBIC),
        np.float32,
    ) / 255.0
    body = np.clip((rad - r) / 0.015, 0, 1)
    rim = np.exp(-(((r - rad + 0.01) / 0.025) ** 2)) * (0.25 + 0.75 * mott)
    inside = body * (0.2 + 0.55 * mott**3)
    a2 = np.clip(inside + rim * 1.1 + 0.25 * np.exp(-((r / 0.4) ** 2)), 0, 1)
    g2 = np.clip(0.5 + 0.5 * np.clip(rim * 1.4 + inside * 0.6, 0, 1), 0, 1)
    cells.append((a2, g2))
    # 3: tiny cross glint with a hot dot
    gl = np.exp(-((x / 0.025) ** 2)) * np.clip(1 - np.abs(y) / 0.8, 0, 1) ** 3
    gl += np.exp(-((y / 0.025) ** 2)) * np.clip(1 - np.abs(x) / 0.8, 0, 1) ** 3
    a3 = gl * 1.2 + np.exp(-((r / 0.08) ** 2)) * 1.3 + 0.3 * np.exp(-((r / 0.25) ** 2))
    g3 = 0.75 + 0.25 * np.clip(np.exp(-((r / 0.08) ** 2)) * 2, 0, 1)
    cells.append((a3, g3))
    A = np.zeros((512, 512), np.float32)
    G = np.zeros((512, 512), np.float32)
    win = np.clip((1 - np.maximum(np.abs(x), np.abs(y))) / 0.03, 0, 1)
    for i, (a, g) in enumerate(cells):
        r0, c0 = (i // 2) * S + pad, (i % 2) * S + pad
        A[r0 : r0 + inner, c0 : c0 + inner] = np.clip(a, 0, 1) * win
        G[r0 : r0 + inner, c0 : c0 + inner] = np.clip(g, 0, 1)
    save("ember_specks_2x2", G, A, cells=2)


ALL = {"electric": electric, "star": star, "slash": slash, "rune": rune, "glow": glow, "embers": embers}

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        ALL[name]()
