extends VBoxContainer
## Volume sliders and the screen shake switch. Shared by the main and pause menus.

@onready var _music: HSlider = $Music/Slider
@onready var _sfx: HSlider = $Sfx/Slider
@onready var _shake: Button = $Shake


func _ready() -> void:
	_music.value_changed.connect(func(value: float) -> void: SaveData.music_volume = value)
	_sfx.value_changed.connect(func(value: float) -> void: SaveData.sfx_volume = value)
	_music.drag_ended.connect(_on_drag_ended)
	_sfx.drag_ended.connect(_on_drag_ended)
	_shake.toggled.connect(_on_shake_toggled)
	SaveData.settings_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_music.set_value_no_signal(SaveData.music_volume)
	_sfx.set_value_no_signal(SaveData.sfx_volume)
	_shake.set_pressed_no_signal(SaveData.screen_shake)
	_shake.text = "SCREEN SHAKE: ON" if SaveData.screen_shake else "SCREEN SHAKE: OFF"


func _on_drag_ended(_changed: bool) -> void:
	Audio.play("bolt_collect")
	SaveData.save()


func _on_shake_toggled(enabled: bool) -> void:
	SaveData.screen_shake = enabled
	Audio.play("ui_click")
	SaveData.save()
