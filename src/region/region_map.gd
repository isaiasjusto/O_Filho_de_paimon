extends Control

const Route := preload("res://src/region/route.gd")
var current := 0
var known := 0
var serif: Font
const GOLD := Color("deb983")
const ASH := Color("7f8582")

func _draw() -> void:
	var coast := PackedVector2Array([Vector2(620, 37), Vector2(550, 133), Vector2(573, 188), Vector2(528, 279), Vector2(558, 324), Vector2(503, 411), Vector2(548, 471), Vector2(503, 496), Vector2(622, 496)])
	draw_colored_polygon(coast, Color("1c333c"))
	draw_polyline(coast, Color("54717a"), 2, true)
	for i in 14:
		var y := 70 + i * 29
		draw_line(Vector2(575 + sin(i) * 9, y), Vector2(604, y - 4), Color("36525a"), 1, true)
	for i in range(1, Route.POINTS.size()):
		var a: Vector2 = Route.POINTS[i - 1]
		var b: Vector2 = Route.POINTS[i]
		for j in 11:
			draw_line(a.lerp(b, j / 11.0), a.lerp(b, (j + 0.57) / 11.0), GOLD.darkened(0.15) if i <= known else Color("4f5555"), 2.0, true)
	for i in Route.POINTS.size():
		var point: Vector2 = Route.POINTS[i]
		var revealed := i <= known
		if i == current: draw_arc(point, 15, 0, TAU, 32, GOLD, 1.5, true)
		draw_circle(point, 6.5, GOLD if revealed else ASH, true, -1, true)
		var text_position := point + Vector2(-20, -17)
		draw_string(serif, text_position, Route.NAMES[i] if revealed else "Não descoberto", HORIZONTAL_ALIGNMENT_RIGHT, -1, 17, GOLD if i == current else ASH.lightened(0.22))
