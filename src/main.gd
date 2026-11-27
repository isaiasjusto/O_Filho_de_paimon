extends Control

const GRID_W := 9
const GRID_H := 7
const TILE_W := 88
const TILE_H := 44
const GRID_ORIGIN := Vector2(640, 430)

var phase := "title"
var dialogue_index := 0
var turn_owner := "player"
var selected_cell := Vector2i(-1, -1)
var hovered_cell := Vector2i(-1, -1)
var action_mode := "move"
var message := ""
var message_timer := 0.0
var converged := false
var converged_turns := 0
var victory := false
var defeat := false

var player_units: Array = []
var enemies: Array = []

var dialogues: Array = [
	{"speaker":"MENINO", "text":"A entrada é proibida... mas a Igreja mente sobre este lugar."},
	{"speaker":"MENINO", "text":"Há mais de mil anos você aguarda, acorrentado no fundo do farol."},
	{"speaker":"FILHO DE PAIMON", "text":"E por que deveria acreditar em um menino em nome de sua própria liberdade?"},
	{"speaker":"MENINO", "text":"Meu desejo não é sua piedade. Quero que os arcanjos sintam medo."},
	{"speaker":"FILHO DE PAIMON", "text":"...Então que seja seu desejo. Quebrar correntes exige sangue."}
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	player_units = [
		make_unit("Paimon", 1, 5, true, 18, 7, "abyss"),
		make_unit("Rávio", 0, 4, true, 12, 5, "thunder")
	]
	enemies = [
		make_unit("Sentinela", 7, 1, false, 12, 4, "holy"),
		make_unit("Sentinela", 8, 3, false, 12, 4, "holy")
	]
	set_process(true)

func make_unit(unit_name: String, cx: int, cy: int, is_player: bool, hp: int, atk: int, element: String) -> Dictionary:
	return {"name":unit_name, "cell":Vector2i(cx, cy), "player":is_player, "hp":hp, "max_hp":hp, "atk":atk, "element":element, "acted":false, "defending":false}

func _process(delta: float) -> void:
	if message_timer > 0.0:
		message_timer -= delta
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if phase == "combat": return_to_title()
			elif phase != "title": phase = "title"
		if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			advance()
		if event.keycode == KEY_C and phase == "combat": toggle_convergence()
		if event.keycode == KEY_D and phase == "combat": defend_selected()
		if event.keycode == KEY_M and phase == "combat": action_mode = "move"
		if event.keycode == KEY_A and phase == "combat": action_mode = "attack"
	if event is InputEventMouseMotion:
		hovered_cell = screen_to_grid(event.position)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		handle_click(event.position)

func advance() -> void:
	match phase:
		"title":
			phase = "village"
		"village":
			phase = "lighthouse"
		"lighthouse":
			dialogue_index = 0
			phase = "dialogue"
		"dialogue":
			dialogue_index += 1
			if dialogue_index >= dialogues.size(): phase = "combat"
		"victory", "defeat":
			phase = "ending"

func handle_click(pos: Vector2) -> void:
	if phase == "title":
		if pos.y > 520: phase = "village"
	elif phase == "village": advance()
	elif phase == "lighthouse": advance()
	elif phase == "dialogue": advance()
	elif phase == "combat":
		if victory or defeat: return
		if pos.x > 1060:
			if pos.y > 430 and pos.y < 475: toggle_convergence()
			elif pos.y > 490 and pos.y < 535: action_mode = "move"
			elif pos.y > 550 and pos.y < 595: action_mode = "attack"
			elif pos.y > 610 and pos.y < 655: defend_selected()
			return
		if turn_owner != "player": return
		var cell := screen_to_grid(pos)
		if !inside_grid(cell): return
		if action_mode == "move": try_move(cell)
		else: try_attack(cell)

func return_to_title() -> void:
	phase = "title"
	victory = false
	defeat = false
	converged = false
	converged_turns = 0
	selected_cell = Vector2i(-1, -1)
	player_units = [make_unit("Paimon", 1, 5, true, 18, 7, "abyss"), make_unit("Rávio", 0, 4, true, 12, 5, "thunder")]
	enemies = [make_unit("Sentinela", 7, 1, false, 12, 4, "holy"), make_unit("Sentinela", 8, 3, false, 12, 4, "holy")]
	turn_owner = "player"

func try_move(cell: Vector2i) -> void:
	var unit: Dictionary = unit_at(cell, player_units)
	if !unit.is_empty():
		selected_cell = cell
		return
	if selected_cell == Vector2i(-1, -1):
		show_message("Selecione Paimon ou Rávio")
		return
	var unit2: Dictionary = unit_at(selected_cell, player_units)
	if unit2.is_empty() or unit2["acted"]: return
	var distance := absi(cell.x - selected_cell.x) + absi(cell.y - selected_cell.y)
	if distance <= (4 if converged and unit2["name"] == "Paimon" else 3) and unit_at(cell, enemies).is_empty():
		unit2["cell"] = cell
		unit2["acted"] = true
		selected_cell = cell
		show_message(unit2["name"] + " moveu-se")
		check_end_turn()
	else:
		show_message("Destino fora do alcance")

func try_attack(cell: Vector2i) -> void:
	if selected_cell == Vector2i(-1, -1):
		show_message("Selecione um aliado")
		return
	var attacker: Dictionary = unit_at(selected_cell, player_units)
	var target: Dictionary = unit_at(cell, enemies)
	if attacker.is_empty() or target.is_empty() or attacker["acted"]: return
	var dist := absi(attacker["cell"].x - target["cell"].x) + absi(attacker["cell"].y - target["cell"].y)
	if dist <= 2:
		var damage: int = attacker["atk"]
		if converged and attacker["name"] == "Paimon": damage += 7
		if attacker["element"] == "thunder": damage += 1
		target["hp"] -= damage
		attacker["acted"] = true
		show_message(attacker["name"] + " causou " + str(damage) + " de dano")
		if target["hp"] <= 0:
			enemies.erase(target)
			show_message("Um Guardião angelical caiu")
		check_end_turn()
	else:
		show_message("Alvo fora do alcance")

func defend_selected() -> void:
	if selected_cell == Vector2i(-1, -1):
		show_message("Selecione uma unidade")
		return
	var unit: Dictionary = unit_at(selected_cell, player_units)
	if !unit.is_empty():
		unit["defending"] = true
		unit["acted"] = true
		show_message(unit["name"] + " assumiu postura defensiva")
		check_end_turn()

func check_end_turn() -> void:
	var remaining := false
	for unit in player_units:
		if !unit["acted"]: remaining = true
	if !remaining:
		end_player_turn()

func end_player_turn() -> void:
	turn_owner = "enemy"
	await get_tree().create_timer(0.35).timeout
	enemy_phase()

func enemy_phase() -> void:
	for enemy in enemies:
		var target: Dictionary = nearest_unit(enemy, player_units)
		if target.is_empty(): continue
		var dist := absi(enemy["cell"].x - target["cell"].x) + absi(enemy["cell"].y - target["cell"].y)
		if dist <= 2:
			var damage: int = enemy["atk"]
			if target["defending"]:
				damage = maxi(1, damage - 3)
			target["hp"] -= damage
			show_message(enemy["name"] + " atacou " + target["name"] + " por " + str(damage))
		else:
			var direction: Vector2i = target["cell"] - enemy["cell"]
			var step := Vector2i(sign(direction.x), sign(direction.y))
			var candidate: Vector2i = enemy["cell"] + step
			if inside_grid(candidate) and unit_at(candidate, player_units).is_empty() and unit_at(candidate, enemies).is_empty():
				enemy["cell"] = candidate
		if check_defeat(): return
	turn_owner = "player"
	for unit in player_units:
		unit["acted"] = false
		unit["defending"] = false
	if converged:
		converged_turns -= 1
		if converged_turns <= 0:
			converged = false
			show_message("A Convergência se dissipou")
	check_victory()

func toggle_convergence() -> void:
	if converged:
		show_message("A manifestação já está ativa")
		return
	converged = true
	converged_turns = 3
	show_message("CONVERGÊNCIA: Abismo manifestado")

func check_victory() -> void:
	if enemies.is_empty():
		victory = true
		phase = "victory"

func check_defeat() -> bool:
	for unit in player_units:
		if unit["hp"] <= 0:
			player_units.erase(unit)
			break
	if player_units.is_empty():
		defeat = true
		phase = "defeat"
		return true
	return false

func nearest_unit(from: Dictionary, units: Array) -> Dictionary:
	var nearest := {}
	var best := 999
	for unit in units:
		var dist := absi(from["cell"].x - unit["cell"].x) + absi(from["cell"].y - unit["cell"].y)
		if dist < best:
			best = dist
			nearest = unit
	return nearest

func unit_at(cell: Vector2i, units: Array) -> Dictionary:
	for unit in units:
		if unit["cell"] == cell: return unit
	return {}

func inside_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_W and cell.y >= 0 and cell.y < GRID_H

func screen_to_grid(pos: Vector2) -> Vector2i:
	var local: Vector2 = pos - GRID_ORIGIN
	var gx: float = round((local.x / TILE_W) + (local.y / TILE_H))
	var gy: float = round((local.y / TILE_H) - (local.x / TILE_W))
	return Vector2i(int(gx), int(gy))

func grid_to_screen(cell: Vector2i) -> Vector2:
	return GRID_ORIGIN + Vector2((cell.x - cell.y) * TILE_W * 0.5, (cell.x + cell.y) * TILE_H * 0.5)

func show_message(text: String) -> void:
	message = text
	message_timer = 2.5

func absi(value: int) -> int:
	return absi(value) if false else abs(value)

func _draw() -> void:
	var colors := {
		"bg":Color("0b0d12"), "wine":Color("4b1022"), "gold":Color("b79a5a"),
		"night":Color("111827"), "blue":Color("263a57"), "white":Color("e7e1d5"),
		"dark_gold":Color("6f5b32"), "abyss":Color("19112b")
	}
	draw_rect(Rect2(Vector2.ZERO, size), colors["bg"])

	match phase:
		"title": draw_title(colors)
		"village": draw_village(colors)
		"lighthouse": draw_lighthouse(colors)
		"dialogue": draw_lighthouse(colors); draw_dialogue(colors)
		"combat": draw_combat(colors)
		"victory": draw_combat(colors); draw_end_panel(colors, "VITÓRIA", "Os Guardiões caíram. O Farol Esquecido despertou.")
		"defeat": draw_combat(colors); draw_end_panel(colors, "DERROTA", "As correntes ainda dominam o abismo.")
		"ending": draw_ending(colors)

func draw_title(c: Dictionary) -> void:
	for i in range(28):
		var px := (i * 137 + 43) % 1280
		var py := 90 + (i * 53) % 470
		draw_circle(Vector2(px,py), 2+(i%4), Color(0.55,0.58,0.68,0.10+(i%3)*0.025))
	for i in range(5):
		draw_line(Vector2(170+i*220,0),Vector2(80+i*260,720),Color(0.30,0.08,0.12,0.06),3)
	draw_colored_polygon([Vector2(395,610),Vector2(470,210),Vector2(640,85),Vector2(810,210),Vector2(885,610)], c["wine"])
	draw_colored_polygon([Vector2(470,610),Vector2(520,250),Vector2(640,125),Vector2(760,250),Vector2(810,610)], c["night"])
	draw_gothic_arch(Vector2(640,250),1.3,c["gold"])
	draw_line(Vector2(640,85),Vector2(640,610),c["gold"],4)
	draw_circle(Vector2(640,160),16,c["wine"])
	draw_chained_paimon(Vector2(640,570),1.25,c)
	var title_font := ThemeDB.fallback_font
	draw_rect(Rect2(245,120,790,115),Color(0.025,0.025,0.035,0.78),true)
	draw_line(Vector2(245,235),Vector2(1035,235),c["gold"],2)
	draw_string(title_font,Vector2(320,165),"O FILHO",HORIZONTAL_ALIGNMENT_LEFT,-1,62,c["white"])
	draw_string(title_font,Vector2(430,218),"DE PAIMON",HORIZONTAL_ALIGNMENT_LEFT,-1,58,c["gold"])
	draw_rect(Rect2(465,625,350,52),Color(0.06,0.05,0.08,0.92),true)
	draw_rect(Rect2(465,625,350,52),c["dark_gold"],false,2)
	draw_string(title_font,Vector2(515,660),"INICIAR  [ENTER]",HORIZONTAL_ALIGNMENT_LEFT,-1,26,c["gold"])
	draw_string(title_font,Vector2(20,690),"VERSÃO 0.1 • FAROL ESQUECIDO",HORIZONTAL_ALIGNMENT_LEFT,-1,16,c["blue"])

func draw_village(c: Dictionary) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(60,50),"PRÓLOGO — ALDEIA COSTEIRA",HORIZONTAL_ALIGNMENT_LEFT,-1,34,c["gold"])
	for i in range(7):
		var x := 80 + i * 170
		var y := 430 - (i % 3) * 35
		draw_colored_polygon([Vector2(x,y),Vector2(x+85,y),Vector2(x+42,y-55)],c["wine"])
		draw_rect(Rect2(x+15,y,55,90),c["night"])
		draw_rect(Rect2(x+38,y+30,12,60),c["gold"])
	for i in range(8):
		draw_circle(Vector2(900+i*40,320+i%2*30),28,Color(0.10,0.14,0.24,0.8))
	draw_person(Vector2(610,455),0.9,false,c)
	draw_string(ThemeDB.fallback_font,Vector2(410,620),"Uma aldeia costeira. Uma lei proíbe o farol.",HORIZONTAL_ALIGNMENT_LEFT,-1,22,c["white"])
	draw_string(ThemeDB.fallback_font,Vector2(530,665),"[ENTER] Seguir até o farol",HORIZONTAL_ALIGNMENT_LEFT,-1,18,c["gold"])

