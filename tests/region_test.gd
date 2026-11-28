extends SceneTree

const Route := preload("res://src/region/route.gd")
var game: Control
var profile: Node
var failure := false
var capture := false
var recording := ""

func _initialize() -> void:
	create_timer(120.0, true, false, true).timeout.connect(func(): quit(1))
	run.call_deferred()

func check(condition: bool, detail: String) -> void:
	if condition: return
	failure = true
	printerr("FALHOU — " + detail)

func stage_is(expected: String) -> bool:
	for i in 420:
		if game.stage == expected and not game.changing: return true
		await process_frame
	check(false, "transição para %s (cena %s, trocando %s, companheiro %s)" % [expected, game.stage, game.changing, profile.companion_joined])
	if game.active and "transition" in game.active:
		print("Estado da região: ", game.active.transition, "; mapa: ", is_instance_valid(game.active.map_panel))
	return false

func shot(name: String) -> void:
	if not capture: return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png("res://docs/screenshots/%s.png" % name) == OK, "captura " + name)

func entry(field: Control, key: String) -> Dictionary:
	for item in field.world.interactions:
		if item.id == key: return item
	return {}

func use(field: Control, key: String) -> void:
	var item := entry(field, key)
	if item.is_empty():
		check(false, "interação " + key)
		return
	field.hero.position = field.flat(item.point)
	field.hero.velocity = Vector3.ZERO
	var nearest: Dictionary = field.nearest_interaction()
	check(nearest.get("id", "") == key, "alcance da interação " + key)
	field.activate(item)

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-profile"):
		quit(2)
		return
	capture = OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless"
	var arguments := OS.get_cmdline_user_args()
	if arguments.has("--video"): recording = "exploration"
	if arguments.has("--gaits"): recording = "gaits"
	if arguments.has("--residents"): recording = "residents"
	if arguments.has("--unity-walk"): recording = "unity_walk"
	if arguments.has("--round-trip"): recording = "round_trip"
	profile = root.get_node("GameState")
	profile.reset_journey()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.village_preview: game.open_stage("village")
	if not await stage_is("village"): quit(1); return
	var field: Control = game.active
	field.accepts_controls = false
	if recording != "":
		match recording:
			"exploration": await demo_walk(field)
			"gaits": await demo_gaits(field)
			"residents": await demo_residents(field)
			"unity_walk": await demo_unity(field)
			"round_trip": await demo_round_trip(field)
		game.queue_free()
		await process_frame
		await profile.sound.drain()
		quit(1 if failure else 0)
		return
	print("REGION_RENDERER ", RenderingServer.get_current_rendering_method())
	await shot("aldeia-unificada-rua")
	for id in ["companion", "fish", "priest", "vendor", "worker", "mariner"]:
		var actor: CharacterBody3D = field.residents[id].actor
		check(actor.sculpted and actor.sprite.sprite_frames.get_frame_count("walk_3") == 12, "atlas direcional de " + id)
	var npc: CharacterBody3D = field.residents["fish"].actor
	var first_position := npc.position
	var flame: OmniLight3D = field.world.fire[0]
	var fire_level := flame.light_energy
	await create_timer(1.20).timeout
	check(first_position.distance_to(npc.position) > 0.12, "pescador passeia sem o jogador")
	check(absf(fire_level - flame.light_energy) > 0.001, "luz ambiente varia em repouso")
	var hero: CharacterBody3D = field.hero
	var route: PackedVector2Array = field.world.nav.path(Vector2(0.6, 3.65), Vector2(0.6, 0.1))
	check(route.size() > 2 and not field.world.nav.clear(Vector2(0.6, 2)), "rota contorna o poço")
	for pos in route: check(field.world.nav.clear(pos), "ponto de rota livre")
	hero.position = Vector3(0.6, 0, 3.65)
	field.path = route
	await create_timer(3.45).timeout
	check(hero.position.distance_to(Vector3(0.6, 0, 0.1)) < 0.40, "Rávio caminha até a meta contornando o poço: %s / %s" % [hero.position, field.path])
	check(hero.steps >= 3, "passos sincronizados com a distância percorrida")
	var blocked: CharacterBody3D = field.hero
	blocked.position = Vector3(0.6, 0, 3.45)
	await physics_frame
	field.path.clear()
	field.accepts_controls = true
	Input.action_press("walk_up")
	await create_timer(0.44).timeout
	Input.action_release("walk_up")
	field.accepts_controls = false
	check(blocked.get_slide_collision_count() > 0 or blocked.position.z > 2.87, "poço bloqueia passagem direta")

	var ivo: CharacterBody3D = field.residents["companion"].actor
	hero.position = ivo.position + Vector3(0, 0, 0.55)
	field.interact()
	check(profile.companion_joined and field.companion == ivo, "Ivo se junta ao grupo após conversa")
	field.spoken_to = ""
	var old_ivo := ivo.position
	hero.position = Vector3(-4.3, 0, 4.45)
	await create_timer(2.40).timeout
	check(ivo.position.distance_to(old_ivo) > 1.25 and ivo.position.distance_to(hero.position) < old_ivo.distance_to(hero.position), "Ivo encontra caminho independente")
	field.toggle_map()
	check(is_instance_valid(field.map_panel), "mapa abre")
	field.toggle_map()
	await walk_to(field, Vector2(4.2, -2.43))
	await create_timer(.20).timeout
	check(field.hero.position.y > .13, "degraus da igreja elevam Rávio")
	for room in ["smithy", "church"]:
		use(field, room)
		check(not field.transition and field.message.text.contains("trancada"), "porta sinaliza bloqueio de " + room)
		game.open_stage(room)
		check(game.stage == "village" and not game.changing, "interior antigo indisponível por chamada direta")
	use(field, "tonic")
	check(profile.regional_tonic and profile.tonic_bonus == 1, "estojo disponível no exterior")
	use(field, "inn")
	if not await stage_is("inn"): quit(1); return
	field = game.active
	field.accepts_controls = false
	check(field.world.diorama and field.hero.sculpted, "interior e Rávio usam o padrão HD-2D")
	check(is_instance_valid(field.companion) and field.companion.sculpted, "Ivo acompanha no mesmo estilo")
	check(field.residents.host.actor.sculpted, "atlas direcional do estalajadeiro")
	await shot("aldeia-unificada-taverna")
	use(field, "outside")
	if not await stage_is("village"): quit(1); return
	field = game.active
	field.accepts_controls = false
	check(field.world.diorama and field.hero.sculpted, "retorno ao exterior HD-2D")
	check(field.hero.position.distance_to(field.flat(entry(field, "inn").point)) < 1.25, "saída devolve à porta da taverna")
	use(field, "road")
	if game.village_preview:
		check(not field.transition and field.message.text.contains("demonstração"), "estrada bloqueada na demonstração")
		game.open_stage("pilgrim_road")
		check(game.stage == "village" and not game.changing, "demonstração não carrega rota antiga")
	else:
		if not await stage_is("pilgrim_road"): quit(1); return
		field = game.active
		use(field, "forward")
		if not await stage_is("hanged_woods"): quit(1); return
		field = game.active
		use(field, "forward")
		if not await stage_is("woods_trial"): quit(1); return
		check(profile.known_region == 2 and profile.checkpoint == "woods_trial", "rota e encontro salvos")
	if not failure: print("REGION_OK")
	game.queue_free()
	await process_frame
	await profile.sound.drain()
	quit(1 if failure else 0)

