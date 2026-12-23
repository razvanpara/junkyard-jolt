extends Node2D
## Hand-drawn extras that tell the special creatures apart: a mask, a fuse or a crown.

@export_enum("mask", "fuse", "crown", "nozzle", "hat", "magnet") var kind := "mask"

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
		"nozzle":
			draw_colored_polygon(PackedVector2Array([Vector2(-15, 16), Vector2(15, 16), Vector2(24, 58), Vector2(-24, 58)]), OUTLINE)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, 20), Vector2(10, 20), Vector2(17, 53), Vector2(-17, 53)]), Color("8d86a0"))
			draw_circle(Vector2(0, 52), 13.0, OUTLINE)
		"hat":
			draw_rect(Rect2(-56, -66, 112, 15), OUTLINE)
			draw_rect(Rect2(-36, -128, 72, 66), OUTLINE)
			draw_rect(Rect2(-36, -84, 72, 13), Fx.RED)
			draw_arc(Vector2(24, -15), 21.0, 0.0, TAU, 28, Fx.GOLD, 6.0)
			draw_line(Vector2(42, -4), Vector2(56, 34), Fx.GOLD, 4.0)
		"magnet":
			# A steel electromagnet, seen slightly from above, big enough to stand on.
			draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, 72.0, OUTLINE)
			draw_set_transform(Vector2.ZERO)
			draw_rect(Rect2(-72, -12, 144, 26), OUTLINE)
			draw_rect(Rect2(-66, -10, 132, 23), Color("6d6680"))
			for i in 6:
				var x := -62.0 + i * 22.0
				draw_colored_polygon(PackedVector2Array([Vector2(x, -8), Vector2(x + 11, -8), Vector2(x + 5, 12), Vector2(x - 6, 12)]), Color("ffc22e"))
			draw_set_transform(Vector2(0, -12), 0.0, Vector2(1.0, 0.34))
			draw_circle(Vector2.ZERO, 72.0, OUTLINE)
			draw_circle(Vector2.ZERO, 65.0, Color("a49cb8"))
			draw_circle(Vector2.ZERO, 40.0, Color("8d86a0"))
			draw_set_transform(Vector2.ZERO)
		"crown":
			var crown := PackedVector2Array([Vector2(-38, -54), Vector2(-46, -104), Vector2(-20, -80), Vector2(0, -114), Vector2(20, -80), Vector2(46, -104), Vector2(38, -54)])
			draw_colored_polygon(crown, Fx.GOLD)
			crown.append(crown[0])
			draw_polyline(crown, OUTLINE, 7.0)
			draw_circle(Vector2(0, -70), 7.0, Fx.RED)