func draw_lighthouse(c: Dictionary) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(60,50),"O FAROL ESQUECIDO",HORIZONTAL_ALIGNMENT_LEFT,-1,34,c["gold"])
	draw_rect(Rect2(200,160,880,430),Color("080a0f"))
	draw_colored_polygon([Vector2(490,590),Vector2(620,150),Vector2(750,590)],c["night"])
	draw_colored_polygon([Vector2(555,590),Vector2(620,150),Vector2(685,590)],c["blue"])
	draw_gothic_arch(Vector2(620,515),1.0,c["gold"])
	draw_line(Vector2(620,150),Vector2(620,80),c["gold"],5)
	draw_circle(Vector2(620,75),18,c["wine"])
	draw_person(Vector2(430,530),0.8,false,c)
	draw_chained_paimon(Vector2(790,500),1.0,c)

func draw_dialogue(c: Dictionary) -> void:
	var d: Dictionary = dialogues[min(dialogue_index, dialogues.size()-1)]
	draw_rect(Rect2(80,560,1120,120),Color(0.04,0.05,0.08,0.96),true,2)
	draw_rect(Rect2(80,560,1120,120),Color(0.45,0.18,0.25,0.8),false,2)
	draw_string(ThemeDB.fallback_font,Vector2(110,590),d["speaker"],HORIZONTAL_ALIGNMENT_LEFT,-1,20,c["gold"])
	draw_string(ThemeDB.fallback_font,Vector2(110,630),d["text"],HORIZONTAL_ALIGNMENT_LEFT,-1,24,c["white"])
	draw_string(ThemeDB.fallback_font,Vector2(1080,665),"ENTER",HORIZONTAL_ALIGNMENT_LEFT,-1,14,c["gold"])

