extends Node

var chapters_completed: int = 0
var paimon_restored_essence: int = 1
var current_chapter: String = "Prólogo: A Torre Esquecida"

const RESOLUTIONS := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
const LIMITS := {"resolution": 3, "display": 1, "vsync": 1, "fps": 3, "master": 100, "music": 100, "effects_audio": 100, "voices": 100, "speed": 3, "auto": 1, "effects": 100}
const CHECKPOINTS := preload("res://src/descent.gd").CHECKPOINTS

var settings := {"resolution": 1, "display": 0, "vsync": 1, "fps": 1, "master": 75, "music": 55, "effects_audio": 70, "voices": 65, "speed": 1, "auto": 0, "effects": 65}
var checkpoint := ""
var tonic_bonus := 0
var companion_joined := false
var regional_tonic := false
var known_region := 0
var woods_cleared := false
var sound: Node
var settings_path := "user://settings.cfg"
var save_path := "user://prologue.cfg"

func _ready() -> void:
	bind_exploration()
	if OS.get_cmdline_user_args().has("--test-profile"):
		var profile := "test-render" if OS.get_cmdline_user_args().has("--capture") else "test-headless"
		settings_path = "user://%s-settings.cfg" % profile
		save_path = "user://%s-prologue.cfg" % profile
	sound = preload("res://src/core/soundscape.gd").new()
	add_child(sound)
	load_profile()

func bind_exploration() -> void:
	var keys := [[KEY_A, KEY_LEFT], [KEY_D, KEY_RIGHT], [KEY_W, KEY_UP], [KEY_S, KEY_DOWN], [KEY_SHIFT], [KEY_E], [KEY_M]]
	var actions := ["walk_left", "walk_right", "walk_up", "walk_down", "run", "interact", "region_map"]
	var pad := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_A, JOY_BUTTON_BACK]
	for i in actions.size():
		var action: String = actions[i]
		if InputMap.has_action(action): continue
		InputMap.add_action(action, 0.24)
		for code in keys[i]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			InputMap.action_add_event(action, key)
		var button := InputEventJoypadButton.new()
		button.button_index = pad[i]
		InputMap.action_add_event(action, button)
		if i >= 4: continue
		var stick := InputEventJoypadMotion.new()
		stick.axis = JOY_AXIS_LEFT_X if i < 2 else JOY_AXIS_LEFT_Y
		stick.axis_value = -1.0 if i % 2 == 0 else 1.0
		InputMap.action_add_event(action, stick)

func load_profile() -> void:
	var file := ConfigFile.new()
	if file.load(settings_path) == OK:
		for key in settings:
			var value = file.get_value("settings", key, settings[key])
			if value is int:
				settings[key] = clampi(value, 0, LIMITS[key])
	checkpoint = ""
	reset_journey()
	file = ConfigFile.new()
	if not OS.get_cmdline_user_args().has("--aldeia-demo") and file.load(save_path) == OK and file.get_value("save", "version", 0) == 1:
		var value = file.get_value("save", "stage", "")
		if value in CHECKPOINTS:
			checkpoint = value
			companion_joined = file.get_value("save", "companion", false) == true
			regional_tonic = file.get_value("save", "salts", false) == true
			known_region = clampi(int(file.get_value("save", "route", 0)), 0, 5)
			woods_cleared = file.get_value("save", "woods_cleared", false) == true
			tonic_bonus = clampi(int(file.get_value("save", "bonus", 0)), 0, 1)
	apply_video()
	apply_audio()

func save_checkpoint(stage: String) -> void:
	if stage not in CHECKPOINTS:
		return
	if OS.get_cmdline_user_args().has("--aldeia-demo"):
		checkpoint = stage
		return
	var file := ConfigFile.new()
	file.set_value("save", "version", 1)
	file.set_value("save", "stage", stage)
	file.set_value("save", "companion", companion_joined)
	file.set_value("save", "salts", regional_tonic)
	file.set_value("save", "route", known_region)
	file.set_value("save", "woods_cleared", woods_cleared)
	file.set_value("save", "bonus", tonic_bonus)
	if file.save(save_path) == OK:
		checkpoint = stage

func reset_journey() -> void:
	companion_joined = false
	regional_tonic = false
	known_region = 0
	woods_cleared = false
	tonic_bonus = 0

func update_setting(key: String, value: int) -> void:
	if not LIMITS.has(key):
		return
	settings[key] = clampi(value, 0, LIMITS[key])
	if key in ["resolution", "display", "vsync", "fps"]:
		apply_video()
	elif key in ["master", "music", "effects_audio", "voices"]:
		apply_audio()
	var file := ConfigFile.new()
	for entry in settings:
		file.set_value("settings", entry, settings[entry])
	if file.save(settings_path) != OK:
		push_warning("Não foi possível salvar as configurações.")

func apply_video() -> void:
	Engine.max_fps = [30, 60, 120, 0][settings.fps]
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.display else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	if mode == DisplayServer.WINDOW_MODE_WINDOWED:
		var area := DisplayServer.screen_get_usable_rect()
		var target: Vector2i = RESOLUTIONS[settings.resolution]
		var factor := minf(1.0, minf(float(area.size.x) / target.x, float(area.size.y - 40) / target.y))
		target = Vector2i(Vector2(target) * factor)
		DisplayServer.window_set_size(target)
		DisplayServer.window_set_position(area.position + (area.size - target) / 2)

func apply_audio() -> void:
	var keys := ["master", "music", "effects_audio", "voices"]
	var buses := ["Master", "Música", "Efeitos", "Vozes"]
	for i in range(keys.size()):
		var index := AudioServer.get_bus_index(buses[i])
		var volume: int = settings[keys[i]]
		AudioServer.set_bus_mute(index, volume == 0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.001, volume / 100.0)))

func cue(key: String) -> void:
	sound.play(key)

func restore_essence(amount: int = 1) -> void:
	paimon_restored_essence = min(paimon_restored_essence + amount, 7)
