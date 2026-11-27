extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var main: Control = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if main.get("stage") != "title" or main.get("active") == null:
		quit(1)
		return
	print("SMOKE_OK")
	quit(0)
