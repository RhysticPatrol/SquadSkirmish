class_name Main extends Node2D

@onready var level_gen: LevelGenerator = $LevelGenerator
@onready var pathfinding: GridPathfinding = $GridPathfinding
@onready var camera: Camera2D = $Camera2D
@onready var hud: HUD = $HUD

var selected_unit: Unit = null
var current_path: Array[Vector2i] = []
var is_dragging: bool = false
var last_mouse_pos: Vector2
var active_spell: String = ""

func _ready():
	# Wait one frame for children to be ready
	call_deferred("_setup_game")

func _setup_game():
	pathfinding.setup(level_gen)
	TurnManager.turn_changed.connect(_on_turn_changed)
	TurnManager.phase_changed.connect(_on_phase_changed)
	TurnManager.game_over.connect(_on_game_over)
	
	# Start camera looking at the player spawn zone (Y=55)
	camera.position = Vector2(960, 55 * 64)
	
	hud.setup(self)

func _unhandled_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SPACE)):
			if active_spell != "":
				active_spell = ""
				hud.show_message("Spell cancelled.")
			else:
				is_dragging = event.pressed
				last_mouse_pos = event.position
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not is_dragging:
			var world_pos = get_global_mouse_position()
			var grid_pos = Vector2i(floor(world_pos.x / level_gen.cell_size), floor(world_pos.y / level_gen.cell_size))
			if active_spell != "":
				_try_cast_spell(grid_pos)
			else:
				_handle_grid_click(grid_pos)
			
	elif event is InputEventMouseMotion and is_dragging:
		var delta = event.position - last_mouse_pos
		camera.position -= delta * (1.0 / camera.zoom.x)
		last_mouse_pos = event.position
		
	elif event is InputEventScreenDrag:
		camera.position -= event.relative * (1.0 / camera.zoom.x)

func _handle_grid_click(grid_pos: Vector2i):
	# Ignore clicks outside map
	if grid_pos.x < 0 or grid_pos.x >= level_gen.grid_width or grid_pos.y < 0 or grid_pos.y >= level_gen.grid_height:
		return
		
	# Check if clicked on a unit
	var clicked_unit = _get_unit_at(grid_pos)
	
	if selected_unit:
		if clicked_unit:
			if clicked_unit.team != selected_unit.team:
				# Attack logic
				if TurnManager.current_phase == TurnManager.Phase.ACTION:
					_try_attack(selected_unit, clicked_unit)
				else:
					hud.show_message("Cannot attack in Movement phase!")
			else:
				# Select different ally
				_select_unit(clicked_unit)
		else:
			# Move logic
			if TurnManager.current_phase == TurnManager.Phase.MOVEMENT:
				_try_move(selected_unit, grid_pos)
			else:
				hud.show_message("Cannot move in Action phase!")
	else:
		if clicked_unit and clicked_unit.team == TurnManager.current_team:
			_select_unit(clicked_unit)

func _get_unit_at(grid_pos: Vector2i) -> Unit:
	for unit in TurnManager.active_units:
		if grid_pos in unit.get_occupied_cells():
			return unit
	return null

func _select_unit(unit: Unit):
	selected_unit = unit
	hud.update_selection(unit)

func _try_move(unit: Unit, target_pos: Vector2i):
	if unit.has_moved or unit.team != TurnManager.current_team:
		return
		
	var path = pathfinding.find_path(unit.grid_position, target_pos)
	if path.size() > 0:
		# Very basic move immediately
		unit.set_grid_position(target_pos)
		unit.has_moved = true
		_select_unit(null)
		TurnManager.end_turn()
		# Pathfinding also needs to know solid cells, but for now we trust AStar

func _try_attack(attacker: Unit, defender: Unit):
	if attacker.has_acted or attacker.team != TurnManager.current_team:
		return
		
	# Check range
	var wpn = attacker.get_active_weapon()
	var dist = _get_distance(attacker, defender)
	if dist <= wpn.get("rng", 1):
		# Check Line of Sight
		if pathfinding.check_line_of_sight(attacker.grid_position, defender.grid_position):
			var result = CombatSystem.resolve_attack(attacker, defender, wpn)
			hud.show_combat_log(result["log"])
			attacker.has_acted = true
			_select_unit(null)
			TurnManager.end_turn()
			
			# If enemy dies, check win condition
			if defender.hp <= 0:
				print("Enemy died")
		else:
			hud.show_message("No line of sight!")
	else:
		hud.show_message("Target out of range!")

func enter_spell_targeting(spell_id: String):
	active_spell = spell_id
	var spell = SpellsDatabase.get_spell(spell_id)
	hud.show_message("Select target for %s (Range: %d)" % [spell["name"], spell["range"]])

func _try_cast_spell(grid_pos: Vector2i):
	var spell = SpellsDatabase.get_spell(active_spell)
	active_spell = ""
	
	if not selected_unit or selected_unit.has_acted or TurnManager.current_phase != TurnManager.Phase.ACTION:
		return
		
	var target = _get_unit_at(grid_pos)
	if not target:
		hud.show_message("Invalid target!")
		return
		
	var dist = _get_distance(selected_unit, target)
	if dist > spell["range"]:
		hud.show_message("Target out of range for spell!")
		return
		
	if not pathfinding.check_line_of_sight(selected_unit.grid_position, target.grid_position):
		hud.show_message("No line of sight for spell!")
		return
		
	# Resolve spell
	if spell["type"] == "damage":
		if target.team == selected_unit.team:
			hud.show_message("Cannot attack friendlies!")
			return
		target.take_damage(spell["damage"])
		hud.show_combat_log(["%s cast %s on %s for %d damage!" % [selected_unit.unit_name, spell["name"], target.unit_name, spell["damage"]]])
		if target.hp <= 0:
			hud.show_message("%s was slain by magic!" % target.unit_name)
	elif spell["type"] == "buff_save" or spell["type"] == "buff_hp":
		if target.team != selected_unit.team:
			hud.show_message("Must target friendlies!")
			return
		if spell["type"] == "buff_hp":
			target.hp += spell["value"]
		hud.show_combat_log(["%s cast %s on %s!" % [selected_unit.unit_name, spell["name"], target.unit_name]])
		
	selected_unit.has_acted = true
	_select_unit(null)
	TurnManager.end_turn()

func _get_distance(u1: Unit, u2: Unit) -> float:
	# Chebyshev distance (diagonal costs 1)
	return max(abs(u1.grid_position.x - u2.grid_position.x), abs(u1.grid_position.y - u2.grid_position.y))

func _on_turn_changed(team: Unit.Team):
	selected_unit = null
	hud.update_turn_info()
	if team == Unit.Team.ENEMY:
		_process_enemy_turn()

func _on_phase_changed(phase_name: String):
	hud.show_message("== %s PHASE ==" % phase_name)

func _process_enemy_turn():
	EnemyAI.process_turn(self)

func _on_game_over(player_score: int, enemy_score: int):
	var msg = "Game Over! Player: %d - Enemy: %d" % [player_score, enemy_score]
	hud.show_message(msg)
