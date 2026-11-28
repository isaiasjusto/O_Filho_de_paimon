extends Node3D

const EXTERIOR := preload("res://art_lab/assets/exterior.glb")
const INTERIOR := preload("res://art_lab/assets/interior.glb")
const COAST := preload("res://art_lab/assets/coastal_exterior.glb")
const COAST_ROOM := preload("res://art_lab/assets/coastal_interior.glb")
const WATER := preload("res://art_lab/coastal_water.gdshader")
const ADVENTURER := preload("res://art_lab/assets/adventurer.png")
const RAVIO := preload("res://art_lab/assets/ravio_coast.png")
const COBBLE := preload("res://art_lab/assets/cobblestone_floor_001_diff_1k.jpg")
const NORMAL := preload("res://art_lab/assets/cobblestone_floor_001_nor_gl_1k.jpg")
const STEP_ORDER := [1, 0, 1, 2]

var room: Node3D
var actor: CharacterBody3D
var sprite: Sprite3D
var camera: Camera3D
var hint: Label
var inside := false
var gait_phase := 0.0
var face_row := 0
var door_point := Vector3(10.33, 0.0, 0.92)
var taking_capture := false
var coastal := false
var late_light := false
var shore_view := false
var benchmarking := false
var measured := PackedFloat64Array()
var hearth: OmniLight3D

func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	coastal = arguments.has("--coastal")
	var layer := CanvasLayer.new()
	add_child(layer)
	hint = Label.new()
	hint.position = Vector2(31, 26)
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color("f1e8d7"))
	hint.add_theme_color_override("font_shadow_color", Color("182326"))
	hint.add_theme_constant_override("shadow_offset_x", 2)
	hint.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(hint)
	load_room(false, Vector3(2.4, 0.0, 4.3))
	if arguments.has("--art-capture"):
		capture_rooms.call_deferred()
	if arguments.has("--art-benchmark"):
		measure_runtime.call_deferred()

