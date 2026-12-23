class_name PauseMenu
extends Control

signal resume_pressed
signal restart_pressed
signal menu_pressed

@onready var _panel: Control = $Center/Panel
@onready var _resume: Button = $Center/Panel/Rows/Resume


func _ready() -> void:
	visible = false
	_resume.pressed.connect(resume_pressed.emit)
	$Center/Panel/Rows/Restart.pressed.connect(restart_pressed.emit)
	$Center/Panel/Rows/Menu.pressed.connect(menu_pressed.emit)


func open() -> void:
	visible = true
	_resume.grab_focus()
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2.ONE * 0.8
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.12)


func close() -> void:
	visible = false
	SaveData.save()
