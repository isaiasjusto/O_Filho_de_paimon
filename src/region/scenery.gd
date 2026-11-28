extends Node3D

const Nav := preload("res://src/region/nav.gd")
const STONE := preload("res://assets/art/stone.png")
const OCEAN := preload("res://assets/region_ocean.gdshader")
var nav
var mats := {}
var facades: Array[Material] = []
var sidewalls: Array[Material] = []
var wind: Array[Node3D] = []
var fire: Array[OmniLight3D] = []
var doors := {}

func prepare(area: Rect2) -> void:
	nav = Nav.new(area)
	mats.stone = material(Color("aea79b"), STONE, 3.0)
	mats.wall = material(Color("8c8c90"), STONE, 2.0)
	mats.rock = material(Color("5d6776"), STONE, 1.2)
	mats.wood = material(Color("937461"), optional_texture("wood"), 1.65)
	mats.brass = material(Color("745642"))
	mats.iron = material(Color("3b4850"))
	mats.soil = material(Color("313b32"), STONE, 2.5)
	mats.plaster = material(Color("a58e79"))
	mats.roof = material(Color("748990"), optional_texture("roof"), 2.0)
	mats.leaf = material(Color("263d36"))
	mats.leaf_light = material(Color("435341"))
	mats.window = material(Color("e4a257"))
	mats.window.emission_enabled = true
	mats.window.emission = Color("e39a48")
	mats.window.emission_energy_multiplier = 0.52
	mats.flame = material(Color("ffcb76"))
	mats.flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats.rug = material(Color("8b5357"), optional_texture("rug"), 1.4)
	var fac := optional_texture("facades")
	var sides := optional_texture("street_sides")
	for i in 3:
		var front := material(Color("d5c9c3"))
		if fac:
			front.albedo_texture = fac
			front.uv1_scale.x = 0.326
			front.uv1_offset.x = i / 3.0 + 0.003
		facades.append(front)
		var side := material(Color("a59da1"), sides)
		if sides:
			side.uv1_scale.x = 0.494
			side.uv1_offset.x = 0.003 if i == 0 else 0.503
		sidewalls.append(side)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("101b27")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("a4aac5")
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, -30, 0)
	moon.light_color = Color("b0ccf8")
	moon.light_energy = 0.78
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 32
	add_child(moon)

func optional_texture(key: String) -> Texture2D:
	var path := "res://assets/art/region_%s.png" % key
	return load(path) if ResourceLoader.exists(path) else null

