class_name PowerAura
extends Node2D
## Shows active power-ups on the robot: a bubble for the shield, a ring that runs out for the rest.

var shield := false
var color := Color.WHITE
## 0 to 1, how much of the timed power-up is left.
var remaining := 0.0

var _time := 0.0
var _was_visible := false


func _process(delta: float) -> void:
	_time += delta
	var active := shield or remaining > 0.0
	if active or _was_visible:
		queue_redraw()
	_was_visible = active


func _draw() -> void:
	if shield:
		var radius := 40.0 + sin(_time * 5.0) * 1.5
		draw_circle(Vector2(0, -8), radius, Color(Fx.GREEN, 0.14))
		draw_arc(Vector2(0, -8), radius, 0.0, TAU, 40, Color(Fx.GREEN, 0.85), 3.5, true)
		draw_arc(Vector2(0, -8), radius - 7.0, -2.6, -1.7, 10, Color(1, 1, 1, 0.8), 4.0, true)
	if remaining > 0.0:
		draw_arc(Vector2(0, -8), 48.0, -PI / 2, -PI / 2 + TAU * remaining, 40, Color(color, 0.9), 5.0, true)
