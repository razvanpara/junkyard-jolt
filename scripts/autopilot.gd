class_name Autopilot
extends RefCounted
## Simple bot that plays the game. It drives the robot behind the main menu and lets the
## automated tests play full runs.

const FEAR_RADIUS := 170.0
const FEAR_WEIGHT := 3.2
const BLAST_DISTANCE := 105.0
const OBSTACLE_MARGIN := 34.0
## Seconds between decisions, so it reacts like a person rather than a machine.
var reaction_seconds := 0.12
var _steering := Vector2.ZERO
var _next_decision := 0.0


func steer(player: Player) -> Vector2:
	_next_decision -= player.get_physics_process_delta_time()
	if _next_decision <= 0.0:
		_next_decision = reaction_seconds
		_steering = _decide(player)
	return _steering


func _decide(player: Player) -> Vector2:
	var here := player.global_position
	var tree := player.get_tree()
	var goal := _pick_goal(here, tree)
	var direction := here.direction_to(goal) if here.distance_to(goal) > 6.0 else Vector2.ZERO
	var closest := INF
	for enemy: EnemyBase in tree.get_nodes_in_group("enemies"):
		if enemy.state != EnemyBase.State.CHASING or not enemy.dangerous:
			continue
		var away := here - enemy.global_position
		closest = minf(closest, away.length())
		if away.length() < FEAR_RADIUS:
			# Mostly slip past sideways; back off only when it gets really close.
			var threat := 1.0 - away.length() / FEAR_RADIUS
			var side := away.normalized().orthogonal()
			if side.dot(direction) < 0.0:
				side = -side
			direction += (away.normalized() * threat + side * 0.45) * threat * FEAR_WEIGHT
	for obstacle: Obstacle in tree.get_nodes_in_group("obstacles"):
		var to_obstacle := obstacle.global_position - here
		var gap := to_obstacle.length() - obstacle.avoid_radius - Player.BODY_RADIUS
		if gap < OBSTACLE_MARGIN and to_obstacle.dot(direction) > 0.0:
			var side := to_obstacle.normalized().orthogonal()
			direction += side * signf(side.dot(direction) + 0.01) * 1.6
	for barrel: ExplosiveBarrel in tree.get_nodes_in_group("explosives"):
		var away := here - barrel.global_position
		if barrel.is_lit() and away.length() < Level.EXPLOSION_RADIUS:
			direction += away.normalized() * 4.0
	if closest < BLAST_DISTANCE and player.shockwave_charge() >= 1.0:
		player.request_shockwave()
	return direction.limit_length(1.0)


func _pick_goal(here: Vector2, tree: SceneTree) -> Vector2:
	var hatch := tree.get_first_node_in_group("hatch") as ExitHatch
	if hatch and hatch.is_open:
		return hatch.global_position
	var best := Arena.WALKABLE.get_center()
	var best_distance := INF
	for bolt: Bolt in tree.get_nodes_in_group("bolts"):
		var distance := here.distance_to(bolt.global_position)
		for enemy: EnemyBase in tree.get_nodes_in_group("enemies"):
			if enemy.global_position.distance_to(bolt.global_position) < 80.0:
				distance += 160.0
		if distance < best_distance:
			best_distance = distance
			best = bolt.global_position
	return best
