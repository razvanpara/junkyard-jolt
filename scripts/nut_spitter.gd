class_name NutSpitter
extends EnemyBase
## Keeps its distance and spits nuts. The shockwave sends them straight back.

signal spat(from: Vector2, direction: Vector2)

const BASE_SPEED := 96.0
const KEEP_DISTANCE := 285.0
const RELOAD_SECONDS := 2.6
const WIND_UP := 0.5

var _reload := RELOAD_SECONDS * randf_range(0.6, 1.0)


func _configure(speed_bonus: float) -> void:
	speed = BASE_SPEED * speed_bonus
	acceleration = 420.0
	knockback_factor = 1.2
	stun_seconds = 1.3
	slams_to_crush = 1
	crush_score = 200
	body_radius = 17.0


func _process_chase(delta: float) -> void:
	super(delta)
	_reload -= delta
	# Swells up before it spits.
	visual.modulate = Color.WHITE.lerp(Color(1.7, 1.7, 1.0), clampf(1.0 - _reload / WIND_UP, 0.0, 1.0))
	if _reload <= 0.0:
		_reload = RELOAD_SECONDS
		visual.squash(-7.0)
		var direction := global_position.direction_to(target.global_position)
		spat.emit(global_position + direction * 26.0 + Vector2(0, -8), direction)


func _chase_velocity(direction: Vector2, delta: float) -> Vector2:
	return super(direction * (0.2 if _reload < WIND_UP else 1.0), delta)


func _goal() -> Vector2:
	var away := (global_position - target.global_position).normalized()
	return target.global_position + away.rotated(0.45) * KEEP_DISTANCE
