extends RefCounted

const IDS := ["village", "pilgrim_road", "hanged_woods", "chapel_ruins", "gorge", "tower_gate"]
const NAMES := ["Aldeia costeira", "Estrada dos Peregrinos", "Bosque dos Enforcados", "Ruínas da Capela", "Desfiladeiro", "Torre Abandonada"]
const ROOMS := ["inn", "smithy", "church"]
const ROOM_NAMES := ["Taverna da Maré", "Forja de Sal", "Igreja Angelical"]
const POINTS := [Vector2(172, 466), Vector2(260, 394), Vector2(214, 309), Vector2(344, 251), Vector2(394, 167), Vector2(504, 101)]

static func map_index(stage: String) -> int:
	if stage in ROOMS: return 0
	if stage == "woods_trial": return 2
	if stage in preload("res://src/descent.gd").CHECKPOINTS and stage not in IDS and stage != "intro": return 5
	return maxi(0, IDS.find(stage))
