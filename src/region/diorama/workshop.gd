extends RefCounted

const Library := preload("res://src/region/diorama/mesh_batch.gd")
const CLOTH := preload("res://assets/aldeia_cloth.gdshader")
const PLASTER := preload("res://assets/aldeia_plaster.gdshader")
const INN_GLASS := Color("e1bb83")
var host: Node3D
var b
var m := {}
var lit_panes: Array[StandardMaterial3D] = []
var birds: Array[Node3D] = []

func _init(world: Node3D) -> void:
	host = world
	b = Library.new(host)
	m.mortar = surface("726761", "stone", 1.40, 0.91)
	m.stone = surface("d0c3ae", "limestone", 0.83, 0.88)
	m.sill = surface("a2a39a", "limestone", 0.85, 0.82)
	m.wood = surface("b79876", "oak", 0.83, 0.78)
	m.edge = surface("8d725d", "oak", 0.92, 0.83)
	m.plank = surface("d2ac87", "oak", 0.94, 0.77)
	m.floorboard = surface("a59b88", "oak", .97, .82)
	m.shutter = surface("506253", "wood", 0.88, 0.79)
	m.plaster = [plaster("c09e7b"), plaster("c0ae91"), plaster("9ca59e")]
	m.roof = [surface("d5b297", "terracotta", 0.90, 0.82), surface("517b78", "limestone", 0.80, 0.73), surface("566676", "limestone", 0.76, 0.75)]
	m.paving = [surface("938a80", "limestone", .86), surface("7e8683", "limestone", .87), surface("877c6a", "limestone", .91)]
	m.clasp = surface("6e725f", "", 1.0, .64)
	m.iron = surface("415157", "", 1.0, 0.50)
	m.brass = surface("a86e3a", "", 1.0, 0.43)
	m.cloth = surface("783c47", "rug", 1.1)
	m.fire = surface("e99546")
	m.fire.emission_enabled = true
	m.fire.emission = Color("ffa955")
	m.fire.emission_energy_multiplier = 2.2
	m.lantern = surface("d8aa6d", "", 1.0, .46)
	m.lantern.emission_enabled = true
	m.lantern.emission = Color("f1bd77")
	m.lantern.emission_energy_multiplier = .79
	m.stained_blue = surface("4e797c")
	m.stained_green = surface("77958a")
	m.stained_gold = surface("c38b51")
	for glass in [m.stained_blue,m.stained_green,m.stained_gold]:
		glass.emission_enabled = true
		glass.emission = glass.albedo_color
		glass.emission_energy_multiplier = .51
	m.greens = [surface("637642"), surface("546b3c"), surface("859457"), surface("3d5b42")]
	for leaf in m.greens: leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.blossoms = [surface("bc736c"), surface("d6b481"), surface("a4829e")]

func plaster(tint: String) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = PLASTER
	result.set_shader_parameter("base", Color(tint))
	return result

func surface(tint: String, texture := "", tiling := 1.0, roughness := 0.85) -> StandardMaterial3D:
	var map: Texture2D = null
	if texture == "stone": map = preload("res://assets/art/stone.png")
	elif not texture.is_empty(): map = host.optional_texture(texture)
	if texture in ["limestone", "oak", "terracotta"]:
		map = load("res://assets/art/aldeia_material_%s.png" % texture)
	var mat: StandardMaterial3D = host.material(Color(tint), map, tiling)
	mat.roughness = roughness
	mat.vertex_color_use_as_albedo = true
	return mat

func masonry(origin: Vector3, span: float, rows: int, height: float, depth: float) -> void:
	for row in rows:
		var count := maxi(1, roundi(span / 0.43))
		var spacing := span / count
		var x := -span * 0.5
		for i in range(count + 1):
			var width := (spacing * 0.5 if (i == 0 or i == count) and row % 2 else spacing)
			if x + width > span * 0.5 + 0.001: break
			b.block(origin + Vector3(x + width * 0.5, row * height, b.random.randf_range(-0.018, 0.022)), Vector3(maxf(0.06, width - 0.025), height - 0.018, depth), m.stone)
			x += width

func trim(a: Vector3, to: Vector3, width := 0.16, depth := 0.18) -> void:
	b.beam(a, to, Vector2(width, depth), m.edge)

func wall_section(pos: Vector3, size: Vector3, kind: int) -> void:
	if size.x < 0.02 or size.y < 0.02: return
	b.block(pos, size, m.plaster[kind], Vector3.ZERO, 0.055)

func module(key: String, at: Vector3, scale := Vector3.ONE) -> void:
	var asset := load("res://assets/art/aldeia_models/%s.glb" % key) as PackedScene
	var node := asset.instantiate() as Node3D
	host.add_child(node)
	node.position = at
	node.scale = scale

func jardiniere(at: Vector3, scale := 1.0, seed := 0) -> void:
	for tier in 4:
		var profile := [0.52, 0.45, 0.58, 0.65]
		b.add("cylinder", at + Vector3.UP * (.055 + tier * .105) * scale, Vector3(profile[tier], .111, profile[tier]) * scale, m.sill if tier % 3 == 0 else m.roof[0])
	foliage(at + Vector3.UP * (.39 * scale), scale * .74, seed)

func square_paving() -> void:
	for row in 19:
		var z := -0.91 + row * .405
		for col in 40:
			var x := -9.92 + col * .48 + (row % 2) * .24
			var limit := 6.05 - .14 * absf(x - .50)
			if z > limit + sin(x*.66)*.61: continue
			var weather := sin(col*2.51 + row*1.42)
			b.block(Vector3(x + weather*.014, -.021 + weather*.006, z), Vector3(.461,.091,.381), m.paving[posmod(col * 17 + row * 29,3)], Vector3(0,weather*.045,weather*.025), .18)
	for row in 6:
		for col in 16:
			var x := -4.12 + col * .56
			var z := 6.73 + row * .39 + sin(x * .67) * .65
			if (row + col * 3) % 11 < row: continue
			b.block(Vector3(x,.009,z), Vector3(.49,.064,.34), m.paving[(row+col)%3], Vector3(0,.074*cos(float(col)),0), .24)

