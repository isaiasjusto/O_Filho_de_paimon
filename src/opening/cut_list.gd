extends RefCounted

const SHOTS := [
	{"until": 10.0, "art": "war", "start": Vector2(-0.20, 0.03), "stop": Vector2(0.46, -0.17), "zoom": Vector2(1.04, 1.18), "fx": 0, "grade": Color("5d3326")},
	{"until": 20.0, "art": "seven", "start": Vector2(0.0, -0.24), "stop": Vector2(0.0, 0.28), "zoom": Vector2(1.21, 1.05), "fx": 1, "grade": Color("56412a")},
	{"until": 30.0, "art": "duel", "start": Vector2(0.58, -0.10), "stop": Vector2(-0.38, 0.22), "zoom": Vector2(1.08, 1.28), "fx": 2, "grade": Color("62413d")},
	{"until": 40.0, "art": "crypt", "start": Vector2(-0.46, 0.28), "stop": Vector2(0.28, -0.04), "zoom": Vector2(1.19, 1.07), "fx": 3, "grade": Color("513747"), "actors": "demons"},
	{"until": 52.5, "art": "chaos", "start": Vector2(0.26, -0.08), "stop": Vector2(-0.27, 0.14), "zoom": Vector2(1.02, 1.19), "fx": 4, "grade": Color("563368")},
	{"until": 62.5, "art": "prison", "start": Vector2(0.36, -0.30), "stop": Vector2(-0.14, 0.20), "zoom": Vector2(1.08, 1.28), "fx": 5, "grade": Color("573163"), "actors": "transformation"},
	{"until": 71.25, "art": "duel", "start": Vector2(-0.34, -0.41), "stop": Vector2(0.45, 0.12), "zoom": Vector2(1.44, 1.09), "fx": 6, "grade": Color("60335b"), "actors": "wings"},
	{"until": 80.0, "art": "region_tower", "start": Vector2(0.31, 0.08), "stop": Vector2(0.02, -0.13), "zoom": Vector2(1.17, 1.05), "fx": 7, "grade": Color("303b57")},
]
const DURATION := 80.0

static func shot_for(second: float) -> int:
	for i in SHOTS.size():
		if second < SHOTS[i].until: return i
	return SHOTS.size() - 1
