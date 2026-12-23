extends Node
## Dev tool: real-time frame times with a full late-game crowd.
## Usage: godot --disable-vsync --path . res://tests/perf.tscn

func _ready() -> void:
	SaveData.persist = false
	var level: Level = preload("res://scenes/main/level.tscn").instantiate()
	add_child(level)
	level.start()
	level.player.autopilot = Autopilot.new()
	level.player.invincible = true
	level.spawner.elapsed = 110.0
	var events := {"last": "none", "at": 0}
	var note := func(what: String) -> void:
		events.last = what
		events.at = Engine.get_process_frames()
	level.player.shockwave_fired.connect(func(_at: Vector2) -> void: note.call("shockwave"))
	level.spawner.enemy_spawned.connect(func(_enemy: EnemyBase) -> void: note.call("enemy"))
	level.bolts_changed.connect(func(_count: int) -> void: note.call("bolt"))
	Engine.time_scale = 1.0
	await get_tree().create_timer(8.0).timeout
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	while times.size() < 2000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		if times[-1] > 16.7:
			print("  slow %.1fms, %d frames after %s, %d particles nodes" % [times[-1], Engine.get_process_frames() - events.at, events.last, get_tree().root.find_children("*", "CPUParticles2D", true, false).size()])
	times.sort()
	print("PERF enemies=%d median=%.2fms p99=%.2fms worst=%.2fms draw_calls=%d" % [get_tree().get_node_count_in_group("enemies"), times[1000], times[1980], times[-1], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
