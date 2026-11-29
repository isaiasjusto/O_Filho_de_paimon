"""Reframe the old coastal dressing outside the enlarged, walkable village."""
from pathlib import Path
from random import Random
import math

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
# A continuous mainland rises behind the road. Its silhouette keeps the seaward
# promontory legible from both sides of the orbital camera.
random = Random(5430)
materials = ["Road_Bed","Gneiss_Moss","Gneiss_Cold","Leaf_Deep","Leaf_Fern","Oak_Worn"]

def backdrop_mesh(name, vertices, polygons, colors):
    data=bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],polygons)
    data.update()
    for color in materials:
        data.materials.append(bpy.data.materials[color])
    uv=data.uv_layers.new(name="Surface")
    for poly,color in zip(data.polygons,colors):
        poly.material_index = materials.index(color)
        for loop in poly.loop_indices:
            v=vertices[data.loops[loop].vertex_index]
            uv.data[loop].uv=(v[0]*.68,v[1]*.68)
    actor=bpy.data.objects.new(name,data)
    street.objects.link(actor)
    actor.select_set(True)

# Start against the village's solid shelf. The gently rolling lower field
# touches its retaining walls without entering the traversable road.
def shoreline(x):
    return 1.95 + max(0., min(9.7, (x-48.)*.39)) + .27*math.sin(x*.28)


def hillside(x, depth):
    rise = 18.5 * (1.0-math.exp(-depth/29.))**2
    folds = math.sin(x*.075 + depth*.036)*1.8 + math.sin(x*.203-depth*.058)*.66
    return -.42 + rise + folds*(1.0-math.exp(-depth/11.))


spans=82
bands=[0., .85, 2., 3.4, 5., 7., 9.5, 12., 15., 18., 22., 27., 33., 40.,
       48., 58., 71., 87., 106., 129., 153., 181.]
stride=len(bands)
vertices=[]
for i in range(spans+1):
    x=-50+i*2.16
    for depth in bands:
        xx=x+.44*math.sin(depth*.19+i*.73)
        y=shoreline(xx)-depth
        z=hillside(xx,depth)
        vertices.append((xx,y,z))
f=[]
colors=[]
for i in range(spans):
    for j in range(stride-1):
        ix=i*stride+j
        f.append((ix,ix+1,ix+1+stride,ix+stride))
        colors.append("Gneiss_Moss")
backdrop_mesh("Continuous coastal hillside",vertices,f,colors)
for poly in bpy.data.objects["Continuous coastal hillside"].data.polygons:
    poly.use_smooth=True

# Each grove uses trees with a trunk and hand-shaped foliage clusters. Gaps
# between groves preserve grassy banks and leave the village skyline readable.
forest_v=[]
forest_f=[]
forest_colors=[]

def crown(x,y,z,radius,height):
    first=len(forest_v)
    sides=10
    sections=((.05,.40),(.34,.92),(.58,1.0),(.80,.77),(.96,.45),(1.0,.16))
    for row,(level,scale) in enumerate(sections):
        for side in range(sides):
            angle=side*math.tau/sides+row*.31
            r=radius*scale*random.uniform(.78,1.14)
            forest_v.append((x+math.cos(angle)*r,y+math.sin(angle)*r,z+level*height))
    for row in range(len(sections)-1):
        for side in range(sides):
            j=first+row*sides
            forest_f.append((j+side,j+(side+1)%sides,j+sides+(side+1)%sides,j+sides+side))
            forest_colors.append("Leaf_Deep" if row<2 else random.choice(("Leaf_Deep","Leaf_Fern")))
    forest_f.append(tuple(range(first+(len(sections)-1)*sides,first+len(sections)*sides)))
    forest_colors.append("Leaf_Fern")


for cx,cd,count in [(-18,10,20),(3,24,13),(23,16,19),(43,27,20),(63,8,22),(89,12,21),
                    (-4,38,18),(21,54,24),(60,52,26),(99,36,18),(28,83,23),(83,91,23)]:
    for _ in range(count):
        x=cx+random.uniform(-10,10)
        depth=max(3.5,cd+random.uniform(-6.5,8.0))
        y=shoreline(x)-depth
        base=hillside(x,depth)-.16
        h=random.uniform(2.8,6.1)
        first=len(forest_v)
        for z,r,lean in ((base,h*.034,0.),(base+h*.69,h*.018,h*.045)):
            for i in range(7):
                angle=i*math.tau/7
                forest_v.append((x+lean+r*math.cos(angle),y+r*math.sin(angle),z))
        for i in range(7):
            nxt=(i+1)%7
            forest_f.append((first+i,first+nxt,first+7+nxt,first+7+i))
            forest_colors.append("Oak_Worn")
        for i in range(5):
            angle=i*2.4
            radius=h*random.uniform(.18,.27)
            offset=h*random.uniform(.10,.29)
            crown(x+math.cos(angle)*offset,y+math.sin(angle)*offset,
                  base+h*random.uniform(.39,.66),radius,h*random.uniform(.29,.48))
backdrop_mesh("Wind-shaped coastal woodland",forest_v,forest_f,forest_colors)
bpy.context.view_layer.objects.active=next(iter(street.objects))
bpy.ops.export_scene.fbx(filepath=str(project/"Art/Beco/SM_CalCoastline.fbx"),use_selection=True,
                         apply_unit_scale=True,axis_forward="-Y",axis_up="Z",bake_anim=False,
                         add_leaf_bones=False)
print(f"CAL_HEADLAND_REFRAMED {changed}")
