class_name ExitHatch
extends Area2D
## Sealed until the bolt target is met, then slides open, glows and waits for the robot.

signal entered

var is_open := false

var _time := 0.0

@onready var _lid: Sprite2D = $Lid
@onready var _beam: Node2D = $Beam
@onready var _lamp: Sprite2D = $Lamp
@onready var _label: Label = $Label
@onready var _rings: CPUParticles2D = $Sparkles


func _ready() -> void:
	_beam.visible = false
	_label.visible = false
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	if is_open:
		_beam.modulate.a = 0.75 + sin(_time * 5.0) * 0.25
		_beam.scale = Vector2.ONE * (1.0 + sin(_time * 5.0) * 0.06)
		_label.position.y = -98.0 + sin(_time * 6.0) * 5.0
	else:
		_lamp.modulate.a = 0.55 if fmod(_time, 1.6) < 0.8 else 0.12


func open() -> void:
	if is_open:
		return
	is_open = true
	_lamp.modulate = Fx.GREEN
	_beam.visible = true
	_label.visible = true
	_rings.emitting = true
	var tween := create_tween().set_parallel()
	tween.tween_property(_lid, "position", Vector2(58, -44), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_lid, "rotation", 2.6, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	# The robot may already be standing here.
	await get_tree().create_timer(0.5, false).timeout
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node2D) -> void:
	if is_open and body is Player and (body as Player).controllable:
		entered.emit()
