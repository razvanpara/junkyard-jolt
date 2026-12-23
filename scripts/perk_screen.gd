class_name PerkScreen
extends Control
## Endless mode: pick one of three upgrades while the action waits.

signal perk_chosen(id: String)

const CARD := Vector2(330, 230)
## Ignore presses this long after opening, so a mashed button doesn't pick by accident.
const GRACE_SECONDS := 0.35

var _cards: Array[JuicyButton] = []
var _offers: Array[Dictionary] = []
var _opened_at := 0


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.169, 0.129, 0.212, 0.72)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label(self, "Title", Rect2(0, 130, 1280, 80), 62, Fx.GOLD).text = "PICK AN UPGRADE"
	for i in Perks.CHOICES:
		var card := JuicyButton.new()
		card.position = Vector2(640.0 + (i - 1) * (CARD.x + 28.0) - CARD.x * 0.5, 250)
		card.size = CARD
		card.pressed.connect(_choose.bind(i))
		add_child(card)
		for label: Label in [_label(card, "Name", Rect2(0, 38, CARD.x, 50), 38, Color("2b2136")), _label(card, "Text", Rect2(0, 108, CARD.x, 80), 24, Color("7a4a12"))]:
			label.add_theme_constant_override("outline_size", 0)
		_cards.append(card)


func open(offers: Array[Dictionary]) -> void:
	_offers = offers
	_opened_at = Time.get_ticks_msec()
	visible = true
	for i in _cards.size():
		_cards[i].visible = i < offers.size()
		if i < offers.size():
			(_cards[i].get_node("Name") as Label).text = offers[i].name
			(_cards[i].get_node("Text") as Label).text = offers[i].text
	_cards[0].grab_focus()


func close() -> void:
	visible = false


func _choose(index: int) -> void:
	if Time.get_ticks_msec() - _opened_at >= GRACE_SECONDS * 1000.0:
		perk_chosen.emit(_offers[index].id)


func _label(parent: Control, label_name: String, area: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label
