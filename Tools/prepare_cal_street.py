"""Reframe the old coastal dressing outside the enlarged, walkable village."""
from pathlib import Path

import bpy
from mathutils import Vector

project = Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(project/"Art/Tavern/Taverna.blend"))
street=bpy.data.collections["07 — Road and rocky coast"]
bpy.ops.object.select_all(action="DESELECT")
changed=0
for piece in street.objects:
    if piece.name.startswith("Fractured granite outcrop"):
        bounds=[piece.matrix_world @ Vector(point) for point in piece.bound_box]
        x=sum(p.x for p in bounds)/8
        y=sum(p.y for p in bounds)/8
        if x>15.4:
            # Keep the old silhouettes as distant coastline, with variations and lower peaks.
            piece.location.x += 72.0 + (x+20)*.08
            piece.location.y -= 19.1 + y*.58
            piece.location.z -= 1.1
            changed+=1
    piece.select_set(True)
bpy.context.view_layer.objects.active=next(iter(street.objects))
bpy.ops.export_scene.fbx(filepath=str(project/"Art/Beco/SM_CalStreetExpanded.fbx"),use_selection=True,
                         apply_unit_scale=True,axis_forward="-Y",axis_up="Z",bake_anim=False,
                         add_leaf_bones=False)
print(f"CAL_HEADLAND_REFRAMED {changed}")
