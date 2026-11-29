"""Initialize the tavern review level from the editable Blender exports."""
from pathlib import Path
import json
import os

import unreal

PROJECT = Path(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()))
SOURCE = PROJECT / "Art/Tavern"
ASSETS = "/Game/BecoDaCal"
BUILD_CITY = os.environ.get("CAL_BUILD_CITY") == "1"
CITY = PROJECT / "Art/Beco"
MAP = ASSETS + ("/Maps/L_BecoDaCal" if BUILD_CITY else "/Maps/L_TavernReview")
assets = unreal.EditorAssetLibrary
tool = unreal.AssetToolsHelpers.get_asset_tools()
material_editor = unreal.MaterialEditingLibrary
levels = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)

catalog = json.loads(((CITY if BUILD_CITY else SOURCE) / "materials.json").read_text(encoding="utf-8"))
if BUILD_CITY:
    catalog["Cloth_Indigo"].update(rgb=(.034,.053,.13))
    catalog["Cloth_Linen"].update(rgb=(.48,.37,.24))
    catalog["Gneiss_Wet"].update(roughness=.38, rgb=(.62,.60,.51))
    if os.environ.get("CAL_PHASE3") == "1":
        catalog["Oak"].update(rgb=(.48,.47,.45),roughness=.87)
        catalog["Oak_Worn"].update(rgb=(.72,.66,.57),roughness=.78)
        catalog["Oak_Madder"].update(rgb=(.55,.32,.28))


def task_import(filename, location, name, options=None, factory=None):
    task = unreal.AssetImportTask()
    for key, value in dict(filename=str(filename), destination_path=location,
                           destination_name=name, automated=True, save=True,
                           replace_existing=True, replace_existing_settings=True).items():
        task.set_editor_property(key, value)
    if options:
        task.set_editor_property("options", options)
    if factory:
        task.set_editor_property("factory", factory)
    tool.import_asset_tasks([task])
    matches = task.get_objects()
    if not matches:
        raise RuntimeError(f"No asset imported for {filename}")
    return matches[0]


def texture(name):
    folder = ASSETS + "/Materials/Textures"
    return assets.load_asset(folder+"/"+name) or task_import(SOURCE/(name+".png"),folder,name)


def cutaway_parameters():
    folder = ASSETS+"/Materials"
    name = "MPC_CalOcclusion"
    parameters = assets.load_asset(folder+"/"+name)
    if not parameters:
        parameters=tool.create_asset(name,folder,unreal.MaterialParameterCollection,
                                     unreal.MaterialParameterCollectionFactoryNew())
        vector=unreal.CollectionVectorParameter()
        vector.set_editor_property("parameter_name","Cutaway")
        vector.set_editor_property("default_value",unreal.LinearColor(0.,0.,0.,0.))
        parameters.set_editor_property("vector_parameters",[vector])
        assets.save_loaded_asset(parameters,only_if_is_dirty=False)
    return parameters


