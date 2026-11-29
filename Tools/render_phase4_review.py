"""Encode the UE viewport captures. Comparison keeps both recordings in frame lockstep."""
from pathlib import Path
import sys
import bpy

project = Path(__file__).resolve().parents[1]
audit = project / "Saved/Screenshots"
dest = project / "Art/Phase4/Evidence"
dest.mkdir(parents=True, exist_ok=True)
review = sys.argv[sys.argv.index("--")+1]
tracks = {"Comparacao": ("Phase4RavioHD", "Phase4Ravio3D"), "Prologo": ("Phase4Story",), "Combate": ("Phase4Tactics",)}
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
sequences = scene.sequence_editor_create().strips
names = tracks[review]

def get_frames(track):
    frames = sorted((audit/track).glob("Frame_*.png"))
    if not frames or any(p.name != f"Frame_{i:04d}.png" for i,p in enumerate(frames,1)):
        raise RuntimeError(f"Missing continuous capture frames for {track}")
    return frames

first = get_frames(names[0])
sample = bpy.data.images.load(str(first[0]))
width, height = sample.size
bpy.data.images.remove(sample)
scene.render.resolution_x = width*len(names)
scene.render.resolution_y = height
scene.render.resolution_percentage = 100
scene.render.fps = 24
scene.frame_end = len(first)
scene.view_settings.view_transform = "Standard"
for i,name in enumerate(names):
    frames = get_frames(name)
    if len(frames) != len(first):
        raise RuntimeError(f"Capture lengths differ for {name}")
    clip = sequences.new_image(name, str(frames[0]), channel=i+1, frame_start=1)
    for frame in frames[1:]:
        clip.elements.append(frame.name)
    clip.transform.offset_x = (i-(len(names)-1)/2)*width

scene.render.image_settings.file_format = "FFMPEG"
scene.render.ffmpeg.format = "MPEG4"
scene.render.ffmpeg.codec = "H264"
scene.render.ffmpeg.constant_rate_factor = "HIGH"
scene.render.ffmpeg.audio_codec = "NONE"
scene.render.use_file_extension = False
output = dest / (review + ".mp4")
scene.render.filepath = str(output)
bpy.ops.render.render(animation=True)
movie = sequences.new_movie("Verify", str(output), channel=len(names)+1, frame_start=1)
if movie.frame_final_duration != len(first):
    raise RuntimeError("Wrong duration on encoded footage")
print(f"CAL_PHASE4_MEDIA {review} {len(first)} frames {scene.render.resolution_x}x{height}")
