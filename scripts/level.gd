class_name Level
extends Node2D
## One run of the game: rules, score, timer and the feedback tied to events.
## A fresh Level is created for every attempt, so restarting can't leave stale state.

signal bolts_changed(count: int)
signal score_changed(score: int)
signal streak_changed(streak: int)
signal health_changed(health: int)
signal hatch_opened
signal hint_changed(hint: StringName)
signal finished(result: Dictionary)
## Endless mode: time to choose an upgrade.
signal perk_ready
signal boss_arrived(boss: Boss)
signal boss_health_changed(health: int)

const BOLT_TARGET := 25
const TIME_LIMIT := 120.0
const FINAL_COUNTDOWN := 15
const BOLT_POINTS := 100
const GOLD_POINTS := 300
const STREAK_WINDOW := 2.6
const STREAK_MAX_MULTIPLIER := 5
## Every this many bolts in one streak, a golden bolt drops.
const STREAK_BONUS_EVERY := 4
const TIME_BONUS_PER_SECOND := 20
const HEALTH_BONUS := 250
const INTRO_SECONDS := 0.55
const SHOCKWAVE_HINT_DISTANCE := 190.0
const PERK_EVERY := 10
const EXPLOSION_RADIUS := 150.0
## Within this share of the radius it is deadly for enemies, and hurts the robot.
const EXPLOSION_CORE := 0.7
const CRUSH_COMBO_SECONDS := 0.7
const CRUSH_COMBO_BONUS := 100
const AFTERSHOCK_DELAY := 0.45
## An escape with this many batteries earns a star.
const STAR_HEALTH := 2
const GOLD_SCRAP := 3

const SHOCKWAVE_SCENE := preload("res://scenes/effects/shockwave.tscn")

var score := 0
var bolts := 0
var streak := 0
var time_left := TIME_LIMIT
var running := false
## Set before the level enters the tree.
var stage: Stage = Stage.at(0)
var bolt_target := BOLT_TARGET
var boss: Boss = null
## Banked for the workshop when the run ends.
var scrap := 0

var _attract := false
var _streak_timer := 0.0
var _hitstop_id := 0
var _hint := &""
var _has_moved := false
var _has_blasted := false
var _survived := 0.0
var _crush_combo := 0
var _last_crush := -10.0
var _clock := 0.0

@onready var arena: Arena = $Arena
@onready var player: Player = $Entities/Player
@onready var hatch: ExitHatch = $Hatch
@onready var spawner: SpawnManager = $SpawnManager
@onready var _bolts: Node2D = $Bolts
@onready var _entities: Node2D = $Entities
@onready var _effects: Node2D = $Effects
@onready var _camera: ScreenShake = $Camera
@onready var _hatch_arrow: Node2D = $HatchArrow


func _ready() -> void:
	_apply_stage()
	_hatch_arrow.visible = false
	player.shockwave_fired.connect(_on_shockwave_fired)
	player.shockwave_recharged.connect(_on_shockwave_recharged)
	player.health_changed.connect(health_changed.emit)
	player.hurt.connect(_on_player_hurt)
	player.died.connect(_lose.bind("wrecked"))
	hatch.entered.connect(_win)
	spawner.bolt_spawned.connect(func(bolt: Bolt) -> void: bolt.collected.connect(_on_bolt_collected))
	spawner.enemy_spawned.connect(_on_enemy_spawned)
	spawner.enemy_announced.connect(_on_enemy_announced)
	spawner.power_up_spawned.connect(func(power_up: PowerUp) -> void: power_up.taken.connect(_on_power_up_taken))
	player.shield_broken.connect(_on_shield_broken)


