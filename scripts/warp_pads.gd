class_name WarpPads
extends Node2D
## Pairs of pads. Step on one and pop out of the other. Monsters use them too.

signal warped(from: Vector2, to: Vector2)

const RADIUS := 34.0
const COLORS: Array[Color] = [Color("ff9ff0"), Color("6fe9ff"), Color("7dff6a")]

## [first, second]
var pairs: Array = []

var _time := 0.0
## Travellers that must step off before they can warp again.
var _resting: Dictionary[Node2D, bool] = {}


func _physics_process(delta: float) -> void:
	if pairs.is_empty():
		return
	_time += delta
	queue_redraw()
	for group: StringName in [&"players", &"enemies"]:
		for body: Node2D in get_tree().get_nodes_in_group(group):
			if body is not Boss:
				_check(body)


func _check(body: Node2D) -> void:
	for pair: Array in pairs:
		for i in 2:
			if body.global_position.distance_to(pair[i]) > RADIUS:
				continue
			if not _resting.has(body):
				_resting[body] = true
				body.global_position = pair[1 - i]
				warped.emit(pair[i], pair[1 - i])
			return
	_resting.erase(body)


func _draw() -> void:
	for index in pairs.size():
		var color := COLORS[index % COLORS.size()]
		for center: Vector2 in pairs[index]:
			draw_circle(center, RADIUS + 9.0, Color("2b2136"))
			draw_circle(center, RADIUS + 3.0, color.darkened(0.55))
			for ring in 3:
				var progress := fposmod(ring / 3.0 - _time * 0.55, 1.0)
				draw_arc(center, RADIUS * progress + 2.0, 0.0, TAU, 30, Color(color, 1.0 - progress * 0.6), 4.0, true)
			for spoke in 3:
				var at := Vector2.from_angle(_time * 2.6 + TAU * spoke / 3.0)
				draw_circle(center + at * RADIUS * 0.78, 4.5, Color.WHITE)
