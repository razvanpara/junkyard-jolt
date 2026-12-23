class_name Player
extends CharacterBody2D
## The magnetic robot: movement, health and the shockwave trigger.

signal shockwave_fired(at: Vector2)
signal shockwave_recharged
signal health_changed(health: int)
signal hurt
signal died
signal shield_broken
signal dashed(from: Vector2, direction: Vector2)

const MAX_HEALTH := 3
const MAX_SPEED := 315.0
const ACCELERATION := 2800.0
const DECELERATION := 3200.0
const SHOCKWAVE_COOLDOWN := 2.0
## A press this shortly before the recharge still counts.
const SHOCKWAVE_BUFFER := 0.15
const INVULNERABLE_SECONDS := 1.0
const HIT_KNOCKBACK := 560.0
const KNOCKBACK_DECAY := 6.5
const BODY_RADIUS := 19.0
const DUST_DISTANCE := 34.0
const DASH_SPEED := 880.0
const DASH_SECONDS := 0.17
const DASH_COOLDOWN := 1.7
const DASH_BUFFER := 0.12
const RAM_REACH := 48.0
const OVERDRIVE_COOLDOWN := 0.5
const OVERDRIVE_SECONDS := 6.0
const TURBO_SECONDS := 7.0
const TURBO_FACTOR := 1.4
const FREEZE_SECONDS := 4.0
const SHIELD_REGROW_SECONDS := 25.0

var health := MAX_HEALTH
var controllable := false
var invincible := false
## When set, an Autopilot steers instead of the keyboard (menu background, tests).
var autopilot: Autopilot = null
## Set by Level, so the ground can push and slip.
var arena: Arena = null

# Upgrades from the endless mode.
var speed_factor := 1.0
var cooldown_seconds := SHOCKWAVE_COOLDOWN
var wave_radius := Shockwave.RADIUS
var magnet_range := Bolt.MAGNET_RANGE
var aftershock := false
var shield_regrows := false
var dash_cooldown := DASH_COOLDOWN
## Dashing knocks monsters away.
var ram := false

# Power-ups.
var shield := false
var overdrive_left := 0.0
var turbo_left := 0.0
var freeze_left := 0.0

var _cooldown := 0.0
var _buffer := 0.0
var _invulnerable := 0.0
var _knockback := Vector2.ZERO
var _drive := Vector2.ZERO
var _dust_travel := 0.0
var _cooldown_length := SHOCKWAVE_COOLDOWN
var _shield_timer := SHIELD_REGROW_SECONDS
var _aura := PowerAura.new()
var _dash_left := 0.0
var _dash_wait := 0.0
var _dash_buffer := 0.0
var _heading := Vector2.RIGHT

@onready var visual: RobotVisual = $Visual
@onready var _ring: CooldownRing = $CooldownRing


func _ready() -> void:
	add_to_group("players")
	add_child(_aura)


func _physics_process(delta: float) -> void:
	_buffer = maxf(_buffer - delta, 0.0)
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_tick_cooldown(delta)
	_tick_powers(delta)

	var input := _read_movement() if controllable else Vector2.ZERO
	var rate := ACCELERATION if input != Vector2.ZERO else DECELERATION
	var top_speed := MAX_SPEED * speed_factor * (TURBO_FACTOR if turbo_left > 0.0 else 1.0)
	var flow := Vector2.ZERO
	if arena:
		rate *= arena.hazards.grip_at(global_position)
		flow = arena.hazards.flow_at(global_position)
	_drive = _drive.move_toward(input * top_speed, rate * delta)
	_knockback *= exp(-KNOCKBACK_DECAY * delta)
	if input != Vector2.ZERO:
		_heading = input.normalized()
	_tick_dash(delta)
	velocity = _drive + _knockback + flow
	if is_dashing():
		velocity = _heading * DASH_SPEED
	move_and_slide()
	visual.velocity = _drive
	_leave_dust(delta)

	_check_lava()
	if controllable and _buffer > 0.0 and _cooldown <= 0.0:
		_fire_shockwave()


func _process(_delta: float) -> void:
	visual.charge = shockwave_charge()
	_ring.charge = visual.charge
	_show_aura()
	# Blink while invulnerable.
	visual.modulate.a = 0.35 if _invulnerable > 0.0 and fmod(_invulnerable, 0.16) > 0.08 else 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shockwave") and controllable and autopilot == null:
		request_shockwave()
	elif event.is_action_pressed("dash") and controllable and autopilot == null:
		request_dash()


func request_shockwave() -> void:
	_buffer = SHOCKWAVE_BUFFER


func request_dash() -> void:
	_dash_buffer = DASH_BUFFER


func is_dashing() -> bool:
	return _dash_left > 0.0


func dash_charge() -> float:
	return 1.0 - _dash_wait / dash_cooldown