func _apply_stage() -> void:
	bolt_target = stage.bolt_target
	time_left = stage.time_limit
	spawner.stage = stage
	arena.build(stage)
	player.arena = arena
	for turret in arena.lasers:
		turret.player = player
	arena.warps.warped.connect(_on_warped)
	player.dashed.connect(_on_dashed)
	hatch.position = stage.hatch
	hatch.visible = not stage.endless
	for barrel: Node in arena.obstacles():
		if barrel is ExplosiveBarrel:
			(barrel as ExplosiveBarrel).exploded.connect(explode)
	if stage.mood != Color.WHITE:
		var tint := CanvasModulate.new()
		tint.color = stage.mood
		add_child(tint)
	if stage.dark:
		player.add_child(_make_light(Color(1.0, 0.93, 0.8), 1.5, 3.6))
		hatch.add_child(_make_light(Color(1.0, 0.6, 0.5), 0.8, 1.3))


func _make_light(color: Color, energy: float, size: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = Fx.GLOW
	light.color = color
	light.energy = energy
	light.texture_scale = size
	return light


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## In attract mode a bot plays forever behind the main menu.
func start(attract := false) -> void:
	_attract = attract
	spawner.attract_mode = attract
	if attract:
		player.autopilot = Autopilot.new()
		player.invincible = true
	else:
		Workshop.fit(player)
	await _drop_in_player()
	player.controllable = true
	running = true
	spawner.begin(arena, player, _entities, _bolts)
	if stage.boss:
		_bring_in_boss()
	if not attract:
		_set_hint(&"move")


func time_used() -> float:
	return _survived if stage.endless else stage.time_limit - time_left


func streak_fraction() -> float:
	return _streak_timer / STREAK_WINDOW


func _physics_process(delta: float) -> void:
	if not running:
		return
	_clock += delta
	if _streak_timer > 0.0:
		_streak_timer -= delta
		if _streak_timer <= 0.0:
			_set_streak(0)
	if _attract:
		return
	_tick_clock(delta)
	_update_hints()


func _process(_delta: float) -> void:
	if not _hatch_arrow.visible:
		return
	var offset := hatch.position - player.position
	_hatch_arrow.position = player.position + Vector2(0, -10) + offset.normalized() * (66.0 + sin(Time.get_ticks_msec() * 0.01) * 6.0)
	_hatch_arrow.rotation = offset.angle()
	_hatch_arrow.modulate.a = clampf((offset.length() - 110.0) / 60.0, 0.0, 1.0)


func _tick_clock(delta: float) -> void:
	if stage.endless:
		_survived += delta
		return
	var before := ceili(time_left)
	time_left = maxf(time_left - delta, 0.0)
	var now := ceili(time_left)
	if now != before and now <= FINAL_COUNTDOWN and now > 0:
		Audio.play("time_tick", 1.0 if now % 2 == 0 else 1.25)
		if now == FINAL_COUNTDOWN:
			Audio.set_music_urgency(1.12)
	if time_left == 0.0:
		player.controllable = false
		_lose("time")


## Key prompts appear only until the player has used the control once.
func _update_hints() -> void:
	if not _has_moved and player.velocity.length() > 150.0:
		_has_moved = true
		_set_hint(&"")
	if _has_blasted or not _has_moved or _hint == &"shockwave":
		return
	for enemy: Node2D in get_tree().get_nodes_in_group("enemies"):
		if enemy != boss and enemy.position.distance_to(player.position) < SHOCKWAVE_HINT_DISTANCE:
			_set_hint(&"shockwave")
			return


func _set_hint(hint: StringName) -> void:
	_hint = hint
	hint_changed.emit(hint)


func _drop_in_player() -> void:
	var visual := player.visual
	var landing := visual.position
	visual.position = landing + Vector2.UP * 460.0
	var tween := create_tween()
	tween.tween_property(visual, "position", landing, INTRO_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tween.finished
	visual.squash(9.0)
	Fx.burst(_effects, player.position + Vector2(0, 14), Fx.DUST, 12, 200.0, Fx.PUFF, 0.7)
	if not _attract:
		_camera.shake(0.45)
		_play("enemy_crush", 0.8)


func _on_bolt_collected(bolt: Bolt) -> void:
	_set_streak(streak + 1)
	_streak_timer = STREAK_WINDOW
	bolts += 1
	scrap += GOLD_SCRAP if bolt.golden else 1
	var points := GOLD_POINTS if bolt.golden else BOLT_POINTS * mini(streak, STREAK_MAX_MULTIPLIER)
	_add_score(points)
	bolts_changed.emit(bolts)

	var color := Fx.GOLD if bolt.golden else Fx.CYAN
	Fx.burst(_effects, bolt.position, color, 9 + mini(streak, 6) * 2, 260.0)
	Fx.flash(_effects, bolt.position, color, 1.1)
	if not _attract:
		Fx.floating_text(_effects, bolt.position + Vector2(0, -34), "+%d" % points, Fx.GOLD if streak > 1 else Color.WHITE, 24 + mini(streak, 6) * 2)
	player.visual.squash(-3.2)
	# Each bolt in a streak rings a semitone or two higher.
	_play("bolt_collect", pow(2.0, mini(streak - 1, 8) * 1.5 / 12.0))

	if _attract:
		return
	if stage.endless and bolts % PERK_EVERY == 0:
		perk_ready.emit.call_deferred()
	if bolts >= bolt_target and not hatch.is_open and not stage.boss and not stage.endless:
		_open_hatch()
	elif streak % STREAK_BONUS_EVERY == 0 and not hatch.is_open:
		# Pickups arrive from a physics callback, where adding new areas is not allowed.
		spawner.spawn_bonus_bolt.call_deferred()
		_play("combo_bonus")
		Fx.floating_text(_effects, player.position + Vector2(0, -84), "BONUS BOLT!", Fx.GOLD, 34)


func _open_hatch() -> void:
	spawner.stop_bolts()
	hatch.open()
	_hatch_arrow.visible = true
	_camera.shake(0.4)
	_play("exit_open")
	Fx.flash(_effects, hatch.position, Fx.GREEN, 5.0, 0.6)
	Fx.burst(_effects, hatch.position, Fx.GREEN, 24, 340.0, Fx.SPARK, 0.9, 0.7)
	hatch_opened.emit()


func _on_shockwave_fired(at: Vector2) -> void:
	_has_blasted = true
	if _hint == &"shockwave":
		_set_hint(&"")
	_release_wave(at)
	if player.aftershock:
		await get_tree().create_timer(AFTERSHOCK_DELAY, false).timeout
		if running:
			_release_wave(player.position)


func _release_wave(at: Vector2) -> void:
	var wave: Shockwave = SHOCKWAVE_SCENE.instantiate()
	wave.position = at
	wave.radius = player.wave_radius
	wave.enemy_struck.connect(_on_enemy_struck)
	_effects.add_child(wave)
	Fx.flash(_effects, at, Fx.CYAN, 2.6, 0.22)
	Fx.burst(_effects, at, Fx.CYAN, 16, 420.0, Fx.SPARK, 0.7, 0.4)
	_play("shockwave")
	if not _attract:
		_camera.shake(0.42)
		_camera.punch(0.022)


func _on_shockwave_recharged() -> void:
	if not _attract:
		_play("wave_ready")


func _on_enemy_struck(enemy: EnemyBase) -> void:
	_play("enemy_hit")
	Fx.burst(_effects, enemy.position, Color.WHITE, 5, 200.0)
	if not _attract:
		_hitstop(0.045)


func _on_enemy_announced(at: Vector2) -> void:
	var marker: Node2D = $SpawnMarker.duplicate()
	marker.position = at
	marker.visible = true
	marker.scale = Vector2.ZERO
	_effects.add_child(marker)
	var tween := marker.create_tween()
	tween.tween_property(marker, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(marker, "scale", Vector2.ONE * 0.8, 0.2)
	tween.tween_property(marker, "scale", Vector2.ONE * 1.1, 0.2)
	tween.tween_property(marker, "scale", Vector2.ZERO, SpawnManager.ANNOUNCE_SECONDS - 0.58)
	tween.tween_callback(marker.queue_free)


func _on_enemy_spawned(enemy: EnemyBase) -> void:
	enemy.crushed.connect(_on_enemy_crushed)
	enemy.bonked.connect(_on_enemy_bonked)
	enemy.melted.connect(_on_enemy_melted)
	if enemy is BoltBandit:
		var bandit := enemy as BoltBandit
		bandit.stole.connect(_on_bolt_stolen)
		bandit.dropped.connect(func(at: Vector2) -> void: spawner.drop_gold.call_deferred(at))
	elif enemy is NutSpitter:
		(enemy as NutSpitter).spat.connect(_on_nut_spat)
	elif enemy is FuseBomber:
		(enemy as FuseBomber).exploded.connect(explode)
	if stage.dark:
		var eyes := Sprite2D.new()
		eyes.texture = Fx.GLOW
		eyes.material = Fx.additive()
		eyes.modulate = Color(Fx.RED, 0.75)
		eyes.scale = Vector2(0.3, 0.2)
		eyes.position = Vector2(0, -18)
		enemy.add_child(eyes)
	Fx.burst(_effects, enemy.position, Fx.DUST, 8, 150.0, Fx.PUFF, 0.7)
	_play("enemy_spawn")


func _on_enemy_bonked(at: Vector2) -> void:
	Fx.burst(_effects, at, Fx.GOLD, 7, 240.0)
	_play("enemy_hit", 0.75)


func _on_enemy_crushed(enemy: EnemyBase) -> void:
	Fx.debris(_effects, enemy.position)
	_play("enemy_crush")
	if _attract:
		return
	_crush_combo = _crush_combo + 1 if _clock - _last_crush < CRUSH_COMBO_SECONDS else 1
	_last_crush = _clock
	var points := enemy.crush_score + (_crush_combo - 1) * CRUSH_COMBO_BONUS
	_add_score(points)
	var words := "CRUNCH!" if _crush_combo == 1 else "CRUNCH x%d!" % _crush_combo
	Fx.floating_text(_effects, enemy.position + Vector2(0, -30), "%s +%d" % [words, points], Color("ffb0b8") if _crush_combo == 1 else Fx.GOLD, 24 + mini(_crush_combo - 1, 5) * 4)
	_camera.shake(0.3)


## Blows up everything near this point, friend or foe.
func explode(at: Vector2) -> void:
	Fx.explosion(_effects, at, EXPLOSION_RADIUS)
	_play("explosion")
	if not _attract:
		_camera.shake(0.7)
		_camera.punch(0.03)
	if not running:
		return
	for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		if enemy.state == EnemyBase.State.DEAD:
			continue
		var distance := enemy.global_position.distance_to(at) - enemy.body_radius
		if distance < EXPLOSION_RADIUS * EXPLOSION_CORE:
			enemy.caught_in_explosion(at)
		elif distance < EXPLOSION_RADIUS * 1.3:
			enemy.blast(at, 0.9)
	for barrel: ExplosiveBarrel in get_tree().get_nodes_in_group("explosives"):
		if barrel.global_position.distance_to(at) < EXPLOSION_RADIUS * 1.15:
			barrel.ignite(ExplosiveBarrel.CHAIN_FUSE)
	if player.global_position.distance_to(at) < EXPLOSION_RADIUS * EXPLOSION_CORE:
		player.take_hit(at)


func _bring_in_boss() -> void:
	boss = spawner.spawn_boss()
	boss_arrived.emit(boss)
	boss.health_changed.connect(_on_boss_hurt)
	if boss is BaronGrab:
		(boss as BaronGrab).landed.connect(_on_baron_landed)
	boss.roared.connect(_play.bind("boss_roar"))
	boss.shrugged_off.connect(func(at: Vector2) -> void:
		_play("enemy_hit", 0.5)
		if not _attract:
			Fx.floating_text(_effects, at + Vector2(0, -90), "CLANG!", Color("cfc6dd"), 28))
	boss.rammed.connect(func(at: Vector2) -> void:
		_play("enemy_crush", 0.6)
		Fx.debris(_effects, at)
		if not _attract:
			_camera.shake(0.8)
			Fx.floating_text(_effects, boss.position + Vector2(0, -90), boss.weak_text, Fx.CYAN, 32))


func _on_boss_hurt(health: int) -> void:
	boss_health_changed.emit(health)
	_play("enemy_crush", 0.8)
	Fx.burst(_effects, boss.position, Fx.GOLD, 16, 380.0, Fx.NUT, 0.5, 0.7)
	if _attract:
		return
	_add_score(300)
	_camera.shake(0.6)
	_hitstop(0.1)
	if health > 0:
		return
	for delay: float in [0.0, 0.18, 0.4]:
		var at := boss.position + Vector2.RIGHT.rotated(randf() * TAU) * 40.0
		get_tree().create_timer(delay, false).timeout.connect(func() -> void:
			Fx.explosion(_effects, at, EXPLOSION_RADIUS)
			_play("explosion", randf_range(0.8, 1.1)))
	for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		if enemy != boss:
			enemy.caught_in_explosion.call_deferred(enemy.position)
	_open_hatch.call_deferred()


## The floor shakes: minions underneath are flattened and barrels are lit.
func _on_baron_landed(at: Vector2) -> void:
	_play("enemy_crush", 0.5)
	Fx.burst(_effects, at + Vector2(0, 20), Fx.DUST, 22, 420.0, Fx.PUFF, 1.1, 0.6)
	_camera.shake(0.75)
	for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		if enemy != boss and enemy.position.distance_to(at) < BaronGrab.IMPACT_RADIUS:
			enemy.caught_in_explosion(at)
	for obstacle in arena.obstacles():
		if obstacle.position.distance_to(at) < BaronGrab.IMPACT_RADIUS + obstacle.avoid_radius:
			obstacle.wobble()


func _on_nut_spat(from: Vector2, direction: Vector2) -> void:
	var shot := NutShot.new()
	shot.position = from
	shot.velocity = direction * NutShot.SPEED
	shot.target = player
	shot.obstacles = arena.obstacles()
	_entities.add_child(shot)
	_play("spit")


func _on_enemy_melted(at: Vector2) -> void:
	_play("sizzle")
	Fx.burst(_effects, at, Color("ff8a1f"), 16, 260.0, Fx.PUFF, 0.9, 0.7)
	Fx.flash(_effects, at, Color("ffb04a"), 2.4, 0.4)


func _on_warped(from: Vector2, to: Vector2) -> void:
	_play("warp")
	for at: Vector2 in [from, to]:
		Fx.flash(_effects, at, Color("d6a8ff"), 2.2, 0.3)
		Fx.burst(_effects, at, Color("d6a8ff"), 12, 260.0)


func _on_dashed(from: Vector2, direction: Vector2) -> void:
	_play("dash")
	Fx.burst(_effects, from + Vector2(0, 12), Fx.DUST, 9, 190.0, Fx.PUFF, 0.8, 0.45)
	for i in 4:
		Fx.flash(_effects, from + direction * i * 38.0, Fx.CYAN, 0.9, 0.16 + i * 0.05)


func _on_bolt_stolen(at: Vector2) -> void:
	_play("steal")
	if not _attract:
		Fx.floating_text(_effects, at + Vector2(0, -40), "YOINK!", Color("c9a6ff"), 26)


func _on_power_up_taken(power_up: PowerUp) -> void:
	player.power_up(power_up.kind)
	_play("power_up")
	var color := PowerUp.COLORS[power_up.kind]
	Fx.burst(_effects, power_up.position, color, 18, 320.0)
	Fx.flash(_effects, power_up.position, color, 2.4, 0.3)
	Fx.floating_text(_effects, power_up.position + Vector2(0, -50), PowerUp.NAMES[power_up.kind], color, 34)


func _on_shield_broken() -> void:
	_play("wave_ready", 0.5)
	_play("enemy_hit", 1.4)
	Fx.burst(_effects, player.position, Fx.GREEN, 20, 360.0)
	_camera.shake(0.35)


func _on_player_hurt() -> void:
	_set_streak(0)
	_streak_timer = 0.0
	_play("player_hurt")
	Fx.flash(_effects, player.position, Fx.RED, 2.4, 0.3)
	Fx.burst(_effects, player.position, Fx.GOLD, 12, 320.0, Fx.NUT, 0.3, 0.6)
	_camera.shake(0.75)
	_hitstop(0.09)


func _win() -> void:
	if not running:
		return
	_stop_run()
	var seconds_left := int(time_left)
	_add_score(seconds_left * TIME_BONUS_PER_SECOND + player.health * HEALTH_BONUS)
	_freeze_enemies(EnemyVisual.Mood.STUNNED)
	_play("victory")
	Fx.floating_text(_effects, hatch.position + Vector2(-20, -120), "FREEDOM!", Fx.GREEN, 46)
	Fx.confetti(_effects, hatch.position)
	var visual := player.visual
	visual.set_process(false)
	visual.modulate.a = 1.0
	player.set_process(false)
	var tween := create_tween()
	tween.tween_property(player, "position", hatch.position, 0.18)
	tween.tween_property(visual, "position:y", visual.position.y - 84.0, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(visual, "rotation", TAU, 0.6)
	tween.tween_property(visual, "position:y", visual.position.y + 12.0, 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(visual, "scale", Vector2.ZERO, 0.26).set_ease(Tween.EASE_IN)
	tween.tween_callback(Fx.confetti.bind(_effects, hatch.position, 40))
	tween.tween_interval(0.75)
	tween.tween_callback(_finish.bind(true, "escaped"))


func _lose(reason: String) -> void:
	if not running:
		return
	_stop_run()
	_freeze_enemies(EnemyVisual.Mood.DANCE)
	player.visual.velocity = Vector2.ZERO
	player.visual.break_apart()
	_play("defeat")
	Fx.debris(_effects, player.position)
	Fx.floating_text(_effects, player.position + Vector2(0, -90), "TIME'S UP!" if reason == "time" else "KERPLUNK!", Fx.RED, 46)
	_camera.shake(0.8)
	var tween := create_tween()
	tween.tween_interval(1.9)
	tween.tween_callback(_finish.bind(false, reason))


func _stop_run() -> void:
	running = false
	player.controllable = false
	player.set_physics_process(false)
	spawner.set_physics_process(false)
	_hatch_arrow.visible = false
	_set_hint(&"")
	Audio.set_music_urgency(1.0)
	Audio.duck_music(true)


func _finish(victory: bool, reason: String) -> void:
	finished.emit({"victory": victory, "reason": reason, "time": time_used(), "score": score, "bolts": bolts,
			"stage": stage.index, "scrap": scrap, "stars": _count_stars() if victory else 0})


## One for escaping, one for staying in good shape, one for being quick.
func _count_stars() -> int:
	return 1 + int(player.health >= STAR_HEALTH) + int(time_used() <= stage.par_time)


func _freeze_enemies(mood: EnemyVisual.Mood) -> void:
	for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
		enemy.visual.velocity = Vector2.ZERO
		enemy.visual.mood = mood


func _set_streak(value: int) -> void:
	if value != streak:
		streak = value
		streak_changed.emit(streak)


func _add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


## The menu background plays silently.
func _play(sound: String, pitch := 1.0) -> void:
	if not _attract:
		Audio.play(sound, pitch)


## Freezes the action for a few real-time milliseconds to sell an impact.
func _hitstop(duration: float) -> void:
	_hitstop_id += 1
	var id := _hitstop_id
	Engine.time_scale = 0.06
	await get_tree().create_timer(duration, true, false, true).timeout
	if id == _hitstop_id:
		Engine.time_scale = 1.0