func verge(at: Vector3, length: float) -> void:
	for i in roundi(length / .29):
		var x := -length*.5 + i*.29
		var z := sin(i*2.615)*.51 + sin(i*.61)*.31
		var pos := at + Vector3(x,.015,z)
		for blade in 12:
			var angle := blade * 2.4 + i
			var spread := Vector3(cos(angle) * .14, 0, sin(angle) * .14)
			var size := .09 + (.065 * sin(blade * 7.24 + i))
			b.add("leaf", pos + spread + Vector3.UP*.108, Vector3(.048,.18,.31+size), m.greens[(i+blade)%4], Vector3(1.13, angle, .52))
		if i % 8 == 0:
			b.add("seed", pos + Vector3(.10,.050,.14), Vector3(.28,.16,.19), m.sill, Vector3(0,i*.74,0))

func frontage(origin: Vector3, width: float, depth: float, height: float, kind: int) -> void:
	var front := origin + Vector3(0, 0, depth * .5)
	match kind:
		0:
			module("tavern_sign", front + Vector3(-width * .39, 2.05, .15))
			var oriel := front + Vector3(.82, height - .42, .33)
			b.block(oriel + Vector3(-.51,0,-.11), Vector3(.13, .98, .55), m.plaster[0])
			b.block(oriel + Vector3(.51,0,-.11), Vector3(.13, .98, .55), m.plaster[0])
			pane(oriel + Vector3(0, .08, .26), .94, .66, .095, INN_GLASS)
			for x in [-.49,.49]:
				trim(oriel + Vector3(x, -.76, -.31), oriel + Vector3(x, -.51, .24), .13, .13)
			b.block(oriel+Vector3(0,-.44,.04), Vector3(1.17,.13,.80), m.edge)
			roof(oriel + Vector3(0,.48,.01), 1.35, .95, .48, 0)
			for x in [-1.68, 1.63]:
				jardiniere(front + Vector3(x, .025, .50), .92, roundi(x) + 4)
		1:
			module("merchant_gallery", front + Vector3(.12, 2.19, .06), Vector3(1.04, 1.0, 1.0))
			for x in [-1.02, 0.96]:
				pane(front + Vector3(x, 2.68, .065), .60, .64, .075, Color("bba989"))
				jardiniere(front + Vector3(x * 1.24, 2.31, .47), .65, roundi(x) + 2)
			awning(front + Vector3(.32, 1.77, .64), 2.7, 1.08, Color("63766c"), 6)
			for x in [-1.90, 1.86]:
				var post := front + Vector3(x,0,.89)
				b.block(post + Vector3.UP*.14, Vector3(.26,.28,.27), m.stone)
				trim(post + Vector3.UP*.24, post + Vector3.UP*1.87, .15, .16)
				trim(post + Vector3.UP*1.57, post + Vector3(-signf(x)*.37,1.87,0), .12, .13)
			b.block(front + Vector3(-width*.40, 1.48, .38), Vector3(.35,.34,.078), m.iron)
			b.add("cylinder", front + Vector3(-width*.40, 1.49, .43), Vector3(.18,.045,.18), m.brass, Vector3(PI*.5,0,0))

func chapel(point: Vector2) -> void:
	var front := Vector3(point.x, .42, point.y + 1.85)
	for c in 2:
		for i in 13:
			var x := (i-6.0)*.425 + (c-.5)*.09
			b.block(front+Vector3(x,-.305+c*.176,.055), Vector3(.415,.169,.38), m.paving[(i+c)%3])
	for step in 3:
		var lip := float(step)*.27
		var top := .39-float(step)*.128
		for slab in 6:
			b.block(front+Vector3((slab-2.5)*.38,top-.50,.265+lip), Vector3(.372,.225,.42), m.stone)
	for i in 16:
		var y := (i+.5)*.203
		for side in [-1.0,1.0]:
			var x := .88 + pow(float(i)/16.0,8.0)*.18
			b.block(front+Vector3(side*x,y,-.10), Vector3(.50,.192,.41), m.paving[(i+int(side)+1)%3],Vector3(0,0,.009*sin(i)),.18)
		if i > 8:
			b.block(front+Vector3(0,y,-.11), Vector3(1.27,.192,.34), m.stone)
	for axis in [-1.0,1.0]:
		var aisle := front+Vector3(axis*1.87,0,-.21)
		for row in 11:
			var y := (row+.5)*.203
			for col in 4:
				var x := (col-1.5)*.49
				b.block(aisle+Vector3(x,y,0),Vector3(.485,.198,.31),m.paving[(row+col)%3],Vector3.ZERO,.18)
		lancet(aisle+Vector3(axis*.10,.47,.19), .33, 1.26)
		b.block(aisle+Vector3(0,2.22,-1.52), Vector3(2.03,.23,3.82), m.sill, Vector3(0,0,axis*-.23))
		for col in 8:
			for row in 12:
				var distance := (col+.5)*.264-1.03
				b.block(aisle+Vector3(distance,2.395-axis*distance*.23,-3.46+(row+.5)*.328), Vector3(.319,.07,.35), m.roof[2], Vector3(0,0,-axis*.23),.19)
		# Squared buttresses are battered and capped separately from the aisle.
		for z in [-.03,-1.61,-3.16]:
			for i in 8:
				b.block(front+Vector3(axis*2.73, (i+.5)*.245, z), Vector3(.49-i*.029,.234,.66-i*.035), m.stone)
			b.block(front+Vector3(axis*2.73,2.04,z),Vector3(.37,.14,.50),m.sill,Vector3(0,0,.08*axis))
		# Side walls catch grazing light and carry their own courses and piers.
		for row in 10:
			for col in 9:
				var at := front+Vector3(axis*2.61,(row+.5)*.207,-.21-col*.433)
				b.block(at,Vector3(.17,.195,.414),m.paving[(row+col)%3])
		var sill := front+Vector3(axis*2.71,.37,-1.10)
		b.block(sill,Vector3(.24,.13,.71), m.sill)
	roof(front+Vector3(0,3.21,-1.72), 2.63, 4.20, 1.43, 2)
	b.add("gable", front+Vector3(0,3.94,.065), Vector3(2.29,1.48,.23), m.stone)
	arched(front + Vector3(0,.035,.27), .58, .88, .21, false)
	door("church",front+Vector3(0,.02,.195),1.26,1.63)
	b.block(front+Vector3(0,.95,.28),Vector3(1.10,.112,.09),m.edge,Vector3(0,0,.05))
	b.block(front+Vector3(.23,.87,.342),Vector3(.112,.148,.065),m.clasp)
	rose_window(front+Vector3(0,2.60,.13))
	module("chapel_tower",front+Vector3(.82,2.76,-2.84),Vector3(.86,.93,.86))
	host.block(front+Vector3(0,1.38,-1.85), Vector3(5.45,3.35,3.72))

