extends RefCounted

const CELL := 18.0
const RADIUS := 7.0
var boundary: PackedVector2Array
var obstacles: Array[Vector3]
var grid := AStarGrid2D.new()

func _init(outline: PackedVector2Array, solids: Array[Vector3]) -> void:
	boundary = outline
	obstacles = solids
	grid.region = Rect2i(0, 0, 72, 41)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			grid.set_point_solid(Vector2i(x, y), not clear(Vector2(x, y) * CELL))

func clear(point: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(point, boundary): return false
	for obstacle in obstacles:
		if point.distance_to(Vector2(obstacle.x, obstacle.y)) < obstacle.z + RADIUS:
			return false
	return true

func step(feet: Vector2, displacement: Vector2) -> Vector2:
	var limit := clamp_point(feet + displacement)
	if clear(limit): return limit
	var horizontal := feet + Vector2(displacement.x, 0)
	var vertical := feet + Vector2(0, displacement.y)
	if clear(horizontal) and absf(displacement.x) > 0.01: return horizontal
	if clear(vertical): return vertical
	return feet

func clamp_point(point: Vector2) -> Vector2:
	if Geometry2D.is_point_in_polygon(point, boundary): return point
	var closest := boundary[0]
	var distance := INF
	for i in boundary.size():
		var edge := Geometry2D.get_closest_point_to_segment(point, boundary[i], boundary[(i + 1) % boundary.size()])
		var candidate := point.distance_squared_to(edge)
		if candidate < distance:
			distance = candidate
			closest = edge
	return closest.lerp(centroid(), 0.004)

func centroid() -> Vector2:
	var center := Vector2.ZERO
	for vertex in boundary:
		center += vertex
	return center / boundary.size()

func direct(start: Vector2, end: Vector2) -> bool:
	var pieces := maxi(1, ceili(start.distance_to(end) / (CELL * 0.42)))
	for i in range(1, pieces + 1):
		if not clear(start.lerp(end, float(i) / pieces)): return false
	return true

func closest_id(point: Vector2) -> Vector2i:
	var seed := Vector2i((point / CELL).round())
	var best := Vector2i(-1, -1)
	var best_distance := INF
	for y in range(-4, 5):
		for x in range(-4, 5):
			var cell := seed + Vector2i(x, y)
			if not grid.region.has_point(cell) or grid.is_point_solid(cell): continue
			var distance := point.distance_squared_to(grid.get_point_position(cell))
			if distance < best_distance:
				best_distance = distance
				best = cell
	return best

func route(start: Vector2, target: Vector2) -> PackedVector2Array:
	var goal := clamp_point(target)
	if direct(start, goal): return PackedVector2Array([goal])
	var a := closest_id(start)
	var b := closest_id(goal)
	if a.x < 0 or b.x < 0: return PackedVector2Array()
	var result := grid.get_point_path(a, b)
	if result.is_empty(): return result
	if direct(result[-1], goal): result.append(goal)
	while result.size() > 1 and direct(start, result[1]):
		result.remove_at(0)
	return result
