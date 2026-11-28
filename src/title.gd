extends "res://src/stage.gd"

var first: Button
var menu_buttons: Array[Button] = []
var overlay: ColorRect
var background: TextureRect

func _ready() -> void:
	super()
	background = picture("region_tower", Rect2(-12, -8, 1304, 736))
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://assets/cape.gdshader")
	background.material = cloth
	overlay = atmosphere(0)
	overlay.material.set_shader_parameter("lantern", Vector2(0.58, 0.89))
	show_menu()

func _process(_delta: float) -> void:
	var intensity: float = GameState.settings.effects / 100.0
	background.position = Vector2(-12, -8) + Vector2(sin(Time.get_ticks_msec() * 0.00036) * 6.0 * intensity, 0)
	background.material.set_shader_parameter("motion", intensity)
	overlay.material.set_shader_parameter("intensity", GameState.settings.effects / 100.0)

func clear_page() -> void:
	menu_buttons.clear()
	for child in get_children():
		if child != background and child != overlay:
			remove_child(child)
			child.queue_free()

func show_menu() -> void:
	clear_page()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("05070be6"), Color("05070b00")])
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill_to = Vector2(1, 0)
	var scrim := picture("")
	scrim.texture = fade
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.size.x = 970
	picture("seal", Rect2(163, 20, 340, 350)).modulate.a = 0.63
	label("O   F I L H O   D E", Rect2(94, 104, 480, 55), 36, IVORY, true)
	label("PAIMON", Rect2(54, 142, 560, 115), 113, IVORY, true)
	shade(Color("b98b5c"), Rect2(120, 270, 425, 1))
	label("✦", Rect2(300, 252, 68, 36), 23, GOLD, true)
	first = button("✦   Novo Jogo", Rect2(137, 312, 292, 42), func(): requested.emit("intro"), true)
	var resume := button("✦   Continuar", Rect2(137, 365, 292, 42), func(): requested.emit(GameState.checkpoint), true)
	resume.disabled = GameState.checkpoint.is_empty()
	menu_buttons.assign([first])
	if not resume.disabled:
		menu_buttons.append(resume)
	menu_buttons.append(button("✦   Configurações", Rect2(137, 418, 292, 42), show_settings, true))
	menu_buttons.append(button("✦   Créditos", Rect2(137, 471, 292, 42), show_credits, true))
	menu_buttons.append(button("✦   Assistir abertura", Rect2(137, 524, 292, 42), func(): requested.emit("opening"), true))
	menu_buttons.append(button("✦   Sair", Rect2(137, 577, 292, 42), quit_game, true))
	first.grab_focus()

func quit_game() -> void:
	if GameState.sound.draining: return
	var tree := get_tree()
	await GameState.sound.drain()
	tree.quit()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if menu_buttons.is_empty():
		var owner_control := get_viewport().gui_get_focus_owner()
		var popup_open: bool = owner_control is OptionButton and owner_control.get_popup().visible
		if event.keycode == KEY_ESCAPE and not popup_open:
			show_menu()
			get_viewport().set_input_as_handled()
		return
	var focus := menu_buttons.find(get_viewport().gui_get_focus_owner())
	match event.keycode:
		KEY_UP, KEY_DOWN:
			var offset := -1 if event.keycode == KEY_UP else 1
			menu_buttons[posmod(focus + offset, menu_buttons.size())].grab_focus()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			menu_buttons[maxi(0, focus)].pressed.emit()
		_:
			return
	get_viewport().set_input_as_handled()

func show_credits() -> void:
	clear_page()
	shade(Color("07080bb3"))
	panel(Rect2(331, 169, 618, 383))
	label("CRÉDITOS", Rect2(350, 209, 580, 48), 38, GOLD, true)
	label("O Filho de Paimon\nDesenvolvimento independente · Isaías Justo\nIlustrações geradas para o projeto · ImageGen\nComposição sonora procedural · Godot Engine", Rect2(350, 277, 580, 155), 22, IVORY, true)
	button("Voltar", Rect2(552, 466, 176, 42), show_menu).grab_focus()

func show_settings() -> void:
	clear_page()
	shade(Color("06070ac9"))
	panel(Rect2(106, 76, 1068, 565))
	label("CONFIGURAÇÕES", Rect2(143, 103, 930, 52), 39, GOLD)
	var columns := [150, 492, 836]
	for i in range(3):
		label(["Vídeo", "Áudio", "Jogabilidade"][i], Rect2(columns[i], 176, 274, 40), 25, GOLD)
		shade(Color("78634c"), Rect2(columns[i], 218, 262, 1))
	var focus := options("Resolução", "resolution", ["960 × 540", "1280 × 720", "1600 × 900", "1920 × 1080"], 150, 245)
	options("Modo de exibição", "display", ["Janela", "Tela cheia"], 150, 325)
	options("VSync", "vsync", ["Desligado", "Ligado"], 150, 405)
	options("Limite de FPS", "fps", ["30", "60", "120", "Ilimitado"], 150, 485)
	slider("Volume geral", "master", 492, 245)
	slider("Música", "music", 492, 325)
	slider("Efeitos sonoros", "effects_audio", 492, 405)
	slider("Vozes", "voices", 492, 485)
	options("Velocidade do diálogo", "speed", ["Lenta", "Normal", "Rápida", "Imediata"], 836, 245)
	options("Avanço automático", "auto", ["Desligado", "Ligado"], 836, 325)
	slider("Intensidade visual", "effects", 836, 405)
	button("Voltar", Rect2(973, 568, 143, 42), show_menu)
	focus.grab_focus()

func options(copy: String, key: String, values: Array, x: int, y: int) -> OptionButton:
	label(copy, Rect2(x, y, 265, 23), 18, MUTE)
	var chooser := OptionButton.new()
	for value in values:
		chooser.add_item(value)
	chooser.select(GameState.settings[key])
	chooser.item_selected.connect(func(index: int): GameState.update_setting(key, index))
	locate(chooser, Rect2(x, y + 28, 262, 32))
	return chooser

func slider(copy: String, key: String, x: int, y: int) -> void:
	var caption := label("%s   %d%%" % [copy, GameState.settings[key]], Rect2(x, y, 262, 23), 18, MUTE)
	var level := HSlider.new()
	level.max_value = 100
	level.step = 1
	level.value = GameState.settings[key]
	level.value_changed.connect(func(value: float):
		caption.text = "%s   %d%%" % [copy, value]
		GameState.update_setting(key, int(value))
	)
	locate(level, Rect2(x, y + 32, 262, 24))
