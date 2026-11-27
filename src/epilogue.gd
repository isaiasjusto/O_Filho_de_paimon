extends "res://src/stage.gd"

func _ready() -> void:
	super()
	picture("title")
	shade(Color("08070ce8"))
	label("O FAROL ESQUECIDO", Rect2(120, 204, 1040, 90), 54, GOLD, true)
	label("Uma única essência respondia ao seu chamado.\nMesmo assim, pela primeira vez, o farol ficou em silêncio.", Rect2(120, 311, 1040, 100), 25, IVORY, true)
	button("Voltar ao menu", Rect2(534, 468, 212, 48), func(): requested.emit("title")).grab_focus()
