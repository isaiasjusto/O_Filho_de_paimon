"""Encode the real Unreal viewport frames captured with -CalReviewWalkFrames."""
from pathlib import Path
import re
import sys

import bpy

project = Path(__file__).resolve().parents[1]
tracks = {
    "CityWalk":"Exploracao",
    "CityTavern":"Entrada_e_saida_da_taverna",
    "CityCoast":"Luz_e_atmosfera",
    "Phase3Orbit":"Camera_360",
    "Phase3Dialogue":"Conversas",
    "Phase3Tour":"Percurso_da_aldeia",
    "Phase3Tavern":"Entrada_e_saida_da_taverna",
}
track = sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "CalWalk"
if track not in tracks and track != "CalWalk":
    raise ValueError(f"Unknown review track: {track}")
folder = project / "Saved/Screenshots" / track
frames = sorted(path for path in folder.glob("Frame_*.png")
                if re.fullmatch(r"Frame_\d{4}\.png", path.name))
if not frames or [path.name for path in frames] != [f"Frame_{i:04d}.png" for i in range(1, len(frames) + 1)]:
    raise RuntimeError("Expected a continuous sequence of Unreal capture frames")

sample = bpy.data.images.load(str(frames[0]))
width, height = sample.size
bpy.data.images.remove(sample)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
strip = scene.sequence_editor_create().strips.new_image("Unreal — Beco da Cal", str(frames[0]),
                                                        channel=1, frame_start=1)
for path in frames[1:]:
    strip.elements.append(path.name)
scene.render.resolution_x = width
scene.render.resolution_y = height
scene.render.resolution_percentage = 100
scene.render.fps = 24
scene.frame_start = 1
scene.frame_end = len(frames)
scene.render.use_sequencer = True
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "FFMPEG"
scene.render.ffmpeg.format = "MPEG4"
scene.render.ffmpeg.codec = "H264"
scene.render.ffmpeg.constant_rate_factor = "HIGH"
scene.render.ffmpeg.audio_codec = "NONE"
scene.render.use_file_extension = False
output = (project / ("Art/Beco/Fase3" if track.startswith("Phase3") else "Art/Beco/Evidence") / (tracks[track]+".mp4")) if track in tracks else (
    project / "Art/Tavern/Evidence/Travessia_Unreal.mp4")
output.parent.mkdir(parents=True, exist_ok=True)
scene.render.filepath = str(output)
bpy.ops.render.render(animation=True)
movie = scene.sequence_editor.strips.new_movie("Verification", str(output), channel=2, frame_start=1)
if movie.frame_final_duration != len(frames):
    raise RuntimeError(f"Expected {len(frames)} encoded frames, got {movie.frame_final_duration}")
print(f"CAL_WALK_VIDEO_VERIFIED {len(frames)} {width}x{height} {output}")
