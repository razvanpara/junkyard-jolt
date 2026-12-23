class_name Workshop
extends RefCounted
## Permanent upgrades and paint jobs, bought with the scrap earned from bolts.

const UPGRADES: Array[Dictionary] = [
	{"id": "magnet", "name": "MAGNET ARM", "text": "Pull bolts from further", "costs": [40, 90, 160]},
	{"id": "coil", "name": "WAVE COIL", "text": "Faster shockwave", "costs": [50, 110, 190]},
	{"id": "motor", "name": "MOTOR", "text": "Faster wheels", "costs": [40, 90, 160]},
	{"id": "jets", "name": "DASH JETS", "text": "Dash more often", "costs": [40, 90, 160]},
	{"id": "ram", "name": "RAM PLATE", "text": "Dashing knocks monsters away", "costs": [180]},
	{"id": "bubble", "name": "BUBBLE KIT", "text": "Start with a shield", "costs": [220]},
]
## hue is a turn around the colour wheel.
const PAINTS: Array[Dictionary] = [
	{"id": "sunny", "name": "SUNNY", "hue": 0.0, "cost": 0},
	{"id": "cherry", "name": "CHERRY", "hue": -0.14, "cost": 60},
	{"id": "mint", "name": "MINT", "hue": 0.27, "cost": 60},
	{"id": "sky", "name": "SKY", "hue": 0.43, "cost": 60},
	{"id": "grape", "name": "GRAPE", "hue": 0.63, "cost": 60},
	{"id": "disco", "name": "DISCO", "hue": 0.0, "cost": 300},
]


static func paint(id: String) -> Dictionary:
	for option in PAINTS:
		if option.id == id:
			return option
	return PAINTS[0]


## -1 when there is nothing left to buy.
static func next_cost(upgrade: Dictionary) -> int:
	var owned := SaveData.upgrade_level(upgrade.id)
	return upgrade.costs[owned] if owned < upgrade.costs.size() else -1


static func buy_upgrade(upgrade: Dictionary) -> bool:
	var cost := next_cost(upgrade)
	if cost < 0 or SaveData.scrap < cost:
		return false
	SaveData.scrap -= cost
	SaveData.upgrades[upgrade.id] = SaveData.upgrade_level(upgrade.id) + 1
	SaveData.save()
	return true


## Buys the paint if needed, then puts it on.
static func use_paint(option: Dictionary) -> bool:
	if not SaveData.owns_paint(option.id):
		if SaveData.scrap < option.cost:
			return false
		SaveData.scrap -= option.cost
		SaveData.paints.append(option.id)
	SaveData.paint = option.id
	SaveData.save()
	return true


static func fit(player: Player) -> void:
	player.magnet_range *= 1.0 + 0.25 * SaveData.upgrade_level("magnet")
	player.cooldown_seconds *= 1.0 - 0.08 * SaveData.upgrade_level("coil")
	player.speed_factor *= 1.0 + 0.04 * SaveData.upgrade_level("motor")
	player.dash_cooldown *= 1.0 - 0.15 * SaveData.upgrade_level("jets")
	player.ram = SaveData.upgrade_level("ram") > 0
	player.shield = SaveData.upgrade_level("bubble") > 0
