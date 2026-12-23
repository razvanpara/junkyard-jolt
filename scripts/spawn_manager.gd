class_name SpawnManager
extends Node
## Decides what appears, where and when. Difficulty is a pure function of elapsed time.

signal enemy_spawned(enemy: EnemyBase)
signal bolt_spawned(bolt: Bolt)
signal enemy_announced(at: Vector2)
signal power_up_spawned(power_up: PowerUp)

const GREMLIN_SCENE := preload("res://scenes/enemies/scrap_gremlin.tscn")
const CAN_SCENE := preload("res://scenes/enemies/speedy_can.tscn")
const SPECIAL_SCENES := {
	"bandit": preload("res://scenes/enemies/bolt_bandit.tscn"),
	"bomber": preload("res://scenes/enemies/fuse_bomber.tscn"),
	"spitter": preload("res://scenes/enemies/nut_spitter.tscn"),
}
const SPECIAL_CHANCE := 0.45
const BOSS_SCENES := {
	"king": preload("res://scenes/enemies/king_crusher.tscn"),
	"baron": preload("res://scenes/enemies/baron_grab.tscn"),
}
const BOLT_SCENE := preload("res://scenes/collectibles/bolt.tscn")

## Difficulty keyframes, interpolated in between:
## [elapsed seconds, spawn interval, max alive, share of cans, speed bonus]
const DIFFICULTY := [
	[0.0, 4.0, 3.0, 0.0, 1.0],
	[20.0, 3.5, 4.0, 0.0, 1.03],
	[40.0, 2.8, 6.0, 0.0, 1.08],
	[42.0, 2.7, 6.0, 0.35, 1.08],
	[60.0, 2.3, 8.0, 0.4, 1.15],
	[90.0, 1.6, 11.0, 0.45, 1.26],
	[120.0, 1.2, 14.0, 0.5, 1.4],
]
const FIRST_ENEMY_DELAY := 2.2
const ANNOUNCE_SECONDS := 0.8
const ENEMY_SAFE_DISTANCE := 290.0

const BOLT_START_COUNT := 4
const BOLT_WAVE_INTERVAL := 6.5
## An empty yard refills sooner, which rewards fast players.
const BOLT_REFILL_DELAY := 2.8
const BOLT_MAX := 7
const BOLT_TRAIL_CHANCE := 0.4
const BOLT_TRAIL_SPACING := 74.0
const BOLT_PLAYER_DISTANCE := 170.0
const BOLT_SPACING := 130.0
const BOLT_DROP_INSET := 24.0

const POWER_UP_FIRST := 14.0
const POWER_UP_INTERVAL := Vector2(15.0, 22.0)
## In the endless mode enemies keep getting faster after the curve ends, by this much a minute.
const ENDLESS_SPEEDUP := 0.12

const ATTRACT_MAX_ENEMIES := 4
const ATTRACT_CAN_SHARE := 0.3

var elapsed := 0.0
var attract_mode := false
var stage: Stage = Stage.at(0)

var _arena: Arena
var _player: Player
var _entities: Node2D
var _bolts: Node2D
var _enemy_timer := FIRST_ENEMY_DELAY
var _bolt_timer := BOLT_WAVE_INTERVAL
var _bolts_enabled := true
var _announced := 0
var _power_timer := POWER_UP_FIRST
var _last_power := -1


static func difficulty_at(time: float) -> Dictionary:
	var previous: Array = DIFFICULTY[0]
	for frame: Array in DIFFICULTY:
		if time < frame[0]:
			var weight := inverse_lerp(previous[0], frame[0], time)
			return _difficulty(lerpf(previous[1], frame[1], weight), lerpf(previous[2], frame[2], weight),
					lerpf(previous[3], frame[3], weight), lerpf(previous[4], frame[4], weight))
		previous = frame
	return _difficulty(previous[1], previous[2], previous[3], previous[4])


static func _difficulty(interval: float, max_alive: float, can_share: float, speed_bonus: float) -> Dictionary:
	return {"interval": interval, "max_alive": int(max_alive), "can_share": can_share, "speed_bonus": speed_bonus}


func begin(arena: Arena, player: Player, entities: Node2D, bolts: Node2D) -> void:
	_arena = arena
	_player = player
	_entities = entities
	_bolts = bolts
	# The opening bolts sit close by, so the first pickup happens within a second or two.
	for offset: Vector2 in [Vector2(150, 0), Vector2(225, 0), Vector2(-190, 40)]:
		_spawn_bolt(player.position + offset)
	for i in BOLT_START_COUNT - 3:
		_spawn_bolt(_free_bolt_point())
	set_physics_process(true)


func stop_bolts() -> void:
	_bolts_enabled = false


## Streak reward: a golden bolt drops within easy reach.
func spawn_bonus_bolt() -> void:
	var best := _player.position
	for attempt in 24:
		var point := _player.position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(110.0, 170.0)
		if _arena.is_clear(point):
			best = point
			break
	if best == _player.position:
		best = _free_bolt_point()
	_spawn_bolt(best, true)


func spawn_boss() -> Boss:
	var boss: Boss = BOSS_SCENES[stage.boss].instantiate()
	boss.position = Vector2(1130, 372)
	boss.setup(_player, _arena.obstacles(), 1.0)
	_entities.add_child(boss)
	enemy_spawned.emit(boss)
	return boss


