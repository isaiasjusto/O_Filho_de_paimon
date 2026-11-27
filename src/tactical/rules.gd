extends RefCounted

const WIDTH := 8
const HEIGHT := 7
const NONE := Vector2i(-1, -1)
const DIRS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const SKILLS := {
	"cut": ["Corte simples", 1, 0, 0, "Ferro"],
	"thrust": ["Estocada", 2, 2, 2, "Ferro"],
	"guard": ["Guarda", 0, 0, 0, ""],
	"lamp": ["Luz da lanterna", 3, 3, 1, "Luz"],
	"dodge": ["Esquiva", 0, 2, 0, ""],
	"resolve": ["Determinação", 0, 0, 0, ""],
	"item": ["Tônico", 0, 0, 0, ""],
	"shift": ["Convergência", 0, 4, 0, ""],
	"abyss": ["Fenda do Abismo", 3, 2, 4, "Abismo"],
	"combo": ["Investida conjunta", 1, 2, 5, "Ferro"],
}
const ARCHETYPES := {
	"ravio": ["Rávio", 27, 6, 1, 3, 8, 4, 1, 0],
	"paimon": ["Filho de Paimon", 34, 9, 3, 4, 10, 5, 3, 5],
	"crawler": ["Rastejante", 7, 3, 0, 3, 0, 6, 0, 1],
	"watcher": ["Vigia", 11, 4, 0, 2, 0, 4, 2, 2],
	"binder": ["Farsa do Vício", 15, 4, 1, 2, 0, 3, 1, 3],
	"boss": ["Eco do Selo", 27, 6, 2, 1, 0, 2, 1, 4],
	"warden": ["Guardião angelical", 15, 4, 1, 2, 0, 4, 2, 6],
}

var actors: Array[Dictionary] = []
var orders: Array[Dictionary] = []
var obstacles: Array[Vector2i] = []
var altar := Vector2i(3, 4)
var supplies := 2
var round_number := 1
var altar_used := false

func setup(enemies: Array, battle: String) -> void:
	obstacles = [Vector2i(3, 1), Vector2i(4, 5), Vector2i(1, 2)]
	if battle == "crawl":
		obstacles = [Vector2i(3, 1)]
	actors.append(unit("ravio", Vector2i(1, 4), true))
	if battle == "combat":
		actors.append(unit("paimon", Vector2i(2, 5), true))
	for i in enemies.size():
		var cell := Vector2i(5 + i, 3 - i)
		if battle == "crawl":
			cell = Vector2i(4 + i, 4 - i)
		actors.append(unit(enemies[i], cell, false))

func unit(kind: String, cell: Vector2i, ally: bool) -> Dictionary:
	var stats: Array = ARCHETYPES[kind]
	return {"kind": kind, "name": stats[0], "hp": stats[1], "max_hp": stats[1], "atk": stats[2],
		"def": stats[3], "move": stats[4], "ep": stats[5], "max_ep": stats[5], "speed": stats[6],
		"res": stats[7], "sprite": stats[8], "cell": cell, "ally": ally, "moved": false, "acted": false,
		"guard": false, "dodge": false, "bound": false, "blind": false, "shift": 0,
		"facing": Vector2i.RIGHT if ally else Vector2i.LEFT, "charge": NONE}

func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

func elevation(cell: Vector2i) -> int:
	if cell.x >= 6 and cell.y <= 2: return 2
	if cell.x >= 5 and cell.y <= 3: return 1
	return 0

