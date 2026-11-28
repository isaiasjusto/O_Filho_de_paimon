"""Build one review house from the credited Blender art; no game scenes are modified."""
import bmesh
import bpy
from mathutils import Matrix, Vector
from pathlib import Path
import math
import sys
import numpy as np

arguments = sys.argv[sys.argv.index('--') + 1:]
source, output = map(Path, arguments[:2])
coastal = '--coastal' in arguments[2:]
props = source / 'Props' / 'medieval_tavern_props_pack' / 'medieval_tavern_props_pack.blend'
output.mkdir(parents=True, exist_ok=True)

def export(title):
    bpy.data.orphans_purge(do_recursive=True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(source.parent / f'{title}.blend'))
    bpy.ops.export_scene.gltf(filepath=str(output / f'{title}.glb'), export_format='GLB', export_cameras=False,
                              export_lights=False, export_animations=False)

def remove_objects(keep):
    for item in list(bpy.context.scene.objects):
        if item.type != 'MESH' or not keep(item.name):
            bpy.data.objects.remove(item, do_unlink=True)

def soothe_textures():
    for name, saturation, soften in [('StoneWall1.jpg', .57, .46), ('DarkStone.jpg', .55, .41),
                                     ('RoofTilesWood.jpg', .63, .44), ('RoofTiles.jpg', .64, .42),
                                     ('TreeLogEdgeWeathered.jpg', .72, .41), ('Wood.jpg', .66, .46)]:
        image = bpy.data.images.get(name)
        if image is None or not image.has_data:
            continue
        width, height = image.size
        rgba = np.empty(width * height * 4, dtype=np.float32)
        image.pixels.foreach_get(rgba)
        rgba = rgba.reshape(height, width, 4)
        rgb = rgba[..., :3].copy()
        average = (np.roll(rgb, 1, 0) + np.roll(rgb, -1, 0) + np.roll(rgb, 1, 1) + np.roll(rgb, -1, 1)) * .25
        rgb = (1 - soften) * rgb + soften * average
        gray = np.sum(rgb * [.2126, .7152, .0722], axis=2, keepdims=True)
        rgba[..., :3] = (rgb * saturation + gray * (1 - saturation)) * [0.95, 1.0, 1.015]
        # Repack the edited pixels before the glTF exporter reads the images.
        image.pixels.foreach_set(rgba.ravel())
        image.update()
        image.pack()

def load_props(names):
    library = {}
    with bpy.data.libraries.load(str(props), link=False) as (incoming, imported):
        imported.objects = [name for name in names if name in incoming.objects]
    for obj in imported.objects:
        library[obj.name.split('.')[0]] = obj
        obj.parent = None
        for material in obj.data.materials:
            if material is None:
                continue
            stem = material.name.removeprefix('mat_').split('.')[0].removesuffix('_light')
            texture = props.parent / 'textures' / f'tex_{stem}.png'
            if texture.exists():
                bake_material(material, bpy.data.images.load(str(texture), check_existing=True))
    return library

def bake_material(material, image):
    material.use_nodes = True
    nodes = material.node_tree.nodes
    nodes.clear()
    shader = nodes.new('ShaderNodeBsdfPrincipled')
    shader.inputs['Roughness'].default_value = .91
    texture = nodes.new('ShaderNodeTexImage')
    texture.image = image
    out = nodes.new('ShaderNodeOutputMaterial')
    material.node_tree.links.new(texture.outputs['Color'], shader.inputs['Base Color'])
    material.node_tree.links.new(shader.outputs['BSDF'], out.inputs['Surface'])
    return shader

