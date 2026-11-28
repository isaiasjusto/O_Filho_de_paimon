"""Build one review house from the credited Blender art; no game scenes are modified."""
import bmesh
import bpy
from mathutils import Matrix, Vector
from pathlib import Path
import math
import random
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
    filename = 'material_atlas.png' if name == 'plaster' else 'coast-atlas-v2.png'
    atlas_path = Path(__file__).resolve().parents[1] / 'art_lab' / 'source' / filename
    atlas = bpy.data.images.load(str(atlas_path), check_existing=True)
    row, col = {'roof': (1, 1), 'granite': (1, 0), 'oak': (0, 0),
                'plaster': (0, 1), 'heath': (0, 1)}[name]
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
    for item in bpy.context.scene.objects:
        if item.type != 'MESH' or not item.data.uv_layers.active:
            continue
        for face in item.data.polygons:
            if not item.data.materials:
                continue
            mat = item.data.materials[face.material_index]
            if not mat or mat.name not in {'Brick', 'DarkStone', 'StoneWall'}:
                continue
            normal = item.matrix_world.to_3x3() @ face.normal
            for loop in face.loop_indices:
                point = item.matrix_world @ item.data.vertices[item.data.loops[loop].vertex_index].co
                u = point.y if abs(normal.x) > abs(normal.y) else point.x
                v = point.y if abs(normal.z) > .65 else point.z
                item.data.uv_layers.active.data[loop].uv = (u / 2.35, v / 2.35)


def pigment(name, color):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes['Principled BSDF']
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Roughness'].default_value = .91
    return material


def board(name, point, size, material, rotation=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=point)
    item = bpy.context.object
    item.name = name
    item.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    item.rotation_euler.z = rotation
    item.data.materials.append(material)
    edge = item.modifiers.new('Worn edges', 'BEVEL')
    edge.width = .038
    edge.segments = 2
    item.modifiers.new('Weighted corner normals', 'WEIGHTED_NORMAL')
    return item


def brace(name, a, b, width, material):
    start, end = Vector(a), Vector(b)
    member = board(name, (start+end)/2, (width,width,(end-start).length), material)
    member.rotation_euler = (end-start).to_track_quat('Z', 'Y').to_euler()


