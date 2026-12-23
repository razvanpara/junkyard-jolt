extends Node2D
## Hand-drawn extras that tell the special creatures apart: a mask, a fuse or a crown.

@export_enum("mask", "fuse", "crown") var kind := "mask"

const OUTLINE := Color("2b2136")

var lit := false

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if kind == "fuse":
		queue_redraw()


func _draw() -> void:
	match kind:
		"mask":
			draw_rect(Rect2(-46, -17, 92, 32), OUTLINE)
			draw_circle(Vector2(-20, 0), 15.0, Color.WHITE)
			draw_circle(Vector2(20, 0), 15.0, Color.WHITE)
			draw_circle(Vector2(-16, 2), 7.0, OUTLINE)
			draw_circle(Vector2(24, 2), 7.0, OUTLINE)
			draw_colored_polygon(PackedVector2Array([Vector2(42, -12), Vector2(76, -28), Vector2(68, -4), Vector2(80, 12), Vector2(42, 10)]), OUTLINE)
		"fuse":
			draw_polyline(PackedVector2Array([Vector2(0, -52), Vector2(4, -74), Vector2(18, -88)]), OUTLINE, 13.0)
			draw_polyline(PackedVector2Array([Vector2(0, -52), Vector2(4, -74), Vector2(18, -88)]), Color("e8d9b8"), 6.0)
			var spark := (15.0 if lit else 7.0) + sin(_time * 30.0) * 3.0
			draw_circle(Vector2(18, -90), spark, Fx.RED if lit else Color("ff9d3c"))
			draw_circle(Vector2(18, -90), spark * 0.5, Fx.GOLD)
		"crown":
			var crown := PackedVector2Array([Vector2(-38, -54), Vector2(-46, -104), Vector2(-20, -80), Vector2(0, -114), Vector2(20, -80), Vector2(46, -104), Vector2(38, -54)])
			draw_colored_polygon(crown, Fx.GOLD)
			crown.append(crown[0])
			draw_polyline(crown, OUTLINE, 7.0)
			draw_circle(Vector2(0, -70), 7.0, Fx.RED)
