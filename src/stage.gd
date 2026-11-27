extends Control

signal requested(stage: String)

const GOLD := Color("d9b784")
const IVORY := Color("f2e2ce")
const MUTE := Color("b4a396")
var stage := ""
var serif := SystemFont.new()

func _ready() -> void:
	serif.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "DejaVu Serif"])

func style(fill: Color, border: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		box.set_content_margin(side, 12)
	return box

func locate(control: Control, area: Rect2) -> void:
	add_child(control)
	control.position = area.position
	control.size = area.size

func art(key: String) -> Texture2D:
	var extension := "svg" if key == "seal" else "png"
	var path := "res://assets/art/%s.%s" % [key, extension]
	if ResourceLoader.exists(path):
		return load(path)
	return null

func picture(key: String, area := Rect2(0, 0, 1280, 720)) -> TextureRect:
	var view := TextureRect.new()
	view.texture = art(key)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locate(view, area)
	return view

func shade(color: Color, area := Rect2(0, 0, 1280, 720)) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locate(rect, area)
	return rect

func label(copy: String, area: Rect2, points: int, tint := IVORY, centered := false) -> Label:
	var node := Label.new()
	node.text = copy
	node.add_theme_font_override("font", serif)
	node.add_theme_font_size_override("font_size", points)
	node.add_theme_color_override("font_color", tint)
	node.add_theme_color_override("font_shadow_color", Color("1a1211"))
	node.add_theme_constant_override("shadow_offset_y", 2)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locate(node, area)
	return node

func button(copy: String, area: Rect2, action: Callable, menu := false) -> Button:
	var node := Button.new()
	node.text = copy
	node.add_theme_font_override("font", serif)
	node.add_theme_font_size_override("font_size", 26 if menu else 18)
	node.add_theme_color_override("font_color", IVORY)
	node.add_theme_color_override("font_hover_color", Color("ffdfa1"))
	node.add_theme_color_override("font_focus_color", Color("ffdfa1"))
	node.add_theme_color_override("font_disabled_color", Color("91847a"))
	node.add_theme_stylebox_override("normal", style(Color("130f14a8"), Color("78634c") if not menu else Color.TRANSPARENT))
	node.add_theme_stylebox_override("disabled", style(Color("130f1470"), Color.TRANSPARENT))
	node.add_theme_stylebox_override("hover", style(Color("571f29ed"), GOLD))
	node.add_theme_stylebox_override("pressed", style(Color("652a34"), GOLD))
	node.add_theme_stylebox_override("focus", style(Color("3f1924e0"), GOLD))
	if menu:
		node.alignment = HORIZONTAL_ALIGNMENT_LEFT
	node.pressed.connect(func():
		GameState.cue("click")
		action.call()
	)
	node.mouse_entered.connect(func():
		if not node.disabled:
			node.grab_focus()
	)
	node.focus_entered.connect(func():
		node.pivot_offset = node.size * 0.5
		create_tween().tween_property(node, "scale", Vector2(1.027, 1.027), 0.15)
		GameState.cue("focus")
	)
	node.focus_exited.connect(func():
		create_tween().tween_property(node, "scale", Vector2.ONE, 0.12)
	)
	locate(node, area)
	return node

func panel(area: Rect2) -> Panel:
	var node := Panel.new()
	node.add_theme_stylebox_override("panel", style(Color("100e14f5"), Color("98734e"), 2))
	locate(node, area)
	return node

func atmosphere(mode: int) -> ColorRect:
	var effect := shade(Color.WHITE)
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/atmosphere.gdshader")
	material.set_shader_parameter("mode", mode)
	material.set_shader_parameter("intensity", GameState.settings.effects / 100.0)
	effect.material = material
	return effect
