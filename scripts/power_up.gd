class_name PowerUp
extends Node2D
## A floating capsule. Touch it for a short burst of something good.

signal taken(power_up: PowerUp)

enum Kind { OVERDRIVE, SHIELD, TURBO, FREEZE, REPAIR }

const NAMES := ["OVERDRIVE!", "SHIELD!", "TURBO!", "FREEZE!", "REPAIRED!"]
const COLORS: Array[Color] = [Color("6fe9ff"), Color("7dff6a"), Color("ffd23f"), Color("9ec8ff"), Color("ff7d95")]
const SIZE := 21.0
const REACH := 46.0
const LIFETIME := 13.0
const WARNING_SECONDS := 3.0
const OUTLINE := Color("2b2136")

var kind := Kind.TURBO
var target: Player = null

var _time := 0.0


func _ready() -> void:
	add_to_group("power_ups")
	z_index = 1
	var glow := Sprite2D.new()
	glow.texture = Fx.GLOW
	glow.material = Fx.additive()
	glow.modulate = Color(COLORS[kind], 0.55)
	glow.scale = Vector2.ONE * 0.6
	glow.show_behind_parent = true
	add_child(glow)
	scale = Vector2.ZERO
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_time += delta
	if _time > LIFETIME:
		queue_free()
		return
	visible = _time < LIFETIME - WARNING_SECONDS or fmod(_time, 0.3) < 0.18
	if is_instance_valid(target) and target.controllable and target.global_position.distance_to(global_position) < REACH:
		taken.emit(self)
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, 20), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, -6.0 + sin(_time * 3.5) * 4.0), sin(_time * 2.0) * 0.12)
	draw_circle(Vector2.ZERO, SIZE + 4.0, OUTLINE)
	draw_circle(Vector2.ZERO, SIZE, COLORS[kind])
	draw_circle(Vector2(-5, -6), SIZE * 0.45, Color(1, 1, 1, 0.35))
	match kind:
		Kind.OVERDRIVE:
			_shape([Vector2(3, -14), Vector2(-9, 3), Vector2(-1, 3), Vector2(-4, 14), Vector2(9, -4), Vector2(1, -4)])
		Kind.SHIELD:
			_shape([Vector2(0, -13), Vector2(11, -8), Vector2(9, 5), Vector2(0, 13), Vector2(-9, 5), Vector2(-11, -8)])
		Kind.TURBO:
			for x: float in [-7.0, 3.0]:
				draw_polyline(PackedVector2Array([Vector2(x - 3, -9), Vector2(x + 6, 0), Vector2(x - 3, 9)]), OUTLINE, 5.0)
		Kind.FREEZE:
			for i in 3:
				var arm := Vector2.from_angle(PI * i / 3.0 + PI / 6.0) * 13.0
				draw_line(-arm, arm, OUTLINE, 4.5)
		Kind.REPAIR:
			draw_line(Vector2(-11, 0), Vector2(11, 0), OUTLINE, 7.0)
			draw_line(Vector2(0, -11), Vector2(0, 11), OUTLINE, 7.0)


func _shape(points: Array[Vector2]) -> void:
	draw_colored_polygon(PackedVector2Array(points), OUTLINE)
