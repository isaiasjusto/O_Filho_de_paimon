extends Node2D

const Rules := preload("res://src/tactical/rules.gd")
const Atlas := preload("res://src/core/art_atlas.gd")
const STONE := preload("res://assets/art/stone.png")
const ABYSMAL := preload("res://assets/art/abysmal.png")
const CENTER := Vector2(476, 358)
const DIAMOND := [Vector2(0,-22), Vector2(45,0), Vector2(0,22), Vector2(-45,0)]
var board
var selected: Dictionary = {}
var cursor := Rules.NONE
var reachable := {}
var targets: Array[Vector2i] = []
var threat: Array[Vector2i] = []
var route: Array = []
var orientation := 0
var magnification := 1.0
var now := 0.0
var poses := {}
var floating: Array[Dictionary] = []
var art: Array[Texture2D] = []
var motion_scale := 1.0
var flare := 0.0
var swings: Array[Dictionary] = []
var tile_uvs: Array[PackedVector2Array] = []

func _ready() -> void:
	for i in 5:
		art.append(Atlas.descent(i))
	art.append(Atlas.character(2))
	art.append(Atlas.character(3))
	motion_scale = GameState.settings.effects / 100.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in 12:
		var top_left := Vector2((i % 4) * 0.23, floorf(i / 4.0) * 0.29)
		tile_uvs.append(PackedVector2Array([top_left, top_left + Vector2(0.23, 0), top_left + Vector2(0.23, 0.28), top_left + Vector2(0, 0.28)]))

func _process(delta: float) -> void:
	now += delta
	for i in range(floating.size() - 1, -1, -1):
		if now - floating[i].start > 0.8: floating.remove_at(i)
	queue_redraw()

func project(cell: Vector2) -> Vector2:
	var offset := cell - Vector2(3.5, 3.0)
	for i in orientation:
		offset = Vector2(-offset.y, offset.x)
	return CENTER + (Vector2((offset.x - offset.y) * 45, (offset.x + offset.y) * 22) - Vector2(0, board.elevation(Vector2i(cell)) * 19)) * magnification

func pick(point: Vector2) -> Vector2i:
	var cells := ordered_cells()
	for i in range(cells.size() - 1, -1, -1):
		var cell: Vector2i = cells[i]
		var delta := (point - project(cell)) / magnification
		if absf(delta.x) / 45 + absf(delta.y) / 22 <= 1.0:
			return cell
	return Rules.NONE

func ordered_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in Rules.HEIGHT:
		for x in Rules.WIDTH:
			cells.append(Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i):
		return project(a).y + board.elevation(a) * 19 * magnification < project(b).y + board.elevation(b) * 19 * magnification)
	return cells

func tone(cell: Vector2i) -> Color:
	if cell == cursor: return Color("d29a65")
	if cell in targets: return Color("944453")
	if cell in route: return Color("b78651")
	for enemy in board.living(false):
		if enemy.charge != Rules.NONE and board.distance(cell, enemy.charge) <= 1: return Color("a52e3f")
	if not selected.is_empty() and cell == board.position(selected): return Color("b38b51")
	if reachable.has(cell): return Color("3f7379")
	if cell in threat: return Color("563a46")
	if cell == board.altar and not board.altar_used: return Color("6b6541")
	if cell in board.obstacles: return Color("1a181e")
	return Color("3e3b43") if (cell.x + cell.y) % 2 else Color("36333c")

