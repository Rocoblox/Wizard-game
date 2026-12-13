#!/bin/sh
# One long recording with several casts -> one strip per cast.
# cut_many.sh <recording folder> "<Name=castSeconds,Name=castSeconds,...>" <out dir> [every] [crop] [lead]
# castSeconds: when the cast was fired, in seconds after the recording started (log os.clock() in the cast loop).
# lead: seconds shown before the cast (default 0.2). The strip shows 36 tiles, `every` frames apart.
REC="$1"; LIST="$2"; OUTDIR="$3"; EVERY="${4:-3}"; CROP="${5:-0.15,0.12,0.85,0.82}"; LEAD="${6:-0.2}"
HERE="$(cd "$(dirname "$0")" && pwd)"
FR="$REC/frames"
if [ ! -d "$FR" ]; then
	"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python "$HERE/extract_frames.py" -- "$(ls "$REC"/*.mp4)" "$FR" 2>&1 | grep "\[frames\]"
fi
mkdir -p "$OUTDIR"
echo "$LIST" | tr ',' '\n' | while IFS='=' read -r NAME T; do
	[ -z "$NAME" ] && continue
	START=$(python -c "
import json,sys
pts=json.load(open(sys.argv[1]))
t=float(sys.argv[2])-float(sys.argv[3])
print(next((p['frame_index'] for p in pts if p['pts']/90000.0>=t), 0))" "$REC/pts.json" "$T" "$LEAD")
	python "$HERE/make_sheet.py" "$FR" "$OUTDIR/$NAME.jpg" --every "$EVERY" --start "$START" --count 36 --cols 6 --tile 260 --pts "$REC/pts.json" --crop "$CROP" --title "$NAME (Phase C)"
done
