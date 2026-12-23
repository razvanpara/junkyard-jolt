extends Node2D
## Keeps an object's shadow falling the same way on screen however the object is turned.

const OFFSET := Vector2(6.0, 9.0)


func _ready() -> void:
	global_position = (get_parent() as Node2D).global_position + OFFSET