def painted(name):
    existing = bpy.data.images.get(f'Coastal albedo {name}')
    if existing:
        return existing
    atlas_path = Path(__file__).resolve().parents[1] / 'art_lab' / 'source' / 'material_atlas.png'
    atlas = bpy.data.images.load(str(atlas_path), check_existing=True)
    row, col = {'roof': (1, 0), 'granite': (1, 1), 'oak': (0, 0), 'plaster': (0, 1)}[name]
    width, height = atlas.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    atlas.pixels.foreach_get(pixels)
    x, y = width // 2, height // 2
    tile = pixels.reshape(height, width, 4)[row*y+2:(row+1)*y-2, col*x+2:(col+1)*x-2]
    image = bpy.data.images.new(f'Coastal albedo {name}', x - 4, y - 4, alpha=False)
    image.pixels.foreach_set(tile.ravel())
    image.update()
    image.pack()
    return image

def paint_architecture():
    for name, tile in {'Brick': 'granite', 'DarkStone': 'granite', 'StoneWall': 'granite',
                       'LogEdgeWeathered': 'oak', 'Wood': 'oak',
                       'RoofTiles': 'roof', 'RoofTilesWood': 'roof'}.items():
        material = bpy.data.materials.get(name)
        if material:
            bake_material(material, painted(tile))
    glass = bpy.data.images.get('WindowBlue1.jpg')
    if glass:
        original_glass = glass
        glass_materials = [material for material in bpy.data.materials if material.use_nodes and
                           any(node.type == 'TEX_IMAGE' and node.image == original_glass
                               for node in material.node_tree.nodes)]
        glass = original_glass.copy()
        glass.name = 'Coastal window patina'
        width, height = glass.size
        pixels = np.empty(width * height * 4, dtype=np.float32)
        glass.pixels.foreach_get(pixels)
        pixels = pixels.reshape((-1,4))
        rgb = pixels[:, :3]
        blue = np.clip((rgb[:,2] - rgb[:,0] - .02)*2.8,0,1)
        rgb[:] = rgb*(1-blue[:,None]) + (rgb*[.69,.86,.58] + [.018,.035,.04])*blue[:,None]
        glass.pixels.foreach_set(pixels.ravel())
        glass.update()
        glass.pack()
        for material in glass_materials:
            bake_material(material, glass)
    plaster = bpy.data.materials.new('Maritime limewash')
    bake_material(plaster, painted('plaster'))
    for item in bpy.context.scene.objects:
        if item.type == 'MESH' and item.name in {'Level3', 'RoofWall'}:
            item.data.materials.append(plaster)
            for face in item.data.polygons:
                normal = item.matrix_world.to_3x3() @ face.normal
                if abs(normal.z) < .45:
                    face.material_index = len(item.data.materials) - 1

def terrain():
    paving = bpy.data.materials.new('Cobbles')
    original = bpy.data.images.load(str(source / 'cobblestone_floor_001_diff_1k.jpg'), check_existing=True)
    bake_material(paving, original)
    heath = bpy.data.materials.new('Coastal heath')
    heath.use_nodes = True
    shader = heath.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (.105, .148, .075, 1)
    shader.inputs['Roughness'].default_value = .97
    cliff = bpy.data.materials.new('The sea-worn retaining edge')
    bake_material(cliff, painted('granite'))
    sections = [(17,19.5),(12,17.3),(8,15.2),(4,15.5),(0,14.9),(-3,13.7),(-5,13.12),(-6,13.2),(-8,12.54),(-10,12.1),(-13,10.6),(-20,11.9)]
    verts = []
    for y, edge in sections:
        damp = max(0.0, min(1.0, (-y-2.0) / 4.0))
        verts.extend([(x,y,z) for x,z in [
            (-37,1.6),(-19,1.2),(-9.1,1.03),(-6.25, .78*damp),
            (-4.40 + damp*math.sin(y*.70)*.62,.0),(-.65,.0),(5.25,.0),(8.8,.0),(11.25,-.03),
            (edge,.03),(edge+.40,-.42),(edge+1.12,-1.44),(edge+1.70,-2.05),
        ]])
    stride = len(verts)//len(sections)
    faces = []
    for row in range(len(sections)-1):
        for x in range(stride-1):
            index = row*stride+x
            faces.append((index+1,index,index+stride,index+stride+1))
    mesh = bpy.data.meshes.new('Continuous sloped coastal terrace')
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new('Terrace and coastal edge', mesh)
    bpy.context.collection.objects.link(obj)
    for mat in [heath,paving,cliff]:
        mesh.materials.append(mat)
    uv = mesh.uv_layers.new()
    variation = mesh.color_attributes.new(name='Terrace patina', type='FLOAT_COLOR', domain='POINT')
    mesh.color_attributes.active_color_index = len(mesh.color_attributes)-1
    for index, vert in enumerate(mesh.vertices):
        x,y,z = vert.co
        weather = .84 + math.sin(x*.29+y*.57)*.076 + math.cos(y*.44-x*.32)*.06
        if index % stride >= 9:
            weather *= .89 + z*.053
        variation.data[index].color = (weather*.94,weather,weather,1)
    for face in mesh.polygons:
        col = face.index % (stride-1)
        face.material_index = 0 if col < 4 else (1 if col < 9 else 2)
        for loop in face.loop_indices:
            x,y,z = mesh.vertices[mesh.loops[loop].vertex_index].co
            uv.data[loop].uv = (x/2.4, (y+z*.94)/2.4)