func lancet(at: Vector3, radius: float, height: float) -> void:
	for i in 7:
		var x := (i-3.0)*radius*.282
		var y := height * (1.0 - pow(absf(x)/radius,2.0)*.53)
		var glass: Material = [m.stained_blue, m.stained_gold, m.stained_green][(i+1)%3]
		b.block(at+Vector3(x,y*.5,.029),Vector3(radius*.242,y,.056),glass,Vector3.ZERO,0)
		for j in 3:
			b.block(at+Vector3(x,y*(j+.65)/3.3,.067),Vector3(radius*.26,.023,.028),m.iron)
	for side in [-1.0,1.0]:
		var previous := at+Vector3(side*radius,0,.11)
		for i in range(1,7):
			var t := i/6.0
			var next := at+Vector3(side*radius*(1.0-pow(t,4.1)),height*t,.11)
			b.beam(previous,next,Vector2(.103,.138),m.sill)
			previous=next
	b.block(at+Vector3(0,-.02,.11),Vector3(radius*2.6,.093,.23),m.sill)

func rose_window(at: Vector3) -> void:
	b.add("cylinder",at,Vector3(.99,.15,.99),m.iron,Vector3(PI*.5,0,0))
	for i in 16:
		var t := i * TAU / 16.0
		var radial := Vector3(cos(t),sin(t),0)
		b.block(at+radial*.47+Vector3(0,0,.082),Vector3(.14,.195,.14),m.sill,Vector3(0,0,t))
		if i%2 == 0:
			b.add("seed",at+radial*.26+Vector3(0,0,.102),Vector3(.144,.18,.058),m.stained_gold if i%4==0 else m.stained_blue,Vector3(0,0,t))
			b.beam(at+Vector3(0,0,.115),at+radial*.37+Vector3(0,0,.115),Vector2(.033,.038),m.sill)
	b.add("seed",at+Vector3(0,0,.135),Vector3(.158,.158,.105),m.stained_green)

func pane(center: Vector3, width: float, height: float, depth := 0.070, hue := Color("fbc98d")) -> void:
	var material := surface(hue.to_html(false), "", 1.0, 0.35)
	material.emission_enabled = true
	material.emission = hue
	material.emission_energy_multiplier = 0.64
	lit_panes.append(material)
	b.block(center, Vector3(width, height, depth), material)
	for x in [-1.0, 1.0]:
		b.block(center + Vector3(x * (width * 0.5 + 0.011), 0, 0.035), Vector3(0.092, height + 0.15, 0.19), m.wood)
	for y in [-1.0, 1.0]:
		b.block(center + Vector3(0, y * (height * 0.5 + 0.012), 0.041), Vector3(width + 0.13, 0.104, 0.19), m.wood)
	b.block(center + Vector3(0, 0, 0.081), Vector3(0.055, height, 0.09), m.edge)
	b.block(center + Vector3(0, height * 0.03, 0.081), Vector3(width, 0.054, 0.09), m.edge)
	b.block(center + Vector3(0, -height * 0.5 - 0.10, 0.12), Vector3(width + 0.24, 0.15, 0.33), m.sill)

func lantern_case(at: Vector3) -> void:
	b.add("cylinder", at, Vector3(.153,.224,.153), m.lantern)
	for i in 6:
		var angle := TAU * i / 6.0
		b.block(at + Vector3(sin(angle)*.076,0,cos(angle)*.076), Vector3(.026,.232,.025), m.iron)
	for y in [-.125,.122]:
		b.add("cylinder", at + Vector3.UP*y, Vector3(.207,.051,.207), m.iron)
	b.add("seed", at + Vector3.UP*.153, Vector3(.14,.095,.14), m.iron)
	b.add("seed", at + Vector3.UP*.207, Vector3(.045,.078,.045), m.brass)

func arched(origin: Vector3, radius: float, spring: float, thickness: float, stained: bool) -> void:
	var stone: Material = m.sill
	for side in [-1.0, 1.0]:
		for i in maxi(1, ceili(spring / 0.24)):
			var size := spring / maxi(1, ceili(spring / 0.24))
			b.block(origin + Vector3(side * (radius + thickness * 0.42), (i + 0.5) * size, 0.015), Vector3(thickness, size - 0.024, 0.27), stone)
	for i in 11:
		var angle := (i + 0.5) * PI / 11.0
		var extra := 1.24 if i == 5 else 1.0
		var r := radius + thickness * 0.47
		var y := spring + sin(angle) * r * 1.16
		b.block(origin + Vector3(cos(angle) * r, y, 0.027), Vector3(thickness * extra, r * PI / 11.0 + 0.005, 0.27), stone, Vector3(0, 0, angle))
	if stained:
		for i in 5:
			var x := (i - 2) * radius * 0.37
			var max_y := spring + sqrt(maxf(0.0, radius * radius - x * x)) * 0.94
			pane(origin + Vector3(x, max_y * 0.49, -0.085), radius * 0.32, max_y * 0.98, 0.06, [Color("ef9b5f"), Color("e8c98a"), Color("a1c0a8")][i % 3])

