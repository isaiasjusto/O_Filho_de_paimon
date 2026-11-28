"""Author the Beco da Cal tavern in metres, then export one pivoted FBX for Unreal."""
from pathlib import Path
import json
import math
import random
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Art" / "Tavern"
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
randomizer = random.Random(221)


def collection(name):
    result = bpy.data.collections.new(name)
    scene.collection.children.link(result)
    return result


structure = collection("01 — Stone and lime")
woodwork = collection("02 — Oak, doors and curved gallery")
slate = collection("03 — Hipped slate roof")
frontage = collection("04 — Textile, lights and signage")
context = collection("05 — Street framing study")
review = collection("06 — Render study")
palette = {}

atlas = bpy.data.images.load(str(OUT / "Prancha_materiais.png"))
width, height = atlas.size
pixels = np.empty(width * height * 4, dtype=np.float32)
atlas.pixels.foreach_get(pixels)
pixels = pixels.reshape(height, width, 4)


def swatch(name, col, row):
    x, y = width // 2, height // 2
    sample = pixels[row*y+3:(row+1)*y-3, col*x+3:(col+1)*x-3]
    image = bpy.data.images.new(name, x-6, y-6, alpha=False)
    image.pixels.foreach_set(sample.ravel())
    image.update()
    image.filepath_raw = str(OUT / (name + ".png"))
    image.file_format = "PNG"
    image.save()
    image.pack()
    return image


plaster_map = swatch("T_Lime", 0, 1)
slate_map = swatch("T_Slate", 1, 1)
stone_map = swatch("T_Gneiss", 0, 0)
oak_map = swatch("T_Oak", 1, 0)


def material(name, color, roughness, image=None, metal=0.0, emit=0.0, bump=.0):
    palette[name] = {"rgb": color, "roughness": roughness, "metallic": metal,
                     "emission": emit, "texture": image.name if image else None}
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    if image:
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = image
        tint = nodes.new("ShaderNodeMixRGB")
        tint.blend_type = "MULTIPLY"
        tint.inputs[0].default_value = 1.0
        tint.inputs[2].default_value = (*color, 1)
        links.new(texture.outputs["Color"], tint.inputs[1])
        links.new(tint.outputs["Color"], shader.inputs["Base Color"])
        if bump:
            relief = nodes.new("ShaderNodeBump")
            relief.inputs["Strength"].default_value = bump
            relief.inputs["Distance"].default_value = .035
            links.new(texture.outputs["Color"], relief.inputs["Height"])
            links.new(relief.outputs["Normal"], shader.inputs["Normal"])
    if emit:
        shader.inputs["Emission Color"].default_value = (*color, 1)
        shader.inputs["Emission Strength"].default_value = emit
    return mat


lime = material("Lime", (1,.93,.79), .93, plaster_map, bump=.24)
lime_damp = material("Lime_Damp", (.73,.68,.54), .95, plaster_map, bump=.20)
stones = [material("Gneiss_"+label, color, rough, stone_map, bump=.42) for label,color,rough in [
    ("Ash",(.82,.85,.83),.91), ("Warm",(.97,.88,.73),.87), ("Cold",(.63,.72,.76),.92),
    ("Moss",(.61,.67,.37),.91), ("Wet",(.53,.60,.64),.59)]]
oak = material("Oak", (.63,.52,.46), .83, oak_map, bump=.33)
oak_high = material("Oak_Worn", (.89,.73,.55), .74, oak_map, bump=.28)
oak_door = material("Oak_Madder", (.67,.34,.28), .81, oak_map, bump=.28)
iron = material("Salt_Iron", (.055,.049,.042), .57, metal=.71)
lead = material("Lead", (.13,.106,.074), .51, metal=.62)
dark = material("Recess", (.026,.022,.016), .96)
slates = [material("Slate_"+name, color,.88,slate_map,bump=.23) for name,color in [
    ("Denim",(.75,.89,1)), ("Storm",(.53,.61,.79)), ("Pale",(.89,.95,1)),
    ("Violet",(.65,.59,.79)), ("Lichen",(.68,.66,.49))]]
glass = [material("Glass_"+name, color,.27,metal=.15,emit=glow) for name,color,glow in [
    ("Bottle",(.087,.162,.118),.05),("Sea",(.075,.166,.19),.08),("Olive",(.27,.26,.092),.12),
    ("Amber",(.59,.28,.052),.79),("Gold",(.89,.53,.13),1.19)]]
lantern = material("Lantern_Glow", (1.0,.54,.12), .29, emit=3.3)
cloth_blue = material("Cloth_Indigo", (.054,.082,.23), .91)
cloth_linen = material("Cloth_Linen", (.65,.52,.32), .94)
brass = material("Brass", (.45,.24,.076), .61, metal=.54)
foliage = [material("Leaf_"+name,color,.84) for name,color in [
    ("Deep",(.058,.105,.031)),("Fern",(.15,.21,.055)),("Tips",(.29,.32,.075))]]
flower = material("Heather", (.30,.124,.24), .79)
soil = material("Road_Bed", (.103,.094,.064), .98, stone_map)
sea = material("Sea", (.060,.214,.250), .28, emit=.06)


def register(obj, owner, name, mat):
    obj.name = name
    owner.objects.link(obj)
    for other in list(obj.users_collection):
        if other != owner:
            other.objects.unlink(obj)
    if mat:
        obj.data.materials.append(mat)
    return obj