def masonry_piece(name, outline, y, depth, material):
    count = len(outline)
    vertices = [(x, side, z) for side in (y, y+depth) for x,z in outline]
    faces = [tuple(range(count)), tuple(range(2*count-1,count-1,-1))]
    faces += [(i, i+count, (i+1)%count+count, (i+1)%count) for i in range(count)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    uv = mesh.uv_layers.new()
    for face in mesh.polygons:
        for loop in face.loop_indices:
            x, py, z = mesh.vertices[mesh.loops[loop].vertex_index].co
            uv.data[loop].uv = ((x+py*.47)/2.35,z/2.35)
    item = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(item)
    mesh.materials.append(material)
    edit = bmesh.new()
    edit.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
    edit.to_mesh(mesh)
    edit.free()
    bevel = item.modifiers.new('Dressed edge', 'BEVEL')
    bevel.width = .025
    bevel.segments = 2
    return item


def hero_frontage(oak):
    stone = bpy.data.materials.new('Chapel masonry')
    bake_material(stone, painted('granite'))
    lime = bpy.data.materials.new('Upper bay limewash')
    bake_material(lime, painted('plaster'))
    red_tile = bpy.data.materials.new('Bay tile')
    bake_material(red_tile, painted('roof'))
    bronze = pigment('Weathered bronze', (.29,.18,.085))
    amber = pigment('Amber bottle glass', (.38,.155,.037))
    shader = amber.node_tree.nodes['Principled BSDF']
    shader.inputs['Emission Color'].default_value = (.90,.44,.095,1)
    shader.inputs['Emission Strength'].default_value = .68
    x, y = -3.45, -2.15
    # A former chapel against the inn's existing stone wing. Each voussoir is its own solid.
    masonry_piece('Chapel gable', [(x-1.22,2.55),(x+1.22,2.55),(x+1.09,3.53),
                                  (x,4.70),(x-1.09,3.53)], y+.06,.49,stone)
    masonry_piece('Closed chapel door', [(x-.64,.35),(x+.64,.35),(x+.64,1.91),
                                         (x+.46,2.28),(x,2.74),(x-.46,2.28),(x-.64,1.91)], y+.09,.26,oak)
    for side in (-1,1):
        for i in range(5):
            board('Portal staggered jamb', (x+side*(.81+(i%2)*.075),y-.014,.515+.363*i),
                  (.46+(i%2)*.14,.43,.35), stone)
        brace('Gable coping', (x+side*1.19,y-.12,3.51), (x,y-.12,4.74), .17,stone)
        brace('Gable inner molding', (x+side*.84,y-.14,3.56), (x,y-.14,4.46), .09,stone)
        board('Pinnacle base', (x+side*1.12,y-.07,3.55),(.26,.33,.34),stone)
    for side in (-1,1):
        for i in range(7):
            t, u = i/7,(i+1)/7
            points = [(x+side*r*math.cos(a*math.pi/2),1.95+h*a)
                      for r,h,a in [(.64,.79,t),(.86,1.00,t+.025),(.86,1.00,u),(.64,.79,u-.025)]]
            masonry_piece('Pointed voussoir', points, y-.30,.44,stone)
    masonry_piece('Portal keystone', [(x-.10,2.76),(x+.10,2.76),(x+.21,2.98),
                                       (x,3.12),(x-.21,2.98)],y-.34,.46,stone)
    for i in range(3):
        board('Chapel approach', (x,y-.25-i*.27,.24-i*.085), (2.20+i*.17,.63,.16),stone,.016*(i-1))
    board('Gable cross upright', (x,y-.13,4.83),(.095,.13,.52),stone)
    board('Gable cross arms', (x,y-.13,4.90),(.36,.13,.085),stone)
    for a in range(12):
        theta = math.tau*a/12
        board('Oculus stone', (x+math.cos(theta)*.26,y-.045,3.68+math.sin(theta)*.26),(.12,.20,.12),stone)
    board('Amber oculus', (x,y+.035,3.67),(.39,.12,.38),amber)
    for sign in (-1,1):
        board('Iron lantern arm', (x+sign*1.01,y-.33,1.61),(.085,.49,.083),bronze)
        board('Portal lantern glass', (x+sign*1.01,y-.58,1.46),(.17,.18,.29),amber)
        for z in (1.29,1.64):
            board('Lantern brass rim', (x+sign*1.01,y-.58,z),(.24,.23,.072),bronze)

    left,right,front,back = 6.0,8.85,-2.10,-.30
    middle = (left+right)*.5
    masonry_piece('Jetty face', [(left,2.89),(right,2.89),(right,4.68),(middle,5.85),(left,4.68)],
                  front,.26,lime)
    for x in (left,right):
        board('Jetty return wall', (x,(front+back)/2,3.81),(.19,back-front,1.78),lime)
        board('Jetty corner oak', (x,front-.08,3.77),(.18,.23,1.94),oak)
        brace('Jetty knee brace', (x,back,1.95), (x,front,2.91), .19,oak)
        brace('Jetty gable rafter', (x+(.18 if x == right else -.18),front-.26,4.68),
              (middle,front-.26,5.92), .16,oak)
    for z in (2.87,4.67):
        board('Jetty transverse tie', (middle,front-.12,z),(3.04,.25,.20),oak)
    for edge in (-1,1):
        edge_x = middle+edge*1.57
        run = ((edge_x-middle)**2+1.18**2)**.5
        roof = board('Cross-gabled bay roof', ((edge_x+middle)/2,(front+back)/2,5.30),
                     (run+.13,2.38,.15),red_tile)
        roof.rotation_euler.y = edge*math.atan2(1.18,1.57)
        brace('Bay face diagonal', (middle+edge*1.28,front-.12,3.02),
              (middle+edge*.80,front-.12,3.61), .12,oak)
    for x in (middle-.43,middle+.43):
        board('Jetty window recess', (x,front-.06,3.83),(.72,.17,1.17),oak)
        board('Jetty amber glass', (x,front-.16,3.85),(.53,.08,.95),amber)
        for z in (3.32,3.82,4.33):
            board('Jetty window transom', (x,front-.22,z),(.58,.08,.06),oak)
        board('Jetty window mullion', (x,front-.22,3.82),(.072,.08,1.05),oak)


def coastal_details():
    oak = bpy.data.materials.new('Salt-worn oak')
    bake_material(oak, painted('oak'))
    sail = pigment('Faded sailcloth', (.115, .248, .201))
    stripe = pigment('Old sailcloth seam', (.46, .40, .22))
    hero_frontage(oak)
    bays = [(0, 2.45), (.43, 2.37), (.92, 2.20), (1.53, 1.90), (1.62, 1.72)]
    # A hanging awning frames the small market and leaves the courtyard route open.
    vertices = [(.16 + j*.43, -.88-depth, height-(j%2)*.032)
                for depth,height in bays for j in range(12)]
    faces = [(12*i+j,12*i+j+1,12*(i+1)+j+1,12*(i+1)+j)
             for i in range(4) for j in range(11)]
    mesh = bpy.data.meshes.new('Curved canvas with sewn bays')
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    canopy = bpy.data.objects.new('Canvas at the fish counter', mesh)
    bpy.context.collection.objects.link(canopy)
    for material in (sail,stripe):
        mesh.materials.append(material)
    for face in mesh.polygons:
        face.material_index = int(face.index % 11 in (0, 4, 5, 10))
    canopy.modifiers.new('Canvas hem thickness', 'SOLIDIFY').thickness = .025
    for x in (.34, 4.73):
        board('Weathered awning upright', (x,-2.36,.94), (.12,.13,1.91), oak)
    board('Market front beam', (2.53,-2.38,1.90), (4.59,.10,.12), oak)
    for x, handedness in [(.34,1),(4.73,-1)]:
        brace('Knee brace under the awning', (x,-2.36,1.43), (x+handedness*.41,-2.36,1.89), .11, oak)
    board('Market worktop', (2.53,-1.79,.78), (3.43,.57,.13), oak)
    for x in (1.30, 3.72):
        board('Market worktop support', (x,-1.79,.38), (.15,.48,.76), oak)
    for i in range(19):
        board('Quay deck plank', (11.37 + i*.27, -5.65 + math.sin(i)*.025, -.46),
              (.258, 1.90+math.cos(i*.42)*.16, .13), oak, .045)
    for x in (12.05, 13.95, 15.95):
        for y in (-6.51, -4.76):
            board('Quay mooring post', (x,y,-.62), (.18,.20,1.40), oak, .15)
    hemp = pigment('Salt-aged hemp', (.30,.225,.115))
    for y in (-6.51,-4.76):
        for a,b in ((12.05,13.95),(13.95,15.95)):
            rope = bpy.data.curves.new('Weighted quay rope','CURVE')
            rope.dimensions = '3D'
            rope.bevel_depth = .026
            rope.bevel_resolution = 2
            line = rope.splines.new('POLY')
            line.points.add(10)
            for i, point in enumerate(line.points):
                t = i/10
                point.co = (a+(b-a)*t,y,.045-.24*math.sin(math.pi*t),1)
            rope.materials.append(hemp)
            bpy.context.collection.objects.link(bpy.data.objects.new('Quay rope',rope))
    for index in range(3):
        board('Quay approach tread', (10.70 + index*.22,-5.62,-.10-index*.10), (.37,1.64,.23), oak)
    # The original front wall has inset masonry, but the openings have no sill or shading hood.
    bpy.context.view_layer.update()
    windows = [obj for obj in bpy.context.scene.objects if obj.name.startswith('WindowsLevel') and
               'Front' in obj.name and obj.type == 'MESH']
    for item in windows:
        corners = [item.matrix_world @ Vector(point) for point in item.bound_box]
        x = (min(point.x for point in corners)+max(point.x for point in corners))*.5
        y = min(point.y for point in corners)
        z = min(point.z for point in corners)
        if max(point.x for point in corners)-min(point.x for point in corners) < .45:
            continue
        board('Reclaimed lintel', (x,y-.09,z+1.02), (1.14,.20,.115), oak)
        board('Deep weathered window sill', (x,y-.14,z-.07), (1.16,.30,.13), oak)
    for x in (-.8, 8.7):
        brace('Braced left side of gallery', (x,-1.46,2.08), (x+.56,-1.46,2.87), .13, oak)


def coast_rocks():
    layout = {
        1: [(12,-7.3,-.84,2.0,.8,.65,-14),(16.6,-4.1,-1.15,2.2,1.3,.86,40),
            (-7.8,-5.9,.45,2.2,1.5,1.12,24),(20.8,17.2,-1.13,4.1,3,1.55,5),
            (8.6,18.3,-.06,8.0,5.0,3.1,-10),(14.2,15.6,-.68,5.6,3.8,2.65,32),
            (10.4,-7.6,-.35,3.14,1.7,1.21,24),(-3.2,-8.0,-.1,3.88,1.38,1.24,5)],
        2: [(13.4,-8.7,-1.05,2.8,1.15,1.02,25),(16.2,4.6,-1.24,3.8,1.45,1.24,27),
            (-7.45,-6.8,.35,1.7,1.20,1.02,-8),(24,20,-1.2,4.3,3.8,2.6,42),
            (5.3,18.5,.1,4.0,5.5,4.1,6),(11.8,17.4,-.06,5.6,3.9,3.4,-12),
            (14.8,-9.2,-1.04,3.4,3.0,1.16,-15),(-1.1,-9.7,-.2,3.18,2.6,1.72,52)],
        4: [(12.26,-4.5,-.73,1.7,1.0,.73,-10),(16.1,1.2,-1.31,2.8,1.5,1.25,61),
            (-6.0,-5.7,.12,1.6,1.05,.9,-30),(21.7,19,-1.18,4.3,3.2,1.6,-30),
            (0.0,19,.2,8.0,5.5,4.9,-40),(14.7,13.2,-.72,5.4,3.55,1.8,40),
            (13.4,-7.8,-1.12,3.1,1.89,1.03,-16),(5.0,-9.5,-.30,5.26,1.62,1.69,7)],
    }
    for number, positions in layout.items():
        stem = f'rock{number}'
        folder = source/'Rocks'/stem
        bpy.ops.wm.obj_import(filepath=str(folder/f'{stem}.obj'))
        rock = bpy.context.selected_objects[0]
        rock.data.transform(rock.matrix_world)
        rock.matrix_world = Matrix.Identity(4)
        coordinates = [vert.co for vert in rock.data.vertices]
        lo = Vector(tuple(min(v[i] for v in coordinates) for i in range(3)))
        hi = Vector(tuple(max(v[i] for v in coordinates) for i in range(3)))
        rock.data.transform(Matrix.Translation(Vector((-(lo.x+hi.x)/2, -(lo.y+hi.y)/2, -lo.z))))
        material = bpy.data.materials.new(f'Painted shore rock {number}')
        surface = bake_material(material, bpy.data.images.load(str(folder/f'{stem}.png')))
        normal_texture = material.node_tree.nodes.new('ShaderNodeTexImage')
        normal_texture.image = bpy.data.images.load(str(folder/f'{stem}_n.png'))
        normal_texture.image.colorspace_settings.name = 'Non-Color'
        normal = material.node_tree.nodes.new('ShaderNodeNormalMap')
        normal.inputs['Strength'].default_value = .87
        material.node_tree.links.new(normal_texture.outputs['Color'], normal.inputs['Color'])
        material.node_tree.links.new(normal.outputs['Normal'], surface.inputs['Normal'])
        rock.data.materials.clear()
        rock.data.materials.append(material)
        colors = rock.data.color_attributes.new(name='Rock tide marks and lichens',type='FLOAT_COLOR',domain='POINT')
        for vertex in rock.data.vertices:
            vx,vy,vz = vertex.co
            px,py,pz = (vx/(hi.x-lo.x),vy/(hi.y-lo.y),vz/(hi.z-lo.z))
            patch = math.sin(px*15+py*8)*math.cos(py*13-pz*6)
            moss = max(0,min(1,(pz-.38)*2.8+patch*.48))
            low = min(1,.63+pz*.74)
            colors.data[vertex.index].color = (low*(1-moss*.20),low*(1+moss*.04),low*(1-moss*.41),1)
        for i, (x,y,z,w,d,h,angle) in enumerate(positions):
            item = rock if i == 0 else rock.copy()
            if i:
                bpy.context.collection.objects.link(item)
            item.name = 'Rock on the tidal ledge'
            item.location = (x,y,z)
            item.scale = (w/(hi.x-lo.x), d/(hi.y-lo.y), h/(hi.z-lo.z))
            item.rotation_euler.z = math.radians(angle)

def terrain_albedo():
    size = 1536
    x,y = np.meshgrid(np.linspace(-38,34,size),np.linspace(-21,47,size))
    cobble = bpy.data.images.load(str(source/'cobblestone_floor_001_diff_1k.jpg'),check_existing=True)

    def tile(image, repeat, u_bias=0):
        w,h = image.size
        pixels = np.empty(w*h*4,dtype=np.float32)
        image.pixels.foreach_get(pixels)
        u = ((x/repeat + u_bias) % 1 * w).astype(int)
        v = ((y/repeat) % 1 * h).astype(int)
        return pixels.reshape(h,w,4)[v,u,:3]

    grass = tile(painted('heath'),3.6)
    stone = tile(cobble,2.7)
    waviness = .31*np.sin(x*.78+y*.83)+.23*np.cos(x*1.4-y*1.2)
    forecourt = (1 - ((x-3.51)/10.6)**2 - ((y+2.25)/5.05)**2) * 1.8
    entry_path = .99-np.abs(x+2.75+.23*(y+5.9))*.61
    quay_path = .68-np.abs(y+5.32+(.16*(x-10))) *.81
    quay_path -= np.maximum(0,4.4-x)*.31 + np.maximum(0,x-12.2)*.29
    road = np.maximum(forecourt, np.maximum(entry_path-np.maximum(0,y+2)*.54,quay_path))
    blend = np.clip((road+waviness)*1.85+.28,0,1)[...,None]
    canvas = np.ones((size,size,4),dtype=np.float32)
    canvas[...,:3] = (grass*[.76,.86,.64]*(1-blend) + stone*[.86,.87,.81]*blend).astype(np.float32)
    image = bpy.data.images.new('Painted terrain and winding paths',size,size)
    image.pixels.foreach_set(canvas.ravel())
    image.update()
    image.pack()
    return image


def terrain():
    paving = bpy.data.materials.new('Cobbles and coastal growth')
    bake_material(paving, terrain_albedo())
    cliff = bpy.data.materials.new('The sea-worn retaining edge')
    bake_material(cliff, painted('granite'))
    sections = [(46,32.5),(30,26.2),(23,21.4),(17,19.5),(12,17.3),(8,15.2),(4,15.5),
                (0,14.9),(-3,13.7),(-5,13.12),(-6,13.2),(-8,12.54),(-10,12.1),(-13,10.6),(-20,11.9)]
    verts = []
    for y, edge in sections:
        damp = max(0.0, min(1.0, (-y-2.0) / 4.0))
        verts.extend([(x,y,z) for x,z in [
            (-37,4.7),(-19,3.5+math.sin(y*.36)*1.25),(-9.1,1.6+math.cos(y*.4)*.42),(-6.25,.78*damp),
            (-4.40 + damp*math.sin(y*.70)*.75,.0),(-.65,.0),(5.25,.0),(8.8,.0),(11.25,-.03),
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
    for mat in (paving,cliff):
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
        face.material_index = int(col >= 9)
        for loop in face.loop_indices:
            x,y,z = mesh.vertices[mesh.loops[loop].vertex_index].co
            uv.data[loop].uv = ((x+38)/72,(y+21)/68) if col < 9 else (x/2.4,(y+z*.94)/2.4)


def coast_grasses():
    rng = random.Random(571)
    vertices = []
    faces = []
    shades = []
    patches = [(-4.9,-5.3,.05,1.0),(-6.3,-5.65,.53,.85),(-5.8,-3.9,.08,.6),
               (-5.4,-.80,.05,.7),(-3.3,-6.4,0,.49),(-1.3,-7.11,0,.85),
               (2.2,-7.15,0,.66),(5.2,-7.36,0,.8),(8.25,-7.2,0,1.1),
               (9.94,-6.78,0,.70),(11.7,-7.1,-.08,.80),(11.89,-4.01,-.06,.56),
               (12.51,-3.25,-.05,.63),(13.48,-2.05,-.06,.50),(13.5,-.80,-.06,.80),
               (12.84,2.38,-.05,.86),(10.9,4.34,-.05,.78)]
    for x,y,z,radius in patches:
        for i in range(140):
            angle = rng.uniform(0, math.tau)
            offset = radius*rng.random()**.65
            tip = rng.uniform(.085,.29) * (1.18-offset/(radius*2.7))
            width = rng.uniform(.012,.035)
            px, py = x+math.cos(angle)*offset, y+math.sin(angle)*offset
            cx,cy = math.sin(angle)*width, -math.cos(angle)*width
            reach = tip*rng.uniform(.20,.54)
            dx,dy = math.cos(angle)*reach,math.sin(angle)*reach
            j = len(vertices)
            vertices.extend(((px-cx,py-cy,z-.05),(px+cx,py+cy,z-.05),
                             (px+cx*.68+dx*.45,py+cy*.68+dy*.45,z+tip*.57),
                             (px-cx*.68+dx*.45,py-cy*.68+dy*.45,z+tip*.57),
                             (px+dx,py+dy,z+tip)))
            faces.extend(((j,j+1,j+2,j+3),(j+3,j+2,j+4)))
            tone = rng.uniform(.71,1.10)
            shades.extend((tone*.54,tone*.59,tone*.79,tone*.86,tone))
    mesh = bpy.data.meshes.new('Salt meadow blades')
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    color = mesh.color_attributes.new(name='Blade tone',type='FLOAT_COLOR',domain='POINT')
    for index,value in enumerate(shades):
        color.data[index].color = (value*.83,min(1,value),value*.58,1)
    grass = pigment('Wind-brushed salt meadow',(.25,.33,.105))
    mesh.materials.append(grass)
    bpy.context.collection.objects.link(bpy.data.objects.new('Planted verge',mesh))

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
    for x,y,z,ratio,angle in [(-9.5,5.7,1.6,1.52,-.32),(-7.2,12.1,.9,1.27,.25),
                              (-3.9,14,0,1.38,1.38),(2.7,14.5,0,.88,2.14),
                              (7.4,17.6,0,1.26,.11),(-10.2,-9.0,1.33,.9,-.29)]:
        copy = tree.copy()
        bpy.context.collection.objects.link(copy)
        copy.location = (x,y,z)
        copy.scale = (scale*ratio,)*3
        copy.rotation_euler.z = angle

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
    coastal_details()
    coast_rocks()
    coast_grasses()
library = load_props(['barrel','basket','bucket_wood','lamp_wood','sack_2','plate_wood'])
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
    for config in [('basket',(1.4,-1.76,.86),.25,-22),('plate_wood',(2.61,-1.76,.86),.43,20),
                   ('sack_2',(3.55,-2.22,0),.72,30),('barrel',(4.50,-1.67,0),.45,73),
                   ('basket',(10.95,-5.05,0),.34,-12),('barrel',(12.40,-4.80,-.41),.39,19)]:
        place(*config)
    clusters = [(-6.3,-6.4,.54),(-6.5,-4.4,.69),(-5.2,-5.9,.20),
                (-5.2,-1.7,.14),(-5.9,.2,.18),(10.8,-3.1,0),(11.55,-6.6,-.16),
                (12.9,-7.4,-.47),(13.1,-3.9,-.40),(14.2,1.0,0),(9.5,8.0,0)]
    templates = [o for o in bpy.context.scene.objects if o.name.startswith(('LP_Plant07','LP_Plant08'))][:4]
    for index, (x,y,z) in enumerate(clusters):
        for i in range(7):
            obj = templates[(index+i)%len(templates)].copy()
            bpy.context.collection.objects.link(obj)
            angle = i*2.4+index*.71
            obj.location = (x+math.cos(angle)*i*.14, y+math.sin(angle)*i*.16,z)
            obj.scale *= .65+(i%3)*.42
            obj.rotation_euler.z = angle
export('coastal_exterior' if coastal else 'exterior')

bpy.ops.wm.open_mainfile(filepath=str(source / 'AnyRPG-tavern.blend'), use_scripts=False)
remove_objects(lambda name: name in {'WallsLevel1','Floor','Walls','ChimneyHearth','Chimney','StairsLanding','StairsLower','Pantry'})
if coastal:
    bpy.data.objects.remove(bpy.data.objects['Pantry'], do_unlink=True)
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
    divider = coastal and -.015 < point.x < 6.15 and 5.15 < point.y < 7.00
    if point.x > 8.6 or point.y < .10 or divider:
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
        wall_height = (.22 if point.y < 8.4 else 2.32) if coastal else (1.03 if point.y < 5.7 else 2.37)
        point.z = min(point.z, 3.07 if name != 'Walls' else wall_height)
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
if coastal:
    oak = bpy.data.materials.new('Interior oak trim')
    bake_material(oak, painted('oak'))
    wall_fill = bpy.data.materials.new('Hearth wall masonry')
    bake_material(wall_fill, painted('granite'))
    rust = pigment('Indigo and madder runner', (.107,.065,.095))
    red = pigment('Madder woven center', (.235,.055,.042))
    trim = pigment('Undyed rug stitches', (.55,.36,.19))
    window = pigment('Blue bottle glass', (.057,.115,.132))
    window.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = (.15,.26,.31,1)
    window.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = .27
    for x,y,w,d in [(-.52,3.15,3.2,2.54),(4.0,4.45,2.76,2.12),(7.0,1.02,1.45,1.71)]:
        board('Woven rug ground', (x,y,.025), (w,d,.025), rust)
        board('Woven rug center', (x,y,.038), (w-.21,d-.21,.025), red)
        for side in (-1,1):
            board('Rug binding', (x,y+side*d*.448,.049), (w-.12,.035,.018), trim)
            board('Rug binding', (x+side*w*.45,y,.049), (.035,d-.12,.018), trim)
    for x in (-3.5,-1.25,1.05,3.45,6.1):
        board('Oak rear wall pilaster', (x,10.32,1.37), (.18,.19,2.66), oak)
    board('Oak rear lintel', (1.28,10.31,2.64), (10.5,.19,.17), oak)
    masonry_piece('Continuous wall behind the bar', [(-1.72,.0),(6.72,.0),(6.72,2.63),(-1.72,2.63)],
                  10.41,.24,wall_fill)
    for i in range(17):
        board('Service area floorboard', (.19 + i*.35,8.00,.026), (.347,5.46,.046), oak)
    board('Dark blue glazing behind the west stone openings', (-5.57,6.84,1.70), (.075,5.0,.89), window)
    for y in (5.39,8.90):
        board('Leaded window', (-5.37,y,1.67), (.063,.78,.91), window)
        for edge in (-.40,.40):
            board('Window side', (-5.30,y+edge,1.67), (.12,.097,.95), oak)
        for height in (1.20,1.66,2.12):
            board('Window crosspiece', (-5.30,y,height), (.12,.84,.081), oak)
        board('Window mullion', (-5.30,y,1.67), (.12,.070,.93), oak)
    for config in [('table_wood',(-2.69,7.45,0),.46,-6),('chair_wood_2',(-1.74,7.5,0),.64,-84),
                   ('plate_wood',(-2.56,7.45,.85),.39,-8),('candle_plate',(-2.9,7.48,.85),.46,9),
                   ('barrel',(7.62,7.32,0),.48,13),('sack_2',(7.74,6.72,0),.59,19),
                   ('basket',(6.98,7.14,0),.38,34),('barrel',(-3.78,8.64,0),.45,70),
                   ('tankard_wood',(1.06,9.50,1.61),.39,-30),('plate_wood',(1.33,9.42,1.61),.37,41),
                   ('shelf_wood',(4.6,9.79,1.28),.81,0),('bucket_wood',(4.17,9.66,1.65),.34,-14),
                   ('tankard_wood',(4.78,9.63,1.68),.43,26),('basket',(5.17,9.66,1.65),.31,12),
                   ('bar_counter',(1.8,6.63,0),.32,0),('tankard_wood',(2.35,6.69,.72),.39,21),
                   ('basket',(1.22,6.6,.72),.31,-30)]:
        place(*config)
export('coastal_interior' if coastal else 'interior')