func shell(point: Vector2, width: float, depth: float, height: float, kind: int, door_id := "") -> void:
	var origin := Vector3(point.x, 0, point.y)
	var front := origin + Vector3(0, 0, depth * 0.5)
	var structural_height := height - 0.48
	var thickness := 0.22
	var entry_width := width * 0.24
	var entrance := 1.40
	var ledge := 0.41
	host.block(origin + Vector3.UP * height * 0.5, Vector3(width, height, depth))
	for sign_x in [-1.0, 1.0]:
		b.block(origin + Vector3(sign_x * (width * 0.5 - 0.08), height * 0.5, 0), Vector3(0.18, height, depth), m.plaster[kind], Vector3.ZERO, 0.0)
		for along in [-0.43, -0.06, 0.36]:
			var column := origin + Vector3(sign_x * (width * 0.5 + 0.025), 0.25, depth * along)
			trim(column, column + Vector3.UP * (height - 0.18), 0.15, 0.16)
		for row in 2:
			for i in roundi(depth / 0.43):
				b.block(origin + Vector3(sign_x * (width * 0.5), 0.11 + row * 0.18, -depth * 0.5 + (i + 0.60) * 0.42), Vector3(0.27, 0.169, 0.402), m.stone)
	b.block(origin + Vector3(0, height * 0.5, -depth * 0.5), Vector3(width, height, 0.22), m.plaster[kind])
	# Leave actual openings at street level between piers; panes and doors sit behind the frame.
	var opening := maxf(0.50, width * 0.18)
	for side in [-1.0, 1.0]:
		var start := entry_width * 0.5
		var length := width * 0.5 - start
		var win := front + Vector3(side * (start + length * 0.54), 1.33, 0)
		var window_y := 0.93
		win.y = window_y
		var frame_h := 0.72
		var bounds := [start, absf(win.x - front.x) - opening * 0.5, absf(win.x - front.x) + opening * 0.5, width * 0.5]
		for pair in [Vector2(bounds[0], bounds[1]), Vector2(bounds[2], bounds[3])]:
			wall_section(front + Vector3(side * (pair.x + pair.y) * 0.5, (height + ledge) * 0.5, 0), Vector3(pair.y - pair.x, height - ledge, thickness), kind)
		var under := window_y - frame_h * 0.5
		var above := window_y + frame_h * 0.5
		wall_section(Vector3(win.x, (under + ledge) * 0.5, front.z), Vector3(opening, under - ledge, thickness), kind)
		wall_section(Vector3(win.x, (height + above) * 0.5, front.z), Vector3(opening, height - above, thickness), kind)
		pane(win - Vector3(0, 0, 0.035), opening, frame_h)
		if not door_id.is_empty():
			for leaf in [-1.0, 1.0]:
				var shutter := win + Vector3(leaf * (opening * 0.5 + 0.095), 0, 0.17)
				b.block(shutter, Vector3(0.17, frame_h * 0.92, 0.07), m.shutter, Vector3(0, leaf * 0.18, 0))
				for slat in 6:
					b.block(shutter + Vector3(0, (slat - 2.5) * 0.087, 0.039), Vector3(0.15, 0.032, 0.045), m.shutter)
		masonry(front + Vector3(side * (start + length * 0.5), 0.106, 0.035), length, 2, 0.19, 0.29)
		var outer := front + Vector3(side * (width * 0.5 - 0.13), ledge, 0.115)
		trim(outer, outer + Vector3.UP * structural_height, 0.19, 0.21)
		if kind == 0:
			trim(outer + Vector3(0, height * 0.52, 0), front + Vector3(side * entry_width * 0.55, height - 0.14, 0.13), 0.13)
		for i in 3:
			b.block(front + Vector3(side * (width * 0.5 + 0.025), 0.57 + i * 0.30, 0.112), Vector3(0.31, 0.16, 0.26), m.stone)
	wall_section(front + Vector3(0, (height + entrance) * 0.5, 0), Vector3(entry_width, height - entrance, thickness), kind)
	trim(front + Vector3(-width * 0.5, height - 0.13, 0.14), front + Vector3(width * 0.5, height - 0.13, 0.14), 0.22)
	if kind == 0:
		trim(front + Vector3(-width * 0.5, height * 0.63, 0.125), front + Vector3(width * 0.5, height * 0.63, 0.125), 0.13)
	arched(front + Vector3(0, 0.07, 0.18), entry_width * 0.50, entrance - entry_width * 0.53, 0.19, false)
	door(door_id, front + Vector3(0, 0, 0.15), entry_width * 0.93, entrance * 0.94)
	if door_id == "smithy":
		var frame := Node3D.new()
		host.add_child(frame)
		frame.position = origin + Vector3.UP * height
		frame.rotation.y = PI * .5
		var frame_meshes := Library.new(frame)
		roof(Vector3.ZERO, depth + .65, width + .55, 1.31, kind, frame_meshes)
		frame_meshes.flush()
		var dormer := front + Vector3(-.58, height+.42, -.31)
		b.block(dormer, Vector3(1.04,.76,.50), m.plaster[1])
		pane(dormer + Vector3(0, .04, .24), .49, .47, .07, Color("aeb5a1"))
		roof(dormer+Vector3(0,.38,.01), 1.21,.69,.37,kind)
	else:
		roof(origin + Vector3.UP * height, width + .51, depth + .66, width * (0.38 if kind == 0 else .30), kind)
	for n in 7:
		var soot := origin + Vector3(width * 0.22, height + 0.91 + n * 0.151, -depth * 0.12)
		masonry(soot, 0.55, 1, 0.135, 0.62)
	b.block(origin + Vector3(width * 0.22, height + 2.04, -depth * 0.12), Vector3(0.69, 0.14, 0.71), m.sill)
	host.smoke(origin + Vector3(width * 0.22, height + 2.14, -depth * 0.12))
	host.lantern(front + Vector3(width * 0.31, 1.44, 0.40), 0.69)
	if not door_id.is_empty(): frontage(origin, width, depth, height, kind)
	if door_id == "smithy":
		b.block(front + Vector3(0, .91, .25), Vector3(entry_width * .82, .11, .085), m.edge, Vector3(0,0,.07))
		b.block(front + Vector3(.18, .85, .31), Vector3(.115, .17, .06), m.clasp)

