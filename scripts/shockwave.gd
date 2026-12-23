class_name Shockwave
extends Node2D
## Expanding magnetic wave. Enemies are hit the moment the front reaches them;
## bolts inside the ring get yanked toward the robot.

signal enemy_struck(enemy: EnemyBase)

const RADIUS := 150.0
const DURATION := 0.35
## Knockback multiplier at the centre and at the rim.
const FORCE_NEAR := 1.15
const FORCE_FAR := 0.85
const BOLT_COUNT := 5
## The quad is larger than the wave so the glow isn't cut off.
const QUAD_MARGIN := 1.0 / 0.88

var radius := RADIUS
var _elapsed := 0.0
var _struck: Dictionary[EnemyBase, bool] = {}
var _arcs: Array[Sprite2D] = []

@onready var _quad: ColorRect = $Quad
@onready var _material: ShaderMaterial = _quad.material


func _ready() -> void:
	var side := radius * 2.0 * QUAD_MARGIN
	_quad.size = Vector2(side, side)
	_quad.position = -_quad.size * 0.5
	for i in BOLT_COUNT:
		var arc: Sprite2D = $Lightning.duplicate()
		arc.visible = true
		arc.rotation = TAU * (i + randf() * 0.6) / BOLT_COUNT
		arc.flip_h = randf() < 0.5
		add_child(arc)
		_arcs.append(arc)
	for obstacle: Obstacle in get_tree().get_nodes_in_group("obstacles"):
		if obstacle.global_position.distance_to(global_position) < radius + obstacle.avoid_radius:
			obstacle.wobble()
	_update_front()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION:
		queue_free()
		return
	_update_front()


func current_radius() -> float:
	var t := clampf(_elapsed / DURATION, 0.0, 1.0)
	return radius * (1.0 - pow(1.0 - t, 2.4))


func _update_front() -> void:
	var front := current_radius()
	var progress := front / radius
	var fade := 1.0 - pow(_elapsed / DURATION, 3.0)
	_material.set_shader_parameter("progress", progress)
	_material.set_shader_parameter("fade", fade)
	for arc in _arcs:
		arc.position = Vector2.UP.rotated(arc.rotation) * front * 0.62
		arc.scale = Vector2(0.75, 0.35 + progress * 0.65)
		arc.modulate.a = fade
	for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		if _struck.has(enemy) or not enemy.can_be_struck():
			continue
		var distance := enemy.global_position.distance_to(global_position)
		if distance <= front + enemy.body_radius:
			_struck[enemy] = true
			enemy.blast(global_position, lerpf(FORCE_NEAR, FORCE_FAR, distance / radius))
			enemy_struck.emit(enemy)
	for shot: NutShot in get_tree().get_nodes_in_group("shots"):
		if shot.global_position.distance_to(global_position) <= front + 12.0:
			shot.send_back(global_position)
	for bolt: Bolt in get_tree().get_nodes_in_group("bolts"):
		if bolt.global_position.distance_to(global_position) <= front:
			bolt.magnetize()
