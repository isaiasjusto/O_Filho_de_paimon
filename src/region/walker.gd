extends RefCounted

var actor: CharacterBody3D
var stops: PackedVector2Array
var index := 0
var rest := 0.65
var path := PackedVector2Array()
var repath := 0.0
var chasing := false

func _init(person: CharacterBody3D, points: PackedVector2Array, follows := false) -> void:
	actor = person
	stops = points
	chasing = follows
	actor.walk_speed = 3.04 if chasing else 1.43
	actor.run_speed = 4.53 if chasing else 3.0

func next_direction(delta: float, navigation, target: Vector2, paused: bool) -> Vector2:
	if paused: return Vector2.ZERO
	var here := Vector2(actor.position.x, actor.position.z)
	if chasing:
		repath -= delta
		if here.distance_to(target) < 1.45:
			path.clear()
			return Vector2.ZERO
		if repath <= 0.0:
			path = navigation.path(here, target)
			repath = 0.27
	else:
		rest -= delta
		if rest > 0.0: return Vector2.ZERO
		if path.is_empty():
			if stops.is_empty(): return Vector2.ZERO
			path = navigation.path(here, stops[index])
			index = (index + 1) % stops.size()
			if path.is_empty(): rest = 0.7
	while not path.is_empty() and here.distance_to(path[0]) <= 0.27:
		path.remove_at(0)
		if path.is_empty() and not chasing: rest = 1.6
	return here.direction_to(path[0]) if not path.is_empty() else Vector2.ZERO
