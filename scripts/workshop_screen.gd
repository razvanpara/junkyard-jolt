class_name WorkshopScreen
extends Control
## Shop for upgrades and paint, with the robot on show.

signal back_pressed

const ROBOT := preload("res://scenes/player/robot_visual.tscn")
const CARD := Vector2(296, 142)
const PAINT_CARD := Vector2(142, 66)
const INK := Color("2b2136")
const BROWN := Color("7a4a12")

var _scrap: Label
var _robot: RobotVisual
var _upgrade_cards: Array[Button] = []
var _paint_cards: Array[Button] = []
var _back := JuicyButton.new()


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.169, 0.129, 0.212, 0.82)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label(self, "Title", Rect2(0, 26, 1280, 66), 56, Fx.CYAN).text = "WORKSHOP"
	_scrap = _label(self, "Scrap", Rect2(0, 94, 1280, 40), 30, Fx.GOLD)
	for i in Workshop.UPGRADES.size():
		var card := _card(Rect2(Vector2(40 + (i % 3) * (CARD.x + 14), 150 + (i / 3) * (CARD.y + 14)), CARD))
		_label(card, "Name", Rect2(0, 14, CARD.x, 36), 28, INK).text = Workshop.UPGRADES[i].name
		_label(card, "Text", Rect2(0, 52, CARD.x, 28), 19, BROWN).text = Workshop.UPGRADES[i].text
		_label(card, "Price", Rect2(0, 88, CARD.x, 34), 24, INK)
		card.pressed.connect(_buy_upgrade.bind(i))
		_upgrade_cards.append(card)
	_robot = ROBOT.instantiate()
	# The robot animates its own scale, so a parent makes it big.
	var stand := Node2D.new()
	stand.position = Vector2(1118, 330)
	stand.scale = Vector2.ONE * 2.6
	add_child(stand)
	stand.add_child(_robot)
	_label(self, "PaintTitle", Rect2(0, 472, 1280, 36), 26, Color.WHITE).text = "PAINT"
	for i in Workshop.PAINTS.size():
		var card := _card(Rect2(Vector2(640 + (i - 2.5) * (PAINT_CARD.x + 12) - PAINT_CARD.x * 0.5, 514), PAINT_CARD))
		_label(card, "Name", Rect2(0, 7, PAINT_CARD.x, 26), 20, INK).text = Workshop.PAINTS[i].name
		_label(card, "Price", Rect2(0, 32, PAINT_CARD.x, 24), 17, BROWN)
		card.pressed.connect(_use_paint.bind(i))
		_paint_cards.append(card)
	_back.text = "BACK"
	_back.position = Vector2(540, 622)
	_back.size = Vector2(200, 62)
	_back.pressed.connect(back_pressed.emit)
	add_child(_back)


func open() -> void:
	visible = true
	_refresh()
	_back.grab_focus()


func close() -> void:
	visible = false


func _process(_delta: float) -> void:
	if visible:
		_robot.velocity = Vector2(sin(Time.get_ticks_msec() * 0.0012) * 160.0, 0.0)


func _refresh() -> void:
	_scrap.text = "SCRAP  %d" % SaveData.scrap
	for i in _upgrade_cards.size():
		var upgrade := Workshop.UPGRADES[i]
		var cost := Workshop.next_cost(upgrade)
		var price := "FITTED" if cost < 0 else "%d SCRAP" % cost
		if upgrade.costs.size() > 1:
			price = "%d / %d    " % [SaveData.upgrade_level(upgrade.id), upgrade.costs.size()] + ("MAX" if cost < 0 else price)
		(_upgrade_cards[i].get_node("Price") as Label).text = price
		_upgrade_cards[i].modulate = Color.WHITE if cost >= 0 and SaveData.scrap >= cost else Color(0.68, 0.64, 0.74)
	for i in _paint_cards.size():
		var option := Workshop.PAINTS[i]
		var price := "ON" if SaveData.paint == option.id else "OWNED" if SaveData.owns_paint(option.id) else "%d" % option.cost
		(_paint_cards[i].get_node("Price") as Label).text = price
		_paint_cards[i].modulate = Color.WHITE if SaveData.owns_paint(option.id) or SaveData.scrap >= option.cost else Color(0.68, 0.64, 0.74)


func _buy_upgrade(index: int) -> void:
	_finish_deal(Workshop.buy_upgrade(Workshop.UPGRADES[index]))


func _use_paint(index: int) -> void:
	_finish_deal(Workshop.use_paint(Workshop.PAINTS[index]))


func _finish_deal(done: bool) -> void:
	Audio.play("power_up" if done else "enemy_hit", 1.0 if done else 0.6)
	if done:
		_robot.squash(6.0)
	_refresh()


func _card(area: Rect2) -> JuicyButton:
	var card := JuicyButton.new()
	card.position = area.position
	card.size = area.size
	add_child(card)
	return card


func _label(parent: Control, label_name: String, area: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if parent != self:
		label.add_theme_constant_override("outline_size", 0)
	parent.add_child(label)
	return label
