extends CharacterBody3D

const WALK := preload("res://assets/art/ravio_steps.png")
const REST := preload("res://assets/art/ravio_idle.png")
static var cached := {}
var sprite := AnimatedSprite3D.new()
var style_id := -1
var face := 4
var phase := 0.0
var gait := ""
var travelled := 0.0
var walk_speed := 2.62
var run_speed := 4.14
var moving := false
var steps := 0
var step_key := "step_lane"
var step_player: AudioStreamPlayer3D
var y_offset := 0.0

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.13
	var body := CollisionShape3D.new()
	body.shape = capsule
	add_child(body)
	body.position.y = 0.59
	if not cached.has(style_id): cached[style_id] = make_frames()
	sprite.sprite_frames = cached[style_id]
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.36
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.shaded = false
	add_child(sprite)
	shadow()
	install_steps()
	draw_pose()

func make_frames() -> SpriteFrames:
	var result := SpriteFrames.new()
	result.remove_animation(&"default")
	if style_id >= 0:
		var sheet := optional_sheet("people")
		if sheet:
			add_strip(result, "npc", sheet, 3, style_id, 0, 4)
		else:
			result.add_animation("npc")
			result.add_frame("npc", preload("res://src/core/art_atlas.gd").character(1))
		return result
	var cardinal := optional_sheet("cardinal")
	var run_cardinal := optional_sheet("run")
	var idle_cardinal := optional_sheet("idle")
	for i in 8:
		var front := i in [2, 3, 4, 5, 6]
		var row := 0 if front else 1
		var card_row: int = {0: 1, 2: 2, 4: 0, 6: 3}.get(i, -1)
		var has_cardinal := cardinal != null and card_row >= 0
		var has_run := run_cardinal != null and card_row >= 0
		add_strip(result, "walk_%d" % i, cardinal if has_cardinal else WALK, 4, card_row if has_cardinal else row, 0, 4)
		add_strip(result, "run_%d" % i, run_cardinal if has_run else WALK, 4, card_row if has_run else row + 2, 0, 4)
		var idle := "idle_%d" % i
		if idle_cardinal and card_row >= 0:
			result.add_animation(idle)
			var column: int = [1, 0, 2, 3][card_row]
			for pose in 2:
				result.add_frame(idle, atlas_cell(idle_cardinal, Vector2i(column, pose), 2))
		else:
			add_strip(result, idle, REST, 2, row, 0, 2)
	return result

func optional_sheet(id: String) -> Texture2D:
	var path := "res://assets/art/region_%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null

func add_strip(result: SpriteFrames, key: String, sheet: Texture2D, rows: int, row: int, first: int, count: int) -> void:
	result.add_animation(key)
	for i in range(first, first + count):
		result.add_frame(key, atlas_cell(sheet, Vector2i(i, row), rows))

func atlas_cell(sheet: Texture2D, position_in_sheet: Vector2i, rows: int) -> AtlasTexture:
	var cell := Vector2(sheet.get_size()) / Vector2(4, rows)
	var tex := AtlasTexture.new()
	tex.atlas = sheet
	tex.region = Rect2(Vector2(position_in_sheet) * cell, cell)
	tex.filter_clip = true
	return tex

func shadow() -> void:
	var disc := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.03, 0.67)
	disc.mesh = plane
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.02, 0.014, 0.025, 0.70), Color.TRANSPARENT])
	var mask := GradientTexture2D.new()
	mask.gradient = gradient
	mask.fill = GradientTexture2D.FILL_RADIAL
	mask.fill_from = Vector2(0.5, 0.5)
	mask.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = mask
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = mat
	add_child(disc)
	disc.position.y = 0.015
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func install_steps() -> void:
	if DisplayServer.get_name() == "headless": return
	step_player = AudioStreamPlayer3D.new()
	step_player.bus = "Efeitos"
	step_player.unit_size = 4.0
	step_player.max_distance = 14.0
	step_player.volume_db = -7.0 if style_id < 0 else -16.0
	add_child(step_player)

func drive(desired: Vector3, camera_right: Vector3, camera_up: Vector3, delta: float, sprint := false) -> void:
	var target := desired.limit_length(1.0) * (run_speed if sprint else walk_speed)
	velocity = velocity.move_toward(target, delta * (17.0 if target.length() > 0.01 else 24.0))
	var old := position
	move_and_slide()
	var displacement := position - old
	var distance := displacement.length()
	moving = distance / maxf(delta, 0.001) > 0.16
	travelled += distance
	if moving:
		var bearing := Vector2(displacement.dot(camera_right), -displacement.dot(camera_up))
		face = posmod(roundi(atan2(bearing.x, -bearing.y) / (PI / 4.0)), 8)
		var cycle := 1.66 if sprint else 1.21
		var previous_step := floori(phase * 2.0)
		phase += distance / cycle
		if floori(phase * 2.0) != previous_step: footfall()
	gait = "run" if moving and sprint and velocity.length() > 3.1 else "walk" if moving else "idle"
	draw_pose()

func draw_pose() -> void:
	var clip := gait + "_%d" % face
	if gait.is_empty(): clip = "idle_%d" % face
	if style_id >= 0: clip = "npc"
	var count := sprite.sprite_frames.get_frame_count(clip)
	var frame := floori(fposmod(phase, 1.0) * count) if moving else 0
	if style_id < 0 and gait == "idle" and count > 1: frame = int(Time.get_ticks_msec() / 730) % count
	sprite.animation = clip
	sprite.frame = frame
	var tex := sprite.sprite_frames.get_frame_texture(clip, frame)
	sprite.pixel_size = (1.20 if style_id < 0 else 1.29) / tex.get_height()
	sprite.position.y = (0.585 if style_id < 0 else 0.625) + y_offset
	sprite.flip_h = face in [5, 7]
	if style_id >= 0: sprite.flip_h = face in [5, 6, 7]

func footfall() -> void:
	steps += 1
	if not is_instance_valid(step_player): return
	var sound: Node = GameState.sound
	step_player.stream = sound.tracks.get(step_key)
	if step_player.stream:
		step_player.pitch_scale = 0.94 if steps % 2 else 1.04
		step_player.play()
