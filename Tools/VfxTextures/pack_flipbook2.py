"""Packs blender_gas.py frames (premultiplied linear .npy) into a Roblox flipbook sheet (8x8 or 4x4, 1024 px).

    python pack_flipbook2.py <frames_dir> <out.png> <mode> [--grid 8] [--start 1] [--step 1] [--loop 0]
                             [--exposure 1] [--gain 2] [--thick 1] [--preview p.png]

mode:
  fire  own colours. Tone-mapped so the hottest gas goes white (white core, orange, deep red rim). Alpha is the
        larger of the smoke's own opacity and the flame brightness, so the sheet looks the same over black as the
        render, and dark smoke stays visible over bright backgrounds.
  grey  greyscale lit gas (smoke, mist, dust) for tinting in game. Alpha is the gas opacity.
Every sheet is made for Roblox (roblox_vfx_research.md): at most 1024 px, every frame padded inside its cell
(no mipmap bleeding between frames), and colour bled into the transparent pixels (Roblox has no
premultiplied alpha, so without this the soft edges turn dark).
--track: the crop follows the gas, so a rising burst stays big in its cell (the particle moves in game).
--loop L: the last L frames are crossfaded into the first ones so the sequence loops without a pop (FireLoop).
"""
import argparse
import glob
import os

import numpy as np
from PIL import Image


def srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(x, 1 / 2.4) - 0.055)