func walk_to(field: Control, point: Vector2) -> void:
	field.path = field.world.nav.path(field.ground(field.hero.position), point)
	for i in 500:
		if field.ground(field.hero.position).distance_to(point) < .31:
			return
		await physics_frame
	check(false, "caminhada até " + str(point))

func demo_unity(field: Control) -> void:
	check(game.village_preview, "gravação com as regras de acesso da demonstração")
	await create_timer(2.5).timeout
	for id in ["church", "smithy"]:
		var point: Vector2 = entry(field, id).point
		await walk_to(field, point + Vector2(0, .13))
		field.interact()
		check(field.message.text.contains("trancada") and game.stage == "village", "vídeo: " + id + " fechada")
		await create_timer(3.0).timeout
	await walk_to(field, Vector2(-6.43, 2.02))
	await create_timer(2.5).timeout
	if not failure: print("REGION_UNITY_WALK_OK")

func demo_round_trip(field: Control) -> void:
	check(game.village_preview, "gravação pelo fluxo da demonstração")
	await create_timer(1.2).timeout
	var entrance: Vector2 = entry(field, "inn").point
	await walk_to(field, entrance + Vector2(0, .43))
	field.interact()
	if not await stage_is("inn"): return
	field = game.active
	check(field.world.diorama and field.hero.sculpted, "vídeo: interior HD-2D")
	await walk_to(field, Vector2(1.40, .04))
	await create_timer(2.3).timeout
	await shot("aldeia-unificada-taverna")
	await walk_to(field, entry(field, "outside").point)
	field.interact()
	if not await stage_is("village"): return
	field = game.active
	check(field.world.diorama and field.hero.sculpted, "vídeo: retorno HD-2D")
	await walk_to(field, Vector2(-5.70, 1.87))
	await create_timer(2.3).timeout
	if not failure: print("REGION_ROUND_TRIP_OK")

