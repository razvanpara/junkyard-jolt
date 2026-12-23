class_name StageSelect
extends Control
## Grid of level cards with stars and best scores.

signal stage_chosen(index: int)
signal back_pressed

const COLUMNS := 4
const CARD := Vector2(278, 148)
const GAP := 14.0
const INK := Color("2b2136")
const BROWN := Color("7a4a12")

var _cards: Array[Button] = []
var _star_rows: Array[StarRow] = []
var _back: JuicyButton
var _total: Label


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.169, 0.129, 0.212, 0.78)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_add_label("CHOOSE A LEVEL", Rect2(0, 34, 1280, 70), 58, Fx.CYAN)
	_total = _add_label("", Rect2(0, 106, 1280, 36), 26, Fx.GOLD)
	var left := (1280.0 - COLUMNS * CARD.x - (COLUMNS - 1) * GAP) * 0.5
	for stage in Stage.all():
		var row := stage.index / COLUMNS
		# The last row is shorter, so centre it.
		var in_row := mini(Stage.all().size() - row * COLUMNS, COLUMNS)
		var indent := (CARD.x + GAP) * 0.5 * (COLUMNS - in_row)
		var at := Vector2(left + indent + (stage.index % COLUMNS) * (CARD.x + GAP), 146 + row * (CARD.y + GAP))
		_add_card(stage, at)
	_back = JuicyButton.new()
	_back.text = "BACK"
	_back.position = Vector2(540, 640)
	_back.size = Vector2(200, 58)
	_back.pressed.connect(back_pressed.emit)
	add_child(_back)


func open() -> void:
	visible = true
	_total.text = "%d / %d STARS" % [SaveData.total_stars(), Stage.ENDLESS_INDEX * 3]
	for stage in Stage.all():
		var unlocked := SaveData.is_unlocked(stage.index)
		var card := _cards[stage.index]
		card.disabled = not unlocked
		card.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
		# Locked cards are dark, so their text turns light.
		for label: Label in [card.get_node("Number"), card.get_node("Detail")]:
			label.add_theme_color_override("font_color", BROWN if unlocked else Color("a99bbd"))
		(card.get_node("Title") as Label).add_theme_color_override("font_color", INK if unlocked else Color("cfc6dd"))
		var number := "ENDLESS" if stage.endless else "LEVEL %d" % (stage.index + 1)
		var detail := "NOT PLAYED YET"
		if not unlocked:
			detail = "BEAT LEVEL %d" % (Stage.ENDLESS_UNLOCK if stage.endless else stage.index)
		elif SaveData.scores[stage.index] > 0:
			detail = "BEST  %d" % SaveData.scores[stage.index]
		(card.get_node("Number") as Label).text = number
		(card.get_node("Detail") as Label).text = detail
		_star_rows[stage.index].visible = unlocked and not stage.endless
		_star_rows[stage.index].earned = SaveData.stars[stage.index]
	_cards[SaveData.next_stage()].grab_focus()


func close() -> void:
	visible = false


func _add_card(stage: Stage, at: Vector2) -> void:
	var card := JuicyButton.new()
	card.position = at
	card.size = CARD
	card.pressed.connect(func() -> void: stage_chosen.emit(stage.index))
	add_child(card)
	_card_label(card, "Number", "", 9.0, 19, BROWN)
	_card_label(card, "Title", stage.title, 31.0, 32, INK)
	_card_label(card, "Detail", "", 109.0, 19, BROWN)
	var row := StarRow.new()
	row.position = Vector2(0, 72)
	row.size = Vector2(CARD.x, 36)
	row.star_size = 14.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	_cards.append(card)
	_star_rows.append(row)


func _card_label(card: Control, label_name: String, text: String, y: float, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.name = label_name
	label.text = text
	label.position = Vector2(0, y)
	label.size = Vector2(CARD.x, font_size + 10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	card.add_child(label)


func _add_label(text: String, area: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label
