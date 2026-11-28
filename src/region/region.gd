extends "res://src/stage.gd"

const Route := preload("res://src/region/route.gd")
const Layout := preload("res://src/region/layout.gd")
const Person := preload("res://src/region/person.gd")
const Walker := preload("res://src/region/walker.gd")
const MapView := preload("res://src/region/region_map.gd")

var previous_stage := ""
var world: Node3D
var hero: CharacterBody3D
var camera: Camera3D
var residents := {}
var companion: CharacterBody3D
var follower
var direction := Vector3(0, 0, -1)
var path := PackedVector2Array()
var camera_focus := Vector3.ZERO
var message: Label
var message_panel: Panel
var hint: Label
var markers := {}
var map_panel: Control
var message_timer := 0.0
var spoken_to := ""
var now := 0.0
var transition := false
var accepts_controls := true
var social_cooldown := 2.0
var village_preview := false

func _ready() -> void:
	super()
	world = Layout.new()
	add_child(world)
	village_preview = get_parent().village_preview
	world.build_stage(stage, previous_stage, village_preview)
	var index := Route.map_index(stage)
	if stage in Route.IDS: GameState.known_region = maxi(GameState.known_region, index)
	hero = spawn(world.arrival)
	var ears := AudioListener3D.new()
	hero.add_child(ears)
	ears.position.y = 1.1
	ears.make_current()
	for npc in world.residents:
		if npc.id == "companion" and GameState.companion_joined: continue
		var body := spawn(npc.point, npc.skin, npc.get("style", "ivo"))
		residents[npc.id] = {"actor": body, "brain": Walker.new(body, npc.stops), "info": npc, "inside": false, "door_delay": 0.0, "chat": 0.0}
	if GameState.companion_joined: add_companion(world.arrival + Vector2(1.35, 0.85))
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9.35 if stage == "inn" else 12.8 if stage == "village" else 10.3 if stage in Route.ROOMS else 13.6
	camera.far = 90.0
	camera.current = true
	add_child(camera)
	if world.diorama and RenderingServer.get_current_rendering_method() == "forward_plus":
		var optics := CameraAttributesPractical.new()
		optics.dof_blur_near_enabled = true
		optics.dof_blur_near_distance = 12.0
		optics.dof_blur_near_transition = 3.5
		optics.dof_blur_far_enabled = true
		optics.dof_blur_far_distance = 26.5
		optics.dof_blur_far_transition = 7.5
		optics.dof_blur_amount = 0.047
		camera.attributes = optics
	camera_focus = focus()
	update_camera(1.0)
	ambience()
	var haze := atmosphere(0)
	haze.material.set_shader_parameter("intensity", GameState.settings.effects / (340.0 if world.diorama else 170.0))
	var grade := shade(Color.WHITE)
	var filter := ShaderMaterial.new()
	filter.shader = preload("res://assets/region_grade.gdshader")
	filter.set_shader_parameter("strength", GameState.settings.effects / 100.0)
	filter.set_shader_parameter("room", stage in Route.ROOMS)
	filter.set_shader_parameter("diorama", world.diorama)
	grade.material = filter
	build_hud()
	if previous_stage == "woods_trial":
		say("Ivo — O caminho para a capela está livre. Vamos sair daqui antes que o bosque desperte de novo.")

func spawn(at: Vector2, variant := -1, role := "ravio") -> CharacterBody3D:
	var body := Person.new()
	body.diorama = world.diorama
	body.style_id = variant
	body.sprite_role = role
	body.step_key = "step_stone" if stage in Route.ROOMS or Route.map_index(stage) >= 3 else "step_lane"
	world.add_child(body)
	body.position = on_floor(at)
	return body

func add_companion(at: Vector2) -> void:
	companion = spawn(at, 0, "ivo")
	follower = Walker.new(companion, PackedVector2Array(), true)

func ambience() -> void:
	var ambience_track: AudioStream = GameState.sound.tracks.get("wind")
	if not ambience_track: return
	var sound := AudioStreamPlayer3D.new()
	sound.stream = ambience_track
	sound.bus = "Efeitos"
	sound.volume_db = -11.0 if stage == "village" else -18.0
	sound.unit_size = 10.0
	sound.max_distance = 32.0
	world.add_child(sound)
	sound.position = Vector3(-14, 1, 2) if stage == "village" else Vector3(0, 1, -4)
	sound.play()