def setup_uv(mesh, repeat=.82):
    uv = mesh.uv_layers.active or mesh.uv_layers.new(name="Surface")
    for poly in mesh.polygons:
        x,y,z = map(abs,poly.normal)
        for index in poly.loop_indices:
            point = mesh.vertices[mesh.loops[index].vertex_index].co
            u, v = (point.y, point.z) if x >= max(y,z) else (point.x, point.z) if y > z else (point.x, point.y)
            uv.data[index].uv = (u*repeat,v*repeat)


def bevel(obj, amount, segments=2):
    if amount:
        modifier = obj.modifiers.new("Worn edges", "BEVEL")
        modifier.width = amount
        modifier.segments = segments
        obj.modifiers.new("Weighted corner normals","WEIGHTED_NORMAL")


def mesh_obj(owner,name,points,faces,mat,radius=.0,repeat=.82, recalc=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    if recalc:
        edit = bmesh.new()
        edit.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
        edit.to_mesh(mesh)
        edit.free()
    setup_uv(mesh,repeat)
    obj = register(bpy.data.objects.new(name,mesh),owner,name,mat)
    bevel(obj,radius)
    return obj


def solid(owner,name,outline,offset,mat,radius=.02,repeat=.82):
    front = [Vector(p) for p in outline]
    back = [p + Vector(offset) for p in front]
    count = len(front)
    faces = [tuple(range(count)),tuple(range(2*count-1,count-1,-1))]
    faces.extend((i,(i+1)%count,(i+1)%count+count,i+count) for i in range(count))
    return mesh_obj(owner,name,front+back,faces,mat,radius,repeat,recalc=True)


def box(owner,name,center,size,mat,radius=.027,angle=.0):
    x,y,z = center
    dx,dy,dz = (value/2 for value in size)
    if angle:
        turn = math.radians(angle)
    else:
        turn = 0.
    cs,sn = math.cos(turn), math.sin(turn)
    vertices = [(x+cs*px-sn*py,y+sn*px+cs*py,z+pz)
                for pz in (-dz,dz) for px,py in ((-dx,-dy),(dx,-dy),(dx,dy),(-dx,dy))]
    faces = [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    return mesh_obj(owner,name,vertices,faces,mat,radius)


def beam(owner,name,start,end,width,depth,mat=oak,radius=.026):
    a,b = Vector(start),Vector(end)
    tangent = (b-a).normalized()
    v = tangent.cross(Vector((0,1,0)))
    if v.length_squared < .02:
        v = tangent.cross(Vector((0,0,1)))
    v.normalize()
    w = tangent.cross(v)
    v *= width/2
    w *= depth/2
    corners = (a-v-w,a+v-w,a+v+w,a-v+w)
    return solid(owner,name,corners,b-a,mat,radius)


def stone_block(owner, name, x,y,z,dx,dy,dz,mat):
    points = []
    for pz in (-dz/2,dz/2):
        for u,v in ((-1,-1),(1,-1),(1,1),(-1,1)):
            points.append((x+u*dx/2+randomizer.uniform(-.035,.035),
                           y+v*dy/2+randomizer.uniform(-.024,.024),
                           z+pz+randomizer.uniform(-.028,.028)))
    return mesh_obj(owner,name,points,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),
                    (2,3,7,6),(3,0,4,7)],mat,.042,1.24)


def arch_points(width, rise, level, count=24):
    return [(width*math.cos(math.pi*i/count),level+rise*math.sin(math.pi*i/count))
            for i in range(count+1)]


# Floor datum is the underside of the inn threshold. The public street passes below it.
W, FRONT, BACK = 3.03, 2.95, -3.18
box(structure,"Lime shell rear",(0,BACK+.12,2.64),(6.06,.25,4.4),lime)
for side in (-1,1):
    box(structure,"Lime shell flank",(side*(W-.13),-.09,2.63),(.28,6.08,4.39),lime)
    box(structure,"Lime shell entrance wing",(side*2.12,FRONT-.12,1.76),(1.86,.25,2.78),lime)
box(structure,"Lime shell above gallery",(0,FRONT-.28,3.97),(6.06,.36,3.12),lime)
box(structure,"Lime shell upper sill",(0,-.19,4.95),(6.11,6.12,.40),lime_damp)
box(woodwork,"Threshold floor", (0,-.11,.42),(6.04,6.16,.19),oak_high)
for side in (-1,1):
    for row in range(3):
        z = .18+row*.29
        for column in range(10):
            y = BACK+.12+column*.64+(row%2)*.29
            stone_block(structure,"Raised gneiss foundations",side*W,y,z,.31,.60,.285,
                        randomizer.choice(stones[:4]))
        for column in range(3):
            x=side*(1.42+column*.60+(row%2)*.13)
            stone_block(structure,"Entrance wing plinth",x,FRONT+.018,z,.58,.29,.282,
                        randomizer.choice(stones))
        stone_block(structure,"Square corner quoin",side*W,FRONT+.014,z,.42,.45,.298,stones[row%3])
    for row in range(10):
        z=1.02+row*.299
        stone_block(structure,"Interlocked corner quoin",side*(W-.055),FRONT-.03,z,
                    .29+(row%2)*.23,.37,.294,stones[row%3])
    for y in (FRONT+.10,BACK+.05):
        beam(woodwork,"Running corner post",(side*2.84,y,.68),(side*2.88,y,5.22),.22,.25)
    y = FRONT+.117
    for x in (side*1.69,side*2.43):
        beam(woodwork,"Ground floor stud",(x,y,.89),(x+.03,y,3.08),.135,.141)
    beam(woodwork,"Diagonal timber brace",(side*2.76,y,.91),(side*2.33,y,1.76),.142,.127)
    for y in (-2.63,-.83,1.02,2.42):
        beam(woodwork,"Side wall stud",(side*3.10,y,.92),(side*3.10,y+.02,5.1),.16,.135)
    for z in (1.09,3.06,4.88):
        beam(woodwork,"Side wall tie",(side*3.12,BACK-.04,z),(side*3.12,FRONT+.10,z+.024),.214,.168)
    beam(woodwork,"Hipped eave wall plate",(side*3.20,BACK-.12,5.17),(side*3.20,FRONT+.10,5.17),.27,.22)
