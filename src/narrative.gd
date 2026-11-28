extends "res://src/stage.gd"

const ScriptText := preload("res://src/prologue_text.gd")
const Atlas := preload("res://src/core/art_atlas.gd")
const SPEAKERS := ["MENINO", "FILHO DE PAIMON"]

var lines: Array
var index := 0
var line: Label
var speaker: Label
var portrait: TextureRect
var auto_button: Button
var history: Control
var history_entries := PackedStringArray()
var background: TextureRect
var overlay: ColorRect
var dialogues: Array[Control] = []
var auto := false
var held := 0.0
var reveal: Tween
var releasing := false
var intro := false
var chapter_card: ColorRect

func _ready() -> void:
	super()
	intro = stage == "intro"
	auto = intro or bool(GameState.settings.auto)
	lines = ScriptText.INTRO if intro else ScriptText.CHAMBER
	background = picture(stage, Rect2(-13, -8, 1306, 736))
	overlay = atmosphere(0)
	overlay.material.set_shader_parameter("lantern", Vector2(0.35, 0.56))
	if intro:
		chapter_card = shade(Color("080709bf"))
		label("O FILHO DE PAIMON", Rect2(40, 41, 1200, 30), 17, GOLD, true)
		line = label("", Rect2(202, 390, 876, 155), 33, IVORY, true)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button("Pular", Rect2(1132, 32, 110, 36), show_chapter)
		button("Avançar  ›", Rect2(1090, 638, 150, 42), advance)
	else:
		setup_dialogue()
	show_line()

func setup_dialogue() -> void:
	panel(Rect2(24, 24, 348, 64))
	label("A TORRE ESQUECIDA", Rect2(43, 31, 300, 27), 21, GOLD)
	label("Ruínas subterrâneas  /  Câmara selada", Rect2(43, 55, 300, 21), 14, MUTE)
	dialogues.append(button("Pular", Rect2(914, 27, 100, 38), begin_release))
	auto_button = button("", Rect2(1023, 27, 105, 38), toggle_auto)
	dialogues.append(auto_button)
	dialogues.append(button("Histórico", Rect2(1137, 27, 116, 38), show_history))
	dialogues.append(panel(Rect2(158, 537, 1096, 156)))
	var filigree := picture("", Rect2(158, 537, 1096, 156))
	filigree.texture = preload("res://assets/art/filigree.svg")
	filigree.stretch_mode = TextureRect.STRETCH_SCALE
	dialogues.append(filigree)
	dialogues.append(panel(Rect2(26, 497, 183, 198)))
	portrait = picture("", Rect2(31, 502, 173, 188))
	dialogues.append(portrait)
	dialogues.append(panel(Rect2(207, 513, 341, 42)))
	speaker = label("", Rect2(225, 517, 300, 34), 22, GOLD)
	dialogues.append(speaker)
	line = label("", Rect2(231, 563, 949, 77), 28)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogues.append(line)
	dialogues.append(button("Avançar  ›", Rect2(1096, 645, 137, 34), advance))
	refresh_auto()

func show_line() -> void:
	if reveal and reveal.is_valid():
		reveal.kill()
	held = 0.0
	if intro:
		line.text = lines[index]
		if index == lines.size() - 1:
			chapter_card.color = Color("080709f2")
			line.position.y = 267
			line.add_theme_color_override("font_color", GOLD)
	else:
		var row: Array = lines[index]
		speaker.text = SPEAKERS[row[0]]
		portrait.texture = Atlas.portrait(row[0])
		line.text = row[1]
		history_entries.append(speaker.text + "\n" + line.text)
		GameState.cue("voice")
	var speed: float = [22.0, 42.0, 74.0, 0.0][GameState.settings.speed]
	line.visible_ratio = 0.0 if speed > 0.0 else 1.0
	if speed > 0.0:
		reveal = create_tween()
		reveal.tween_property(line, "visible_ratio", 1.0, line.text.length() / speed)

