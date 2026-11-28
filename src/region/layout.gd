extends "res://src/region/scenery.gd"

const Route := preload("res://src/region/route.gd")
var interactions: Array[Dictionary] = []
var residents: Array[Dictionary] = []
var arrival := Vector2(1.35, 6.2)

func build_stage(stage: String, previous: String) -> void:
	if stage in Route.ROOMS:
		prepare(Rect2(-5.8, -4.3, 11.6, 8.6), stage)
		room(Route.ROOMS.find(stage))
	else:
		prepare(Rect2(-14.5, -11.5, 29, 23), stage)
		if stage == "village": village(previous)
		else: trail(Route.IDS.find(stage), previous)
	if workshop: workshop.finish()
	nav.build()

func trigger(id: String, point: Vector2, name: String, next := "", text := "") -> void:
	interactions.append({"id": id, "point": point, "name": name, "stage": next, "text": text})

func resident(id: String, skin: int, point: Vector2, points: Array, text: String, title: String) -> void:
	residents.append({"id": id, "skin": skin, "point": point, "stops": PackedVector2Array(points), "text": text, "name": title})

func height_at(stage: String, point: Vector2) -> float:
	if stage != "village": return 0.0
	if point.x < -12.65: return -0.56
	return minf(0.0, -0.42 + floorf((point.x + 12.65) / 0.40) * 0.14)

