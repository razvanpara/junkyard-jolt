extends Node
## Automated checks that drive the real main scene with real input actions.
## Run everything: tests/run_tests.sh
## Run one group:  godot --headless --fixed-fps 60 --path . res://tests/test_suite.tscn -- <group>

const MAIN := preload("res://scenes/main/main.tscn")
const GREMLIN := preload("res://scenes/enemies/scrap_gremlin.tscn")
const CAN := preload("res://scenes/enemies/speedy_can.tscn")

var _main: GameManager
var _failures := 0
var _checks := 0


func _ready() -> void:
	SaveData.persist = false
	SaveData.clear_records()
	SaveData.upgrades = {}
	SaveData.scrap = 0
	SaveData.paints = ["sunny"]
	var group := OS.get_cmdline_user_args()[0]
	_main = MAIN.instantiate()
	add_child(_main)
	await _wait(1.5)
	await call("_test_" + group)
	print("%s: %d checks, %d failed" % [group, _checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# --- groups ---------------------------------------------------------------

func _test_movement() -> void:
	var level := await _quiet_level()
	var player := level.player
	for direction: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		player.position = Vector2(700, 370)
		_hold(direction)
		await _wait(0.3)
		_check(player.velocity.normalized().dot(direction.normalized()) > 0.99, "moves toward %s" % direction)
		_check(absf(player.velocity.length() - Player.MAX_SPEED) < 6.0, "same top speed toward %s (%.0f)" % [direction, player.velocity.length()])
		_hold(Vector2.ZERO)
		await _wait(0.3)
		_check(player.velocity.length() < 1.0, "stops after %s" % direction)
	for direction: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		player.position = Vector2(700, 370)
		_hold(direction)
		await _wait(3.5)
		_check(Arena.PLAYFIELD.has_point(player.position), "stays in the arena pushing %s" % direction)
	_hold(Vector2.ZERO)
	var crate: Obstacle = level.arena.get_node("Obstacles/CrateA")
	player.position = crate.position + Vector2(-110, 0)
	_hold(Vector2.RIGHT)
	await _wait(0.35)
	_check(player.position.distance_to(crate.position) > 45.0, "obstacles are solid")
	_hold(Vector2.ZERO)


func _test_bolts() -> void:
	var level := await _quiet_level()
	var arena := level.arena
	var reachable := _reachable_cells(arena)
	var bad := 0
	for i in 400:
		var point := arena.random_point([] as Array[Vector2], 0.0)
		if not arena.is_clear(point) or not reachable.has(Vector2i(point / 8.0)):
			bad += 1
	_check(bad == 0, "400 random bolt spots are inside and reachable (%d bad)" % bad)
	_check(reachable.has(Vector2i(level.hatch.position / 8.0)), "hatch is reachable")

	var label: Label = _main.get_node("UI/Hud/Bolts/Row/Count")
	for i in 3:
		level.spawner._spawn_bolt(level.player.position + Vector2(5, 0))
		await _wait(0.2)
		_check(level.bolts == i + 1, "bolt %d collected" % (i + 1))
		_check(label.text == "%d/25" % (i + 1), "HUD shows %s" % label.text)
	_check(level.streak == 3, "streak counts quick pickups")
	_check(level.score == 600, "streak multiplies points (%d)" % level.score)
	level.spawner._spawn_bolt(level.player.position + Vector2(5, 0))
	await _wait(0.2)
	var golden := false
	for bolt: Bolt in get_tree().get_nodes_in_group("bolts"):
		golden = golden or bolt.golden
	_check(golden, "a streak of four drops a golden bolt")
	await _wait(Level.STREAK_WINDOW + 0.2)
	_check(level.streak == 0, "streak expires")


func _test_shockwave() -> void:
	var level := await _quiet_level()
	level.player.position = Vector2(700, 370)
	await _tick()
	var near := _spawn(level, GREMLIN, Vector2(800, 370))
	var far := _spawn(level, GREMLIN, Vector2(700, 600))
	level.player.invincible = true
	await _wait(0.6)
	near.position = Vector2(800, 370)
	near.velocity = Vector2.ZERO
	far.position = Vector2(700, 370 + Shockwave.RADIUS + 60)
	await _press("shockwave")
	await _wait(0.25)
	_check(near.state == EnemyBase.State.BLASTED, "enemy in range is stunned")
	_check(far.state == EnemyBase.State.CHASING, "enemy out of range is not")
	await _wait(0.4)
	_check(near.position.x > 900.0, "enemy is thrown back (x=%.0f)" % near.position.x)
	_check(level.player.shockwave_charge() < 0.5, "cooldown is running")
	var waves := [0]
	level.player.shockwave_fired.connect(func(_at: Vector2) -> void: waves[0] += 1)
	await _press("shockwave")
	await _wait(0.5)
	_check(waves[0] == 0, "no second wave during cooldown")
	await _wait(1.1)
	_check(level.player.shockwave_charge() >= 1.0, "ready again after two seconds")
	_check(near.state == EnemyBase.State.CHASING, "enemy recovers")
	await _press("shockwave")
	await _wait(0.1)
	_check(waves[0] == 1, "fires again when ready")

	near.queue_free()
	far.queue_free()
	await _wait(2.2)
	var score := level.score
	level.player.position = Vector2(1080, 560)
	var can := _spawn(level, CAN, Vector2(1190, 560))
	await _wait(0.6)
	can.position = Vector2(1170, 560)
	await _press("shockwave")
	await _wait(1.2)
	_check(not is_instance_valid(can), "a can slammed into the fence is crushed")
	_check(level.score > score, "crushing scores points")


func _test_damage() -> void:
	var level := await _quiet_level()
	var player := level.player
	player.position = Vector2(700, 370)
	_spawn(level, GREMLIN, Vector2(735, 370))
	await _wait(0.75)
	_check(player.health == 2, "touching an enemy costs one health (%d)" % player.health)
	_check(player.is_invulnerable(), "invulnerable after a hit")
	_check(not player.take_hit(player.position + Vector2.RIGHT), "second hit ignored while invulnerable")
	_check(player.position.x < 695.0, "player is knocked back")
	get_tree().call_group("enemies", "queue_free")
	await _wait(1.05)
	_check(not player.is_invulnerable(), "vulnerable again after a second")
	player.take_hit(player.position + Vector2.RIGHT)
	await _wait(1.1)
	_check(player.health == 1 and level.running, "one health left, still running")
	player.take_hit(player.position + Vector2.RIGHT)
	await _wait(0.2)
	_check(player.health == 0 and not level.running, "run ends at zero health")
	await _wait(3.0)
	_check(_main.state == GameManager.State.RESULTS, "game over screen shown")
	var title: Label = _main.get_node("UI/ResultsScreen/Center/Panel/Rows/Title")
	_check(title.text in ResultsScreen.WRECKED_LINES, "defeat title: %s" % title.text)
	_main.get_node("UI/ResultsScreen/Center/Panel/Rows/Buttons/Again").pressed.emit()
	await _wait(1.8)
	_check(_main.state == GameManager.State.PLAYING and _main.level != level, "play again starts a new run")
	_check(_main.level.player.health == 3 and _main.level.bolts == 0 and _main.level.score == 0, "new run starts clean")
	_check(_main.level.time_left > 117.0, "clock is reset")
	_check(get_tree().get_node_count_in_group("enemies") == 0, "old enemies are gone")


func _test_difficulty() -> void:
	var previous := SpawnManager.difficulty_at(0.0)
	var monotonic := true
	for second in range(1, 121):
		var now := SpawnManager.difficulty_at(second)
		monotonic = monotonic and now.interval <= previous.interval and now.max_alive >= previous.max_alive and now.speed_bonus >= previous.speed_bonus
		monotonic = monotonic and previous.interval - now.interval < 0.25
		previous = now
	_check(monotonic, "difficulty only rises, without jumps")
	_check(SpawnManager.difficulty_at(39.0).can_share == 0.0 and SpawnManager.difficulty_at(45.0).can_share > 0.3, "cans arrive after 40 seconds")

	_main.start_game()
	await _wait(1.6)
	var level := _main.level
	level.player.invincible = true
	level.player.autopilot = Autopilot.new()
	var seen := {"early_cans": 0, "late_cans": 0, "outside": 0, "too_close": 0, "count": 0}
	level.spawner.enemy_spawned.connect(func(enemy: EnemyBase) -> void:
		seen.count += 1
		if enemy is SpeedyCan:
			seen["early_cans" if level.time_used() < 40.0 else "late_cans"] += 1
		seen.outside += int(not Arena.WALKABLE.has_point(enemy.position))
		seen.too_close += int(enemy.position.distance_to(level.player.position) < SpawnManager.ENEMY_SAFE_DISTANCE * 0.5))
	level.spawner.bolt_spawned.connect(func(bolt: Bolt) -> void: seen.outside += int(not level.arena.is_clear(bolt.position)))
	var escaped := 0
	var crowd := {20: 0, 100: 0}
	while level.running and level.time_used() < 100.0:
		# Hold the run open so late-game spawning is covered too.
		level.bolts = mini(level.bolts, 20)
		await get_tree().physics_frame
		var alive := get_tree().get_node_count_in_group("enemies")
		for moment: int in crowd:
			if level.time_used() < moment:
				crowd[moment] = maxi(crowd[moment], alive)
		for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
			escaped += int(not Arena.PLAYFIELD.has_point(enemy.position))
	_check(crowd[20] in [2, 3, 4] and crowd[100] >= 9, "the crowd grows (%d by 20 s, %d by 100 s, %d spawned)" % [crowd[20], crowd[100], seen.count])
	_check(seen.early_cans == 0 and seen.late_cans > 3, "can timing (%d early, %d late)" % [seen.early_cans, seen.late_cans])
	_check(seen.outside == 0, "nothing spawns outside or inside obstacles")
	_check(seen.too_close == 0, "nothing spawns on top of the player")
	_check(escaped == 0, "enemies never leave the arena")


func _test_flow() -> void:
	_check(_main.state == GameManager.State.MENU and _main.get_node("UI/MainMenu").visible, "menu shows at launch")
	_check(Audio._music_player.playing and Audio._music_player.stream == Audio._music["menu"], "menu music plays")
	_main.get_node("UI/MainMenu/Panel/Buttons/Play").pressed.emit()
	await _wait(1.8)
	_check(_main.state == GameManager.State.PLAYING and not _main.get_node("UI/MainMenu").visible, "play starts a run")
	_check(Audio._music_player.playing and Audio._music_player.stream == Audio._music["game"], "game music plays")
	await _press("pause")
	await _wait(0.1)
	_check(_main.state == GameManager.State.PAUSED and get_tree().paused, "escape pauses")
	var frozen := _main.level.time_left
	await _wait(1.0)
	_check(_main.level.time_left == frozen, "clock stands still while paused")
	await _press("pause")
	await _wait(0.5)
	_check(_main.state == GameManager.State.PLAYING and _main.level.time_left < frozen, "escape resumes")
	await _press("pause")
	var old := _main.level
	_main.get_node("UI/PauseMenu/Center/Panel/Rows/Restart").pressed.emit()
	await _wait(1.8)
	_check(_main.level != old and _main.state == GameManager.State.PLAYING and not get_tree().paused, "restart from pause")
	await _press("pause")
	_main.get_node("UI/PauseMenu/Center/Panel/Rows/Menu").pressed.emit()
	await _wait(1.2)
	_check(_main.state == GameManager.State.MENU and not get_tree().paused, "back to menu from pause")

	var level := await _quiet_level()
	level.time_left = 1.0
	await _wait(1.2)
	_check(level.time_left == 0.0 and not level.running, "run ends when time is up")
	await _wait(3.0)
	_check(_main.state == GameManager.State.RESULTS, "time-out shows results")
	_check("TIME" in (_main.get_node("UI/ResultsScreen/Center/Panel/Rows/Subtitle") as Label).text, "time-out is explained")


func _test_touch() -> void:
	var level := await _quiet_level()
	var player := level.player
	var touch: TouchControls = _main.get_node("UI/Hud/Touch")
	touch.enabled = true
	var fired := [0]
	player.shockwave_fired.connect(func(_at: Vector2) -> void: fired[0] += 1)
	player.position = Vector2(700, 370)
	var thumb := Vector2(200, 500)
	await _finger(0, thumb, true)
	await _drag(0, thumb + Vector2(150, 0))
	await _wait(0.3)
	_check(player.velocity.x > Player.MAX_SPEED - 6.0 and absf(player.velocity.y) < 1.0, "joystick moves right at top speed")
	await _finger(1, touch.wave_center, true)
	await _wait(0.1)
	_check(fired[0] == 1 and player.velocity.x > 1.0, "button fires while the other thumb steers")
	await _finger(1, touch.wave_center, false)
	_check(Input.is_action_pressed("move_right"), "lifting the button keeps the joystick held")
	await _finger(0, thumb, false)
	await _wait(0.4)
	_check(player.velocity.length() < 1.0, "lifting the thumb stops the robot")
	await _finger(0, thumb, true)
	await _drag(0, thumb + Vector2(0, -150))
	await _finger(2, touch.pause_center, true)
	await _wait(0.2)
	_check(_main.state == GameManager.State.PAUSED, "pause button pauses")
	_check(not Input.is_action_pressed("move_up"), "pausing lets go of the joystick")

	_main.apply_layout(Vector2(1558, 720))
	_check(touch.stick_home.x - TouchControls.STICK_RADIUS <= TouchControls.MARGIN, "landscape joystick hugs the left edge")
	_check(touch.wave_center.x + TouchControls.WAVE_RADIUS >= 1558 - TouchControls.MARGIN, "landscape button hugs the right edge")
	_main.apply_layout(Vector2(1280, 2770))
	var camera: Camera2D = _main.level.get_node("Camera")
	_check(camera.position.y == 1385.0 and (_main.get_node("UI/Hud") as Control).position == Vector2.ZERO, "portrait puts the game on top")
	_check(touch.stick_home.y - TouchControls.STICK_RADIUS * 2.0 > 720.0 and touch.wave_center.y - TouchControls.WAVE_RADIUS * 2.0 > 720.0, "portrait controls sit below the game")


func _test_stages() -> void:
	_check(SaveData.is_unlocked(0) and not SaveData.is_unlocked(1), "only the first level starts unlocked")
	_main.show_levels()
	_check(_main.get_node("UI/StageSelect").visible, "level select opens")
	_main.hide_levels()
	for stage in Stage.all():
		_main.stage = stage.index
		var level := await _quiet_level()
		_check(level.stage == stage, "%s loads" % stage.title)
		var reachable := _reachable_cells(level.arena)
		var bad := 0
		for i in 200:
			var point := level.arena.random_point([] as Array[Vector2], 0.0)
			bad += int(not reachable.has(Vector2i(point / 8.0)))
		_check(bad == 0, "%s: every bolt spot is reachable (%d bad)" % [stage.title, bad])
		_check(reachable.has(Vector2i(level.hatch.position / 8.0)), "%s: hatch is reachable" % stage.title)
		var clear := true
		for offset: Vector2 in [Vector2.ZERO, Vector2(150, 0), Vector2(225, 0), Vector2(-190, 40)]:
			clear = clear and level.arena.is_clear(Vector2(640, 370) + offset)
		_check(clear, "%s: opening bolts are clear of junk" % stage.title)
	SaveData.submit_result(100, true, 60.0, 0, 2)
	_check(SaveData.is_unlocked(1) and SaveData.next_stage() == 1, "winning unlocks the next level")
	_check(not SaveData.is_unlocked(Stage.ENDLESS_INDEX), "endless is still locked")
	SaveData.stars[2] = 1
	_check(SaveData.is_unlocked(Stage.ENDLESS_INDEX), "endless unlocks after level three")

	_main.stage = 1
	var oily := await _quiet_level()
	var puddle := oily.stage.oil[1]
	oily.player.position = Vector2(puddle.x - 30, puddle.y)
	_hold(Vector2.RIGHT)
	await _wait(0.15)
	_check(oily.player.velocity.length() < 120.0, "oil makes it hard to get going")
	_hold(Vector2.ZERO)
	_main.stage = 3
	var belted := await _quiet_level()
	belted.player.position = Vector2(400, 207)
	await _wait(0.5)
	_check(belted.player.position.x > 450.0, "belts carry the robot")


func _test_enemies() -> void:
	var level := await _quiet_level()
	level.player.position = Vector2(640, 370)
	var bandit := _spawn(level, preload("res://scenes/enemies/bolt_bandit.tscn"), Vector2(1000, 560)) as BoltBandit
	level.spawner._spawn_bolt(Vector2(1060, 560))
	await _wait(1.6)
	_check(bandit.loot == 1, "bandit steals a bolt")
	bandit.blast(Vector2(900, 560), 0.2)
	await _tick()
	await _tick()
	var golden := get_tree().get_nodes_in_group("bolts").filter(func(bolt: Bolt) -> bool: return bolt.golden).size()
	_check(bandit.loot == 0 and golden == 1, "a blast makes it drop gold")
	bandit.queue_free()

	var bomber := _spawn(level, preload("res://scenes/enemies/fuse_bomber.tscn"), Vector2(300, 370)) as FuseBomber
	var victim := _spawn(level, GREMLIN, Vector2(330, 420))
	await _wait(0.6)
	bomber.blast(bomber.position + Vector2(0, 1), 0.0)
	await _wait(1.5)
	_check(not is_instance_valid(bomber) and (not is_instance_valid(victim) or victim.state == EnemyBase.State.DEAD), "bomber takes its neighbour with it")
	_check(level.player.health == 3, "far away robot is unharmed")

	var before := level.player.health
	level.player.power_up(PowerUp.Kind.SHIELD)
	level.player.take_hit(Vector2.ZERO)
	_check(level.player.health == before and not level.player.shield, "shield absorbs one hit")
	level.player.power_up(PowerUp.Kind.FREEZE)
	var still := _spawn(level, GREMLIN, Vector2(900, 200))
	await _wait(1.0)
	_check(still.position.distance_to(Vector2(900, 200)) < 1.0, "freeze stops enemies")
	level.player.power_up(PowerUp.Kind.OVERDRIVE)
	var waves := [0]
	level.player.shockwave_fired.connect(func(_at: Vector2) -> void: waves[0] += 1)
	for i in 3:
		await _press("shockwave")
		await _wait(0.6)
	_check(waves[0] == 3, "overdrive fires quickly (%d)" % waves[0])

	_main.stage = 2
	var yard := await _quiet_level()
	yard.player.position = Vector2(640, 370)
	var barrel: ExplosiveBarrel = yard.arena.obstacles()[0]
	barrel.wobble()
	await _wait(1.2)
	_check(barrel.gone, "bumped barrel explodes")
	await _wait(ExplosiveBarrel.RESPAWN_SECONDS + 0.5)
	_check(not barrel.gone and barrel.avoid_radius > 0.0, "a new barrel arrives")
	yard.player.position = barrel.position + Vector2(70, 0)
	barrel.ignite(0.1)
	await _wait(0.3)
	_check(yard.player.health == 2, "explosions hurt the robot too")


func _test_boss() -> void:
	_main.stage = 5
	var level := await _quiet_level()
	var boss := level.boss
	level.player.invincible = true
	_check(boss != null and not level.hatch.is_open, "the king is home")
	await _wait(0.6)
	boss.blast(level.player.position, 1.0)
	_check(boss.health == KingCrusher.MAX_HEALTH, "wide awake he shrugs off the shockwave")
	var seen := {}
	for i in 1500:
		await get_tree().physics_frame
		seen[boss.act] = true
		if boss.act == KingCrusher.Act.DIZZY:
			break
	_check(boss.act == KingCrusher.Act.DIZZY and seen.has(KingCrusher.Act.CHARGE), "charging into junk makes him dizzy")
	boss._hurt_pause = 0.0
	var health := boss.health
	boss.blast(level.player.position, 1.0)
	_check(boss.health == health - 1, "dizzy, he can be hurt")
	level.explode(boss.position + Vector2(400, 0))
	_check(boss.health == health - 1, "distant explosions miss him")
	while boss.health > 0:
		boss._hurt_pause = 0.0
		boss.caught_in_explosion(boss.position)
	await _wait(1.0)
	_check(level.hatch.is_open and level.running, "beating him opens the hatch")
	level.player.position = level.hatch.position
	await _wait(4.0)
	_check(_main.state == GameManager.State.RESULTS and SaveData.stars[5] == 3, "victory with three stars")
	_check((_main.get_node("UI/ResultsScreen/Center/Panel/Rows/Buttons/Next") as Button).visible and SaveData.is_unlocked(6), "beating the king opens the foundry")


func _test_endless() -> void:
	_main.stage = Stage.ENDLESS_INDEX
	var level := await _quiet_level()
	level.bolts = 9
	level.spawner._spawn_bolt(level.player.position + Vector2(5, 0))
	await _wait(0.4)
	_check(_main.state == GameManager.State.PERK and get_tree().paused, "ten bolts offer an upgrade")
	_main._on_perk_chosen("radius")
	_check(_main.state == GameManager.State.PLAYING and level.player.wave_radius > Shockwave.RADIUS, "the upgrade applies")
	for perk in Perks.ALL:
		Perks.apply(perk.id, level.player)
	_check(level.player.shield and level.player.aftershock and level.player.cooldown_seconds < Player.SHOCKWAVE_COOLDOWN, "upgrades stack")
	level.player.shield = false
	level.player.shield_regrows = false
	level.bolts = 60
	await _wait(0.5)
	_check(level.running and not level.hatch.is_open, "there is no way out")
	for i in 3:
		level.player.take_hit(Vector2.ZERO)
		await _wait(1.1)
	await _wait(3.0)
	_check(_main.state == GameManager.State.RESULTS and SaveData.stars[Stage.ENDLESS_INDEX] == 0, "wrecked robots end the storm")


func _test_foundry() -> void:
	_main.stage = 6
	var level := await _quiet_level()
	var player := level.player
	var pool := level.stage.lava[0]
	var center := Vector2(pool.x, pool.y)
	player.position = center + Vector2(pool.z - 14.0, 0)
	await _wait(0.4)
	_check(player.health == 2 and player.position.distance_to(center) > pool.z, "molten metal burns and throws the robot out")
	await _wait(1.0)
	player.position = center + Vector2(-pool.z - 8.0, 0)
	_hold(Vector2.RIGHT)
	await _press("dash")
	_hold(Vector2.ZERO)
	await _wait(0.4)
	_check(player.health == 2 and player.position.x > center.x + pool.z * 0.8, "a dash crosses it unharmed")
	_check(player.dash_charge() < 1.0, "dash has to recharge")
	var victim := _spawn(level, GREMLIN, center + Vector2(pool.z + 60.0, 0))
	await _wait(0.6)
	victim.position = center + Vector2(pool.z + 40.0, 0)
	victim.blast(victim.position + Vector2(40, 0), 0.9)
	await _wait(0.4)
	_check(not is_instance_valid(victim) or victim.state == EnemyBase.State.DEAD, "monsters melt")
	var walker := _spawn(level, GREMLIN, center + Vector2(-pool.z - 60.0, 0))
	player.invincible = true
	player.position = center + Vector2(pool.z + 60.0, 0)
	await _wait(3.5)
	_check(is_instance_valid(walker) and walker.state != EnemyBase.State.DEAD, "but they walk around it")
	if is_instance_valid(walker):
		walker.queue_free()

	var shots := [0]
	var spitter := _spawn(level, preload("res://scenes/enemies/nut_spitter.tscn"), Vector2(700, 380)) as NutSpitter
	spitter.spat.connect(func(_from: Vector2, _direction: Vector2) -> void: shots[0] += 1)
	player.position = Vector2(960, 400)
	for i in 600:
		await get_tree().physics_frame
		if shots[0] > 0:
			break
	_check(shots[0] == 1, "spitter spits")
	var shot := get_tree().get_first_node_in_group("shots") as NutShot
	spitter.position = Vector2(700, 380)
	shot.position = Vector2(890, 392)
	shot.send_back(player.position)
	await _wait(0.6)
	_check(not is_instance_valid(spitter) or spitter.state == EnemyBase.State.DEAD, "a returned nut takes out the spitter")

	_main.stage = 7
	level = await _quiet_level()
	level.player.position = level.stage.warps[0][0]
	await _wait(0.2)
	_check(level.player.position.distance_to(level.stage.warps[0][1]) < 5.0, "pads warp once and hold still")

	_main.stage = 8
	level = await _quiet_level()
	var turret := level.arena.lasers[0]
	turret._time = LaserTurret.OFF_SECONDS + 0.1
	turret._angle = 0.0
	level.player.position = turret.position + Vector2(130, 6)
	await _wait(0.2)
	_check(level.player.health == 2, "lasers hurt")
	turret._time = 0.0
	level.player._invulnerable = 0.0
	turret._angle = 0.0
	level.player.position = turret.position + Vector2(130, 6)
	await _wait(0.3)
	_check(level.player.health == 2, "but not while they rest")

	_main.stage = 9
	level = await _quiet_level()
	level.player.invincible = true
	var baron := level.boss as BaronGrab
	await _wait(1.2)
	baron.blast(level.player.position, 1.0)
	_check(baron.health == BaronGrab.MAX_HEALTH and not baron.can_be_struck(), "the baron is out of reach on his cable")
	for i in 2000:
		await get_tree().physics_frame
		if baron.act == BaronGrab.Act.STUCK:
			break
	_check(baron.act == BaronGrab.Act.STUCK and baron.position.distance_to(level.player.position) < 60.0, "he lands on the robot's spot")
	baron.blast(level.player.position, 1.0)
	_check(baron.health == BaronGrab.MAX_HEALTH - 1, "stuck, he can be hurt")
	while baron.health > 0:
		baron.act = BaronGrab.Act.STUCK
		baron._hurt_pause = 0.0
		baron.caught_in_explosion(baron.position)
	await _wait(0.5)
	_check(level.hatch.is_open, "beating him opens the hatch")


func _test_workshop() -> void:
	_main.show_workshop()
	_check(_main.get_node("UI/WorkshopScreen").visible, "workshop opens")
	_check(not Workshop.buy_upgrade(Workshop.UPGRADES[0]), "no scrap, no deal")
	SaveData.scrap = 1000
	_check(Workshop.buy_upgrade(Workshop.UPGRADES[0]) and SaveData.scrap == 960, "upgrade costs scrap")
	for i in 5:
		Workshop.buy_upgrade(Workshop.UPGRADES[0])
	_check(SaveData.upgrade_level("magnet") == 3, "upgrades stop at their maximum")
	SaveData.scrap = 500
	Workshop.buy_upgrade(Workshop.UPGRADES[4])
	_check(Workshop.use_paint(Workshop.PAINTS[2]) and SaveData.paint == "mint", "paint goes on")
	var left := SaveData.scrap
	Workshop.use_paint(Workshop.PAINTS[0])
	Workshop.use_paint(Workshop.PAINTS[2])
	_check(SaveData.scrap == left, "owned paint is free")
	_main.hide_workshop()
	var level := await _quiet_level()
	_check(level.player.magnet_range > Bolt.MAGNET_RANGE * 1.7 and level.player.ram, "upgrades are fitted in the next run")
	level.player.position = Vector2(700, 370)
	var gremlin := _spawn(level, GREMLIN, Vector2(800, 370))
	level.player.invincible = true
	await _wait(0.6)
	gremlin.position = Vector2(790, 370)
	_hold(Vector2.RIGHT)
	await _press("dash")
	await _wait(0.15)
	_hold(Vector2.ZERO)
	_check(gremlin.state == EnemyBase.State.BLASTED, "ram plate knocks monsters away")
	level.spawner._spawn_bolt(level.player.position + Vector2(5, 0))
	await _wait(0.2)
	var before := SaveData.scrap
	level.time_left = 0.1
	await _wait(3.0)
	_check(SaveData.scrap == before + 1, "collected bolts are banked, even in defeat")


func _finger(index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = get_viewport().get_final_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _drag(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = get_viewport().get_final_transform() * at
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _test_victory() -> void:
	var level := await _quiet_level()
	level.player.position = level.hatch.position
	await _wait(0.5)
	_check(level.running, "closed hatch does nothing")
	level.player.position = Vector2(700, 370)
	level.bolts = 24
	level.spawner._spawn_bolt(level.player.position + Vector2(5, 0))
	await _wait(0.8)
	_check(level.hatch.is_open, "hatch opens at 25 bolts")
	_check(level.running, "still have to reach it")
	level.player.autopilot = Autopilot.new()
	await _wait(3.0)
	_check(not level.running, "reaching the hatch ends the run")
	await _wait(3.0)
	_check(_main.state == GameManager.State.RESULTS, "victory screen shown")
	var rows := "UI/ResultsScreen/Center/Panel/Rows/"
	_check((_main.get_node(rows + "Title") as Label).text in ResultsScreen.WON_LINES, "victory title")
	_check((_main.get_node(rows + "Stats/ScoreValue") as Label).text == str(level.score), "final score shown")
	_check(SaveData.best_time > 0.0 and SaveData.best_score == level.score, "records updated")
	_main.get_node(rows + "Buttons/Menu").pressed.emit()
	await _wait(1.2)
	_check(_main.state == GameManager.State.MENU, "back to menu")

	level = await _quiet_level()
	level.player.position = level.hatch.position
	level.bolts = 24
	level.spawner._spawn_bolt(level.player.position + Vector2(5, 0))
	await _wait(1.5)
	_check(not level.running, "also works when already standing on the hatch")


# --- helpers --------------------------------------------------------------

## A running level with spawning switched off.
func _quiet_level() -> Level:
	_main.start_game()
	await _wait(1.7)
	var level := _main.level
	level.spawner.set_physics_process(false)
	get_tree().call_group("bolts", "queue_free")
	await _tick()
	return level


func _spawn(level: Level, scene: PackedScene, at: Vector2) -> EnemyBase:
	var enemy: EnemyBase = scene.instantiate()
	enemy.position = at
	enemy.setup(level.player, level.arena.obstacles(), 1.0)
	level.get_node("Entities").add_child(enemy)
	level._on_enemy_spawned(enemy)
	return enemy


## Flood fill of everywhere the robot's body fits, on an 8 px grid.
func _reachable_cells(arena: Arena) -> Dictionary[Vector2i, bool]:
	var shape := CircleShape2D.new()
	shape.radius = Player.BODY_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var space := arena.get_world_2d().direct_space_state
	var seen: Dictionary[Vector2i, bool] = {}
	var open: Array[Vector2i] = [Vector2i(700 / 8, 370 / 8)]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		if seen.has(cell):
			continue
		query.transform = Transform2D(0.0, Vector2(cell) * 8.0 + Vector2(4, 4))
		if not space.intersect_shape(query, 1).is_empty():
			continue
		seen[cell] = true
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			open.append(cell + step)
	return seen


func _hold(direction: Vector2) -> void:
	for pair: Array in [["move_left", direction.x < 0], ["move_right", direction.x > 0], ["move_up", direction.y < 0], ["move_down", direction.y > 0]]:
		if pair[1]:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await _tick()


func _tick() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		print("  FAIL  ", what)
	else:
		print("  ok    ", what)