func _process(delta: float) -> void:
	if releasing or is_instance_valid(history) or not auto or line.visible_ratio < 1.0:
		return
	held += delta
	var delay := 1.5 + line.text.length() * (0.022 if intro else 0.016)
	if held >= delay:
		advance()

func advance() -> void:
	if releasing or is_instance_valid(history):
		return
	if line.visible_ratio < 1.0:
		reveal.kill()
		line.visible_ratio = 1.0
		return
	if index + 1 < lines.size():
		index += 1
		show_line()
	elif intro:
		requested.emit("village")
	else:
		begin_release()

func show_chapter() -> void:
	if index == lines.size() - 1:
		return
	index = lines.size() - 1
	show_line()

func refresh_auto() -> void:
	auto_button.text = "Auto · " + ("Sim" if auto else "Não")

func toggle_auto() -> void:
	auto = not auto
	held = 0.0
	refresh_auto()

func show_history() -> void:
	if releasing or is_instance_valid(history):
		return
	history = Control.new()
	history.mouse_filter = Control.MOUSE_FILTER_STOP
	locate(history, Rect2(0, 0, 1280, 720))
	var veil := shade(Color("08070bdc"))
	veil.reparent(history)
	var box := panel(Rect2(208, 92, 864, 536))
	box.reparent(history)
	var heading := label("HISTÓRICO", Rect2(243, 110, 770, 53), 28, GOLD)
	heading.reparent(history)
	var entries := RichTextLabel.new()
	entries.add_theme_font_override("normal_font", serif)
	entries.add_theme_font_size_override("normal_font_size", 22)
	entries.text = "\n\n".join(history_entries)
	entries.scroll_following = true
	history.add_child(entries)
	entries.position = Vector2(246, 181)
	entries.size = Vector2(788, 363)
	var close := button("Fechar", Rect2(883, 563, 149, 39), close_history)
	close.reparent(history)
	close.grab_focus()

func close_history() -> void:
	history.queue_free()
	history = null

func begin_release() -> void:
	if releasing:
		return
	releasing = true
	for node in dialogues:
		node.hide()
	await get_tree().create_timer(0.95).timeout
	if not is_inside_tree(): return
	GameState.cue("chain")
	var material := overlay.material as ShaderMaterial
	var ritual := create_tween().set_parallel()
	ritual.tween_method(func(amount: float): material.set_shader_parameter("release_amount", amount), 0.0, 1.0, 1.8)
	ritual.tween_method(func(amount: float):
		var power: float = GameState.settings.effects / 100.0
		background.position.x = -13 + sin(amount * 78) * 8 * power * (1.0 - amount)
	, 0.0, 1.0, 1.8)
	await ritual.finished
	GameState.cue("release")
	var darkness := shade(Color("090610"))
	darkness.modulate.a = 0.0
	await create_tween().tween_property(darkness, "modulate:a", 0.88, 0.85).finished
	var silhouette := picture("", Rect2(507, 142, 235, 414))
	silhouette.texture = preload("res://assets/art/abysmal.png")
	silhouette.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	silhouette.modulate = Color(0.68, 0.35, 0.91, 0.0)
	await create_tween().tween_property(silhouette, "modulate:a", 0.94, 0.66).finished
	var voice := label("Uma essência basta para romper estas correntes.", Rect2(120, 540, 1040, 55), 24, IVORY, true)
	GameState.cue("voice")
	await get_tree().create_timer(1.40).timeout
	var vanish := create_tween().set_parallel()
	vanish.tween_property(silhouette, "modulate:a", 0.0, 0.42)
	vanish.tween_property(voice, "modulate:a", 0.0, 0.42)
	await vanish.finished
	var omen := label("OS GUARDIÕES DESPERTARAM", Rect2(120, 276, 1040, 170), 39, GOLD, true)
	omen.modulate.a = 0.0
	await create_tween().tween_property(omen, "modulate:a", 1.0, 0.55).finished
	await get_tree().create_timer(1.1).timeout
	if is_inside_tree():
		requested.emit("combat")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(history):
			close_history()
		elif not releasing:
			requested.emit("title")
	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		advance()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
