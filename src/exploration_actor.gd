extends Node2D

const WALK := preload("res://assets/art/ravio_steps.png")
const REST_PATH := "res://assets/art/ravio_idle.png"
const CLIPS := [&"walk_front", &"walk_back", &"run_front", &"run_back", &"idle_front", &"idle_back", &"touch_front", &"touch_back"]

var sprite := AnimatedSprite2D.new()
var solid_faces_left := false
var looking_away := false
var touching := 0.0
var surface := "step_stone"
var step_silence := 0.0
var clock := 0.0
var movement := 0.0

func _ready() -> void:
	var library := SpriteFrames.new()
	library.remove_animation(&"default")
	for row in 4:
		append_strip(library, WALK, Vector2i(0, row), 4, 4, row, 8.0 if row < 2 else 12.0)
	var rest: Texture2D = load(REST_PATH) if ResourceLoader.exists(REST_PATH) else null
	for row in 2:
		if rest:
			append_strip(library, rest, Vector2i(0, row), 2, 2, row + 4, 1.3)
			append_strip(library, rest, Vector2i(2, row), 2, 2, row + 6, 4.0)
		else:
			append_strip(library, WALK, Vector2i(1, row), 4, 1, row + 4, 1.0)
			append_strip(library, WALK, Vector2i(1, row), 4, 1, row + 6, 1.0)
	sprite.sprite_frames = library
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.frame_changed.connect(align_sprite)
	sprite.frame_changed.connect(footfall)
	add_child(sprite)
	sprite.play(&"idle_front")
	align_sprite()

func append_strip(frames: SpriteFrames, atlas: Texture2D, cell: Vector2i, rows: int, count: int, index: int, fps: float) -> void:
	var clip: StringName = CLIPS[index]
	frames.add_animation(clip)
	frames.set_animation_speed(clip, fps)
	frames.set_animation_loop(clip, index < 6)
	var size := Vector2(atlas.get_size()) / Vector2(4, rows)
	for i in count:
		var texture := AtlasTexture.new()
		texture.atlas = atlas
		texture.region = Rect2(Vector2(cell + Vector2i(i, 0)) * size, size)
		texture.filter_clip = true
		frames.add_frame(clip, texture)

func align_sprite() -> void:
	if not sprite.sprite_frames.has_animation(sprite.animation): return
	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	sprite.scale = Vector2.ONE * (98.0 / frame.get_height())
	sprite.position = Vector2(5.0 if solid_faces_left else -5.0, -43.5)

func tick(delta: float, travel: Vector2, speed: float, allow_run: bool) -> void:
	touching = maxf(0.0, touching - delta)
	step_silence = maxf(0.0, step_silence - delta)
	clock += delta
	movement = speed
	if travel.length_squared() > 0.06:
		if absf(travel.x) > 0.15: solid_faces_left = travel.x < 0.0
		if absf(travel.y) >= absf(travel.x) * 0.37: looking_away = travel.y < 0.0
		elif absf(travel.x) > absf(travel.y) * 3.5: looking_away = false
	if speed > 48.0: touching = 0.0
	var gait := speed > 28.0
	var sprint := allow_run and speed > 260.0
	var row := int(looking_away)
	var clip: StringName = CLIPS[row + (6 if touching > 0.0 else 4)]
	if gait: clip = CLIPS[row + (2 if sprint else 0)]
	sprite.flip_h = solid_faces_left
	if sprite.animation != clip:
		var was_walking := in_stride()
		var old_frame := sprite.frame
		var progress := sprite.frame_progress
		sprite.play(clip)
		if gait and was_walking: sprite.set_frame_and_progress(old_frame, progress)
	align_sprite()
	sprite.speed_scale = clampf(speed / (310.0 if sprint else 210.0), 0.58, 1.25) if gait else 1.0
	queue_redraw()

func in_stride() -> bool:
	return sprite.animation.begins_with("walk") or sprite.animation.begins_with("run")

func footfall() -> void:
	if movement < 28.0 or step_silence > 0.0 or not in_stride(): return
	if sprite.frame != 0 and sprite.frame != 2: return
	step_silence = 0.12
	GameState.cue(surface)

func reach(toward: Vector2) -> void:
	if absf(toward.x) > 3.0: solid_faces_left = toward.x < 0.0
	if absf(toward.y) > 3.0: looking_away = toward.y < 0.0
	touching = 0.62

func _draw() -> void:
	var shrink := 1.0 - minf(movement / 310.0, 1.0) * (0.10 + sin(clock * 10.0) * 0.08)
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.30))
	for i in range(4, 0, -1):
		draw_circle(Vector2.ZERO, (13.0 + i * 2.8) * shrink, Color(0.015, 0.013, 0.022, 0.10))
