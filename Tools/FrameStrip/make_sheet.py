# Builds a contact sheet ("frame strip") from the PNG frames extract_frames.py wrote: frame number and time on
# every tile, like the frame-by-frame studies of pro effects (KB: SyphoDev VFX video).
#   python make_sheet.py <frames_dir> <out.png> [--every N] [--start S] [--count C] [--cols K] [--fps F] [--title T]
import argparse
import glob
import os

from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("frames")
ap.add_argument("out")
ap.add_argument("--every", type=int, default=3)
ap.add_argument("--start", type=int, default=0)
ap.add_argument("--count", type=int, default=24)
ap.add_argument("--cols", type=int, default=6)
ap.add_argument("--fps", type=float, default=60)
ap.add_argument("--tile", type=int, default=320)
ap.add_argument("--title", default="")
ap.add_argument("--pts", default="", help="pts.json from the Studio recording: real time of every frame")
ap.add_argument("--crop", default="", help="x0,y0,x1,y1 as fractions of the frame, e.g. 0.1,0.1,0.8,0.9")
a = ap.parse_args()

files = sorted(glob.glob(os.path.join(a.frames, "f_*.png")))
times = None
if a.pts:
    import json

    times = [e["pts"] / 90000 for e in json.load(open(a.pts))]
picked = files[a.start::a.every][: a.count]
if not picked:
    raise SystemExit("no frames")
first = Image.open(picked[0])
crop = None
if a.crop:
    fx0, fy0, fx1, fy1 = (float(v) for v in a.crop.split(","))
    crop = (int(fx0 * first.width), int(fy0 * first.height), int(fx1 * first.width), int(fy1 * first.height))
cw, ch = (crop[2] - crop[0], crop[3] - crop[1]) if crop else first.size
tw = a.tile
th = int(tw * ch / cw)
rows = (len(picked) + a.cols - 1) // a.cols
head = 28 if a.title else 0
sheet = Image.new("RGB", (a.cols * tw, rows * (th + 16) + head), (18, 18, 24))
d = ImageDraw.Draw(sheet)
if a.title:
    d.text((8, 7), a.title, fill=(235, 235, 235))
for i, f in enumerate(picked):
    im = Image.open(f).convert("RGB")
    if crop:
        im = im.crop(crop)
    im = im.resize((tw, th))
    x, y = (i % a.cols) * tw, head + (i // a.cols) * (th + 16)
    sheet.paste(im, (x, y))
    n = int(os.path.basename(f)[2:].split(".")[0])
    ms = times[n - 1] * 1000 if times and n - 1 < len(times) else (n - 1) * 1000 / a.fps
    d.text((x + 4, y + th + 2), "f%d  %d ms" % (n, round(ms)), fill=(200, 220, 255))
sheet.save(a.out)
print("sheet", a.out, sheet.size, "frames", len(picked))
