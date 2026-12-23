extends Node
## Autoload. Remembers volume, accessibility options and personal bests between sessions.

signal settings_changed

const SAVE_PATH := "user://junkyard_jolt.cfg"

## Tests switch this off so they never touch the player's real records.
var persist := true

var music_volume := 0.7:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		settings_changed.emit()
var sfx_volume := 0.85:
	set(value):
		sfx_volume = clampf(value, 0.0, 1.0)
		settings_changed.emit()
var screen_shake := true:
	set(value):
		screen_shake = value
		settings_changed.emit()

var best_score := 0
## Fastest escape in seconds. 0 means no escape yet.
var best_time := 0.0


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	music_volume = float(config.get_value("settings", "music_volume", music_volume))
	sfx_volume = float(config.get_value("settings", "sfx_volume", sfx_volume))
	screen_shake = bool(config.get_value("settings", "screen_shake", screen_shake))
	best_score = int(config.get_value("records", "best_score", best_score))
	best_time = float(config.get_value("records", "best_time", best_time))


## Stores the result if it beats the old one. Returns which records were broken.
func submit_result(score: int, escaped: bool, time: float) -> Dictionary:
	var broken := {"score": score > best_score, "time": escaped and (best_time <= 0.0 or time < best_time)}
	if broken.score:
		best_score = score
	if broken.time:
		best_time = time
	if broken.score or broken.time:
		save()
	return broken


func save() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("settings", "music_volume", music_volume)
	config.set_value("settings", "sfx_volume", sfx_volume)
	config.set_value("settings", "screen_shake", screen_shake)
	config.set_value("records", "best_score", best_score)
	config.set_value("records", "best_time", best_time)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save settings: %s" % error_string(error))
