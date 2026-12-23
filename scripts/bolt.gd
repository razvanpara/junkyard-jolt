class_name Bolt
extends Area2D
## Collectible bolt. Hovers, glints, and slides toward the robot once in magnet range.

signal collected(bolt: Bolt)

const MAGNET_RANGE := 78.0
const PULL_ACCELERATION := 2600.0
const PULL_MAX_SPEED := 760.0
const TEXTURE_NORMAL := preload("res://assets/sprites/items/bolt.svg")
const TEXTURE_GOLD := preload("res://assets/sprites/items/bolt_gold.svg")

## Golden bolts are the streak reward and are worth more points.
var golden := false
var target: Node2D = null

var _pulled := false
var _speed := 0.0
var _taken := false
var _time := randf() * TAU

@onready var _sprite: Sprite2D = $Sprite
@onready var _glow: Sprite2D = $Glow
@onready var _shadow: Sprite2D = $Shadow


func _ready() -> void:
	_sprite.texture = TEXTURE_GOLD if golden else TEXTURE_NORMAL
	_glow.modulate = Color(Fx.GOLD if golden else Fx.CYAN, 0.45)
	body_entered.connect(_on_body_entered)
	scale = Vector2.ZERO
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	var hover := sin(_time * 3.6)
	_sprite.position.y = -8.0 + hover * 4.0
	_sprite.rotation = sin(_time * 2.1) * 0.22
	_shadow.scale = Vector2.ONE * (0.52 - hover * 0.06)
	_glow.scale = Vector2.ONE * (0.44 + sin(_time * 5.0) * 0.05)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or _taken:
		return
	var offset := target.global_position - global_position
	var magnet_range: float = (target as Player).magnet_range if target is Player else MAGNET_RANGE
	if _pulled or offset.length() < magnet_range:
		_pulled = true
		_speed = minf(_speed + PULL_ACCELERATION * delta, PULL_MAX_SPEED)
		global_position += offset.limit_length(_speed * delta)
	elif target is Player and (target as Player).arena:
		global_position += (target as Player).arena.hazards.flow_at(global_position) * delta


func magnetize() -> void:
	_pulled = true


## A bandit got here first. Returns false if the robot is already pulling it in.
func steal() -> bool:
	if _taken or _pulled:
		return false
	_taken = true
	queue_free()
	return true


func _on_body_entered(body: Node2D) -> void:
	if _taken or body != target:
		return
	_taken = true
	collected.emit(self)
	queue_free()
