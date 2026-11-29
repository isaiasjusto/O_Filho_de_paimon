"""Import the skinned comparison and its four Blender action exports."""
import json
from pathlib import Path
import unreal

project = Path(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()))
path = project / "Art/Phase4/Ravio"
folder = "/Game/Phase4/Ravio"
world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
unreal.SystemLibrary.execute_console_command(world, "Interchange.FeatureFlags.Import.FBX 0")
tools = unreal.AssetToolsHelpers.get_asset_tools()

def consume(name, options):
    task = unreal.AssetImportTask()
    task.filename = str(path / (name + ".fbx"))
    task.destination_path = folder
    task.destination_name = name
    task.automated = True
    task.replace_existing = True
    task.replace_existing_settings = True
    task.save = True
    task.factory = unreal.FbxFactory()
    task.options = options
    tools.import_asset_tasks([task])
    return task.get_objects()

def options(kind):
    item = unreal.FbxImportUI()
    item.automated_import_should_detect_type = False
    item.mesh_type_to_import = kind
    item.import_as_skeletal = True
    item.import_textures = False
    return item

asset = options(unreal.FBXImportType.FBXIT_SKELETAL_MESH)
asset.import_mesh = True
asset.import_materials = False
asset.import_animations = False
result = consume("SK_RavioOptB", asset)
model = next((entry for entry in result if isinstance(entry, unreal.SkeletalMesh)), None)
if not model:
    raise RuntimeError(f"Skeletal mesh import did not yield a mesh: {result}")
skeleton = model.get_editor_property("skeleton")
if not skeleton or not unreal.EditorAssetLibrary.save_loaded_asset(skeleton, only_if_is_dirty=False):
    raise RuntimeError("Unable to save the imported Rávio skeleton")
physics = model.get_editor_property("physics_asset")
if physics:
    unreal.EditorAssetLibrary.save_loaded_asset(physics, only_if_is_dirty=False)
unreal.log(f"CAL_RAVIO_SKELETON {skeleton.get_path_name()}")
bounds = model.get_bounds()
unreal.log(f"CAL_RAVIO_SKIN {model.get_path_name()} {bounds}")

for animation in ("Idle", "Walk", "Run", "Talk"):
    settings = options(unreal.FBXImportType.FBXIT_ANIMATION)
    settings.import_mesh = False
    settings.import_materials = False
    settings.import_animations = True
    settings.skeleton = skeleton
    name = "AN_RavioOptB_" + animation
    result = consume(name, settings)
    clip = next((entry for entry in result if isinstance(entry, unreal.AnimSequence)), None)
    if not clip or clip.get_play_length() <= 0.1:
        raise RuntimeError(f"No valid animation {name}: {result}")
    unreal.log(f"CAL_RAVIO_ANIM {clip.get_path_name()} {clip.get_play_length():.2f}s")

palette = json.loads((path / "Palette.json").read_text(encoding="utf-8"))
library = unreal.MaterialEditingLibrary
materials = model.get_editor_property("materials")
for index, binding in enumerate(materials):
    name = str(binding.get_editor_property("imported_material_slot_name"))
    if name not in palette:
        name = str(binding.get_editor_property("material_slot_name"))
    if name not in palette:
        raise RuntimeError(f"Unexpected Rávio material slot {index}: {name}")
    target = folder + "/M_Ravio_" + name
    material = unreal.load_asset(target)
    if not material:
        material = tools.create_asset("M_Ravio_" + name, folder, unreal.Material, unreal.MaterialFactoryNew())
    library.delete_all_material_expressions(material)
    color = library.create_material_expression(material, unreal.MaterialExpressionConstant3Vector, -350, -100)
    color.constant = unreal.LinearColor(*palette[name], 1)
    library.connect_material_property(color, "", unreal.MaterialProperty.MP_BASE_COLOR)
    roughness = library.create_material_expression(material, unreal.MaterialExpressionConstant, -350, 80)
    roughness.r = .42 if name in ("Latao", "Aco") else .83
    library.connect_material_property(roughness, "", unreal.MaterialProperty.MP_ROUGHNESS)
    if name == "Chama":
        glow = library.create_material_expression(material, unreal.MaterialExpressionConstant3Vector, -350, 260)
        glow.constant = unreal.LinearColor(2.4, 1.176, .175, 1)
        library.connect_material_property(glow, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    library.set_material_usage(material, unreal.MaterialUsage.MATUSAGE_SKELETAL_MESH)
    library.recompile_material(material)
    unreal.EditorAssetLibrary.save_loaded_asset(material, only_if_is_dirty=False)
    binding.set_editor_property("material_interface", material)
if hasattr(model,"set_materials"):
    model.set_materials(materials)
else:
    model.set_editor_property("materials", materials)
unreal.EditorAssetLibrary.save_loaded_asset(model, only_if_is_dirty=False)
unreal.log(f"CAL_RAVIO_PALETTE {len(materials)} surface slots")
