"""Create a private technical level for validating controls and overcast light."""
import unreal

package = "/Game/Development/L_MovementCheck"
levels = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)


def spawn(actor_type, label, location, rotation=unreal.Rotator()):
    actor = actors.spawn_actor_from_class(actor_type, unreal.Vector(*location), rotation)
    if not actor:
        raise RuntimeError(f"Unable to create {label}")
    actor.set_actor_label(label)
    return actor


if unreal.EditorAssetLibrary.does_asset_exist(package):
    unreal.log(f"{package} already exists. Existing level kept.")
elif not levels.new_level(package):
    raise RuntimeError(f"Unable to create {package}")
else:
    floor = spawn(unreal.StaticMeshActor, "Movement test floor", (0, 0, -25))
    cube = unreal.load_asset("/Engine/BasicShapes/Cube.Cube")
    if not cube:
        raise RuntimeError("Engine BasicShapes cube is missing")
    component = floor.get_component_by_class(unreal.StaticMeshComponent)
    component.set_static_mesh(cube)
    component.set_collision_profile_name("BlockAll")
    floor.set_actor_scale3d(unreal.Vector(28, 21, .40))

    spawn(unreal.PlayerStart, "Rávio spawn for movement check", (0, 0, 90))
    sun = spawn(unreal.DirectionalLight, "Late afternoon test light", (0, 0, 680),
                unreal.Rotator(0, -38, -34))
    sun.get_component_by_class(unreal.DirectionalLightComponent).set_editor_property("intensity", 4.5)
    spawn(unreal.SkyAtmosphere, "Atmosphere", (0, 0, 0))
    skylight = spawn(unreal.SkyLight, "Fill light", (0, 0, 240))
    skylight.get_component_by_class(unreal.SkyLightComponent).set_editor_property("real_time_capture", True)
    post = spawn(unreal.PostProcessVolume, "Test exposure", (0, 0, 0))
    post.set_editor_property("unbound", True)
    if not levels.save_current_level():
        raise RuntimeError(f"Unable to save {package}")
    unreal.log(f"PAIMON_MOVEMENT_LEVEL_CREATED {package}")
