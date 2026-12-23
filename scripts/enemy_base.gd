@abstract
class_name EnemyBase
extends CharacterBody2D
## Shared creature behaviour: pop in, chase, get blasted, recover, crumple.
## Subclasses tune it in _configure() and may override _chase_velocity().

signal crushed(enemy: EnemyBase)
signal bonked(at: Vector2)
signal melted(at: Vector2)

enum State { SPAWNING, CHASING, BLASTED, DEAD }

const SPAWN_SECONDS := 0.55
const BLAST_SPEED := 760.0
const BLAST_DECAY := 3.6
## Hitting something solid faster than this counts as a slam.
const SLAM_SPEED := 250.0
const SLAM_BOUNCE := 0.55
const SEPARATION_WEIGHT := 1.3
const AVOID_LOOKAHEAD := 46.0
const AVOID_WEIGHT := 1.9
## Bodies may overlap this much before it counts, so near misses feel fair.
const CONTACT_SLACK := 8.0
const STUCK_SECONDS := 0.7
const STUCK_SPEED_FRACTION := 0.2
const DETOUR_SECONDS := 0.55
const TOUCH_STUN := 0.55

var state := State.SPAWNING
var target: Player = null
var obstacles: Array[Obstacle] = []

# Set by _configure().
var speed := 90.0
var acceleration := 500.0
var knockback_factor := 1.0
var stun_seconds := 1.1
var slams_to_crush := 2
var crush_score := 150
var body_radius := 20.0
## False for creatures that only cause mischief.
var dangerous := true

var _stun := 0.0
var _stuck := 0.0
var _detour := 0.0
var _detour_side := 1.0

@onready var visual: EnemyVisual = $Visual


## speed_bonus is 1.0 at the start of a run and grows with time.
@abstract func _configure(speed_bonus: float) -> void


func setup(player: Player, avoid: Array[Obstacle], speed_bonus: float) -> void:
	target = player
	obstacles = avoid
	_configure(speed_bonus)


func _ready() -> void:
	add_to_group("enemies")
	visual.scale = Vector2.ZERO
	visual.set_process(false)
	var tween := create_tween()
	tween.tween_property(visual, "scale", Vector2(0.8, 1.25), SPAWN_SECONDS * 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "scale", Vector2.ONE, SPAWN_SECONDS * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_finish_spawn)


func _physics_process(delta: float) -> void:
	match state:
		State.CHASING:
			if _is_melting():
				_melt()
			elif is_frozen():
				velocity = Vector2.ZERO
			else:
				_process_chase(delta)
		State.BLASTED:
			_process_blast(delta)
	visual.velocity = velocity


## Power-up: everyone but the boss stands still for a moment.
func is_frozen() -> bool:
	return is_instance_valid(target) and target.freeze_left > 0.0


func can_be_struck() -> bool:
	return state != State.DEAD


