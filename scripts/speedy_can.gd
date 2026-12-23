class_name SpeedyCan
extends EnemyBase
## Fast but light and clumsy. It carries its momentum, so it can be sidestepped,
## and a single slam flattens it.

const BASE_SPEED := 205.0
const SPEED_VARIATION := 0.08
const TURN_RATE := 2.7


func _configure(speed_bonus: float) -> void:
	speed = BASE_SPEED * speed_bonus * randf_range(1.0 - SPEED_VARIATION, 1.0 + SPEED_VARIATION)
	acceleration = 330.0
	knockback_factor = 1.35
	stun_seconds = 1.3
	slams_to_crush = 1
	crush_score = 100
	body_radius = 16.0


func _chase_velocity(direction: Vector2, delta: float) -> Vector2:
	if velocity.length() < speed * 0.3 or _detour > 0.0:
		return super(direction, delta)
	# Steer like a skidding cart instead of turning on the spot.
	var turn := clampf(velocity.angle_to(direction), -TURN_RATE * delta, TURN_RATE * delta)
	var cornering := remap(absf(velocity.angle_to(direction)), 0.0, PI, 1.0, 0.45)
	var pace := move_toward(velocity.length(), speed * cornering, acceleration * delta)
	return velocity.rotated(turn).normalized() * pace
