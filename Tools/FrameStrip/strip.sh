#!/bin/sh
# One recording -> frame strip.  strip.sh <recording folder> <out.png> <title> [every] [crop] [start frame]
# The recording folder is the one video_capture reports (has manifest.json, pts.json and the .mp4).
REC="$1"; OUT="$2"; TITLE="$3"; EVERY="${4:-1}"; CROP="${5:-0.2,0.12,0.8,0.92}"; START="${6:-0}"
HERE="$(cd "$(dirname "$0")" && pwd)"
FR="$REC/frames"
rm -rf "$FR"
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python "$HERE/extract_frames.py" -- "$(ls "$REC"/*.mp4)" "$FR" 2>&1 | grep "\[frames\]"
python "$HERE/make_sheet.py" "$FR" "$OUT" --every "$EVERY" --start "$START" --count 36 --cols 6 --tile 260 --pts "$REC/pts.json" --crop "$CROP" --title "$TITLE"
