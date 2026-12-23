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

## Records per stage, in the order of Stage.all(). A time of 0 means no escape yet.
var scores: Array[int] = []
var times: Array[float] = []
var stars: Array[int] = []
## The first level's records.
var best_score: int:
	get: return scores[0]
	set(value): scores[0] = value
var best_time: float:
	get: return times[0]
	set(value): times[0] = value


func _ready() -> void:
	clear_records()
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	music_volume = float(config.get_value("settings", "music_volume", music_volume))
	sfx_volume = float(config.get_value("settings", "sfx_volume", sfx_volume))
	screen_shake = bool(config.get_value("settings", "screen_shake", screen_shake))
	for i in scores.size():
		var section := "stage_%d" % i
		scores[i] = int(config.get_value(section, "score", 0))
		times[i] = float(config.get_value(section, "time", 0.0))
		stars[i] = clampi(int(config.get_value(section, "stars", 0)), 0, 3)
	# Saves from before there were levels.
	if config.has_section("records"):
		best_score = maxi(best_score, int(config.get_value("records", "best_score", 0)))
		if best_time <= 0.0:
			best_time = float(config.get_value("records", "best_time", 0.0))
		if best_time > 0.0:
			stars[0] = maxi(stars[0], 1)


func clear_records() -> void:
	for list: Array in [scores, times, stars]:
		list.resize(Stage.all().size())
		list.fill(0)


func is_unlocked(stage: int) -> bool:
	if stage == Stage.ENDLESS_INDEX:
		return stars[Stage.ENDLESS_UNLOCK - 1] > 0
	return stage == 0 or stars[stage - 1] > 0


## The campaign level to play next: the first one not beaten yet, or the last.
func next_stage() -> int:
	for i in Stage.ENDLESS_INDEX:
		if stars[i] == 0:
			return i
	return Stage.ENDLESS_INDEX - 1


func total_stars() -> int:
	var total := 0
	for i in Stage.ENDLESS_INDEX:
		total += stars[i]
	return total


## Stores the result if it beats the old one. Returns which records were broken.
func submit_result(score: int, escaped: bool, time: float, stage := 0, earned := 0) -> Dictionary:
	var broken := {"score": score > scores[stage], "time": escaped and (times[stage] <= 0.0 or time < times[stage])}
	if broken.score:
		scores[stage] = score
	if broken.time:
		times[stage] = time
	var more_stars := earned > stars[stage]
	stars[stage] = maxi(stars[stage], earned)
	if broken.score or broken.time or more_stars:
		save()
	return broken


func save() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("settings", "music_volume", music_volume)
	config.set_value("settings", "sfx_volume", sfx_volume)
	config.set_value("settings", "screen_shake", screen_shake)
	for i in scores.size():
		var section := "stage_%d" % i
		config.set_value(section, "score", scores[i])
		config.set_value(section, "time", times[i])
		config.set_value(section, "stars", stars[i])
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save settings: %s" % error_string(error))