func blast(from: Vector2, force: float) -> void:
	var away := (global_position - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT.rotated(randf() * TAU)
	_launch(away * BLAST_SPEED * force * knockback_factor, stun_seconds)
	visual.flash(Fx.CYAN)
	visual.squash(6.0)


## Standing too close to an explosion is fatal for scrap creatures.
func caught_in_explosion(_at: Vector2) -> void:
	_crush()


func _finish_spawn() -> void:
	visual.set_process(true)
	if state == State.SPAWNING:
		state = State.CHASING


func _launch(launch_velocity: Vector2, stun: float) -> void:
	velocity = launch_velocity
	_stun = stun
	state = State.BLASTED
	visual.mood = EnemyVisual.Mood.STUNNED


func _process_chase(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var direction := (_seek_direction() + _separation()).limit_length(1.0)
	velocity = _chase_velocity(direction, delta * _grip())
	move_and_slide()
	_ride_belt(delta)
	_watch_for_stuck(delta)
	if _touches_player():
		_contact()


func _contact() -> void:
	if target.take_hit(global_position):
		visual.squash(5.0)
		_launch((global_position - target.global_position).normalized() * 220.0, TOUCH_STUN)


func _is_melting() -> bool:
	return is_instance_valid(target) and target.arena and target.arena.hazards.lava_at(global_position) != Vector3.ZERO


func _melt() -> void:
	melted.emit(global_position)
	_crush()


func _grip() -> float:
	return target.arena.hazards.grip_at(global_position) if target.arena else 1.0


func _ride_belt(delta: float) -> void:
	if target.arena:
		var flow := target.arena.hazards.flow_at(global_position)
		if flow != Vector2.ZERO:
			move_and_collide(flow * delta)


func _chase_velocity(direction: Vector2, delta: float) -> Vector2:
	return velocity.move_toward(direction * speed, acceleration * delta)


func _process_blast(delta: float) -> void:
	_stun -= delta
	# On oil they keep sliding, usually into something hard.
	velocity *= exp(-BLAST_DECAY * (0.4 if is_instance_valid(target) and _grip() < 1.0 else 1.0) * delta)
	var incoming := velocity
	if move_and_slide():
		var collision := get_last_slide_collision()
		var impact := -incoming.dot(collision.get_normal())
		if impact > SLAM_SPEED:
			_slam(collision)
			if state == State.DEAD:
				return
		velocity = incoming.bounce(collision.get_normal()) * SLAM_BOUNCE
	if _is_melting():
		_melt()
		return
	_bowl_over_neighbours()
	if _stun <= 0.0:
		state = State.CHASING
		visual.mood = EnemyVisual.Mood.CHASE


func _slam(collision: KinematicCollision2D) -> void:
	slams_to_crush -= 1
	visual.squash(9.0)
	visual.flash(Color.WHITE)
	var obstacle := collision.get_collider() as Obstacle
	if obstacle:
		obstacle.wobble()
	if slams_to_crush <= 0:
		_crush()
	else:
		bonked.emit(collision.get_position())


func _crush() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	remove_from_group("enemies")
	velocity = Vector2.ZERO
	collision_layer = 0
	crushed.emit(self)
	visual.set_process(false)
	var tween := create_tween()
	tween.tween_property(visual, "scale", Vector2(1.5, 0.25), 0.09)
	tween.tween_property(visual, "scale", Vector2(0.0, 0.0), 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(queue_free)


## A flying creature knocks over the ones it runs into, like bowling pins.
func _bowl_over_neighbours() -> void:
	if velocity.length() < SLAM_SPEED:
		return
	for other: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		if other == self or other.state != State.CHASING:
			continue
		var offset := other.global_position - global_position
		if offset.length() < body_radius + other.body_radius and offset.dot(velocity) > 0.0:
			other._launch(offset.normalized() * velocity.length() * 0.8, other.stun_seconds * 0.7)
			other.visual.flash(Color.WHITE)
			velocity *= 0.7
			bonked.emit(other.global_position)


func _touches_player() -> bool:
	var reach := body_radius + Player.BODY_RADIUS - CONTACT_SLACK
	return global_position.distance_squared_to(target.global_position) < reach * reach


func _goal() -> Vector2:
	return target.global_position


## Heads for the goal and curves around obstacles on the way.
func _seek_direction() -> Vector2:
	var to_target := _goal() - global_position
	var direction := to_target.normalized()
	if _detour > 0.0:
		return direction.rotated(_detour_side * PI * 0.5)
	for obstacle in obstacles:
		direction += _swerve(obstacle.global_position, obstacle.avoid_radius, direction, to_target.length())
	if target.arena:
		for pool in target.arena.hazards.lava:
			var center := Vector2(pool.x, pool.y)
			direction += _swerve(center, pool.z + 6.0, direction, to_target.length()) * 1.4
			# Never step in, even when the robot stands right behind it.
			var away := global_position - center
			direction += away.normalized() * 3.0 * clampf(1.0 - (away.length() - pool.z) / 24.0, 0.0, 1.0)
	return direction.normalized()


func _swerve(center: Vector2, radius: float, direction: Vector2, target_distance: float) -> Vector2:
	var offset := center - global_position
	var gap := offset.length() - radius - body_radius
	if gap > AVOID_LOOKAHEAD or offset.dot(direction) <= 0.0 or offset.length() > target_distance + 20.0:
		return Vector2.ZERO
	var side := offset.normalized().orthogonal()
	if side.dot(direction) < 0.0:
		side = -side
	return side * AVOID_WEIGHT * (1.0 - clampf(gap / AVOID_LOOKAHEAD, 0.0, 1.0))


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for other: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		if other == self:
			continue
		var offset := global_position - other.global_position
		var spacing := (body_radius + other.body_radius) * 1.15
		var distance := offset.length()
		if distance < spacing and distance > 0.01:
			push += offset / distance * (1.0 - distance / spacing)
	return push * SEPARATION_WEIGHT


func _watch_for_stuck(delta: float) -> void:
	_detour = maxf(_detour - delta, 0.0)
	if get_real_velocity().length() > speed * STUCK_SPEED_FRACTION:
		_stuck = 0.0
		return
	_stuck += delta
	if _stuck > STUCK_SECONDS:
		_stuck = 0.0
		_detour = DETOUR_SECONDS
		_detour_side = 1.0 if randf() < 0.5 else -1.0