for z in (1.05,3.06,4.91):
    for side in (-1,1):
        beam(woodwork,"Front wall tie",(side*1.31,FRONT+.137,z),(side*3.02,FRONT+.123,z+.017),.14,.18)
beam(woodwork,"Gallery lintel",(-3.08,FRONT+.05,5.11),(3.05,FRONT+.05,5.11),.21,.26)


# Dressed half-moon opening and separate iron-strapped oak leaves.
entrance_y, base, shoulder = 3.13,.44,1.75
for side in (-1,1):
    for i in range(4):
        stone_block(structure,"Door dressed stone jamb",side*(1.28+.035*(i%2)), entrance_y,base+.165+.34*i,
                    .37+(i%2)*.07,.32,.319,stones[i%3])
    beam(woodwork,"Door inner oak jamb",(side*1.05,entrance_y+.084,base),(side*1.05,entrance_y+.084,shoulder),.105,.138)
inner=arch_points(1.056,.92,shoulder)
outer=arch_points(1.265,1.11,shoulder)
for i in range(24):
    a,b=inner[i],inner[i+1]
    c,d=outer[i+1],outer[i]
    solid(structure,"Radiating stone voussoir",[(x,entrance_y+.17,z) for x,z in (a,b,c,d)],
          (0,-.34,0),stones[(i//2)%3],.023)
panel_z=lambda x: shoulder+.51*math.sqrt(max(0,1-(x/1.02)**2))
for i in range(14):
    left=-1.02+i*(2.04/14)+.007
    right=-1.02+(i+1)*(2.04/14)-.007
    solid(woodwork,"Radial oak door plank",[(left,entrance_y+.07,base),(right,entrance_y+.07,base),
        (right,entrance_y+.07,panel_z(right)),(left,entrance_y+.07,panel_z(left))],(0,-.107,0),
        oak_door if i%5!=0 else oak,.012,1.15)
for i in range(12):
    a=i*math.pi/12
    b=(i+1)*math.pi/12
    vertices=[(r*math.cos(t),entrance_y+.025,shoulder+h*math.sin(t))
              for r,h,t in ((1.02,.525,a),(1.02,.525,b),(1.023,.885,b),(1.023,.885,a))]
    solid(frontage,"Leaded fanlight panel",vertices,(0,-.054,0),glass[3+i%2],.005)
    beam(frontage,"Lead spindle",(1.02*math.cos(a),entrance_y+.055,shoulder+.53*math.sin(a)),
         (1.025*math.cos(a),entrance_y+.055,shoulder+.885*math.sin(a)),.019,.024,lead,.004)
beam(frontage,"Meeting rail",(0,entrance_y+.09,base+.035),(0,entrance_y+.09,shoulder+.87),.042,.037,iron,.007)
for side in (-1,1):
    for z in (.70,1.36):
        beam(frontage,"Forged hinge strap",(side*.47,entrance_y+.10,z),(side*.99,entrance_y+.10,z+.008),.046,.026,iron,.008)
    bpy.ops.mesh.primitive_torus_add(location=(side*.19,entrance_y+.123,1.15),
        major_segments=18,minor_segments=6,major_radius=.047,minor_radius=.010,rotation=(math.pi/2,0,0))
    register(bpy.context.object,frontage,"Door pull ring",iron)
for i in range(3):
    z=.475-i*.148
    y=3.24+i*.27
    for j in range(4):
        stone_block(structure,"Stone threshold step",-1.01+j*.67+(i%2)*.045,y,z,
                    .66,.56,.165,stones[(2*i+j)%4])


# Roof: two wide bell-cast faces and two hips. The slate is real lapped geometry.
ridge_z=7.48
faces_roof = [
    ((-3.50,3.95,5.25),(3.50,3.95,5.25),(-1.34,.012,ridge_z),(1.39,.012,ridge_z)),
    ((3.50,-3.65,5.21),(-3.50,-3.65,5.21),(1.39,.012,ridge_z),(-1.34,.012,ridge_z)),
    ((3.50,3.95,5.25),(3.50,-3.65,5.21),(1.39,.012,ridge_z),(1.396,.012,ridge_z)),
    ((-3.50,-3.65,5.21),(-3.50,3.95,5.25),(-1.34,.012,ridge_z),(-1.346,.012,ridge_z)),
]


def roof_point(corners,u,v):
    a,b,c,d=map(Vector,corners)
    pos=a.lerp(b,u).lerp(c.lerp(d,u),v)
    pos.z -= .29*math.sin(math.pi*v)
    return pos


for side, corners in enumerate(faces_roof):
    tile_points = {mat.name:[] for mat in slates}
    tile_faces = {mat.name:[] for mat in slates}
    deck_points = [roof_point(corners,u,v)+Vector((0,0,-.028))
                   for v in (0,.2,.4,.6,.8,1.) for u in (0,1)]
    mesh_obj(slate,"Hipped roof backing",deck_points,
             [(2*i,2*i+1,2*i+3,2*i+2) for i in range(5)],dark)
    for i in range(14):
        v=i/14
        linear_width=(roof_point(corners,0,v)-roof_point(corners,1,v)).length
        count=max(2,round(linear_width/.377))
        seam=.004 if i%2 else -.012
        for j in range(count):
            left=max(0,j/count+seam)
            right=min(1,(j+1)/count+seam+.009)
            upper=min(1,v+.094+randomizer.uniform(-.006,.008))
            nominal=randomizer.uniform(.003,.031)
            corners_tile=[roof_point(corners,left,v),roof_point(corners,right,v),
                          roof_point(corners,right,upper),roof_point(corners,left,upper)]
            for q,p in enumerate(corners_tile):
                p.z+=nominal+(.021 if q<2 else .004)
            mat=randomizer.choices(slates,weights=(40,31,13,12,4))[0].name
            points, indices=tile_points[mat],tile_faces[mat]
            k=len(points)
            points.extend(corners_tile+[p+Vector((0,0,-.045)) for p in corners_tile])
            indices.extend(tuple(k+n for n in face) for face in
                           [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)])
    for mat in slates:
        mesh_obj(slate,"Individual lapped slate courses",tile_points[mat.name],tile_faces[mat.name],
                 mat,.006,1.80,recalc=True)
    beam(woodwork,"Moulded edge under slate",corners[0],corners[1],.132,.19,oak_high)
    for u in np.arange(.06,.98,.083):
        pt=roof_point(corners,u,0)
        q=roof_point(corners,u,.10)
        beam(woodwork,"Exposed shortened rafter",pt+Vector((0,0,-.14)),q+Vector((0,0,-.15)),.13,.18)
for a,b in [(faces_roof[0][0],faces_roof[0][2]),(faces_roof[0][1],faces_roof[0][3]),
            (faces_roof[1][0],faces_roof[1][2]),(faces_roof[1][1],faces_roof[1][3])]:
    a,b=Vector(a),Vector(b)
    for i in range(12):
        start=a.lerp(b,i/12)
        end=a.lerp(b,min(1,i/12+.093))
        start.z-=.26*math.sin(math.pi*i/12)
        end.z-=.26*math.sin(math.pi*min(1,i/12+.093))
        beam(slate,"Folded hip slate",start,end,.200,.127,slates[(i+1)%3],.021)
for i in range(9):
    x=-1.42+i*.331
    box(slate,"Rounded ridge cap",(x,.017,7.52),(.378,.255,.143),slates[i%3],.054)
chimney=(1.98,-1.28)
for layer in range(9):
    z=5.94+layer*.224
    for pos in (-1,1):
        stone_block(structure,"Salt-stained chimney stack",chimney[0]+pos*.19,chimney[1]+(layer%2)*.014,
                    z,.38,.71,.225,stones[(layer+pos)%4])
box(structure,"Chimney weathering cap",(*chimney,7.97),(.96,.89,.177),stones[1],.042)
for dx in (-.19,.19):
    box(structure,"Chimney pot",(chimney[0]+dx,chimney[1],8.24),(.27,.27,.49),stones[2],.039)
    box(structure,"Chimney sooted rim",(chimney[0]+dx,chimney[1],8.50),(.31,.31,.09),dark,.02)


# The previous original gallery is the basis for the finished upper bay.
with bpy.data.libraries.load(str(ROOT/"Art/Gallery/Galeria.blend"),link=False) as (available, imported):
    imported.collections=[n for n in available.collections if n.startswith("Beco da Cal |")]
if not imported.collections:
    raise RuntimeError("Original gallery collection not found")
original=imported.collections[0]
gallery_mat={
    "Salt-blackened oak":oak, "Worn oak high edges":oak_high,"Oxidized iron":iron,
    "Old lead cames":lead,"Behind leaded light":dark,
}
gallery_mat.update({f"Bottle glass {i}":mat for i,mat in enumerate(glass)})
for item in list(original.objects):
    if item.type != "MESH":
        continue
    woodwork.objects.link(item)
    item.location.x*=1.09
    item.location.y=item.location.y*1.05+2.95
    item.location.z=item.location.z*.90+2.99
    item.scale.x*=1.09
    item.scale.y*=1.05
    item.scale.z*=.90
    for slot in item.material_slots:
        slot.material=gallery_mat[slot.material.name]
for side in (-1,1):
    p=side*2.59
    solid(woodwork,"Gallery oak return",[(p,2.77,3.59),(p,3.48,3.59),(p,3.51,5.05),(p,2.77,5.05)],
          (-side*.145,0,0),oak,.025)
    beam(woodwork,"Gallery side bracket",(p,2.98,2.92),(p,3.57,3.72),.205,.195,oak)
for pos in (-1.78,1.78):
    beam(woodwork,"Canopy strut",(pos,3.03,1.98),(pos,4.06,2.87),.072,.081,oak_high)
beam(woodwork,"Canopy front span",(-1.87,4.12,2.86),(1.87,4.12,2.86),.087,.075,oak_high)
for strip in range(11):
    x=-1.87+strip*.34
    samples=[(3.08,3.12),(3.37,3.026),(3.67,2.85),(3.91,2.701),(4.13,2.64),(4.19,2.46)]
    points=[]
    for j,(y,z) in enumerate(samples):
        for u in (0,.5,1):
            points.append((x+.342*u,y,z+.21-math.sin(math.pi*u)*(.033 if j<5 else .069)))
    quads=[]
    for j in range(5):
        a=j*3
        quads.extend(((a+1,a,a+3,a+4),(a+2,a+1,a+4,a+5)))
    panel=mesh_obj(frontage,"Drooping woven canopy panel",points,quads,
                   cloth_blue if strip%2==0 else cloth_linen)
    panel.modifiers.new("Stitched canvas thickness","SOLIDIFY").thickness=.014


def pendant(x,y,z):
    for edge in (0,1,2,3,4,5):
        a=edge*math.tau/6
        b=(edge+1)*math.tau/6
        xx,yy=x+math.cos(a)*.126,y+math.sin(a)*.126
        bx,by=x+math.cos(b)*.126,y+math.sin(b)*.126
        solid(frontage,"Six leaded panes",[(xx,yy,z-.15),(bx,by,z-.15),
              (bx,by,z+.13),(xx,yy,z+.13)],(.004,.006,0),lantern,.0)
        beam(frontage,"Iron vertical lantern bracket",(xx,yy,z-.17),(xx,yy,z+.16),.022,.022,iron,.006)
        for k in (-.16,.14):
            beam(frontage,"Lantern hoop",(xx,yy,z+k),(bx,by,z+k),.028,.036,iron,.006)
        beam(frontage,"Forged lantern cap",(xx,yy,z+.16),(x,y,z+.257),.024,.026,iron,.006)
    beam(frontage,"Lantern wall suspension",(x,y-.54,z+.31),(x,y,z+.31),.042,.04,iron,.007)
    beam(frontage,"Lantern hanging link",(x,y,z+.24),(x,y,z+.32),.032,.032,iron,.006)


for x in (-1.70,1.70):
    pendant(x,3.71,1.87)
for side,y in [(-1,-1.80),(1,-1.20),(1,1.23)]:
    x=side*3.17
    for high in (1.75,3.87):
        box(woodwork,"Deep oak window frame",(x,y,high),(.16,.92,1.12),oak,.037)
        for a in (-.20,.20):
            for b in (-.233,.233):
                box(frontage,"Side pane",(x+side*.091,y+a,high+b),(.047,.345,.409),
                    glass[(int(high)+int(y)+int(a*10))%4],.024)
        box(woodwork,"Side sill",(x+side*.075,y,high-.57),(.303,1.02,.155),oak_high,.031)
beam(frontage,"Hanging sign shipwright hook",(-2.85,3.11,4.14),(-3.58,3.64,4.19),.076,.065,iron,.018)
sign=[(-3.69,3.66,4.10),(-3.10,3.66,4.10),(-3.09,3.69,3.19),(-3.37,3.70,3.03),(-3.65,3.68,3.21)]
solid(frontage,"Indigo inn flag",sign,(0,.018,0),cloth_blue,.012)
cx,cy,cz=-3.388,3.684,3.64
fish=[(cx-.217,cy,cz),(cx-.12,cy,cz+.083),(cx+.125,cy,cz+.065),(cx+.232,cy,cz+.125),
      (cx+.184,cy,cz),(cx+.234,cy,cz-.121),(cx+.108,cy,cz-.065),(cx-.124,cy,cz-.077)]
solid(frontage,"Ensign painted fish",fish,(0,.006,0),cloth_linen,0)
for i in range(5):
    beam(frontage,"Ensign painted wave",(cx-.20+i*.08,cy+.006,cz-.205+.023*math.sin(i)),
         (cx-.12+i*.08,cy+.006,cz-.205+.023*math.sin(i+1)),.017,.013,cloth_linen,.002)


def barrel(x,y,z,scale=1.0):
    side_count=18
    profile=[(0,.248),(.084,.269),(.34,.313),(.64,.301),(.71,.26)]
    v=[(x+scale*r*math.cos(i*math.tau/side_count),y+scale*r*math.sin(i*math.tau/side_count),z+scale*h)
       for h,r in profile for i in range(side_count)]
    f=[tuple(range(side_count-1,-1,-1))]
    f += [(j*side_count+i,j*side_count+(i+1)%side_count,(j+1)*side_count+(i+1)%side_count,(j+1)*side_count+i)
          for j in range(len(profile)-1) for i in range(side_count)]
    f.append(tuple(range((len(profile)-1)*side_count,len(profile)*side_count)))
    mesh_obj(frontage,"Coopered oak barrel",v,f,oak_high,.008)
    for h,r in ((.11,.284),(.28,.316),(.52,.318),(.64,.302)):
        bpy.ops.mesh.primitive_torus_add(location=(x,y,z+h*scale),major_segments=18,minor_segments=6,
                                         major_radius=r*scale,minor_radius=.02*scale)
        ring=register(bpy.context.object,frontage,"Black hoops",iron)
        ring.scale.z=.78


barrel(-2.39,3.72,.012,1.06)
barrel(-2.71,4.12,.023,.76)
barrel(2.76,3.63,.028,.83)
for x in (1.62,2.64):
    for y in (3.41,3.68):
        beam(woodwork,"Inn bench legs",(x,y,.067),(x+.045,y,.49),.083,.089,oak)
box(woodwork,"Oak bench seat",(2.12,3.54,.52),(1.24,.43,.113),oak_high,.032,-2)
beam(woodwork,"Seat stretcher",(1.61,3.55,.235),(2.64,3.54,.235),.072,.086)


def leaf_group(x,y,z,radius,spread,count):
    points=[[],[],[],[]]
    faces=[[],[],[],[]]
    for i in range(count):
        angle=randomizer.uniform(0,math.tau)
        r=radius*randomizer.random()**.68
        px=x+r*math.cos(angle)
        py=y+r*math.sin(angle)
        pz=z+spread*max(.12,1-r/max(radius,.01))+randomizer.uniform(-.05,.04)
        length=randomizer.uniform(.048,.138)
        dx,dy=math.cos(angle)*length,math.sin(angle)*length
        c=3 if i%9==0 else i%3
        j=len(points[c])
        points[c].extend(((px-dx*.33,py-dy*.33,pz-.025),(px-dy*.39,py+dx*.39,pz+.034),
                          (px+dx,py+dy,pz+.017),(px+dy*.39,py-dx*.39,pz+.029),
                          (px+dx*.33,py+dy*.33,pz+.055)))
        faces[c].extend(((j,j+1,j+4),(j+1,j+2,j+4),(j+2,j+3,j+4),(j+3,j,j+4)))
    for index,mat in enumerate(foliage+[flower]):
        mesh_obj(frontage,"Folded coastal leaves",points[index],faces[index],mat)


leaf_group(-2.39,3.72,.73,.36,.28,140)
for i in range(11):
    leaf_group(-2.92+i*.027,3.108,.62+i*.217,.19,.076,31)
leaf_group(2.83,3.79,.05,.52,.31,120)


def export_meshes(path, collections):
    previous = set(bpy.context.selected_objects)
    bpy.ops.object.select_all(action="DESELECT")
    temp=collection("FBX snapshot")
    objects=[]
    meshes=set()
    dg=bpy.context.evaluated_depsgraph_get()
    for owner in collections:
        for obj in owner.objects:
            if obj.type!="MESH":
                continue
            evaluated=obj.evaluated_get(dg)
            data=bpy.data.meshes.new_from_object(evaluated,preserve_all_data_layers=True,depsgraph=dg)
            meshes.add(data)
            clone=bpy.data.objects.new(obj.name,data)
            temp.objects.link(clone)
            clone.matrix_world=obj.matrix_world.copy()
            clone.select_set(True)
            objects.append(clone)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    combined=bpy.context.object
    combined.name=path.stem
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    if any(poly.area < 1e-9 for poly in combined.data.polygons):
        bm=bmesh.new()
        bm.from_mesh(combined.data)
        bmesh.ops.dissolve_degenerate(bm,dist=.00006,edges=list(bm.edges))
        bm.to_mesh(combined.data)
        bm.free()
    bpy.ops.export_scene.fbx(filepath=str(path),use_selection=True,apply_unit_scale=True,
                             apply_scale_options="FBX_SCALE_UNITS",bake_anim=False,object_types={"MESH"})
    print("CAL_ASSET",path.name,len(combined.data.vertices),len(combined.data.polygons),flush=True)
    bpy.data.objects.remove(combined,do_unlink=True)
    bpy.data.collections.remove(temp)
    for mesh in list(meshes):
        if mesh.users==0:
            bpy.data.meshes.remove(mesh)
    for item in previous:
        if item.name in scene.objects:
            item.select_set(True)


# Small strip of irregular pavers to study threshold, contact shadows and street scale.
box(context,"Street soil under cobbles",(0,5.47,-.239),(13.6,7.1,.42),soil,.111)
for row in range(15):
    y=2.05+row*.456
    for col in range(33):
        x=-6.51+col*.405+(row%2)*.21+.057*math.sin(col*.8+row*1.2)
        if abs(x)>6.68:
            continue
        step=randomizer.uniform(-.035,.039)
        stone_block(context,"Shaped coastal cobble", x+randomizer.uniform(-.032,.032),y,
                    .012+step,randomizer.uniform(.379,.459),randomizer.uniform(.409,.477),.128,
                    randomizer.choices(stones,weights=(41,23,21,5,10))[0])
for row in range(4):
    for col in range(7):
        stone_block(context,"Low irregular return wall",-4.47-col*.51,3.29+row*.018,.13+row*.241,
                    .52,.43,.253,stones[(row+col)%4])
for col in range(7):
    stone_block(context,"Dressed retaining coping",-4.50-col*.51,3.33,1.13,.59,.56,.135,stones[1])


# The first walkable segment connects the entrance court to the overlook.
street = collection("07 — Road and rocky coast")
ocean = collection("08 — Atlantic surface")


def road_z(x):
    return -.052 - .027*max(0,x-6.5) + .030*max(0,-6.2-x)


def centerline(x):
    return 5.08 + .83*math.sin((x-1.7)*.135) + .052*x


def cobbles(left,right,near,far):
    for col in range(int((right-left)/.43)+1):
        x = left + .43*col
        low, high = near(x), far(x)
        for row in range(int((high-low)/.43)+1):
            y = low+row*.43+(col%2)*.19
            if y >= high:
                continue
            stone_block(street,"Irregular setts",x+randomizer.uniform(-.046,.046),
                        y+randomizer.uniform(-.046,.046),road_z(x)+randomizer.uniform(.018,.044),
                        randomizer.uniform(.37,.46),randomizer.uniform(.37,.47),.102,
                        randomizer.choices(stones,(39,26,21,7,7))[0])


cobbles(6.41,17.45,lambda x:centerline(x)-1.68,lambda x:centerline(x)+1.59)
cobbles(-14.0,-6.73,lambda x:centerline(x)-1.48,lambda x:centerline(x)+1.51)
cobbles(12.3,16.3,lambda x:centerline(x)+1.57,lambda x:9.5-(x-14.3)**2*.13)
# Bedded river-rock road with a rolled bank. Segments have eased slopes instead of blocks.
profile = [(-21,-.01,8.2),(-14,-.08,7.35),(-8,-.09,6.78),(-5,-.12,8.1),(0,-.11,8.85),
           (4,-.15,8.55),(8,-.16,9.13),(12,-.24,10.1),(15,-.26,10.57),(17.4,-.44,9.37)]
points, faces = [], []
for x,elevation,outer in profile:
    points.extend((x,y,elevation+dz) for y,dz in ((-10,1.7),(-4,.46),(1.25,.07),
                  (centerline(x)-1.75,0),(centerline(x)+1.72,.0),(outer+.43,.12),
                  (outer+1.21,-.78),(outer+1.94,-2.58)))
for row in range(len(profile)-1):
    for col in range(7):
        k=row*8+col
        faces.append((k,k+8,k+9,k+1))
mesh_obj(street,"Continuous descending terrain",points,faces,soil)


def crag(x,y,z,sx,sy,sz,mat):
    # The character of these rocks comes from faceted bedding shelves, not spheres.
    points=[]
    for row,(h,factor) in enumerate(((-.12,.76),(.12,1.),(.61,.78),(1.0,.52))):
        for i in range(9):
            angle=i*math.tau/9+.06*row
            r=factor*randomizer.uniform(.81,1.16)
            points.append((x+sx*r*math.cos(angle)+sz*.075*row,
                           y+sy*r*math.sin(angle)+sz*.03*row,
                           z+h*sz+randomizer.uniform(-.12,.12)*sz))
    faces = [tuple(range(8,-1,-1))]
    for row in range(3):
        faces.extend((row*9+i,row*9+(i+1)%9,(row+1)*9+(i+1)%9,(row+1)*9+i)
                     for i in range(9))
    faces.append(tuple(range(27,36)))
    mesh_obj(street,"Fractured granite outcrop",points,faces,mat,min(.085,sz*.04),.87,recalc=True)


for i,(x,y,z,sx,sy,sz) in enumerate([
 (-10,1.5,.05,2.6,1.5,2.36),(-7,1.19,-.12,2.03,1.60,1.28),(-8,-.8,-.11,3.5,2.91,3.47),
 (-9.2,9.6,-1.13,2.15,1.35,2.22),(-5.5,9.85,-1.35,2.50,1.12,2.30),
 (-1.7,9.45,-1.24,2.2,1.44,1.32),(2.3,9.4,-1.01,2.36,1.35,1.52),
 (5.4,10.5,-1.24,2.73,1.09,2.54),(8.2,10.8,-1.48,1.85,1.24,2.31),
 (11.5,11.9,-1.78,2.73,1.65,2.09),(15.8,11.4,-1.72,2.18,1.55,2.2),
 (18.3,7.7,-1.79,2.09,1.58,2.07),(17.89,3.31,-1.68,1.67,1.83,2.61),
 (18.7,10.9,-2.04,1.89,1.32,1.49),(21.9,9.31,-2.02,2.58,1.78,1.09),
 (25.4,11.15,-2.28,3.78,1.77,1.33),(20.2,12.15,-2.30,2.58,1.93,1.33),
 (-4.9,8.35,-.20,1.18,.78,.80),(-5.2,7.9,-.32,.85,.66,1.17),(5.9,8.45,-.31,1.06,.68,.67),
 (25.3,-10.4,-2.06,5.8,4.15,8.9),(29.6,-15.9,-2.08,5.27,4.43,12.8),
 (32.1,-10.9,-2.15,5.64,4.18,8.12),(26.1,-4.86,-2.43,4.41,3.32,4.82),
 (39.0,-10.0,-2.36,5.39,5.1,7.29),(36.7,-19.3,-2.38,7.22,4.56,10.8),
 (34.0,17.1,-2.13,7.6,5.8,4.1),(40.0,22.3,-2.11,10.8,7.1,7.4),
 (48.0,28.0,-2.14,13.7,11.2,9.8),(53.3,32.1,-2.19,15.2,13.6,10.8),
 (61.2,37.7,-2.16,16.0,15.6,13.3),(46.6,22.0,-2.34,9.1,5.4,5.2),
 (57.3,26.8,-2.27,10.8,5.9,7.6),(65.9,30.5,-2.50,11.9,5.9,8.8)]):
    crag(x,y,z,sx,sy,sz,stones[(i+1)%5])

for row in range(3):
    for x in np.arange(9.06,16.85,.62):
        y = 9.62 + .26*math.sin((x-9.06)*.49) - .043*(x-12)**2
        stone_block(street,"Low quay wall",x+(row%2)*.15,y,-.13+row*.235,
                    .642,.438,.247,stones[(row+int(x))%4])
for x in np.arange(8.97,16.92,.76):
    y = 9.62 + .26*math.sin((x-9.06)*.49) - .043*(x-12)**2
    stone_block(street,"Quay coping stone",x,y,.55,.77,.59,.15,stones[1])

# Retaining planting rows, broken in small clusters so the light reaches the path.
port = frontage
frontage = street
for x,y,z,r in [(-10.2,2.2,1.28,.96),(-8.8,1.81,1.15,1.20),(-7.8,2.8,.37,.74),
   (-6.9,7.56,.027,.58),(-4.8,8.30,.52,.81),(-3.5,8.72,.245,.77),(-2.4,2.91,.07,.42),
   (3.2,8.5,.15,.83),(6.14,8.6,.29,1.05),(7.3,8.87,.47,.82),(8.1,2.67,.04,.69),
   (9.3,8.24,.32,.61),(10.85,8.72,.38,.63),(12.8,9.43,.48,.78),(14.2,8.8,.49,.67),
   (16.8,8.76,.12,.67),(17.64,5.86,.2,.63),(15.62,3.42,-.19,.62),(23,-6.8,.96,2.62)]:
    leaf_group(x,y,z,r,.52*r,round(87+44*r))
for x,y,z in [(11.9,7.78,.04),(12.86,8.13,.01),(-8.72,3.38,.17)]:
    barrel(x,y,z,.82)
# Wind-pruned trees break the stage silhouette and cast shade across the court.
def tough_branch(name,path,mat):
    vertices=[]
    for x,y,z,r in path:
        for n in range(9):
            angle=n*math.tau/9
            jitter=(1+.12*math.sin(n*4.87+z*.6))
            vertices.append((x+math.cos(angle)*r*jitter,y+math.sin(angle)*r*jitter,z))
    faces=[tuple(range(8,-1,-1))]
    for row in range(len(path)-1):
        faces.extend((row*9+i,row*9+(i+1)%9,(row+1)*9+(i+1)%9,(row+1)*9+i)
                     for i in range(9))
    faces.append(tuple(range((len(path)-1)*9,len(path)*9)))
    mesh_obj(street,name,vertices,faces,mat,.015,.68,recalc=True)


tough_branch("Bent oak trunk",[(5.93,2.13,.17,.29),(5.84,2.16,1.48,.235),
    (5.48,2.28,2.51,.177),(5.07,2.33,3.61,.138),(4.84,2.55,4.70,.095),
    (4.60,2.65,5.57,.060),(4.60,2.61,6.32,.018)],oak)
for n,path in enumerate([
 [(5.53,2.27,2.42,.121),(6.25,2.16,3.11,.090),(6.88,2.39,3.72,.052),(7.44,2.73,4.67,.021)],
 [(5.37,2.31,2.91,.10),(4.82,1.78,3.83,.086),(4.11,1.45,4.65,.038),(3.63,1.42,5.16,.018)],
 [(5.17,2.34,3.26,.094),(5.37,2.99,4.17,.068),(5.83,3.58,4.77,.038),(6.49,3.91,5.28,.018)],
 [(5.99,2.22,2.96,.08),(6.69,1.81,3.21,.058),(7.23,1.19,3.75,.029),(7.68,.72,4.43,.017)],
 [(4.95,2.46,4.22,.073),(4.75,3.01,4.98,.055),(4.37,3.43,5.55,.029),(4.08,3.73,6.18,.015)],
 [(4.69,2.62,5.06,.055),(5.25,2.64,5.73,.042),(5.92,2.50,6.22,.022),(6.18,2.34,6.57,.014)],
 ]):
    tough_branch(f"Wind-pruned limb {n+1}",path,oak_high)
for x,y,z,r in [(4.59,2.61,6.03,1.47),(4.05,3.68,5.79,1.08),(6.05,2.48,6.15,1.18),
     (6.59,3.87,4.96,1.21),(7.18,2.75,4.41,1.25),(7.53,.93,4.23,1.29),
     (3.75,1.45,4.95,1.16),(5.29,2.48,5.28,1.37),(6.07,1.73,4.81,1.24),
     (7.19,2.13,4.60,1.31)]:
    for offset in range(3):
        leaf_group(x+math.cos(offset*2)*r*.26,y+math.sin(offset*2)*r*.23,z+offset*.28,
                   r*(1-.13*offset),.57,240)

frontage=port

points = [(x,y,-1.84) for y in (-100,120) for x in (-100,160)]
mesh_obj(ocean,"Open Atlantic",points,[(0,1,3,2)],sea)


def local_light(name, location, color, power, size, target=None):
    data=bpy.data.lights.new(name,"AREA" if target else "POINT")
    data.energy=power
    data.color=color
    if target:
        data.shape="DISK"
        data.size=size
    else:
        data.shadow_soft_size=size
    obj=bpy.data.objects.new(name,data)
    review.objects.link(obj)
    obj.location=location
    if target:
        obj.rotation_euler=(Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()


world=bpy.data.worlds.new("Air over the western cove")
world.use_nodes=True
world.node_tree.nodes["Background"].inputs["Color"].default_value=(.22,.30,.42,1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value=.44
scene.world=world
local_light("Warm sun", (3.3,6.7,10.6), (1.0,.81,.62), 2000, 5.3,(0,1.7,2.5))
local_light("Cool sea bounce",(-5.8,5.2,4.3),(.48,.68,1.),660,5.2,(0,1.5,3.15))
local_light("Slate edge",(-6.0,-4.3,9.4),(1.0,.75,.51),1850,4.4,(0,1.7,4.2))
for x in (-1.70,1.70):
    local_light("Fire in glass", (x,3.91,1.83),(1,.39,.095),62,.11)
cam=bpy.data.objects.new("Review camera",bpy.data.cameras.new("Review camera"))
review.objects.link(cam)
cam.location=(8.45,16.05,4.81)
cam.rotation_euler=(Vector((0,1.32,3.78))-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.lens=43
scene.camera=cam
scene.render.engine="BLENDER_EEVEE_NEXT"
scene.render.resolution_x=1400
scene.render.resolution_y=980
scene.render.resolution_percentage=100
scene.view_settings.view_transform="AgX"
scene.view_settings.look="AgX - Medium High Contrast"
scene.render.filepath=str(OUT/"Taverna_Blender.png")

bpy.context.view_layer.update()
export_meshes(OUT/"SM_Tavern.fbx",(structure,woodwork,slate,frontage))
export_meshes(OUT/"SM_TavernThreshold.fbx",(context,))
export_meshes(OUT/"SM_CalStreet.fbx",(street,))
export_meshes(OUT/"SM_CalSea.fbx",(ocean,))
(OUT/"materials.json").write_text(json.dumps(palette,indent=2)+"\n",encoding="utf-8")
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"Taverna.blend"))
if "--no-render" not in sys.argv:
    bpy.ops.render.render(write_still=True)
