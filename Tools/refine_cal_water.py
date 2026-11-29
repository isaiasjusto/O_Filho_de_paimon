"""Update only the water material used by the playable village."""
from pathlib import Path
import unreal

root = Path(__file__).resolve().parent
material = unreal.load_asset("/Game/BecoDaCal/Materials/M_CalAtlanticCity")
library = unreal.MaterialEditingLibrary
if not material:
    raise RuntimeError("The village water material is missing")
for prop, source in [(unreal.MaterialProperty.MP_BASE_COLOR,"CalSeaColor.hlsl"),
                     (unreal.MaterialProperty.MP_NORMAL,"CalSeaNormal.hlsl")]:
    expression = library.get_material_property_input_node(material, prop)
    if not isinstance(expression, unreal.MaterialExpressionCustom):
        raise RuntimeError(f"Expected custom water expression for {prop}")
    expression.set_editor_property("code", (root/source).read_text(encoding="utf-8"))
library.recompile_material(material)
if not unreal.EditorAssetLibrary.save_loaded_asset(material, only_if_is_dirty=False):
    raise RuntimeError("The water material was not saved")
unreal.log("CAL_PHASE4_WATER saved")