func draw_combat(c: Dictionary) -> void:
	for i in range(42):
		var x := (i * 173 + 19) % 1040
		var y := 95 + (i * 67) % 570
		draw_circle(Vector2(x,y),1.0+(i%3)*0.45,Color(0.72,0.76,0.82,0.08+(i%5)*0.025))
	draw_string(ThemeDB.fallback_font,Vector2(40,35),"FAROL — CAMPO CELESTIAL",HORIZONTAL_ALIGNMENT_LEFT,-1,26,c["gold"])
	draw_string(ThemeDB.fallback_font,Vector2(40,65),"Turno: " + ("ALIADO" if turn_owner=="player" else "INIMIGO"),HORIZONTAL_ALIGNMENT_LEFT,-1,17,c["white"])
	var floor_shadow := PackedVector2Array([grid_to_screen(Vector2i(0,0))+Vector2(-55,-20),grid_to_screen(Vector2i(GRID_W-1,0))+Vector2(55,-20),grid_to_screen(Vector2i(GRID_W-1,GRID_H-1))+Vector2(55,26),grid_to_screen(Vector2i(0,GRID_H-1))+Vector2(-55,26)])
	draw_colored_polygon(floor_shadow,Color(0.025,0.028,0.038,0.8))
	for y in range(GRID_H):
		for x in range(GRID_W):
			var cell := Vector2i(x,y)
			var center := grid_to_screen(cell)
			var pts := PackedVector2Array([center+Vector2(0,-22),center+Vector2(44,0),center+Vector2(0,22),center+Vector2(-44,0)])
			var tile_color: Color = c["night"]
			if (x+y)%2==0: tile_color = tile_color.lightened(0.045)
			if hovered_cell == cell: tile_color = c["blue"]
			if selected_cell == cell: tile_color = c["wine"]
			draw_colored_polygon(pts,tile_color)
			draw_polyline(pts + PackedVector2Array([pts[0]]),Color(0.46,0.44,0.36,0.55),1)
			if (x*3+y*5)%11==0:
				draw_line(center+Vector2(-20,4),center+Vector2(-8,9),c["gold"].darkened(0.55),1)
				draw_line(center+Vector2(-8,9),center+Vector2(2,4),c["gold"].darkened(0.55),1)
	if enemies.size()>0:
		for i in range(10):
			var pos := grid_to_screen(Vector2i((i*7)%GRID_W,(i*3+1)%GRID_H))+Vector2(0,-20)
			draw_rect(Rect2(pos.x-3,pos.y-18,6,36),Color(0.03,0.035,0.04,0.9),true)
			draw_line(pos+Vector2(-9,-18),pos+Vector2(9,-18),c["dark_gold"],2)
	for unit in player_units:
		draw_unit(unit,c)
	for unit in enemies:
		draw_unit(unit,c)
	draw_side_panel(c)
	if message_timer > 0:
		draw_rect(Rect2(320,30,640,44),Color(0.04,0.04,0.07,0.94),true)
		draw_string(ThemeDB.fallback_font,Vector2(340,59),message,HORIZONTAL_ALIGNMENT_LEFT,-1,20,c["gold"])

