extends Node3D

const Nav := preload("res://src/region/nav.gd")
const STONE := preload("res://assets/art/stone.png")
const OCEAN := preload("res://assets/region_ocean.gdshader")
const Workshop := preload("res://src/region/diorama/workshop.gd")
var workshop
var diorama := false
var nav
var mats := {}
var wind: Array[Node3D] = []
var fire: Array[OmniLight3D] = []
var doors := {}

func prepare(area: Rect2, visual := "") -> void:
	diorama = visual in ["village", "inn"]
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
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("101b27")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("a4aac5")
	env.environment.ambient_light_energy = 0.65
	if diorama:
		var exterior := visual == "village"
		var advanced := RenderingServer.get_current_rendering_method() == "forward_plus"
		env.environment.background_color = Color("a0b9bb") if exterior else Color("201b20")
		env.environment.ambient_light_color = Color("cadbcf")
		env.environment.ambient_light_energy = 0.58 if exterior else 0.49
		if exterior:
			var sky := Sky.new()
			var air := ProceduralSkyMaterial.new()
			air.sky_top_color = Color("7298a7")
			air.sky_horizon_color = Color("d1c7b4")
			air.ground_horizon_color = Color("a6b9b7")
			air.ground_bottom_color = Color("6e8d96")
			sky.sky_material = air
			env.environment.sky = sky
			env.environment.background_mode = Environment.BG_SKY
			env.environment.fog_enabled = true
			env.environment.fog_light_color = Color("b3c3c0")
			env.environment.fog_density = 0.0009
		if advanced:
			env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.environment.ssao_enabled = true
			env.environment.ssao_radius = 0.80
			env.environment.ssao_intensity = 1.39
			env.environment.ssr_enabled = exterior
			env.environment.ssr_max_steps = 32
			env.environment.glow_enabled = true
			env.environment.glow_intensity = 0.28
			env.environment.glow_hdr_threshold = 1.10
			env.environment.glow_bloom = 0.03
		workshop = Workshop.new(self)
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, -30, 0)
	moon.light_color = Color("b0ccf8")
	moon.light_energy = 0.78
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 32
	if diorama:
		moon.rotation_degrees = Vector3(-44, -35, 0)
		moon.light_color = Color("ffedce")
		moon.light_energy = 1.28 if visual == "village" else 0.56
		moon.directional_shadow_max_distance = 44
		moon.shadow_blur = 2.0
		moon.light_angular_distance = 1.35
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

func floor_area(area: Rect2, key := "stone", visible_floor := Rect2()) -> void:
	var visible_span := visible_floor if visible_floor.has_area() else area
	var center := area.get_center()
	var middle := visible_span.get_center()
	var floor_material: StandardMaterial3D = mats[key].duplicate()
	floor_material.uv1_scale = Vector3(visible_span.size.x * 0.43, visible_span.size.y * 0.43, 1)
	plane(Vector3(middle.x, 0, middle.y), visible_span.size, floor_material)
	for data in [
		[Vector3(area.position.x - 0.15, 0.7, center.y), Vector3(0.30, 2.6, area.size.y + 0.6)],
		[Vector3(area.end.x + 0.15, 1, center.y), Vector3(0.30, 2, area.size.y + 0.6)],
		[Vector3(center.x, 0.7, area.position.y - 0.15), Vector3(area.size.x + 0.6, 2.6, 0.30)],
		[Vector3(center.x, 0.7, area.end.y + 0.15), Vector3(area.size.x + 0.6, 2.6, 0.30)],
	]:
		block(data[0], data[1])

func building(center: Vector2, width: float, depth: float, height: float, variant: int, door_id := "") -> void:
	workshop.shell(center, width, depth, height, variant, door_id)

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

func lantern(at: Vector3, energy := 1.25, fixture := true) -> void:
	if fixture:
		if workshop:
			workshop.lantern_case(at)
		else:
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
	waves.shader = preload("res://assets/aldeia_water.gdshader") if diorama else OCEAN
	plane(at, dimensions, waves)


func tick(clock: float, intensity: float) -> void:
	if workshop: workshop.tick(clock)
	for i in wind.size():
		wind[i].rotation.z = sin(clock * 1.75 + i * 2.51) * 0.09 * intensity
		wind[i].rotation.x = cos(clock * 1.13 + i * 0.67) * 0.06 * intensity
	for i in fire.size():
		fire[i].light_energy = fire[i].get_meta("power") * (1.0 + (sin(clock * 7.2 + i) * 0.13 + cos(clock * 13.5 + i * 2.4) * 0.07) * intensity)
