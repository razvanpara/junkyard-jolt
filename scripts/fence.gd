extends Node2D
## Corrugated fence with hazard stripes and blinking lamps, drawn around the playfield.

const THICKNESS := 16.0
## Height of the far fence, whose inner face is visible.
const FACE_HEIGHT := 24.0
const PANEL := 34.0
const POST_SPACING := 149.0
const OUTLINE := Color("2b2136")
const PANELS: Array[Color] = [Color("5fa8a6"), Color("4d8f95")]
const FACE: Array[Color] = [Color("3f7c86"), Color("356a76")]
const HAZARD := Color("ffc22e")
const LAMP_SIZE := 0.32

var _lamps: Array[Sprite2D] = []
var _time := 0.0


func _ready() -> void:
	for corner: Vector2 in [Arena.PLAYFIELD.position, Vector2(Arena.PLAYFIELD.end.x, Arena.PLAYFIELD.position.y), Arena.PLAYFIELD.end, Vector2(Arena.PLAYFIELD.position.x, Arena.PLAYFIELD.end.y)]:
		var lamp := Sprite2D.new()
		lamp.texture = Fx.GLOW
		lamp.material = Fx.additive()
		lamp.position = corner + (corner - Arena.PLAYFIELD.get_center()).sign() * THICKNESS * 0.5
		lamp.scale = Vector2.ONE * LAMP_SIZE
		add_child(lamp)
		_lamps.append(lamp)


func _process(delta: float) -> void:
	_time += delta
	for i in _lamps.size():
		_lamps[i].modulate = Color(1.0, 0.6, 0.2, 0.35 + 0.65 * maxf(sin(_time * 3.0 + i * PI), 0.0))


func _draw() -> void:
	var inner := Arena.PLAYFIELD
	# Soft shadow the fence throws onto the ground.
	_draw_far_face()
	draw_rect(Rect2(inner.position + Vector2(0.0, FACE_HEIGHT), Vector2(inner.size.x, 12.0)), Color(0, 0, 0, 0.22))
	draw_rect(Rect2(inner.position, Vector2(8.0, inner.size.y)), Color(0, 0, 0, 0.16))
	_draw_side(Vector2(inner.position.x - THICKNESS, inner.position.y - THICKNESS), Vector2.RIGHT, inner.size.x + THICKNESS * 2.0)
	_draw_side(Vector2(inner.position.x - THICKNESS, inner.end.y), Vector2.RIGHT, inner.size.x + THICKNESS * 2.0)
	_draw_side(Vector2(inner.position.x - THICKNESS, inner.position.y), Vector2.DOWN, inner.size.y)
	_draw_side(Vector2(inner.end.x, inner.position.y), Vector2.DOWN, inner.size.y)
	for corner: Vector2 in [inner.position - Vector2.ONE * THICKNESS, Vector2(inner.end.x, inner.position.y - THICKNESS), inner.end, Vector2(inner.position.x - THICKNESS, inner.end.y)]:
		draw_rect(Rect2(corner - Vector2.ONE * 4.0, Vector2.ONE * (THICKNESS + 8.0)), OUTLINE)
		draw_rect(Rect2(corner, Vector2.ONE * THICKNESS), Color("e2574c"))


func _draw_far_face() -> void:
	var inner := Arena.PLAYFIELD
	var index := 0
	var x := inner.position.x
	while x < inner.end.x:
		draw_rect(Rect2(x, inner.position.y, minf(PANEL * 0.5, inner.end.x - x), FACE_HEIGHT), FACE[index % 2])
		x += PANEL * 0.5
		index += 1
	draw_rect(Rect2(inner.position.x, inner.position.y + FACE_HEIGHT - 3.0, inner.size.x, 4.0), OUTLINE)


func _draw_side(start: Vector2, along: Vector2, length: float) -> void:
	var across := Vector2(along.y, along.x)
	var size := along * length + across * THICKNESS
	draw_rect(Rect2(start, size).grow(3.0), OUTLINE)
	var offset := 0.0
	var index := 0
	while offset < length:
		var span := minf(PANEL, length - offset)
		draw_rect(Rect2(start + along * offset, along * span + across * THICKNESS), PANELS[index % 2])
		draw_rect(Rect2(start + along * offset, along * span + across * 4.0), Color(1, 1, 1, 0.18))
		offset += PANEL
		index += 1
	offset = POST_SPACING
	while offset < length - PANEL:
		_draw_hazard_post(start + along * offset, along, across)
		offset += POST_SPACING


func _draw_hazard_post(at: Vector2, along: Vector2, across: Vector2) -> void:
	draw_rect(Rect2(at - across * 3.0, along * 40.0 + across * (THICKNESS + 6.0)), OUTLINE)
	for stripe in 3:
		var base := at + along * (3.0 + stripe * 12.0)
		draw_colored_polygon(PackedVector2Array([base, base + along * 7.0, base + along * 11.0 + across * THICKNESS, base + along * 4.0 + across * THICKNESS]), HAZARD)
