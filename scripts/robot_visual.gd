class_name RobotVisual
extends Node2D
## The robot's looks only: wheels, bobbing, lean, squash, blinking and break-up.
## Used by the player and by the results screen.

## Art is baked at twice its on-screen size.
const RIG_SCALE := 0.5
const TRACK_FRAME_DISTANCE := 9.0
const TRACKS_FRONT: Array[Texture2D] = [preload("res://assets/sprites/robot/track_front1.png"), preload("res://assets/sprites/robot/track_front2.png")]
const TRACKS_BACK: Array[Texture2D] = [preload("res://assets/sprites/robot/track_back1.png"), preload("res://assets/sprites/robot/track_back2.png")]
## Indexed by health: the shell gets visibly battered.
const BODIES: Array[Texture2D] = [preload("res://assets/sprites/robot/body_damage2.png"), preload("res://assets/sprites/robot/body_damage2.png"), preload("res://assets/sprites/robot/body_damage1.png"), preload("res://assets/sprites/robot/body.png")]

var velocity := Vector2.ZERO
## 0 just fired, 1 ready.
var charge := 1.0

var _squash := Spring.new()
var _travelled := 0.0
var _time := 0.0
var _facing := 1.0
var _turn := 1.0
var _broken := false

@onready var _rig: Node2D = $Rig
@onready var _body: Sprite2D = $Rig/Body
@onready var _magnet: Node2D = $Rig/Magnet
@onready var _magnet_glow: Sprite2D = $Rig/Magnet/Glow
@onready var _track_front: Sprite2D = $Rig/TrackFront
@onready var _track_back: Sprite2D = $Rig/TrackBack
@onready var _material: ShaderMaterial = _rig.material


func _ready() -> void:
	SaveData.paint_changed.connect(_apply_paint)
	_apply_paint()


func _apply_paint() -> void:
	_material.set_shader_parameter("hue", Workshop.paint(SaveData.paint).hue)


func _process(delta: float) -> void:
	_time += delta
	if SaveData.paint == "disco":
		_material.set_shader_parameter("hue", fmod(_time * 0.35, 1.0) + 0.001)
	_squash.step(delta)
	if _broken:
		return
	var speed := velocity.length()
	_travelled += speed * delta
	var frame := int(_travelled / TRACK_FRAME_DISTANCE) % 2
	_track_front.texture = TRACKS_FRONT[frame]
	_track_back.texture = TRACKS_BACK[frame]

	if absf(velocity.x) > 20.0:
		_facing = signf(velocity.x)
	var moving := clampf(speed / 300.0, 0.0, 1.0)
	# Turn by squeezing through the middle, skipping the paper-thin part.
	_turn = move_toward(_turn, _facing, delta * 14.0)
	if absf(_turn) < 0.15:
		_turn = 0.15 * _facing
	var breathing := sin(_time * 4.0) * 0.02 * (1.0 - moving)
	var stretch := _squash.as_scale()
	_rig.scale = Vector2(_turn, 1.0) * RIG_SCALE
	scale = stretch * Vector2(1.0 - breathing, 1.0 + breathing)

	var lean := velocity.x / 300.0 * 0.13 + velocity.y / 300.0 * 0.06 * _facing
	_rig.rotation = lerp_angle(_rig.rotation, lean, 1.0 - exp(-14.0 * delta))
	var bob := absf(sin(_travelled * 0.055)) * 6.0 * moving
	_body.position.y = -bob
	_magnet.position.y = -80.0 - bob * 1.5
	_magnet.rotation = sin(_time * 5.0) * 0.06 - velocity.x / 300.0 * 0.22 * _facing
	_magnet.modulate = Color(0.55, 0.5, 0.65).lerp(Color.WHITE, charge) if charge < 1.0 else Color.WHITE
	_magnet_glow.modulate.a = (0.55 + sin(_time * 7.0) * 0.2) if charge >= 1.0 else charge * 0.15


func squash(impulse: float) -> void:
	_squash.kick(impulse)


func show_health(health: int) -> void:
	_body.texture = BODIES[clampi(health, 0, BODIES.size() - 1)]


func flash(color: Color, duration := 0.25) -> void:
	_material.set_shader_parameter("flash_color", color)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _material.set_shader_parameter("amount", v), 0.9, 0.0, duration)


func power_down() -> void:
	show_health(0)
	_magnet_glow.visible = false


## Defeat gag: the robot pops into its parts, which bounce and stay on the floor.
func break_apart() -> void:
	_broken = true
	power_down()
	var parts: Array[Node2D] = [_body, _magnet, _track_front, _track_back]
	var targets: Array[Vector2] = [Vector2(8, 26), Vector2(-118, 50), Vector2(112, 58), Vector2(-52, 74)]
	var turns: Array[float] = [-0.22, -4.4, 5.2, -6.6]
	for i in parts.size():
		var part := parts[i]
		var start := part.position
		var height := 170.0 - i * 18.0
		var tween := part.create_tween().set_parallel()
		tween.tween_method(func(t: float) -> void:
			part.position = start.lerp(targets[i], t) + Vector2.UP * _bounce_height(t) * height,
			0.0, 1.0, 1.15)
		tween.tween_property(part, "rotation", turns[i], 0.95).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Three shrinking hops along t in 0..1.
func _bounce_height(t: float) -> float:
	if t < 0.55:
		return 4.0 * (t / 0.55) * (1.0 - t / 0.55)
	if t < 0.85:
		var u := (t - 0.55) / 0.3
		return u * (1.0 - u)
	var w := (t - 0.85) / 0.15
	return w * (1.0 - w) * 0.35
