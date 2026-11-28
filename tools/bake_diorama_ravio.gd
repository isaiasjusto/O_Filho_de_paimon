extends SceneTree

const Rig := preload("res://src/region/diorama/ravio_rig.gd")
const TILE := Vector2i(72, 86)
const COLS := 12
const CAST := ["ravio", "ivo", "fisher", "prior", "vendor", "worker", "mariner", "host"]
var preview: SubViewport
var actor: Node3D
var view: Camera3D

func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("O bake precisa de renderização 3D.")
		quit(2)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	preview = SubViewport.new()
	preview.size = TILE
	preview.own_world_3d = true
	preview.transparent_bg = true
	preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview.msaa_3d = Viewport.MSAA_2X
	root.add_child(preview)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("fff0df")
	sky.environment.ambient_light_energy = 0.78
	preview.add_child(sky)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-37,-39,0)
	key.light_color = Color("fff1db")
	key.light_energy = 0.69
	preview.add_child(key)
	view = Camera3D.new()
	view.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.size = 1.86
	view.current = true
	preview.add_child(view)
	for style in CAST:
		actor = Rig.new()
		actor.style = style
		preview.add_child(actor)
		var atlas := Image.create_empty(TILE.x * COLS, TILE.y * 24, false, Image.FORMAT_RGBA8)
		for gait_index in 3:
			var gait: String = ["idle", "walk", "run"][gait_index]
			for face in 8:
				var theta := (face-4) * PI * 0.25
				view.look_at_from_position(Vector3(sin(theta)*4.0,1.55,cos(theta)*4.0),Vector3(0.0,.756,0.0))
				key.rotation_degrees.y = rad_to_deg(theta) - 45
				var poses := 6 if gait == "idle" else 12
				for frame in poses:
					actor.pose(float(frame) / poses, gait)
					await RenderingServer.frame_post_draw
					var raster := pixel_finish(preview.get_texture().get_image())
					atlas.blit_rect(raster, Rect2i(Vector2i.ZERO,TILE),Vector2i(frame*TILE.x,(face + gait_index * 8)*TILE.y))
		var path := "res://assets/art/aldeia_elenco_%s.png" % style
		if atlas.save_png(path) != OK:
			printerr("Falha ao gravar " + path)
			quit(1)
			return
		print("BAKE_OK ",path)
		preview.remove_child(actor)
		actor.queue_free()
	quit()

func pixel_finish(source: Image) -> Image:
	source.convert(Image.FORMAT_RGBA8)
	source.resize(46, 54, Image.INTERPOLATE_LANCZOS)
	var sprite := Image.create_empty(46, 54, false, Image.FORMAT_RGBA8)
	for y in range(1, 53):
		for x in range(1, 45):
			var color := source.get_pixel(x, y)
			if color.a < 0.49: continue
			var edge := minf(minf(source.get_pixel(x-1,y).a, source.get_pixel(x+1,y).a), minf(source.get_pixel(x,y-1).a, source.get_pixel(x,y+1).a))
			if edge < 0.32: color = color.darkened(0.28)
			color = Color(snappedf(color.r, 0.056), snappedf(color.g, 0.056), snappedf(color.b, 0.056), 1.0)
			sprite.set_pixel(x, y, color)
	sprite.resize(TILE.x, TILE.y, Image.INTERPOLATE_NEAREST)
	return sprite
