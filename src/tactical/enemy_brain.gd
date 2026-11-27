extends RefCounted

static func choose(board, enemy: Dictionary) -> Dictionary:
	var allies: Array = board.living(true)
	allies.sort_custom(func(a: Dictionary, b: Dictionary): return board.distance(a.cell, enemy.cell) < board.distance(b.cell, enemy.cell))
	var target: Dictionary = allies[0]
	var reach: int = {"crawler": 1, "watcher": 4, "binder": 2, "boss": 2, "warden": 3}[enemy.kind]
	var distance: int = board.distance(enemy.cell, target.cell)
	if enemy.kind == "boss" and enemy.charge != board.NONE:
		return {"type": "burst", "cell": enemy.charge}
	if enemy.kind == "boss" and distance <= 4 and (board.round_number % 2 == 0 or enemy.hp <= enemy.max_hp / 2):
		return {"type": "charge", "cell": target.cell}
	if distance <= reach:
		if enemy.kind == "watcher" and distance <= 1:
			var best_route: Array = []
			var best_distance := distance
			var routes: Dictionary = board.paths(enemy, false)
			for cell in routes:
				var next_distance: int = board.distance(cell, target.cell)
				if next_distance > best_distance and next_distance <= reach:
					best_distance = next_distance
					best_route = routes[cell]
			if not best_route.is_empty():
				return {"type": "move", "route": best_route}
		return {"type": "attack", "target": target}
	var routes: Dictionary = board.paths(enemy, false)
	var best: Array = []
	for cell in routes:
		var value: int = board.distance(cell, target.cell)
		if value < distance:
			distance = value
			best = routes[cell]
	return {"type": "move", "route": best}
