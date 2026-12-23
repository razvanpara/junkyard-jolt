class_name Player
extends CharacterBody2D
## The magnetic robot: movement, health and the shockwave trigger.

signal shockwave_fired(at: Vector2)
signal shockwave_recharged
signal health_changed(health: int)
signal hurt
signal died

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

var health := MAX_HEALTH
var controllable := false
var invincible := false
## When set, an Autopilot steers instead of the keyboard (menu background, tests).
var autopilot: Autopilot = null

var _cooldown := 0.0
var _buffer := 0.0
var _invulnerable := 0.0
var _knockback := Vector2.ZERO
var _drive := Vector2.ZERO
var _dust_travel := 0.0

@onready var visual: RobotVisual = $Visual
@onready var _ring: CooldownRing = $CooldownRing


func _physics_process(delta: float) -> void:
	_buffer = maxf(_buffer - delta, 0.0)
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_tick_cooldown(delta)

	var input := _read_movement() if controllable else Vector2.ZERO
	var rate := ACCELERATION if input != Vector2.ZERO else DECELERATION
	_drive = _drive.move_toward(input * MAX_SPEED, rate * delta)
	_knockback *= exp(-KNOCKBACK_DECAY * delta)
	velocity = _drive + _knockback
	move_and_slide()
	visual.velocity = _drive
	_leave_dust(delta)

	if controllable and _buffer > 0.0 and _cooldown <= 0.0:
		_fire_shockwave()


func _process(_delta: float) -> void:
	visual.charge = shockwave_charge()
	_ring.charge = visual.charge
	# Blink while invulnerable.
	visual.modulate.a = 0.35 if _invulnerable > 0.0 and fmod(_invulnerable, 0.16) > 0.08 else 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shockwave") and controllable and autopilot == null:
		request_shockwave()


func request_shockwave() -> void:
	_buffer = SHOCKWAVE_BUFFER


## 0 right after firing, 1 when ready.
func shockwave_charge() -> float:
	return 1.0 - _cooldown / SHOCKWAVE_COOLDOWN


func is_invulnerable() -> bool:
	return invincible or _invulnerable > 0.0 or not controllable


## Returns true if the hit landed.
func take_hit(from: Vector2) -> bool:
	if is_invulnerable() or health <= 0:
		return false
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
	_cooldown = SHOCKWAVE_COOLDOWN
	visual.squash(6.0)
	visual.flash(Fx.CYAN, 0.3)
	shockwave_fired.emit(global_position)


func _leave_dust(delta: float) -> void:
	_dust_travel += _drive.length() * delta
	if _dust_travel > DUST_DISTANCE:
		_dust_travel = 0.0
		Fx.dust(get_parent(), global_position + Vector2(0, 14) - _drive * 0.05)
