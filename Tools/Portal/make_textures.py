"""Portal swirl textures (drawn in code, re-runnable).

    python Tools/Portal/make_textures.py

Writes Assets/VfxTextures/Portal/:
  portal_swirl.png    3 broad spiral arms + soft core, white RGB + alpha mask (tinted in Roblox/Blender)
  portal_wisps.png    many thin spiral streaks, white + alpha (second, faster layer)
  portal_tunnel.png   opaque violet tunnel colours (the recessed funnel at the back of the portal)
  portal_preview.png  contact sheet of the three on a dark background

Every texture is centred and round, so it can spin around its centre without seams. Colours stay
blue-violet (hue ~255-268), never pink (owner rule).
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "Assets", "VfxTextures", "Portal")
N = 1024
rng = np.random.default_rng(7)

y, x = np.mgrid[-1:1:N * 1j, -1:1:N * 1j]
y = -y
r = np.sqrt(x * x + y * y)
th = np.arctan2(y, x)
lnr = np.log(r + 1e-3)


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def streaks(thp, ms, rfreq, power):
    """Seamless angular streaks: integer frequencies in theta, drifting with radius."""
    acc = np.zeros_like(thp)
    tot = 0
    for m in ms:
        amp = 1 / np.sqrt(m)
        ph = rng.uniform(0, 2 * np.pi)
        drift = rng.uniform(-rfreq, rfreq)
        acc += amp * np.cos(m * thp + ph + drift * r)
        tot += amp
    v = 0.5 + 0.5 * acc / tot
    return np.clip(v, 0, 1) ** power


def value_noise(px, py, freq, seed):
    """Smooth value noise sampled at float coords (any shape), tileless random grid."""
    g = np.random.default_rng(seed).random((freq + 3, freq + 3))
    u = (px * 0.5 + 0.5) * freq + 1
    v = (py * 0.5 + 0.5) * freq + 1
    i = np.clip(np.floor(u).astype(int), 0, freq + 1)
    j = np.clip(np.floor(v).astype(int), 0, freq + 1)
    fu, fv = u - np.floor(u), v - np.floor(v)
    fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
    a, b = g[j, i], g[j, i + 1]
    c, d = g[j + 1, i], g[j + 1, i + 1]
    return (a * (1 - fu) + b * fu) * (1 - fv) + (c * (1 - fu) + d * fu) * fv


def fbm(px, py, base, octaves, seed):
    acc, amp, tot = 0, 1.0, 0
    for o in range(octaves):
        acc = acc + amp * value_noise(px, py, base * 2 ** o, seed + o)
        tot += amp
        amp *= 0.55
    return acc / tot


def swirl(arms, twist, sharp, ms, core, edge0, edge1, streak_mix, arm_power=1.0, breakup=0.0, seed=1):
    thp = th - twist * lnr  # "unswirl": straight lines here become spirals
    wobble = 0.55 * np.sin(2 * thp + 1.3) + 0.25 * np.sin(5 * thp + 0.4 + 3 * r)
    arm = (0.5 + 0.5 * np.cos(arms * thp + wobble)) ** sharp
    st = streaks(thp, ms, 9.0, 1.6)
    env = (1 - smooth(edge0, edge1, r)) * smooth(0.02, 0.22, r)
    val = arm_power * arm * ((1 - streak_mix) + streak_mix * st) * env
    if breakup > 0:
        # noise in unswirled space: gets dragged into feathered strands along the spiral
        ux, uy = r * np.cos(thp) * 0.7, r * np.sin(thp) * 0.7
        n = fbm(ux, uy, 6, 5, seed)
        n = smooth(0.32, 0.72, n)
        val = val * ((1 - breakup) + breakup * 1.6 * n)
    val += np.exp(-(r / core) ** 2)  # bright core
    return np.clip(val, 0, 1)


def save_mask(name, val):
    rgba = np.zeros((N, N, 4), np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (val * 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name))


def gradient(val, stops):
    """stops: list of (pos, hex). Returns RGB float array."""
    pos = [p for p, _ in stops]
    cols = np.array([[int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)] for _, h in stops])
    out = np.zeros(val.shape + (3,))
    for c in range(3):
        out[..., c] = np.interp(val, pos, cols[:, c])
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    sw = swirl(arms=3, twist=2.6, sharp=2.2, ms=[9, 13, 19, 27, 38, 53, 71], core=0.13,
               edge0=0.72, edge1=0.99, streak_mix=0.55, breakup=0.7, seed=11)
    save_mask("portal_swirl.png", sw)

    wi = swirl(arms=5, twist=3.4, sharp=5.0, ms=[23, 31, 44, 61, 83, 117, 151], core=0.07,
               edge0=0.6, edge1=0.97, streak_mix=0.8, arm_power=1.0, breakup=0.85, seed=23)
    save_mask("portal_wisps.png", wi)

    # tunnel: dark rim, violet spiral bands, bright centre. Opaque.
    tv = swirl(arms=4, twist=3.0, sharp=1.6, ms=[11, 17, 25, 36, 52], core=0.16,
               edge0=0.85, edge1=1.4, streak_mix=0.5, breakup=0.5, seed=37)
    tv = np.clip(0.18 + 0.82 * tv, 0, 1) * (1 - 0.45 * smooth(0.6, 1.0, r))
    rgb = gradient(tv, [(0.0, "#0A0420"), (0.25, "#25105A"), (0.5, "#5626B4"), (0.72, "#9258F5"),
                        (0.88, "#CDB0FF"), (1.0, "#F6F0FF")])
    Image.fromarray((rgb * 255).astype(np.uint8), "RGB").save(os.path.join(OUT, "portal_tunnel.png"))

    # contact sheet (tinted the way the game will tint them)
    sheet = Image.new("RGB", (3 * 512, 512), (10, 8, 20))
    def tinted(val, hexc):
        col = np.array([int(hexc[i:i + 2], 16) for i in (1, 3, 5)])
        bg = np.array([10, 8, 20])
        img = bg + (col - bg) * val[..., None]
        return Image.fromarray(img.clip(0, 255).astype(np.uint8)).resize((512, 512))
    sheet.paste(tinted(sw, "#9A7BFF"), (0, 0))
    sheet.paste(tinted(wi, "#D8CCFF"), (512, 0))
    sheet.paste(Image.fromarray((rgb * 255).astype(np.uint8)).resize((512, 512)), (1024, 0))
    sheet.save(os.path.join(OUT, "portal_preview.png"))
    print("written", OUT)


if __name__ == "__main__":
    main()