def add_tree():
    folder = source/'MockingLaugh'/'Simple Stylized Tree'
    bpy.ops.wm.obj_import(filepath=str(folder/'Model_Stylized_Tree.obj'))
    tree = bpy.context.selected_objects[0]
    tree.data.transform(tree.matrix_world)
    tree.matrix_world = Matrix.Identity(4)
    coordinates = [vertex.co for vertex in tree.data.vertices]
    base = min(v.z for v in coordinates)
    scale = 6.2 / (max(v.z for v in coordinates) - base)
    center_x = (min(v.x for v in coordinates) + max(v.x for v in coordinates))*.5
    center_y = (min(v.y for v in coordinates) + max(v.y for v in coordinates))*.5
    tree.data.transform(Matrix.Translation(Vector((-center_x,-center_y,-base))))
    tree.location = (-7.10,-5.17, .85)
    tree.scale = (scale,scale,scale)
    tree.rotation_euler.z = .69
    bark = bpy.data.materials.new('Wind-worn timber')
    bake_material(bark, painted('oak'))
    leaves = bpy.data.materials.new('Coastal leaves')
    mask = bpy.data.images.load(str(folder/'Tex.png'))
    width, height = mask.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    mask.pixels.foreach_get(pixels)
    rgba = pixels.reshape((height,width,4))
    alpha = rgba[...,0].copy()
    x,y = np.meshgrid(np.linspace(0,1,width),np.linspace(0,1,height))
    undertone = .79 + .19*np.sin(x*17.-y*10.) + .12*np.sin(x*39.+y*35.)
    rgba[..., :3] = undertone[...,None]*[.105,.220,.083]
    rgba[..., 3] = alpha
    image = bpy.data.images.new('Leaf paint and cutout', width, height, alpha=True)
    image.pixels.foreach_set(rgba.ravel())
    image.update()
    image.pack()
    shader = bake_material(leaves, image)
    leaves.surface_render_method = 'DITHERED'
    leaves.node_tree.links.new(leaves.node_tree.nodes.get('Image Texture').outputs['Alpha'], shader.inputs['Alpha'])
    tree.data.materials[0] = bark
    tree.data.materials[1] = leaves

def place(which, xyz, scale, degrees=0):
    obj = library[which].copy()
    bpy.context.collection.objects.link(obj)
    obj.name = which.title()
    obj.location = xyz
    obj.scale = (scale,) * 3
    obj.rotation_euler = (0, 0, math.radians(degrees))