func village(previous: String) -> void:
	plane(Vector3(10.75, -0.065, 1.4), Vector2(44.4, 39.5), mats.soil)
	floor_area(nav.bounds, "stone", Rect2(-11.45, -11.5, 25.95, 23))
	var lane: StandardMaterial3D = material(Color("d2c4a4"), STONE)
	lane.uv1_scale = Vector3(9.0, 2.8, 1)
	plane(Vector3(1.40, 0.012, -0.46), Vector2(25.68, 6.8), lane)
	var square: StandardMaterial3D = material(Color("d1c6aa"), STONE, 2.9)
	plane(Vector3(1.65, 0.013, 3.0), Vector2(9.12, 7.4), square)
	for i in 16:
		var paving := box(Vector3(-2.8 + i * 0.59, 0.023, 6.57), Vector3(0.53, 0.047, 0.23), mats.wall)
		paving.rotation.y = (i % 3 - 1) * 0.025
	water(Vector3(-34.40, -0.92, -0.4), Vector2(40, 90))
	workshop.skiff(Vector3(-15.81, -0.88, 1.35))
	workshop.add_gulls()
	workshop.b.block(Vector3(-13.58, -0.70, 0), Vector3(1.88, 0.24, 23.1), workshop.m.edge)
	for j in 60:
		workshop.b.block(Vector3(-13.58, -0.59, -11.31 + j * 0.38), Vector3(1.86, 0.064, 0.365), workshop.m.plank, Vector3(0, sin(j * 7.3) * 0.014, 0), 0.16)
	for step in 3:
		var top := -0.42 + step * 0.14
		var x := -12.45 + step * 0.4
		workshop.b.block(Vector3(x, top - 0.24, 0), Vector3(0.41, 0.345, 23.1), workshop.m.stone)
		for j in 38:
			workshop.b.block(Vector3(x, top - 0.043, -11.20 + j * 0.606), Vector3(0.403, 0.087, 0.597), workshop.m.sill, Vector3.ZERO, 0.13)
	for j in 12:
		var z := -10.75 + j * 1.95
		workshop.b.block(Vector3(-14.24, -0.55, z), Vector3(0.20, 1.21, 0.21), workshop.m.edge, Vector3(0, sin(float(j)) * 0.14, 0))
		workshop.b.block(Vector3(-14.24, 0.045, z), Vector3(0.235, 0.09, 0.245), workshop.m.plank)
		if j < 11:
			workshop.trim(Vector3(-14.24, -0.095, z), Vector3(-14.24, -0.095, z + 1.95), 0.09, 0.12)
	var building_points := [Vector2(-8.4, -3.2), Vector2(-2.9, -4.1), Vector2(4.2, -4.7)]
	for i in 3:
		var at: Vector2 = building_points[i]
		var width: float = [4.8, 4.3, 5.5][i]
		building(at, width, 3.7, [3.37, 3.37, 3.49][i], i, Route.ROOMS[i])
		var step := Vector3(at.x, 0.08, at.y + 2.03)
		box(step, Vector3(1.74, 0.15, 0.43), mats.wall)
		var door_at := at + Vector2(0, 2.25)
		trigger(Route.ROOMS[i], door_at, Route.ROOM_NAMES[i], Route.ROOMS[i])
		flag(Vector3(at.x - width * 0.33, 1.7, at.y + 1.95))
		if previous == Route.ROOMS[i]: arrival = door_at + Vector2(0, 1)
	for data in [[Vector2(10.5, -6.9), 3.8, 3.6, 2.85, 1], [Vector2(-7.2, -8.65), 4.0, 3.4, 2.8, 0]]:
		building(data[0], data[1], data[2], data[3], data[4])
	for data in [[Vector2(-3.7, -12.4), 4.2, 4.0, 3.2, 1], [Vector2(1.2, -12.7), 4.3, 4.6, 3.6, 0], [Vector2(7.0, -13.1), 4.8, 4.6, 2.7, 0]]:
		building(data[0], data[1], data[2], data[3], data[4])
	workshop.stall(Vector3(7.6, 0, 1.8), 0)
	workshop.stall(Vector3(10.9, 0, 3.7), 1)
	workshop.awning(Vector3(-8.37, 1.85, -0.60), 2.65, 1.49, Color("a16b4d"), 3)
	for n in 28:
		var x := -10.8 + n * .77
		if x > -2.0 and x < 3.7: continue
		var z := 8.3 + sin(n * .61) * .37
		workshop.b.block(Vector3(x,.11,z), Vector3(.72,.28,.62), workshop.m.stone, Vector3(0,sin(float(n))*.12,0), .26)
		if n % 2 == 0: workshop.foliage(Vector3(x, .09, z + .37), 1.40, n)
	for n in 10:
		var x := -10.3 + n * 2.3
		workshop.jardiniere(Vector3(x,0,-.46 + sin(n * .78) * .38), .60 + (n % 3)*.09, n)
	for i in 5: grave(Vector2(10.7 + (i % 2) * 1.4, -1.9 - (i / 2) * 1.25))
	for i in 4:
		var at: Vector2 = [Vector2(-10.7, -6.5), Vector2(-4.2, 3.0), Vector2(6.45, -0.7), Vector2(12.3, 7.8)][i]
		workshop.tree(Vector3(at.x,0,at.y), 2.85 + (i % 2) * 0.45, i + 2)
	workshop.well(Vector3(0.6, 0, 2.0))
	for point in [Vector2(-11.7, -0.52), Vector2(-9.2, -0.27), Vector2(-12.8, 5.8), Vector2(9.1, 4.9), Vector2(-3.3, -1.87), Vector2(5.4, -1.9)]:
		var floor_y := height_at("village", point)
		workshop.barrel(Vector3(point.x, floor_y, point.y), 0.73)
		workshop.crate(Vector3(point.x + 0.51, height_at("village", point + Vector2(0.51,0)), point.y + 0.125), 0.46)
		block(Vector3(point.x, floor_y + 0.35, point.y), Vector3(0.71, 0.7, 0.61))
	for point in [Vector2(-4.18, 2.75), Vector2(6.5, -0.32), Vector2(-7.1, 7.3), Vector2(8.0, 7.12), Vector2(11.6, -4.15)]:
		workshop.masonry(Vector3(point.x, 0.11, point.y), 1.10, 2, 0.15, 0.61)
		workshop.foliage(Vector3(point.x, 0.23, point.y), 1.18, 2)
		block(Vector3(point.x, 0.23, point.y), Vector3(0.80, 0.46, 0.49))
	for i in 77:
		var x := -11.3 + fmod(i * 1.411, 22.1)
		var z := 6.79 + sin(i * 0.83) * 0.19
		workshop.b.block(Vector3(x, 0.02, z), Vector3(0.28 + i % 3 * 0.069, 0.042, 0.17 + i % 5 * 0.047), workshop.m.sill, Vector3(0, i * 0.27, 0), 0.18)
	trigger("well", Vector2(0.6, 2.0), "Poço da praça", "", "Uma inscrição raspada menciona peregrinos que levavam sal, óleo e correntes à torre.")
	trigger("port", Vector2(-13.0, 2.4), "Cais", "", "A maré tomou os dois barcos. Pela estrada, a torre ainda pode ser alcançada.")
	trigger("market", Vector2(7.6, 3.14), "Banca do mercado", "", "O vendedor deixou peixe salgado, corda e um bilhete para os viajantes.")
	trigger("cemetery", Vector2(9.68, -1.3), "Cemitério", "", "As lápides levam apenas sobrenomes. O padre riscou as datas da primeira ruína.")
	trigger("road", Vector2(13.1, -7.9), "Sair pela estrada", "pilgrim_road")
	for i in 5:
		var pos: Vector2 = [Vector2(-11.9, 2.9), Vector2(-6.4, 1.35), Vector2(0.55, 5.6), Vector2(6.1, 4.45), Vector2(12.7, -6.8)][i]
		var floor_y := height_at("village", pos)
		box(Vector3(pos.x, floor_y + 0.8, pos.y), Vector3(0.12, 1.6, 0.12), mats.wood)
		lantern(Vector3(pos.x, floor_y + 1.68, pos.y), 1.24)
	resident("companion", 0, Vector2(3.55, 4.55), [Vector2(3.5, 4.0), Vector2(5.4, 5.5), Vector2(2.1, 6.6)], "Ivo — A rota dos peregrinos ainda existe. Se você vai procurar a torre, eu sei onde a estrada começa.", "Ivo")
	resident("fish", 1, Vector2(-12.8, 3.9), [Vector2(-12.8, 1.2), Vector2(-8.3, 2.2), Vector2(-12.8, 5.7)], "Nélio — Minha barca não chega mais àquele costão. Pela terra, procure a capela depois do bosque.", "Nélio")
	residents[-1].style = "fisher"
	resident("priest", 2, Vector2(4.7, -1.68), [Vector2(3.4, 0.7), Vector2(4.18, -2.31), Vector2(6.1, 0.24), Vector2(8.6, -1.25)], "Frei Aurel — A torre nunca guiou navio algum. Suas janelas foram feitas para que nada saísse.", "Frei Aurel")
	residents[-1].style = "prior"
	residents[-1].door = "church"
	residents[-1].threshold = Vector2(4.18, -2.26)
	resident("vendor", 0, Vector2(8.8, 2.12), [Vector2(7.51, 2.86), Vector2(8.8, 2.7), Vector2(10.31, 4.82), Vector2(8.70, 2.10)], "Mara — A última cesta ainda tem maçãs.", "Mara")
	residents[-1].style = "vendor"
	resident("worker", 1, Vector2(6.92, 3.96), [Vector2(7.03, 3.20), Vector2(9.25, 3.93), Vector2(7.03, 5.23)], "Tomé — Só falta levar esta cesta para a banca.", "Tomé")
	residents[-1].style = "worker"
	resident("mariner", 2, Vector2(-10.0, 4.10), [Vector2(-11.67, 3.75), Vector2(-10.06, 1.0), Vector2(-8.39, -.78)], "Lia — Deixei o bote amarrado junto à escada.", "Lia")
	residents[-1].style = "mariner"
	residents[-1].door = "inn"
	residents[-1].threshold = Vector2(-8.39, -.78)
	if previous == "pilgrim_road": arrival = Vector2(12.35, -7.1)

