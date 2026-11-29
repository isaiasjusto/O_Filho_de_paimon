"""City-only level composition, executed by import_tavern in the editor."""
import json
import os
from pathlib import Path

import unreal


def compose(project, locate, world, look, put_mesh, import_mesh):
    def room(x,y,z):
        return world(x-400.,y,z+30.)

    cloud_actor = locate(unreal.VolumetricCloud,"Nuvens sobre o mar",(0,0,0))
    cloud = cloud_actor.get_component_by_class(unreal.VolumetricCloudComponent)
    cloud_material = unreal.load_asset("/Engine/EngineSky/VolumetricClouds/m_SimpleVolumetricCloud_Inst")
    if cloud_material:
        cloud.set_editor_property("material",cloud_material)
        cloud.set_editor_property("layer_bottom_altitude",1.6)
        cloud.set_editor_property("layer_height",2.6)
    for key, label in [
        ("SM_CalSaltHouse", "Casa do Sal"),
        ("SM_CalNetWorkshop", "Oficina de Redes"),
        ("SM_CalSquare", "Pátio, beco e desembarcadouro"),
        ("SM_CalTavernInterior", "Taverna — salão"),
    ]:
        placed = put_mesh(label, import_mesh(key))
        if key.endswith("Interior"):
            placed.set_actor_location(unreal.Vector(*room(0,0,0)),False,False)
            component = placed.get_component_by_class(unreal.StaticMeshComponent)
            component.set_editor_property("lighting_channels", unreal.LightingChannels(channel0=False, channel1=True, channel2=False))

    def camera(label, tag, position, target, fov, coordinates=world):
        origin=coordinates(*position)
        actor=locate(unreal.CameraActor,label,origin,look(origin,coordinates(*target)))
        actor.set_editor_property("tags",[unreal.Name("CalGenerated"),unreal.Name("CalReviewCamera_"+tag)])
        component=actor.get_component_by_class(unreal.CameraComponent)
        component.set_editor_property("field_of_view",fov)
        component.set_editor_property("constrain_aspect_ratio",False)
        return component

    camera("Câmera do caminho costeiro","Street",(-10.8,8.44,3.12),(8.3,5.5,2.51),55.0)
    camera("A rua no meio da aldeia","Lane",(6.79,3.79,2.92),(6.29,-4.7,1.89),60.0)
    camera("Mirante e desembarcadouro","Coast",(24.5,6.76,7.8),(10.4,10.2,.78),61.0)
    room_cam = camera("Salão da taverna","Interior",(1.16,-56.7,8.7),(0,-68.6,.95),53.0,room)
    settings = room_cam.get_editor_property("post_process_settings")
    settings.set_editor_property("override_auto_exposure_bias",True)
    settings.set_editor_property("auto_exposure_bias",-2.45)
    room_cam.set_editor_property("post_process_settings",settings)

    def marker(label,tag,position,coordinates=world):
        actor=locate(unreal.TargetPoint,label,coordinates(*position))
        actor.set_editor_property("tags",[unreal.Name("CalGenerated"),unreal.Name(tag)])
        return actor

    marker("Batente da taverna","CalTavernDoor",(0,4.28,0.9))
    marker("Chegada ao salão","CalTavernInside",(0,-64.54,.90),room)
    marker("Saída do salão","CalTavernExit",(0,-63.55,.86),room)
    marker("Saída para a rua","CalTavernOutside",(0,5.18,1.03))
    marker("Porta do comércio","CalSaltDoor",(9.45,3.35,.90))
    marker("Janela da oficina","CalNetDoor",(12.64,9.68,.82))

    bounce=locate(unreal.PointLight,"Luz rebatida no beco",world(6.47,-3.7,3.1))
    bounce_light=bounce.get_component_by_class(unreal.PointLightComponent)
    bounce_light.set_mobility(unreal.ComponentMobility.MOVABLE)
    bounce_light.set_editor_property("light_color",unreal.Color(r=227,g=235,b=255,a=255))
    bounce_light.set_editor_property("intensity",3700.)
    bounce_light.set_editor_property("attenuation_radius",385.)
    bounce_light.set_editor_property("source_radius",86.)
    bounce_light.set_editor_property("cast_shadows",False)

    for name, pos, power, radius, color in [
        ("Fogo sob a coifa",(2.86,-71.24,.75),1820,475,(255,120,48)),
        ("Luz do balcão",(-2.45,-69.95,2.96),1180,720,(255,187,119)),
        ("Vela perto da entrada",(2.95,-65.15,1.44),180,310,(255,187,108)),
        ("Luz difusa das janelas",(0.8,-71.2,2.84),192,760,(204,198,172)),
        ("Vela da mesa",(-2.72,-66.97,1.48),147,280,(255,181,94)),
    ]:
        point=locate(unreal.PointLight,name,room(*pos))
        light=point.get_component_by_class(unreal.PointLightComponent)
        light.set_mobility(unreal.ComponentMobility.MOVABLE)
        light.set_editor_property("light_color",unreal.Color(r=color[0],g=color[1],b=color[2],a=255))
        light.set_editor_property("intensity",float(power))
        light.set_editor_property("attenuation_radius",float(radius))
        light.set_editor_property("source_radius",12.)
        light.set_editor_property("lighting_channels",unreal.LightingChannels(channel0=False, channel1=True, channel2=False))

    volume=locate(unreal.PostProcessVolume,"Exposição do salão",room(0,-66,1.3))
    volume.set_actor_scale3d(unreal.Vector(32,36,15))
    volume.set_editor_property("priority",4.)
    volume.set_editor_property("blend_radius",160.)
    settings=volume.get_editor_property("settings")
    for field,value in {"override_auto_exposure_bias":True,"auto_exposure_bias":-2.,
                        "override_bloom_intensity":True,"bloom_intensity":.25}.items():
        settings.set_editor_property(field,value)
    volume.set_editor_property("settings",settings)


