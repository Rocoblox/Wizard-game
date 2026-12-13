"""One overview sheet per recording: a row per spell, columns at fixed times after its cast.

python element_sheet.py <recording folder> "<Name=castSeconds,...>" <out.jpg> [--times 0.3,0.7,...] [--crop x0,y0,x1,y1]
Needs <recording folder>/frames (made by cut_many.sh / extract_frames.py) and pts.json.
"""

import argparse
import json
import os

from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("rec")
ap.add_argument("list")
ap.add_argument("out")
ap.add_argument("--times", default="0.3,0.7,1.0,1.3,1.6,2.0,2.6,3.3")
ap.add_argument("--crop", default="0.15,0.12,0.85,0.82")
ap.add_argument("--tile", type=int, default=240)
ap.add_argument("--title", default="")
a = ap.parse_args()

pts = json.load(open(os.path.join(a.rec, "pts.json")))
frames_dir = os.path.join(a.rec, "frames")
files = sorted(f for f in os.listdir(frames_dir) if f.lower().endswith((".png", ".jpg")))
times = [float(t) for t in a.times.split(",")]
crop = [float(c) for c in a.crop.split(",")]
spells = [kv.split("=") for kv in a.list.split(",") if "=" in kv]


def frame_at(sec):
    for p in pts:
        if p["pts"] / 90000.0 >= sec:
            return min(p["frame_index"], len(files) - 1)
    return len(files) - 1


first = Image.open(os.path.join(frames_dir, files[0]))
w, h = first.size
box = (int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h))
tw = a.tile
th = int(tw * (box[3] - box[1]) / (box[2] - box[0]))
label_w = 120
head = 24
sheet = Image.new("RGB", (label_w + tw * len(times), head + th * len(spells)), (16, 16, 20))
d = ImageDraw.Draw(sheet)
d.text((6, 5), a.title, fill=(230, 230, 230))
for i, t in enumerate(times):
    d.text((label_w + i * tw + 4, 5), f"+{t:.1f}s", fill=(200, 200, 200))
for r, (name, cast) in enumerate(spells):
    y = head + r * th
    d.text((6, y + th // 2 - 6), name, fill=(240, 240, 240))
    for i, t in enumerate(times):
        idx = frame_at(float(cast) + t)
        im = Image.open(os.path.join(frames_dir, files[idx])).crop(box).resize((tw, th))
        sheet.paste(im, (label_w + i * tw, y))
sheet.save(a.out, quality=88)
print("sheet", a.out, sheet.size)
