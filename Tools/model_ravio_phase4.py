"""Author the original, skinned Rávio comparison model in Blender."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector

project = Path(__file__).resolve().parents[1]
destination = project / "Art/Phase4/Ravio"
destination.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30
palette = json.loads((destination / "Palette.json").read_text(encoding="utf-8"))
materials = {}
for name, color in palette.items():
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color,1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color,1)
    bsdf.inputs["Roughness"].default_value = .42 if name in ("Latao","Aco") else .83
    if name == "Chama":
        bsdf.inputs["Emission Color"].default_value = (*color,1)
        bsdf.inputs["Emission Strength"].default_value = 2.4
    materials[name] = mat

data = bpy.data.armatures.new("RavioEsqueleto")
rig = bpy.data.objects.new("RavioRig", data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")

def bone(name, start, end, parent=None):
    item = data.edit_bones.new(name)
    item.head, item.tail = start, end
    item.parent = data.edit_bones.get(parent) if parent else None

bone("root",(0,0,0),(0,0,.16))
bone("body",(0,0,.68),(0,0,1.09),"root")
bone("head",(0,0,1.08),(0,0,1.39),"body")
bone("cape",(0,.11,1.03),(0,.19,.60),"body")
for k,s in (("L",1),("R",-1)):
    bone("upper_"+k,(s*.115,0,.69),(s*.123,0,.43),"root")
    bone("shin_"+k,(s*.123,0,.43),(s*.124,-.013,.15),"upper_"+k)
    bone("foot_"+k,(s*.124,-.013,.15),(s*.124,-.16,.08),"shin_"+k)
    bone("arm_"+k,(s*.233,0,1.015),(s*.298,-.007,.816),"body")
    bone("fore_"+k,(s*.298,-.007,.816),(s*.318,-.063,.665),"arm_"+k)
bpy.ops.object.mode_set(mode="OBJECT")

pieces = []

def bind(obj, name, material, joint, smooth=True):
    obj.name = name
    obj.data.materials.append(materials[material])
    if smooth:
        for face in obj.data.polygons: face.use_smooth = True
    group = obj.vertex_groups.new(name=joint)
    group.add(list(range(len(obj.data.vertices))),1.,"REPLACE")
    pieces.append(obj)
    return obj

def oval(name, at, size, material, joint, segments=16, rings=10, tilt=0.):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=at)
    obj=bpy.context.object
    obj.scale=size
    obj.rotation_euler.y=tilt
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return bind(obj,name,material,joint)

def box(name, at, dimensions, radius, material, joint):
    bpy.ops.mesh.primitive_cube_add(size=1,location=at)
    obj=bpy.context.object
    obj.scale=dimensions
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bevel=obj.modifiers.new("Bordas","BEVEL")
    bevel.width=radius
    bevel.segments=2
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    return bind(obj,name,material,joint,False)

def rod(name,start,end,radius,tip,material,joint,segments=10):
    a,b=Vector(start),Vector(end)
    bpy.ops.mesh.primitive_cone_add(vertices=segments,radius1=radius,radius2=tip,depth=(b-a).length,location=(a+b)/2)
    obj=bpy.context.object
    obj.rotation_euler=(b-a).to_track_quat("Z","Y").to_euler()
    return bind(obj,name,material,joint)

def cloth(name,width, drop, tone, edge, ztop, joint):
    verts=[]
    for row in range(11):
        t=row/10
        for col in range(15):
            theta=(col/14-.50)*3.5
            r=(.205+t*.076)*width
            wave=math.sin(col*1.26)*.013
            verts.append((math.sin(theta)*r, math.cos(theta)*(.116+t*.113)+.025+wave,
                          ztop-drop*t+math.sin(col*.53)*.032*t))
    faces=[(r*15+c,r*15+c+1,(r+1)*15+c+1,(r+1)*15+c) for r in range(10) for c in range(14)]
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    bind(obj,name,tone,joint)
    mesh.materials.append(materials[edge])
    for face in mesh.polygons:
        if face.index//14 == 9 or face.index%14 in (0,13): face.material_index=1
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    solid=obj.modifiers.new("Espessura","SOLIDIFY")
    solid.thickness=.012
    bpy.ops.object.modifier_apply(modifier=solid.name)
    obj.select_set(False)

oval("Túnica",(0,0,.840),(.211,.133,.266),"Tecido","body")
oval("Camisa de linho",(0,-.011,.706),(.211,.126,.118),"Linho","body")
box("Cinto",(0,0,.762),(.39,.255,.067),.023,"Couro","body")
box("Fivela",(0,-.146,.764),(.075,.021,.054),.009,"Latao","body")
box("Interior da fivela",(0,-.160,.764),(.048,.011,.033),.005,"Couro","body")
rod("Alça atravessada",(-.15,-.101,1.032),(.119,-.134,.786),.022,.018,"CouroGasto","body")
oval("Pescoço",(0,0,1.075),(.083,.075,.091),"Pele","body")
oval("Gola de lã",(0,-.018,1.057),(.21,.14,.073),"Vinho","body")
oval("Dobra da gola",(.025,-.061,1.04),(.183,.108,.043),"Borda","body",tilt=.20)
cloth("Capa vinho",1.20,.502,"Vinho","Borda",1.068,"cape")
oval("Rosto",(0,-.018,1.241),(.169,.135,.176),"Pele","head",24,14)
oval("Massa do cabelo",(0,.024,1.336),(.193,.152,.161),"Cabelo","head",24,14)
oval("Nuca",(0,.116,1.253),(.17,.089,.111),"Cabelo","head")
for s in (-1,1):
    oval("Orelha",(s*.165,-.002,1.229),(.036,.029,.043),"Pele","head")
    oval("Sombra da orelha",(s*.174,-.025,1.229),(.020,.009,.028),"PeleSombra","head")
    oval("Olho",(s*.062,-.136,1.244),(.043,.021,.038),"PeleSombra","head")
    oval("Esclera",(s*.062,-.153,1.244),(.036,.011,.031),"Marfim","head")
    oval("Íris",(s*.061,-.163,1.242),(.021,.009,.030),"Olhos","head")
    oval("Luz do olho",(s*.060-.007,-.170,1.254),(.007,.004,.009),"Marfim","head")
    rod("Sobrancelha",(s*.036,-.141,1.289),(s*.092,-.138,1.299),.010,.006,"Cabelo","head")
oval("Nariz",(0,-.152,1.214),(.025,.028,.025),"Pele","head")
rod("Boca discreta",(-.023,-.133,1.182),(.023,-.133,1.185),.004,.004,"PeleSombra","head")
for i,(x,y,z,dx,dz) in enumerate([
    (-.16,-.073,1.346,-.025,-.07),(-.097,-.101,1.388,-.037,-.104),
    (-.018,-.116,1.416,-.044,-.123),(.055,-.103,1.425,-.016,-.08),
    (.121,-.083,1.386,.048,-.10),(.161,-.026,1.376,.049,-.076),
    (-.125,.055,1.441,-.071,.009),(-.056,.051,1.464,-.067,.042),(.036,.075,1.461,.045,.042),
    (.136,.089,1.423,.057,-.034),(-.16,.115,1.345,-.036,-.065)]):
    at=(x+dx*.32,y,z+dz*.28)
    oval("Mecha",at,(.068,.064,.080),"CabeloLuz" if i in (1,3,7,8) else "Cabelo","head",14,9,dx*5)
    rod("Ponta da mecha",at,(x+dx,y-.025,z+dz),.048,.004,"Cabelo","head")
for k,s in (("L",1),("R",-1)):
    oval("Perna",(s*.120,0,.566),(.096,.094,.173),"Carvao","upper_"+k)
    oval("Calça",(s*.123,.001,.451),(.094,.088,.105),"Tecido","upper_"+k)
    oval("Canela",(s*.124,-.011,.296),(.082,.076,.151),"Couro","shin_"+k)
    for z in (.385,.318):
        oval("Volta de couro",(s*.124,-.011,z),(.088,.081,.026),"CouroGasto","shin_"+k)
    oval("Bota",(s*.124,-.063,.086),(.085,.134,.070),"Couro","foot_"+k)
    box("Sola",(s*.124,-.065,.030),(.162,.252,.033),.013,"Carvao","foot_"+k)
    oval("Ombro",(s*.231,0,.987),(.103,.100,.103),"Tecido","arm_"+k)
    rod("Manga",(s*.235,0,.990),(s*.296,-.005,.817),.086,.066,"Linho","arm_"+k)
    rod("Antebraço",(s*.296,-.005,.831),(s*.320,-.064,.684),.069,.046,"Linho","fore_"+k)
    oval("Punho",(s*.319,-.055,.709),(.057,.054,.031),"CouroGasto","fore_"+k)
    oval("Mão",(s*.320,-.079,.666),(.053,.048,.052),"Pele","fore_"+k)
    oval("Polegar",(s*.291,-.105,.676),(.024,.028,.032),"Pele","fore_"+k)
rod("Bainha",(.157,.029,.722),(.292,.064,.335),.045,.028,"Couro","body")
rod("Punho da espada",(.150,.025,.699),(.101,.024,.835),.025,.027,"CouroGasto","body")
rod("Guarda da espada",(.089,.019,.729),(.226,.019,.769),.014,.011,"Latao","body")
oval("Pomo",(.100,.024,.826),(.035,.027,.031),"Latao","body")
for z in (.632,.445):
    box("Base da lanterna",(-.319,-.093,z),(.130,.118,.039),.011,"Latao","fore_R")
oval("Vidro âmbar",(-.319,-.093,.537),(.052,.044,.078),"Chama","fore_R")
for x in (-.376,-.262):
    for y in (-.141,-.045):
        rod("Haste da lanterna",(x,y,.454),(x,y,.618),.010,.008,"Couro","fore_R")
rod("Alça da lanterna",(-.319,-.094,.612),(-.319,-.093,.667),.015,.013,"Latao","fore_R")

bpy.ops.object.select_all(action="DESELECT")
for obj in pieces: obj.select_set(True)
bpy.context.view_layer.objects.active=pieces[0]
bpy.ops.object.join()
mesh=bpy.context.object
mesh.name="Ravio"
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
mesh.parent=rig
arm=mesh.modifiers.new("Ravio","ARMATURE")
arm.object=rig
rig.animation_data_create()

def animate(name, duration, stride, run=False, talk=False):
    action=bpy.data.actions.new("Ravio_"+name)
    action.use_fake_user=True
    rig.animation_data.action=action
    for frame in range(1,duration+2,2):
        phi=(frame-1)/duration*math.tau
        sin, cos=math.sin(phi),math.cos(phi)
        for pose in rig.pose.bones:
            pose.rotation_mode="XYZ"
            pose.rotation_euler=(0.,0.,0.)
            pose.location=(0.,0.,0.)
        def bend(j,x=0.,y=0.,z=0.):
            rig.pose.bones[j].rotation_euler=(x,y,z)
        rig.pose.bones["root"].location.y=.025*sin if not stride else (.026 if run else .013)*(1- math.cos(phi*2))
        bend("body",(.19 if run else .03) + .023*math.sin(phi*2),.040*sin*bool(stride))
        bend("head",-.11 if run else -.012*cos,.11*sin if talk else .024*sin,.035*sin)
        bend("cape",-.26 if run else -.09*bool(stride),.14*sin*bool(stride),.14*cos*bool(stride))
        for k,s in (("L",1),("R",-1)):
            phase=sin*s
            bend("upper_"+k,stride*phase,0,.045*s)
            bend("shin_"+k,-max(0.,-phase)*stride*(1.29 if run else 1.14))
            bend("foot_"+k,.16*phase*bool(stride))
            bend("arm_"+k,-stride*phase*.72 - (.36 if talk and k=="L" else 0),0,-.065*s)
            bend("fore_"+k,.21 + (.59 if run else .16)*bool(stride)+(.38+.20*sin if talk and k=="L" else 0))
        for pose in rig.pose.bones:
            pose.keyframe_insert(data_path="rotation_euler",frame=frame,group=pose.name)
        rig.pose.bones["root"].keyframe_insert(data_path="location",frame=frame,group="root")
    return action

actions = [
    ("Idle",60,animate("Idle",60,0.)),
    ("Walk",34,animate("Walk",34,.37)),
    ("Run",24,animate("Run",24,.72,run=True)),
    ("Talk",52,animate("Talk",52,0.,talk=True)),
]
rig.animation_data.action=None
for pose in rig.pose.bones:
    pose.rotation_euler=(0.,0.,0.)
    pose.location=(0.,0.,0.)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
mesh.select_set(True)
bpy.context.view_layer.objects.active=rig
common=dict(use_selection=True,global_scale=1.0,axis_forward="-Y",axis_up="Z",add_leaf_bones=False,
            apply_unit_scale=True,use_armature_deform_only=True,mesh_smooth_type="FACE")
bpy.ops.export_scene.fbx(filepath=str(destination/"SK_RavioOptB.fbx"),bake_anim=False,**common)
mesh.select_set(False)
for name,duration,action in actions:
    rig.animation_data.action=action
    scene.frame_start=1
    scene.frame_end=duration+1
    bpy.ops.export_scene.fbx(filepath=str(destination/f"AN_RavioOptB_{name}.fbx"),
                            bake_anim=True,bake_anim_use_nla_strips=False,bake_anim_use_all_actions=False,
                            bake_anim_force_startend_keying=True,bake_anim_simplify_factor=.02,**common)
rig.animation_data.action=actions[0][2]
scene.frame_end=61
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(destination/"Ravio.blend"))
print(f"CAL_RAVIO_BLEND {len(mesh.data.vertices)} vertices and {len(rig.pose.bones)} bones")
