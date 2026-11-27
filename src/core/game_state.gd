extends Node

var chapters_completed: int = 0
var paimon_restored_essence: int = 1
var current_chapter: String = "Prólogo: O Farol Esquecido"

func restore_essence(amount: int = 1) -> void:
	paimon_restored_essence = min(paimon_restored_essence + amount, 7)
