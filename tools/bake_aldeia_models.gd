extends SceneTree

const Batch := preload("res://src/region/diorama/mesh_batch.gd")
const OUTPUT := "res://assets/art/aldeia_models/"
var model: Node3D
var shapes: Dictionary

func _initialize() -> void:
	build.call_deferred()

func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var library_host := Node3D.new()
	shapes = Batch.new(library_host).meshes
	library_host.free()
	for key in ["chapel_tower", "merchant_gallery", "tavern_sign"]:
		model = Node3D.new()
		model.name = key
		root.add_child(model)
		call(key)
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_scene(model, state) != OK or document.write_to_filesystem(state, OUTPUT + key + ".glb") != OK:
			printerr("Falha na exportação de ", key)
			quit(1)
			return
		model.queue_free()
		print("MODEL_OK ", key)
	quit()

func piece(kind: String, at: Vector3, size: Vector3, tint: String, angle := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.mesh = shapes[kind]
	node.position = at
	node.scale = size
	node.rotation = angle
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	material.roughness = 0.81
	node.material_override = material
	model.add_child(node)

func chapel_tower() -> void:
	for level in 10:
		for side in 8:
			var angle := side * TAU / 8.0
			var offset := Vector3(sin(angle), 0, cos(angle))
			if level >= 3 and level <= 6 and side % 2 == 0:
				piece("block", offset * .435 + Vector3.UP * (.13 + level * .22), Vector3(.36,.208,.22), "3a4749", Vector3(0,angle,0))
				continue
			piece("block", offset * .48 + Vector3.UP * (.13 + level * .22), Vector3(.40,.216,.23), ["adab9c","989d95","b5b0a0"][(level + side) % 3], Vector3(0,angle,0))
	for y in [0.09, 0.57, 1.83, 2.22]:
		piece("cylinder", Vector3.UP * y, Vector3(1.34,.13,1.34), "bdb9a8")
	for ring in 9:
		var radius := .76 * (1.0 - ring / 9.0) + .055
		var next := .76 * (1.0 - (ring + 1) / 9.0) + .055
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 8
		mesh.top_radius = next
		mesh.bottom_radius = radius
		mesh.height = .181
		shapes["cap"] = mesh
		piece("cap", Vector3.UP * (2.28 + ring * .17), Vector3.ONE, ["344b56","415b65","506b73"][ring % 3])
	piece("block", Vector3.UP * 4.01, Vector3(.069,.36,.069), "756034")
	piece("block", Vector3.UP * 4.08, Vector3(.30,.067,.067), "756034")

func merchant_gallery() -> void:
	for i in 12:
		var x := (i - 5.5) * .292
		piece("block", Vector3(x, .03, .305), Vector3(.28,.12,.67), ["79553c","96704c","a07750"][i % 3])
		if i % 2 == 0:
			piece("block", Vector3(x,.38,.62), Vector3(.074,.60,.071), "354d45")
			piece("block", Vector3(x + .145,.32,.63), Vector3(.055,.40,.052), "526d61", Vector3(0,0,.53))
	for y in [.15,.66]:
		piece("block", Vector3(0,y,.62), Vector3(3.55,.093,.14), "446156")
	for x in [-1.61, 1.61]:
		piece("block", Vector3(x,-.30,.27), Vector3(.16,.73,.15), "7b593c", Vector3(-.57,0,0))
		piece("block", Vector3(x,.38,.64), Vector3(.13,.74,.13), "354d45")
		piece("seed", Vector3(x,.79,.64), Vector3(.17,.15,.17), "ac8453")

func tavern_sign() -> void:
	piece("block", Vector3(0,.34,.39), Vector3(.083,.08,.85), "383f3c")
	piece("block", Vector3(0,.18,.42), Vector3(.066,.55,.065), "383f3c", Vector3(-.93,0,0))
	for z in [.27,.58]:
		piece("block", Vector3(0,.13,z), Vector3(.038,.40,.041), "784f32")
	piece("block", Vector3(0,-.22,.43), Vector3(.095,.58,.53), "473a31")
	piece("block", Vector3(.065,-.22,.43), Vector3(.07,.47,.42), "315459")
	piece("cylinder", Vector3(.13,-.18,.43), Vector3(.27,.094,.27), "c1a36a", Vector3(0,0,PI/2))
	for z in [.32,.51]:
		piece("block", Vector3(.177,-.27,z), Vector3(.037,.23,.043), "795c37", Vector3(-.73,0,0))