def plant(index, xyz, height, degrees):
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=str(source / 'Plants' / 'FBX' / f'LP_Plant{index:02d}.fbx'))
    bpy.context.view_layer.update()
    for obj in set(bpy.context.scene.objects) - before:
        if obj.type != 'MESH':
            continue
        obj.data.transform(obj.matrix_world)
        obj.parent = None
        points = [v.co.copy() for v in obj.data.vertices]
        lower = min(v.z for v in points)
        upper = max(v.z for v in points)
        if upper <= lower:
            continue
        obj.data.transform(Matrix.Translation(Vector((0, 0, -lower))))
        obj.location = xyz
        obj.rotation_euler = (0, 0, math.radians(degrees))
        obj.scale = (height / (upper - lower),)*3
        obj.data.materials.clear()
        obj.data.materials.append(foliage)

bpy.ops.wm.open_mainfile(filepath=str(source / 'ThePaintedWench_02Upload.blend'), use_scripts=False)
remove_objects(lambda name: True)
for item in bpy.context.scene.objects:
    if item.parent is None:
        item.location.z += 1.25
soothe_textures()
for material, texture in {
    'Brick':'GreyBricks.jpg', 'DarkStone':'DarkStone.jpg', 'DoorType1_2':'DoorType1_2.jpg',
    'LogEdgeWeathered':'TreeLogEdgeWeathered.jpg', 'RoofTiles':'RoofTiles.jpg',
    'RustedMetal':'Rusted Metal.jpg', 'Sign':'ThePaintedWenchSign.jpg', 'StoneWall':'StoneWall1.jpg',
    'WindowBlue1':'WindowBlue1.jpg', 'Wood':'Wood.jpg',
}.items():
    bake_material(bpy.data.materials[material], bpy.data.images[texture])
if coastal:
    paint_architecture()
    terrain()
    add_tree()
library = load_props(['barrel','basket','bucket_wood','lamp_wood'])
for config in [
    ('barrel', (8.52, -1.47, 0), .44, 12), ('barrel', (8.12,-1.60,0), .34, 80),
    ('basket', (-1.90,-3.18,0), .31, 22), ('bucket_wood', (10.95,-.93,0), .38,-34),
    ('lamp_wood',(10.60,-.38,1.47), .31, 12), ('lamp_wood',(0.52,-.11,1.86), .35, 12),
]:
    place(*config)
foliage = bpy.data.materials.new('Yughues painted foliage')
foliage.use_nodes = True
foliage.surface_render_method = 'DITHERED'
shader = foliage.node_tree.nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value = .86
tex = foliage.node_tree.nodes.new('ShaderNodeTexImage')
tex.image = bpy.data.images.load(str(source / 'Plants' / 'LP-Plants_d.tga'))
foliage.node_tree.links.new(tex.outputs['Color'], shader.inputs['Base Color'])
foliage.node_tree.links.new(tex.outputs['Alpha'], shader.inputs['Alpha'])
for config in [(5,(-3.5,-2.5,0),.82,80),(8,(-2.96,-2.63,0),.59,-15),
               (7,(11.58,-2.65,0),.83,30),(8,(11.07,-2.79,0),.58,122),
               (5,(7.8,-4.88,0),.74,33),(8,(8.2,-4.73,0),.55,127),
               (7,(-4.8,-4.03,0),.67,148),(8,(-4.33,-4.42,0),.55,-34),
               (8,(2.6,-5.50,0),.43,52),(5,(3.0,-5.8,0),.56,65)]:
    plant(*config)
if coastal:
    for config in [(5,(-5.65,-4.54,.40),.68,12),(8,(-5.87,-4.86,.45),.60,32),
                   (8,(-6.85,-5.55,.72),.81,-25),(7,(-6.1,-6.45,.47),.64,32),
                   (5,(12.0,-5.83,.02),.85,43),(8,(12.48,-5.38,.02),.70,-38)]:
        plant(*config)
export('coastal_exterior' if coastal else 'exterior')