func roof(base: Vector3, width: float, depth: float, rise: float, kind: int, custom_batch = null) -> void:
	var batch = custom_batch if custom_batch else b
	var half := width * 0.5
	var slope := atan2(rise, half)
	var cols := maxi(6, roundi(depth / 0.30))
	var layers := maxi(7, roundi(half / 0.19))
	var row := depth / cols
	var pitch := half / layers
	for sign_x in [-1.0, 1.0]:
		batch.block(base + Vector3(sign_x * half * 0.50, rise * 0.50, 0), Vector3(sqrt(half * half + rise * rise), 0.12, depth), m.edge, Vector3(0, 0, -sign_x * slope))
		for i in layers:
			var x := (i + 0.50) * pitch
			for j in cols:
				var z := -depth * 0.5 + (j + 0.5 + (0.12 if i % 2 else -0.12)) * row
				var tile := base + Vector3(x * sign_x, rise * (1.0 - x / half) + 0.066, z)
				var length := pitch / cos(slope) * (1.18 + sin(i * 3.71 + j * 2.21) * 0.065)
				var rot := Vector3(0.0, 0.0, -sign_x * (slope - 0.09))
				if kind == 0:
					batch.add("tile", tile, Vector3(length, 0.097, row * 0.99), m.roof[kind], rot, Color(1,1,1).darkened(batch.random.randf_range(0, 0.20)))
				else:
					batch.block(tile, Vector3(length, 0.073, row * 0.96), m.roof[kind], rot, 0.24)
		for sign_z in [-1.0, 1.0]:
			var z: float = sign_z * depth * 0.5
			batch.beam(base + Vector3(0, rise + 0.02, z), base + Vector3(half * sign_x, -0.04, z), Vector2(.18,.20), m.edge)
	for j in cols:
		batch.block(base + Vector3(0, rise + 0.125, (j + 0.5) * row - depth * 0.5), Vector3(0.24, 0.13, row * 1.035), m.roof[kind])
	for z in [-1.0, 1.0]:
		batch.add("gable", base + Vector3(0,rise*.48,z*(depth*.5-.25)), Vector3(width*.94,rise*.97,.19), m.plaster[kind])
	for sign_z in [-1.0, 1.0]:
		var gable := base + Vector3(0, 0, sign_z * (depth * 0.5 - 0.17))
		batch.beam(gable - Vector3(half * 0.84, 0, 0), gable + Vector3(half * 0.84, 0, 0), Vector2(.19,.18), m.edge)
		batch.beam(gable, gable + Vector3.UP * (rise - .16), Vector2(.16,.18), m.edge)
		for x in [-1.0,1.0]:
			batch.beam(gable + Vector3(x*half*.55,0,0), gable + Vector3.UP*(rise*.50), Vector2(.14,.18), m.edge)

func door(id: String, point: Vector3, width: float, height: float) -> void:
	var pivot := Node3D.new()
	host.add_child(pivot)
	pivot.position = point - Vector3(width * 0.5, 0, 0)
	if not id.is_empty(): host.doors[id] = pivot
	var detail := Library.new(pivot)
	for i in 6:
		detail.block(Vector3((i + 0.5) * width / 6, height * 0.5, 0.0), Vector3(width / 6 - 0.008, height, 0.095), m.wood)
	for y in [height * 0.24, height * 0.74]:
		detail.block(Vector3(width * 0.47, y, 0.07), Vector3(width * 0.87, 0.09, 0.033), m.iron)
		for x in [0.10, 0.28, 0.71, 0.86]:
			detail.add("seed", Vector3(x * width, y, 0.092), Vector3.ONE * 0.055, m.brass)
	detail.add("seed", Vector3(width * 0.79, height * 0.45, 0.09), Vector3.ONE * 0.105, m.brass)
	detail.flush()

func skiff(at: Vector3) -> void:
	var outline := [Vector2(0, -1.85), Vector2(0.48, -1.13), Vector2(0.62, -0.35), Vector2(0.60, 0.50), Vector2(0.42, 1.20), Vector2(0.22, 1.49)]
	for side in [-1.0, 1.0]:
		for i in range(outline.size() - 1):
			var start: Vector2 = outline[i]
			var end: Vector2 = outline[i + 1]
			for lap in 3:
				var flare := 0.71 + lap * 0.145
				var height := 0.02 + lap * 0.12
				var a := at + Vector3(side * start.x * flare, height + pow(absf(start.y) / 2.0, 3.0) * 0.24, start.y)
				var finish := at + Vector3(side * end.x * flare, height + pow(absf(end.y) / 2.0, 3.0) * 0.24, end.y)
				b.beam(a, finish, Vector2(0.08, 0.12), m.plank if lap == 2 else m.wood)
	b.block(at + Vector3(0, 0.047, 0), Vector3(0.86, 0.105, 2.70), m.wood)
	for z in [-0.82, 0.03, 0.87]:
		b.block(at + Vector3(0, 0.23, z), Vector3(1.01 if z == 0.03 else 0.78, 0.082, 0.27), m.plank)
	b.beam(at + Vector3(-0.22, 0.32, -0.99), at + Vector3(0.33, 0.30, 0.93), Vector2(0.04, 0.05), m.edge)
	b.beam(at + Vector3(0, 0.39, -1.83), Vector3(-14.23, -0.03, 0.94), Vector2(0.026, 0.026), m.plank)

func barrel(at: Vector3, size: float, warm := false) -> void:
	var rings := [Vector2(0,0.31), Vector2(0.11,0.39), Vector2(0.38,0.45), Vector2(0.69,0.43), Vector2(0.84,0.34)]
	for index in range(1, rings.size()):
		var lower: Vector2 = rings[index - 1]
		var upper: Vector2 = rings[index]
		var high := (upper.x - lower.x) * size
		b.add("cylinder", at + Vector3.UP * (lower.x + upper.x) * size * 0.5, Vector3((lower.y + upper.y) * size, high + 0.01, (lower.y + upper.y) * size), m.plank if warm else m.wood)
	for y in [0.16, 0.63]:
		b.add("cylinder", at + Vector3.UP * y * size, Vector3(0.88, 0.070, 0.88) * size, m.iron)
	for i in 11:
		var angle := i * TAU / 11.0
		var vector := Vector3(sin(angle), 0, cos(angle))
		b.block(at + vector * size * 0.407 + Vector3.UP * size * 0.42, Vector3(0.038, 0.59, 0.027) * size, m.edge, Vector3(0, angle, 0), 0.0)

func crate(at: Vector3, size: float) -> void:
	b.block(at + Vector3.UP * size * 0.34, Vector3(1.0, 0.69, 0.80) * size, m.wood)
	for z in [-0.41, 0.41]:
		for x in [-0.44, 0.44]:
			b.block(at + Vector3(x, 0.35, z) * size, Vector3(0.093, 0.70, 0.06) * size, m.plank)
		b.beam(at + Vector3(-0.42, 0.09, z) * size, at + Vector3(0.42, 0.62, z) * size, Vector2(0.072, 0.081) * size, m.plank)