func _tick_dash(delta: float) -> void:
	_dash_buffer = maxf(_dash_buffer - delta, 0.0)
	_dash_wait = maxf(_dash_wait - delta, 0.0)
	if is_dashing():
		_dash_left -= delta
		if not is_dashing():
			_drive = _heading * MAX_SPEED * speed_factor
	elif controllable and _dash_buffer > 0.0 and _dash_wait <= 0.0:
		_dash_buffer = 0.0
		_dash_wait = dash_cooldown
		_dash_left = DASH_SECONDS
		_knockback = Vector2.ZERO
		visual.squash(-7.0)
		dashed.emit(global_position, _heading)
	if ram and is_dashing():
		for enemy: EnemyBase in get_tree().get_nodes_in_group("enemies"):
			if enemy.state == EnemyBase.State.CHASING and enemy is not Boss and enemy.global_position.distance_to(global_position) < RAM_REACH:
				enemy.blast(global_position - _heading * 30.0, 0.95)


## Molten metal burns and throws the robot out. A dash carries it across.
func _check_lava() -> void:
	if not arena or is_dashing() or not controllable:
		return
	var pool := arena.hazards.lava_at(global_position)
	if pool == Vector3.ZERO:
		return
	var center := Vector2(pool.x, pool.y)
	if not take_hit(center) and _invulnerable < INVULNERABLE_SECONDS * 0.5:
		# Still blinking from an earlier hit: keep pushing it out.
		_knockback = center.direction_to(global_position) * HIT_KNOCKBACK


## 0 right after firing, 1 when ready.
func shockwave_charge() -> float:
	return 1.0 - _cooldown / _cooldown_length


func is_invulnerable() -> bool:
	return invincible or _invulnerable > 0.0 or is_dashing() or not controllable


## Returns true if the hit landed.
func take_hit(from: Vector2) -> bool:
	if is_invulnerable() or health <= 0:
		return false
	if shield:
		shield = false
		_shield_timer = SHIELD_REGROW_SECONDS
		_invulnerable = INVULNERABLE_SECONDS
		_knockback = from.direction_to(global_position) * HIT_KNOCKBACK
		visual.flash(Fx.GREEN)
		shield_broken.emit()
		return true
	health -= 1
	_invulnerable = INVULNERABLE_SECONDS
	var away := (global_position - from).normalized()
	_knockback = (away if away != Vector2.ZERO else Vector2.RIGHT) * HIT_KNOCKBACK
	visual.show_health(health)
	visual.squash(7.0)
	visual.flash(Color.WHITE)
	health_changed.emit(health)
	hurt.emit()
	if health == 0:
		controllable = false
		_invulnerable = 0.0
		died.emit()
	return true


func power_up(kind: PowerUp.Kind) -> void:
	match kind:
		PowerUp.Kind.OVERDRIVE:
			overdrive_left = OVERDRIVE_SECONDS
			_cooldown = 0.0
		PowerUp.Kind.SHIELD: shield = true
		PowerUp.Kind.TURBO: turbo_left = TURBO_SECONDS
		PowerUp.Kind.FREEZE: freeze_left = FREEZE_SECONDS
		PowerUp.Kind.REPAIR: repair(1)
	visual.squash(-5.0)
	visual.flash(PowerUp.COLORS[kind], 0.4)


func repair(amount: int) -> void:
	health = mini(health + amount, MAX_HEALTH)
	visual.show_health(health)
	health_changed.emit(health)


func _tick_powers(delta: float) -> void:
	overdrive_left = maxf(overdrive_left - delta, 0.0)
	turbo_left = maxf(turbo_left - delta, 0.0)
	freeze_left = maxf(freeze_left - delta, 0.0)
	if shield_regrows and not shield:
		_shield_timer -= delta
		if _shield_timer <= 0.0:
			_shield_timer = SHIELD_REGROW_SECONDS
			shield = true


func _show_aura() -> void:
	_aura.shield = shield
	_aura.remaining = 0.0
	for power: Array in [[overdrive_left / OVERDRIVE_SECONDS, PowerUp.Kind.OVERDRIVE], [turbo_left / TURBO_SECONDS, PowerUp.Kind.TURBO], [freeze_left / FREEZE_SECONDS, PowerUp.Kind.FREEZE]]:
		if power[0] > _aura.remaining:
			_aura.remaining = power[0]
			_aura.color = PowerUp.COLORS[power[1]]


func _read_movement() -> Vector2:
	if autopilot:
		return autopilot.steer(self)
	# get_vector caps the length at 1, so diagonals are not faster.
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _tick_cooldown(delta: float) -> void:
	if _cooldown <= 0.0:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown == 0.0:
		visual.squash(-1.6)
		_ring.pop()
		shockwave_recharged.emit()


func _fire_shockwave() -> void:
	_buffer = 0.0
	_cooldown_length = OVERDRIVE_COOLDOWN if overdrive_left > 0.0 else cooldown_seconds
	_cooldown = _cooldown_length
	visual.squash(6.0)
	visual.flash(Fx.CYAN, 0.3)
	shockwave_fired.emit(global_position)


func _leave_dust(delta: float) -> void:
	_dust_travel += _drive.length() * delta
	if _dust_travel > DUST_DISTANCE:
		_dust_travel = 0.0
		Fx.dust(get_parent(), global_position + Vector2(0, 14) - _drive * 0.05)
