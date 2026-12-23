class_name ExplosiveBarrel
extends Obstacle
## Any bump lights the fuse. It blows up, then a fresh barrel rolls in later.

signal exploded(at: Vector2)

const FUSE_SECONDS := 0.95
const CHAIN_FUSE := 0.16
const RESPAWN_SECONDS := 11.0
const RESPAWN_CLEARANCE := 80.0
## Keeps enemies and bolts from avoiding a barrel that isn't there.
const GONE_RADIUS := -1000.0

var gone := false

var _fuse := 0.0
var _respawn := 0.0
var _solid_radius := 0.0
var _glow: Sprite2D

@onready var _shape: CollisionShape2D = $Collision
@onready var _shadow: Node2D = $Shadow


func _ready() -> void:
	super()
	add_to_group("explosives")
	_solid_radius = avoid_radius
	_glow = Sprite2D.new()
	_glow.texture = Fx.GLOW
	_glow.material = Fx.additive()
	_glow.modulate = Color(Fx.RED, 0.3)
	_glow.scale = Vector2.ONE * 0.4
	add_child(_glow)


## Hazard ring, so it can't be mistaken for an ordinary barrel.
func _draw() -> void:
	if gone:
		return
	draw_circle(Vector2.ZERO, 38.0, Color("2b2136"))
	for i in 8:
		draw_arc(Vector2.ZERO, 34.0, TAU * i / 8.0, TAU * (i + 0.5) / 8.0, 6, Color("ffc22e"), 6.0)


func wobble() -> void:
	if gone:
		return
	super()
	ignite(FUSE_SECONDS)


func is_lit() -> bool:
	return _fuse > 0.0


func ignite(seconds: float) -> void:
	if not gone:
		_fuse = minf(_fuse, seconds) if _fuse > 0.0 else seconds


func _physics_process(delta: float) -> void:
	if gone:
		_respawn -= delta
		if _respawn <= 0.0 and _is_spot_free():
			_set_gone(false)
			_visual.scale = Vector2.ZERO
			create_tween().tween_property(_visual, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	if _fuse <= 0.0:
		return
	_fuse -= delta
	var blink := fmod(_fuse, 0.16) > 0.08
	_glow.modulate = Color(Color.WHITE if blink else Fx.RED, 0.95)
	_glow.scale = Vector2.ONE * (0.95 - _fuse * 0.35)
	if _fuse <= 0.0:
		_set_gone(true)
		_respawn = RESPAWN_SECONDS
		exploded.emit(global_position)


func _set_gone(value: bool) -> void:
	gone = value
	queue_redraw()
	avoid_radius = GONE_RADIUS if gone else _solid_radius
	_shape.set_deferred("disabled", gone)
	_visual.visible = not gone
	_shadow.visible = not gone
	_glow.visible = not gone
	_glow.modulate = Color(Fx.RED, 0.3)
	_glow.scale = Vector2.ONE * 0.4


func _is_spot_free() -> bool:
	for group: StringName in [&"enemies", &"players", &"bolts"]:
		for node: Node2D in get_tree().get_nodes_in_group(group):
			if node.global_position.distance_to(global_position) < RESPAWN_CLEARANCE:
				return false
	return true
