class_name NutShot
extends Node2D
## A spat nut. Hurts the robot, until a shockwave turns it around; then it crushes scrap.

const SPEED := 265.0
const RETURN_SPEED := 720.0
const HIT_RADIUS := 27.0
const NUT := preload("res://assets/sprites/items/nut.svg")

var velocity := Vector2.ZERO
var target: Player = null
var obstacles: Array[Obstacle] = []
var returned := false

var _sprite := Sprite2D.new()


func _ready() -> void:
	add_to_group("shots")
	z_index = 2
	var glow := Sprite2D.new()
	glow.name = "Glow"
	glow.texture = Fx.GLOW
	glow.material = Fx.additive()
	glow.modulate = Color(Fx.RED, 0.8)
	glow.scale = Vector2.ONE * 0.38
	add_child(glow)
	_sprite.texture = NUT
	_sprite.scale = Vector2.ONE * 0.48
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	_sprite.rotation += delta * 11.0
	if not Arena.PLAYFIELD.has_point(position) or _hits_obstacle():
		_shatter()
		return
	if returned:
		for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
			if enemy.state != EnemyBase.State.DEAD and enemy.can_be_struck() and enemy.position.distance_to(position) < enemy.body_radius + 14.0:
				enemy.caught_in_explosion(position)
				_shatter()
				return
	elif is_instance_valid(target) and target.position.distance_to(position) < HIT_RADIUS and not target.is_dashing():
		target.take_hit(position - velocity.normalized() * 20.0)
		_shatter()


## Sends it back toward the nearest enemy roughly in the way it was knocked.
func send_back(from: Vector2) -> void:
	if returned:
		return
	returned = true
	var heading := (position - from).normalized()
	var best := INF
	for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		var offset := enemy.position - position
		if offset.length() < best and absf(heading.angle_to(offset)) < 0.9:
			best = offset.length()
			velocity = offset.normalized() * RETURN_SPEED
	if best == INF:
		velocity = heading * RETURN_SPEED
	($Glow as Sprite2D).modulate = Fx.CYAN
	_sprite.modulate = Color(0.7, 1.0, 1.2)


func _hits_obstacle() -> bool:
	for obstacle in obstacles:
		if is_instance_valid(obstacle) and obstacle.position.distance_to(position) < obstacle.avoid_radius - 6.0:
			obstacle.wobble()
			return true
	return false


func _shatter() -> void:
	Fx.burst(get_parent(), position, Color.WHITE, 6, 190.0, NUT, 0.24, 0.35)
	queue_free()
