"""Packs rendered simulation frames (blender_fire.py / blender_spray.py) into a 4x4 flipbook for Roblox.

    python pack_flipbook.py <frames_dir> <out.png> <mode> [--start S] [--step N] [--cell 256] [--preview p.png]

mode:
  emissive  frames rendered on black (fire): alpha comes from brightness, colour is un-premultiplied so the real
            fire colours stay (particle Color stays white; LightEmission 1 makes it glow)
  alpha     frames rendered on a transparent background (smoke, spray): keeps alpha, colour turned to greyscale
            so the game can tint it (dark soot, white mist)
Each frame is cropped to the same square around everything that is ever visible, so the effect stays centred.
"""
import argparse
import glob
import os

import numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("frames")
ap.add_argument("out")
ap.add_argument("mode", choices=["emissive", "alpha"])
ap.add_argument("--start", type=int, default=0)
ap.add_argument("--step", type=int, default=2)
ap.add_argument("--cell", type=int, default=256)
ap.add_argument("--gain", type=float, default=1.6, help="emissive: how quickly brightness becomes opaque")
ap.add_argument("--preview", default="", help="also save the sheet over a grey checker, to look at")
a = ap.parse_args()

files = sorted(glob.glob(os.path.join(a.frames, "f_*.png")))[a.start :: a.step][:16]
assert len(files) == 16, f"need 16 frames, got {len(files)}"
imgs = [np.asarray(Image.open(f).convert("RGBA")).astype(np.float32) / 255 for f in files]

out = []
for im in imgs:
    rgb, al = im[..., :3], im[..., 3]
    if a.mode == "emissive":
        lum = rgb.max(axis=2)
        alpha = np.clip(lum * a.gain, 0, 1)
        # the hue at full brightness, then some of the light/dark back so the fire keeps its depth
        col = rgb / np.maximum(lum[..., None], 1e-3) * (0.45 + 0.55 * np.sqrt(lum))[..., None]
        col = np.clip(col, 0, 1)
    else:
        alpha = al
        g = rgb.mean(axis=2, keepdims=True)
        g = g / max(float(g[al > 0.05].max()) if (al > 0.05).any() else 1, 1e-3)
        col = np.repeat(np.clip(g, 0, 1), 3, axis=2)
    out.append(np.dstack([col, alpha]))

# one square crop for all frames (union of visible pixels), centred
vis = np.zeros(out[0].shape[:2], bool)
for o in out:
    vis |= o[..., 3] > 0.02
ys, xs = np.where(vis)
cy, cx = (ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2
half = max(ys.max() - ys.min(), xs.max() - xs.min()) / 2 + 4
h, w = vis.shape
y0, x0 = int(max(cy - half, 0)), int(max(cx - half, 0))
y1, x1 = int(min(cy + half, h)), int(min(cx + half, w))

C = a.cell
sheet = Image.new("RGBA", (C * 4, C * 4), (0, 0, 0, 0))
for i, o in enumerate(out):
    crop = (np.clip(o[y0:y1, x0:x1], 0, 1) * 255).astype(np.uint8)
    tile = Image.fromarray(crop, "RGBA").resize((C, C), Image.LANCZOS)
    sheet.paste(tile, ((i % 4) * C, (i // 4) * C))
sheet.save(a.out)
print("flipbook", a.out, sheet.size, "crop", (x0, y0, x1, y1))
if a.preview:
    bg = Image.new("RGBA", sheet.size, (70, 75, 85, 255))
    Image.alpha_composite(bg, sheet).convert("RGB").save(a.preview)
