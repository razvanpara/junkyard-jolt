class_name ArenaHazards
extends Node2D
## Oil, molten metal and conveyor belts: draws them and answers "what is under this point?".

const OIL_GRIP := 0.12
const OIL_DARK := Color("1d1526")
const BELT_BASE := Color("3a3346")
const BELT_EDGE := Color("2b2136")
const BELT_ARROW := Color("ffc22e", 0.75)
const ARROW_SPACING := 52.0

var oil: Array[Vector3] = []
var belts: Array = []
## Molten metal: x, y, radius.
var lava: Array[Vector3] = []

var _time := 0.0


func _process(delta: float) -> void:
	if belts.is_empty() and lava.is_empty():
		return
	_time += delta
	queue_redraw()


## 1 on dry ground, close to 0 on oil.
func grip_at(point: Vector2) -> float:
	for puddle in oil:
		if point.distance_to(Vector2(puddle.x, puddle.y)) < puddle.z * 0.92:
			return OIL_GRIP
	return 1.0


## The pool under this point as (x, y, radius), or a zero vector.
func lava_at(point: Vector2) -> Vector3:
	for pool in lava:
		if point.distance_to(Vector2(pool.x, pool.y)) < pool.z * 0.9:
			return pool
	return Vector3.ZERO


## True if a circle of this size would touch molten metal.
func near_lava(point: Vector2, margin: float) -> bool:
	for pool in lava:
		if point.distance_to(Vector2(pool.x, pool.y)) < pool.z + margin:
			return true
	return false


## How fast the ground itself moves here.
func flow_at(point: Vector2) -> Vector2:
	for belt: Array in belts:
		if (belt[0] as Rect2).has_point(point):
			return belt[1]
	return Vector2.ZERO


func _draw() -> void:
	for puddle in oil:
		var center := Vector2(puddle.x, puddle.y)
		draw_colored_polygon(_blob(center, puddle.z + 5.0), Color(0.55, 0.4, 0.75, 0.45))
		draw_colored_polygon(_blob(center, puddle.z), Color(OIL_DARK, 0.93))
		draw_colored_polygon(_blob(center + Vector2(-0.12, -0.14) * puddle.z, puddle.z * 0.7), Color(0.3, 0.22, 0.5, 0.45))
		draw_polyline(_blob(center + Vector2(-0.1, -0.12) * puddle.z, puddle.z * 0.62).slice(18, 30), Color(0.6, 0.85, 1.0, 0.5), 5.0, true)
	for pool in lava:
		var center := Vector2(pool.x, pool.y)
		var glow := 0.5 + sin(_time * 2.2 + center.x) * 0.5
		draw_colored_polygon(_blob(center, pool.z + 9.0), Color("2b1a1f"))
		draw_colored_polygon(_blob(center, pool.z), Color("e8481c"))
		draw_colored_polygon(_blob(center, pool.z * (0.76 + glow * 0.05)), Color("ff8a1f"))
		draw_colored_polygon(_blob(center, pool.z * (0.46 + glow * 0.07)), Color("ffd23f"))
		for i in 3:
			var life := fposmod(_time * 0.7 + i / 3.0, 1.0)
			var at := center + Vector2.from_angle(i * 2.3 + center.y) * pool.z * 0.55
			draw_arc(at, 3.0 + life * 9.0, 0.0, TAU, 14, Color(1.0, 0.95, 0.7, 1.0 - life), 2.5)
	for belt: Array in belts:
		_draw_belt(belt[0], belt[1])


func _blob(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 40:
		var angle := TAU * i / 40.0
		var wobble := 1.0 + sin(angle * 3.0 + center.x) * 0.07 + sin(angle * 5.0 + center.y) * 0.05
		points.append(center + Vector2.from_angle(angle) * radius * wobble)
	return points


func _draw_belt(area: Rect2, velocity: Vector2) -> void:
	draw_rect(area.grow(6.0), BELT_EDGE)
	draw_rect(area, BELT_BASE)
	var heading := signf(velocity.x)
	var shift := fposmod(_time * velocity.x, ARROW_SPACING)
	var middle := area.get_center().y
	var x := area.position.x + shift
	while x < area.end.x - 14.0:
		if x > area.position.x + 14.0:
			draw_line(Vector2(x + 18.0, area.position.y), Vector2(x + 18.0, area.end.y), Color(0, 0, 0, 0.22), 3.0)
			draw_polyline(PackedVector2Array([Vector2(x - 8.0 * heading, middle - 15.0), Vector2(x + 7.0 * heading, middle), Vector2(x - 8.0 * heading, middle + 15.0)]), BELT_ARROW, 6.0)
		x += ARROW_SPACING
	for edge: float in [area.position.y, area.end.y]:
		draw_line(Vector2(area.position.x, edge), Vector2(area.end.x, edge), Color("8d86a0"), 4.0)
