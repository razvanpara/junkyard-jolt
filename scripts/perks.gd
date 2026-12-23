class_name Perks
extends RefCounted
## Upgrades offered in the endless mode. They stack.

const CHOICES := 3
const ALL: Array[Dictionary] = [
	{"id": "radius", "name": "BIG WAVE", "text": "Shockwave reaches\n20% further"},
	{"id": "cooldown", "name": "QUICK COIL", "text": "Shockwave recharges\n18% faster"},
	{"id": "speed", "name": "HOT WHEELS", "text": "Drive 10% faster"},
	{"id": "magnet", "name": "LONG ARM", "text": "Pull in bolts from\n50% further away"},
	{"id": "aftershock", "name": "AFTERSHOCK", "text": "Every wave is followed\nby a second one"},
	{"id": "shield", "name": "BUBBLE", "text": "A shield now, and one\nmore every 25 seconds"},
	{"id": "jets", "name": "JET FUEL", "text": "Dash recharges\n25% faster"},
	{"id": "repair", "name": "SPARE PARTS", "text": "Refill all batteries"},
]


static func offer(player: Player) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for perk in ALL:
		if perk.id == "repair" and player.health >= Player.MAX_HEALTH:
			continue
		if perk.id == "aftershock" and player.aftershock or perk.id == "shield" and player.shield_regrows:
			continue
		pool.append(perk)
	pool.shuffle()
	return pool.slice(0, CHOICES)


static func apply(id: String, player: Player) -> void:
	match id:
		"radius": player.wave_radius *= 1.2
		"cooldown": player.cooldown_seconds *= 0.82
		"speed": player.speed_factor *= 1.1
		"magnet": player.magnet_range *= 1.5
		"jets": player.dash_cooldown *= 0.75
		"aftershock": player.aftershock = true
		"shield":
			player.shield_regrows = true
			player.shield = true
		"repair": player.repair(Player.MAX_HEALTH)
