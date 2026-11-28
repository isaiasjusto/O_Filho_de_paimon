"""Render the coastal source scene in Blender for a comparison with the game."""
from pathlib import Path
import sys
import bpy
from mathutils import Vector

scene = bpy.context.scene
scene.render.engine = 'BLENDER_EEVEE_NEXT'
scene.render.resolution_x = 1100
scene.render.resolution_y = 620
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(Path(sys.argv[sys.argv.index('--')+1]).resolve())
scene.view_settings.view_transform = 'AgX'
scene.world = bpy.data.worlds.new('Cloudy coast')
scene.world.use_nodes = True
sky = scene.world.node_tree.nodes['Background']
sky.inputs['Color'].default_value = (.37,.49,.58,1)
sky.inputs['Strength'].default_value = .52

def point(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat('-Z','Y').to_euler()

camera = bpy.data.objects.new('Coastal perspective', bpy.data.cameras.new('Review camera'))
scene.collection.objects.link(camera)
camera.location = (12.9,-23.4,11.75)
camera.data.lens = 36
point(camera, (3.45,.15,2.82))
scene.camera = camera
key = bpy.data.objects.new('Coastal sunlight', bpy.data.lights.new('Coastal sunlight','SUN'))
scene.collection.objects.link(key)
key.location = (-9,-12,13)
key.data.energy = 2.6
key.data.color = (1.0,.91,.79)
key.data.angle = .10
point(key, (2,0,0))

# This plane represents the color of the water in the Blender preview; Godot shades the waves.
bpy.ops.mesh.primitive_plane_add(size=145,location=(38,15,-1.08))
surface = bpy.data.materials.new('Water color for Blender preview')
surface.diffuse_color = (.05,.18,.20,1)
surface.use_nodes = True
surface.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = surface.diffuse_color
bpy.context.object.data.materials.append(surface)
bpy.ops.render.render(write_still=True)
