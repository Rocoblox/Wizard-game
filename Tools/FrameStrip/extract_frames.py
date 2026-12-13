# Run inside Blender (background): pulls every frame of a Studio recording (MP4) out as PNGs, using Blender's
# built-in video decoder (no ffmpeg install needed).
#   blender -b --factory-startup --python extract_frames.py -- <video.mp4> <out_dir>
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
video, out_dir = argv[0], argv[1]
os.makedirs(out_dir, exist_ok=True)

scene = bpy.context.scene
scene.sequence_editor_create()
seq = scene.sequence_editor
strips = seq.strips if hasattr(seq, "strips") else seq.sequences
movie = strips.new_movie("rec", video, channel=1, frame_start=1)
fps = movie.fps if hasattr(movie, "fps") else 60
scene.render.fps = int(round(fps)) if fps else 60
scene.frame_start = 1
scene.frame_end = movie.frame_final_duration
el = movie.elements[0] if hasattr(movie, "elements") and len(movie.elements) else None
w = movie.orig_width if hasattr(movie, "orig_width") else 0
scene.render.resolution_x = el.orig_width if el and el.orig_width else (w or 1280)
scene.render.resolution_y = el.orig_height if el and el.orig_height else 720
scene.render.resolution_percentage = 50  # half size is plenty for a contact sheet
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = os.path.join(out_dir, "f_")
scene.render.use_sequencer = True
bpy.ops.render.render(animation=True)
print("[frames] %d frames at %s fps -> %s" % (scene.frame_end, scene.render.fps, out_dir))
