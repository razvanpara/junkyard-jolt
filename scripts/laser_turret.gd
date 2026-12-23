class_name LaserTurret
extends Node2D
## A beam that sweeps around a post. It blinks before switching on, and rests in between.

const ON_SECONDS := 3.2
const OFF_SECONDS := 2.4
const WARNING_SECONDS := 0.9
const BEAM_RADIUS := 9.0
const POST_RADIUS := 34.0

var length := 210.0
var spin := 0.8
var player: Player = null

var _time := 0.0
var _angle := 0.0


func _ready() -> void:
	z_index = 3
	material = Fx.additive()


func is_on() -> bool:
	return fmod(_time, ON_SECONDS + OFF_SECONDS) >= OFF_SECONDS


func _physics_process(delta: float) -> void:
	_time += delta
	_angle += spin * delta
	queue_redraw()
	if not is_on():
		return
	if is_instance_valid(player) and _touches(player.global_position, Player.BODY_RADIUS - 5.0):
		player.take_hit(_nearest(player.global_position))
	for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		if enemy.state == EnemyBase.State.CHASING and enemy is not Boss and _touches(enemy.global_position, enemy.body_radius):
			enemy.blast(_nearest(enemy.global_position), 0.6)


func _nearest(point: Vector2) -> Vector2:
	var heading := Vector2.from_angle(_angle)
	return Geometry2D.get_closest_point_to_segment(point, global_position + heading * POST_RADIUS, global_position + heading * length)


func _touches(point: Vector2, radius: float) -> bool:
	return point.distance_to(_nearest(point)) < BEAM_RADIUS + radius


func _draw() -> void:
	var heading := Vector2.from_angle(_angle)
	var from := heading * POST_RADIUS * 0.4
	var to := heading * length
	if is_on():
		var flicker := 1.0 + sin(_time * 50.0) * 0.15
		draw_line(from, to, Color(Fx.RED, 0.35), BEAM_RADIUS * 3.2 * flicker)
		draw_line(from, to, Color(Fx.RED, 0.9), BEAM_RADIUS * 1.5 * flicker)
		draw_line(from, to, Color(1, 0.9, 0.9), BEAM_RADIUS * 0.6)
		draw_circle(to, BEAM_RADIUS * 1.3 * flicker, Color(1, 0.7, 0.6))
	elif fmod(_time, ON_SECONDS + OFF_SECONDS) > OFF_SECONDS - WARNING_SECONDS and fmod(_time, 0.2) < 0.1:
		draw_line(from, to, Color(Fx.RED, 0.6), 3.0)
	draw_circle(Vector2.ZERO, 13.0, Color(Fx.RED, 0.9 if is_on() else 0.35))