func foliage(at: Vector3, scale: float, seed: int) -> void:
	for i in 38:
		var angle := i * 2.39996 + seed
		var r := sqrt((i + 0.5) / 38.0) * 0.48
		var point := at + Vector3(cos(angle) * r, 0.08 + (i % 4) * 0.072, sin(angle) * r) * scale
		b.add("leaf", point, Vector3(0.23, 0.28, 0.40) * scale, m.greens[(seed + i) % m.greens.size()], Vector3(angle * 0.39, angle, 0.20))
		if i % 7 == 0:
			b.add("seed", point + Vector3.UP * scale * 0.11, Vector3(0.09, 0.08, 0.11) * scale, m.blossoms[(seed+i)%3])

func tree(at: Vector3, height: float, seed: int) -> void:
	var stem := Node3D.new()
	host.add_child(stem)
	stem.position = at
	var crown := Library.new(stem)
	var neck := at + Vector3(0.19, height * 0.59, 0.10)
	b.beam(at + Vector3(0.01, -0.07, 0), at.lerp(neck, .62), Vector2(0.34, 0.36), m.edge)
	b.beam(at.lerp(neck, .57), neck, Vector2(0.26, 0.27), m.edge)
	for root_index in 6:
		var azimuth := root_index * TAU / 6.0 + seed
		var root_tip := at + Vector3(cos(azimuth)*.32, .019, sin(azimuth)*.32)
		b.beam(at + Vector3.UP*.22, root_tip, Vector2(.10,.11), m.wood)
	for i in 8:
		var angle := i * 2.39996 + seed
		var radius := 0.46 + (i % 4) * 0.24
		var spread := Vector3(cos(angle) * radius, 0.35 + i * 0.10, sin(angle) * radius)
		b.beam(neck - Vector3.UP * (i % 4) * 0.18, neck + spread, Vector2(0.13, 0.15), m.edge)
		for leaf in 114:
			var path := leaf * 2.39996
			var r := sqrt((leaf + 0.5) / 114.0) * .73
			var point := neck - at + spread + Vector3(cos(path) * r, (leaf % 9) * 0.076 - 0.21, sin(path) * r)
			crown.add("leaf", point, Vector3(0.27, 0.42, 0.36), m.greens[(seed + i + leaf) % 4], Vector3(path * 0.47, path, angle))
	crown.flush()
	host.wind.append(stem)
	host.block(at + Vector3.UP * 0.6, Vector3(0.65, 1.2, 0.65))

func add_gulls() -> void:
	var feathers := surface("d4d6cc")
	for i in 3:
		var body := Node3D.new()
		host.add_child(body)
		var hull := Library.new(body)
		hull.add("seed", Vector3.ZERO, Vector3(.114,.083,.29), feathers)
		hull.add("leaf", Vector3(0,0,-.13), Vector3(.13,.053,.19), feathers, Vector3(0,PI,0))
		hull.flush()
		for side in [-1.0, 1.0]:
			var wing := Node3D.new()
			body.add_child(wing)
			var wing_mesh := Library.new(wing)
			wing_mesh.add("leaf", Vector3(side*.15,0,0), Vector3(.16,.11,.35), feathers, Vector3(0,side*1.15,0))
			wing_mesh.add("leaf", Vector3(side*.27,0,-.063), Vector3(.14,.06,.31), m.iron, Vector3(0,side*2.00,0))
			wing_mesh.flush()
		birds.append(body)

func well(at: Vector3) -> void:
	for row in 3:
		for i in 15:
			var angle := (i + row * 0.5) * TAU / 15.0
			var outline := Vector3(sin(angle), 0, cos(angle))
			b.block(at + outline * 0.70 + Vector3.UP * (0.10 + row * 0.21), Vector3(0.28, 0.19, 0.23), m.stone, Vector3(0, angle, 0))
	for i in 14:
		var angle := i * TAU / 14.0
		b.block(at + Vector3(sin(angle) * 0.71, 0.65, cos(angle) * 0.71), Vector3(0.33, 0.14, 0.28), m.sill, Vector3(0, angle, 0))
	var fill := surface("2a4f52", "", 1.0, 0.26)
	b.add("cylinder", at + Vector3.UP * 0.30, Vector3(1.18, 0.035, 1.18), fill)
	for x in [-0.72, 0.72]:
		trim(at + Vector3(x, 0.32, 0), at + Vector3(x + x * 0.10, 2.02, 0), 0.18, 0.20)
		trim(at + Vector3(x, 1.50, 0), at + Vector3(x * 0.58, 1.97, 0), 0.105, 0.12)
	trim(at + Vector3(-0.85, 2.02, 0), at + Vector3(0.85, 2.02, 0), 0.17, 0.23)
	b.add("cylinder", at + Vector3(0, 1.84, 0), Vector3(0.32, 0.11, 0.32), m.iron, Vector3(PI * 0.5, 0, 0))
	trim(at + Vector3(0, 1.84, 0.14), at + Vector3(0, 1.01, 0.14), 0.028, 0.028)
	b.add("cylinder", at + Vector3(0, 0.92, 0.14), Vector3(0.27, 0.22, 0.27), m.wood)
	host.block(at + Vector3.UP * 0.45, Vector3(1.45, 0.9, 1.45))

func awning(at: Vector3, width: float, depth: float, tint: Color, seed := 0.0) -> void:
	var material := ShaderMaterial.new()
	material.shader = CLOTH
	material.set_shader_parameter("color", tint)
	material.set_shader_parameter("seed", seed)
	var fabric := PlaneMesh.new()
	fabric.size = Vector2(width, depth)
	fabric.subdivide_width = 12
	fabric.subdivide_depth = 8
	host.mesh_at(fabric, at, material).rotation.x = -0.18

func stall(at: Vector3, style: int) -> void:
	for x in [-0.96, 0.96]:
		for z in [-0.40, 0.40]:
			trim(at + Vector3(x, 0.04, z), at + Vector3(x, 1.93 - z * 0.20, z), 0.13, 0.13)
	for i in 6:
		b.block(at + Vector3(0, 0.82, (i - 2.5) * 0.16), Vector3(2.17, 0.104, 0.151), m.plank)
	awning(at + Vector3(0, 1.97, 0.12), 2.41, 1.51, Color("ac7557") if style else Color("6f484d"), style)
	for i in 9:
		var item := at + Vector3((i % 5 - 2.0) * 0.27, 0.93, (i / 5 - 0.55) * 0.31)
		b.add("seed", item, Vector3(0.17, 0.095, 0.28), m.greens[(style + i) % 4] if style else m.iron, Vector3(0, i * 0.49, 0))
	crate(at + Vector3(0.92, 0, 0.66), 0.49)
	host.block(at + Vector3.UP * 0.48, Vector3(2.20, 0.96, 0.80))

