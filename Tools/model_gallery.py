"""Author the curved lantern gallery for the new inn. Run from Blender 4.5+."""
from pathlib import Path
import math
import random

import bpy
from mathutils import Vector

project = Path(__file__).resolve().parents[1]
output = project / "Art" / "Gallery"
output.mkdir(parents=True, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
randomizer = random.Random(94)


def material(name, color, roughness, metallic=0, emission=0, grain=False):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    if emission:
        shader.inputs["Emission Color"].default_value = (*color, 1)
        shader.inputs["Emission Strength"].default_value = emission
    if grain:
        coordinates = nodes.new("ShaderNodeTexCoord")
        mapping = nodes.new("ShaderNodeVectorMath")
        mapping.operation = "MULTIPLY"
        mapping.inputs[1].default_value = (3.4, 12, 26)
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 2.70
        ramp = nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color = (*(v*.48 for v in color),1)
        ramp.color_ramp.elements[1].color = (*(v*1.32 for v in color),1)
        links = mat.node_tree.links
        links.new(coordinates.outputs["Generated"],mapping.inputs[0])
        links.new(mapping.outputs["Vector"],noise.inputs["Vector"])
        links.new(noise.outputs["Fac"],ramp.inputs[0])
        links.new(ramp.outputs["Color"],shader.inputs["Base Color"])
    return mat


oak = material("Salt-blackened oak", (.185,.091,.045),.82,grain=True)
bead = material("Worn oak high edges", (.31,.16,.074),.76,grain=True)
iron = material("Oxidized iron", (.12,.082,.052),.67,.67)
lead = material("Old lead cames", (.18,.16,.11),.54,.51)
shadow = material("Behind leaded light", (.026,.039,.036),.71)
glass = [material("Bottle glass %d" % index, color,.23,.14,.30 if index <= 2 else .64)
         for index,color in enumerate([(.057,.14,.101),(.20,.29,.16),(.07,.16,.19),(.68,.30,.058),(.74,.44,.11)])]

asset = bpy.data.collections.new("Beco da Cal | curved inn gallery")
scene.collection.children.link(asset)


def finish(obj,name,mat):
    obj.name = name
    if obj.name not in asset.objects:
        asset.objects.link(obj)
    for owner in list(obj.users_collection):
        if owner != asset:
            owner.objects.unlink(obj)
    obj.data.materials.append(mat)
    return obj


def rail(name,a,b,breadth,depth,mat,bevel=.018):
    a,b = Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(a+b)*.5)
    obj = finish(bpy.context.object,name,mat)
    obj.dimensions = (breadth,depth,(b-a).length)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    obj.rotation_euler = (b-a).to_track_quat("Z","Y").to_euler()
    bevel_node = obj.modifiers.new("Rounded hand-worked edges","BEVEL")
    bevel_node.width = bevel
    bevel_node.segments = 3
    obj.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return obj


def corbel(x,y,z):
    # Side elevation of a shipwright-style knee brace, with a carved concave inner edge.
    profile = [(0,0),(.68,0),(.68,-.13),(.49,-.17),(.36,-.27),(.28,-.41),(.17,-.61),(0,-.80)]
    count = len(profile)
    vertices = [(x+side,y+dy,z+dz) for side in (-.080,.080) for dy,dz in profile]
    faces = [tuple(range(count-1,-1,-1)),tuple(range(count,2*count))]
    faces.extend((i,(i+1)%count,(i+1)%count+count,i+count) for i in range(count))
    mesh = bpy.data.meshes.new("Carved corbel profile")
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    obj = bpy.data.objects.new("Carved gallery corbel",mesh)
    finish(obj,obj.name,oak)
    fillet = obj.modifiers.new("Rounded stone-oak transition","BEVEL")
    fillet.width = .025
    fillet.segments = 3
    obj.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    rail("Corbel front flute",(x,y+.06,z-.68),(x,y+.51,z-.14),.038,.042,bead,.007)


def button_disc(center, normal, radius, mat, ring=False):
    # Bottle glass has rounded relief within each independent leaded cell.
    if ring:
        bpy.ops.mesh.primitive_torus_add(major_segments=16,minor_segments=6,location=center,
                                         major_radius=radius,minor_radius=.007)
        obj = finish(bpy.context.object,"Lead ring",mat)
        obj.rotation_euler = normal.to_track_quat("Z","Y").to_euler()
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=radius,location=center)
        obj = finish(bpy.context.object,"Pressed bottle glass",mat)
        obj.rotation_euler = normal.to_track_quat("Z","Y").to_euler()
        obj.scale.z = .25
    for face in obj.data.polygons:
        face.use_smooth = True


