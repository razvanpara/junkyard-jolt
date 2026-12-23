class_name Obstacle
extends StaticBody2D
## Solid junk. avoid_radius is the circle enemies steer around and bolts stay clear of.

@export var avoid_radius := 30.0

@onready var _visual: Node2D = $Visual

var _tween: Tween


func _ready() -> void:
	add_to_group("obstacles")


func wobble() -> void:
	if _tween:
		_tween.kill()
	_visual.scale = Vector2(1.14, 0.88)
	_visual.rotation = randf_range(-0.09, 0.09)
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_visual, "scale", Vector2.ONE, 0.7)
	_tween.tween_property(_visual, "rotation", 0.0, 0.7)
