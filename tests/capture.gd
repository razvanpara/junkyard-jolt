extends Node
## Dev tool: plays the real game with the bot and saves screenshots.
## Usage: godot --path . res://tests/capture.tscn -- <output folder> [win|lose|menu|stages [first level]]

const MAIN := preload("res://scenes/main/main.tscn")

var _main: GameManager
var _folder := ""


func _ready() -> void:
	SaveData.persist = false
	seed(7)
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	var mode := args[1] if args.size() > 1 else "menu"
	_main = MAIN.instantiate()
	add_child(_main)
	await _wait(3.0)
	match mode:
		"menu":
			await _shot("menu")
			_main.start_game()
			await _wait(0.75)
			await _shot("intro")
			await _wait(1.2)
			await _shot("start")
			_main.pause_game()
			await _wait(0.5)
			await _shot("pause")
		"stages":
			for i in SaveData.stars.size():
				SaveData.stars[i] = [3, 2, 3, 1, 1, 2, 1, 0, 0, 0, 0][i]
				SaveData.scores[i] = [6980, 8210, 10420, 7010, 8430, 12440, 7300, 0, 0, 0, 9100][i]
			_main.show_levels()
			await _wait(0.5)
			await _shot("levels")
			SaveData.scrap = 210
			SaveData.upgrades = {"magnet": 2, "ram": 1}
			SaveData.paints = ["sunny", "sky"]
			SaveData.paint = "sky"
			_main.hide_levels()
			_main.show_workshop()
			await _wait(0.5)
			await _shot("workshop")
			_main.hide_workshop()
			var only := OS.get_cmdline_user_args()
			for i in range(int(only[2]) if only.size() > 2 else 0, Stage.all().size()):
				_main.stage = i
				await _play_as_bot()
				await _wait(0.4)
				await _shot("stage%d_intro" % i)
				await _wait(9.0)
				_main.level.spawner.spawn_power_up(i % 5, _main.level.player.position + Vector2(90, 30))
				await _shot("stage%d_a" % i)
				if i == 2:
					_main.level.explode(Vector2(860, 235))
					await _wait(0.12)
					await _shot("stage2_boom")
				if i == 5:
					while _main.level.boss.act != KingCrusher.Act.AIM:
						await get_tree().process_frame
					await _wait(0.3)
					await _shot("stage5_aim")
				if i == 9:
					while (_main.level.boss as BaronGrab).act != BaronGrab.Act.LOCK:
						await get_tree().process_frame
					await _wait(0.3)
					await _shot("stage9_lock")
					while (_main.level.boss as BaronGrab).act != BaronGrab.Act.STUCK:
						await get_tree().process_frame
					await _wait(0.4)
					await _shot("stage9_stuck")
				await _wait(4.0)
				await _shot("stage%d_b" % i)
			_main._on_perk_ready()
			await _wait(0.4)
			await _shot("perks")
			_main._on_perk_chosen("shield")
			_main._on_level_finished({"victory": true, "reason": "escaped", "time": 58.2, "score": 8450, "bolts": 25, "stage": 1, "stars": 2, "scrap": 31})
			await _wait(2.5)
			await _shot("results")
		"win":
			await _play_as_bot()
			for i in 6:
				await _wait(3.0)
				await _shot("play%d" % i)
			_main.level.player.autopilot = null
			while _nearest_enemy() > 120.0 or _main.level.player.shockwave_charge() < 1.0:
				await get_tree().physics_frame
			_main.level.player.request_shockwave()
			for i in 5:
				await _wait(0.07)
				await _shot("wave%d" % i)
			_main.level.player.autopilot = Autopilot.new()
			_main.level.bolts = 24
			while not _main.level.hatch.is_open:
				await get_tree().process_frame
			await _wait(0.4)
			await _shot("hatch")
			while _main.level.running:
				await get_tree().process_frame
			await _wait(0.4)
			await _shot("escape")
			await _wait(3.5)
			await _shot("victory")
		"lose":
			await _play_as_bot()
			_main.level.spawner.elapsed = 85.0
			await _wait(13.0)
			await _shot("crowd")
			_main.level.player.invincible = false
			_main.level.player.health = 2
			_main.level.player.autopilot = null
			while _main.level.player.health > 1:
				await get_tree().process_frame
			await _wait(0.12)
			await _shot("hurt")
			while _main.level.running:
				await get_tree().process_frame
			await _wait(0.4)
			await _shot("break")
			await _wait(1.2)
			await _shot("broken")
			await _wait(2.5)
			await _shot("gameover")
	get_tree().quit()


func _nearest_enemy() -> float:
	var nearest := INF
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		nearest = minf(nearest, enemy.position.distance_to(_main.level.player.position))
	return nearest


func _play_as_bot() -> void:
	_main.start_game()
	await _wait(1.6)
	_main.level.player.autopilot = Autopilot.new()
	_main.level.player.invincible = true


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(shot_name + ".png"))
