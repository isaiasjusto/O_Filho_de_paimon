"""Model the artisan buildings, civic lane, and walkable tavern interior in metres."""
import json
import math
import sys
from pathlib import Path
from random import Random

import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Art/Tavern"
OUT = ROOT / "Art/Beco"
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
palette = json.loads((SOURCE / "materials.json").read_text(encoding="utf-8"))
palette.update({
    "Roof_Russet": dict(rgb=(.72,.36,.23), roughness=.85, texture="T_Slate", metallic=0, emission=0),
    "Roof_Oxide": dict(rgb=(.57,.26,.16), roughness=.88, texture="T_Slate", metallic=0, emission=0),
    "Rope_Hemp": dict(rgb=(.36,.23,.105), roughness=.89, texture=None, metallic=0, emission=0),
    "Salt_Grain": dict(rgb=(.81,.76,.66), roughness=.88, texture="T_Lime", metallic=0, emission=0),
    "Banner_Red": dict(rgb=(.33,.065,.045), roughness=.94, texture=None, metallic=0, emission=0),
    "Ceramic_Green": dict(rgb=(.15,.26,.15), roughness=.36, texture=None, metallic=.05, emission=0),
})
mats = {}
for key, spec in palette.items():
    mat = bpy.data.materials.new(key)
    mat.diffuse_color = (*spec["rgb"], 1)
    if spec["texture"]:
        mat.use_nodes = True
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        image = bpy.data.images.get(spec["texture"])
        if not image:
            image = bpy.data.images.load(str(SOURCE / (spec["texture"] + ".png")))
            image.name = spec["texture"]
            image.pack()
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = image
        mix = nodes.new("ShaderNodeMixRGB")
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1
        mix.inputs[2].default_value = (*spec["rgb"], 1)
        links.new(texture.outputs["Color"], mix.inputs[1])
        links.new(mix.outputs["Color"], nodes.get("Principled BSDF").inputs["Base Color"])
        nodes.get("Principled BSDF").inputs["Roughness"].default_value = spec["roughness"]
    mats[key] = mat

random = Random(195)
stone = ("Gneiss_Ash","Gneiss_Warm","Gneiss_Cold","Gneiss_Moss")
roof_blue = ("Slate_Denim","Slate_Storm","Slate_Pale","Slate_Violet","Slate_Lichen")
roof_red = ("Roof_Russet","Roof_Oxide","Roof_Russet","Slate_Lichen")
owners = {}

def use(name):
    owner = bpy.data.collections.new(name)
    scene.collection.children.link(owner)
    owners[name] = owner
    return owner