ends = [(-2.38,.08),(-1.55,.42),(-.69,.60),(.17,.67),(1.03,.60),(1.88,.39),(2.53,.06)]
low, high = .90, 2.28
up = Vector((0,0,1))
for i,(x,y) in enumerate(ends):
    rail("Hand-fit oak pier",(x,y,low-.19),(x,y,high+.15),.15 if i not in (0,6) else .21,.20,oak)
    corbel(x, y-.75,low-.12)
    for z in (low+.04,high-.04):
        rail("Drawbore peg",(x,y+.084,z),(x,y+.119,z),.051,.051,iron,.009)

for i,(aa,bb) in enumerate(zip(ends,ends[1:])):
    x0,y0 = aa
    x1,y1 = bb
    start, end = Vector((x0,y0,0)),Vector((x1,y1,0))
    tangent = (end-start).normalized()
    normal = Vector((-tangent.y,tangent.x,0))
    width = (end-start).length
    for z in (low, high):
        rail("Segmented oak head and sill",start+up*z,end+up*z,.17,.16,oak)
        rail("Raised hand-plane bead", start+up*(z+.067)+normal*.10,
             end+up*(z+.067)+normal*.10,.036,.048,bead,.009)
    rail("Dark backing behind amber and green glass",
         start+up*1.59-normal*.052,end+up*1.59-normal*.052,.029,1.22,shadow)
    for column in range(3):
        for row in range(4):
            center = start+tangent*(width*(column+.5)/3)+up*(1.143+row*.295)+normal*.083
            radius = min(.109,width*.131)
            selected = glass[3+row%2] if i in (2,3) and (row+column)%3 != 0 else randomizer.choice(glass[:3])
            button_disc(center,normal,radius+.002,lead,ring=True)
            button_disc(center-normal*.020,normal,radius-.008,selected)
    for column in (1,2):
        base = start+tangent*(width*column/3)+normal*.063
        rail("Dark lead mullion",base+up*1.031,base+up*2.204,.019,.020,lead,.005)
    for row in (1,2,3):
        z = 1.143+(row-.5)*.295
        rail("Dark lead transom",start+up*z+normal*.063,end+up*z+normal*.063,.019,.020,lead,.005)

for obj in bpy.context.selected_objects:
    obj.select_set(False)
for obj in asset.objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = next(iter(asset.objects))
bpy.ops.export_scene.fbx(filepath=str(output/"SM_CurvedGallery.fbx"),use_selection=True,
                         apply_unit_scale=True, bake_anim=False, object_types={"MESH"})

scene.world = bpy.data.worlds.new("Blue hour")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.118,.15,.182,1)
scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = .38


def aim(obj, point):
    obj.rotation_euler = (Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()


def light(name, location, target, energy, color, size):
    lamp = bpy.data.lights.new(name,"AREA")
    lamp.energy = energy
    lamp.color = color
    lamp.shape = "DISK"
    lamp.size = size
    obj = bpy.data.objects.new(name,lamp)
    scene.collection.objects.link(obj)
    obj.location = location
    aim(obj,target)


light("Large amber key",(-3.5,4.2,5.7),(0,.3,1.4),920,(1,.75,.50),4.0)
light("Cool dock bounce",(3.9,4.2,2.8),(0,.3,1.2),565,(.56,.74,1),3.0)
light("Cool edge",(-2,-1.4,4.2),(0,.3,1.2),470,(.46,.63,1),2.25)
camera = bpy.data.objects.new("Gallery art review",bpy.data.cameras.new("Gallery art review"))
scene.collection.objects.link(camera)
scene.camera = camera
camera.location = (3.65,8.70,3.14)
camera.data.lens = 51
aim(camera,(0,.30,1.34))
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1400
scene.render.resolution_y = 850
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "AgX"
scene.render.filepath = str(output/"Galeria_render.png")
bpy.ops.wm.save_as_mainfile(filepath=str(output/"Galeria.blend"))
bpy.ops.render.render(write_still=True)