func draw_side_panel(c: Dictionary) -> void:
	draw_rect(Rect2(1058,18,204,684),Color(0.055,0.06,0.08,0.96),true)
	draw_rect(Rect2(1058,18,204,684),c["dark_gold"],false,2)
	draw_line(Vector2(1074,78),Vector2(1246,78),c["gold"],1)
	draw_string(ThemeDB.fallback_font,Vector2(1090,55),"COMANDOS",HORIZONTAL_ALIGNMENT_LEFT,-1,20,c["gold"])
	draw_status(1080,90,c)
	draw_button(1080,430,160,45,"C — CONVERGÊNCIA",c)
	draw_button(1080,490,160,45,"M — MOVER",c)
	draw_button(1080,550,160,45,"A — ATACAR",c)
	draw_button(1080,610,160,45,"D — DEFENDER",c)

func draw_status(x: int, y: int, c: Dictionary) -> void:
	var y2 := y
	for unit in player_units:
		draw_string(ThemeDB.fallback_font,Vector2(x,y2),unit["name"],HORIZONTAL_ALIGNMENT_LEFT,-1,18,c["white"])
		draw_rect(Rect2(x,y2+8,150,10),c["night"])
		draw_rect(Rect2(x,y2+8,150.0*unit["hp"]/unit["max_hp"],10),c["wine"])
		y2 += 70
	draw_string(ThemeDB.fallback_font,Vector2(x,260),"ESSÊNCIA: 1/7",HORIZONTAL_ALIGNMENT_LEFT,-1,16,c["gold"])
	if converged:
		draw_string(ThemeDB.fallback_font,Vector2(x,290),"ABISMO: " + str(converged_turns)+" turnos",HORIZONTAL_ALIGNMENT_LEFT,-1,16,c["blue"])