func ground(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < WIDTH and cell.y >= 0 and cell.y < HEIGHT

func position(actor: Dictionary, planned := true) -> Vector2i:
	if planned:
		for order in orders:
			if order.actor == actor and order.kind == "move":
				return order.cell
	return actor.cell

func at(cell: Vector2i, planned := true) -> Dictionary:
	for actor in actors:
		if actor.hp > 0 and position(actor, planned) == cell:
			return actor
	return {}

func has_order(actor: Dictionary, moving: bool) -> bool:
	if actor.moved if moving else actor.acted:
		return true
	for order in orders:
		if order.actor == actor and (order.kind == "move") == moving:
			return true
	return false

func paths(actor: Dictionary, planned := true, steps := -1) -> Dictionary:
	var start := position(actor, planned)
	var reachable := {start: []}
	var frontier: Array[Vector2i] = [start]
	var airborne: bool = actor.kind == "watcher"
	var budget: int = steps if steps >= 0 else (1 if actor.bound else actor.move + int(actor.shift > 0))
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_front()
		var path: Array = reachable[cell]
		if path.size() >= budget: continue
		for direction in DIRS:
			var next: Vector2i = cell + direction
			if not ground(next) or reachable.has(next) or next in obstacles or not at(next, planned).is_empty(): continue
			if not airborne and absi(elevation(cell) - elevation(next)) > 1: continue
			reachable[next] = path + [next]
			frontier.append(next)
	return reachable

func queue_move(actor: Dictionary, cell: Vector2i) -> bool:
	if has_order(actor, true) or has_order(actor, false): return false
	var route: Array = paths(actor).get(cell, [])
	if route.is_empty(): return false
	orders.append({"actor": actor, "kind": "move", "cell": cell, "route": route})
	return true

func available(actor: Dictionary, skill: String) -> bool:
	if actor.is_empty() or has_order(actor, false): return false
	if skill == "altar": return not altar_used and distance(position(actor), altar) <= 1
	if skill == "wait": return true
	if skill == "item":
		var reserved := 0
		for entry in orders:
			if entry.kind == "item": reserved += 1
		return supplies > reserved
	if not SKILLS.has(skill) or actor.ep < SKILLS[skill][2]: return false
	if skill == "shift": return actor.kind == "paimon" and actor.shift == 0
	if skill == "abyss": return actor.kind == "paimon" and actor.shift > 0
	if skill == "combo": return not combo_partner(actor).is_empty()
	return true

func combo_partner(actor: Dictionary, planned := true) -> Dictionary:
	for partner in living(true):
		if partner != actor and distance(position(actor, planned), position(partner, planned)) <= 1:
			return partner
	return {}

func can_hit(actor: Dictionary, target: Dictionary, skill: String, planned := true) -> bool:
	if target.is_empty() or target.ally == actor.ally or target.hp <= 0: return false
	var start := position(actor, planned)
	var end: Vector2i = target.cell
	return distance(start, end) <= SKILLS[skill][1] and absi(elevation(start) - elevation(end)) <= (1 if skill == "cut" else 2)

func queue_action(actor: Dictionary, skill: String, target: Dictionary = {}) -> bool:
	if not available(actor, skill): return false
	if SKILLS.has(skill) and SKILLS[skill][1] > 0 and not can_hit(actor, target, skill): return false
	orders.append({"actor": actor, "kind": skill, "target": target})
	return true

func forecast(actor: Dictionary, target: Dictionary, skill: String, planned := true) -> Dictionary:
	var data: Array = SKILLS[skill]
	var origin := position(actor, planned)
	var rear := Vector2(origin - Vector2i(target.cell)).dot(Vector2(target.facing)) < 0
	var affinity := 0
	if data[4] == "Luz":
		affinity = -3 if target.kind in ["watcher", "warden"] else 3
	elif data[4] == "Abismo":
		affinity = 2 if target.kind in ["watcher", "warden"] else 0
	var armor: int = target.res if data[4] != "Ferro" else target.def
	var damage := maxi(1, actor.atk + data[3] + affinity + int(rear) * 2 + int(actor.shift > 0) * 3 - armor)
	if target.guard and not rear: damage = maxi(1, damage - 3)
	var chance := 100 if skill == "cut" else 95
	if target.dodge: chance -= 35
	return {"damage": damage, "chance": chance, "affinity": affinity, "rear": rear}

func living(ally: bool) -> Array[Dictionary]:
	return actors.filter(func(actor: Dictionary): return actor.ally == ally and actor.hp > 0)

func next_round() -> void:
	round_number += 1
	for actor in living(true):
		actor.moved = false
		actor.acted = false
		actor.guard = false
		actor.dodge = false
		actor.shift = maxi(0, actor.shift - 1)
