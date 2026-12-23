class_name Arena
extends Node2D
## The junkyard: playfield bounds, safe spawn points and the scenery around the fence.

const PLAYFIELD := Rect2(44.0, 92.0, 1192.0, 540.0)
## Where feet can go. The far fence is drawn standing up, so it takes a bit more room.
const WALKABLE := Rect2(44.0, 120.0, 1192.0, 512.0)
## Room a bolt needs so the robot can always reach it.
const BOLT_CLEARANCE := 34.0
const BOLT_WALL_INSET := 38.0
const EDGE_INSET := 34.0
const PLACEMENT_ATTEMPTS := 40
const SCENERY_SEED := 25

const JUNK: Array[Texture2D] = [
	preload("res://assets/environment/car_blue_1.png"),
	preload("res://assets/environment/car_red_4.png"),
	preload("res://assets/environment/car_green_2.png"),
	preload("res://assets/environment/car_yellow_3.png"),
	preload("res://assets/environment/car_black_5.png"),
	preload("res://assets/environment/crateMetal.png"),
	preload("res://assets/environment/crateWood.png"),
	preload("res://assets/environment/tires_white.png"),
	preload("res://assets/environment/barrelRust_top.png"),
	preload("res://assets/environment/barrelGreen_top.png"),
]
const CAR_COUNT := 5
const JUNK_TINT := Color(0.66, 0.6, 0.74)

const OBSTACLE_SCENES := {
	"barrel": preload("res://scenes/environment/barrel.tscn"),
	"bomb": preload("res://scenes/environment/explosive_barrel.tscn"),
	"car": preload("res://scenes/environment/car_wreck.tscn"),
	"crate": preload("res://scenes/environment/crate.tscn"),
	"crate_metal": preload("res://scenes/environment/crate_metal.tscn"),
	"tires": preload("res://scenes/environment/tires.tscn"),
}

var hazards := ArenaHazards.new()
var warps := WarpPads.new()
var lasers: Array[LaserTurret] = []

@onready var _junk_pile: Node2D = $JunkPile
@onready var _obstacles: Node2D = $Obstacles


func _ready() -> void:
	add_child(hazards)
	move_child(hazards, $Decals.get_index() + 1)
	hazards.add_sibling(warps)
	_pile_junk()


## Swaps the painted layout for the one this stage asks for.
func build(stage: Stage) -> void:
	hazards.oil = stage.oil
	hazards.belts = stage.belts
	hazards.lava = stage.lava
	warps.pairs = stage.warps
	hazards.queue_redraw()
	if stage.obstacles.is_empty():
		return
	for node in _obstacles.get_children():
		_obstacles.remove_child(node)
		node.queue_free()
	for entry: Array in stage.obstacles:
		var obstacle: Obstacle = OBSTACLE_SCENES[entry[0]].instantiate()
		obstacle.position = entry[1]
		obstacle.rotation = entry[2]
		_obstacles.add_child(obstacle)
	for entry: Array in stage.lasers:
		var turret := LaserTurret.new()
		turret.position = entry[0]
		turret.length = entry[1]
		turret.spin = entry[2]
		add_child(turret)
		lasers.append(turret)


func obstacles() -> Array[Obstacle]:
	var result: Array[Obstacle] = []
	for node in $Obstacles.get_children():
		result.append(node as Obstacle)
	return result


## True if a robot-sized object fits here.
func is_clear(point: Vector2, clearance := BOLT_CLEARANCE) -> bool:
	if not WALKABLE.grow(-BOLT_WALL_INSET).has_point(point) or hazards.near_lava(point, clearance):
		return false
	for pair: Array in warps.pairs:
		if minf(point.distance_to(pair[0]), point.distance_to(pair[1])) < WarpPads.RADIUS + clearance:
			return false
	for obstacle in obstacles():
		if obstacle.global_position.distance_to(point) < obstacle.avoid_radius + clearance:
			return false
	return true


## A free spot at least min_distance from every point in avoid.
func random_point(avoid: Array[Vector2], min_distance: float) -> Vector2:
	var area := WALKABLE.grow(-BOLT_WALL_INSET)
	var best := area.get_center()
	var best_distance := -1.0
	for attempt in PLACEMENT_ATTEMPTS:
		var point := Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
		if not is_clear(point):
			continue
		var nearest := INF
		for other in avoid:
			nearest = minf(nearest, point.distance_to(other))
		if nearest >= min_distance:
			return point
		if nearest > best_distance:
			best_distance = nearest
			best = point
	return best


## A spot along the fence, kept away from the player.
func random_edge_point(player_position: Vector2, min_distance: float) -> Vector2:
	var area := WALKABLE.grow(-EDGE_INSET)
	var best := area.position
	for attempt in PLACEMENT_ATTEMPTS:
		var point := Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
		match randi() % 4:
			0: point.x = area.position.x
			1: point.x = area.end.x
			2: point.y = area.position.y
			3: point.y = area.end.y
		if hazards.near_lava(point, EDGE_INSET):
			continue
		if point.distance_to(player_position) >= min_distance:
			return point
		if point.distance_to(player_position) > best.distance_to(player_position):
			best = point
	return best


## Fills the margin outside the fence. Seeded, so the yard always looks the same.
func _pile_junk() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SCENERY_SEED
	for band: Rect2 in [Rect2(-30, -20, 1340, 84), Rect2(-30, 662, 1340, 84), Rect2(-26, 70, 40, 600), Rect2(1266, 70, 40, 600),
			# Seen only on screens wider than 16:9.
			Rect2(-360, -20, 330, 766), Rect2(1310, -20, 330, 766)]:
		var count := int(band.get_area() / 1500.0)
		for i in count:
			var sprite := Sprite2D.new()
			var index := rng.randi() % JUNK.size()
			sprite.texture = JUNK[index]
			sprite.position = band.position + Vector2(rng.randf(), rng.randf()) * band.size
			sprite.rotation = rng.randf() * TAU
			sprite.scale = Vector2.ONE * (0.95 if index < CAR_COUNT else 1.0)
			sprite.modulate = JUNK_TINT.darkened(rng.randf() * 0.25)
			_junk_pile.add_child(sprite)
