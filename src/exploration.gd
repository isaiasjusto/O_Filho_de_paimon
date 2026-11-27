extends "res://src/stage.gd"

const Atlas := preload("res://src/core/art_atlas.gd")
const SPEED := 220.0
const ACCELERATION := 1750.0
const PlayerActor := preload("res://src/exploration_actor.gd")
const WalkArea := preload("res://src/core/walk_area.gd")
const FollowCamera := preload("res://src/core/follow_camera.gd")
var surface
var navigation := PackedVector2Array()
const Maps := preload("res://src/descent.gd").MAPS
var world: Control
var blockers: Array[Vector3] = []
var chest_open := false
var chest: TextureRect
var prop_point := Vector2(690, 408)
var chest_point := Vector2(436, 515)
var map_info: Array

var walkable: PackedVector2Array
var exit_point: Vector2
var villagers: Array[Vector2] = []
var hero: Node2D
var velocity := Vector2.ZERO
var actors: Array[TextureRect] = []
var feet := Vector2(542, 600)
var destination := feet
var walking := false
var motion_time := 0.0
var lantern: ColorRect
var hint: Label
var speech: Label
var speech_frame: Panel
var speech_time := 0.0
var exit_label: Label
var echo_time := 9.0

func _ready() -> void:
	super()
	map_info = Maps.get(stage, ["village", "Aldeia costeira", "Trilha do farol", "lighthouse", ""])
	world = Control.new()
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locate(world, Rect2(0, 0, 1280, 720))
	world.scale = Vector2(1.065, 1.065)
	picture(map_info[0]).reparent(world)
	if stage == "village":
		walkable = PackedVector2Array([Vector2(312, 524), Vector2(598, 347), Vector2(949, 246), Vector2(1146, 276), Vector2(725, 633), Vector2(516, 686)])
		exit_point = Vector2(988, 273)
		villagers = [Vector2(577, 429), Vector2(814, 351)]
		for point in villagers:
			actors.append(spawn_actor(1, point, 70))
	else:
		walkable = PackedVector2Array([Vector2(309, 432), Vector2(582, 245), Vector2(916, 218), Vector2(1126, 312), Vector2(860, 517), Vector2(667, 667), Vector2(437, 587)])
		exit_point = Vector2(997, 268)
	blockers.assign([Vector3(629, 412, 25), Vector3(946, 418, 28)] if stage == "village" else [Vector3(764, 442, 27), Vector3(580, 322, 24)])
	if stage != "village":
		blockers.append(Vector3(chest_point.x, chest_point.y, 15))
	surface = WalkArea.new(walkable, blockers)
	feet = surface.clamp_point(feet)
	hero = PlayerActor.new()
	hero.surface = "step_lane" if stage == "village" else "step_stone"
	world.add_child(hero)
	hero.position = feet
	lantern = atmosphere(0 if stage == "village" else 1)
	lantern.z_index = 15
	GameState.cue("chain" if stage == "lighthouse" else "click")
	exit_label = hud_label("✦  " + map_info[2], Rect2(exit_point - Vector2(70, 42), Vector2(300, 29)), 19, GOLD)
	exit_label.reparent(world)
	if stage != "village":
		hud_label("✧  Inscrição", Rect2(prop_point - Vector2(30, 30), Vector2(154, 24)), 16, GOLD).reparent(world)
		chest = picture("chest", Rect2(chest_point - Vector2(31, 39), Vector2(62, 43)))
		chest.reparent(world)
		chest.z_index = int(chest_point.y / 60)
		hud_label("✧  Baú", Rect2(chest_point - Vector2(15, 55), Vector2(90, 24)), 16, GOLD).reparent(world)
	var banner := panel(Rect2(26, 25, 347, 70))
	banner.z_index = 20
	hud_label("PRÓLOGO  /  O FAROL ESQUECIDO", Rect2(43, 33, 325, 20), 14, GOLD)
	hud_label(map_info[1], Rect2(43, 52, 325, 36), 26)
	hint = hud_label("", Rect2(26, 662, 1228, 40), 20, IVORY, true)
	speech_frame = panel(Rect2(288, 538, 704, 110))
	speech_frame.z_index = 21
	speech = hud_label("", Rect2(318, 551, 644, 84), 21, IVORY, true)
	speech.z_index = 22
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_frame.hide()
	speech.hide()

func hud_label(copy: String, area: Rect2, points: int, tint := IVORY, centered := false) -> Label:
	var result := label(copy, area, points, tint, centered)
	result.z_index = 20
	return result