func table(at: Vector3) -> void:
	var radius := 0.61
	b.add("cylinder", at + Vector3.UP * 0.81, Vector3(radius * 2, 0.116, radius * 2), m.wood)
	for i in 5:
		var x := (i - 2) * 0.20
		var span := sqrt(radius * radius - x * x) * 1.90
		b.block(at + Vector3(x, 0.882, 0), Vector3(0.193, 0.025, span), m.plank)
	for x in [-0.31, 0.31]:
		for z in [-0.33, 0.33]:
			trim(at + Vector3(x * 1.29, 0.03, z * 1.14), at + Vector3(x, 0.79, z), 0.091, 0.093)
	for i in 3:
		var x := (i - 1) * 0.23
		b.add("cylinder", at + Vector3(x, 0.913, 0.15), Vector3(0.19, 0.029, 0.19), m.sill)
	b.add("cylinder", at + Vector3(-0.23, 0.967, -0.15), Vector3(0.11, 0.14, 0.11), m.brass)
	b.add("cylinder", at + Vector3(0.15, 0.948, -0.15), Vector3(0.07, 0.10, 0.07), m.sill)
	b.add("seed", at + Vector3(0.15, 1.03, -0.15), Vector3(0.047, 0.089, 0.047), m.fire)
	host.lantern(at + Vector3(0.15, 1.03, -0.15), 0.33, false)
	host.block(at + Vector3.UP * 0.40, Vector3(1.05, 0.80, 1.03))
	chair(at + Vector3(0.84, 0, -0.18), 1.0)
	chair(at + Vector3(-0.78, 0, 0.24), -1.0)

func chair(at: Vector3, side: float) -> void:
	b.block(at + Vector3.UP * 0.40, Vector3(0.37, 0.075, 0.43), m.plank)
	for x in [-0.15, 0.15]:
		for z in [-0.17, 0.17]:
			var is_back: bool = x * side > 0.0
			trim(at + Vector3(x * 1.09, 0.03, z * 1.14), at + Vector3(x, 0.80 if is_back else 0.42, z), 0.060, 0.067)
	for y in [0.57, 0.73]:
		b.block(at + Vector3(side * 0.16, y, 0), Vector3(0.058, 0.066, 0.37), m.plank)