func grave(point: Vector2) -> void:
	box(Vector3(point.x, 0.12, point.y), Vector3(0.55, 0.24, 1.04), mats.rock, true)
	box(Vector3(point.x, 0.44, point.y - 0.43), Vector3(0.36, 0.68, 0.13), mats.wall)

func room(which: int) -> void:
	if which == 0:
		workshop.tavern()
		trigger("outside", Vector2(0, 3.5), "Voltar à rua", "village")
		arrival = Vector2(0, 2.65)
		trigger("inn_book", Vector2(1.6, -1.9), "Livro de hóspedes", "", "Da última caravana, alguém anotou duas palavras na margem: capela quebrada.")
		resident("host", 1, Vector2(3.7, -1.45), [Vector2(3.3, -1.3), Vector2(2.5, 0.25), Vector2(4.5, -1.1)], "A casa serve sopa para quem volta do porto. Para os que voltam do bosque, acendo uma vela.", "Estalajadeiro")
		residents[-1].style = "host"
		return
	floor_area(nav.bounds)
	# Cutaway: the camera-facing walls remain open and the back wall provides depth.
	box(Vector3(0, 1.57, -4.18), Vector3(11.6, 3.15, 0.30), mats.wall)
	box(Vector3(-5.65, 0.73, -0.3), Vector3(0.30, 1.44, 7.9), mats.wall)
	box(Vector3(5.65, 0.87, -1.1), Vector3(0.30, 1.72, 6.0), mats.wall)
	for i in 5:
		box(Vector3(-4.6 + i * 2.3, 1.42, -3.98), Vector3(0.15, 2.80, 0.14), mats.wood)
	for y in [0.28, 0.96, 3.03]:
		box(Vector3(0, y, -3.98), Vector3(11.4, 0.12, 0.17), mats.wood)
	for x in [-3.45, 3.45]:
		box(Vector3(x, 2.08, -3.99), Vector3(0.70, 0.98, 0.07), mats.window)
		lantern(Vector3(x, 2.1, -3.65), 1.55)
	box(Vector3(0, 0.018, 2.0), Vector3(1.67, 0.03, 3.6), mats.rug)
	trigger("outside", Vector2(0, 3.5), "Voltar à rua", "village")
	arrival = Vector2(0, 2.65)
	match which:
		1:
			box(Vector3(-3.3, 0.54, -2.55), Vector3(2.45, 1.1, 1.42), mats.wall, true)
			box(Vector3(-3.3, 1.04, -2.10), Vector3(1.4, 0.43, 0.22), mats.flame)
			lantern(Vector3(-3.3, 1.03, -1.9), 2.20)
			box(Vector3(2.6, 0.47, -0.95), Vector3(0.80, 0.93, 0.64), mats.wood, true)
			box(Vector3(2.6, 0.98, -0.95), Vector3(1.26, 0.19, 0.46), mats.iron)
			trigger("tonic", Vector2(2.65, -0.05), "Estojo do ferreiro", "", "Um tônico de sal, guardado para quem toma a estrada.")
			trigger("forge", Vector2(-3.25, -1.46), "Forja", "", "A corrente mais grossa que já saiu desta forja nunca prendeu nenhum barco.")
			resident("smith", 1, Vector2(-1.35, -2.25), [Vector2(-1.25, -0.95), Vector2(-1.32, -2.27)], "Dário — Descobri tarde que meu pai moldava correntes para prender alguém vivo.", "Dário")
		2:
			for z in [-0.8, 0.55, 1.90]:
				for x in [-2.75, 2.75]:
					box(Vector3(x, 0.39, z), Vector3(2.65, 0.78, 0.43), mats.wood, true)
			box(Vector3(0, 0.65, -2.9), Vector3(2.95, 1.30, 0.84), mats.wall, true)
			lantern(Vector3(-0.85, 1.46, -2.85), 1.42)
			lantern(Vector3(0.85, 1.46, -2.85), 1.42)
			flag(Vector3(0, 2.38, -3.97))
			trigger("altar", Vector2(0, -2.2), "Altar angélico", "", "A oração pede que a prisão permaneça íntegra, mesmo que o prisioneiro sobreviva a todos os fiéis.")
			resident("acolyte", 2, Vector2(3.05, -2.3), [Vector2(3.3, -2.25), Vector2(1.7, -2.0)], "Acendo duas velas. Uma por nós, e outra por quem jamais vê a luz do dia.", "Acólito")


