extends Node

signal turn_changed(team)
signal round_changed(round_number)
signal game_over(player_score, enemy_score)
signal phase_changed(phase_name)
signal round_started(round_number)

enum Phase { MOVEMENT, COMBAT }

var current_round: int = 1
var max_rounds: int = 10
var current_team: Unit.Team = Unit.Team.PLAYER
var current_phase: Phase = Phase.MOVEMENT

var commander_action_used: bool = false

var player_score: int = 0
var enemy_score: int = 0

var active_units: Array[Unit] = []
# Assume this is set by the LevelGenerator
var objective_pos: Vector2i = Vector2i(-1, -1) 

func register_unit(unit: Unit):
	active_units.append(unit)
	unit.unit_died.connect(_on_unit_died)

func _on_unit_died(unit: Unit):
	active_units.erase(unit)
	if unit.team == Unit.Team.PLAYER:
		enemy_score += 1
	else:
		player_score += 1
		
	# Check if all units of a team are dead
	var player_alive = false
	var enemy_alive = false
	for u in active_units:
		if u.team == Unit.Team.PLAYER: player_alive = true
		else: enemy_alive = true
		
	if not player_alive or not enemy_alive:
		end_game()

func start_game():
	current_round = 1
	player_score = 0
	enemy_score = 0
	_start_round()

func _start_round():
	current_phase = Phase.MOVEMENT
	current_team = Unit.Team.PLAYER
	commander_action_used = false
	
	for unit in active_units:
		unit.reset_turn()
		
	emit_signal("round_started", current_round)
	emit_signal("phase_changed", "MOVEMENT")
	emit_signal("turn_changed", current_team)

func end_turn():
	_switch_active_team()

func _switch_active_team():
	if current_team == Unit.Team.PLAYER:
		current_team = Unit.Team.ENEMY
	else:
		current_team = Unit.Team.PLAYER
		
	if _all_done_with_phase():
		_advance_phase()
	else:
		if not _has_valid_activations(current_team):
			# If the newly switched team has no units left to activate, switch again
			_switch_active_team()
			return
		emit_signal("turn_changed", current_team)

func _has_valid_activations(team: Unit.Team) -> bool:
	for u in active_units:
		if u.team == team:
			if current_phase == Phase.MOVEMENT and not u.has_moved:
				return true
			if current_phase == Phase.COMBAT and not u.has_acted:
				return true
	return false

func _all_done_with_phase() -> bool:
	for u in active_units:
		if current_phase == Phase.MOVEMENT and not u.has_moved:
			return false
		if current_phase == Phase.COMBAT and not u.has_acted:
			return false
	return true

func _advance_phase():
	if current_phase == Phase.MOVEMENT:
		current_phase = Phase.COMBAT
		current_team = Unit.Team.PLAYER
		emit_signal("phase_changed", "COMBAT")
		
		# Ensure units redraw to reflect state changes
		for u in active_units:
			u.queue_redraw()
			
		if not _has_valid_activations(current_team):
			_switch_active_team()
			return
		emit_signal("turn_changed", current_team)
	else:
		_end_round()

func _end_round():
	_calculate_objective_points()
	current_round += 1
	if current_round > max_rounds:
		end_game()
	else:
		_start_round()

func _calculate_objective_points():
	if objective_pos == Vector2i(-1, -1): return
	
	var player_controls = false
	var enemy_controls = false
	
	for unit in active_units:
		var dist = max(abs(unit.grid_position.x - objective_pos.x), abs(unit.grid_position.y - objective_pos.y))
		if dist <= 2: # 2 tile radius
			if unit.team == Unit.Team.PLAYER: player_controls = true
			else: enemy_controls = true
			
	if player_controls and not enemy_controls:
		player_score += 1
	elif enemy_controls and not player_controls:
		enemy_score += 1

func end_game():
	emit_signal("game_over", player_score, enemy_score)
