extends SceneTree

const Cut := preload("res://src/opening/cut_list.gd")
var game: Control
var profile: Node
var capture := false
var failed := false

func _initialize() -> void:
	create_timer(135.0, true, false, true).timeout.connect(func(): quit(1))
	run.call_deferred()

func expect(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr("FALHOU: " + message)

func stage_is(name: String) -> bool:
	for i in 360:
		if not game.changing and game.stage == name: return true
		await process_frame
	expect(false, "esperava a cena " + name)
	return false

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func screenshot(path: String) -> void:
	if not capture: return
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png("res://docs/screenshots/" + path + ".png") == OK, path)

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-profile"):
		quit(2)
		return
	capture = OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless"
	var full := OS.get_cmdline_user_args().has("--full")
	profile = root.get_node("GameState")
	profile.save_checkpoint("village")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var action: Button
	for button in game.active.menu_buttons:
		if button.text.contains("Assistir abertura"): action = button
	expect(action != null, "opção de abertura no menu")
	if not action:
		quit(1)
		return
	action.pressed.emit()
	# Pular durante a parte final do fade de entrada deve retornar ao menu.
	while game.stage != "opening": await process_frame
	game.active.finish()
	if not await stage_is("title"): quit(1); return
	expect(profile.checkpoint == "village", "pular não altera o salvamento")
	game.open_stage("opening")
	if not await stage_is("opening"): quit(1); return
	var sequence: Control = game.active
	await process_frame
	var track: AudioStream = sequence.playback.stream
	expect(track != null and absf(track.get_length() - Cut.DURATION) < 0.04, "trilha e montagem de 80 segundos")
	for i in Cut.SHOTS.size():
		var start: float = 0.0 if i == 0 else Cut.SHOTS[i - 1].until
		var target := start + (7.20 if i == 4 else 6.20 if i == 5 else 4.0)
		if full:
			while is_instance_valid(sequence) and sequence.elapsed < target: await process_frame
		else:
			sequence.elapsed = target
			sequence.render_at(target)
		expect(sequence.current == i and sequence.backdrop.texture != null, "plano %d tem arte carregada" % i)
		if i in [0, 1, 2, 4, 5, 7]:
			await screenshot("abertura-%02d" % (i + 1))
	if full:
		while game.stage == "opening" and not game.changing: await process_frame
	else:
		sequence.elapsed = Cut.DURATION - 0.03
	if not await stage_is("title"): quit(1); return
	expect(profile.checkpoint == "village", "término não altera o salvamento")
	game.open_stage("opening")
	if not await stage_is("opening"): quit(1); return
	await key(KEY_ESCAPE)
	if not await stage_is("title"): quit(1); return
	expect(profile.checkpoint == "village", "reprise e atalho preservam o salvamento")
	game.open_stage("village")
	if not await stage_is("village"): quit(1); return
	var field: Control = game.active
	var actor: Node2D = field.hero
	expect(actor.sprite.sprite_frames.get_frame_count(&"walk_front") == 4, "quatro poses de caminhada")
	expect(actor.sprite.sprite_frames.get_frame_count(&"run_back") == 4, "quatro poses de corrida posterior")
	expect(actor.sprite.sprite_frames.get_frame_count(&"touch_front") == 2, "duas poses de interação")
	Input.action_press("walk_up")
	await create_timer(0.36).timeout
	expect(actor.sprite.animation == &"walk_back", "caminhada para o fundo do cenário")
	Input.action_press("run")
	await create_timer(0.16).timeout
	expect(actor.sprite.animation == &"run_back", "mudança para corrida")
	await screenshot("movimento-corrida")
	Input.action_release("walk_up")
	Input.action_release("run")
	await create_timer(0.29).timeout
	expect(actor.sprite.animation == &"idle_back", "desaceleração e repouso orientado")
	field.feet = field.villagers[0] + Vector2(0, 20)
	field.interact()
	await create_timer(0.10).timeout
	expect(actor.sprite.animation == &"touch_back", "reação de interação ilustrada")
	if not failed: print("OPENING_AND_WALK_OK")
	game.queue_free()
	await process_frame
	await profile.sound.drain()
	quit(1 if failed else 0)