func trail(index: int, previous: String) -> void:
	plane(Vector3(0, -0.065, 0), Vector2(50, 47), mats.soil)
	floor_area(nav.bounds, "soil" if index < 4 else "rock")
	var road: StandardMaterial3D = mats.stone.duplicate()
	road.uv1_scale = Vector3(3.0, 9.0, 1)
	plane(Vector3(0, 0.016, 0), Vector2(5.15, 35.0), road)
	for i in 13:
		var sign_x := -1.0 if i % 2 else 1.0
		var x := sign_x * (4.6 + (i * 11 % 7) * 0.93)
		var z := -10.1 + (i * 29 % 19)
		if index <= 2:
			trees(Vector2(x, z), (2.1 if index == 1 else 3.45) + (i % 4) * 0.31, i)
		else:
			var height := 0.55 + (i * 7 % 6) * 0.43
			box(Vector3(x, height * 0.5, z), Vector3(1.0 + i % 4 * 0.42, height, 1.5), mats.rock, true)
	for i in 14:
		var x := (3.1 + (i * 47 % 17) * 0.72) * (-1 if i % 2 else 1)
		var z := 19.0 - i * 2.5
		var h := 0.31 + (i % 4) * 0.23
		box(Vector3(x, h * 0.45, z), Vector3(0.92 + i % 3 * 0.22, h, 0.84), mats.rock, true).rotation.y = i * 1.8
	if index == 3:
		for x in [-3.7, 3.7]:
			box(Vector3(x, 1.6, -0.9), Vector3(1.0, 3.2, 1.15), mats.wall, true)
			box(Vector3(x, 3.25, -0.9), Vector3(1.30, 0.19, 1.34), mats.wall)
		for side in [-1, 1]:
			box(Vector3(side * 4.6, 1.08, -3.25), Vector3(0.72, 2.15, 4.0), mats.wall, true)
	if index == 4:
		for i in 7:
			for x in [-5.3, 5.3]:
				box(Vector3(x, 1.25, -6.8 + i * 2.16), Vector3(2.13, 2.5 + cos(i) * 0.35, 2.04), mats.rock, true)
	if index == 5:
		tower(Vector2(0, -8.45))
		for x in [-3.9, 3.9]:
			box(Vector3(x, 1.65, -8), Vector3(1.14, 3.30, 1.48), mats.rock, true)
			lantern(Vector3(x, 2.1, -6.9), 0.86)
	for i in 3:
		var x := -2.46 if i % 2 else 2.46
		var z := 6.5 - i * 5.1
		box(Vector3(x, 0.54, z), Vector3(0.16, 1.08, 0.16), mats.wood)
		lantern(Vector3(x, 1.1, z), 0.91)
	arrival = Vector2(0, 8.8)
	var next: String = Route.IDS[index + 1] if index < 5 else "lighthouse"
	var previous_id: String = Route.IDS[index - 1]
	trigger("back", Vector2(0, 10), "Voltar · " + Route.NAMES[index - 1], previous_id)
	var gate := Vector2(0, -9.6 if index < 5 else -4.2)
	trigger("forward", gate, Route.NAMES[index + 1] if index < 5 else "Entrar na torre", next)
	if previous == next: arrival = gate + Vector2(0, 1.12)
	trigger("clue", Vector2(2.06, 1.25), ["", "Marco dos Peregrinos", "Árvore das cordas", "Pórtico da capela", "Guarda-corpo do desfiladeiro", "Marcas de contenção"][index], "", [
		"", "Ivo — As pedras têm letras viradas para dentro. Era para serem lidas na volta, de frente para o mar.",
		"Ivo — Este trecho não aparece nos mapas da igreja. Alguém apagou as árvores, mas não conseguiu apagar o caminho.",
		"Ivo — As dobradiças abriam para fora. A capela guardava alguma coisa aqui dentro.",
		"Ivo — Deixe o corrimão. A ferrugem é mais grossa que o ferro.",
		"Ivo — Olhe os arcos cegos. Não há lente, escada de vigia ou sala de faroleiro. Isto é uma prisão."
	][index])
