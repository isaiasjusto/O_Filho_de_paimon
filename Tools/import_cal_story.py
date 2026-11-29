"""Refresh the resident dialogue table without rebuilding the village."""
from pathlib import Path
import unreal

project = Path(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()))
table = unreal.load_asset("/Game/BecoDaCal/Characters/DT_Moradores")
row = unreal.load_object(None, "/Script/OFilhoDePaimon.CalDialogue")
source = (project / "Art/Beco/Dialogue/Moradores.csv").read_text(encoding="utf-8")
if not table or not row or not unreal.DataTableFunctionLibrary.fill_data_table_from_csv_string(table, source, row):
    raise RuntimeError("Unable to import resident dialogue")
names = unreal.DataTableFunctionLibrary.get_data_table_row_names(table)
if len(names) != 21 or not unreal.EditorAssetLibrary.save_loaded_asset(table, only_if_is_dirty=False):
    raise RuntimeError("The 21 dialogue rows were not saved")
unreal.log(f"CAL_STORY_ROWS {len(names)}")
