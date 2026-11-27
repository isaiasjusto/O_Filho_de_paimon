extends "res://src/stage.gd"

const Rules := preload("res://src/tactical/rules.gd")
const Field := preload("res://src/tactical/field.gd")
const Brain := preload("res://src/tactical/enemy_brain.gd")
const Fights := preload("res://src/descent.gd").FIGHTS

var board := Rules.new()
var field: Node2D
var selected: Dictionary = {}
var mode := "move"
var status: Label
var brief: Label
var forecast_line: Label
var orders_line: Label
var buttons := {}
var skills_box: Control
var locked := false
var finished := false
var keyboard_cursor := Rules.NONE
var rng := RandomNumberGenerator.new()
var fight: Array

func _ready() -> void:
	super()
	fight = Fights[stage]
	board.setup(fight[4], stage)
	board.supplies += GameState.tonic_bonus
	rng.randomize()
	picture(fight[0])
	shade(Color("0b0911ac"))
	field = Field.new()
	field.board = board
	add_child(field)
	panel(Rect2(24, 23, 888, 100))
	label(fight[1], Rect2(44, 33, 848, 40), 30, GOLD)
	brief = label(fight[3], Rect2(45, 77, 840, 31), 16)
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel(Rect2(932, 23, 324, 665))
	status = label("", Rect2(953, 40, 286, 102), 21)
	setup_commands()
	forecast_line = label("", Rect2(46, 599, 850, 35), 18, GOLD)
	orders_line = label("", Rect2(46, 642, 850, 35), 16)
	orders_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refresh()

func setup_commands() -> void:
	var entries := [
		["Mover   [M]", func(): pick_mode("move")],
		["Atacar   [A]", func(): pick_mode("cut")],
		["Habilidades", toggle_skills],
		["Defender   [D]", func(): plan("guard")],
		["Itens · Tônico", func(): plan("item")],
		["Convergência   [C]", func(): plan("shift")],
		["Esperar", func(): plan("wait")],
		["Interagir com altar", func(): plan("altar")],
		["Executar   [X]", execute],
		["Cancelar última   [Z]", undo],
		["Encerrar turno   [F]", end_turn],
	]
	for i in entries.size():
		var control := button(entries[i][0], Rect2(950, 149 + 43 * i, 286, 37), entries[i][1])
		buttons[i] = control
	label("Q / E · Girar     + / − · Aproximar", Rect2(948, 635, 288, 33), 16, MUTE, true)

func toggle_skills() -> void:
	if is_instance_valid(skills_box):
		close_skills()
		return
	if selected.is_empty() or locked: return
	skills_box = Control.new()
	locate(skills_box, Rect2(690, 147, 233, 298))
	skills_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := panel(Rect2(690, 147, 233, 298))
	frame.reparent(skills_box)
	var skills := ["thrust", "lamp", "dodge", "resolve"]
	if selected.kind == "paimon" and selected.shift > 0: skills.append("abyss")
	if board.available(selected, "combo"): skills.append("combo")
	for i in skills.size():
		var skill: String = skills[i]
		var entry := button("%s  ·  %d PE" % [Rules.SKILLS[skill][0], Rules.SKILLS[skill][2]], Rect2(704, 161 + 43 * i, 205, 35), func():
			close_skills()
			if Rules.SKILLS[skill][1] > 0: pick_mode(skill)
			else: plan(skill)
		)
		entry.reparent(skills_box)
		entry.disabled = not board.available(selected, skill)
		if i == 0 and not entry.disabled: entry.grab_focus()

func close_skills() -> void:
	if is_instance_valid(skills_box):
		skills_box.hide()
		skills_box.queue_free()
	skills_box = null

func pick_mode(next: String) -> void:
	if locked or selected.is_empty(): return
	if next == "move":
		if board.has_order(selected, true) or board.has_order(selected, false): return
	elif not board.available(selected, next): return
	mode = next
	refresh()

func select_unit(actor: Dictionary) -> void:
	if locked or actor.is_empty() or not actor.ally or actor.hp <= 0: return
	selected = actor
	mode = "move"
	close_skills()
	refresh()

func plan(skill: String, target: Dictionary = {}) -> void:
	if locked or selected.is_empty(): return
	if board.queue_action(selected, skill, target):
		mode = "move"
	refresh()

