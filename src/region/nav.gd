extends RefCounted

const CELL := 0.55
const REGION := Rect2i(-36, -33, 72, 66)
var grid := AStarGrid2D.new()
var bounds: Rect2
var barriers: Array[Rect2] = []

func _init(area: Rect2) -> void:
	bounds = area

func add_box(center: Vector2, dimensions: Vector2) -> void:
	barriers.append(Rect2(center - dimensions * 0.5, dimensions).grow(0.32))

func build() -> void:
	grid.region = REGION
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(REGION.position.y, REGION.end.y):
		for x in range(REGION.position.x, REGION.end.x):
			var id := Vector2i(x, y)
			grid.set_point_solid(id, not clear(Vector2(id) * CELL))

func clear(point: Vector2) -> bool:
	if not bounds.grow(-0.27).has_point(point): return false
	for rect in barriers:
		if rect.has_point(point): return false
	return true

func nearest_id(point: Vector2) -> Vector2i:
	var origin := Vector2i((point / CELL).round())
	var best := Vector2i(999, 999)
	var distance := INF
	for y in range(-5, 6):
		for x in range(-5, 6):
			var id := origin + Vector2i(x, y)
			if not REGION.has_point(id) or grid.is_point_solid(id): continue
			var cost := point.distance_squared_to(Vector2(id) * CELL)
			if cost < distance:
				distance = cost
				best = id
	return best

func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := nearest_id(from)
	var b := nearest_id(to)
	if not REGION.has_point(a) or not REGION.has_point(b): return PackedVector2Array()
	var route := grid.get_point_path(a, b, false)
	while not route.is_empty() and from.distance_to(route[0]) < 0.43:
		route.remove_at(0)
	if clear(to) and (route.is_empty() and a == b or not route.is_empty() and route[-1].distance_to(to) < 0.48):
		route.append(to)
	return route
