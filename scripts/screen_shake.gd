class_name ScreenShake
extends Camera2D
## Fixed camera with trauma-based shake and a small zoom punch. It never follows the player.

const MAX_OFFSET := 13.0
const MAX_ROLL := 0.012
const DECAY := 2.2

var _trauma := 0.0
var _punch := 0.0
var _time := 0.0
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_noise.frequency = 0.9


func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func punch(amount: float) -> void:
	_punch = maxf(_punch, amount)


func _process(delta: float) -> void:
	_time += delta * 22.0
	_trauma = maxf(_trauma - DECAY * delta, 0.0)
	_punch = lerpf(_punch, 0.0, 1.0 - exp(-11.0 * delta))
	var strength := _trauma * _trauma if SaveData.screen_shake else 0.0
	offset = Vector2(_noise.get_noise_2d(_time, 0.0), _noise.get_noise_2d(0.0, _time)) * MAX_OFFSET * strength * 2.0
	rotation = _noise.get_noise_2d(_time, 90.0) * MAX_ROLL * strength * 2.0
	zoom = Vector2.ONE * (1.0 + (_punch if SaveData.screen_shake else 0.0))