func build_hud() -> void:
	var index := Route.ROOMS.find(stage)
	var place: String = Route.ROOM_NAMES[index] if index >= 0 else Route.NAMES[Route.map_index(stage)]
	if world.diorama:
		panel(Rect2(24, 21, 236, 43))
		label(place, Rect2(39, 24, 209, 36), 23)
		button("Mapa  [M]", Rect2(1125, 23, 130, 39), toggle_map)
	else:
		panel(Rect2(28, 24, 390, 70))
		label("PRÓLOGO   /   A TORRE ESQUECIDA", Rect2(46, 32, 357, 20), 14, GOLD)
		label(place, Rect2(46, 50, 357, 35), 25)
		button("Mapa regional  [M]", Rect2(1052, 31, 192, 42), toggle_map)
	hint = label("", Rect2(52, 656, 1176, 43), 20, IVORY, true)
	message_panel = panel(Rect2(220, 535, 840, 107))
	message = label("", Rect2(244, 549, 792, 78), 22, IVORY)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.hide()
	message_panel.hide()
	for entry in world.interactions:
		if not entry.stage.is_empty():
			var marker := label("◆  " + entry.name, Rect2(0, 0, 280, 28), 17, GOLD, true)
			markers[entry.id] = marker

func focus() -> Vector3:
	if stage in Route.ROOMS: return hero.position * 0.14 + Vector3(0, 0.83, -0.44)
	if stage == "village": return hero.position + Vector3(-1.40, 2.95, -3.73)
	return hero.position + Vector3(0, 0.65, -1.10)

func update_camera(weight: float) -> void:
	camera_focus = camera_focus.lerp(focus(), weight)
	camera.look_at_from_position(camera_focus + (Vector3(6.8, 7.7, 16.7) if stage == "village" else Vector3(5.6, 12, 13.0)), camera_focus)

func _physics_process(delta: float) -> void:
	if transition or get_parent().changing: return
	var right := horizontal(camera.global_basis.x)
	var up := horizontal(camera.global_basis.y)
	var map_open := is_instance_valid(map_panel)
	var input := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down") if accepts_controls and not map_open else Vector2.ZERO
	var desired := right * input.x - up * input.y
	if input.length_squared() > 0.01:
		path.clear()
	elif not path.is_empty() and not map_open:
		var player := ground(hero.position)
		while not path.is_empty() and player.distance_to(path[0]) < 0.27: path.remove_at(0)
		if not path.is_empty(): desired = flat(player.direction_to(path[0]))
	if hero.position.length_squared() < 10000 and desired.length_squared() > 0.1: direction = desired.normalized()
	var sprint := accepts_controls and Input.is_action_pressed("run") and not map_open
	hero.drive(desired, right, up, delta, sprint)
	follow_floor(hero, delta)
	for id in residents:
		var npc: Dictionary = residents[id]
		npc.door_delay = maxf(0.0, npc.door_delay - delta)
		npc.chat = maxf(0.0, npc.chat - delta)
		if npc.inside: continue
		var near := hero.position.distance_to(npc.actor.position) < 1.34
		var pause: bool = spoken_to == id or npc.chat > 0.0 or near
		var pace: Vector2 = npc.brain.next_direction(delta, world.nav, Vector2.ZERO, pause)
		if near and not pause_for_door(npc):
			npc.actor.look_toward(hero.position - npc.actor.position, right, up)
		npc.actor.drive(flat(pace), right, up, delta)
		follow_floor(npc.actor, delta)
		if not pause and npc.info.has("door") and npc.door_delay <= 0.0 and ground(npc.actor.position).distance_to(npc.info.threshold) < 0.45:
			routine_door(npc)
	if is_instance_valid(companion):
		var follow_distance := companion.position.distance_to(hero.position)
		var lead := ground(hero.position - direction * 1.84 + right * 0.35)
		var pace: Vector2 = follower.next_direction(delta, world.nav, lead, spoken_to == "companion" and follow_distance < 2.6)
		companion.drive(flat(pace), right, up, delta, follow_distance > 4.1 and sprint)
		follow_floor(companion, delta)
	update_camera(1.0 - exp(-5.0 * delta))
	if world.diorama: social_tick(delta)

func pause_for_door(npc: Dictionary) -> bool:
	return npc.inside or npc.door_delay > 16.0