func material(color: Color, texture: Texture2D = null, repeats := 1.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.albedo_texture = texture
	result.roughness = 0.86
	result.uv1_scale = Vector3(repeats, repeats, 1)
	result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return result

func mesh_at(shape: Mesh, at: Vector3, surface: Material, host: Node3D = null) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = surface
	if host: host.add_child(mesh)
	else: add_child(mesh)
	mesh.position = at
	return mesh

func box(at: Vector3, size: Vector3, surface: Material, solid := false, host: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var result := mesh_at(mesh, at, surface, host)
	if solid:
		block(at, size)
	return result

func block(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	add_child(body)
	body.position = at
	body.add_child(collision)
	nav.add_box(Vector2(at.x, at.z), Vector2(size.x, size.z))

func plane(at: Vector3, size: Vector2, surface: Material) -> MeshInstance3D:
	var shape := PlaneMesh.new()
	shape.size = size
	return mesh_at(shape, at, surface)

func floor_area(area: Rect2, key := "stone") -> void:
	var center := area.get_center()
	var floor_material: StandardMaterial3D = mats[key].duplicate()
	floor_material.uv1_scale = Vector3(area.size.x * 0.43, area.size.y * 0.43, 1)
	plane(Vector3(center.x, 0, center.y), area.size, floor_material)
	for data in [
		[Vector3(area.position.x - 0.15, 1, center.y), Vector3(0.30, 2, area.size.y + 0.6)],
		[Vector3(area.end.x + 0.15, 1, center.y), Vector3(0.30, 2, area.size.y + 0.6)],
		[Vector3(center.x, 1, area.position.y - 0.15), Vector3(area.size.x + 0.6, 2, 0.30)],
		[Vector3(center.x, 1, area.end.y + 0.15), Vector3(area.size.x + 0.6, 2, 0.30)],
	]:
		block(data[0], data[1])

func roof(at: Vector3, width: float, depth: float, rise: float) -> void:
	var front := SurfaceTool.new()
	front.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-width * 0.5, 0, depth * 0.5)
	var b := Vector3(0, rise, depth * 0.5)
	var c := Vector3(width * 0.5, 0, depth * 0.5)
	var back := Vector3(0, 0, -depth)
	for face in [[a, b, b + back, a + back], [b, c, c + back, b + back]]:
		for index in [0, 2, 1, 0, 3, 2]:
			front.set_uv([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][index])
			front.add_vertex(face[index])
	front.generate_normals()
	var slates: StandardMaterial3D = mats.roof.duplicate()
	slates.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_at(front.commit(), at, slates)
	var ends := SurfaceTool.new()
	ends.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [a, b, c, c + back, b + back, a + back]:
		ends.add_vertex(v)
	ends.generate_normals()
	var gable: StandardMaterial3D = mats.wood.duplicate()
	gable.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_at(ends.commit(), at, gable)
	box(at + Vector3(0, rise + 0.025, 0), Vector3(0.13, 0.11, depth + 0.12), mats.iron)

func building(center: Vector2, width: float, depth: float, height: float, variant: int) -> void:
	var body := Vector3(center.x, height * 0.5, center.y)
	box(body, Vector3(width, height, depth), mats.wall, true)
	var facade := QuadMesh.new()
	facade.size = Vector2(width - 0.02, height)
	mesh_at(facade, body + Vector3(0, 0, depth * 0.5 + 0.012), facades[variant])
	box(Vector3(center.x, 0.17, center.y), Vector3(width + 0.23, 0.34, depth + 0.25), mats.wall)
	roof(Vector3(center.x, height, center.y), width + 0.60, depth + 0.68, 1.35 + 0.14 * width)
	for side in [-1.0, 1.0]:
		box(Vector3(center.x + side * (width * 0.5 - 0.07), height * 0.5, center.y + depth * 0.5 + 0.06), Vector3(0.18, height, 0.17), mats.wood)
		var elevation := QuadMesh.new()
		elevation.size = Vector2(depth, height)
		var wall := mesh_at(elevation, body + Vector3(side * (width * 0.5 + 0.027), 0, 0), sidewalls[variant])
		wall.rotation.y = side * PI * 0.5
		box(body + Vector3(side * (width * 0.5 + 0.02), height * 0.32, 0), Vector3(0.20, 0.15, depth + 0.1), mats.wood)
	for x in [-0.34, 0.34]:
		var lean := box(body + Vector3(x * width, height * 0.5 + 0.43, depth * 0.5 + 0.38), Vector3(0.12, 0.72, 0.12), mats.wood)
		lean.rotation.z = x * -1.35
	box(body + Vector3(0, height * 0.5 + 0.67, depth * 0.5 + 0.38), Vector3(0.13, 1.34, 0.13), mats.wood)
	box(body + Vector3(0, height * 0.50, depth * 0.5 + 0.39), Vector3(width + 0.44, 0.17, 0.16), mats.wood)
	var chimney := Vector3(center.x - width * 0.28, height + 1.36, center.y - 0.32)
	box(chimney, Vector3(0.57, 1.26, 0.60), mats.wall)
	box(chimney + Vector3.UP * 0.62, Vector3(0.70, 0.14, 0.72), mats.wall)
	if variant != 2: smoke(chimney + Vector3.UP * 0.73)
	lantern(Vector3(center.x + width * 0.32, 1.30, center.y + depth * 0.5 + 0.7), 0.96)

func doorway(id: String, point: Vector2, width: float, height: float) -> void:
	var shade := material(Color("201520"))
	box(Vector3(point.x, height * 0.5, point.y - 0.055), Vector3(width + 0.05, height + 0.06, 0.045), shade)
	var hinge := Node3D.new()
	add_child(hinge)
	hinge.position = Vector3(point.x - width * 0.5, 0, point.y)
	doors[id] = hinge
	box(Vector3(width * 0.50, height * 0.50, 0), Vector3(width, height, 0.11), mats.wood, false, hinge)
	for x in [0.18, 0.37, 0.57, 0.77]:
		box(Vector3(width * x, height * 0.5, 0.061), Vector3(0.021, height * 0.96, 0.018), shade, false, hinge)
	for y in [0.30, 0.73]:
		box(Vector3(width * 0.5, height * y, 0.066), Vector3(width * 0.93, 0.07, 0.037), mats.iron, false, hinge)
	box(Vector3(width * 0.82, height * 0.47, 0.10), Vector3(0.11, 0.12, 0.08), mats.brass, false, hinge)

func tower(point: Vector2) -> void:
	block(Vector3(point.x, 2.8, point.y), Vector3(6.1, 5.6, 6.1))
	var body := CylinderMesh.new()
	body.top_radius = 3.27
	body.bottom_radius = 3.56
	body.height = 7.7
	body.radial_segments = 16
	mesh_at(body, Vector3(point.x, 3.85, point.y), mats.wall)
	for y in [0.32, 3.08, 6.95, 7.58]:
		var ring := CylinderMesh.new()
		ring.top_radius = 3.48
		ring.bottom_radius = 3.47
		ring.height = 0.24 if y > 1 else 0.55
		ring.radial_segments = 16
		mesh_at(ring, Vector3(point.x, y, point.y), mats.rock)
	for i in 12:
		var angle := TAU * i / 12.0
		var outward := Vector3(sin(angle), 0, cos(angle))
		var at := Vector3(point.x, 0, point.y) + outward * 3.36
		if i != 0:
			box(at + Vector3.UP * 3.42, Vector3(0.45, 6.82, 0.52), mats.rock).rotation.y = angle
		var spike := CylinderMesh.new()
		spike.top_radius = 0.0
		spike.bottom_radius = 0.26
		spike.height = 1.45 + 0.19 * (i % 3)
		spike.radial_segments = 4
		mesh_at(spike, at + Vector3.UP * 8.09, mats.iron).rotation.y = angle
		if i % 3 == 0 and i != 0: flag(at + outward * 0.36 + Vector3.UP * 4.5)
	for x in [-1.33, 1.33]:
		box(Vector3(point.x + x, 1.52, point.y + 3.40), Vector3(0.38, 3.03, 0.57), mats.rock)
		lantern(Vector3(point.x + x, 1.68, point.y + 3.78), 0.88)
	for i in 7:
		var angle := i * PI / 6.0
		var at := Vector3(point.x + cos(angle) * 1.29, 2.87 + sin(angle) * 0.99, point.y + 3.64)
		box(at, Vector3(0.45, 0.46, 0.41), mats.rock).rotation.z = angle
	doorway("forward", point + Vector2(0, 3.63), 2.25, 2.96)

func lantern(at: Vector3, energy := 1.25) -> void:
	box(at, Vector3(0.12, 0.23, 0.12), mats.flame)
	box(at + Vector3.UP * 0.15, Vector3(0.23, 0.08, 0.23), mats.iron)
	var light := OmniLight3D.new()
	light.light_color = Color("ffc48c")
	light.light_energy = energy
	light.omni_range = 4.4
	light.omni_attenuation = 1.1
	light.set_meta("power", energy)
	add_child(light)
	light.position = at + Vector3(0, 0.06, 0.09)
	fire.append(light)

func smoke(at: Vector3) -> void:
	if DisplayServer.get_name() == "headless": return
	var particles := CPUParticles3D.new()
	particles.amount = 12
	particles.lifetime = 3.7
	particles.direction = Vector3(0.47, 1, 0.19)
	particles.spread = 12
	particles.gravity = Vector3.ZERO
	particles.initial_velocity_min = 0.35
	particles.initial_velocity_max = 0.78
	particles.scale_amount_min = 0.25
	particles.scale_amount_max = 0.75
	var puff := SphereMesh.new()
	puff.radius = 0.27
	puff.height = 0.42
	puff.radial_segments = 7
	puff.rings = 4
	var plume := material(Color(0.38, 0.42, 0.51, 0.10))
	plume.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = plume
	particles.mesh = puff
	add_child(particles)
	particles.position = at

func trees(point: Vector2, height: float, seed: int) -> void:
	var sheet := optional_texture("trees")
	if sheet:
		billboard_tree(sheet, point, height, seed)
		return
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.10 * height
	trunk.bottom_radius = 0.18 * height
	trunk.height = height
	trunk.radial_segments = 6
	mesh_at(trunk, Vector3(point.x, height * 0.48, point.y), mats.wood).rotation.z = 0.08 * sin(seed)
	block(Vector3(point.x, 0.75, point.y), Vector3(0.39, 1.5, 0.40))
	var canopy := Node3D.new()
	add_child(canopy)
	canopy.position = Vector3(point.x, height * 0.81, point.y)
	wind.append(canopy)
	for i in 7:
		var lobe := SphereMesh.new()
		lobe.radius = 0.61 + 0.08 * (i % 3)
		lobe.height = 1.48
		lobe.radial_segments = 7
		lobe.rings = 4
		var angle := i * 2.399 + seed
		var tuft := mesh_at(lobe, Vector3(cos(angle) * 0.76, 0.25 + (i % 3) * 0.22, sin(angle) * 0.72), mats.leaf if i % 3 else mats.leaf_light, canopy)
		tuft.scale = Vector3(1.1, height * 0.36, 0.9)

func billboard_tree(sheet: Texture2D, point: Vector2, height: float, seed: int) -> void:
	var art := AtlasTexture.new()
	art.atlas = sheet
	var kind := seed % 3
	art.region = [Rect2(0, 0, 809, 724), Rect2(830, 0, 607, 724), Rect2(1500, 0, 672, 724)][kind]
	art.filter_clip = true
	var piece := Sprite3D.new()
	piece.texture = art
	piece.offset.x = [86.0, 32.0, 47.0][kind]
	piece.pixel_size = height * 1.58 / art.get_height()
	piece.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	piece.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	piece.shaded = true
	piece.modulate = [Color("a8b4a6"), Color("899db1"), Color("b4a3a0")][kind]
	var stem := Node3D.new()
	add_child(stem)
	stem.position = Vector3(point.x, 0, point.y)
	stem.add_child(piece)
	piece.position.y = height * 0.73
	wind.append(stem)
	block(Vector3(point.x, 0.7, point.y), Vector3(0.52, 1.4, 0.54))

func flag(at: Vector3) -> void:
	box(at + Vector3.UP * 0.75, Vector3(0.75, 0.06, 0.07), mats.iron)
	var flag_mesh := QuadMesh.new()
	flag_mesh.size = Vector2(0.59, 1.22)
	var textile: StandardMaterial3D = mats.rug.duplicate()
	textile.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pole := Node3D.new()
	add_child(pole)
	pole.position = at + Vector3.UP * 0.72
	mesh_at(flag_mesh, Vector3.DOWN * 0.61, textile, pole)
	wind.append(pole)

func water(at: Vector3, dimensions: Vector2) -> void:
	var waves := ShaderMaterial.new()
	waves.shader = OCEAN
	plane(at, dimensions, waves)

func prop(kind: int, point: Vector2, height: float, width: float, depth: float) -> bool:
	var sheet := optional_texture("street_props")
	if not sheet: return false
	var art := AtlasTexture.new()
	art.atlas = sheet
	var size := Vector2(sheet.get_size()) * 0.5
	art.region = Rect2(Vector2(kind % 2, floori(kind / 2.0)) * size, size)
	art.filter_clip = true
	var prop_sprite := Sprite3D.new()
	prop_sprite.texture = art
	prop_sprite.pixel_size = height / size.y
	prop_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	prop_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	prop_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	prop_sprite.shaded = true
	prop_sprite.modulate = Color("e2d4cd")
	add_child(prop_sprite)
	prop_sprite.position = Vector3(point.x, height * 0.43, point.y)
	if width > 0: block(Vector3(point.x, 0.55, point.y), Vector3(width, 1.1, depth))
	return true

func tick(clock: float, intensity: float) -> void:
	for i in wind.size():
		wind[i].rotation.z = sin(clock * 1.75 + i * 2.51) * 0.09 * intensity
		wind[i].rotation.x = cos(clock * 1.13 + i * 0.67) * 0.06 * intensity
	for i in fire.size():
		fire[i].light_energy = fire[i].get_meta("power") * (1.0 + (sin(clock * 7.2 + i) * 0.13 + cos(clock * 13.5 + i * 2.4) * 0.07) * intensity)
