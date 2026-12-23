class_name TouchControls
extends Control
## On-screen joystick, shockwave button and pause button for touchscreens.
## It drives the same input actions as the keyboard, so gameplay code doesn't care.

const STICK_RADIUS := 92.0
const KNOB_RADIUS := 42.0
const WAVE_RADIUS := 82.0
const PAUSE_RADIUS := 34.0
const DASH_RADIUS := 54.0
## Gap between a control and the screen edge.
const MARGIN := 12.0
## Portrait screens are narrow, so everything is drawn bigger there.
const PORTRAIT_SCALE := 2.0
## Fingers are imprecise, so buttons accept touches a bit outside their circle.
const TOUCH_SLOP := 26.0
const MAGNET := preload("res://assets/sprites/items/magnet.svg")
const BACK := Color(0.169, 0.129, 0.212, 0.5)
const RIM := Color(1, 0.98, 0.94, 0.55)

## True on touchscreens. `-- --touch` forces it, to try the controls on a computer.
var enabled := false
var stick_home := Vector2.ZERO
var wave_center := Vector2.ZERO
var pause_center := Vector2.ZERO
var dash_center := Vector2.ZERO
## Touches in this area grab the stick, which jumps to the thumb.
var stick_area := Rect2()
var _scale := 1.0
## 0 to 1, shown as the ring around the shockwave button.
var charge := 1.0
var dash_charge := 1.0

var _stick_finger := -1
var _wave_finger := -1
var _origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _held: Dictionary[StringName, bool] = {}


func _ready() -> void:
	enabled = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	layout(Vector2(1280, 720), Vector2.ZERO)


## Places the controls on a screen of this size. game_origin is where the 1280x720 picture starts.
func layout(screen: Vector2, game_origin: Vector2) -> void:
	release_all()
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = -game_origin
	size = screen
	var portrait := screen.y > screen.x
	_scale = PORTRAIT_SCALE if portrait else 1.0
	var stick_edge := MARGIN + STICK_RADIUS * _scale
	var wave_edge := MARGIN + WAVE_RADIUS * _scale
	var pause_edge := MARGIN + PAUSE_RADIUS * _scale
	if portrait:
		var row := screen.y - 420.0
		stick_home = Vector2(stick_edge, row)
		wave_center = Vector2(screen.x - wave_edge, row)
		pause_center = Vector2(screen.x - pause_edge, game_origin.y + 720.0 + pause_edge)
		stick_area = Rect2(0.0, game_origin.y + 720.0, screen.x * 0.55, screen.y)
	else:
		stick_home = Vector2(stick_edge, screen.y - stick_edge - 40.0)
		wave_center = Vector2(screen.x - wave_edge, screen.y - wave_edge - 40.0)
		# Top corner if it is free, otherwise just below the clock.
		var clear_of_clock := screen.x - pause_edge * 2.0 > game_origin.x + 1264.0
		pause_center = Vector2(screen.x - pause_edge, 44.0 if clear_of_clock else game_origin.y + 126.0)
		stick_area = Rect2(0.0, 110.0, screen.x * 0.42, screen.y)
	# Right above the shockwave button, under the same thumb.
	dash_center = Vector2(screen.x - MARGIN - DASH_RADIUS * _scale, wave_center.y - (WAVE_RADIUS + DASH_RADIUS + 14.0) * _scale)
	_origin = stick_home
	queue_redraw()


func _exit_tree() -> void:
	release_all()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		release_all()


func _process(_delta: float) -> void:
	# The pause menu takes over while the tree is paused.
	var show_controls := enabled and not get_tree().paused
	if not show_controls:
		release_all()
	modulate.a = 1.0 if show_controls else 0.0
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree() or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var touch := make_input_local(event) as InputEventScreenTouch
		if touch.pressed:
			_touch_down(touch.index, touch.position)
		else:
			_touch_up(touch.index)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_move_stick((make_input_local(event) as InputEventScreenDrag).position)


func release_all() -> void:
	if _stick_finger >= 0:
		_touch_up(_stick_finger)
	if _wave_finger >= 0:
		_touch_up(_wave_finger)


