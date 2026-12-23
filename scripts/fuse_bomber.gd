class_name FuseBomber
extends EnemyBase
## Walks up and blows itself up. Blast it into a crowd and it becomes your bomb.

signal exploded(at: Vector2)

const BASE_SPEED := 112.0
const TRIGGER_DISTANCE := 88.0
const FUSE_SECONDS := 0.9

var _fuse := 0.0

@onready var _extra: Node2D = $Visual/Rig/Head/Extra


func _configure(speed_bonus: float) -> void:
	speed = BASE_SPEED * speed_bonus
	acceleration = 520.0
	knockback_factor = 1.15
	stun_seconds = 1.4
	slams_to_crush = 1
	crush_score = 200
	body_radius = 20.0


func blast(from: Vector2, force: float) -> void:
	super(from, force)
	_light()


func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.DEAD or _fuse <= 0.0:
		return
	_fuse -= delta
	visual.modulate = Color(1.8, 1.5, 1.5) if fmod(_fuse, 0.18) > 0.09 else Color.WHITE
	if _fuse <= 0.0:
		_crush()


func _process_chase(delta: float) -> void:
	super(delta)
	if state == State.CHASING and global_position.distance_to(target.global_position) < TRIGGER_DISTANCE:
		_light()


func _chase_velocity(direction: Vector2, delta: float) -> Vector2:
	# Slows down once lit, so there is time to get clear.
	return super(direction * (0.45 if _fuse > 0.0 else 1.0), delta)


func _contact() -> void:
	_light()


func _light() -> void:
	if _fuse <= 0.0 and state != State.DEAD:
		_fuse = FUSE_SECONDS
		_extra.set("lit", true)


func _crush() -> void:
	if state == State.DEAD:
		return
	super()
	exploded.emit(global_position)
