class_name Stage
extends RefCounted
## Everything that makes one level different from another. Pure data: Level, Arena and
## SpawnManager read it. To add a level, add an entry in _build().

const ENDLESS_INDEX := 10
## Beating this many campaign levels opens the endless mode.
const ENDLESS_UNLOCK := 3

var index := 0
## Names this level in the save file. Never reuse or change one.
var save_id := 0
var title := ""
var goal := ""
var tip := ""
var bolt_target := 25
var time_limit := 120.0
## Escaping faster than this earns a star.
var par_time := 75.0
## Colours the whole yard. White leaves it as painted.
var mood := Color.WHITE
var dark := false
var endless := false
## "king", "baron" or empty.
var boss := ""
var hatch := Vector2(1146, 318)
## Seconds of difficulty curve skipped, so later levels start busier.
var head_start := 0.0
var enemy_cap := 99
## Special enemies: [kind, appears after seconds, most alive at once]
var specials: Array = []
## [kind, position, rotation]. Empty keeps the layout painted in the arena scene.
var obstacles: Array = []
## Oil puddles: x, y, radius.
var oil: Array[Vector3] = []
## Conveyor belts: [area, velocity]
var belts: Array = []
## Molten metal: x, y, radius.
var lava: Array[Vector3] = []
## Teleporters: [one end, other end]
var warps: Array = []
## Rotating beams: [centre, length, turning speed]. Put an obstacle at the centre.
var lasers: Array = []

static var _all: Array[Stage] = []


static func all() -> Array[Stage]:
	if _all.is_empty():
		_build()
	return _all


static func at(number: int) -> Stage:
	return all()[clampi(number, 0, all().size() - 1)]


static func _add(values: Dictionary) -> void:
	var stage := Stage.new()
	stage.index = _all.size()
	stage.save_id = stage.index
	for key: String in values:
		stage.set(key, values[key])
	_all.append(stage)