func routine_door(npc: Dictionary) -> void:
	var door: Node3D = world.doors.get(npc.info.door)
	if not is_instance_valid(door): return
	npc.inside = true
	npc.door_delay = 22.0
	var actor: CharacterBody3D = npc.actor
	var outside := actor.position
	var entry := outside + Vector3(0, 0, -0.61)
	var open := create_tween()
	open.tween_property(door, "rotation:y", -1.04, 0.28)
	open.parallel().tween_method(door_walk.bind(actor, outside, entry), 0.0, 1.0, 0.43)
	await open.finished
	actor.hide()
	await create_tween().tween_property(door, "rotation:y", 0.0, 0.28).finished
	var rest := create_tween()
	rest.tween_interval(3.3)
	rest.tween_property(door, "rotation:y", -1.04, 0.25)
	await rest.finished
	actor.show()
	var exit := create_tween()
	exit.tween_method(door_walk.bind(actor, entry, outside), 0.0, 1.0, 0.49)
	exit.parallel().tween_property(door, "rotation:y", 0.0, 0.38)
	await exit.finished
	actor.velocity = Vector3.ZERO
	npc.inside = false

func door_walk(weight: float, actor: CharacterBody3D, start: Vector3, finish: Vector3) -> void:
	var next := start.lerp(finish, weight)
	actor.phase += actor.position.distance_to(next) / 1.2
	actor.position = next
	actor.gait = "walk"
	actor.moving = true
	actor.look_toward(finish - start, horizontal(camera.global_basis.x), horizontal(camera.global_basis.y))
	actor.draw_pose()

func social_tick(delta: float) -> void:
	if stage != "village": return
	social_cooldown -= delta
	if social_cooldown > 0.0: return
	social_cooldown = 2.2
	for pair in [["vendor", "worker", "Mais uma cesta, por favor."], ["fish", "mariner", "A maré baixou cedo."], ["priest", "companion", "As velas já estão acesas."]]:
		var first: Dictionary = residents.get(pair[0], {})
		var second: Dictionary = residents.get(pair[1], {})
		if first.is_empty() or second.is_empty() or first.inside or second.inside: continue
		var gap: Vector3 = second.actor.position - first.actor.position
		if gap.length() > 2.7 or hero.position.distance_to(first.actor.position) < 1.4: continue
		first.chat = 1.9
		second.chat = 1.9
		first.actor.look_toward(gap, horizontal(camera.global_basis.x), horizontal(camera.global_basis.y))
		second.actor.look_toward(-gap, horizontal(camera.global_basis.x), horizontal(camera.global_basis.y))
		ambient_chat(first.actor, pair[2])
		social_cooldown = 8.0
		return

func ambient_chat(actor: Node3D, words: String) -> void:
	var line := Label3D.new()
	line.text = words
	line.font_size = 35
	line.pixel_size = 0.0035
	line.modulate = Color("fff0d2")
	line.outline_size = 8
	line.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	actor.add_child(line)
	line.position.y = 1.74
	var pause := create_tween()
	pause.tween_interval(1.7)
	pause.tween_callback(line.queue_free)

func _process(delta: float) -> void:
	now += delta
	world.tick(now, GameState.settings.effects / 100.0)
	var nearest := nearest_interaction()
	hint.text = "[E / A]  " + nearest.name if not nearest.is_empty() else "WASD / Setas / Analógico · Andar     Shift / LB · Correr     M · Mapa"
	for entry in world.interactions:
		if not markers.has(entry.id): continue
		var marker: Label = markers[entry.id]
		var point := on_floor(entry.point) + Vector3.UP * 1.15
		marker.position = camera.unproject_position(point) - Vector2(140, 18)
		marker.visible = not is_instance_valid(map_panel) and marker.position.y > 90 and marker.position.y < 595 and hero.position.distance_to(point) < 8.8
	message_timer -= delta
	if message_timer <= 0 and message.visible:
		message.hide()
		message_panel.hide()
		spoken_to = ""

