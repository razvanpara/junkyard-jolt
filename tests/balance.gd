extends Node
## Dev tool: lets the bot play real runs and prints how they went, for tuning difficulty.
## Usage: godot --headless --fixed-fps 60 --path . res://tests/balance.tscn -- <seed> <runs> [reaction seconds] [stage]

const LEVEL := preload("res://scenes/main/level.tscn")


func _ready() -> void:
	SaveData.persist = false
	SaveData.sfx_volume = 0.0
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]))
	for run in int(args[1]):
		var level: Level = LEVEL.instantiate()
		if args.size() > 3:
			level.stage = Stage.at(int(args[3]))
		add_child(level)
		level.start()
		level.player.autopilot = Autopilot.new()
		if args.size() > 2:
			level.player.autopilot.reaction_seconds = float(args[2])
		var peak := {"enemies": 0, "streak": 0}
		level.player.hurt.connect(func() -> void: print("  hit at %.0fs" % level.time_used()))
		level.streak_changed.connect(func(value: int) -> void: peak.streak = maxi(peak.streak, value))
		level.spawner.enemy_spawned.connect(func(_enemy: EnemyBase) -> void: peak.enemies = maxi(peak.enemies, get_tree().get_node_count_in_group("enemies")))
		var result: Dictionary = await level.finished
		print("RUN %s time=%.0f bolts=%d score=%d health=%d peak_enemies=%d best_streak=%d" % [result.reason, result.time, result.bolts, result.score, level.player.health, peak.enemies, peak.streak])
		level.queue_free()
		await get_tree().process_frame
	get_tree().quit()
