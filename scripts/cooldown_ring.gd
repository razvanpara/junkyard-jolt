class_name CooldownRing
extends Node2D
## Thin arc under the robot that fills while the shockwave recharges.

const RADIUS := 34.0
const FLATTEN := 0.55

var charge := 1.0:
	set(value):
		if value != charge:
			charge = value
			queue_redraw()

var _pop := 0.0


func pop() -> void:
	var tween := create_tween()
	tween.tween_method(_set_pop, 1.0, 0.0, 0.35)


func _set_pop(value: float) -> void:
	_pop = value
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, FLATTEN))
	if charge < 1.0:
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, Color(0, 0, 0, 0.3), 6.0, true)
		draw_arc(Vector2.ZERO, RADIUS, -PI / 2, -PI / 2 + TAU * charge, 40, Fx.CYAN, 5.0, true)
	elif _pop > 0.0:
		draw_arc(Vector2.ZERO, RADIUS + (1.0 - _pop) * 16.0, 0.0, TAU, 40, Color(Fx.CYAN, _pop), 6.0 * _pop + 1.0, true)