def downsample(img):
    h, w = img.shape[:2]
    return img[: h // 2 * 2, : w // 2 * 2].reshape(h // 2, 2, w // 2, 2, -1).mean(axis=(1, 3))


def bleed(rgb, alpha):
    """Push-pull: fill transparent pixels with the colour of the nearest visible ones."""
    pre = np.dstack([rgb * alpha[..., None], alpha])
    levels = [pre]
    while min(levels[-1].shape[:2]) > 1:
        levels.append(downsample(levels[-1]))
    filled = levels[-1]
    for lv in reversed(levels[:-1]):
        up = np.repeat(np.repeat(filled, 2, axis=0), 2, axis=1)[: lv.shape[0], : lv.shape[1]]
        w = np.clip(lv[..., 3:4] * 8, 0, 1)
        filled = lv * w + up * (1 - w)
    col = filled[..., :3] / np.maximum(filled[..., 3:4], 1e-6)
    keep = (alpha > 0.03)[..., None]
    return np.where(keep, rgb, np.clip(col, 0, 1))


def process(frames, mode, exposure, gain, thick):
    out = []
    for P in frames:
        rgb, a = P[..., :3].astype(np.float32), np.clip(P[..., 3].astype(np.float32), 0, 1)
        if mode == "fire":
            L = rgb * exposure
            D = srgb(1 - np.exp(-L))  # per-channel soft clip: very hot gas goes white
            A = np.clip(np.maximum(1 - (1 - a) ** thick, D.max(axis=2) * gain), 0, 1)
            C = np.clip(D / np.maximum(A[..., None], 1e-4), 0, 1)
        else:
            lum = (rgb * np.array([0.2126, 0.7152, 0.0722])).sum(axis=2) / np.maximum(a, 1e-4)
            g = srgb(1 - np.exp(-lum * exposure))
            A = np.clip(1 - (1 - a) ** thick, 0, 1)
            C = np.repeat(g[..., None], 3, axis=2)
        out.append((C, A))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("frames")
    ap.add_argument("out")
    ap.add_argument("mode", choices=["fire", "grey"])
    ap.add_argument("--grid", type=int, default=8)
    ap.add_argument("--start", type=int, default=1)
    ap.add_argument("--step", type=int, default=1)
    ap.add_argument("--loop", type=int, default=0)
    ap.add_argument("--exposure", type=float, default=1.0)
    ap.add_argument("--gain", type=float, default=2.0)
    ap.add_argument("--thick", type=float, default=1.0, help="alpha = 1-(1-a)^thick (thicker gas)")
    ap.add_argument("--fadeout", type=int, default=0, help="fade alpha to 0 over the last N frames (OneShot)")
    ap.add_argument("--normalize", action="store_true", help="grey: brightest lit gas becomes white")
    ap.add_argument("--crop-alpha", type=float, default=0.05, help="alpha that counts as visible for the crop")
    ap.add_argument("--track", action="store_true", help="crop window follows the gas instead of staying put")
    ap.add_argument("--preview", default="")
    a = ap.parse_args()

    n = a.grid * a.grid
    files = sorted(glob.glob(os.path.join(a.frames, "f_*.npy")))
    files = files[a.start - 1 :: a.step][: n + a.loop]
    assert len(files) == n + a.loop, f"need {n + a.loop} frames, got {len(files)}"
    raw = [np.load(f).astype(np.float32) for f in files]
    if a.loop:
        L = a.loop
        for j in range(L):
            t = (j + 0.5) / L
            raw[j] = raw[j + n] * (1 - t) + raw[j] * t
        raw = raw[:n]
    frames = process(raw, a.mode, a.exposure, a.gain, a.thick)
    if a.mode == "grey" and a.normalize:
        top = max(float(np.percentile(C[..., 0][A > 0.2], 99.5)) for C, A in frames if (A > 0.2).any())
        frames = [(np.clip(C / max(top, 1e-3), 0, 1), A) for C, A in frames]
    if a.fadeout:
        for i in range(n - a.fadeout, n):
            k = (n - 1 - i) / a.fadeout
            C, A = frames[i]
            frames[i] = (C, A * k)

    h, w = frames[0][1].shape
    if a.track:
        # the crop follows the gas (smoothed centroid); in game the particle's own velocity does the travelling
        cents, ext = [], 0.0
        for _, A in frames:
            m = A > a.crop_alpha
            if not m.any():
                cents.append(cents[-1] if cents else (h / 2, w / 2))
                continue
            ys, xs = np.where(m)
            wt = A[m]
            cy, cx = float((ys * wt).sum() / wt.sum()), float((xs * wt).sum() / wt.sum())
            cents.append((cy, cx))
        k = 4
        sm = []
        for i in range(n):
            win = cents[max(0, i - k) : i + k + 1]
            sm.append((sum(c[0] for c in win) / len(win), sum(c[1] for c in win) / len(win)))
        for (_, A), (cy, cx) in zip(frames, sm):
            m = A > a.crop_alpha
            if m.any():
                ys, xs = np.where(m)
                ext = max(ext, np.abs(ys - cy).max(), np.abs(xs - cx).max())
        half = ext + 3
        windows = [(int(round(cy - half)), int(round(cx - half))) for cy, cx in sm]
    else:
        # one square crop around everything ever visible, so the effect stays put across frames
        vis = np.zeros((h, w), bool)
        for _, A in frames:
            vis |= A > a.crop_alpha
        ys, xs = np.where(vis)
        cy, cx = (ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2
        half = max(ys.max() - ys.min(), xs.max() - xs.min()) / 2 + 3
        windows = [(int(round(cy - half)), int(round(cx - half)))] * n
    size = int(round(2 * half))

    cell = 1024 // a.grid
    pad = max(2, cell // 32)
    inner = cell - 2 * pad
    sheet = np.zeros((1024, 1024, 4), np.float32)
    for i, (C, A) in enumerate(frames):
        y0, x0 = windows[i]
        rgba = np.zeros((size, size, 4), np.float32)
        sy0, sx0 = max(y0, 0), max(x0, 0)
        sy1, sx1 = min(y0 + size, h), min(x0 + size, w)
        rgba[sy0 - y0 : sy1 - y0, sx0 - x0 : sx1 - x0, :3] = C[sy0:sy1, sx0:sx1] * A[sy0:sy1, sx0:sx1, None]
        rgba[sy0 - y0 : sy1 - y0, sx0 - x0 : sx1 - x0, 3] = A[sy0:sy1, sx0:sx1]
        # resize premultiplied (no dark fringes), then un-premultiply
        chans = [
            np.asarray(Image.fromarray(rgba[..., c]).resize((inner, inner), Image.LANCZOS), np.float32)
            for c in range(4)
        ]
        al = np.clip(chans[3], 0, 1)
        col = np.clip(np.dstack(chans[:3]) / np.maximum(al[..., None], 1e-4), 0, 1)
        col = np.where((al > 1e-3)[..., None], col, 0)
        r0, c0 = (i // a.grid) * cell + pad, (i % a.grid) * cell + pad
        sheet[r0 : r0 + inner, c0 : c0 + inner, :3] = col
        sheet[r0 : r0 + inner, c0 : c0 + inner, 3] = al
    # bleed per cell so a frame's colour never leaks into its neighbour
    for i in range(n):
        r0, c0 = (i // a.grid) * cell, (i % a.grid) * cell
        blk = sheet[r0 : r0 + cell, c0 : c0 + cell]
        blk[..., :3] = bleed(blk[..., :3], blk[..., 3])
    img = Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    img.save(a.out, optimize=True)
    print("flipbook", a.out, img.size, f"{a.grid}x{a.grid}", "crop size", size, "track" if a.track else "")
    if a.preview:
        preview(img, a.preview)


def preview(img, path):
    """The sheet over a dark-grey/blue checker, so alpha and edges can be checked by eye."""
    s = img.size[0]
    y, x = np.mgrid[0:s, 0:s]
    chk = (((x // 32) + (y // 32)) % 2).astype(np.float32)
    bg = np.dstack([40 + 25 * chk, 45 + 25 * chk, 60 + 25 * chk, np.full_like(chk, 255)]).astype(np.uint8)
    Image.alpha_composite(Image.fromarray(bg, "RGBA"), img).convert("RGB").save(path)


if __name__ == "__main__":
    main()
