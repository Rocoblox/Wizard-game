"""Waterfall curtain textures (owner fix 2026-12-10: "the wall looks invisible in parts"), procedural (numpy).

    python Tools/VfxTextures/make_waterfall.py   -> Assets/VfxTextures/waterfall_sheet.png, waterfall_streaks.png

  sheet    waterfall_sheet.png    512x1024 single, tiles seamlessly top to bottom (and side to side in the middle).
                                  A solid sheet of falling water: long vertical streaks of white foam over grey water,
                                  never fully see-through (alpha 0.55-0.97 inside), so a layer of it has no holes. The
                                  left and right edges are feathered and ragged (7-23 % each side), so a panel
                                  drawn with one tile across (StudsPerTileU = panel width) has soft, uneven sides
                                  instead of a hard picture-frame outline. Scroll OffsetStudsV to make it pour.
  streaks  waterfall_streaks.png  256x1024 single, tiles both ways. Sparse bright white ropes of foam on clear
                                  (alpha 0 between), for a faster layer in front of the sheet so the water shimmers.

Both are white/grey with alpha (tinted in the game). Seamless because the noise is made in Fourier space.
"""
import pathlib
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from pack_flipbook2 import bleed  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "Assets" / "VfxTextures"
PREV = OUT / "_preview"
RNG = np.random.default_rng(7)


def noise(h, w, lx, ly, power=1.0):
    """Periodic anisotropic noise, 0..1: features about lx px wide and ly px tall."""
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    r = np.sqrt((fx * lx) ** 2 + (fy * ly) ** 2)
    amp = np.exp(-(r**2) * 2.0) * (r + 0.05) ** -power
    amp[0, 0] = 0
    ph = RNG.uniform(0, 2 * np.pi, (h, w))
    n = np.real(np.fft.ifft2(amp * np.exp(1j * ph)))
    n -= n.min()
    return n / n.max()


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def preview(img, path):
    """The texture over a dark blue checker (non-square), tiled twice vertically to check the seam."""
    w, h = img.size
    y, x = np.mgrid[0 : h * 2, 0:w]
    chk = (((x // 32) + (y // 32)) % 2).astype(np.float32)
    bg = np.dstack([40 + 25 * chk, 45 + 25 * chk, 60 + 25 * chk, np.full_like(chk, 255)]).astype(np.uint8)
    tiled = Image.new("RGBA", (w, h * 2))
    tiled.paste(img, (0, 0))
    tiled.paste(img, (0, h))
    Image.alpha_composite(Image.fromarray(bg, "RGBA"), tiled).convert("RGB").save(path)


def save(name, grey, alpha):
    alpha = np.clip(alpha, 0, 1)
    rgb = np.repeat(np.clip(grey, 0, 1)[..., None], 3, axis=2)
    rgb = bleed(rgb, alpha)
    img = Image.fromarray((np.dstack([rgb, alpha]) * 255 + 0.5).astype(np.uint8), "RGBA")
    img.save(OUT / f"{name}.png", optimize=True)
    PREV.mkdir(exist_ok=True)
    preview(img, PREV / f"{name}.png")
    print("wrote", name, img.size)


def sheet():
    h, w = 1024, 512
    big = noise(h, w, 14, 260)  # broad ropes of water
    fine = noise(h, w, 3, 120)  # thin fast streaks
    breaks = noise(h, w, 30, 40)  # where the sheet thins and churns
    s = np.clip(big * 0.65 + fine * 0.35, 0, 1)
    s = smooth(0.25, 0.8, s)
    grey = 0.5 + 0.5 * s**1.4  # grey water, white foam streaks
    alpha = 0.62 + 0.36 * s - 0.1 * smooth(0.55, 0.85, breaks)
    alpha = np.clip(alpha, 0.55, 0.97)
    # ragged feathered sides (the raggedness tiles vertically too)
    x = np.linspace(0, 1, w)[None, :]
    rag = noise(h, 8, 1, 90)[:, :1]  # one wobble per row, periodic in y
    rag2 = noise(h, 8, 1, 70)[:, 1:2]
    edge = 0.07 + 0.16 * rag
    edge2 = 0.07 + 0.16 * rag2
    alpha = alpha * smooth(0, edge, x) * smooth(0, edge2, 1 - x)
    save("waterfall_sheet", grey, alpha)


def streaks():
    h, w = 1024, 256
    n = noise(h, w, 9, 300, 0.8)
    m = noise(h, w, 4, 90, 0.8)
    v = np.clip(n * 0.7 + m * 0.3, 0, 1)
    a = smooth(0.5, 0.75, v)  # only the brightest ropes survive
    grey = 0.8 + 0.2 * a
    save("waterfall_streaks", grey, a * 0.95)


if __name__ == "__main__":
    which = sys.argv[1:] or ["sheet", "streaks"]
    if "sheet" in which:
        sheet()
    if "streaks" in which:
        streaks()