func _touch_down(finger: int, at: Vector2) -> void:
	if at.distance_to(pause_center) <= (PAUSE_RADIUS + TOUCH_SLOP) * _scale:
		_send(&"pause", true)
		_send(&"pause", false)
	elif _gap(at, dash_center, DASH_RADIUS) <= TOUCH_SLOP and _gap(at, dash_center, DASH_RADIUS) < _gap(at, wave_center, WAVE_RADIUS):
		_send(&"dash", true)
		_send(&"dash", false)
	elif _gap(at, wave_center, WAVE_RADIUS) <= TOUCH_SLOP:
		_wave_finger = finger
		_send(&"shockwave", true)
	elif _stick_finger < 0 and stick_area.has_point(at):
		_stick_finger = finger
		_origin = at
		_move_stick(at)


## Distance from the edge of a button, in unscaled pixels.
func _gap(at: Vector2, center: Vector2, radius: float) -> float:
	return at.distance_to(center) / _scale - radius


func _touch_up(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		_origin = stick_home
		_apply_stick(Vector2.ZERO)
	elif finger == _wave_finger:
		_wave_finger = -1
		_send(&"shockwave", false)


func _move_stick(at: Vector2) -> void:
	var reach := STICK_RADIUS * _scale
	_apply_stick((at - _origin).limit_length(reach) / reach)


func _apply_stick(value: Vector2) -> void:
	_stick = value
	_set_strength(&"move_left", -value.x)
	_set_strength(&"move_right", value.x)
	_set_strength(&"move_up", -value.y)
	_set_strength(&"move_down", value.y)


func _set_strength(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
		_held[action] = true
	elif _held.get(action, false):
		# Only let go of what the stick pressed, never of a held key.
		Input.action_release(action)
		_held[action] = false


func _send(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _draw() -> void:
	var reach := STICK_RADIUS * _scale
	draw_circle(_origin, reach, BACK, true, -1.0, true)
	draw_circle(_origin, reach, RIM, false, 4.0 * _scale, true)
	draw_circle(_origin + _stick * reach, KNOB_RADIUS * _scale, RIM, true, -1.0, true)

	var ready := charge >= 1.0
	var wave := WAVE_RADIUS * _scale * (0.93 if _wave_finger >= 0 else 1.0)
	draw_circle(wave_center, wave, BACK, true, -1.0, true)
	draw_circle(wave_center, wave, RIM, false, 4.0 * _scale, true)
	draw_arc(wave_center, wave - 9.0 * _scale, -PI / 2, -PI / 2 + TAU * charge, 48, Fx.CYAN, 8.0 * _scale, true)
	var icon := Vector2.ONE * wave
	draw_texture_rect(MAGNET, Rect2(wave_center - icon * 0.5, icon), false, Color.WHITE if ready else Color(0.5, 0.45, 0.6))

	var dash := DASH_RADIUS * _scale
	draw_circle(dash_center, dash, BACK, true, -1.0, true)
	draw_circle(dash_center, dash, RIM, false, 3.0 * _scale, true)
	draw_arc(dash_center, dash - 7.0 * _scale, -PI / 2, -PI / 2 + TAU * dash_charge, 40, Fx.GOLD, 6.0 * _scale, true)
	for x: float in [-15.0, 3.0]:
		var points := PackedVector2Array([Vector2(x - 4, -17), Vector2(x + 13, 0), Vector2(x - 4, 17)])
		for i in 3:
			points[i] = dash_center + points[i] * _scale
		draw_polyline(points, Color.WHITE if dash_charge >= 1.0 else Color(0.5, 0.45, 0.6), 7.0 * _scale)

	draw_circle(pause_center, PAUSE_RADIUS * _scale, BACK, true, -1.0, true)
	draw_circle(pause_center, PAUSE_RADIUS * _scale, RIM, false, 3.0 * _scale, true)
	for x: float in [-11.0, 4.0]:
		draw_rect(Rect2(pause_center + Vector2(x, -13) * _scale, Vector2(7, 26) * _scale), Color.WHITE)