## Loot shaken out of a bandit.
func drop_gold(at: Vector2) -> void:
	var area := Arena.WALKABLE.grow(-BOLT_DROP_INSET)
	at = at.clamp(area.position, area.end)
	_spawn_bolt(_free_bolt_point() if _arena.hazards.near_lava(at, BOLT_DROP_INSET) else at, true)


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	elapsed += delta
	_tick_enemies(delta)
	if _bolts_enabled:
		_tick_bolts(delta)
	if not attract_mode:
		_tick_power_ups(delta)


func _tick_enemies(delta: float) -> void:
	_enemy_timer -= delta
	if _enemy_timer > 0.0:
		return
	var difficulty := difficulty_at(elapsed + stage.head_start)
	var limit: int = ATTRACT_MAX_ENEMIES if attract_mode else mini(difficulty.max_alive, stage.enemy_cap)
	if stage.endless:
		difficulty.speed_bonus += maxf(elapsed - 90.0, 0.0) / 60.0 * ENDLESS_SPEEDUP
	if get_tree().get_node_count_in_group("enemies") + _announced >= limit:
		_enemy_timer = 0.25
		return
	_enemy_timer = difficulty.interval
	var can_share: float = ATTRACT_CAN_SHARE if attract_mode else difficulty.can_share
	var special := _pick_special()
	if special:
		_announce_enemy(special, difficulty.speed_bonus)
	else:
		_announce_enemy(CAN_SCENE if _needs_can(can_share) else GREMLIN_SCENE, difficulty.speed_bonus)


func _pick_special() -> PackedScene:
	for entry: Array in stage.specials:
		if elapsed < entry[1] or randf() > SPECIAL_CHANCE:
			continue
		var alive := get_tree().get_nodes_in_group("enemies").filter(func(enemy: Node) -> bool:
			return enemy.scene_file_path == (SPECIAL_SCENES[entry[0]] as PackedScene).resource_path).size()
		if alive < entry[2]:
			return SPECIAL_SCENES[entry[0]]
	return null


## Steers the living crowd toward the wanted mix, so cans reliably show up on cue.
func _needs_can(can_share: float) -> bool:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var cans := enemies.filter(func(enemy: Node) -> bool: return enemy is SpeedyCan).size()
	return cans < can_share * (enemies.size() + 1)


func _announce_enemy(scene: PackedScene, speed_bonus: float) -> void:
	var at := _arena.random_edge_point(_player.position, ENEMY_SAFE_DISTANCE)
	_announced += 1
	enemy_announced.emit(at)
	await get_tree().create_timer(ANNOUNCE_SECONDS, false, true).timeout
	_announced -= 1
	if not is_physics_processing():
		return
	# The player may have walked over during the warning.
	if at.distance_to(_player.position) < ENEMY_SAFE_DISTANCE * 0.5:
		at = _arena.random_edge_point(_player.position, ENEMY_SAFE_DISTANCE)
	var enemy: EnemyBase = scene.instantiate()
	enemy.position = at
	enemy.setup(_player, _arena.obstacles(), speed_bonus)
	_entities.add_child(enemy)
	enemy_spawned.emit(enemy)


func _tick_power_ups(delta: float) -> void:
	_power_timer -= delta
	if _power_timer > 0.0:
		return
	_power_timer = randf_range(POWER_UP_INTERVAL.x, POWER_UP_INTERVAL.y)
	if get_tree().get_node_count_in_group("power_ups") > 0:
		return
	var kinds := [PowerUp.Kind.OVERDRIVE, PowerUp.Kind.SHIELD, PowerUp.Kind.TURBO, PowerUp.Kind.FREEZE]
	if _player.health < Player.MAX_HEALTH:
		kinds.append(PowerUp.Kind.REPAIR)
	kinds.erase(_last_power)
	_last_power = kinds.pick_random()
	spawn_power_up(_last_power, _free_bolt_point())


func spawn_power_up(kind: PowerUp.Kind, at: Vector2) -> void:
	var power_up := PowerUp.new()
	power_up.kind = kind
	power_up.position = at
	power_up.target = _player
	_entities.add_child(power_up)
	power_up_spawned.emit(power_up)


func _tick_bolts(delta: float) -> void:
	_bolt_timer -= delta
	var on_field := _bolts.get_child_count()
	if on_field == 0:
		_bolt_timer = minf(_bolt_timer, BOLT_REFILL_DELAY)
	if _bolt_timer > 0.0 or on_field >= BOLT_MAX:
		return
	_bolt_timer = BOLT_WAVE_INTERVAL
	if randf() < BOLT_TRAIL_CHANCE:
		_spawn_trail()
	else:
		_spawn_bolt(_free_bolt_point())


## Three bolts in a row: an invitation to start a streak.
func _spawn_trail() -> void:
	var start := _free_bolt_point()
	var heading := Vector2.RIGHT.rotated(randf() * TAU)
	_spawn_bolt(start)
	for side: float in [1.0, -1.0]:
		var point := start + heading * BOLT_TRAIL_SPACING * side
		_spawn_bolt(point if _arena.is_clear(point) else _free_bolt_point())


func _free_bolt_point() -> Vector2:
	var avoid: Array[Vector2] = []
	for bolt: Node2D in _bolts.get_children():
		avoid.append(bolt.position)
	avoid.append(_player.position)
	return _arena.random_point(avoid, BOLT_PLAYER_DISTANCE if avoid.size() < 4 else BOLT_SPACING)


func _spawn_bolt(at: Vector2, golden := false) -> void:
	var bolt: Bolt = BOLT_SCENE.instantiate()
	bolt.position = at
	bolt.golden = golden
	bolt.target = _player
	_bolts.add_child(bolt)
	bolt_spawned.emit(bolt)
