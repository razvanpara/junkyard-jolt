class_name JuicyButton
extends Button
## Button that grows on hover or focus, dips when pressed, and makes a sound.

const HOVER_SCALE := 1.07

var _tween: Tween


func _ready() -> void:
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	pivot_offset = size * 0.5
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_scale_to.bind(1.0))
	button_down.connect(_scale_to.bind(0.94))
	button_up.connect(_scale_to.bind(HOVER_SCALE))
	pressed.connect(Audio.play.bind("ui_click"))


func _on_focus_entered() -> void:
	Audio.play("ui_hover")
	_scale_to(HOVER_SCALE)


func _scale_to(target: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * target, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
