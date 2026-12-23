class_name BaronGrab
extends Boss
## Second boss: a gremlin riding a crane magnet. His shadow hunts the robot, then he drops.
## Once down he is stuck for a moment. Enraged, he drops three times in a row.

signal landed(at: Vector2)

enum Act { HUNT, LOCK, DROP, STUCK, RISE }

const MAX_HEALTH := 8
const HUNT_SPEED := 235.0
const HUNT_SECONDS := 2.1
const LOCK_SECONDS := 0.55
const DROP_SECONDS := 0.16
const STUCK_SECONDS_LONG := 2.5
const STUCK_SECONDS_SHORT := 0.35
const RISE_SECONDS := 0.45
const HEIGHT := 230.0
const IMPACT_RADIUS := 98.0
const GROUND_Y := -34.0
const OUTLINE := Color("2b2136")

var act := Act.HUNT

var _drops_left := 0

@onready var _shadow: Sprite2D = $Shadow


func _configure(_speed_bonus: float) -> void:
	max_health = MAX_HEALTH
	health = MAX_HEALTH
	weak_text = "STUCK! BLAST HIM!"
	slams_to_crush = 999
	crush_score = 4000
	body_radius = 46.0
	dangerous = true


func is_weak() -> bool:
	return act == Act.STUCK


func can_be_struck() -> bool:
	return super() and act == Act.STUCK


func caught_in_explosion(at: Vector2) -> void:
	# Explosions can't reach him up on his cable.
	if act == Act.STUCK:
		super(at)


func _finish_spawn() -> void:
	super()
	collision_layer = 0
	_begin(Act.RISE, RISE_SECONDS)


func _physics_process(delta: float) -> void:
	if state != State.CHASING:
		return
	_hurt_pause = maxf(_hurt_pause - delta, 0.0)
	_timer -= delta
	match act:
		Act.HUNT:
			var offset := target.global_position - global_position
			var pace := HUNT_SPEED * (1.2 if is_enraged() else 1.0)
			velocity = velocity.lerp(offset.limit_length(60.0) / 60.0 * pace, 1.0 - exp(-6.0 * delta))
			global_position += velocity * delta
			_lift(1.0)
			if _timer <= 0.0:
				velocity = Vector2.ZERO
				_begin(Act.LOCK, LOCK_SECONDS)
				if _drops_left == (3 if is_enraged() else 1):
					roared.emit()
		Act.LOCK:
			visual.position.x = sin(_timer * 80.0) * 3.0
			if _timer <= 0.0:
				visual.position.x = 0.0
				_begin(Act.DROP, DROP_SECONDS)
		Act.DROP:
			_lift(clampf(_timer / DROP_SECONDS, 0.0, 1.0))
			if _timer <= 0.0:
				_land()
		Act.STUCK:
			if _timer <= 0.0:
				visual.mood = EnemyVisual.Mood.CHASE
				_begin(Act.RISE, RISE_SECONDS)
		Act.RISE:
			_lift(1.0 - clampf(_timer / RISE_SECONDS, 0.0, 1.0))
			if _timer <= 0.0:
				if _drops_left <= 0:
					_drops_left = 3 if is_enraged() else 1
					_begin(Act.HUNT, HUNT_SECONDS)
				else:
					_begin(Act.HUNT, 0.65)
	visual.velocity = velocity
	queue_redraw()


func _land() -> void:
	_lift(0.0)
	_drops_left -= 1
	visual.squash(11.0)
	landed.emit(global_position)
	if target.global_position.distance_to(global_position) < IMPACT_RADIUS:
		target.take_hit(global_position)
	if _drops_left <= 0:
		visual.mood = EnemyVisual.Mood.STUNNED
		rammed.emit(global_position)
		_begin(Act.STUCK, STUCK_SECONDS_LONG)
	else:
		_begin(Act.STUCK, STUCK_SECONDS_SHORT)


## 1 is high on the cable, 0 is on the ground.
func _lift(amount: float) -> void:
	visual.position.y = GROUND_Y - HEIGHT * amount
	z_index = 6 if amount > 0.05 else 0
	_shadow.scale = Vector2(2.6, 1.7) * lerpf(1.0, 0.72, amount)


func _begin(next: Act, seconds: float) -> void:
	act = next
	_timer = seconds


func _draw() -> void:
	if state == State.DEAD:
		return
	# The cable, from the magnet up and out of the picture.
	draw_line(visual.position + Vector2(0, 26), Vector2(visual.position.x, -900), OUTLINE, 9.0)
	draw_line(visual.position + Vector2(0, 26), Vector2(visual.position.x, -900), Color("8d86a0"), 4.0)
	if act in [Act.HUNT, Act.LOCK, Act.DROP]:
		var locked := act != Act.HUNT
		draw_set_transform(Vector2(0, 26), 0.0, Vector2(1.0, 0.72))
		draw_circle(Vector2.ZERO, IMPACT_RADIUS, Color(Fx.RED, 0.3 if locked else 0.1))
		draw_arc(Vector2.ZERO, IMPACT_RADIUS, 0.0, TAU, 48, Color(Fx.RED, 0.95 if locked else 0.4), 6.0 if locked else 3.0, true)
