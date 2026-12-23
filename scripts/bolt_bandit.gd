class_name BoltBandit
extends EnemyBase
## Harmless but annoying: grabs bolts and runs. A blast makes it drop them as gold.

signal dropped(at: Vector2)
signal stole(at: Vector2)

const BASE_SPEED := 168.0
const GRAB_DISTANCE := 30.0
const MAX_LOOT := 2
## Carrying loot this long lets it get away.
const GETAWAY_SECONDS := 8.0

var loot := 0

var _carrying := 0.0


func _configure(speed_bonus: float) -> void:
	speed = BASE_SPEED * speed_bonus
	acceleration = 640.0
	knockback_factor = 1.25
	stun_seconds = 1.4
	slams_to_crush = 1
	crush_score = 250
	body_radius = 16.0
	dangerous = false


func blast(from: Vector2, force: float) -> void:
	super(from, force)
	_drop_loot()


func _crush() -> void:
	_drop_loot()
	super()


func _process_chase(delta: float) -> void:
	super(delta)
	if loot > 0:
		_carrying += delta
		if _carrying > GETAWAY_SECONDS:
			_vanish()
			return
	if loot >= MAX_LOOT:
		return
	for bolt: Bolt in get_tree().get_nodes_in_group("bolts"):
		if bolt.global_position.distance_to(global_position) < GRAB_DISTANCE and bolt.steal():
			loot += 1
			$Loot.visible = true
			visual.squash(5.0)
			stole.emit(global_position)
			return


func _contact() -> void:
	pass


func _goal() -> Vector2:
	if loot < MAX_LOOT:
		var best := Vector2.INF
		for bolt: Bolt in get_tree().get_nodes_in_group("bolts"):
			if best == Vector2.INF or bolt.global_position.distance_to(global_position) < best.distance_to(global_position):
				best = bolt.global_position
		if best != Vector2.INF:
			return best
	# Nothing to grab: keep to the side of the yard away from the robot.
	var middle := Arena.WALKABLE.get_center()
	var away := (global_position - target.global_position).normalized()
	return global_position + (away * 200.0 + (middle - global_position) * 0.45)


func _drop_loot() -> void:
	for i in loot:
		dropped.emit(global_position + Vector2.RIGHT.rotated(randf() * TAU) * 22.0 * i)
	loot = 0
	_carrying = 0.0
	$Loot.visible = false


func _vanish() -> void:
	state = State.DEAD
	remove_from_group("enemies")
	Fx.burst(get_parent(), global_position, Fx.DUST, 12, 200.0, Fx.PUFF, 0.9)
	queue_free()