func spawn_actor(index: int, point: Vector2, height: float) -> TextureRect:
	var skin := Atlas.descent(0) if index == 0 else Atlas.character(index)
	var width := height * skin.get_width() / skin.get_height()
	var node := picture("", Rect2(point - Vector2(width * 0.5, height), Vector2(width, height)))
	node.texture = skin
	node.reparent(world)
	return node

func reset_actor(sprite: TextureRect, point: Vector2, bob := 0.0) -> void:
	sprite.position = point - Vector2(sprite.size.x * 0.5, sprite.size.y + bob)

func _process(delta: float) -> void:
	var direction := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	var running := 1.53 if Input.is_action_pressed("run") else 1.0
	var last := feet
	var has_input := direction.length_squared() > 0.01
	if has_input:
		navigation.clear()
		walking = false
		velocity = velocity.move_toward(direction * SPEED * running, ACCELERATION * delta)
		feet = collision_step(velocity * delta)
	elif walking:
		if not navigation.is_empty(): destination = navigation[0]
		var gap := feet.distance_to(destination)
		var desired := minf(SPEED, maxf(72.0, gap * 10.0))
		velocity = feet.direction_to(destination) * move_toward(velocity.length(), desired, ACCELERATION * delta)
		feet = collision_step(velocity.limit_length(gap / maxf(delta, 0.001)) * delta)
		if feet.distance_squared_to(destination) < 5.0 and not navigation.is_empty(): navigation.remove_at(0)
		walking = not navigation.is_empty() or (feet.distance_squared_to(destination) >= 5.0 and feet.distance_squared_to(last) > 0.0001)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, ACCELERATION * 1.9 * delta)
		feet = collision_step(velocity * delta)
	motion_time += delta
	var travel := feet - last
	hero.position = feet
	hero.tick(delta, travel, minf(SPEED * running, travel.length() / maxf(delta, 0.001)), has_input and running > 1.0)
	hero.z_index = clampi(int(feet.y / 60), 1, 13)
	for i in actors.size():
		actors[i].z_index = clampi(int(villagers[i].y / 60), 1, 13)
		reset_actor(actors[i], villagers[i], sin(motion_time * 2.0 + i))
	world.position = FollowCamera.follow(world.position, feet, delta)
	var light_position := world.get_transform() * (feet + Vector2(-16 if hero.solid_faces_left else 16, -32))
	lantern.material.set_shader_parameter("lantern", light_position / Vector2(1280, 720))
	var near_object := stage != "village" and (feet.distance_to(prop_point) < 58 or feet.distance_to(chest_point) < 58)
	hint.text = "[E / A]  " + map_info[2] if near_exit() else "[E / A]  Interagir" if near_object or nearest_villager() >= 0 else "WASD / Setas / Analógico · Andar     Shift / LB · Correr     E / A · Interagir"
	speech_time -= delta
	if speech_time <= 0:
		speech.hide()
		speech_frame.hide()
	if stage != "village":
		echo_time -= delta
		if echo_time <= 0:
			GameState.cue("chain")
			echo_time = 12.5

func collision_step(displacement: Vector2) -> Vector2:
	return surface.step(feet, displacement)

func near_exit() -> bool:
	return feet.distance_to(exit_point) < 64.0

func nearest_villager() -> int:
	for i in villagers.size():
		if feet.distance_to(villagers[i]) < 64:
			return i
	return -1

func interact() -> void:
	if near_exit():
		requested.emit(map_info[3])
		return
	var index := nearest_villager()
	if index >= 0:
		speech.text = [
			"Moradora — Volte para casa, Rávio. Os sinos tocam sozinhos quando alguém chega perto do farol.",
			"Vigia — A trilha começa depois da capela. Se a lanterna apagar, não siga a voz que chamar seu nome."
		][index]
		speech_time = 5.5
		speech_frame.show()
		speech.show()
		hero.reach(villagers[index] - feet)
		GameState.cue("voice")
	elif stage != "village":
		if feet.distance_to(prop_point) < 58:
			speech.text = map_info[4]
		elif feet.distance_to(chest_point) < 58:
			speech.text = "O baú está vazio." if chest_open else "Um tônico sob o forro. Pode ser útil na luta."
			if not chest_open:
				GameState.tonic_bonus = 1
			chest_open = true
			chest.modulate = Color("85828c")
		else:
			return
		speech_time = 5.5
		speech_frame.show()
		speech.show()
		var object_position := prop_point if feet.distance_to(prop_point) < 58 else chest_point
		hero.reach(object_position - feet)
		GameState.cue("click")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		requested.emit("title")
	elif event.is_action_pressed("interact") and not event.is_echo():
		interact()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		navigation = surface.route(feet, world.get_local_mouse_position())
		walking = not navigation.is_empty()
