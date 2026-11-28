extends Control

const SCENES := {
	"title": preload("res://scenes/title.tscn"),
	"opening": preload("res://scenes/opening.tscn"),
	"intro": preload("res://scenes/narrative.tscn"),
	"village": preload("res://scenes/region.tscn"),
	"pilgrim_road": preload("res://scenes/region.tscn"),
	"hanged_woods": preload("res://scenes/region.tscn"),
	"chapel_ruins": preload("res://scenes/region.tscn"),
	"gorge": preload("res://scenes/region.tscn"),
	"tower_gate": preload("res://scenes/region.tscn"),
	"inn": preload("res://scenes/region.tscn"),
	"woods_trial": preload("res://scenes/combat.tscn"),
	"lighthouse": preload("res://scenes/exploration.tscn"),
	"corridors": preload("res://scenes/exploration.tscn"),
	"crypt": preload("res://scenes/exploration.tscn"),
	"prison": preload("res://scenes/exploration.tscn"),
	"threshold": preload("res://scenes/exploration.tscn"),
	"crawl": preload("res://scenes/combat.tscn"),
	"watch": preload("res://scenes/combat.tscn"),
	"bind": preload("res://scenes/combat.tscn"),
	"seal_fight": preload("res://scenes/combat.tscn"),
	"chamber": preload("res://scenes/narrative.tscn"),
	"combat": preload("res://scenes/combat.tscn"),
	"epilogue": preload("res://scenes/epilogue.tscn"),
}

var stage := ""
var active: Control
var curtain: ColorRect
var changing := false
var village_preview := false

func _ready() -> void:
	curtain = ColorRect.new()
	curtain.color = Color.BLACK
	curtain.z_index = 50
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(curtain)
	village_preview = OS.get_cmdline_user_args().has("--aldeia-demo")
	open_stage("village" if village_preview else "title", true)

func open_stage(next: String, instant := false) -> void:
	if changing or not SCENES.has(next):
		return
	if village_preview and next not in ["village", "inn"]:
		return
	changing = true
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	if active:
		active.process_mode = Node.PROCESS_MODE_DISABLED
		await create_tween().tween_property(curtain, "modulate:a", 1.0, 0.46).finished
		remove_child(active)
		active.queue_free()
	var previous := stage
	stage = next
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		get_viewport().msaa_3d = Viewport.MSAA_2X if next in ["village", "inn"] else Viewport.MSAA_DISABLED
	if next == "intro" and previous == "title": GameState.reset_journey()
	if previous == "woods_trial" and next == "chapel_ruins": GameState.woods_cleared = true
	active = SCENES[next].instantiate()
	if "stage" in active:
		active.stage = next
	if "previous_stage" in active:
		active.previous_stage = previous
	active.requested.connect(open_stage)
	add_child(active)
	if next != "title" and next != "opening":
		GameState.save_checkpoint(next)
	if not instant:
		await create_tween().tween_property(curtain, "modulate:a", 0.0, 0.65).finished
	curtain.modulate.a = 0.0
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	changing = false
