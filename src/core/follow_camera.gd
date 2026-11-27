extends RefCounted

static func follow(current: Vector2, focus: Vector2, delta: float) -> Vector2:
	var drift := Vector2(
		clampf(-44.0 - (focus.x - 640) * 0.10, -82, 0),
		clampf(-20.0 - (focus.y - 360) * 0.07, -46, 0)
	)
	return current.lerp(drift, 1.0 - exp(-4.0 * delta))
