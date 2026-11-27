extends RefCounted

const SPRITES := [
	Rect2(5, 144, 413, 693), Rect2(492, 157, 266, 680),
	Rect2(854, 153, 393, 684), Rect2(1260, 96, 514, 741),
]

static func character(index: int) -> AtlasTexture:
	var slice := AtlasTexture.new()
	slice.atlas = preload("res://assets/art/sprites.png")
	slice.region = SPRITES[index]
	slice.filter_clip = true
	return slice

static func portrait(index: int) -> AtlasTexture:
	var slice := AtlasTexture.new()
	slice.atlas = preload("res://assets/art/portraits.png")
	slice.region = Rect2(887 * index, 0, 887, 887)
	slice.filter_clip = true
	return slice

const DESCENT := [
	Rect2(0, 158, 370, 541), Rect2(389, 343, 412, 358), Rect2(815, 20, 437, 679),
	Rect2(1255, 36, 413, 662), Rect2(1700, 19, 472, 679),
]

static func descent(index: int) -> AtlasTexture:
	var slice := AtlasTexture.new()
	slice.atlas = preload("res://assets/art/descent_units.png")
	slice.region = DESCENT[index]
	slice.filter_clip = true
	return slice