def mesh(name, v, f, mat, owner, bevel=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata(v,[],f)
    edit = bmesh.new()
    edit.from_mesh(data)
    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
    edit.to_mesh(data)
    edit.free()
    data.update()
    uv = data.uv_layers.new(name="Surface")
    for poly in data.polygons:
        nx,ny,nz = map(abs,poly.normal)
        for loop in poly.loop_indices:
            x,y,z = data.vertices[data.loops[loop].vertex_index].co
            u,w = (y,z) if nx >= max(ny,nz) else (x,z) if ny > nz else (x,y)
            uv.data[loop].uv = (u*.74,w*.74)
    obj = bpy.data.objects.new(name,data)
    owner.objects.link(obj)
    data.materials.append(mats[mat])
    if bevel:
        edges = obj.modifiers.new("Eroded arris","BEVEL")
        edges.width = bevel
        edges.segments = 2
        obj.modifiers.new("Corner normals","WEIGHTED_NORMAL")
    return obj

def solid(name, outline, offset, mat, owner, bevel=.02):
    n = len(outline)
    v = [Vector(p) for p in outline]
    return mesh(name,v+[p+Vector(offset) for p in v],
                [tuple(range(n)),tuple(reversed(range(n,n*2)))]
                +[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],mat,owner,bevel)

def box(name, p, dims, mat, owner, bevel=.025, yaw=0):
    x,y,z = p
    a,b,c = (i*.5 for i in dims)
    return solid(name,[(x+i*math.cos(yaw)-j*math.sin(yaw),y+i*math.sin(yaw)+j*math.cos(yaw),z-c)
                 for i,j in ((-a,-b),(a,-b),(a,b),(-a,b))],(0,0,2*c),mat,owner,bevel)

def spar(name, p, q, width, depth, mat, owner):
    p,q = Vector(p),Vector(q)
    axis = q-p
    cross = axis.normalized().cross(Vector((0,1,0)))
    if cross.length < .05:
        cross = axis.normalized().cross(Vector((1,0,0)))
    a = cross.normalized()*width*.5
    b = axis.normalized().cross(a).normalized()*depth*.5
    solid(name,[p+a+b,p-a+b,p-a-b,p+a-b],axis,mat,owner,min(.025,width*.14))

def line(name, points, radius, mat, owner):
    curve = bpy.data.curves.new(name,"CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 1
    curve.resolution_u = 1
    spline = curve.splines.new("POLY")
    spline.points.add(len(points)-1)
    for vertex,p in zip(spline.points,points):
        vertex.co = (*p,1)
    obj = bpy.data.objects.new(name,curve)
    curve.materials.append(mats[mat])
    owner.objects.link(obj)
    return obj

def lathe(name, p, profile, mat, owner, sides=16):
    x,y,z = p
    v = [(x+r*math.cos(i*math.tau/sides),y+r*math.sin(i*math.tau/sides),z+h)
         for h,r in profile for i in range(sides)]
    f = [tuple(reversed(range(sides))),tuple(range(len(v)-sides,len(v)))]
    for row in range(len(profile)-1):
        j = row*sides
        f.extend((j+i,j+(i+1)%sides,j+sides+(i+1)%sides,j+sides+i) for i in range(sides))
    return mesh(name,v,f,mat,owner)

def facade_window(owner,x,y,z,w,h,front=1):
    box("Window reveal",(x,y,z),(w+.18,.16,h+.18),"Gneiss_Warm",owner)
    box("Lead border",(x,y+front*.10,z),(w,.11,h),"Oak",owner)
    for i in (-1,1):
        for j in (-1,1):
            box("Hand-blown panes",(x+i*w*.219,y+front*.164,z+j*h*.22),
                (w*.38,.021,h*.39),"Glass_Olive" if i==j else "Glass_Amber",owner,.010)
    box("Deep window sill",(x,y+front*.135,z-h*.53),(w+.20,.28,.10),"Oak_Worn",owner)

def door(owner,x,y,z,w,h,front=1):
    box("Stone door surround",(x,y,z+h*.5),(w+.25,.21,h+.17),"Gneiss_Warm",owner,.04)
    for i in range(7):
        box("Oak door plank",(x-w*.43+i*w*.143,y+front*.123,z+h*.5),(w*.138,.15,h),"Oak_Madder",owner,.013)
    for dz in (h*.25,h*.72):
        box("Blackened hinge strap",(x-w*.24,y+front*.213,z+dz),(w*.44,.045,.08),"Salt_Iron",owner,.012)
    lathe("Forged latch head",(x+w*.28,y+front*.208,z+h*.52),[(0,.047),(.055,.041)],"Brass",owner)

def tiles(owner,x,y,z,w,d,rise,colors):
    for sign in (-1,1):
        for row in range(13):
            for col in range(17):
                x0 = x-w*.5 + (col+(row%2)*.30)*w/17
                x1 = x0+w/17*.97
                y0 = y+sign*row*d/26
                y1 = y+sign*(row+1.33)*d/26
                z0 = z+rise*(1-row/13)+random.uniform(-.014,.014)
                z1 = z+rise*(1-(row+1.33)/13)
                solid("Lapped roof shingle",[(x0,y0,z0),(x1,y0,z0),(x1,y1,z1),(x0,y1,z1)],
                      (0,0,-.045),random.choice(colors),owner,.009)
        spar("Eaves",(x-w*.54,y+sign*d*.52,z-.045),(x+w*.54,y+sign*d*.52,z-.045),.22,.17,"Oak",owner)
    for col in range(17):
        x0=x-w*.5+(col+.5)*w/17
        box("Rounded ridge caps",(x0,y,z+rise),(.98*w/17,.27,.18),colors[0],owner,.045)

salt = use("SM_CalSaltHouse")
sx, sy = 9.45, .20
box("Deep lime house",(sx,sy,2.45),(3.92,4.66,4.70),"Lime",salt,.08)
for z in (.16,.42,.68):
    for i in range(8):
        box("Cut foundation stone",(sx-1.82+i*.52,sy+2.344,z),(.51,.39,.24),random.choice(stone),salt,.045)
for edge in (-1,1):
    for i in range(17):
        box("Quoin",(sx+edge*(1.86+.025*(i%2)),sy+2.366,.22+i*.28),
            (.39+.15*(i%2),.36,.264),random.choice(stone),salt,.036)
for i in range(6):
    width = 4.18-i*.62
    z = 4.64+i*.39
    box("Stepped masonry gable",(sx,sy+2.28,z+.18),(width,.53,.39),"Lime_Damp" if i==3 else "Lime",salt,.042)
    for side in (-1,1):
        box("Mossy gable coping",(sx+side*(width*.5-.17),sy+2.28,z+.38),(.43,.65,.125),
            "Gneiss_Moss" if i%2 else "Gneiss_Ash",salt,.035)
tiles(salt,sx,sy,4.7,4.32,4.93,1.43,roof_red)
door(salt,sx,sy+2.48,.10,1.06,1.88)
facade_window(salt,sx,sy+2.59,5.28,.54,.71)
for k in range(8):
    box("Madder loading shutter",(sx-.54+k*.153,sy+2.65,3.53),(.145,.149,1.49),"Oak_Madder",salt,.015)
for z in (3.03,4.05):
    box("Loading shutter hinge",(sx,sy+2.75,z),(1.28,.07,.10),"Salt_Iron",salt)
for sign in (-1,1):
    spar("Loading canopy knee",(sx+sign*.94,sy+2.56,1.78),(sx+sign*.94,sy+3.16,2.36),.14,.14,"Oak",salt)
for i in range(13):
    x=sx-1.20+i*.194
    solid("Salt canopy shingle",[(x,sy+2.47,2.65),(x+.187,sy+2.47,2.65),(x+.187,sy+3.32,2.36),(x,sy+3.32,2.36)],
          (0,0,-.06),random.choice(roof_blue),salt,.013)
for i,(x,y) in enumerate(((7.74,3.56),(8.17,3.78),(10.81,3.34),(11.32,3.44))):
    lathe("Salt trade basket",(x,y,.03),[(0,.23),(.37,.32),(.42,.32),(.43,.27),(.40,.26)],"Rope_Hemp",salt)
    lathe("Salt heaped above the rim",(x,y,.15),[(0,.24),(.25,.26),(.42,.10),(.46,.0)],"Salt_Grain",salt)
    for k in range(5):
        lathe("Rattan weave",(x,y,.08+k*.061),[(0,.24+k*.016),(.022,.25+k*.016)],"Oak_Worn",salt,18)

work = use("SM_CalNetWorkshop")
wx,wy=12.74,12.08
for row in range(7):
    for i in range(12):
        x=wx-2.87+i*.50+row%2*.15
        if row<5 and abs(x-wx)<.92:
            continue
        box("Rustic port masonry",(x,wy-1.79,.22+row*.38),(.49,.49,.365),random.choice(stone),work,.054)
for x in (wx-2.9,wx+2.9):
    box("Thick stone return",(x,wy,1.19),(.40,4.03,2.40),"Gneiss_Cold",work,.075)
box("Stone back wall",(wx,wy+1.88,1.23),(5.84,.39,2.48),"Gneiss_Warm",work,.067)
box("Workshop timber floor",(wx,wy,-.035),(6.15,4.25,.15),"Oak",work,.035)
box("Dark timber at rear",(wx,wy+1.41,1.16),(1.86,.14,2.28),"Oak",work)
for side in (-1,1):
    x=wx+side*2.95
    solid("Boarded workshop gable",[(x,wy-2.24,2.45),(x,wy+2.24,2.45),(x,wy,4.85)],
          (-side*.19,0,0),"Oak",work,.022)
    spar("Pitch verge beam",(x,wy-2.42,2.74),(x,wy,4.92),.19,.18,"Oak_Worn",work)
    spar("Back verge beam",(x,wy+2.42,2.74),(x,wy,4.92),.19,.18,"Oak_Worn",work)
    spar("King post",(x,wy,2.67),(x,wy,4.85),.21,.23,"Oak_Worn",work)
box("Packed wall plate",(wx,wy,2.63),(5.97,4.19,.24),"Oak",work)
tiles(work,wx,wy,2.77,6.37,4.75,2.11,roof_red)
for sign in (-1,1):
    spar("Dormer rake",(wx,wy-2.55,4.07),(wx+sign*.87,wy-2.55,3.22),.16,.18,"Oak",work)
    solid("Dormer russet roof",[(wx,wy-2.69,4.11),(wx+sign*.92,wy-2.69,3.23),(wx+sign*.66,wy-1.27,3.46),(wx,wy-1.27,4.26)],
          (0,0,-.09),"Roof_Oxide",work,.021)
solid("Dormer infill",[(wx-.84,wy-2.50,3.23),(wx+.84,wy-2.50,3.23),(wx,wy-2.50,4.06)],
      (0,.19,0),"Oak",work)
facade_window(work,wx,wy-2.64,3.49,.51,.53,-1)
for x0, span, sag in ((10.41,1.34,.46),(14.02,1.01,.37),(15.01,.51,.35)):
    for band in range(8):
        points=[]
        for i in range(21):
            u=i/20
            points.append((x0+u*span,wy-2.13+.14*math.sin(u*math.pi),2.49-sag*math.sin(u*math.pi)-band*.112))
        line("Net weft",points,.011,"Rope_Hemp",work)
    for i in range(13):
        u=i/12
        line("Net warp",[(x0+u*span+.04*math.sin(k*.33),wy-2.14+.14*math.sin(u*math.pi),2.49-sag*math.sin(u*math.pi)-k*.056)
                        for k in range(15)],.010,"Rope_Hemp",work)
for x in (10.31,15.13):
    for i in range(6):
        box("Fish crate slat",(x-.35+i*.14,10.83,.38),(.127,.68,.07),"Oak_Worn",work)
    for side in (-1,1):
        box("Crate rail",(x,10.83+side*.31,.23),(.85,.075,.30),"Oak",work)
box("Mending bench",(12.63,10.70,.75),(1.66,.64,.14),"Oak_Worn",work)
for x in (11.96,13.28):
    for y in (10.51,10.92):
        spar("Splayed workbench leg",(x,y,.01),(x,10.74,.72),.13,.12,"Oak",work)

lane = use("SM_CalSquare")
def paving(name,center,sx,sy,z,owner,matset):
    xmid,ymid = center
    for row in range(math.ceil(sy/.40)):
        y=ymid-sy*.5+row*.40
        for col in range(math.ceil(sx/.58)):
            x=xmid-sx*.5+col*.58+(row%2)*.24
            box(name,(x,y,z+random.uniform(-.015,.017)),(.566,.389,.14),random.choice(matset),owner,.055,random.uniform(-.095,.095))
box("Lateral alley foundation",(6.16,-2.30,-.29),(3.57,13.76,.61),"Road_Bed",lane,.13)
paving("Lane flag",(6.26,-2.28),3.25,13.70,.055,lane,stone)
box("Quay platform foundation",(12.74,10.97,-.52),(6.41,5.60,1.08),"Gneiss_Wet",lane,.13)
paving("Quay cobble",(12.76,9.62),6.05,2.58,.035,lane,stone)
for row in range(4):
    for i in range(17):
        box("Retaining wall",(4.56,-.40-i*.52+row%2*.14,.32+row*.30),(.39,.50,.289),random.choice(stone),lane,.060)
for i in range(9):
    box("Alley stair",(6.22,-8.63-i*.32,.073+i*.092),(3.14,.38,.18+i*.18),"Gneiss_Warm",lane,.039)
box("Annex limestone",(7.58,-10.99,2.20),(3.53,3.67,3.40),"Lime_Damp",lane,.07)
tiles(lane,7.58,-10.99,3.87,3.86,4.13,1.11,roof_blue)
facade_window(lane,7.76,-9.07,2.62,.65,.86)
door(lane,7.70,-9.03,.35,1.05,1.81)
for i in range(4):
    box("Rock garden coping",(4.48,-1.03-i*.75,1.46),(.57,.78,.16),"Gneiss_Moss",lane,.046)
for x,y in [(4.67,-.78),(8.16,4.60),(16.0,8.25),(6.70,-6.71)]:
    lathe("Terracotta flower pot",(x,y,.16),[(0,.19),(.31,.32),(.37,.34),(.38,.30)],"Roof_Russet",lane)
    for k in range(14):
        a=k*2.4
        r=random.uniform(.14,.39)
        h=random.uniform(.25,.65)
        spar("Stem",(x,y,.45),(x+math.cos(a)*r,y+math.sin(a)*r,.45+h),.023,.019,"Leaf_Deep",lane)
        lathe("Hyssop clusters",(x+math.cos(a)*r,y+math.sin(a)*r,.43+h),
              [(0,.026),(.09,.076),(.19,.048),(.24,0)],"Heather" if k%3 else "Leaf_Fern",lane,7)
for x in (12.05,15.36,16.6):
    spar("Pier bollard",(x,13.88,-1.78),(x,13.88,.69),.20,.20,"Oak_Worn",lane)
    line("Bollard winding",[(x+.141*math.cos(k*.42),13.88+.141*math.sin(k*.42),.39+k*.002)
                            for k in range(49)],.017,"Rope_Hemp",lane)
for x in (12.05,15.36):
    x1=15.36 if x==12.05 else 16.6
    line("Safety rope over tide",[(x+(x1-x)*i/24,13.88,.63-.24*math.sin(math.pi*i/24)) for i in range(25)],.035,"Rope_Hemp",lane)
for i in range(16):
    box("Weathered landing plank",(11.62+i*.34,13.61,-.065),(.325,1.75,.15),"Oak_Worn" if i%3==0 else "Oak",lane,.024)
for x in (11.72,13.50,15.30,16.55):
    for y in (13.00,14.22):
        spar("Quay footing",(x,y,-2.56),(x,y,-.12),.24,.24,"Oak",lane)

box("Salt court bedding",(10.49,4.71,-.482),(5.1,2.76,.77),"Road_Bed",lane,.11)
paving("Small square around the salt trade",(10.62,4.82),5.12,2.72,-.025,lane,stone)
for k in range(3):
    box("A bench overlooks the tide",(14.73,8.64,.34+k*.041),(1.86,.44,.08),
        "Oak_Worn" if k%2 else "Oak",lane,.027)
for x in (14.00,15.43):
    box("Bench stone trestle",(x,8.62,.13),(.30,.42,.33),"Gneiss_Warm",lane,.055)

inside = use("SM_CalTavernInterior")
ry=-68.0
box("Close-jointed underfloor",(0,ry,-.23),(10.21,9.85,.28),"Oak",inside,.04)
box("Cutaway dark surround",(0,ry,-.50),(68,63,.20),"Recess",inside,.015)
for row in range(24):
    for col in range(3):
        x=-3.31+col*3.26+(row%2)*.14
        box("Tavern polished floorboard",(x,ry-4.68+row*.40,-.06),(3.24,.385,.12),
            "Oak_Worn" if (row+col)%6==0 else "Oak",inside,.015)
for x in (-4.96,4.96):
    box("Room cutaway side",(x,ry,1.52),(.28,9.77,3.04),"Lime_Damp",inside,.04)
    for y in (ry-3.78,ry-.72,ry+2.35,ry+4.56):
        spar("Wall framing",(x,y,0),(x,y,3.22),.25,.25,"Oak",inside)
box("Back plaster between timbers",(0,ry-4.84,1.87),(9.86,.32,3.74),"Lime",inside)
for x in (-4.78,-3.23,-1.24,1.39,3.36,4.76):
    spar("Back framing",(x,ry-4.63,0),(x,ry-4.63,3.67),.24,.24,"Oak",inside)
for z in (.42,2.52,3.52):
    spar("Back room transverse oak",(-4.91,ry-4.62,z),(4.91,ry-4.62,z),.25,.25,"Oak",inside)
for x in (-3.42,3.71):
    facade_window(inside,x,ry-4.53,2.82,1.03,.90)
for i in range(26):
    x=-4.80+i*.38
    if abs(x) > .83:
        box("Cutaway low front plinth",(x,ry+4.85,.14),(.36,.25,.29),random.choice(stone),inside,.033)
for x in (-.84,.84):
    spar("Exit timber jamb",(x,ry+4.72,0),(x,ry+4.72,1.0),.20,.20,"Oak_Worn",inside)
box("Exit threshold",(0,ry+4.70,.03),(1.48,.61,.09),"Gneiss_Warm",inside)
box("Woven aisle rug",(0,ry+1.25,.025),(1.65,5.31,.033),"Banner_Red",inside,.010)
for x in (-.76,.76):
    box("Rug embroidered border",(x,ry+1.25,.046),(.053,5.07,.009),"Brass",inside,.004)
for y in (ry-1.27,ry+3.75):
    box("Rug embroidered end",(0,y,.046),(1.52,.069,.009),"Brass",inside,.004)
for z in (.19,.44,.69,.94,1.19,1.44,1.69,1.94,2.19):
    for side in (-1,1):
        box("Hearth masonry",(2.86+side*.94,ry-4.23,z),(.64,.72,.235),random.choice(stone),inside,.042)
    if z>1.42:
        for i in (-1,0,1):
            box("Hearth arch infill",(2.86+i*.47,ry-4.26,z),(.45,.73,.23),random.choice(stone),inside,.04)
box("Hearth stone mantel",(2.86,ry-4.14,2.31),(2.67,.94,.24),"Gneiss_Warm",inside,.058)
box("Dark firebox",(2.86,ry-4.62,.66),(1.46,.14,1.29),"Recess",inside)
box("Ash bed",(2.86,ry-3.95,.08),(2.22,.88,.145),"Gneiss_Wet",inside,.05)
for i in range(7):
    x=2.38+i*.16
    spar("Firewood",(x,ry-4.11,.15),(x+.21,ry-3.78,.27),.13,.13,"Oak_Worn",inside)
    lathe("Ember under logs",(x,ry-3.94,.08),[(0,.078),(.14,.12),(.23,0)],"Lantern_Glow",inside,9)
box("Counter top",(-2.55,ry-2.29,1.05),(4.21,.89,.16),"Oak_Worn",inside,.052)
for k in range(20):
    box("Counter shiplap",(-4.50+k*.203,ry-2.27,.53),(.184,.51,.92),"Oak",inside,.023)
for z in (.18,.89):
    box("Counter front framing",(-2.55,ry-1.97,z),(4.21,.15,.13),"Oak_Worn",inside)
for i in range(3):
    z=1.05+i*.60
    box("Wall shelf",(-2.80,ry-4.28,z),(3.44,.73,.118),"Oak_Worn",inside,.04)
    for j in range(9):
        x=-4.29+j*.35+random.uniform(-.057,.04)
        lathe("Wine glass bottle",(x,ry-4.08,z+.064),
              [(0,.08),(.11,.10),(.23,.085),(.27,.044),(.37,.042),(.38,.062)],
              "Ceramic_Green" if (i+j)%2 else "Glass_Bottle",inside,12)
for x,y in ((-2.71,ry+1.16),(2.81,ry+.56),(3.06,ry+2.97)):
    lathe("Round table top",(x,y,.85),[(0,.78),(.10,.83),(.16,.79)],"Oak_Worn",inside,22)
    for i in range(4):
        a=i*math.pi*.5+.35
        dx,dy=math.cos(a),math.sin(a)
        spar("Tavern table leg",(x+dx*.59,y+dy*.59,.03),(x+dx*.44,y+dy*.44,.87),.13,.14,"Oak",inside)
    for a in (0.81,3.41,5.08):
        cx,cy=x+math.cos(a)*1.08,y+math.sin(a)*1.08
        box("Handmade chair seat",(cx,cy,.42),(.43,.45,.105),"Oak_Worn",inside,.045,a)
        for o in (-.155,.155):
            for d in (-.17,.17):
                px=cx+o*math.cos(a)-d*math.sin(a)
                py=cy+o*math.sin(a)+d*math.cos(a)
                spar("Backed chair uprights",(px,py,.016),(px,py,.95 if d>0 else .43),.063,.054,"Oak",inside)
        box("Chair back",(cx-.17*math.sin(a),cy+.17*math.cos(a),.83),(.40,.06,.16),"Oak_Worn",inside,.031,a)
    for dx,dy in ((.27,-.34),(-.30,.18),(.35,.27)):
        lathe("Stoneware mug",(x+dx,y+dy,1.014),
              [(0,.06),(.12,.084),(.15,.087),(.15,.056),(.032,.053)],"Ceramic_Green",inside,12)
    lathe("Beeswax candle",(x-.04,y-.10,1.014),[(0,.05),(.26,.04),(.28,.029)],"Salt_Grain",inside,10)
    lathe("Candle flame",(x-.04,y-.10,1.29),[(0,.009),(.038,.026),(.091,0)],"Lantern_Glow",inside,10)
for y in (ry-2.35,ry+.77):
    box("Deep window settle",(4.50,y,.45),(.63,1.49,.115),"Oak_Worn",inside)
    box("Settle back",(4.77,y,.69),(.14,1.54,.57),"Oak",inside)
    for dy in (-.60,.60):
        box("Settle foot",(4.54,y+dy,.21),(.52,.15,.41),"Oak",inside)
for x,y in ((-3.39,ry-2.21),(-1.87,ry-2.33),(.88,ry-3.66)):
    lathe("Brass serving jug",(x,y,1.13 if x<0 else 0),[(0,.118),(.13,.16),(.24,.073),(.34,.09)],"Brass",inside)
    line("Jug handle",[(x+.07+.10*math.sin(math.pi*i/10),y,(1.13 if x<0 else 0)+.28-i*.015)
                       for i in range(11)],.023,"Brass",inside)

for x in (-.74,.12,.88):
    box("Relief-painted wall cloth",(x,ry-4.53,1.86),(.69,.045,1.11),"Banner_Red",inside,.025)
    spar("Brass hanging bar",(x-.39,ry-4.43,2.44),(x+.39,ry-4.43,2.44),.045,.038,"Brass",inside)
    for sign in (-1,1):
        spar("Weathered emblem thread",(x+sign*.21,ry-4.49,1.63),(x,ry-4.49,2.15),.032,.02,"Rope_Hemp",inside)
for x,z,r in ((1.83,2.43,.23),(2.54,2.43,.18),(3.72,2.43,.20)):
    lathe("Decorative glazed bowl",(x,ry-4.15,z),[(0,r*.65),(.10,r),(.118,r*.96),(.118,r*.79),(.04,r*.58)],
          "Ceramic_Green",inside,14)

if "--phase3" in sys.argv:
    sys.path.insert(0, str(ROOT/"Tools"))
    from model_districts import build
    build(use, box, solid, spar, line, lathe, facade_window, door, mesh)
    for x,y in ((-2.24,ry+1.19),(2.99,ry+.78),(2.94,ry+3.21)):
        lathe("Tin platter",(x,y,1.015),[(0,.14),(.035,.23),(.075,.26),(.082,.22)],"Lead",inside,19)
        lathe("Baked fish or open bread",(x+.01,y+.01,1.088),[(0,.098),(.040,.147),(.091,.092),(.11,.01)],
              "Roof_Russet",inside,11)
    for k in range(11):
        y=ry-1.19+k*.44
        for side in (-1,1):
            x=side*.64
            solid("Tavern rug embroidery",[(x-.054,y,.05),(x,y-.08,.05),(x+.054,y,.05),(x,y+.08,.05)],
                  (0,0,.009),"Rope_Hemp",inside,.003)
    for j in range(10):
        x=3.13+j*.15
        z=2.47+.045*math.sin(j*.8)
        solid("Heavy gathered hearth curtain",[(x,ry-4.44,z+.56),(x+.164,ry-4.43,z+.53),
              (x+.126,ry-4.23,z),(x+.018,ry-4.24,z+.032)],(0,.017,0),"Cloth_Indigo",inside,.011)

for name, owner in owners.items():
    bpy.ops.object.select_all(action="DESELECT")
    for obj in owner.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = next(iter(owner.objects))
    bpy.ops.export_scene.fbx(filepath=str(OUT/(name+".fbx")), use_selection=True,
                             apply_unit_scale=True, axis_forward="-Y", axis_up="Z",
                             bake_anim=False, add_leaf_bones=False)
(OUT/"materials.json").write_text(json.dumps(palette,indent=2)+"\n", encoding="utf-8")
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"Beco.blend"))