func load_room(interior: bool, arrival: Vector3) -> void:
	inside = interior
	shore_view = false
	if is_instance_valid(room):
		remove_child(room)
		room.queue_free()
	room = Node3D.new()
	add_child(room)
	var setting: PackedScene = (COAST_ROOM if inside else COAST) if coastal else (INTERIOR if inside else EXTERIOR)
	room.add_child(setting.instantiate())
	var view := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("172021") if inside and coastal else Color("252b31") if inside else Color("a3b6b4") if coastal else Color("8198a0")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("bbc7d0")
	environment.ambient_light_energy = .46 if inside else .43 if coastal else .53
	if coastal:
		environment.ambient_light_energy = .26 if inside else .35
		environment.ambient_light_color = Color("aec5db")
	if coastal and not inside:
		environment.fog_enabled = true
		environment.fog_density = .0019 if late_light else .0011
		environment.fog_light_color = Color("9bafb8")
		var sky := Sky.new()
		var air := ProceduralSkyMaterial.new()
		air.sky_top_color = Color("5787ad")
		air.sky_horizon_color = Color("b4c3c4")
		air.ground_horizon_color = Color("91a4a8")
		air.ground_bottom_color = Color("566968")
		sky.sky_material = air
		environment.sky = sky
		environment.background_mode = Environment.BG_SKY
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		environment.ssao_enabled = true
		environment.ssao_radius = .64
		environment.ssao_intensity = 1.27
		environment.glow_enabled = true
		environment.glow_intensity = .25
		environment.glow_hdr_threshold = 1.35
		if coastal:
			environment.ssao_intensity = 1.65
			environment.glow_intensity = .34
			environment.glow_hdr_threshold = 1.13
	view.environment = environment
	room.add_child(view)
	if inside:
		hearth = lamp(Vector3(-2.72, 1.02, -10.15), Color("edaa73"), 4.5)
		lamp(Vector3(.25, 2.10, -7.73), Color("ffe0bc"), 2.52 if coastal else 4.1)
		lamp(Vector3(3.55, 2.15, -3.74), Color("c3d7ed"), 2.7, true)
		lamp(Vector3(-4.08, 2.10, -4.60), Color("dbe5ee"), 3.1)
		if coastal:
			lamp(Vector3(-4.7,1.9,-7.55), Color("a9d0e5"), 1.85)
			lamp(Vector3(-.58, 1.2, -3.15), Color("ffc590"), 1.25)
			lamp(Vector3(4.32, 1.23, -4.55), Color("ffbd81"), 1.34)
			lamp(Vector3(4.6, 2.22, -9.26), Color("ffd6a1"), 2.20)
			wall(Vector3(-2.69,.45,-7.45), Vector3(1.76,.9,1.66))
		limit_area(Rect2(-4.93, -10.43, 13.65, 10.23))
		wall(Vector3(.65, .54, -8.35), Vector3(5.02, 1.06, .96))
		wall(Vector3(-.52, .46, -3.15), Vector3(2.03, .93, 2.06))
		wall(Vector3(4.0, .46, -4.45), Vector3(1.59, .93, 1.58))
		wall(Vector3(1.80, .64, -6.63), Vector3(3.46, 1.22, 2.25))
		wall(Vector3(5.25, .53, -7.62), Vector3(1.84, 1.01, 2.0))
		door_point = Vector3(7.04, 0.04, -.74)
	else:
		var sunlight := DirectionalLight3D.new()
		sunlight.rotation_degrees = Vector3(-26, -57, 0) if late_light else Vector3(-37, -47, 0) if coastal else Vector3(-33, -37, 0)
		sunlight.light_color = Color("ffd5ab") if late_light else Color("f7eddf")
		sunlight.light_energy = 1.53 if late_light else 1.42
		sunlight.light_angular_distance = 1.15
		sunlight.shadow_enabled = true
		room.add_child(sunlight)
		if coastal: water()
		else: flat_paving()
		lamp(Vector3(10.58, 1.70, .46), Color("f1bd87"), 1.91)
		if coastal:
			limit_area(Rect2(-5.75, -.48, 21.84, 7.45))
			wall(Vector3(11.88,.78,2.04), Vector3(1.00,2.26,5.04))
			wall(Vector3(12.6,.70,6.75), Vector3(2.65,2.20,.90))
			wall(Vector3(13.99,.70,4.33), Vector3(4.18,2.2,.55))
			wall(Vector3(-3.45,.45,2.65), Vector3(2.58,.90,1.05))
			wall(Vector3(2.53,.45,1.84), Vector3(3.54,.90,.68))
			lamp(Vector3(-4.46,1.52,2.81), Color("ffc680"), 1.25)
			lamp(Vector3(-2.44,1.52,2.81), Color("ffc680"), 1.25)
			lamp(Vector3(2.53,1.48,2.15), Color("ffd5a0"), 1.40)
		else:
			limit_area(Rect2(-6.4, -.48, 19.15, 7.45))
		wall(Vector3(-2.80, 1.20, -.28), Vector3(5.50, 2.4, 3.99))
		wall(Vector3(4.67, 1.20, -.71), Vector3(8.84, 2.4, 3.78))
		door_point = Vector3(10.33, 0, .92)
	spawn_adventurer(arrival)

func flat_paving() -> void:
		var ground := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(92, 85)
		ground.mesh = plane
		ground.position = Vector3(3, -.043, -4)
		var road := StandardMaterial3D.new()
		road.albedo_color = Color("949e97")
		road.albedo_texture = COBBLE
		road.normal_enabled = true
		road.normal_texture = NORMAL
		road.normal_scale = .42
		road.roughness = .88
		road.uv1_scale = Vector3(33, 30, 1)
		ground.material_override = road
		room.add_child(ground)

func water() -> void:
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(210, 230)
	plane.subdivide_width = 260
	plane.subdivide_depth = 270
	surface.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = WATER
	surface.material_override = paint
	surface.position = Vector3(57, -1.08, -31)
	room.add_child(surface)

func spawn_adventurer(arrival: Vector3) -> void:
	actor = CharacterBody3D.new()
	actor.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	room.add_child(actor)
	actor.position = arrival
	var capsule := CapsuleShape3D.new()
	capsule.radius = .25
	capsule.height = 1.24
	var hitbox := CollisionShape3D.new()
	hitbox.shape = capsule
	hitbox.position.y = .68
	actor.add_child(hitbox)
	sprite = Sprite3D.new()
	sprite.texture = RAVIO if coastal else ADVENTURER
	sprite.hframes = 7 if coastal else 3
	sprite.vframes = 4 if coastal else 3
	sprite.pixel_size = .029 if coastal else .0225
	sprite.position.y = .812 if coastal else .88
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	actor.add_child(sprite)
	camera = Camera3D.new()
	camera.fov = 41.0 if inside and coastal else 42.5 if inside else 38.0 if coastal else 43.0
	if coastal and RenderingServer.get_current_rendering_method() == "forward_plus":
		var lens := CameraAttributesPractical.new()
		lens.dof_blur_far_enabled = true
		lens.dof_blur_far_distance = 31.0 if inside else 35.0
		lens.dof_blur_far_transition = 13.0
		lens.dof_blur_near_enabled = not inside
		lens.dof_blur_near_distance = 14.0
		lens.dof_blur_near_transition = 6.0
		lens.dof_blur_amount = .09
		camera.attributes = lens
	if late_light and not inside:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 15.5
	camera.current = true
	room.add_child(camera)
	update_camera(1.0)
	draw_adventurer(Vector2.ZERO, false)
	update_hint()