func draw_button(x: int, y: int, w: int, h: int, text: String, c: Dictionary) -> void:
	draw_rect(Rect2(x,y,w,h),Color(0.10,0.08,0.12,1),true)
	draw_rect(Rect2(x,y,w,h),c["dark_gold"],false,2)
	draw_string(ThemeDB.fallback_font,Vector2(x+12,y+28),text,HORIZONTAL_ALIGNMENT_LEFT,-1,15,c["gold"])

func draw_unit(unit: Dictionary, c: Dictionary) -> void:
	var pos := grid_to_screen(unit["cell"])
	draw_shadow_ellipse(pos+Vector2(0,22),Vector2(34,12),Color(0.02,0.02,0.035,0.75))
	if unit["player"]:
		if unit["name"] == "Paimon":
			draw_chained_paimon(pos,0.65,c)
		else:
			draw_person(pos,0.68,true,c)
	else:
		draw_guardian(pos,c)
	draw_rect(Rect2(pos.x-30,pos.y+31,60,7),c["night"])
	draw_rect(Rect2(pos.x-30,pos.y+31,60.0*unit["hp"]/unit["max_hp"],7),c["wine"])
	draw_rect(Rect2(pos.x-30,pos.y+31,60,7),c["dark_gold"],false,1)

func draw_shadow_ellipse(pos: Vector2, radius: Vector2, color: Color) -> void:
	draw_arc(pos,radius.x,0,TAU,24,color,radius.y)

