extends RefCounted
## Reusable timber/stone modules. Geometry is shared; transforms, tint and wear are individual.

var batches := {}
var parent: Node3D
var meshes := {}
var random := RandomNumberGenerator.new()

func _init(host: Node3D) -> void:
	parent = host
	random.seed = 23809
	meshes.box = BoxMesh.new()
	meshes.block = beveled()
	meshes.tile = curved_tile()
	meshes.gable = gable()
	var frond := SurfaceTool.new()
	frond.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0,0,0.54)
	var root := Vector3(0,0,-0.53)
	var ridge := Vector3(0,0.19,0)
	tri(frond,root,Vector3(-0.39,0,-0.05),ridge)
	tri(frond,Vector3(-0.39,0,-0.05),tip,ridge)
	tri(frond,root,ridge,Vector3(0.39,0,-0.05))
	tri(frond,ridge,tip,Vector3(0.39,0,-0.05))
	frond.generate_normals()
	meshes.leaf = frond.commit()
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	ball.radius = 0.5
	ball.height = 1.0
	meshes.seed = ball
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 12
	cylinder.rings = 1
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	meshes.cylinder = cylinder

func add(kind: String, at: Vector3, size: Vector3, mat: Material, rotation := Vector3.ZERO, tint := Color.WHITE) -> void:
	var id := "%s-%d" % [kind, mat.get_instance_id()]
	if not batches.has(id): batches[id] = {"shape": meshes[kind], "material": mat, "matrices": [], "colors": []}
	var form := Basis.from_euler(rotation) * Basis.from_scale(size)
	batches[id].matrices.append(Transform3D(form, at))
	batches[id].colors.append(tint)

func block(at: Vector3, dimensions: Vector3, mat: Material, rotation := Vector3.ZERO, variation := 0.11) -> void:
	var value := random.randf_range(1.0 - variation, 1.0 + variation)
	add("block", at, dimensions, mat, rotation, Color(value, value * 0.99, value * 0.975))

func beam(a: Vector3, b: Vector3, thickness: Vector2, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.001: return
	var up := a.direction_to(b)
	var axis := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.92 else Vector3.BACK
	var right := up.cross(axis).normalized()
	var back := right.cross(up).normalized()
	var basis := Basis(right * thickness.x, up * length, back * thickness.y)
	var id := "block-%d" % mat.get_instance_id()
	if not batches.has(id): batches[id] = {"shape": meshes.block, "material": mat, "matrices": [], "colors": []}
	batches[id].matrices.append(Transform3D(basis, a.lerp(b, 0.5)))
	batches[id].colors.append(Color.WHITE)

func flush() -> void:
	for data in batches.values():
		var model := MultiMesh.new()
		model.transform_format = MultiMesh.TRANSFORM_3D
		model.use_colors = true
		model.mesh = data.shape
		model.instance_count = data.matrices.size()
		for i in model.instance_count:
			model.set_instance_transform(i, data.matrices[i])
			model.set_instance_color(i, data.colors[i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = model
		instance.material_override = data.material
		parent.add_child(instance)
	batches.clear()

func curved_tile() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var z0 := i / 5.0 - 0.5
		var z1 := (i + 1) / 5.0 - 0.5
		var h0 := cos(z0 * PI) * 0.70
		var h1 := cos(z1 * PI) * 0.70
		var left0 := Vector3(-0.47, h0, z0 * 0.91)
		var left1 := Vector3(-0.47, h1, z1 * 0.91)
		var right0 := Vector3(0.5, h0, z0)
		var right1 := Vector3(0.5, h1, z1)
		quad(tool, left0, right0, right1, left1)
		quad(tool, right0, right0 - Vector3.UP * 0.36, right1 - Vector3.UP * 0.36, right1)
	tool.generate_normals()
	return tool.commit()

func gable() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := Vector3(-.5, -.5, .5)
	var r := Vector3(.5, -.5, .5)
	var peak := Vector3(0, .5, .5)
	var depth := Vector3(0, 0, -1)
	tri(tool, l, peak, r)
	tri(tool, l + depth, r + depth, peak + depth)
	quad(tool, l, l + depth, peak + depth, peak)
	quad(tool, peak, peak + depth, r + depth, r)
	quad(tool, l, r, r + depth, l + depth)
	tool.generate_normals()
	return tool.commit()

func beveled() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cut := 0.086
	var ring := PackedVector2Array([
		Vector2(-0.5 + cut, -0.5), Vector2(0.5 - cut, -0.5), Vector2(0.5, -0.5 + cut),
		Vector2(0.5, 0.5 - cut), Vector2(0.5 - cut, 0.5), Vector2(-0.5 + cut, 0.5),
		Vector2(-0.5, 0.5 - cut), Vector2(-0.5, -0.5 + cut),
	])
	for i in 8:
		var u := ring[i]
		var v := ring[(i + 1) % 8]
		quad(tool, Vector3(u.x, -0.43, u.y), Vector3(v.x, -0.43, v.y), Vector3(v.x, 0.43, v.y), Vector3(u.x, 0.43, u.y))
		for side in [-1.0, 1.0]:
			var a := Vector3(u.x, 0.43 * side, u.y)
			var b := Vector3(v.x, 0.43 * side, v.y)
			var c := Vector3(v.x * 0.89, 0.5 * side, v.y * 0.89)
			var d := Vector3(u.x * 0.89, 0.5 * side, u.y * 0.89)
			if side > 0:
				quad(tool, a, b, c, d)
				tri(tool, d, c, Vector3(0, 0.5, 0))
			else:
				quad(tool, b, a, d, c)
				tri(tool, c, d, Vector3(0, -0.5, 0))
	tool.generate_normals()
	return tool.commit()

func tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	tool.set_smooth_group(-1)
	for v in [a, b, c]:
		tool.set_uv(Vector2(v.x + 0.5, v.z + 0.5))
		tool.add_vertex(v)

func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tool.set_smooth_group(-1)
	var positions := [a, b, c, d]
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(uv[i])
		tool.add_vertex(positions[i])