func demo_walk(field: Control) -> void:
	await create_timer(3.5).timeout
	var hero: CharacterBody3D = field.hero
	var actor: CharacterBody3D = field.residents["companion"].actor
	field.path = field.world.nav.path(field.ground(hero.position), field.ground(actor.position))
	for i in 131:
		if hero.position.distance_to(actor.position) < 1.52: break
		if i % 15 == 0: field.path = field.world.nav.path(field.ground(hero.position), field.ground(actor.position))
		await physics_frame
	field.interact()
	check(profile.companion_joined, "vídeo: Ivo recrutado caminhando")
	await create_timer(3.6).timeout
	for target in [Vector2(-4.40, 2.0), Vector2(-13.14, 2.5), Vector2(-10.15, 1.25), Vector2(-8.38, -0.58)]:
		field.path = field.world.nav.path(field.ground(hero.position), target)
		for i in 330:
			if field.ground(hero.position).distance_to(target) < 0.32: break
			await physics_frame
		if target.x < -13.0:
			await create_timer(3.4).timeout
			check(hero.position.y < -0.5, "vídeo: desnível do cais")
			await shot("aldeia-rework-cais")
	await create_timer(0.55).timeout
	field.interact()
	if await stage_is("inn"):
		field = game.active
		await create_timer(2.4).timeout
		field.path = field.world.nav.path(field.ground(field.hero.position), Vector2(1.5, -1.42))
		await create_timer(4.0).timeout
		await shot("aldeia-rework-taverna")
		await create_timer(7.0).timeout
	if not failure: print("REGION_VIDEO_OK")

func demo_gaits(field: Control) -> void:
	field.accepts_controls = true
	var hero: CharacterBody3D = field.hero
	hero.position = Vector3(-1.9, 0, 5.6)
	await create_timer(2.0).timeout
	field.path = field.world.nav.path(field.ground(hero.position), Vector2(4.2, 4.75))
	await create_timer(1.25).timeout
	check(hero.gait == "walk" and hero.moving, "gravação: caminhada em uso")
	await create_timer(2.35).timeout
	field.path = field.world.nav.path(field.ground(hero.position), Vector2(-7.2, 4.22))
	Input.action_press("run")
	await create_timer(1.35).timeout
	check(hero.gait == "run" and hero.moving, "gravação: corrida em uso")
	await create_timer(1.38).timeout
	Input.action_release("run")
	await create_timer(2.5).timeout
	if not failure: print("REGION_GAITS_OK")

func demo_residents(field: Control) -> void:
	field.hero.position = Vector3(6.10, 0, 6.32)
	var actors := {}
	for id in ["fish", "priest", "vendor", "worker", "mariner"]:
		var actor: CharacterBody3D = field.residents[id].actor
		actors[id] = {"actor": actor, "distance": actor.travelled}
	var initial: Vector3 = field.hero.position
	var door_seen := false
	var chat_seen := false
	for i in 44:
		await create_timer(.56).timeout
		door_seen = door_seen or field.residents.mariner.inside or field.residents.priest.inside
		chat_seen = chat_seen or field.residents.vendor.chat > .05 or field.residents.worker.chat > .05
	for id in actors:
		var npc: Dictionary = actors[id]
		check(npc.actor.travelled - npc.distance > .8, "atividade autônoma de " + id)
	check(door_seen, "morador entrou em construção")
	check(chat_seen, "conversa na banca do mercado")
	check(field.hero.position.is_equal_approx(initial), "Rávio parado durante as rotinas")
	if not failure: print("REGION_RESIDENTS_OK")