bpy.ops.wm.open_mainfile(filepath=str(source / 'AnyRPG-tavern.blend'), use_scripts=False)
remove_objects(lambda name: name in {'WallsLevel1','Floor','Walls','ChimneyHearth','Chimney','StairsLanding','StairsLower','Pantry'})
soothe_textures()
for material in bpy.data.materials:
    if material.node_tree is None:
        continue
    for node in material.node_tree.nodes:
        if node.type == 'BSDF_PRINCIPLED':
            node.inputs['Roughness'].default_value = .92
if coastal:
    paint_architecture()
# Preserve the far walls and the real stair. Lower the two viewing edges below eye level.
wall = bpy.data.objects['WallsLevel1']
mesh = bmesh.new()
mesh.from_mesh(wall.data)
for v in mesh.verts:
    point = wall.matrix_world @ v.co
    if point.x > 8.6 or point.y < .10:
        point.z = min(point.z, .26)
        v.co = wall.matrix_world.inverted() @ point
mesh.to_mesh(wall.data)
mesh.free()
for name in ('Chimney','ChimneyHearth','Walls'):
    item = bpy.data.objects[name]
    mesh = bmesh.new()
    mesh.from_mesh(item.data)
    for v in mesh.verts:
        point = item.matrix_world @ v.co
        point.z = min(point.z, 3.07 if name != 'Walls' else (1.03 if point.y < 5.7 else 2.37))
        v.co = item.matrix_world.inverted() @ point
    bmesh.ops.remove_doubles(mesh, verts=list(mesh.verts), dist=.001)
    mesh.to_mesh(item.data)
    mesh.free()
library = load_props(['table_wood','table_wood_round','chair_wood','chair_wood_2','bar_counter','shelf_wood','tankard_wood',
                      'lamp_wood','candle_plate','firewood_burning','basket','barrel','sack_2','plate_wood','bucket_wood'])
for config in [
    ('bar_counter',(.65,8.35,0),.48,0), ('shelf_wood',(.3,9.65,1.24),.75,0),
    ('shelf_wood',(.3,9.65,1.96),.75,0), ('barrel',(3.49,8.69,0),.50,26),
    ('barrel',(3.78,9.60,0),.39,-10), ('basket',(1.02,6.58,0),.38,11),
    ('table_wood_round',(-.52,3.15,0),.65,0), ('table_wood',(4.0,4.45,0),.43,14),
    ('chair_wood_2',(-1.50,3.05,0),.70,83),('chair_wood_2',(.28,3.85,0),.70,-42),
    ('chair_wood_2',(-.18,2.18,0),.70,26),('chair_wood',(4.13,5.42,0),.54,190),
    ('chair_wood_2',(4.76,3.68,0),.70,-32),('chair_wood_2',(3.12,3.93,0),.70,48),
    ('candle_plate',(-.53,3.17,.83),.39,0), ('tankard_wood',(-.76,3.34,.84),.38,23),
    ('plate_wood',(-.22,3.10,.83),.34,11),('candle_plate',(4.32,4.55,.81),.40,0),
    ('tankard_wood',(3.9,4.72,.81),.40,-42), ('plate_wood',(3.92,4.20,.81),.33,0),
    ('tankard_wood',(-.42,8.36,1.04),.39,0),('tankard_wood',(.04,8.37,1.04),.41,22),
    ('tankard_wood',(.48,9.43,1.61),.39,42),('tankard_wood',(-.15,9.43,1.61),.39,0),
    ('lamp_wood',(-.96,8.18,1.05),.37,0),('lamp_wood',(-4.1,5.8,1.92),.38,0),
    ('sack_2',(-1.88,9.56,0),.57,24),('bucket_wood',(-2.4,7.54,0),.34,20),
    ('firewood_burning',(-2.72,10.59,.21),.45,20),('lamp_wood',(5.11,2.85,1.87),.31,0),
]:
    place(*config)
export('coastal_interior' if coastal else 'interior')
