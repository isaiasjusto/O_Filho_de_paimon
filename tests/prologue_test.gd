extends SceneTree

var game: Control
var profile: Node
var failed := false
var capture := false
const Rules := preload("res://src/tactical/rules.gd")
const Brain := preload("res://src/tactical/enemy_brain.gd")

func _initialize() -> void:
	create_timer(180.0, true, false, true).timeout.connect(func(): quit(1))
	run.call_deferred()

func expect(condition: bool, detail: String) -> void:
	if not condition:
		failed = true
		printerr("FALHOU — " + detail)

func find_button(parent: Node, caption: String) -> Button:
	for child in parent.get_children():
		if child is Button and child.text.contains(caption):
			return child
		var nested := find_button(child, caption)
		if nested: return nested
	return null

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func stage_is(target: String) -> bool:
	for i in 600:
		if not game.changing and game.stage == target:
			return true
		await process_frame
	expect(false, "transição para " + target)
	return false

func screenshot(name: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	expect(frame.save_png("res://docs/screenshots/%s.png" % name) == OK, "captura " + name)

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-profile"):
		printerr("Execute com -- --test-profile.")
		quit(2)
		return
	capture = OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless"
	Engine.time_scale = 2.0 if capture else 5.0
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/screenshots"))
	profile = root.get_node("GameState")
	profile.checkpoint = ""
	profile.update_setting("speed", 3)
	profile.update_setting("effects", 65)
	profile.update_setting("fps", 1)
	profile.update_setting("auto", 0)
	profile.update_setting("display", 0)
	profile.update_setting("resolution", 1)
	game = load("res://main.tscn").instantiate()
	verify_tactics()
	root.add_child(game)
	await process_frame
	expect(find_button(game.active, "Continuar").disabled, "Continuar desativado sem salvamento")
	expect(root.gui_get_focus_owner() == find_button(game.active, "Novo Jogo"), "foco inicial")
	await screenshot("01-menu")
	await key(KEY_DOWN)
	expect(root.gui_get_focus_owner() == find_button(game.active, "Configurações"), "navegação pelo teclado")
	await key(KEY_ENTER)
	if find_button(game.active, "Voltar") == null:
		expect(false, "menu de configurações")
		quit(1)
		return
	await screenshot("02-configuracoes")
	var slider: HSlider
	for child in game.active.get_children():
		if child is HSlider:
			slider = child
			break
	slider.value = 61
	profile.settings.master = 10
	profile.load_profile()
	expect(profile.settings.master == 61, "configuração restaurada do disco")
	find_button(game.active, "Voltar").pressed.emit()
	await key(KEY_ENTER)
	if not await stage_is("intro"): quit(1); return
	expect(game.active.lines.size() == 11, "dez passagens e cartela do prólogo")
	await screenshot("03-introducao")
	for i in 11: await key(KEY_ENTER)
	if not await stage_is("village"): quit(1); return
	var field: Control = game.active
	await screenshot("04-aldeia")
	field.hero.position = field.residents["companion"].actor.position + Vector3(0, 0, 0.48)
	await key(KEY_E)
	expect(field.message.visible and profile.companion_joined, "Ivo acompanha a viagem")
	var route_ids := ["pilgrim_road", "hanged_woods", "woods_trial", "chapel_ruins", "gorge", "tower_gate", "lighthouse"]
	for destination in route_ids:
		field = game.active
		if game.stage == "woods_trial":
			await play_battle(field)
			var exit_battle := find_button(field, "Prosseguir")
			if not exit_battle: quit(1); return
			exit_battle.pressed.emit()
		else:
			var trigger_id := "road" if game.stage == "village" else "forward"
			for candidate in field.world.interactions:
				if candidate.id == trigger_id:
					field.hero.position = field.flat(candidate.point)
					await key(KEY_E)
					break
		if not await stage_is(destination): quit(1); return
	if not await stage_is("lighthouse"): quit(1); return
	await screenshot("05-farol")
	for trip in [["lighthouse", "corridors"], ["corridors", "crawl"], ["crypt", "watch"], ["prison", "bind"], ["threshold", "seal_fight"]]:
		if not await stage_is(trip[0]): quit(1); return
		field = game.active
		field.feet = field.chest_point
		await key(KEY_E)
		expect(field.chest_open, "baú interativo")
		field.feet = field.exit_point
		await key(KEY_E)
		if not await stage_is(trip[1]): quit(1); return
		if trip[1] == "corridors": continue
		var battle: Control = game.active
		expect(battle.board.living(true).size() == 1, "Rávio luta sozinho antes da libertação")
		var ravio: Dictionary = battle.board.living(true)[0]
		battle.select_unit(ravio)
		expect(not battle.board.available(ravio, "shift"), "Rávio não pode usar Convergência")
		if trip[1] == "crawl":
			battle.use_cell(Vector2i(2, 4))
			expect(battle.board.position(ravio) == Vector2i(2, 4), "prévia de destino")
			battle.undo()
			expect(battle.board.orders.is_empty() and battle.board.position(ravio) == Vector2i(1, 4), "cancelamento restaura posição")
			battle.use_cell(Vector2i(2, 4))
			battle.pick_mode("thrust")
			battle.use_cell(Vector2i(4, 4))
			expect(battle.board.orders.size() == 2, "planejamento de movimento e estocada")
			await screenshot("07-fila-tatica")
			await battle.execute()
			expect(ravio.cell == Vector2i(2, 4) and ravio.moved and ravio.acted, "movimento animado e ataque no mesmo turno")
			await battle.end_turn()
			expect(battle.board.round_number == 2, "turno inimigo e reinício das ações")
		if trip[1] == "seal_fight":
			await screenshot("08-eco-do-selo")
		await play_battle(battle)
		expect(battle.finished and battle.board.living(false).is_empty(), "vitória jogável em " + trip[1])
		var next := find_button(battle, "Prosseguir")
		if not next: quit(1); return
		next.pressed.emit()
	if not await stage_is("chamber"): quit(1); return
	var story: Control = game.active
	expect(story.lines.size() == 14, "diálogo completo")
	await key(KEY_ENTER)
	expect(story.speaker.text == "FILHO DE PAIMON", "retrato e nome do interlocutor")
	await screenshot("06-camara")
	find_button(story, "Histórico").pressed.emit()
	expect(story.history != null and story.history_entries.size() == 2, "histórico de falas lidas")
	await key(KEY_ESCAPE)
	expect(story.history == null, "fechamento do histórico pelo teclado")
	find_button(story, "Auto").pressed.emit()
	expect(story.auto, "avanço automático alternável")
	find_button(story, "Auto").pressed.emit()
	for i in 13: await key(KEY_ENTER)
	expect(story.releasing, "libertação disparada após a última fala")
	if not await stage_is("combat"): quit(1); return
	var fight: Control = game.active
	expect(fight.board.living(true).size() == 2, "dois aliados depois da libertação")
	var allies: Array = fight.board.living(true)
	fight.select_unit(allies[0])
	fight.use_cell(Vector2i(2, 4))
	fight.select_unit(allies[1])
	fight.plan("shift")
	expect(fight.board.orders.size() == 2, "planejamento de dois aliados")
	await fight.execute()
	expect(allies[1].shift == 3, "manifestação após libertação")
	await screenshot("09-manifestacao")
	await play_battle(fight)
	expect(fight.finished and fight.board.living(false).is_empty(), "vitória na última vigília")
	var next := find_button(fight, "Prosseguir")
	if not next: quit(1); return
	next.pressed.emit()
	if not await stage_is("epilogue"): quit(1); return
	await screenshot("10-epilogo")
	find_button(game.active, "Voltar ao menu").pressed.emit()
	if not await stage_is("title"): quit(1); return
	profile.checkpoint = ""
	profile.load_profile()
	expect(profile.checkpoint == "epilogue", "checkpoint restaurado do disco")
	game.active.show_menu()
	expect(not find_button(game.active, "Continuar").disabled, "Continuar habilitado")
	find_button(game.active, "Continuar").pressed.emit()
	if not await stage_is("epilogue"): quit(1); return
	game.open_stage("crawl")
	if not await stage_is("crawl"): quit(1); return
	var defeat: Control = game.active
	defeat.board.living(true)[0].hp = 0
	expect(defeat.resolve_battle() and find_button(defeat, "Tentar novamente") != null, "derrota e opção de repetir")
	find_button(defeat, "Tentar novamente").pressed.emit()
	if not await stage_is("crawl"): quit(1); return
	expect(game.active.board.living(true)[0].hp > 0, "reinício limpo após derrota")
	if not failed:
		print("PROLOGUE_OK")
	quit(1 if failed else 0)

func play_battle(battle: Control) -> void:
	var board = battle.board
	battle.rng.seed = 194
	for turn in 24:
		if battle.finished: return
		for actor in board.living(true):
			if actor.acted: continue
			battle.select_unit(actor)
			var best_score := -999.0
			var best_cell: Vector2i = actor.cell
			var best_skill := "guard"
			var best_enemy := {}
			var routes: Dictionary = board.paths(actor)
			if actor.moved: routes = {actor.cell: []}
			for cell in routes:
				var risk := 0.0
				for enemy in board.living(false):
					if enemy.charge != Rules.NONE and board.distance(cell, enemy.charge) <= 1:
						risk += 25.0
				for enemy in board.living(false):
					var distance: int = board.distance(cell, enemy.cell)
					var weight: float = -distance * 2.0 - risk - routes[cell].size() * 0.08
					if weight > best_score:
						best_score = weight
						best_cell = cell
						best_skill = "guard"
						best_enemy = {}
					for skill in ["cut", "thrust", "lamp", "abyss"]:
						if not board.available(actor, skill) or distance > Rules.SKILLS[skill][1]: continue
						if absi(board.elevation(cell) - board.elevation(enemy.cell)) > (1 if skill == "cut" else 2): continue
						var damage: Dictionary = board.forecast(actor, enemy, skill)
						var value: float = 14.0 + minf(enemy.hp, damage.damage) + (7.0 if damage.damage >= enemy.hp else 0.0) - Rules.SKILLS[skill][2] * 0.35 - risk
						if value > best_score:
							best_score = value
							best_cell = cell
							best_skill = skill
							best_enemy = enemy
			if best_cell != actor.cell: board.queue_move(actor, best_cell)
			if actor.hp <= 13 and board.available(actor, "altar"):
				board.queue_action(actor, "altar")
			elif actor.hp <= 12 and board.available(actor, "item"):
				board.queue_action(actor, "item")
			elif best_skill == "guard" and actor.ep <= actor.max_ep - 4:
				board.queue_action(actor, "resolve")
			else:
				board.queue_action(actor, best_skill, best_enemy)
		await battle.end_turn()

func verify_tactics() -> void:
	var rules := Rules.new()
	rules.setup(["watcher", "binder"], "watch")
	var ravio: Dictionary = rules.living(true)[0]
	var watcher: Dictionary = rules.living(false)[0]
	var binder: Dictionary = rules.living(false)[1]
	expect(rules.forecast(ravio, watcher, "lamp").affinity < 0, "Vigia resiste à luz")
	expect(rules.forecast(ravio, binder, "lamp").affinity > 0, "luz favorecida contra Farsa")
	for cell in rules.paths(ravio):
		expect(cell not in rules.obstacles, "caminho não ocupa obstáculo")
	var boss_rules := Rules.new()
	boss_rules.setup(["boss"], "seal_fight")
	var boss: Dictionary = boss_rules.living(false)[0]
	var target: Dictionary = boss_rules.living(true)[0]
	target.cell = Vector2i(4, 3)
	boss_rules.round_number = 2
	var warning := Brain.choose(boss_rules, boss)
	expect(warning.type == "charge", "Eco prepara golpe telegrafado")
	boss.charge = warning.cell
	expect(Brain.choose(boss_rules, boss).type == "burst", "Eco resolve o golpe marcado")
