class_name KingCrusher
extends EnemyBase
## The boss. Stalks, takes aim, then charges in a straight line. Ramming something solid
## leaves him dizzy, and only then does the shockwave hurt. Explosions always do.

signal health_changed(health: int)
signal rammed(at: Vector2)
signal shrugged_off(at: Vector2)
signal roared

enum Act { STALK, AIM, CHARGE, DIZZY }

const MAX_HEALTH := 7
const STALK_SECONDS := 2.3
const AIM_SECONDS := 0.85
## He stops turning this long before the charge, which is the moment to dodge.
const AIM_LOCK := 0.3
const CHARGE_SPEED := 640.0
const CHARGE_LIMIT := 2.4
const DIZZY_SECONDS := 2.6
const HURT_PAUSE := 0.45

var health := MAX_HEALTH
var act := Act.STALK

var _timer := STALK_SECONDS
var _aim := Vector2.RIGHT
var _hurt_pause := 0.0


func _configure(_speed_bonus: float) -> void:
	speed = 88.0
	acceleration = 420.0
	slams_to_crush = 999
	crush_score = 2500
	body_radius = 44.0


func is_enraged() -> bool:
	return health <= MAX_HEALTH / 2


func blast(_from: Vector2, _force: float) -> void:
	if act == Act.DIZZY:
		_hurt()
	else:
		visual.squash(3.0)
		shrugged_off.emit(global_position)


func caught_in_explosion(_at: Vector2) -> void:
	_hurt()


## Flying minions bounce off him.
func _launch(_velocity: Vector2, _stun_time: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if state != State.CHASING:
		return
	_hurt_pause = maxf(_hurt_pause - delta, 0.0)
	_timer -= delta * (1.35 if is_enraged() and act != Act.DIZZY else 1.0)
	match act:
		Act.STALK:
			_process_chase(delta)
			if _timer <= 0.0:
				_begin(Act.AIM, AIM_SECONDS)
				roared.emit()
		Act.AIM:
			velocity = Vector2.ZERO
			if _timer > AIM_LOCK:
				_aim = global_position.direction_to(target.global_position)
			visual.position.x = sin(_timer * 70.0) * 3.0
			if _timer <= 0.0:
				visual.position.x = 0.0
				_begin(Act.CHARGE, CHARGE_LIMIT)
		Act.CHARGE:
			_charge(delta)
		Act.DIZZY:
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				visual.mood = EnemyVisual.Mood.CHASE
				_begin(Act.STALK, STALK_SECONDS)
	visual.velocity = velocity
	queue_redraw()


func _charge(delta: float) -> void:
	velocity = _aim * CHARGE_SPEED * (1.15 if is_enraged() else 1.0)
	var collision := move_and_collide(velocity * delta)
	if _touches_player():
		_contact()
	if collision:
		var obstacle := collision.get_collider() as Obstacle
		if obstacle:
			obstacle.wobble()
		velocity = Vector2.ZERO
		visual.squash(10.0)
		visual.mood = EnemyVisual.Mood.STUNNED
		rammed.emit(collision.get_position())
		_begin(Act.DIZZY, DIZZY_SECONDS)
	elif _timer <= 0.0:
		_begin(Act.STALK, STALK_SECONDS)


func _contact() -> void:
	if act != Act.DIZZY:
		target.take_hit(global_position)


func _begin(next: Act, seconds: float) -> void:
	act = next
	_timer = seconds


func _hurt() -> void:
	if state != State.CHASING or _hurt_pause > 0.0:
		return
	_hurt_pause = HURT_PAUSE
	health -= 1
	visual.flash(Color.WHITE, 0.35)
	visual.squash(8.0)
	health_changed.emit(health)
	if health <= 0:
		_crush()


func _draw() -> void:
	if act != Act.AIM or state != State.CHASING:
		return
	var side := _aim.orthogonal() * body_radius * 0.8
	var tip := _aim * 1400.0
	var strength := 0.34 if _timer < AIM_LOCK else 0.16
	draw_colored_polygon(PackedVector2Array([side, tip + side, tip - side, -side]), Color(Fx.RED, strength))
