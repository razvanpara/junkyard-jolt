class_name Spring
extends RefCounted
## Tiny damped spring. Drives squash-and-stretch: kick it, then read value every frame.

var value := 0.0
var velocity := 0.0
var stiffness: float
var damping: float


func _init(p_stiffness := 420.0, p_damping := 16.0) -> void:
	stiffness = p_stiffness
	damping = p_damping


func kick(impulse: float) -> void:
	velocity += impulse


func step(delta: float) -> float:
	# Sub-step so a slow frame can't make the spring explode.
	var remaining := minf(delta, 0.1)
	while remaining > 0.0:
		var dt := minf(remaining, 1.0 / 120.0)
		velocity += (-stiffness * value - damping * velocity) * dt
		value += velocity * dt
		remaining -= dt
	value = clampf(value, -0.45, 0.45)
	return value


func as_scale() -> Vector2:
	return Vector2(1.0 + value, 1.0 - value)