func lamp(at: Vector3, hue: Color, power: float, shadows := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = hue
	light.light_energy = power
	light.omni_range = 6.1
	light.omni_attenuation = 1.34
	light.shadow_enabled = shadows
	room.add_child(light)
	return light

func wall(at: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	var mesh := BoxShape3D.new()
	mesh.size = dimensions
	var box := CollisionShape3D.new()
	box.shape = mesh
	body.add_child(box)
	room.add_child(body)
	body.position = at

func limit_area(bounds: Rect2) -> void:
	var center := bounds.get_center()
	for x in [bounds.position.x - .15, bounds.end.x + .15]:
		wall(Vector3(x, .92, center.y), Vector3(.30, 1.9, bounds.size.y + .61))
	for z in [bounds.position.y - .15, bounds.end.y + .15]:
		wall(Vector3(center.x, .92, z), Vector3(bounds.size.x + .61, 1.9, .30))

func _physics_process(delta: float) -> void:
	if taking_capture or not is_instance_valid(actor): return
	var motion := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	move(motion, delta)
	if Input.is_action_just_pressed("interact") and actor.position.distance_to(door_point) < 1.38:
		cross_door()
	update_hint()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"): close_preview()
	if coastal and not inside and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			late_light = not late_light
			load_room(false, actor.position)
		if event.keycode == KEY_F3 and not late_light:
			shore_view = not shore_view

func move(motion: Vector2, delta: float, running := false) -> void:
	var right := Vector3(camera.basis.x.x, 0, camera.basis.x.z).normalized()
	var forward := Vector3(camera.basis.z.x, 0, camera.basis.z.z).normalized()
	var sprint := coastal and (running or Input.is_action_pressed("run"))
	var target := (right * motion.x + forward * motion.y) * (3.80 if sprint else 2.57)
	actor.velocity = actor.velocity.move_toward(target, delta * 19.5)
	var position_before := actor.position
	actor.move_and_slide()
	var distance := Vector2(actor.position.x-position_before.x, actor.position.z-position_before.z).length()
	if coastal and not inside:
		var foot_y := -.39 * smoothstep(10.65,11.78,actor.position.x) if actor.position.z > 4.68 and actor.position.z < 6.67 else 0.0
		actor.position.y = move_toward(actor.position.y, foot_y, delta*2.3)
	gait_phase += distance / (1.46 if sprint else 1.03)
	draw_adventurer(motion, distance > .002)
	update_camera(1.0 - exp(-3.2 * delta))

func draw_adventurer(motion: Vector2, walking: bool) -> void:
	if coastal:
		if motion.length_squared() > .04:
			face_row = (2 if motion.x < 0.0 else 3) if absf(motion.x) > absf(motion.y) else 0 if motion.y > 0 else 1
		sprite.frame_coords = Vector2i(1 + floori(fposmod(gait_phase, 1.0) * 6) if walking else 0, face_row)
		return
	if motion.length_squared() > .04:
		face_row = 2 if absf(motion.x) > absf(motion.y) else 0 if motion.y > 0 else 1
		sprite.flip_h = face_row == 2 and motion.x < 0.0
	sprite.frame_coords = Vector2i(STEP_ORDER[floori(fposmod(gait_phase, 1.0) * 4)] if walking else 1, face_row)

func update_camera(weight: float) -> void:
	var focus := Vector3(1.80, .97, -5.43) if inside else Vector3(3.45, 2.82, -.15) if coastal else Vector3(2.54, 2.67, -.08)
	var tracking := (actor.position - Vector3(2.0, 0, -4.4 if inside else 4.3)) * (.11 if inside else .23)
	focus += tracking
	var angle := Vector3(6.7, 9.80, 13.7) if inside else Vector3(8.0, 8.3, 18.7)
	if coastal and inside:
		focus = Vector3(1.60,.91,-5.42) + tracking
		angle = Vector3(5.20, 9.60, 14.55)
	elif coastal:
		focus = Vector3(4.18, 2.74, -.15) + tracking
		angle = Vector3(10.8, 13.8, 19.0) if late_light else Vector3(11.5, 7.9, 21.9)
		var quay := smoothstep(8.0, 14.0, actor.position.x) if not late_light else 0.0
		focus += Vector3(2.62,-1.25,1.12) * quay
		angle += Vector3(-3.61,-.8,-1.8) * quay
		if shore_view:
			focus = Vector3(6.03,2.27,.8)
			angle = Vector3(13.0,4.6,18.1)
			camera.fov = 47.0
		else:
			camera.fov = 38.0
	camera.position = camera.position.lerp(focus + angle, weight)
	camera.look_at(focus)

func cross_door() -> void:
	load_room(not inside, Vector3(10.33, 0, 2.07) if inside else Vector3(7.04, .028, -1.48))

func update_hint() -> void:
	var near := actor.position.distance_to(door_point) < 1.38
	hint.text = ("Taverna da Maré  ·  " if inside else "Casa da Maré  ·  ") + (("E  Sair" if inside else "E  Entrar") if near else "WASD / setas  Andar")
	if coastal and not inside and not near: hint.text += "    F2  Câmera e luz    F3  Vista da orla"

func capture_rooms() -> void:
	taking_capture = true
	await get_tree().create_timer(.68).timeout
	if coastal:
		await shot("costa-v2-casa")
		late_light = true
		load_room(false,actor.position)
		await get_tree().create_timer(.36).timeout
		await shot("costa-v2-ortografica")
		late_light = false
		load_room(false,actor.position)
		await get_tree().create_timer(.36).timeout
		if not await walk_to(Vector3(10.17,0,5.64)) or not await walk_to(Vector3(14.19,-.39,5.64), true):
			close_preview(1)
			return
		await shot("costa-v2-cais")
		shore_view = true
		for frame in 36:
			await get_tree().physics_frame
			update_camera(.15)
		await shot("costa-v2-orla")
		shore_view = false
		if not await walk_to(Vector3(10.17,0,5.64)):
			close_preview(1)
			return
	else:
		await shot("amostra-arte-exterior")
	if not await walk_to(Vector3(10.31, 0, 3.38)) or not await walk_to(door_point):
		close_preview(1)
		return
	cross_door()
	await get_tree().create_timer(.6).timeout
	if not await walk_to(Vector3(5.66, .028, -3.16)):
		close_preview(1)
		return
	update_hint()
	await shot("costa-v2-interior" if coastal else "amostra-arte-interior")
	if coastal:
		if not await walk_to(door_point):
			close_preview(1)
			return
		cross_door()
		print("ART_ROUND_TRIP_OK")
	await get_tree().create_timer(1.2).timeout
	close_preview()

func close_preview(code := 0) -> void:
	taking_capture = true
	await get_node("/root/GameState").sound.drain()
	get_tree().quit(code)

func walk_to(point: Vector3, running := false) -> bool:
	for i in 400:
		if actor.position.distance_to(point) < .32: return true
		var direction := actor.position.direction_to(point)
		var right := Vector3(camera.basis.x.x, 0, camera.basis.x.z).normalized()
		var back := Vector3(camera.basis.z.x, 0, camera.basis.z.z).normalized()
		await get_tree().physics_frame
		move(Vector2(direction.dot(right), direction.dot(back)), 1.0/60.0, running)
	printerr("ART_PATH_FAILED ", actor.position, " → ", point)
	return false

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("ART_CAPTURE ", name, " ", image.save_png("res://build/art-lab/%s.png" % name))

func _process(delta: float) -> void:
	if coastal and inside and is_instance_valid(hearth):
		var seconds := Time.get_ticks_msec() * .001
		hearth.light_energy = 4.4 + sin(seconds*5.1)*.35 + sin(seconds*9.9)*.19
	if benchmarking:
		measured.append(delta * 1000.0)

func measure_runtime() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await get_tree().create_timer(1.0).timeout
	benchmarking = true
	await get_tree().create_timer(4.0).timeout
	benchmarking = false
	measured.sort()
	var total := 0.0
	for record in measured:
		total += record
	if not measured.is_empty():
		print("ART_BENCHMARK frames=%d avg_fps=%.1f p95_ms=%.2f" % [measured.size(), measured.size()*1000.0/total, measured[floori((measured.size()-1)*.95)]])
	close_preview()
