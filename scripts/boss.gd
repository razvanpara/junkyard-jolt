@abstract
class_name Boss
extends EnemyBase
## What the bosses share: a health bar, a weak moment, and shrugging off everything else.

signal health_changed(health: int)
## Landed or rammed into something: now he can be hurt.
signal rammed(at: Vector2)
signal shrugged_off(at: Vector2)
signal roared

const HURT_PAUSE := 0.45

var max_health := 7
var health := 7
## Shown when the weak moment starts.
var weak_text := "BLAST HIM!"

var _timer := 0.0
var _hurt_pause := 0.0


## True while the shockwave can hurt him.
@abstract func is_weak() -> bool


func is_enraged() -> bool:
	return health <= max_health / 2


func blast(_from: Vector2, _force: float) -> void:
	if is_weak():
		_hurt()
	else:
		visual.squash(3.0)
		shrugged_off.emit(global_position)


func caught_in_explosion(_at: Vector2) -> void:
	_hurt()


## Flying minions bounce off.
func _launch(_velocity: Vector2, _stun_time: float) -> void:
	pass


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
