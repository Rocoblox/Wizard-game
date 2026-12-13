# FrameStrip – look at a spell one frame at a time

Turns a Studio playtest recording into a contact sheet: every frame (or every Nth) side by side, each with its
frame number and real time in milliseconds. This is how pro VFX artists check an effect (KB note
"SyphoDev - How to Make VFX in Roblox Studio With AI": step through it frame by frame; is there a clear start,
growth and end?).

## How

1. Playtest, go to the Spell Showcase, hold the camera still.
2. Claude records with the Studio MCP `video_capture` (start → cast → stop). It returns a folder with the
   `.mp4`, `manifest.json` and `pts.json` (the real time of each frame; recordings are about 30 fps).
3. `./strip.sh <recording folder> <out.png> "<title>" [every] [crop]`
   - `extract_frames.py` pulls the frames out with Blender (no ffmpeg needed), Blender 5.2 path inside strip.sh
   - `make_sheet.py` lays them out (PIL); `--crop x0,y0,x1,y1` as fractions zooms in on the caster

## Strips

`strips/` holds the sheets from 9 Dec 2026 (charge-up pass, W-037): every attack spell plus
`cancel_v2.png` (Arcane Beam hit halfway through its charge) and `00_slam_before.png` (before the pass).