func nearest_interaction() -> Dictionary:
	var found := {}
	var reach := 1.56
	var here := ground(hero.position)
	for entry in world.interactions:
		var distance := here.distance_to(entry.point)
		if stage == "village" and distance < 0.54 and entry.id in Route.ROOMS:
			return entry
		if distance < reach:
			reach = distance
			found = entry
	for id in residents:
		var npc: Dictionary = residents[id]
		if npc.inside: continue
		var distance := here.distance_to(ground(npc.actor.position))
		if distance < reach:
			reach = distance
			found = npc.info
	if is_instance_valid(companion) and here.distance_to(ground(companion.position)) < reach:
		return {"id": "companion", "name": "Ivo", "text": "Ivo — Siga. Eu vou pelo outro lado das pedras."}
	return found

func interact() -> void:
	var entry := nearest_interaction()
	if not entry.is_empty(): activate(entry)

func activate(entry: Dictionary) -> void:
	if transition or get_parent().changing or is_instance_valid(map_panel): return
	path.clear()
	match entry.id:
		"companion":
			if not GameState.companion_joined:
				GameState.companion_joined = true
				var npc: Dictionary = residents[entry.id]
				companion = npc.actor
				follower = Walker.new(companion, PackedVector2Array(), true)
				residents.erase(entry.id)
				GameState.save_checkpoint("village")
			say(entry.text, "companion")
			return
		"road":
			if not entry.stage.is_empty() and not GameState.companion_joined:
				say("Antes da estrada, encontre Ivo junto ao poço da praça.")
				return
		"tonic":
			if not GameState.regional_tonic:
				GameState.tonic_bonus = maxi(1, GameState.tonic_bonus)
				GameState.regional_tonic = true
				GameState.save_checkpoint("village")
			else:
				say("O estojo está vazio.")
				return
	var next: String = entry.get("stage", "")
	if stage == "hanged_woods" and entry.id == "forward" and not GameState.woods_cleared:
		next = "woods_trial"
	if not next.is_empty():
		transition = true
		GameState.cue("click")
		if world.doors.has(entry.id):
			var door: Node3D = world.doors[entry.id]
			await create_tween().tween_property(door, "rotation:y", -0.98, 0.33).set_trans(Tween.TRANS_SINE).finished
		requested.emit(next)
	else:
		say(entry.text, entry.id)

func say(copy: String, listener := "") -> void:
	message.text = copy
	message.show()
	message_panel.show()
	message_timer = 5.0
	spoken_to = listener
	GameState.cue("voice")

func toggle_map() -> void:
	if transition: return
	if is_instance_valid(map_panel):
		map_panel.hide()
		map_panel.queue_free()
		map_panel = null
		return
	map_panel = panel(Rect2(301, 86, 678, 552))
	map_panel.z_index = 25
	map_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var heading := label("COSTA DAS VIGÍLIAS", Rect2(327, 102, 618, 38), 29, GOLD)
	heading.reparent(map_panel)
	var map := MapView.new()
	map.current = Route.map_index(stage)
	map.known = maxi(GameState.known_region, map.current)
	map.serif = serif
	locate(map, Rect2(310, 132, 640, 522))
	map.reparent(map_panel)
	button("Fechar", Rect2(830, 579, 123, 38), toggle_map).reparent(map_panel)

func _input(_event: InputEvent) -> void:
	if not accepts_controls or transition or get_parent().changing:
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not accepts_controls: return
	if event.is_action_pressed("region_map") and not event.is_echo():
		toggle_map()
	elif event.is_action_pressed("ui_cancel"):
		if is_instance_valid(map_panel): toggle_map()
		elif village_preview and not transition: get_tree().quit()
		elif not transition: requested.emit("title")
	elif event.is_action_pressed("interact") and not event.is_echo():
		interact()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not is_instance_valid(map_panel):
		var ray := camera.project_ray_origin(get_viewport().get_mouse_position())
		var into := camera.project_ray_normal(get_viewport().get_mouse_position())
		var intersection = Plane(Vector3.UP).intersects_ray(ray, into)
		if intersection is Vector3:
			var height: float = world.height_at(stage, ground(intersection))
			var floor_hit = Plane(Vector3.UP, height).intersects_ray(ray, into)
			if floor_hit is Vector3: path = world.nav.path(ground(hero.position), ground(floor_hit))

func follow_floor(actor: CharacterBody3D, delta: float) -> void:
	if stage == "village":
		actor.position.y = move_toward(actor.position.y, world.height_at(stage, ground(actor.position)), delta * 5.0)

func on_floor(point: Vector2) -> Vector3:
	return Vector3(point.x, world.height_at(stage, point), point.y)

func ground(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

func flat(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)

func horizontal(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z).normalized()