def make_master(with_texture, wind=False, cutaway=None):
    folder = ASSETS+"/Materials"
    name = ("M_Cal"+cutaway+"Cutaway") if cutaway else (
        "M_CalWindFabric" if wind else "M_SaltPatina" if with_texture else "M_CalDetail")
    existing = assets.load_asset(folder+"/"+name)
    if existing:
        return existing
    material = tool.create_asset(name,folder,unreal.Material,unreal.MaterialFactoryNew())
    material.set_editor_property("two_sided",True)
    tint = material_editor.create_material_expression(material,unreal.MaterialExpressionVectorParameter,-650,-100)
    tint.set_editor_property("parameter_name","Pigment")
    tint.set_editor_property("default_value",unreal.LinearColor(.55,.45,.30,1))
    base = tint
    color_output = ""
    if with_texture:
        surface = material_editor.create_material_expression(material,unreal.MaterialExpressionTextureSampleParameter2D,-890,-370)
        surface.set_editor_property("parameter_name","Paint")
        surface.set_editor_property("texture",texture("T_Lime"))
        base = material_editor.create_material_expression(material,unreal.MaterialExpressionMultiply,-400,-200)
        material_editor.connect_material_expressions(surface,"RGB",base,"A")
        material_editor.connect_material_expressions(tint,"",base,"B")
    material_editor.connect_material_property(base,color_output,unreal.MaterialProperty.MP_BASE_COLOR)

    def scalar(name, default, y):
        expression = material_editor.create_material_expression(material,unreal.MaterialExpressionScalarParameter,-585,y)
        expression.set_editor_property("parameter_name",name)
        expression.set_editor_property("default_value",default)
        return expression

    material_editor.connect_material_property(scalar("Roughness",.82,170),"",unreal.MaterialProperty.MP_ROUGHNESS)
    material_editor.connect_material_property(scalar("Metal",0,270),"",unreal.MaterialProperty.MP_METALLIC)
    light = material_editor.create_material_expression(material,unreal.MaterialExpressionMultiply,-320,375)
    material_editor.connect_material_expressions(tint,"",light,"A")
    material_editor.connect_material_expressions(scalar("Glow",0,400),"",light,"B")
    material_editor.connect_material_property(light,"",unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    if wind:
        position=material_editor.create_material_expression(material,unreal.MaterialExpressionWorldPosition,-790,570)
        time=material_editor.create_material_expression(material,unreal.MaterialExpressionTime,-790,685)
        gust=material_editor.create_material_expression(material,unreal.MaterialExpressionCustom,-415,645)
        wp=unreal.CustomInput()
        wp.set_editor_property("input_name","WP")
        clock=unreal.CustomInput()
        clock.set_editor_property("input_name","T")
        gust.set_editor_property("inputs",[wp,clock])
        gust.set_editor_property("output_type",unreal.CustomMaterialOutputType.CMOT_FLOAT3)
        gust.set_editor_property("code","""float a=sin(WP.x*.046+WP.y*.025+T*2.02);
float b=sin(WP.y*.042+WP.z*.078+T*3.07);
return float3(a*.45,b*.64,a*.98+b*.37);""")
        material_editor.connect_material_expressions(position,"",gust,"WP")
        material_editor.connect_material_expressions(time,"",gust,"T")
        material_editor.connect_material_property(gust,"",unreal.MaterialProperty.MP_WORLD_POSITION_OFFSET)
    if cutaway:
        material.set_editor_property("blend_mode",unreal.BlendMode.BLEND_MASKED)
        collection=material_editor.create_material_expression(material,unreal.MaterialExpressionCollectionParameter,-810,610)
        collection.set_editor_property("collection",cutaway_parameters())
        collection.set_editor_property("parameter_name","Cutaway")
        position=material_editor.create_material_expression(material,unreal.MaterialExpressionWorldPosition,-810,510)
        opacity=material_editor.create_material_expression(material,unreal.MaterialExpressionCustom,-370,525)
        wp=unreal.CustomInput()
        wp.set_editor_property("input_name","WP")
        focus=unreal.CustomInput()
        focus.set_editor_property("input_name","Focus")
        opacity.set_editor_property("inputs",[wp,focus])
        opacity.set_editor_property("output_type",unreal.CustomMaterialOutputType.CMOT_FLOAT1)
        guard="if (Focus.x > -30000.) return 1.0;" if cutaway=="Wall" else ""
        opacity.set_editor_property("code",guard+"""if (Focus.w < 1.0) return 1.0;
float3 cell = floor(WP.xyz*.37);
float ripple = frac(sin(dot(cell,float3(19.187,74.31,31.63)))*27467.7);
float d = distance(WP.xyz,Focus.xyz);
return saturate((d-Focus.w*.44)/(Focus.w*.56)) - (ripple-.5)*.55;""")
        material_editor.connect_material_expressions(position,"",opacity,"WP")
        material_editor.connect_material_expressions(collection,"",opacity,"Focus")
        material_editor.connect_material_property(opacity,"",unreal.MaterialProperty.MP_OPACITY_MASK)
    material_editor.recompile_material(material)
    assets.save_loaded_asset(material,only_if_is_dirty=False)
    return material


masters = {False:make_master(False),True:make_master(True)}
PHASE3 = BUILD_CITY and os.environ.get("CAL_PHASE3") == "1"
wind_master = make_master(False,wind=True) if PHASE3 else None
roof_master = make_master(True,cutaway="Roof") if PHASE3 else None
wall_master = make_master(True,cutaway="Wall") if PHASE3 else None


def instance(name, spec, parent_override=None):
    folder = ASSETS+("/Materials/CityInstances" if BUILD_CITY else "/Materials/Instances")
    asset_name = "MI_"+name
    result = assets.load_asset(folder+"/"+asset_name)
    if not result:
        result = tool.create_asset(asset_name,folder,unreal.MaterialInstanceConstant,
                                   unreal.MaterialInstanceConstantFactoryNew())
    surface = spec["texture"]
    parent=masters[bool(surface)]
    if PHASE3:
        if name in ("Cloth_Indigo","Cloth_Linen","Banner_Red"):
            parent=wind_master
        elif surface=="T_Slate":
            parent=roof_master
    material_editor.set_material_instance_parent(result,parent_override or parent)
    material_editor.set_material_instance_vector_parameter_value(result,"Pigment",
                                                                  unreal.LinearColor(*spec["rgb"],1))
    for key,field in (("Roughness","roughness"),("Metal","metallic"),("Glow","emission")):
        material_editor.set_material_instance_scalar_parameter_value(result,key,spec[field] * (750 if key == "Glow" else 1))
    if surface:
        material_editor.set_material_instance_texture_parameter_value(result,"Paint",texture(surface))
    material_editor.update_material_instance(result)
    assets.save_loaded_asset(result,only_if_is_dirty=False)
    return result


def animated_sea():
    folder=ASSETS+"/Materials"
    name="M_CalAtlanticCity" if BUILD_CITY else "M_CalAtlantic"
    existing=assets.load_asset(folder+"/"+name)
    material=existing or tool.create_asset(name,folder,unreal.Material,unreal.MaterialFactoryNew())
    if existing:
        material_editor.delete_all_material_expressions(material)
    material.set_editor_property("two_sided",True)
    position=material_editor.create_material_expression(material,unreal.MaterialExpressionWorldPosition,-670,-260)
    time=material_editor.create_material_expression(material,unreal.MaterialExpressionTime,-670,-110)

    def custom(code,y):
        node=material_editor.create_material_expression(material,unreal.MaterialExpressionCustom,-290,y)
        pin_pos=unreal.CustomInput()
        pin_pos.set_editor_property("input_name","WP")
        pin_time=unreal.CustomInput()
        pin_time.set_editor_property("input_name","T")
        node.set_editor_property("inputs",[pin_pos,pin_time])
        node.set_editor_property("output_type",unreal.CustomMaterialOutputType.CMOT_FLOAT3)
        node.set_editor_property("code",code)
        material_editor.connect_material_expressions(position,"",node,"WP")
        material_editor.connect_material_expressions(time,"",node,"T")
        return node

    base=custom("""float2 q = WP.xy * .01;
float2 flow = float2(sin(q.y*.28 + sin(q.x*.35)*.65), sin(q.x*.24-q.y*.16));
float a = sin(dot(q, float2(2.3,1.45)) + T * 1.42 + dot(flow,float2(2.1,1.18)));
float b = sin(dot(q, float2(-6.8,2.6)) - T * 2.04);
float c = sin(dot(q, float2(13.1,12.6)) + T * 2.68);
float shore = min(abs(q.x-18.45),abs(q.y+11.5));
float edge = 1.0-smoothstep(0.14,3.1,shore);
float filaments = smoothstep(.72,1.31,a*.68+b*.36+c*.24) * edge;
float streak = saturate(a*.24+b*.15+c*.07+.49);
float3 tint = lerp(float3(.012,.065,.096),float3(.044,.196,.188),streak*.33+edge*.28);
return lerp(tint,float3(.47,.66,.65),filaments*.73);""",-260)
    normal=custom("""float2 q = WP.xy*.01;
float u = dot(q,float2(3.2,2.1))+T*1.62+sin(q.y*.9)*1.5;
float v = dot(q,float2(-6.8,2.6))-T*2.04;
float f = dot(q,float2(16,9.1))+T*3.39;
return normalize(float3(.195*cos(u)-.16*cos(v)+.052*cos(f),
                        .16*cos(u)+.12*cos(v)+.06*sin(f),1));""",70)
    if BUILD_CITY:
        base.set_editor_property("code","""float2 q = WP.xy*.01;
float warp = sin(q.x*.83+sin(q.y*.46))*1.01 + sin(q.y*.35+q.x*.25)*1.62;
float waves = .52*sin(q.y*2.9+q.x*.37+warp+T*1.45) + .32*sin(q.x*1.88-q.y*1.68 + warp*.7 -T*1.88);
float near = saturate(1.0-abs(q.y+10.4+sin(q.x*.29)*1.6)*.21) * smoothstep(-17.,-8.,q.x)*(1-smoothstep(19.,22.,q.x));
float outer = lerp(11.5,22.0,smoothstep(18.,35.,q.x)) + 1.08*sin(q.x*.19)+.53*sin(q.x*.59);
float coast = (1-smoothstep(.24,2.3,abs(-q.y-outer))) * smoothstep(17.,22.,q.x)*(1-smoothstep(70.,77.,q.x));
near=max(near,coast*.86);
float streak = smoothstep(.55,.82,waves+.18*sin(q.y*7.87+q.x*5.24+T*.5))*near;
float3 water = lerp(float3(.016,.062,.093),float3(.033,.175,.162),near*.78 + waves*.10);
return lerp(water,float3(.37,.52,.46),streak*.56);""")
        normal.set_editor_property("code","""float2 q = WP.xy*.01;
float w = sin(q.x*.53+sin(q.y*.31))*1.86 + cos(q.y*.29+q.x*.25)*1.34;
float u=q.y*2.8+q.x*.40+w+T*1.4;
float v=q.x*2.02-q.y*1.3+w*.64-T*1.9;
float a=.087*cos(u)+.046*cos(v)+.017*sin(q.x*9.1+q.y*6.3+T*2.5);
return normalize(float3(.07*cos(v)+.034*sin(q.x*4.8+q.y*7.6+T*1.3),a,1));""")
    material_editor.connect_material_property(base,"",unreal.MaterialProperty.MP_BASE_COLOR)
    material_editor.connect_material_property(normal,"",unreal.MaterialProperty.MP_NORMAL)
    roughness=material_editor.create_material_expression(material,unreal.MaterialExpressionConstant,-240,310)
    roughness.set_editor_property("r",.60 if BUILD_CITY else .43)
    material_editor.connect_material_property(roughness,"",unreal.MaterialProperty.MP_ROUGHNESS)
    material_editor.recompile_material(material)
    assets.save_loaded_asset(material,only_if_is_dirty=False)
    return material


instances = {name:instance(name, spec) for name,spec in catalog.items() if name != 'Sea'}
instances["Sea"] = animated_sea()
if wall_master:
    for finish in ("Lime","Lime_Damp"):
        instances["Interior_"+finish]=instance("Interior_"+finish,catalog[finish],wall_master)


def import_mesh(name):
    refresh = os.environ.get("CAL_REBUILD_DISTRICTS") == "1" and (
        name.startswith("SM_CalDistrict") or name in ("SM_CalCoastline","SM_CalGull","SM_CalTavernInterior"))
    refresh = refresh or (name=="SM_CalCoastline" and os.environ.get("CAL_REFRESH_STREET")=="1")
    if not refresh and (os.environ.get("CAL_REUSE_ASSETS") == "1" or (BUILD_CITY and (SOURCE/(name+".fbx")).is_file())):
        current = assets.load_asset(ASSETS+"/Architecture/"+name)
        if current:
            return current
    options = unreal.FbxImportUI()
    for key,value in dict(automated_import_should_detect_type=False,import_mesh=True,
                          import_as_skeletal=False,import_materials=False,import_textures=False,
                          mesh_type_to_import=unreal.FBXImportType.FBXIT_STATIC_MESH).items():
        options.set_editor_property(key,value)
    static = options.get_editor_property("static_mesh_import_data")
    for key,value in dict(combine_meshes=True,auto_generate_collision=False,
                          generate_lightmap_u_vs=False,convert_scene_unit=True,
                          convert_scene=True).items():
        static.set_editor_property(key,value)
    root = CITY if (CITY/(name+".fbx")).is_file() else SOURCE
    asset = task_import(root/(name+".fbx"),ASSETS+"/Architecture",name,options,unreal.FbxFactory())
    if not isinstance(asset,unreal.StaticMesh):
        raise RuntimeError(f"{name} imported as {type(asset)}")
    slots = asset.get_editor_property("static_materials")
    for slot in slots:
        slot_name=str(slot.get_editor_property("imported_material_slot_name"))
        if slot_name not in instances:
            slot_name=str(slot.get_editor_property("material_slot_name"))
        if slot_name not in instances:
            raise RuntimeError(f"{name} material slot not in Blender palette: {slot_name}")
        slot.set_editor_property("material_interface",instances[slot_name])
    asset.set_editor_property("static_materials",slots)
    body=asset.get_editor_property("body_setup")
    if body:
        body.set_editor_property("collision_trace_flag",unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE)
    bounds=asset.get_bounds()
    unreal.log(f"CAL_MESH {name} {bounds.origin} {bounds.box_extent}")
    assets.save_loaded_asset(asset,only_if_is_dirty=False)
    return asset


tavern = import_mesh("SM_Tavern")
threshold = import_mesh("SM_TavernThreshold")
street = import_mesh("SM_CalCoastline" if BUILD_CITY and os.environ.get("CAL_PHASE3") == "1" else "SM_CalStreet")
sea_mesh = import_mesh("SM_CalSea")

if assets.does_asset_exist(MAP):
    if not levels.load_level(MAP):
        raise RuntimeError("Failed to open the existing level")
elif not levels.new_level(MAP):
    raise RuntimeError("Failed to create the tavern review level")

managed = {actor.get_actor_label():actor for actor in actors.get_all_level_actors()
           if unreal.Name("CalGenerated") in actor.get_editor_property("tags")}


def locate(actor_type,label,location,rotation=None):
    position=unreal.Vector(*location)
    facing=unreal.Rotator() if rotation is None else rotation
    actor=managed.get(label)
    if actor:
        actor.set_actor_location(position,False,False)
        actor.set_actor_rotation(facing,False)
    else:
        actor=actors.spawn_actor_from_class(actor_type,position,facing)
        if not actor:
            raise RuntimeError(f"Failed to spawn {label}")
        actor.set_actor_label(label)
        actor.set_editor_property("tags",[unreal.Name("CalGenerated")])
    return actor


def place_mesh(label,mesh, collision="BlockAll"):
    actor=locate(unreal.StaticMeshActor,label,(0,0,0))
    component=actor.get_component_by_class(unreal.StaticMeshComponent)
    component.set_static_mesh(mesh)
    for index,slot in enumerate(mesh.get_editor_property("static_materials")):
        slot_name=str(slot.get_editor_property("imported_material_slot_name"))
        if slot_name not in instances:
            slot_name=str(slot.get_editor_property("material_slot_name"))
        if slot_name not in instances:
            raise RuntimeError(f"{label}: unmatched material slot {slot_name}")
        interior_slot="Interior_"+slot_name
        material = instances[interior_slot] if mesh.get_name()=="SM_CalTavernInterior" and interior_slot in instances else instances[slot_name]
        component.set_material(index,material)
    component.set_collision_profile_name(collision)
    return actor


place_mesh("Taverna — galeria e estrutura",tavern)
place_mesh("Calçamento — soleira e muro",threshold)
place_mesh("Rua — calçamento, rocha e mirante",street)
ocean_actor = place_mesh("Atlântico",sea_mesh,"NoCollision")
ocean_actor.set_actor_scale3d(unreal.Vector(22,22,1))
ocean_actor.get_component_by_class(unreal.StaticMeshComponent).set_editor_property("cast_shadow",False)
# The asymmetric forecourt bounding box identifies which half-plane is the front
# after the FBX axis conversion.
direction = 1 if threshold.get_bounds().origin.y > 0 else -1

def world(x,y,z):
    return (x*100,y*100*direction,z*100)


def look(location,target):
    return unreal.MathLibrary.find_look_at_rotation(unreal.Vector(*location),unreal.Vector(*target))


locate(unreal.PlayerStart,"Posição de início",world(.60,6.68,1.1))
sun_pos=world(-11.0,12.0,7.8) if BUILD_CITY else world(-7.6,8.9,8.5)
sun=locate(unreal.DirectionalLight,"Sol costeiro",sun_pos,look(sun_pos,world(0,1.6,2.6)))
sun_component=sun.get_component_by_class(unreal.DirectionalLightComponent)
sun_component.set_editor_property("intensity",6900.0 if BUILD_CITY else 9000.0)
sun_component.set_editor_property("light_source_angle",2.0)
sun_component.set_editor_property("light_color",unreal.Color(r=255,g=245,b=231,a=255) if BUILD_CITY else unreal.Color(255,204,156))
sun_component.set_mobility(unreal.ComponentMobility.MOVABLE)
locate(unreal.SkyAtmosphere,"Atmosfera da enseada",(0,0,0))
fog=locate(unreal.ExponentialHeightFog,"Bruma rente ao mar",(0,0,-270)).get_component_by_class(unreal.ExponentialHeightFogComponent)
fog.set_editor_property("fog_density",.011)
fog.set_editor_property("fog_height_falloff",.22)
fog.set_fog_inscattering_color(unreal.LinearColor(.32,.46,.55,1.0))
fog.set_editor_property("fog_max_opacity",.50)
sky=locate(unreal.SkyLight,"Claridade do mar",(0,0,930)).get_component_by_class(unreal.SkyLightComponent)
sky.set_mobility(unreal.ComponentMobility.MOVABLE)
sky.set_editor_property("intensity",1.06 if BUILD_CITY else .74)
sky.set_editor_property("real_time_capture",True)
for index,x in enumerate((-1.70,1.70)):
    point=locate(unreal.PointLight,f"Lanterna {index+1}",world(x,3.94,1.87))
    component=point.get_component_by_class(unreal.PointLightComponent)
    component.set_mobility(unreal.ComponentMobility.MOVABLE)
    component.set_editor_property("light_color",unreal.Color(r=255,g=176,b=88,a=255) if BUILD_CITY else unreal.Color(255,176,88))
    component.set_editor_property("intensity",1000.0)
    component.set_editor_property("attenuation_radius",255.)
    component.set_editor_property("source_radius",6.)

cam_pos=world(9.75,18.35,4.65)
cam=locate(unreal.CameraActor,"Câmera de avaliação",cam_pos,look(cam_pos,world(0,1.50,4.04)))
cam.set_editor_property("tags",[unreal.Name("CalGenerated"),unreal.Name("CalReviewCamera")])
camera=cam.get_component_by_class(unreal.CameraComponent)
camera.set_editor_property("field_of_view",46.0)
camera.set_editor_property("constrain_aspect_ratio",False)
second_pos=world(-14.5,7.5,2.81)
alternate=locate(unreal.CameraActor,"Câmera do caminho costeiro",second_pos,look(second_pos,world(5.9,5.23,2.98)))
alternate.set_editor_property("tags",[unreal.Name("CalGenerated"),unreal.Name("CalReviewCamera_Street")])
secondary=alternate.get_component_by_class(unreal.CameraComponent)
secondary.set_editor_property("field_of_view",64.0)
secondary.set_editor_property("constrain_aspect_ratio",False)
post=locate(unreal.PostProcessVolume,"Exposição fixa",(0,0,0))
post.set_editor_property("unbound",True)
settings=post.get_editor_property("settings")
for key,value in dict(override_auto_exposure_min_brightness=True,override_auto_exposure_max_brightness=True,
                      auto_exposure_min_brightness=11.3,auto_exposure_max_brightness=11.3,
                      override_auto_exposure_bias=True,auto_exposure_bias=-4.6,
                      override_bloom_intensity=True,bloom_intensity=.19).items():
    settings.set_editor_property(key,value)
post.set_editor_property("settings",settings)
if BUILD_CITY:
    import sys
    sys.path.insert(0,str(PROJECT/"Tools"))
    from import_beco_extras import compose, import_characters
    compose(PROJECT,locate,world,look,place_mesh,import_mesh)
    if os.environ.get("CAL_SKIP_CAST") != "1":
        import_characters(PROJECT,assets,tool,task_import,locate,world)
    if os.environ.get("CAL_PHASE3") == "1":
        from import_beco_phase3 import compose_phase3
        compose_phase3(PROJECT,assets,tool,task_import,locate,world,look,place_mesh,import_mesh)

if not levels.save_current_level():
    raise RuntimeError("Unable to save the tavern review")
unreal.log(f"CAL_TAVERN_LEVEL_SAVED {MAP} front={direction}")
