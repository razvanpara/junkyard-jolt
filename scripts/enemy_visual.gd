class_name EnemyVisual
extends Node2D
## Procedural animation shared by both scrap creatures. Parts are optional, so each
## enemy scene only includes the ones it has.

enum Mood { CHASE, STUNNED, DANCE }

@export var stride_length := 26.0
@export var leg_swing := 0.55
@export var hop_height := 7.0
@export var rig_scale := 0.46

var velocity := Vector2.ZERO
var mood := Mood.CHASE

var _squash := Spring.new(360.0, 12.0)
var _phase := randf() * TAU
var _time := randf() * 10.0
var _rest: Dictionary[Node2D, Vector2] = {}
var _blink_in := randf_range(1.0, 4.0)

@onready var _rig: Node2D = $Rig
@onready var _head: Node2D = $Rig/Head
@onready var _eyes: Node2D = $Rig/Head/Eyes
@onready var _dead_eyes: Node2D = $Rig/Head/DeadEyes
@onready var _mouth: Node2D = $Rig/Head/Mouth
@onready var _stars: Node2D = $Stars
@onready var _leg_left: Node2D = $Rig/LegL
@onready var _leg_right: Node2D = $Rig/LegR
@onready var _arm_left: Node2D = get_node_or_null("Rig/ArmL")
@onready var _arm_right: Node2D = get_node_or_null("Rig/ArmR")
@onready var _lid: Node2D = get_node_or_null("Rig/Head/Lid")
@onready var _material: ShaderMaterial = _rig.material


func _ready() -> void:
	for leg: Node2D in [_leg_left, _leg_right]:
		_rest[leg] = leg.position


func _process(delta: float) -> void:
	_time += delta
	_squash.step(delta)
	scale = _squash.as_scale()
	var stunned := mood == Mood.STUNNED
	_eyes.visible = not stunned
	_dead_eyes.visible = stunned
	_stars.visible = stunned
	if stunned:
		_animate_stunned(delta)
	else:
		_animate_walk(delta)


func squash(impulse: float) -> void:
	_squash.kick(impulse)


func flash(color: Color, duration := 0.2) -> void:
	_material.set_shader_parameter("flash_color", color)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _material.set_shader_parameter("amount", v), 0.95, 0.0, duration)


func _animate_walk(delta: float) -> void:
	var speed := 190.0 if mood == Mood.DANCE else velocity.length()
	_phase += speed / stride_length * delta
	var swing := sin(_phase)
	_step(_leg_left, swing)
	_step(_leg_right, -swing)
	_head.position.y = -absf(cos(_phase)) * hop_height
	var facing := velocity.x / 150.0
	_rig.rotation = lerp_angle(_rig.rotation, swing * 0.09 + clampf(facing, -1.0, 1.0) * 0.1, 1.0 - exp(-12.0 * delta))
	_rig.scale = Vector2.ONE * rig_scale
	if _arm_left:
		var wave := 2.5 if mood == Mood.DANCE else 1.9
		_arm_left.rotation = wave + sin(_phase * 0.5) * 0.4
		_arm_right.rotation = -wave + sin(_phase * 0.5 + 1.2) * 0.4
	if _lid:
		_lid.rotation = -0.12 - absf(sin(_phase * 0.5)) * 0.5
	_mouth.scale = Vector2(1.0, 0.85 + absf(sin(_time * 6.0)) * 0.3)
	# Pupils drift toward where the creature is heading.
	_eyes.position = _eyes.position.lerp(velocity.limit_length(100.0) * 0.05, 1.0 - exp(-8.0 * delta))
	_blink_in -= delta
	_eyes.scale.y = 0.12 if _blink_in < 0.1 else 1.0
	if _blink_in <= 0.0:
		_blink_in = randf_range(1.5, 4.5)


func _animate_stunned(delta: float) -> void:
	_rig.rotation += velocity.length() * 0.02 * delta * (1.0 if velocity.x >= 0.0 else -1.0)
	if velocity.length() < 60.0:
		_rig.rotation = lerp_angle(_rig.rotation, sin(_time * 9.0) * 0.16, 1.0 - exp(-10.0 * delta))
	_head.position.y = 4.0
	_mouth.scale = Vector2(0.7, 0.7)
	_leg_left.rotation = sin(_time * 22.0) * 0.5
	_leg_right.rotation = -_leg_left.rotation
	var index := 0
	for star: Node2D in _stars.get_children():
		var angle := _time * 6.0 + TAU * index / _stars.get_child_count()
		star.position = Vector2(cos(angle) * 22.0, sin(angle) * 7.0)
		star.scale = Vector2.ONE * (0.42 + sin(angle) * 0.1)
		index += 1


func _step(leg: Node2D, swing: float) -> void:
	leg.rotation = swing * leg_swing
	leg.position = _rest[leg] + Vector2(0.0, -maxf(swing, 0.0) * hop_height)
