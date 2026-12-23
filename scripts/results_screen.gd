class_name ResultsScreen
extends Control
## Victory and game over. Both show a little animated scene above the numbers.

signal play_again_pressed
signal menu_pressed
signal next_pressed

const COUNT_UP_SECONDS := 0.8
const CONFETTI_INTERVAL := 0.7
const WRECKED_LINES: Array[String] = ["SCRAPPED!", "DISMANTLED!", "TOTALLED!"]
const WON_LINES: Array[String] = ["ESCAPED!", "FREE-BOT!", "SHINY!"]

var _victory := false
var _time := 0.0
var _next_confetti := 0.0

@onready var _panel: Control = $Center/Panel
@onready var _title: Label = $Center/Panel/Rows/Title
@onready var _subtitle: Label = $Center/Panel/Rows/Subtitle
@onready var _stage: Control = $Center/Panel/Rows/Stage
@onready var _winner: RobotVisual = $Center/Panel/Rows/Stage/Winner
@onready var _loser: Node2D = $Center/Panel/Rows/Stage/Loser
@onready var _gremlins: Array[EnemyVisual] = [$Center/Panel/Rows/Stage/Loser/GremlinA, $Center/Panel/Rows/Stage/Loser/GremlinB]
@onready var _wreck: RobotVisual = $Center/Panel/Rows/Stage/Loser/Wreck
@onready var _score: Label = $Center/Panel/Rows/Stats/ScoreValue
@onready var _bolts: Label = $Center/Panel/Rows/Stats/BoltsValue
@onready var _time_value: Label = $Center/Panel/Rows/Stats/TimeValue
@onready var _record: Label = $Center/Panel/Rows/Record
@onready var _stars: StarRow = $Center/Panel/Rows/Stars
@onready var _next: Button = $Center/Panel/Rows/Buttons/Next
@onready var _again: Button = $Center/Panel/Rows/Buttons/Again


func _ready() -> void:
	visible = false
	_again.pressed.connect(play_again_pressed.emit)
	_next.pressed.connect(next_pressed.emit)
	_stars.star_size = 21.0
	$Center/Panel/Rows/Buttons/Menu.pressed.connect(menu_pressed.emit)
	for gremlin in _gremlins:
		gremlin.mood = EnemyVisual.Mood.DANCE
	_wreck.power_down()


func open(result: Dictionary) -> void:
	_victory = result.victory
	_time = 0.0
	_next_confetti = 0.2
	visible = true
	_winner.visible = _victory
	_loser.visible = not _victory
	_title.text = (WON_LINES if _victory else WRECKED_LINES).pick_random()
	_title.add_theme_color_override("font_color", Fx.GREEN if _victory else Fx.RED)
	var stage := Stage.at(result.stage)
	_next.visible = _victory and stage.index + 1 < Stage.ENDLESS_INDEX
	_stars.visible = _victory
	if _victory:
		_stars.earned = result.stars
		_stars.pop_in()
	if stage.endless:
		_title.text = "STORMED OUT!"
		_subtitle.text = "You outlasted %d seconds of scrap." % int(result.time)
	elif _victory and stage.boss:
		_title.text = stage.boss.to_upper() + " SCRAPPED!"
		_subtitle.text = "The junkyard has a new boss. It's you." if stage.boss == "baron" else "But someone in the foundry heard that..."
	elif _victory:
		_subtitle.text = _missing_star_tip(result, stage)
	elif result.reason == "time":
		_subtitle.text = "OUT OF TIME! The gremlins throw a party."
	else:
		_subtitle.text = "The gremlins throw a party."
	if stage.endless or stage.boss:
		_bolts.text = str(result.bolts)
	else:
		_bolts.text = "%d / %d" % [mini(result.bolts, stage.bolt_target), stage.bolt_target]
	_time_value.text = Hud.format_time(result.time)
	_record.text = _record_text(result)
	if result.get("scrap", 0) > 0:
		_record.text += "      +%d SCRAP" % result.scrap
	_animate_in(result.score)


func close() -> void:
	visible = false


func _missing_star_tip(result: Dictionary, stage: Stage) -> String:
	if result.stars == 3:
		return "Perfect! The junkyard will miss you."
	if result.time > stage.par_time:
		return "Escape within %d seconds for another star." % int(stage.par_time)
	return "Keep %d batteries for another star." % Level.STAR_HEALTH


func _record_text(result: Dictionary) -> String:
	var broken: Dictionary = result.broken
	if broken.time:
		return "NEW FASTEST ESCAPE!"
	if broken.score:
		return "NEW BEST SCORE!"
	return "BEST SCORE  %d" % SaveData.scores[result.stage]


func _animate_in(score: int) -> void:
	(_next if _next.visible else _again).grab_focus()
	modulate.a = 0.0
	# Containers settle one frame after becoming visible.
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2.ONE * 0.7
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.15)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(value: float) -> void: _score.text = str(int(value)), 0.0, float(score), COUNT_UP_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _victory:
		# Happy hops with a landing squash.
		var hop := absf(sin(_time * 5.0))
		_winner.position = Vector2(_stage.size.x * 0.5 + sin(_time * 2.5) * 60.0, _stage.size.y - 26.0 - hop * 34.0)
		_winner.velocity = Vector2(cos(_time * 2.5) * 200.0, 0.0)
		if hop < 0.12:
			_winner.squash(60.0 * delta)
		_next_confetti -= delta
		if _next_confetti <= 0.0:
			_next_confetti = CONFETTI_INTERVAL
			Fx.confetti(_stage, Vector2(randf_range(0.1, 0.9) * _stage.size.x, randf_range(0.1, 0.5) * _stage.size.y), 15)
	else:
		_loser.position = Vector2(_stage.size.x * 0.5, _stage.size.y - 48.0)
		_wreck.rotation = PI + sin(_time * 3.0) * 0.12
		_gremlins[0].position = Vector2(-120.0, -absf(sin(_time * 6.0)) * 20.0 - 14.0)
		_gremlins[1].position = Vector2(120.0, -absf(cos(_time * 6.0)) * 20.0 - 14.0)