func use_cell(cell: Vector2i) -> void:
	if locked or finished or cell == Rules.NONE: return
	var occupant := board.at(cell)
	if not occupant.is_empty() and occupant.ally:
		select_unit(occupant)
		return
	if selected.is_empty(): return
	if mode == "move":
		if board.queue_move(selected, cell):
			mode = "cut"
	else:
		plan(mode, occupant)
	refresh()

func undo() -> void:
	if locked or finished: return
	if is_instance_valid(skills_box):
		close_skills()
	elif not board.orders.is_empty():
		board.orders.pop_back()
	mode = "move"
	refresh()

func refresh() -> void:
	field.selected = selected
	field.reachable = {}
	field.targets.clear()
	field.threat.clear()
	var available: bool = not selected.is_empty() and selected.hp > 0 and not locked and not finished
	for i in 8:
		buttons[i].disabled = not available
	buttons[8].disabled = locked or finished or board.orders.is_empty()
	buttons[9].disabled = locked or finished or board.orders.is_empty()
	buttons[10].disabled = locked or finished
	if available:
		status.text = "%s\nPV %d/%d   PE %d/%d\nATQ %d  DEF %d  RES %d  VEL %d%s" % [selected.name, selected.hp, selected.max_hp, selected.ep, selected.max_ep, selected.atk, selected.def, selected.res, selected.speed, "  ·  Preso" if selected.bound else ""]
		buttons[0].disabled = board.has_order(selected, true) or board.has_order(selected, false)
		for i in range(1, 8):
			var skill: String = ["", "cut", "cut", "guard", "item", "shift", "wait", "altar"][i]
			buttons[i].disabled = not board.available(selected, skill)
		if mode == "move" and not buttons[0].disabled:
			field.reachable = board.paths(selected)
		elif mode != "move" and board.available(selected, mode):
			var origin := board.position(selected)
			for y in Rules.HEIGHT:
				for x in Rules.WIDTH:
					var cell := Vector2i(x, y)
					if cell != origin and board.distance(cell, origin) <= Rules.SKILLS[mode][1] and cell not in board.obstacles:
						field.threat.append(cell)
			for enemy in board.living(false):
				if board.can_hit(selected, enemy, mode): field.targets.append(enemy.cell)
	elif not locked:
		status.text = "Turno %d\nSelecione um aliado" % board.round_number
	var names := PackedStringArray()
	for order in board.orders:
		var caption: String = Rules.SKILLS.get(order.kind, [str(order.kind)])[0]
		if order.kind == "move": caption = "Mover"
		elif order.kind == "altar": caption = "Altar"
		elif order.kind == "wait": caption = "Esperar"
		names.append("%s · %s" % [order.actor.name, caption])
	orders_line.text = "Fila    " + (" → ".join(names) if not names.is_empty() else "nenhuma ordem")

func _process(_delta: float) -> void:
	if not field or locked or finished: return
	var mouse := get_local_mouse_position()
	var hovered: Vector2i = field.pick(mouse) if mouse.x < 918 else Rules.NONE
	field.cursor = keyboard_cursor if keyboard_cursor != Rules.NONE else hovered
	field.route = field.reachable.get(field.cursor, [])
	forecast_line.text = ""
	if selected.is_empty(): return
	if field.cursor in field.targets:
		var target := board.at(field.cursor)
		var result := board.forecast(selected, target, mode)
		var affinity := " · vantagem elemental" if result.affinity > 0 else " · resistência elemental" if result.affinity < 0 else ""
		forecast_line.text = "%s  →  %s   ·   %d de dano   ·   %d%% de acerto%s%s" % [Rules.SKILLS[mode][0], target.name, result.damage, result.chance, affinity, " · pelas costas" if result.rear else ""]
	elif not field.route.is_empty():
		forecast_line.text = "%d passos · altura %d" % [field.route.size(), board.elevation(field.cursor)]
	elif Rules.SKILLS.has(mode):
		forecast_line.text = "%s · alcance %d" % [Rules.SKILLS[mode][0], Rules.SKILLS[mode][1]]