func draw_person(pos: Vector2, scale: float, is_hero: bool, c: Dictionary) -> void:
	var s := scale
	draw_colored_polygon([pos+Vector2(-30*s,-18*s),pos+Vector2(-20*s,-66*s),pos+Vector2(20*s,-66*s),pos+Vector2(30*s,-18*s)],c["blue"])
	draw_colored_polygon([pos+Vector2(-24*s,-20*s),pos+Vector2(-48*s,28*s),pos+Vector2(-22*s,42*s)],c["wine"])
	draw_colored_polygon([pos+Vector2(24*s,-20*s),pos+Vector2(48*s,28*s),pos+Vector2(22*s,42*s)],c["wine"])
	draw_circle(pos+Vector2(0,-66*s),22*s,c["white"])
	draw_colored_polygon([pos+Vector2(-24*s,-72*s),pos+Vector2(0,-92*s),pos+Vector2(24*s,-72*s),pos+Vector2(18*s,-58*s),pos+Vector2(-18*s,-58*s)],c["night"])
	draw_circle(pos+Vector2(-7*s,-66*s),2*s,c["wine"])
	draw_circle(pos+Vector2(7*s,-66*s),2*s,c["wine"])
	draw_rect(Rect2(pos.x-22*s,pos.y-14*s,44*s,38*s),c["night"])
	draw_line(pos+Vector2(-15*s,22*s),pos+Vector2(-20*s,48*s),c["gold"],5*s)
	draw_line(pos+Vector2(15*s,22*s),pos+Vector2(20*s,48*s),c["gold"],5*s)
	draw_line(pos+Vector2(20*s,-30*s),pos+Vector2(55*s,35*s),c["gold"],5*s)
	draw_colored_polygon([pos+Vector2(48*s,18*s),pos+Vector2(68*s,44*s),pos+Vector2(48*s,50*s)],c["wine"])

func draw_chained_paimon(pos: Vector2, scale: float, c: Dictionary) -> void:
	var s := scale
	if converged:
		for i in range(6):
			var angle := i*TAU/6.0
			draw_circle(pos+Vector2(cos(angle)*38*s,sin(angle)*28*s-50*s),3*s,c["blue"])
	draw_colored_polygon([pos+Vector2(-34*s,-36*s),pos+Vector2(-18*s,-78*s),pos+Vector2(18*s,-78*s),pos+Vector2(34*s,-36*s),pos+Vector2(48*s,42*s),pos+Vector2(-48*s,42*s)],c["night"])
	draw_colored_polygon([pos+Vector2(-28*s,-70*s),pos+Vector2(28*s,-70*s),pos+Vector2(22*s,-48*s),pos+Vector2(-22*s,-48*s)],c["abyss"])
	draw_circle(pos+Vector2(0,-78*s),24*s,c["abyss"])
	draw_circle(pos+Vector2(-9*s,-82*s),3*s,c["wine"])
	draw_circle(pos+Vector2(9*s,-82*s),3*s,c["wine"])
	draw_colored_polygon([pos+Vector2(-28*s,-24*s),pos+Vector2(-50*s,-8*s),pos+Vector2(-38*s,48*s),pos+Vector2(-18*s,35*s)],c["wine"])
	draw_colored_polygon([pos+Vector2(28*s,-24*s),pos+Vector2(50*s,-8*s),pos+Vector2(38*s,48*s),pos+Vector2(18*s,35*s)],c["wine"])
	draw_line(pos+Vector2(-20*s,-18*s),pos+Vector2(-58*s,48*s),c["gold"],4*s)
	draw_line(pos+Vector2(-58*s,48*s),pos+Vector2(-38*s,58*s),c["gold"],4*s)
	draw_colored_polygon([pos+Vector2(24*s,-18*s),pos+Vector2(72*s,20*s),pos+Vector2(88*s,68*s),pos+Vector2(48*s,56*s),pos+Vector2(30*s,22*s)],c["abyss"])
	draw_line(pos+Vector2(26*s,-18*s),pos+Vector2(78*s,62*s),c["gold"],3*s)

