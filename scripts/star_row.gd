class_name StarRow
extends Control
## Three drawn stars, some of them earned.

const EMPTY := Color(0.169, 0.129, 0.212, 0.55)
const OUTLINE := Color("2b2136")

var earned := 0:
	set(value):
		earned = value
		queue_redraw()
var star_size := 15.0
## Extra scale per star, used to pop them in one by one.
var pops: Array[float] = [1.0, 1.0, 1.0]


func pop_in() -> void:
	pops = [0.0, 0.0, 0.0]
	for i in 3:
		var tween := create_tween()
		tween.tween_interval(0.5 + i * 0.28)
		if i < earned:
			tween.tween_callback(Audio.play.bind("star", 1.0 + i * 0.19))
		tween.tween_method(func(value: float) -> void:
			pops[i] = value
			queue_redraw(), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	for i in 3:
		var center := Vector2(size.x * 0.5 + (i - 1) * star_size * 2.5, size.y * 0.5)
		if pops[i] <= 0.01:
			continue
		draw_colored_polygon(_star(center, (star_size + 4.0) * pops[i]), OUTLINE)
		draw_colored_polygon(_star(center, star_size * pops[i]), Fx.GOLD if i < earned else Color("6d6080"))


func _star(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		points.append(center + Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * radius * (1.0 if i % 2 == 0 else 0.5))
	return points