func execute() -> void:
	if locked or finished or board.orders.is_empty(): return
	locked = true
	close_skills()
	var batch := board.orders.duplicate()
	board.orders.clear()
	refresh()
	for order in batch:
		var actor: Dictionary = order.actor
		if actor.hp <= 0: continue
		if order.kind == "move":
			await field.walk(actor, order.route)
			actor.moved = true
		else:
			await apply_order(order)
		if resolve_battle(): return
	locked = false
	refresh()

func apply_order(order: Dictionary) -> void:
	var actor: Dictionary = order.actor
	var skill: String = order.kind
	var target: Dictionary = order.target
	if not board.available(actor, skill): return
	if not target.is_empty() and (target.hp <= 0 or not board.can_hit(actor, target, skill, false)):
		field.show_effect(actor.cell, "Alvo indisponível")
		return
	actor.acted = true
	actor.ep -= Rules.SKILLS.get(skill, ["", 0, 0])[2]
	match skill:
		"guard":
			actor.guard = true
			field.show_effect(actor.cell, "Guarda")
		"dodge":
			actor.dodge = true
			field.show_effect(actor.cell, "Esquiva")
		"resolve":
			actor.ep = mini(actor.max_ep, actor.ep + 4)
			actor.bound = false
			field.show_effect(actor.cell, "+ PE")
		"item", "altar":
			if skill == "altar":
				board.altar_used = true
				actor.ep = actor.max_ep
			else:
				board.supplies -= 1
			var healed := mini(actor.max_hp - actor.hp, 12)
			actor.hp += healed
			field.show_effect(actor.cell, "+%d PV" % healed, Color("a3d4a0"))
		"shift":
			actor.shift = 3
			GameState.cue("release")
			await create_tween().tween_property(field, "flare", 1.0, 0.27).finished
			await create_tween().tween_property(field, "flare", 0.0, 0.63).finished
			field.show_effect(actor.cell, "Abismo", Color("dcb6ff"))
		"wait":
			field.show_effect(actor.cell, "Espera")
		_:
			actor.facing = target.cell - actor.cell
			var outcome := board.forecast(actor, target, skill, false)
			if skill == "combo":
				var partner := board.combo_partner(actor, false)
				if not partner.is_empty():
					partner.facing = target.cell - partner.cell
					field.lunge(partner, target.cell)
			await field.lunge(actor, target.cell, Rules.SKILLS[skill][4])
			if rng.randi_range(1, 100) <= outcome.chance:
				target.hp = maxi(0, target.hp - outcome.damage)
				if skill == "lamp": target.blind = true
				if skill == "abyss":
					for enemy in board.living(false):
						if enemy != target and board.distance(enemy.cell, target.cell) <= 1:
							var splash := maxi(1, int(outcome.damage * 0.55))
							enemy.hp = maxi(0, enemy.hp - splash)
							field.show_effect(enemy.cell, str(splash), Color("dcb6ff"))
				field.show_effect(target.cell, str(outcome.damage), Color("ffcf95"))
				GameState.cue("chain" if skill == "lamp" else "impact")
			else:
				field.show_effect(target.cell, "Errou")
	await get_tree().create_timer(0.16).timeout

func end_turn() -> void:
	if locked or finished: return
	if not board.orders.is_empty():
		await execute()
	if finished: return
	locked = true
	status.text = "Turno inimigo"
	refresh()
	var enemies := board.living(false)
	enemies.sort_custom(func(a: Dictionary, b: Dictionary): return a.speed > b.speed)
	for enemy in enemies:
		var choice: Dictionary = Brain.choose(board, enemy)
		match choice.type:
			"move":
				await field.walk(enemy, choice.route)
			"attack":
				var target: Dictionary = choice.target
				enemy.facing = target.cell - enemy.cell
				await field.lunge(enemy, target.cell)
				if enemy.kind == "binder":
					for ally in board.living(true):
						if board.distance(ally.cell, target.cell) <= 1: receive_hit(enemy, ally, true)
				else:
					receive_hit(enemy, target)
			"charge":
				enemy.charge = choice.cell
				field.show_effect(enemy.cell, "O selo pulsa", Color("ff8895"))
				GameState.cue("chain")
			"burst":
				for ally in board.living(true):
					if board.distance(ally.cell, choice.cell) <= 1: receive_hit(enemy, ally, false, 4)
				field.show_effect(choice.cell, "Ruptura", Color("ff8299"))
				GameState.cue("release")
				enemy.charge = Rules.NONE
		enemy.blind = false
		if resolve_battle(): return
		await get_tree().create_timer(0.16).timeout
	board.next_round()
	locked = false
	if not selected.is_empty() and selected.hp <= 0: selected = {}
	refresh()

