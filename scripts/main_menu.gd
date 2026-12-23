class_name MainMenu
extends Control
## Title screen. The junkyard keeps running behind it with a bot at the wheel.

signal play_pressed
signal quit_pressed
signal levels_pressed
signal workshop_pressed

const LETTER_STAGGER := 0.045

var _time := 0.0
var _letters: Array[Label] = []
var _rest: Array[Vector2] = []

@onready var _play: Button = $Panel/Buttons/Play
@onready var _record: Label = $Record


func _ready() -> void:
	_play.pressed.connect(play_pressed.emit)
	$Panel/Buttons/Row/Levels.pressed.connect(levels_pressed.emit)
	$Panel/Buttons/Row/Workshop.pressed.connect(workshop_pressed.emit)
	_add_dash_prompt()
	$Panel/Buttons/Quit.pressed.connect(quit_pressed.emit)
	# A web page can't close itself.
	$Panel/Buttons/Quit.visible = not OS.has_feature("web")
	# Keyboard prompts mean nothing on a phone.
	$Controls.visible = not (DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args())
	_letters.append_array(_build_word("JUNKYARD", Vector2(640, 92), 104, Color("ffc22e"), 4.0))
	_letters.append_array(_build_word("JOLT!", Vector2(640, 196), 150, Color("6fe9ff"), 8.0))
	for letter in _letters:
		_rest.append(letter.position)


func open() -> void:
	visible = true
	_time = 0.0
	_play.grab_focus()
	_record.visible = SaveData.best_score > 0
	_record.text = "NEXT UP: %s" % Stage.at(SaveData.next_stage()).title
	_record.text += "      STARS  %d / %d" % [SaveData.total_stars(), Stage.ENDLESS_INDEX * 3]
	var endless := SaveData.scores[Stage.ENDLESS_INDEX]
	if endless > 0:
		_record.text += "      STORM  %d" % endless


func close() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for i in _letters.size():
		var intro := clampf((_time - 0.25 - i * LETTER_STAGGER) / 0.4, 0.0, 1.0)
		var letter := _letters[i]
		letter.scale = Vector2.ONE * ease(intro, 0.3) * (1.0 + sin(intro * PI) * 0.35)
		letter.position = _rest[i] + Vector2(0.0, sin(_time * 2.6 + i * 0.55) * 5.0)
		letter.rotation = sin(_time * 1.9 + i * 1.7) * 0.05


## Same look as the other key prompts, copied from the blast one.
func _add_dash_prompt() -> void:
	var row := $Controls/Row
	var at := row.get_node("Blast").get_index() + 1
	for part: String in ["Gap1", "KeyW", "Move"]:
		var copy := row.get_node(part).duplicate()
		copy.name = "Dash" + part
		row.add_child(copy)
		row.move_child(copy, at)
		at += 1
	for gap: String in ["Gap1", "Gap2", "DashGap1"]:
		(row.get_node(gap) as Control).custom_minimum_size.x = 4.0
	(row.get_node("KeySpace") as Control).custom_minimum_size.x = 84.0
	(row.get_node("DashKeyW/Text") as Label).text = "E"
	(row.get_node("DashMove") as Label).text = "DASH"


## Lays the word out one label per letter so each can bounce on its own.
func _build_word(word: String, center: Vector2, font_size: int, color: Color, spacing: float) -> Array[Label]:
	var font := get_theme_default_font()
	var width := -spacing
	for character in word:
		width += font.get_string_size(character, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + spacing
	var labels: Array[Label] = []
	var x := center.x - width * 0.5
	for character in word:
		var letter := Label.new()
		letter.text = character
		letter.add_theme_font_size_override("font_size", font_size)
		letter.add_theme_color_override("font_color", color)
		letter.add_theme_color_override("font_shadow_color", Color("2b2136"))
		letter.add_theme_constant_override("outline_size", 26)
		letter.add_theme_constant_override("shadow_outline_size", 26)
		letter.add_theme_constant_override("shadow_offset_x", 0)
		letter.add_theme_constant_override("shadow_offset_y", 9)
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Logo.add_child(letter)
		letter.reset_size()
		letter.position = Vector2(x, center.y - letter.size.y * 0.5)
		letter.pivot_offset = letter.size * 0.5
		x += font.get_string_size(character, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + spacing
		labels.append(letter)
	return labels