func draw_guardian(pos: Vector2, c: Dictionary) -> void:
	draw_colored_polygon([pos+Vector2(-32,-25),pos+Vector2(-18,-62),pos+Vector2(18,-62),pos+Vector2(32,-25),pos+Vector2(38,42),pos+Vector2(-38,42)],c["night"])
	draw_circle(pos+Vector2(0,-66),20,c["white"])
	draw_colored_polygon([pos+Vector2(-22,-82),pos+Vector2(-12,-112),pos+Vector2(0,-92),pos+Vector2(12,-112),pos+Vector2(22,-82)],c["gold"])
	draw_circle(pos+Vector2(-7,-67),2,c["wine"])
	draw_circle(pos+Vector2(7,-67),2,c["wine"])
	draw_colored_polygon([pos+Vector2(-25,-18),pos+Vector2(-48,25),pos+Vector2(-32,52)],c["gold"])
	draw_colored_polygon([pos+Vector2(25,-18),pos+Vector2(48,25),pos+Vector2(32,52)],c["gold"])
	draw_line(pos+Vector2(28,-20),pos+Vector2(62,45),c["blue"],5)
	draw_colored_polygon([pos+Vector2(54,32),pos+Vector2(68,44),pos+Vector2(58,58)],c["gold"])
	draw_arc(pos+Vector2(0,-76),25,PI*0.15,PI*0.85,20,c["white"],2)

func draw_gothic_arch(pos: Vector2, scale: float, color: Color) -> void:
	draw_arc(pos+Vector2(0,35*scale),70*scale,PI,TAU,32,color,8*scale)
	draw_line(pos+Vector2(-70*scale,35*scale),pos+Vector2(-70*scale,150*scale),color,8*scale)
	draw_line(pos+Vector2(70*scale,35*scale),pos+Vector2(70*scale,150*scale),color,8*scale)

func draw_end_panel(c: Dictionary, title: String, subtitle: String) -> void:
	draw_rect(Rect2(300,250,680,220),Color(0.05,0.05,0.08,0.96),true)
	draw_rect(Rect2(300,250,680,220),c["gold"],false,3)
	draw_string(ThemeDB.fallback_font,Vector2(520,330),title,HORIZONTAL_ALIGNMENT_LEFT,-1,44,c["gold"])
	draw_string(ThemeDB.fallback_font,Vector2(360,390),subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,18,c["white"])
	draw_string(ThemeDB.fallback_font,Vector2(510,440),"ENTER para continuar",HORIZONTAL_ALIGNMENT_LEFT,-1,16,c["gold"])

func draw_ending(c: Dictionary) -> void:
	draw_rect(Rect2(120,120,1040,480),c["night"])
	draw_string(ThemeDB.fallback_font,Vector2(300,210),"O PROTEGIDO LIBERTOU O FAROL",HORIZONTAL_ALIGNMENT_LEFT,-1,34,c["gold"])
	draw_string(ThemeDB.fallback_font,Vector2(250,300),"Mas Paimon ainda não se tornou a arma que o menino deseja.",HORIZONTAL_ALIGNMENT_LEFT,-1,20,c["white"])
	draw_string(ThemeDB.fallback_font,Vector2(300,360),"Ao norte, uma tempestade celebra o nome de um arcanjo.",HORIZONTAL_ALIGNMENT_LEFT,-1,20,c["white"])
	draw_chained_paimon(Vector2(640,540),0.8,c)
	draw_string(ThemeDB.fallback_font,Vector2(520,650),"FIM DO PRÓLOGO",HORIZONTAL_ALIGNMENT_LEFT,-1,24,c["gold"])
