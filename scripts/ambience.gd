extends Node2D
## Background life: a crane magnet's shadow sweeping by and litter blowing across the yard.

const CRANE_SPEED := 0.11
const PAPER_INTERVAL := Vector2(4.0, 9.0)
const PAPER := preload("res://assets/environment/paper.svg")

var _time := 3.0
var _next_paper := 2.0

@onready var _crane: Sprite2D = $CraneShadow


func _process(delta: float) -> void:
	_time += delta
	_crane.position = Vector2(640.0 + sin(_time * CRANE_SPEED * TAU) * 720.0, 330.0 + sin(_time * 0.31) * 150.0)
	_crane.rotation = sin(_time * 0.9) * 0.12
	_next_paper -= delta
	if _next_paper <= 0.0:
		_next_paper = randf_range(PAPER_INTERVAL.x, PAPER_INTERVAL.y)
		_blow_paper()


func _blow_paper() -> void:
	var paper := Sprite2D.new()
	paper.texture = PAPER
	paper.scale = Vector2.ONE * 0.55
	paper.modulate = Color(0.85, 0.8, 0.85, 0.8)
	var height := randf_range(150.0, 580.0)
	paper.position = Vector2(-30.0, height)
	add_child(paper)
	var duration := randf_range(5.0, 7.5)
	var tween := paper.create_tween()
	tween.tween_method(func(t: float) -> void:
		paper.position = Vector2(lerpf(-30.0, 1310.0, t), height + sin(t * 17.0) * 34.0)
		paper.rotation = t * 22.0
		paper.scale.y = 0.55 * (0.35 + 0.65 * absf(cos(t * 15.0))), 0.0, 1.0, duration)
	tween.tween_callback(paper.queue_free)
