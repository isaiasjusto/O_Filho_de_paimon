"""Place the Phase 3 districts, route residents and attach sound in the existing level."""
import unreal


def compose_phase3(project, assets, tools, task_import, locate, world, look, place_mesh, import_mesh):
    for key, label in (
        ("SM_CalDistrictTerrain","Fase 3 — solo e caminhos"),
        ("SM_CalDistrictWest","Fase 3 — entrada"),
        ("SM_CalDistrictSquare","Fase 3 — praça"),
        ("SM_CalDistrictPort","Fase 3 — cais e armazéns"),
        ("SM_CalDistrictUpper","Fase 3 — residências, capela e saída"),
    ):
        place_mesh(label,import_mesh(key))

    motion=unreal.load_class(None,"/Script/OFilhoDePaimon.CalAmbientMotion")
    gull=locate(motion,"Gaivotas da enseada",world(32.5,25.5,5.1))
    gull.set_editor_property("figure_mesh",import_mesh("SM_CalGull"))
    sparks=locate(motion,"Brasas da taverna",world(-397.14,-71.94,30.23))
    sparks.set_editor_property("hearth",True)
    sparks.set_editor_property("figure_mesh",assets.load_asset("/Engine/BasicShapes/Sphere"))
    sparks.set_editor_property("figure_material",assets.load_asset("/Game/BecoDaCal/Materials/CityInstances/MI_Lantern_Glow"))

    mesh_tools=unreal.get_editor_subsystem(unreal.StaticMeshEditorSubsystem)
    for name in ("SM_CalDistrictTerrain","SM_CalDistrictPort","SM_CalDistrictUpper","SM_CalDistrictSquare",
                 "SM_CalDistrictWest","SM_CalCoastline","SM_Tavern","SM_TavernThreshold"):
        mesh=assets.load_asset("/Game/BecoDaCal/Architecture/"+name)
        config=mesh_tools.get_nanite_settings(mesh)
        dense_landscape = name in ("SM_CalDistrictTerrain","SM_CalCoastline")
        preservation = unreal.NaniteShapePreservation.PRESERVE_AREA if dense_landscape else unreal.NaniteShapePreservation.NONE
        if config.get_editor_property("enabled") != dense_landscape or (
                config.get_editor_property("shape_preservation") != preservation):
            config.set_editor_property("enabled",dense_landscape)
            config.set_editor_property("shape_preservation",preservation)
            mesh_tools.set_nanite_settings(mesh,config,True)
            assets.save_loaded_asset(mesh,only_if_is_dirty=False)
        unreal.log(f"CAL_NANITE {name} {dense_landscape}")

    for label, pos, desired in [
        ("NavMesh da aldeia",(26.0,11.8,2.1),(4850.,1710.,620.)),
        ("NavMesh da taverna",(-400.0,-68.0,30.9),(610.,610.,330.)),
    ]:
        bounds=locate(unreal.NavMeshBoundsVolume,label,world(*pos))
        bounds.set_actor_scale3d(unreal.Vector(1,1,1))
        _, extent=bounds.get_actor_bounds(False)
        if min(extent.x,extent.y,extent.z) <= 1:
            raise RuntimeError(f"Navigation volume has no brush: {label}")
        bounds.set_actor_scale3d(unreal.Vector(desired[0]/extent.x,desired[1]/extent.y,desired[2]/extent.z))
        unreal.log(f"CAL_NAV_BOUNDS {label} {bounds.get_actor_bounds(False)[1]}")

    for tag, position, target, fov in [
        ("Panorama",(25.,81.,47.),(25.,7.,1.2),74.),
        ("Arrival",(-24.,11.4,5.7),(-12.,2.9,1.55),62.),
        ("Square",(36.,7.2,7.08),(31.5,12.1,1.42),64.),
        ("Port",(26.,27.8,8.2),(34.1,19.2,1.16),63.),
        ("Homes",(49.7,7.7,5.9),(43.1,14.7,2.22),64.),
        ("Chapel",(63.4,8.8,7.2),(55.3,18.4,4.50),60.),
        ("Exit",(72.3,19.65,5.4),(62.9,13.4,2.02),62.),
    ]:
        p=world(*position)
        camera = locate(unreal.CameraActor,"Olhar — "+tag,p,look(p,world(*target)))
        camera.set_editor_property("tags",[unreal.Name("CalGenerated"),unreal.Name("CalReviewCamera_"+tag)])
        component = camera.get_component_by_class(unreal.CameraComponent)
        component.set_editor_property("field_of_view",fov)
        component.set_editor_property("constrain_aspect_ratio",False)

    root="/Game/BecoDaCal/Characters"
    row = unreal.load_object(None,"/Script/OFilhoDePaimon.CalDialogue")
    table = assets.load_asset(root+"/DT_Moradores")
    if not table:
        factory = unreal.DataTableFactory()
        factory.set_editor_property("struct",row)
        table = tools.create_asset("DT_Moradores",root,unreal.DataTable,factory)
    source = (project/"Art/Beco/Dialogue/Moradores.csv").read_text(encoding="utf-8")
    if not unreal.DataTableFunctionLibrary.fill_data_table_from_csv_string(table,source,row):
        raise RuntimeError("Failed to import the Brazilian Portuguese dialogue table")
    assets.save_loaded_asset(table,only_if_is_dirty=False)
    row_names = {str(key) for key in unreal.DataTableFunctionLibrary.get_data_table_row_names(table)}

    resident = unreal.load_class(None,"/Script/OFilhoDePaimon.CalResident")
    editor = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    for actor in editor.get_all_level_actors():
        if actor.get_class()==resident and actor.get_actor_label() in row_names:
            actor.set_editor_property("dialogue_id",unreal.Name(actor.get_actor_label()))

    for name, art, at, route, scale, tint in [
        ("Rosa","Vanda",(-16.95,3.14,-.06),(82.,-18.,0.),.96,(.86,.91,.94)),
        ("Baltas","Lento",(-11.93,4.92,-.04),(81.,30.,0.),1.14,(.83,.88,.91)),
        ("Dalia","Vanda",(29.70,12.23,.06),(0.,0.,0.),1.02,(.99,.94,.82)),
        ("Lia","Ivo",(31.02,10.65,.06),(-165.,33.,0.),.71,(.91,1.,.91)),
        ("Miro","Lento",(34.84,10.9,.06),(0.,0.,0.),.96,(.86,.88,.82)),
        ("Samira","Nara",(34.26,12.11,.058),(56.,17.,0.),1.00,(.91,.99,.88)),
        ("Ana","Nara",(42.72,13.12,.047),(105.,-22.,0.),.98,(.88,.92,1.)),
        ("Tomas","Ivo",(46.11,13.15,.049),(104.,-22.,0.),.79,(.84,.91,1.)),
        ("Amaro","Lento",(30.41,22.93,.006),(0.,-171.,0.),1.09,(.84,.92,.92)),
        ("Bento","Lento",(36.10,20.48,.046),(22.,-173.,0.),1.06,(.97,.91,.79)),
        ("Celina","Vanda",(52.87,16.12,.03),(0.,0.,0.),1.02,(.86,.87,1.)),
        ("Elias","Lento",(55.0,15.15,.055),(-86.,26.,0.),1.04,(.76,.83,.96)),
        ("Gael","Nara",(65.34,14.31,.062),(149.,-43.,0.),1.11,(.90,.91,.82)),
        ("Helena","Vanda",(68.17,16.82,.047),(93.,21.,0.),1.06,(.89,.94,.82)),
        ("Duarte","Lento",(-398.60,-66.51,30.035),(0.,0.,0.),1.01,(.92,.91,.85)),
    ]:
        if name not in row_names:
            raise RuntimeError(f"Missing dialogue row for {name}")
        actor = locate(resident,name,world(*at))
        for field,value in dict(
            idle=assets.load_asset(root+f"/FB_{art}_Idle"), walk=assets.load_asset(root+f"/FB_{art}_Walk"),
            route_offset=unreal.Vector(*route), dialogue_id=unreal.Name(name),
            figure_scale=scale, garment_tint=unreal.LinearColor(*tint,1.)
        ).items():
            actor.set_editor_property(field,value)
        if name=="Duarte":
            figure=actor.get_component_by_class(unreal.PaperFlipbookComponent)
            figure.set_editor_property("lighting_channels",unreal.LightingChannels(channel0=False,channel1=True,channel2=False))

    audio="/Game/BecoDaCal/Audio"
    waves={}
    for label in ("Surf","Wind","Gulls","Market","Hearth","Timber","StepStone","StepWood"):
        sound = assets.load_asset(audio+"/"+label)
        if not sound:
            sound=task_import(project/"Art/Beco/Audio"/(label+".wav"),audio,label)
        sound.set_editor_property("looping",not label.startswith("Step"))
        assets.save_loaded_asset(sound,only_if_is_dirty=False)
        waves[label]=sound
    for label, at, gain, extent in [
        ("Surf",(33.6,23.55,.13),.59,1480.),("Wind",(65.,15.5,2.5),.34,1740.),
        ("Gulls",(36.9,22.78,3.06),.36,2320.),("Market",(32.0,10.96,1.08),.37,920.),
        ("Hearth",(-397.14,-71.22,30.8),.45,585.),("Timber",(35.81,23.9,.57),.31,630.)
    ]:
        sound=locate(unreal.AmbientSound,"Som — "+label,world(*at))
        component=sound.get_component_by_class(unreal.AudioComponent)
        component.set_editor_property("sound",waves[label])
        component.set_editor_property("volume_multiplier",gain)
        component.set_editor_property("auto_activate",True)
        component.set_editor_property("override_attenuation",True)
        attenuation=unreal.SoundAttenuationSettings()
        attenuation.set_editor_property("attenuation_shape_extents",unreal.Vector(100,0,0))
        attenuation.set_editor_property("falloff_distance",extent)
        component.set_editor_property("attenuation_overrides",attenuation)
    unreal.log(f"CAL_PHASE3_POPULATION rows={len(row_names)}")
