class_name EnemyAI extends Node

static func process_turn(main_scene: Main):
	main_scene.hud.show_message("Enemy Turn...")
	
	# Small delay for visual pacing
	await main_scene.get_tree().create_timer(0.5).timeout
	
	var activated = false
	for unit in TurnManager.active_units:
		if unit.team == Unit.Team.ENEMY:
			if TurnManager.current_phase == TurnManager.Phase.MOVEMENT and not unit.has_moved:
				_process_movement_activation(unit, main_scene)
				activated = true
				break
			elif TurnManager.current_phase == TurnManager.Phase.COMBAT and not unit.has_acted:
				_process_action_activation(unit, main_scene)
				activated = true
				break
				
	await main_scene.get_tree().create_timer(0.5).timeout
	TurnManager.end_turn()

static func _process_movement_activation(enemy: Unit, main: Main):
	var obj_pos = TurnManager.objective_pos
	var best_move = _find_best_cover_move(enemy, obj_pos, main)
	
	if best_move != enemy.grid_position:
		var path = main.pathfinding.find_path(enemy.grid_position, best_move)
		if path.size() > 0:
			enemy.set_grid_position(best_move)
			
	enemy.has_moved = true

static func _process_action_activation(enemy: Unit, main: Main):
	var target_player = _get_closest_player(enemy, main)
	if target_player:
		var wpn = enemy.get_active_weapon()
		var dist = _get_distance(enemy.grid_position, target_player.grid_position)
		if dist <= wpn.get("rng", 1) and main.pathfinding.check_line_of_sight(enemy.grid_position, target_player.grid_position):
			main._try_attack(enemy, target_player)
			
	enemy.has_acted = true

static func _find_best_cover_move(enemy: Unit, target_pos: Vector2i, main: Main) -> Vector2i:
	var best_pos = enemy.grid_position
	var best_score = -9999.0
	
	# Check adjacent/reachable cells (simplified: just check 3x3 around enemy for now)
	var move_range = 3 # Base move range
	
	for dx in range(-move_range, move_range + 1):
		for dy in range(-move_range, move_range + 1):
			if abs(dx) + abs(dy) > move_range: continue # Manhattan distance
			
			var check_pos = enemy.grid_position + Vector2i(dx, dy)
			
			# Must be within bounds
			if check_pos.x < 0 or check_pos.x >= main.level_gen.grid_width or check_pos.y < 0 or check_pos.y >= main.level_gen.grid_height:
				continue
				
			# Must not be solid (full cover)
			if main.level_gen.grid_data[check_pos.x][check_pos.y] == 2:
				continue
				
			# Score calculation
			var score = 0.0
			
			# 1. Distance to objective (closer is better)
			var dist_to_obj = _get_distance(check_pos, target_pos)
			score -= dist_to_obj * 2.0
			
			# 2. Cover value (half cover = +5 points)
			if main.level_gen.grid_data[check_pos.x][check_pos.y] == 1:
				score += 5.0
				
			if score > best_score:
				best_score = score
				best_pos = check_pos
				
	return best_pos

static func _get_closest_player(enemy: Unit, main: Main) -> Unit:
	var best_target: Unit = null
	var best_dist: float = 9999.0
	for u in TurnManager.active_units:
		if u.team == Unit.Team.PLAYER:
			var d = _get_distance(enemy.grid_position, u.grid_position)
			if d < best_dist:
				best_dist = d
				best_target = u
	return best_target

static func _get_distance(p1: Vector2i, p2: Vector2i) -> float:
	return max(abs(p1.x - p2.x), abs(p1.y - p2.y))