def character_material(assets, tool, folder, texture):
    graph = unreal.MaterialEditingLibrary
    name = "M_CalPaperFigure"
    material = assets.load_asset(folder+"/"+name)
    if material:
        graph.delete_all_material_expressions(material)
    else:
        material = tool.create_asset(name,folder,unreal.Material,unreal.MaterialFactoryNew())
    material.set_editor_property("blend_mode",unreal.BlendMode.BLEND_MASKED)
    material.set_editor_property("two_sided",True)
    sample = graph.create_material_expression(material,unreal.MaterialExpressionTextureSampleParameter2D,-600,-100)
    sample.set_editor_property("parameter_name","SpriteTexture")
    sample.set_editor_property("texture",texture)
    scale=graph.create_material_expression(material,unreal.MaterialExpressionMultiply,-365,105)
    scale.set_editor_property("const_b",.65)
    graph.connect_material_expressions(sample,"RGB",scale,"A")
    eye=graph.create_material_expression(material,unreal.MaterialExpressionEyeAdaptationInverse,-135,105)
    if not graph.connect_material_expressions(scale,"",eye,""):
        raise RuntimeError("Unable to connect the exposure compensation of the sprite")
    graph.connect_material_property(sample,"A",unreal.MaterialProperty.MP_OPACITY_MASK)
    vertex = graph.create_material_expression(material,unreal.MaterialExpressionVertexColor,-590,-310)
    tint = graph.create_material_expression(material,unreal.MaterialExpressionMultiply,-382,-110)
    graph.connect_material_expressions(sample,"RGB",tint,"A")
    graph.connect_material_expressions(vertex,"RGB",tint,"B")
    graph.connect_material_expressions(tint,"",scale,"A")
    graph.connect_material_property(tint,"",unreal.MaterialProperty.MP_BASE_COLOR)
    graph.connect_material_property(eye,"",unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    roughness=graph.create_material_expression(material,unreal.MaterialExpressionConstant,-156,275)
    roughness.set_editor_property("r",.91)
    graph.connect_material_property(roughness,"",unreal.MaterialProperty.MP_ROUGHNESS)
    graph.recompile_material(material)
    assets.save_loaded_asset(material,only_if_is_dirty=False)
    return material


def import_characters(project, assets, tool, task_import, locate, world):
    path=project/"Art/Beco/Characters"
    folder="/Game/BecoDaCal/Characters"
    for stem in ("Ravio","Moradores"):
        filename=path/(stem+".paper2dsprites")
        atlas=assets.load_asset(folder+"/"+stem)
        if not atlas:
            atlas=task_import(filename,folder,stem)
        catalog=json.loads(filename.read_text(encoding="utf-8"))["frames"]
        names={sprite.get_name():sprite for sprite in atlas.get_editor_property("sprites")}
        if len(names)<len(catalog):
            raise RuntimeError(f"{stem} imported only {len(names)} frames, expected {len(catalog)}")
        if not all(name in names for name in catalog):
            raise RuntimeError(f"Unexpected names from Paper 2D: {list(names)}")
        texture=atlas.get_editor_property("texture")
        sprite_material=character_material(assets,tool,folder,texture)
        for sprite in names.values():
            sprite.set_editor_property("default_material",sprite_material)
            sprite.set_editor_property("pixels_per_unreal_unit",.63 if stem=="Ravio" else .58)
            assets.save_loaded_asset(sprite,only_if_is_dirty=False)
        texture=atlas.get_editor_property("texture")
        if texture:
            texture.set_editor_property("filter",unreal.TextureFilter.TF_NEAREST)
            texture.set_editor_property("mip_gen_settings",unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
            assets.save_loaded_asset(texture,only_if_is_dirty=False)

        prefixes = sorted({name.rsplit("_",1)[0][2:] for name in names})
        for prefix in prefixes:
            for motion, sequence in (
                ("Idle",((0,10),)), ("Walk",((1,2),(2,2),(3,2),(0,2))),
                ("Run",((1,1),(2,1),(3,1),(2,1)))
            ):
                name=f"FB_{prefix}_{motion}"
                asset=assets.load_asset(folder+"/"+name)
                if not asset:
                    asset=tool.create_asset(name,folder,unreal.PaperFlipbook,unreal.PaperFlipbookFactory())
                keyframes=[]
                for index, hold in sequence:
                    frame=unreal.PaperFlipbookKeyFrame()
                    frame.set_editor_property("sprite",names[f"S_{prefix}_{index}"])
                    frame.set_editor_property("frame_run",hold)
                    keyframes.append(frame)
                asset.set_editor_property("default_material",sprite_material)
                asset.set_editor_property("frames_per_second",12.)
                asset.set_editor_property("key_frames",keyframes)
                assets.save_loaded_asset(asset,only_if_is_dirty=False)

    paper=unreal.load_class(None,"/Script/OFilhoDePaimon.CalResident")
    if not paper:
        raise RuntimeError("CalResident must be compiled before importing the city")
    for name, position, offset, follower, scale in [
        ("Ivo",(-.62,6.32,.12),(0,0,0),True,.98),
        ("Lento",(2.02,6.95,.09),(391,-21,0),False,1.19),
        ("Vanda",(1.83,4.06,.19),(-105,-42,0),False,1.04),
        ("Nara",(10.35,4.75,-.02),(163,28,0),False,1.0),
        ("Lento_Cais",(14.70,8.79,-.14),(0,0,0),False,1.10),
        ("Vanda_Sala",(-402.63,-70.94,30.03),(147,3,0),False,1.04),
    ]:
        actor=locate(paper,name,world(*position))
        if name.endswith("_Sala"):
            figure = actor.get_component_by_class(unreal.PaperFlipbookComponent)
            figure.set_editor_property("lighting_channels",unreal.LightingChannels(channel0=False,channel1=True,channel2=False))
        prefix=name.split("_")[0]
        for field,value in dict(idle=assets.load_asset(folder+f"/FB_{prefix}_Idle"),
                                walk=assets.load_asset(folder+f"/FB_{prefix}_Walk"),
                                route_offset=unreal.Vector(*offset), companion=follower,
                                figure_scale=scale).items():
            actor.set_editor_property(field,value)
    unreal.log("CAL_CITY_CAST_IMPORTED")