static func _build() -> void:
	_add({
		"title": "THE JUNKYARD", "goal": "COLLECT 25 BOLTS!", "tip": "Blast monsters into the fence. Dash to slip past them!",
		"par_time": 65.0,
	})
	_add({
		"title": "OIL ALLEY", "goal": "COLLECT 25 BOLTS!", "tip": "Oil makes everyone slide. Bandits steal bolts: blast them for gold!",
		"mood": Color(0.84, 0.8, 1.0), "hatch": Vector2(134, 330), "head_start": 12.0, "par_time": 65.0,
		"specials": [["bandit", 8.0, 1]],
		"obstacles": [["car", Vector2(330, 215), 0.4], ["car", Vector2(965, 515), -1.3], ["crate", Vector2(260, 490), 0.2],
			["tires", Vector2(1045, 225), 0.0], ["barrel", Vector2(790, 195), 0.0], ["barrel", Vector2(500, 555), 0.0],
			["crate_metal", Vector2(1130, 400), 0.1]],
		"oil": [Vector3(480, 285, 88), Vector3(870, 335, 105), Vector3(670, 530, 98), Vector3(1130, 560, 66)] as Array[Vector3],
	})
	_add({
		"title": "BOOM YARD", "goal": "COLLECT 25 BOLTS!", "tip": "Your shockwave lights red barrels. Then run!",
		"mood": Color(1.0, 0.87, 0.76), "hatch": Vector2(1146, 540), "head_start": 20.0, "par_time": 65.0,
		"specials": [["bomber", 6.0, 2]],
		"obstacles": [["bomb", Vector2(420, 235), 0.0], ["bomb", Vector2(860, 235), 0.0], ["bomb", Vector2(420, 525), 0.0],
			["bomb", Vector2(860, 525), 0.0], ["bomb", Vector2(190, 370), 0.0], ["bomb", Vector2(1085, 330), 0.0],
			["tires", Vector2(640, 200), 0.0], ["tires", Vector2(640, 570), 0.0], ["crate", Vector2(1050, 185), 0.2],
			["crate_metal", Vector2(240, 555), -0.2]],
	})
	_add({
		"title": "BELT CHAOS", "goal": "COLLECT 25 BOLTS!", "tip": "Belts carry bolts, monsters and you",
		"mood": Color(0.82, 1.0, 0.95), "hatch": Vector2(1150, 372), "head_start": 26.0, "par_time": 65.0,
		"specials": [["bandit", 10.0, 1], ["bomber", 25.0, 1]],
		"obstacles": [["crate", Vector2(310, 340), 0.15], ["crate_metal", Vector2(975, 380), -0.1], ["tires", Vector2(490, 292), 0.0],
			["tires", Vector2(810, 456), 0.0], ["bomb", Vector2(640, 594), 0.0], ["bomb", Vector2(190, 400), 0.0]],
		"belts": [[Rect2(140, 170, 1000, 74), Vector2(150, 0)], [Rect2(140, 496, 1000, 60), Vector2(-150, 0)]],
	})
	_add({
		"title": "BLACKOUT", "goal": "FIND 22 BOLTS!", "tip": "Watch for red eyes in the dark",
		"mood": Color(0.2, 0.2, 0.36), "dark": true, "bolt_target": 22, "hatch": Vector2(140, 200), "head_start": 22.0, "par_time": 65.0,
		"specials": [["bandit", 12.0, 1], ["bomber", 18.0, 1]],
		"obstacles": [["car", Vector2(330, 260), 0.9], ["car", Vector2(985, 480), -0.6], ["tires", Vector2(540, 200), 0.0],
			["tires", Vector2(760, 555), 0.0], ["crate", Vector2(480, 540), 0.3], ["crate", Vector2(830, 215), -0.2],
			["bomb", Vector2(1085, 225), 0.0], ["bomb", Vector2(210, 500), 0.0]],
	})
	_add({
		"title": "KING CRUSHER", "goal": "SCRAP THE KING!", "tip": "Make him ram a wall, then blast him while he's dizzy",
		"mood": Color(1.0, 0.76, 0.8), "boss": "king", "time_limit": 150.0, "hatch": Vector2(1146, 372), "par_time": 85.0,
		"head_start": 10.0, "enemy_cap": 4,
		"specials": [["bomber", 30.0, 1]],
		"obstacles": [["bomb", Vector2(250, 230), 0.0], ["bomb", Vector2(1030, 230), 0.0], ["bomb", Vector2(250, 535), 0.0],
			["bomb", Vector2(1030, 535), 0.0], ["tires", Vector2(640, 195), 0.0], ["tires", Vector2(640, 575), 0.0]],
	})
	_add({
		"save_id": 7, "title": "HOT METAL", "goal": "COLLECT 25 BOLTS!", "tip": "Knock them into the melt. Dash right over it!",
		"mood": Color(1.0, 0.8, 0.74), "hatch": Vector2(1146, 340), "head_start": 12.0, "par_time": 65.0,
		"specials": [["spitter", 14.0, 1], ["bandit", 22.0, 1]],
		"lava": [Vector3(420, 235, 62), Vector3(890, 235, 62), Vector3(640, 550, 66), Vector3(225, 480, 54)] as Array[Vector3],
		"obstacles": [["tires", Vector2(640, 200), 0.0], ["crate", Vector2(1065, 200), 0.2], ["barrel", Vector2(420, 565), 0.0],
			["crate_metal", Vector2(200, 270), -0.1], ["barrel", Vector2(870, 530), 0.0]],
	})
	_add({
		"save_id": 8, "title": "WARP WORKS", "goal": "COLLECT 25 BOLTS!", "tip": "Pads link by colour. Monsters use them too",
		"mood": Color(0.88, 0.82, 1.0), "hatch": Vector2(1146, 372), "head_start": 25.0, "par_time": 65.0,
		"specials": [["spitter", 10.0, 1], ["bomber", 20.0, 1], ["bandit", 15.0, 1]],
		"warps": [[Vector2(130, 200), Vector2(1140, 560)], [Vector2(1140, 200), Vector2(130, 560)], [Vector2(640, 190), Vector2(640, 575)]],
		"obstacles": [["crate", Vector2(320, 230), 0.1], ["crate", Vector2(320, 520), -0.1], ["crate_metal", Vector2(960, 230), 0.1],
			["crate_metal", Vector2(960, 520), -0.1], ["bomb", Vector2(480, 200), 0.0], ["bomb", Vector2(800, 560), 0.0]],
	})
	_add({
		"save_id": 9, "title": "LASER LINE", "goal": "COLLECT 25 BOLTS!", "tip": "Beams fling monsters too. Dash through them!",
		"mood": Color(0.62, 0.62, 0.84), "hatch": Vector2(134, 540), "head_start": 12.0, "par_time": 70.0,
		"specials": [["spitter", 14.0, 1], ["bomber", 22.0, 1]],
		"lasers": [[Vector2(370, 270), 175.0, 0.65], [Vector2(920, 470), 180.0, -0.6]],
		"obstacles": [["barrel", Vector2(370, 270), 0.0], ["barrel", Vector2(920, 470), 0.0], ["crate", Vector2(1090, 215), 0.2],
			["tires", Vector2(1120, 560), 0.0], ["crate_metal", Vector2(170, 200), 0.1], ["bomb", Vector2(650, 185), 0.0], ["tires", Vector2(480, 565), 0.0]],
	})
	_add({
		"save_id": 10, "title": "BARON GRAB", "goal": "GROUND THE BARON!", "tip": "Dodge his drop, then blast him while he's stuck",
		"mood": Color(0.84, 0.78, 1.0), "boss": "baron", "time_limit": 160.0, "hatch": Vector2(1146, 372), "par_time": 90.0,
		"head_start": 16.0, "enemy_cap": 4,
		"specials": [["spitter", 12.0, 1], ["bomber", 35.0, 1]],
		"obstacles": [["tires", Vector2(250, 240), 0.0], ["tires", Vector2(1030, 240), 0.0], ["tires", Vector2(250, 525), 0.0],
			["tires", Vector2(1030, 525), 0.0], ["bomb", Vector2(640, 190), 0.0], ["bomb", Vector2(640, 575), 0.0]],
	})
	_add({
		"save_id": 6, "title": "SCRAP STORM", "goal": "SURVIVE!", "tip": "Every 10 bolts, pick an upgrade",
		"mood": Color(0.8, 0.88, 1.0), "endless": true, "head_start": 15.0,
		"specials": [["bandit", 15.0, 1], ["bomber", 30.0, 2], ["spitter", 45.0, 2]],
		"obstacles": [["bomb", Vector2(260, 400), 0.0], ["bomb", Vector2(1030, 330), 0.0], ["crate", Vector2(420, 215), 0.2],
			["tires", Vector2(860, 215), 0.0], ["car", Vector2(1000, 520), 1.25], ["crate_metal", Vector2(170, 560), 0.1]],
		"oil": [Vector3(640, 215, 74), Vector3(1150, 200, 60)] as Array[Vector3],
		"belts": [[Rect2(360, 520, 480, 66), Vector2(140, 0)]],
	})
