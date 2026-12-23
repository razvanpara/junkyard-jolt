class_name GameManager
extends Node
## Top-level flow: menu, playing, paused and results. Owns the current Level.

enum State { MENU, PLAYING, PAUSED, RESULTS }

const LEVEL_SCENE := preload("res://scenes/main/level.tscn")
const WIPE_SECONDS := 0.32
const GAME_SIZE := Vector2(1280, 720)

var state := State.MENU
var level: Level = null

var _changing := false
var _screen := GAME_SIZE
var _origin := Vector2.ZERO

@onready var _world: Node = $World
@onready var _hud: Hud = $UI/Hud
@onready var _menu: MainMenu = $UI/MainMenu
@onready var _pause_menu: PauseMenu = $UI/PauseMenu
@onready var _results: ResultsScreen = $UI/ResultsScreen
@onready var _wipe: ColorRect = $UI/Wipe
@onready var _touch: TouchControls = $UI/Hud/Touch


func _ready() -> void:
	_menu.play_pressed.connect(start_game)
	_menu.quit_pressed.connect(quit_game)
	_pause_menu.resume_pressed.connect(resume_game)
	_pause_menu.restart_pressed.connect(start_game)
	_pause_menu.menu_pressed.connect(show_menu)
	_results.play_again_pressed.connect(start_game)
	_results.menu_pressed.connect(show_menu)
	_enter_menu()
	if _touch.enabled:
		# Use the whole screen, so the controls can sit outside the 16:9 picture.
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		get_viewport().size_changed.connect(_fit_screen)
		_fit_screen()
	_set_wipe(0.0)
	_wipe_to(1.0)


## Centres the game in landscape, or puts it at the top in portrait.
func apply_layout(screen: Vector2) -> void:
	var origin := ((screen - GAME_SIZE) * 0.5).max(Vector2.ZERO)
	if screen.y > screen.x:
		origin.y = 0.0
	_origin = origin
	_screen = screen
	for panel: Control in [_hud, _menu, _pause_menu, _results]:
		panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		panel.position = origin
		panel.size = GAME_SIZE
		var dim := panel.get_node_or_null("Dim") as Control
		if dim:
			dim.set_anchors_preset(Control.PRESET_TOP_LEFT)
			dim.position = -origin
			dim.size = screen
	_touch.layout(screen, origin)
	(_wipe.material as ShaderMaterial).set_shader_parameter("aspect", screen.x / screen.y)
	_place_camera()


func _fit_screen() -> void:
	apply_layout(get_viewport().get_visible_rect().size)


func _place_camera() -> void:
	(level.get_node("Camera") as Camera2D).position = _screen * 0.5 - _origin


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		var fullscreen := get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_WINDOWED if fullscreen else Window.MODE_FULLSCREEN
	elif event.is_action_pressed("pause") and not _changing:
		if state == State.PLAYING and level.running:
			pause_game()
		elif state == State.PAUSED:
			resume_game()


func _notification(what: int) -> void:
	# Don't let the robot die while the player is in another window.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING and level.running and not _changing:
		pause_game()


func start_game() -> void:
	_change_screen(_enter_game)


func show_menu() -> void:
	_change_screen(_enter_menu)


func pause_game() -> void:
	state = State.PAUSED
	get_tree().paused = true
	Audio.duck_music(true)
	_pause_menu.open()


func resume_game() -> void:
	state = State.PLAYING
	get_tree().paused = false
	Audio.duck_music(false)
	_pause_menu.close()


func quit_game() -> void:
	SaveData.save()
	get_tree().quit()


func _enter_game() -> void:
	_menu.close()
	_replace_level()
	_hud.bind(level)
	level.finished.connect(_on_level_finished)
	state = State.PLAYING
	Audio.play_music("game")
	level.start()


func _enter_menu() -> void:
	_hud.unbind()
	_replace_level()
	state = State.MENU
	Audio.play_music("menu")
	_menu.open()
	level.start(true)


func _replace_level() -> void:
	get_tree().paused = false
	_pause_menu.close()
	_results.close()
	if level:
		# Leave the tree now so the old run's groups can't leak into the new one.
		_world.remove_child(level)
		level.queue_free()
	level = LEVEL_SCENE.instantiate()
	_world.add_child(level)
	_place_camera()


func _on_level_finished(result: Dictionary) -> void:
	state = State.RESULTS
	_hud.unbind()
	result.broken = SaveData.submit_result(result.score, result.victory, result.time)
	_results.open(result)


## Closes the iris, swaps the content while nothing is visible, then opens it again.
func _change_screen(swap: Callable) -> void:
	if _changing:
		return
	_changing = true
	await _wipe_to(0.0).finished
	swap.call()
	await _wipe_to(1.0).finished
	_changing = false


func _wipe_to(openness: float) -> Tween:
	_wipe.mouse_filter = Control.MOUSE_FILTER_STOP if openness < 0.5 else Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_method(_set_wipe, 1.0 - openness, openness, WIPE_SECONDS).set_trans(Tween.TRANS_SINE)
	return tween


func _set_wipe(openness: float) -> void:
	_wipe.visible = openness < 1.0
	(_wipe.material as ShaderMaterial).set_shader_parameter("openness", openness)