func receive_hit(enemy: Dictionary, ally: Dictionary, bind := false, bonus := 0) -> void:
	if ally.dodge or (enemy.blind and rng.randf() < 0.48):
		ally.dodge = false
		field.show_effect(ally.cell, "Esquivou")
		return
	var rear := Vector2(enemy.cell - ally.cell).dot(Vector2(ally.facing)) < 0
	var guarding: bool = ally.guard and not rear
	var magic: bool = enemy.kind in ["watcher", "warden", "binder"] or bonus > 0
	var armor: int = ally.res if magic else ally.def
	var damage := maxi(1, enemy.atk + bonus + int(rear) - armor - (3 if guarding else 0))
	ally.hp = maxi(0, ally.hp - damage)
	ally.bound = bind and not guarding
	if bonus > 0: ally.guard = false
	field.show_effect(ally.cell, str(damage) + (" · bloqueio" if guarding else ""))
	if guarding and not magic and board.distance(ally.cell, enemy.cell) == 1 and ally.hp > 0:
		enemy.hp = maxi(0, enemy.hp - 2)
		field.show_effect(enemy.cell, "Contra 2")
	GameState.cue("impact")

func resolve_battle() -> bool:
	var won := board.living(false).is_empty()
	var lost := board.living(true).is_empty()
	if not won and not lost: return false
	if won:
		GameState.tonic_bonus = 0
	finished = true
	locked = false
	refresh()
	shade(Color("07060abc"))
	panel(Rect2(348, 223, 584, 274))
	label("VITÓRIA" if won else "DERROTA", Rect2(366, 247, 548, 67), 46, GOLD, true)
	label("A passagem está livre." if won else "Rávio não conseguiu prosseguir.", Rect2(365, 319, 550, 50), 23, IVORY, true)
	button("Prosseguir" if won else "Tentar novamente", Rect2(468, 391, 344, 47), func(): requested.emit(fight[2] if won else stage)).grab_focus()
	button("Menu principal", Rect2(527, 447, 226, 33), func(): requested.emit("title"))
	return true

func _input(event: InputEvent) -> void:
	if locked or finished: return
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(skills_box) or not board.orders.is_empty() or mode != "move":
			undo()
		else:
			requested.emit("title")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		keyboard_cursor = Rules.NONE
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_M: pick_mode("move")
			KEY_A: pick_mode("cut")
			KEY_D: plan("guard")
			KEY_C: plan("shift")
			KEY_X: execute()
			KEY_Z: undo()
			KEY_F: end_turn()
			KEY_Q: field.orientation = posmod(field.orientation - 1, 4)
			KEY_E: field.orientation = posmod(field.orientation + 1, 4)
			KEY_EQUAL, KEY_KP_ADD: field.magnification = minf(1.30, field.magnification + 0.1)
			KEY_MINUS, KEY_KP_SUBTRACT: field.magnification = maxf(0.75, field.magnification - 0.1)
			KEY_TAB:
				var allies := board.living(true)
				select_unit(allies[posmod(allies.find(selected) + 1, allies.size())])
			_: return
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if locked or finished: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		use_cell(field.pick(get_local_mouse_position()))
		return
	var step := Vector2i.ZERO
	if event.is_action_pressed("ui_right"): step.x = 1
	if event.is_action_pressed("ui_left"): step.x = -1
	if event.is_action_pressed("ui_down"): step.y = 1
	if event.is_action_pressed("ui_up"): step.y = -1
	if step != Vector2i.ZERO:
		if keyboard_cursor == Rules.NONE:
			keyboard_cursor = board.living(true)[0].cell
		else:
			keyboard_cursor += step
			keyboard_cursor.x = clampi(keyboard_cursor.x, 0, Rules.WIDTH - 1)
			keyboard_cursor.y = clampi(keyboard_cursor.y, 0, Rules.HEIGHT - 1)
	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		if keyboard_cursor == Rules.NONE: keyboard_cursor = board.living(true)[0].cell
		use_cell(keyboard_cursor)