func tavern() -> void:
	var extent: Rect2 = host.nav.bounds
	host.floor_area(extent, "wood")
	# Street limestone continues under the door into the timber-floored room.
	for j in 24:
		for i in 5:
			var width: float = 2.27 if i > 0 and i < 4 else 2.07
			var shift := 0.18 if j % 2 else -0.18
			b.block(Vector3(-4.51 + i * 2.26 + shift, 0.004, -4.06 + j * 0.345), Vector3(width - 0.013, 0.040, 0.324), m.floorboard, Vector3.ZERO, 0.16)
	for i in 27:
		for row in 4:
			b.block(Vector3(-5.60 + i * 0.43, 0.105 + row * 0.17, -4.14), Vector3(0.412, 0.161, 0.25), m.stone)
	for x in [-5.62, -2.85, 0.0, 2.85, 5.62]:
		trim(Vector3(x, 0.12, -4.05), Vector3(x, 2.8, -4.05), 0.21, 0.24)
		trim(Vector3(x, 2.15, -4.04), Vector3(clampf(x + 0.53, -5.65, 5.65), 2.78, -3.37), 0.17, 0.17)
	for x in [-4.34, 1.44, 4.19]:
		var z := -4.13
		wall_section(Vector3(x, 1.49, z), Vector3(2.47, 2.63, 0.20), 0)
		pane(Vector3(x, 1.98, z + 0.144), 0.91, 1.05, .070, INN_GLASS)
		host.lantern(Vector3(x - 0.48, 1.53, z + 0.47), .67)
		var light := SpotLight3D.new()
		light.light_color = Color("ffe7c5")
		light.light_energy = 1.75
		light.spot_range = 7.0
		light.spot_angle = 28.0
		host.add_child(light)
		light.look_at_from_position(Vector3(x,1.99,z+.27), Vector3(x+.80,.38,z+3.25))
	wall_section(Vector3(-1.44, 1.48, -4.19), Vector3(3.10, 2.67, 0.22), 1)
	for i in 4:
		b.block(Vector3(-3.26 + i * 0.23, 1.94, -3.93), Vector3(0.087, 0.93, 0.13), m.wood)
	trim(Vector3(-5.65, 2.77, -3.96), Vector3(5.65, 2.77, -3.96), 0.27, 0.30)
	for side in [-1.0, 1.0]:
		for i in 14:
			b.block(Vector3(side * 5.64, 0.47, -3.90 + i * 0.55), Vector3(0.22, 0.93 if side < 0 else 0.70, 0.54), m.plaster[0])
		b.block(Vector3(side * 5.65, 0.95 if side < 0 else 0.73, -0.45), Vector3(0.33, 0.17, 7.62), m.wood)
	for z in [-3.72,-2.97,-2.10]:
		trim(Vector3(-5.66,2.66,z), Vector3(-4.77,2.66,z), .19,.18)
		trim(Vector3(-5.62,.38,z), Vector3(-5.62,2.64,z), .18,.20)
		wall_section(Vector3(-5.65,1.68,z), Vector3(.22,1.41,.71), 0)
	for side in [-1.0,1.0]:
		b.block(Vector3(side*1.64,.21,4.07), Vector3(2.02,.40,.22), m.stone)
		trim(Vector3(side*.72,.20,4.01), Vector3(side*.72,1.34,4.01), .18,.20)
	for i in 5:
		b.block(Vector3((i-2)*.27,.042,3.93), Vector3(.26,.072,.67), m.paving[i%3])
	# A built-in window seat gives the left bay its own silhouette and use.
	var bench := Vector3(-4.48,0,-2.81)
	for side in [-1.0,1.0]:
		b.block(bench + Vector3(side*.64,.20,0),Vector3(.20,.42,.64),m.stone)
		trim(bench+Vector3(side*.66,.45,-.30),bench+Vector3(side*.66,1.02,-.30),.11,.12)
	b.block(bench+Vector3(0,.42,.015),Vector3(1.47,.12,.68),m.plank)
	b.block(bench+Vector3(0,.51,.025),Vector3(1.26,.105,.53),m.cloth)
	b.block(bench+Vector3(0,.76,-.29),Vector3(1.45,.33,.13),m.wood)
	for i in 3:
		b.add("seed",bench+Vector3((i-1)*.37,.60,-.11),Vector3(.32,.16,.25),m.cloth,Vector3(0,i*.21,0))
	host.block(bench+Vector3(0,.37,0),Vector3(1.30,.70,.58))
	for x in [1.08,4.40]:
		trim(Vector3(x,1.10,-2.82),Vector3(x,2.64,-2.82),.13,.14)
		trim(Vector3(x,2.31,-2.81),Vector3(x + (.31 if x<2 else -.31),2.62,-2.81),.115,.12)
	trim(Vector3(.87,2.64,-2.77),Vector3(4.73,2.64,-2.77),.16,.19)
	for i in 5:
		b.add("seed",Vector3(2.62+i*.085,2.49-i*.035,-2.77),Vector3(.125,.17,.09),m.blossoms[1],Vector3(0,0,i*.21))
	b.block(Vector3(0, 0.037, 1.94), Vector3(1.56, 0.017, 3.43), m.cloth)
	for x in [-.78,.78]:
		b.block(Vector3(x,.045,1.94), Vector3(.026,.013,3.43), m.brass)
	for pos in [Vector3(-2.98, 0, -0.75), Vector3(-3.43, 0, 1.59), Vector3(3.62, 0, 2.00)]:
		table(pos)
	# Paneled bar with base rails, shelf contents and projecting counter cornice.
	for i in 14:
		b.block(Vector3(0.80 + i * 0.29, 0.54, -2.51), Vector3(0.267, 0.94, 0.58), m.wood)
	for y in [0.13, 0.87]:
		b.block(Vector3(2.69, y, -2.183), Vector3(4.24, 0.099, 0.095), m.edge)
	b.block(Vector3(2.68, 1.07, -2.51), Vector3(4.26, 0.15, 0.83), m.plank)
	host.block(Vector3(2.69, 0.54, -2.51), Vector3(4.26, 1.09, 0.78))
	for i in 10:
		var at := Vector3(0.85 + i * 0.39, 1.15, -2.59)
		b.add("cylinder", at + Vector3.UP * 0.08, Vector3(0.11, 0.17, 0.11), m.brass if i % 2 else m.iron)
		b.add("cylinder", at + Vector3.UP * 0.19, Vector3(0.054, 0.070, 0.054), m.plank)
	for section in [0.55, 4.93]:
		b.block(Vector3(section, 1.23, -3.84), Vector3(1.04,2.36,.47), m.edge)
		for j in 4:
			var y := .54 + j * .47
			b.block(Vector3(section, y, -3.55), Vector3(.95,.076,.49), m.plank)
			for i in 4:
				var at := Vector3(section + (i - 1.50)*.20, y + .15, -3.47 + sin(i * 6.3 + j) * .10)
				b.add("seed", at, Vector3(.13,.25,.132), m.iron if (i+j) % 3 == 0 else m.brass)
				b.add("cylinder", at + Vector3.UP*.113, Vector3(.071,.083,.071), m.sill)
	for i in 3:
		var x := -4.58 + i * .53
		b.block(Vector3(x,1.66,-3.82), Vector3(.18,.42,.05), m.cloth, Vector3(0,0,.07*sin(i)))
		b.block(Vector3(x,1.86,-3.79), Vector3(.045,.055,.065), m.brass)
	barrel(Vector3(4.88, 0, -3.43), 0.97, true)
	barrel(Vector3(4.40, 0, -3.58), 0.61)
	crate(Vector3(-4.89, 0, -3.67), 0.81)
	crate(Vector3(-4.83, 0.55, -3.65), 0.54)
	b.block(Vector3(1.62, 1.174, -2.38), Vector3(0.34, 0.06, 0.25), m.cloth, Vector3(0, .24, 0))
	b.block(Vector3(1.62, 1.195, -2.36), Vector3(0.31, 0.019, 0.218), m.sill, Vector3(0, .24, 0))
	# Stone hearth with a real opening and interior glow.
	var fireplace := Vector3(-1.35, 0, -3.94)
	arched(fireplace, 0.47, 0.49, 0.18, false)
	b.block(fireplace + Vector3(0, 0.14, 0.09), Vector3(1.12, 0.18, 0.81), m.sill)
	masonry(fireplace + Vector3(0.0, 1.19, -0.02), 1.36, 4, 0.16, 0.35)
	b.block(fireplace + Vector3(0, 1.31, 0.14), Vector3(1.53, 0.13, 0.56), m.plank)
	for i in 3:
		b.beam(fireplace + Vector3(-.32,.22,.20+i*.12), fireplace + Vector3(.27,.23,.24+i*.09), Vector2(.095,.10), m.edge)
	for i in 4:
		var embers := ShaderMaterial.new()
		embers.shader = preload("res://assets/aldeia_flame.gdshader")
		embers.set_shader_parameter("phase", float(i) * .69)
		var tongue := QuadMesh.new()
		tongue.size = Vector2(.28 + i % 2 * .09, .55 + i % 3 * .07)
		var flame: MeshInstance3D = host.mesh_at(tongue, fireplace + Vector3((i - 1.5)*.12, .50, .25 + i % 2 * .06), embers)
		flame.rotation.y = (i - 1.5) * .43
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.lantern(fireplace + Vector3(0, 0.49, 0.55), 1.64, false)

func finish() -> void:
	b.flush()

func tick(clock: float) -> void:
	for i in lit_panes.size():
		lit_panes[i].emission_energy_multiplier = 0.59 + sin(clock * 1.4 + i * 1.9) * 0.13
	for i in birds.size():
		var ray := clock * .52 + .13 * i
		var bird := birds[i]
		bird.position = Vector3(-15.8 + cos(ray)*5.5 - i*.22, 4.25 + sin(ray * 2.5 + i) * .25 + i*.25, -4.1 + sin(ray)*7.9 + i*.60)
		bird.rotation.y = atan2(-sin(ray)*5.5, cos(ray)*7.9)
		bird.get_child(1).rotation.z = sin(clock*8.4+i)*.42
		bird.get_child(2).rotation.z = -bird.get_child(1).rotation.z
