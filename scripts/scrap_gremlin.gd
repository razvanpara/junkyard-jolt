class_name ScrapGremlin
extends EnemyBase
## Slow, stubborn, sturdy. Two hard slams to crush.

const BASE_SPEED := 92.0
## Every gremlin walks at a slightly different pace so groups don't move as one blob.
const SPEED_VARIATION := 0.12


func _configure(speed_bonus: float) -> void:
	speed = BASE_SPEED * speed_bonus * randf_range(1.0 - SPEED_VARIATION, 1.0 + SPEED_VARIATION)
	acceleration = 520.0
	knockback_factor = 1.0
	stun_seconds = 1.1
	slams_to_crush = 2
	crush_score = 150
	body_radius = 21.0
