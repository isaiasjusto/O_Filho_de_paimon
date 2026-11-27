extends SceneTree

func _init() -> void:
	var main: Control = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if main == null:
		quit(1)
		return
	print("SMOKE_OK")
	quit(0)