func _draw() -> void:
	if not board: return
	for cell in ordered_cells():
		var point := project(cell)
		var marks := PackedVector2Array()
		for corner in DIAMOND:
			marks.append(point + corner * magnification)
		var color := tone(cell)
		var drop := Vector2(0, (11 + board.elevation(cell) * 14) * magnification)
		for side in [1, 2]:
			draw_colored_polygon(PackedVector2Array([marks[side], marks[side + 1], marks[side + 1] + drop, marks[side] + drop]), color.darkened(0.47 + 0.10 * (side - 1)))
		var uv := tile_uvs[(cell.x * 7 + cell.y * 13) % tile_uvs.size()]
		draw_polygon(marks, PackedColorArray([Color("a9a1a7")]), uv, STONE)
		draw_colored_polygon(marks, Color(color, 0.69 if color != Color("3e3b43") and color != Color("36333c") else 0.23))
		draw_polyline(marks + PackedVector2Array([marks[0]]), color.lightened(0.10), 1.0, true)
		if cell in board.obstacles:
			draw_rect(Rect2(point - Vector2(11, 16) * magnification, Vector2(22, 23) * magnification), Color("27252a"))
			draw_line(point - Vector2(12, 16) * magnification, point + Vector2(11, -16) * magnification, Color("756c68"), 2.0)
		if cell == board.altar:
			draw_string(ThemeDB.fallback_font, point + Vector2(-7, 5), "✦", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f3c17f"))
	var actors: Array = board.living(true) + board.living(false)
	actors.sort_custom(func(a: Dictionary, b: Dictionary): return project(a.cell).y < project(b.cell).y)
	for order in board.orders:
		if order.kind == "move" and order.actor.cell != order.cell:
			draw_actor(order.actor, project(order.cell), 0.37, false)
	for actor in actors:
		var point: Vector2 = poses.get(actor.kind + str(actor.cell), project(actor.cell))
		draw_actor(actor, point, 1.0, true)
	for swing in swings:
		var progress: float = swing.progress
		var center := project(swing.cell) - Vector2(0, 36)
		var angle: float = swing.angle + lerpf(-1.38, 1.38, progress)
		for i in 6:
			var trail := angle - i * 0.13
			var along := Vector2.from_angle(trail)
			draw_line(center + along * 10.0, center + along * (57.0 - i * 3.5), Color(swing.tint, maxf(0.0, 0.85 - i * 0.13) * motion_scale), 2.2, true)
	for popup in floating:
		var progress: float = (now - popup.start) / 0.8
		var point := project(popup.cell) - Vector2(15, 48 + progress * 36)
		for i in 7:
			var spark := Vector2.from_angle(i * TAU / 7.0) * (12 + progress * 46)
			draw_line(point + spark, point + spark * 1.22, Color(popup.tint, (1.0 - progress) * motion_scale), 2.0, true)
		draw_string_outline(ThemeDB.fallback_font, point, popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 5, Color("141018"))
		draw_string(ThemeDB.fallback_font, point, popup.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, popup.tint)
	if flare > 0:
		draw_rect(Rect2(12, 84, 918, 524), Color(0.59, 0.30, 0.76, flare * 0.16 * motion_scale))

func draw_actor(actor: Dictionary, point: Vector2, alpha: float, hp_bar: bool) -> void:
	var skin: Texture2D = art[actor.sprite]
	if actor.shift > 0: skin = ABYSMAL
	var heights := [92, 74, 101, 110, 141, 117, 108]
	var height: float = heights[actor.sprite] * magnification
	if actor.shift > 0: height *= 1.12
	var width := height * skin.get_width() / skin.get_height()
	var amplitude := 7.0 if actor.kind == "watcher" else 4.8 if actor.shift > 0 else 2.2
	var bob := sin(now * (3.3 if actor.kind == "watcher" or actor.shift > 0 else 6.1) + actor.cell.x) * amplitude
	var tint := Color(1, 1, 1, alpha)
	if actor.shift > 0:
		tint = Color(0.98, 0.87, 1.0, alpha)
		for i in 4:
			var offset := Vector2.from_angle(now * 2.0 + i * TAU / 4.0) * Vector2(29, 14) - Vector2(0, 24)
			draw_line(point + offset, point + offset + Vector2(0, -5), Color(0.87, 0.57, 1.0, alpha * motion_scale), 2.0)
	if actor.blind: tint = Color(1, 0.85, 0.56, alpha)
	if actor.guard:
		bob -= 7
		draw_arc(point - Vector2(0, 23), 22, -1.6, 1.4, 20, Color("d7b784"), 2.0, true)
	draw_set_transform(point + Vector2(0, 5), 0.0, Vector2(1.0, 0.37))
	draw_circle(Vector2.ZERO, width * 0.39, Color(0.02, 0.015, 0.023, alpha * 0.58))
	draw_set_transform(Vector2.ZERO)
	var facing: Vector2 = project(actor.cell + actor.facing) - project(actor.cell)
	var flip := facing.x < 0.0 if actor.kind != "crawler" else facing.x > 0.0
	var sprite_area := Rect2(point.x - width / 2.0, point.y - height - bob + 5, -width if flip else width, height)
	draw_texture_rect(skin, sprite_area, false, tint)
	if hp_bar:
		draw_rect(Rect2(point.x - 19, point.y + 8, 38, 5), Color("211a22"))
		var health: float = float(actor.hp) / actor.max_hp
		draw_rect(Rect2(point.x - 19, point.y + 8, 38 * health, 4), Color("cbb27a") if actor.ally else Color("ae4954"))

func walk(actor: Dictionary, path: Array) -> void:
	GameState.cue("focus")
	for cell in path:
		var start: Vector2i = actor.cell
		var key: String = actor.kind + str(start)
		var tween := create_tween()
		tween.tween_method(func(value: float):
			var point := project(start).lerp(project(cell), value) + Vector2(0, -sin(value * PI) * 9.0)
			poses[key] = point
		, 0.0, 1.0, 0.14)
		await tween.finished
		poses.erase(key)
		actor.facing = cell - start
		actor.cell = cell

func lunge(actor: Dictionary, target: Vector2i, element := "Ferro") -> void:
	var key: String = actor.kind + str(actor.cell)
	var origin := project(actor.cell)
	var destination := origin.move_toward(project(target), 28.0)
	var swing := {"cell": target, "angle": (project(target) - origin).angle(), "progress": 0.0, "tint": Color("d6adff") if element == "Abismo" else Color("ffd68d")}
	var tween := create_tween()
	if element == "Abismo":
		var original_zoom := magnification
		var pulse := create_tween()
		pulse.tween_property(self, "magnification", original_zoom + 0.035 * motion_scale, 0.12)
		pulse.tween_property(self, "magnification", original_zoom, 0.15)
	tween.tween_method(func(value: float): poses[key] = origin.lerp(destination, value), 0.0, 1.0, 0.11)
	tween.tween_callback(func(): swings.append(swing))
	tween.tween_method(func(value: float):
		poses[key] = origin.lerp(destination, 1.0 - value)
		swing.progress = value
	, 0.0, 1.0, 0.16)
	await tween.finished
	poses.erase(key)
	swings.erase(swing)

func show_effect(cell: Vector2i, caption: String, tint := Color("ffcb8d")) -> void:
	floating.append({"cell": cell, "text": caption, "start": now, "tint": tint})
