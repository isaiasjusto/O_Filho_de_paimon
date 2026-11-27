extends "res://src/stage.gd"

const Cut := preload("res://src/opening/cut_list.gd")
const Atlas := preload("res://src/core/art_atlas.gd")
const FRAME := Vector2(1280, 720)

var playback: AudioStreamPlayer
var backdrop: TextureRect
var ghosts: Array[TextureRect] = []
var effects: ShaderMaterial
var grade: ColorRect
var blackout: ColorRect
var logo: Array[Control] = []
var current := -1
var elapsed := 0.0
var playing := false
var departing := false
var skip_pending := false
var effect_level := 0.65

func _ready() -> void:
	super()
	effect_level = GameState.settings.effects / 100.0
	backdrop = picture("")
	for i in 3:
		var actor := picture("")
		actor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ghosts.append(actor)
	grade = shade(Color.TRANSPARENT)
	var filter := shade(Color.WHITE)
	effects = ShaderMaterial.new()
	effects.shader = preload("res://assets/opening.gdshader")
	filter.material = effects
	logo.append(picture("seal", Rect2(473, 105, 334, 334)))
	logo.append(label("O   F I L H O   D E", Rect2(390, 225, 500, 54), 30, IVORY, true))
	logo.append(label("PAIMON", Rect2(285, 257, 710, 134), 110, IVORY, true))
	logo.append(shade(Color("c89464"), Rect2(460, 396, 360, 1)))
	shade(Color("050406"), Rect2(0, 0, 1280, 53))
	shade(Color("050406"), Rect2(0, 667, 1280, 53))
	blackout = shade(Color.BLACK)
	var skip := button("Pular   [Esc]", Rect2(1107, 674, 139, 37), finish)
	skip.focus_mode = Control.FOCUS_NONE
	playback = AudioStreamPlayer.new()
	playback.bus = "Música"
	playback.stream = load("res://assets/audio/opening.wav")
	add_child(playback)
	render_at(0.0)

func _process(delta: float) -> void:
	if departing: return
	if skip_pending and not get_parent().changing:
		finish()
		return
	if not playing:
		if get_parent().changing: return
		playing = true
		GameState.sound.set_cinematic(true)
		if playback.stream: playback.play()
	elapsed += delta
	render_at(elapsed)
	if elapsed >= Cut.DURATION: finish()

func render_at(second: float) -> void:
	var index := Cut.shot_for(second)
	var shot: Dictionary = Cut.SHOTS[index]
	var started: float = 0.0 if index == 0 else Cut.SHOTS[index - 1].until
	var local := maxf(0.0, second - started)
	var length: float = shot.until - started
	var progress := clampf(local / length, 0.0, 1.0)
	var eased := smoothstep(0.0, 1.0, progress)
	if index != current:
		current = index
		backdrop.texture = art(shot.art)
		load_layers(shot.get("actors", ""))
	var zoom: float = lerpf(shot.zoom.x, shot.zoom.y, eased)
	backdrop.size = FRAME * zoom
	var drift: Vector2 = shot.start.lerp(shot.stop, eased)
	backdrop.position = (FRAME - backdrop.size) * (Vector2(0.5, 0.5) + drift * 0.44)
	if index == 2 or index == 6:
		var kick := exp(-pow((local - 3.3) * 2.0, 2.0)) * effect_level
		backdrop.position += Vector2(sin(local * 28.0), cos(local * 18.0)) * kick * 7.0
	grade.color = Color(shot.grade, 0.17)
	animate_layers(shot.get("actors", ""), eased, local)
	effects.set_shader_parameter("shot", shot.fx)
	effects.set_shader_parameter("clock", second)
	effects.set_shader_parameter("beat", local)
	effects.set_shader_parameter("strength", effect_level)
	effects.set_shader_parameter("focus_point", (backdrop.position + backdrop.size * Vector2(0.58, 0.62)) / FRAME)
	var title_alpha := smoothstep(0.08, 0.42, progress) if index == 7 else 0.0
	for i in logo.size():
		logo[i].modulate.a = title_alpha * (0.68 if i == 0 else 1.0)
	var in_time := 1.15 if index in [0, 3, 7] else 0.38
	var out_time := 2.0 if index == 7 else 0.32
	blackout.color.a = maxf(1.0 - smoothstep(0.0, in_time, local), smoothstep(length - out_time, length, local))

func load_layers(kind: String) -> void:
	for sprite in ghosts:
		sprite.hide()
		sprite.flip_h = false
	match kind:
		"demons":
			ghosts[0].texture = Atlas.descent(3)
			ghosts[1].texture = Atlas.descent(1)
			ghosts[2].texture = Atlas.descent(2)
			for sprite in ghosts: sprite.show()
		"transformation":
			ghosts[0].texture = Atlas.character(2)
			ghosts[1].texture = art("abysmal")
			ghosts[0].show()
			ghosts[1].show()
		"wings":
			ghosts[0].texture = Atlas.descent(2)
			ghosts[0].show()

func pose(index: int, center: Vector2, dimensions: Vector2, angle: float, tint: Color) -> void:
	var sprite := ghosts[index]
	sprite.size = dimensions
	sprite.position = center - dimensions * 0.5
	sprite.pivot_offset = dimensions * 0.5
	sprite.rotation = angle
	sprite.modulate = tint

func animate_layers(kind: String, progress: float, local: float) -> void:
	match kind:
		"demons":
			pose(2, Vector2(910 - 80 * progress, 280 + sin(local * 1.9) * 14), Vector2(230, 287), -0.09, Color(0.56, 0.50, 0.62, 0.74))
			pose(0, Vector2(340 + 56 * progress, 373), Vector2(390, 470), sin(local * 1.7) * 0.035, Color(0.76, 0.55, 0.58, 0.92))
			pose(1, Vector2(800 - 161 * progress, 512 + sin(local * 5.0) * 6), Vector2(265, 202), sin(local * 6.0) * 0.05, Color(0.86, 0.65, 0.68))
		"transformation":
			var shift := smoothstep(2.3, 4.6, local)
			var zoom := 1.0 + progress * 0.18
			pose(0, Vector2(620, 378), Vector2(370, 501) * zoom, -0.06 * (1.0 - progress), Color(0.71, 0.57, 0.82, 1.0 - shift))
			pose(1, Vector2(646, 390 - 10 * sin(local * 1.4)), Vector2(454, 517) * zoom, 0.025 * sin(local * 1.3), Color(0.94, 0.85, 1.0, shift))
		"wings":
			pose(0, Vector2(1260 - progress * 410, 268 - progress * 140), Vector2(275, 310), 0.19 - progress * 0.5, Color(0.76, 0.64, 0.84, 0.76 * sin(progress * PI)))

func finish() -> void:
	if departing: return
	if get_parent().changing:
		skip_pending = true
		return
	departing = true
	if playback: playback.stop()
	requested.emit("title")

func _exit_tree() -> void:
	if playing: GameState.sound.set_cinematic(false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		finish()
