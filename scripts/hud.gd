class_name Hud
extends Control
## In-game overlay. Listens to one Level at a time.

const FULL := preload("res://assets/ui/battery_full.svg")
const EMPTY := preload("res://assets/ui/battery_empty.svg")
const URGENT := Color("ff6b6b")
const BANNER_SECONDS := 1.7

var _level: Level = null
var _shown_score := 0.0
var _low_health_pulse := 0.0

@onready var _batteries: Array[TextureRect] = [$Health/Row/Battery1, $Health/Row/Battery2, $Health/Row/Battery3]
@onready var _bolt_label: Label = $Bolts/Row/Count
@onready var _bolt_icon: TextureRect = $Bolts/Row/Icon
@onready var _bolt_bar: ProgressBar = $Bolts/Row/Bar
@onready var _time_label: Label = $Clock/Row/Time
@onready var _time_icon: TextureRect = $Clock/Row/Icon
@onready var _score_label: Label = $Score
@onready var _streak: Control = $Streak
@onready var _streak_label: Label = $Streak/Label
@onready var _streak_bar: ProgressBar = $Streak/Bar
@onready var _wave_dial: TextureProgressBar = $Wave/Dial
@onready var _wave_icon: TextureRect = $Wave/Icon
@onready var _wave_key: Control = $Wave/Key
@onready var _banner: Label = $Banner
@onready var _vignette: TextureRect = $Vignette
@onready var _move_hint: Control = $MoveHint
@onready var _wave_hint: Control = $WaveHint
@onready var _touch: TouchControls = $Touch


static func format_time(seconds: float) -> String:
	var whole := int(seconds)
	return "%d:%02d.%d" % [whole / 60, whole % 60, int(fmod(seconds, 1.0) * 10.0)]


func _ready() -> void:
	visible = false
	if _touch.enabled:
		# The touch button replaces the dial and the key prompts.
		$Wave.visible = false
		$WaveHint/Key/Text.text = "TAP MAGNET!"


func bind(level: Level) -> void:
	_level = level
	visible = true
	_shown_score = 0.0
	_score_label.text = "0"
	_streak.visible = false
	_vignette.modulate.a = 0.0
	_move_hint.visible = false
	_wave_hint.visible = false
	_low_health_pulse = 0.0
	_bolt_label.text = "0/%d" % Level.BOLT_TARGET
	_bolt_bar.max_value = Level.BOLT_TARGET
	_bolt_bar.value = 0
	for battery in _batteries:
		battery.texture = FULL
		battery.modulate = Color.WHITE
	level.bolts_changed.connect(_on_bolts_changed)
	level.health_changed.connect(_on_health_changed)
	level.streak_changed.connect(_on_streak_changed)
	level.hatch_opened.connect(_on_hatch_opened)
	level.hint_changed.connect(_on_hint_changed)
	level.player.shockwave_recharged.connect(_pop.bind(_wave_icon, 1.35))
	level.player.shockwave_fired.connect(func(_at: Vector2) -> void: _pop(_wave_icon, 0.7))
	_show_banner("COLLECT 25 BOLTS!", Fx.GOLD, 0.7)


func unbind() -> void:
	_level = null
	visible = false


func _process(delta: float) -> void:
	if _level == null:
		return
	_update_clock()
	_shown_score = lerpf(_shown_score, _level.score, 1.0 - exp(-12.0 * delta))
	_score_label.text = str(roundi(_shown_score))
	_streak_bar.value = _level.streak_fraction()
	var charge := _level.player.shockwave_charge()
	_wave_dial.value = charge
	_wave_icon.modulate = Color.WHITE if charge >= 1.0 else Color(0.5, 0.45, 0.6)
	_wave_key.modulate.a = 1.0 if charge >= 1.0 else 0.4
	_touch.charge = charge
	if _low_health_pulse > 0.0:
		_low_health_pulse += delta
		_vignette.modulate.a = maxf(_vignette.modulate.a - delta * 1.5, 0.22 + sin(_low_health_pulse * 5.0) * 0.1)
		_batteries[0].modulate = Color.WHITE.lerp(URGENT, 0.5 + sin(_low_health_pulse * 8.0) * 0.5)
	else:
		_vignette.modulate.a = maxf(_vignette.modulate.a - delta * 1.8, 0.0)
	var below_player := _level.player.position + Vector2(0, 34)
	for hint: Control in [_move_hint, _wave_hint]:
		if hint.visible:
			hint.position = below_player - Vector2(hint.size.x * 0.5, sin(Time.get_ticks_msec() * 0.006) * 4.0)


func _update_clock() -> void:
	var seconds := ceili(_level.time_left)
	var text := "%d:%02d" % [seconds / 60, seconds % 60]
	if text == _time_label.text:
		return
	_time_label.text = text
	var urgent := seconds <= Level.FINAL_COUNTDOWN
	_time_label.add_theme_color_override("font_color", URGENT if urgent else Color.WHITE)
	if urgent:
		_pop(_time_label, 1.25)
		_pop(_time_icon, 1.25)


func _on_bolts_changed(count: int) -> void:
	_bolt_label.text = "%d/%d" % [mini(count, Level.BOLT_TARGET), Level.BOLT_TARGET]
	_bolt_bar.value = count
	_pop(_bolt_label, 1.3)
	_pop(_bolt_icon, 1.45)


func _on_health_changed(health: int) -> void:
	for i in _batteries.size():
		var full := i < health
		if not full and _batteries[i].texture == FULL:
			_pop(_batteries[i], 1.7)
		_batteries[i].texture = FULL if full else EMPTY
	_vignette.modulate.a = 0.9
	_low_health_pulse = 0.01 if health == 1 else 0.0


func _on_streak_changed(streak: int) -> void:
	_streak.visible = streak >= 2
	if streak >= 2:
		_streak_label.text = "STREAK x%d" % streak
		_streak_label.add_theme_color_override("font_color", Fx.CYAN.lerp(Fx.GOLD, clampf((streak - 2) / 4.0, 0.0, 1.0)))
		_pop(_streak_label, 1.4)


func _on_hatch_opened() -> void:
	_bolt_label.text = "%d/%d" % [Level.BOLT_TARGET, Level.BOLT_TARGET]
	_show_banner("RUN TO THE HATCH!", Fx.GREEN, 0.0)


func _on_hint_changed(hint: StringName) -> void:
	# The joystick is always on screen, so touch players need no movement prompt.
	_move_hint.visible = hint == &"move" and not _touch.enabled
	_wave_hint.visible = hint == &"shockwave"


func _show_banner(text: String, color: Color, delay: float) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2.ZERO
	_banner.modulate.a = 1.0
	var tween := _banner.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(BANNER_SECONDS)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.3)


func _pop(control: Control, strength: float) -> void:
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * strength
	control.create_tween().tween_property(control, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
