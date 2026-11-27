extends Control

const SCENES := {
	"title": preload("res://scenes/title.tscn"),
	"opening": preload("res://scenes/opening.tscn"),
	"intro": preload("res://scenes/narrative.tscn"),
	"village": preload("res://scenes/exploration.tscn"),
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

func _ready() -> void:
	curtain = ColorRect.new()
	curtain.color = Color.BLACK
	curtain.z_index = 50
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(curtain)
	open_stage("title", true)

func open_stage(next: String, instant := false) -> void:
	if changing or not SCENES.has(next):
		return
	changing = true
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	if active:
		active.process_mode = Node.PROCESS_MODE_DISABLED
		await create_tween().tween_property(curtain, "modulate:a", 1.0, 0.46).finished
		remove_child(active)
		active.queue_free()
	stage = next
	active = SCENES[next].instantiate()
	if "stage" in active:
		active.stage = next
	active.requested.connect(open_stage)
	add_child(active)
	if next != "title" and next != "opening":
		GameState.save_checkpoint(next)
	if not instant:
		await create_tween().tween_property(curtain, "modulate:a", 0.0, 0.65).finished
	curtain.modulate.a = 0.0
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	changing = false
