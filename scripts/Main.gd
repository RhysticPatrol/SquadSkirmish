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
	camera.zoom = Vector2(1.0, 1.0)
	
	hud.setup(self)

func _unhandled_input(event):
	var MIN_ZOOM = Vector2(0.5, 0.5)
	var MAX_ZOOM = Vector2(2.5, 2.5)
	var ZOOM_SPEED = 0.1
	
	if event is InputEventMagnifyGesture:
		# Pinch to zoom on touch screens
		camera.zoom = (camera.zoom * event.factor).clamp(MIN_ZOOM, MAX_ZOOM)
	
	if event is InputEventPanGesture:
		# Two finger pan gesture (often maps to scroll on trackpads)
		camera.position += event.delta * 20.0 / camera.zoom.x
		
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom = (camera.zoom + Vector2(ZOOM_SPEED, ZOOM_SPEED)).clamp(MIN_ZOOM, MAX_ZOOM)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom = (camera.zoom - Vector2(ZOOM_SPEED, ZOOM_SPEED)).clamp(MIN_ZOOM, MAX_ZOOM)
		elif event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SPACE)):
			if active_spell != "":
				active_spell = ""
				hud.show_message("Spell cancelled.")
				queue_redraw()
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
				if TurnManager.current_phase == TurnManager.Phase.COMBAT:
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
				hud.show_message("Cannot move in Combat phase!")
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
	queue_redraw()

func _try_move(unit: Unit, target_pos: Vector2i):
	if unit.has_moved or unit.team != TurnManager.current_team:
		return
		
	var dist = _get_distance_raw(unit.grid_position, target_pos)
	if dist > unit.get_movement_range():
		hud.show_message("Target out of movement range!")
		return
		
	var path = pathfinding.find_path(unit.grid_position, target_pos)
	if path.size() > 0:
		unit.set_grid_position(target_pos)
		unit.has_moved = true
		unit.queue_redraw()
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
			attacker.queue_redraw()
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
	queue_redraw()

func _try_cast_spell(grid_pos: Vector2i):
	var spell = SpellsDatabase.get_spell(active_spell)
	active_spell = ""
	queue_redraw()
	
	if not selected_unit or selected_unit.has_acted:
		return
		
	var req_stat = spell.get("requires", "")
	if req_stat != "commander" and TurnManager.current_phase != TurnManager.Phase.COMBAT:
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
	elif spell["type"] == "buff_save" or spell["type"] == "buff_hp" or spell["type"] == "buff_speed":
		if target.team != selected_unit.team:
			hud.show_message("Must target friendlies!")
			return
		if spell["type"] == "buff_hp":
			target.hp += spell["value"]
		elif spell["type"] == "buff_speed":
			target.speed += spell["value"]
		hud.show_combat_log(["%s cast %s on %s!" % [selected_unit.unit_name, spell["name"], target.unit_name]])
		
	if spell.get("requires", "") == "commander":
		TurnManager.commander_action_used = true
		selected_unit.queue_redraw()
		hud.update_selection(selected_unit) # update spell list
	else:
		selected_unit.has_acted = true
		selected_unit.queue_redraw()
		_select_unit(null)
		TurnManager.end_turn()

func _get_distance(u1: Unit, u2: Unit) -> float:
	return _get_distance_raw(u1.grid_position, u2.grid_position)
	
func _get_distance_raw(p1: Vector2i, p2: Vector2i) -> float:
	# Chebyshev distance (diagonal costs 1)
	return max(abs(p1.x - p2.x), abs(p1.y - p2.y))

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

func _draw():
	# 1. Always draw grid lines
	var gw = level_gen.grid_width
	var gh = level_gen.grid_height
	var cs = level_gen.cell_size
	
	var grid_color = Color(1.0, 1.0, 1.0, 0.1) # Faint white grid
	for x in range(gw + 1):
		draw_line(Vector2(x * cs, 0), Vector2(x * cs, gh * cs), grid_color, 1.0)
	for y in range(gh + 1):
		draw_line(Vector2(0, y * cs), Vector2(gw * cs, y * cs), grid_color, 1.0)
		
	# 2. Highlight ranges if a player unit is selected
	if selected_unit and selected_unit.team == Unit.Team.PLAYER:
		if TurnManager.current_phase == TurnManager.Phase.MOVEMENT and not selected_unit.has_moved:
			_draw_range_highlight(selected_unit.grid_position, selected_unit.get_movement_range(), Color(0.2, 0.5, 1.0, 0.3))
		elif TurnManager.current_phase == TurnManager.Phase.COMBAT and not selected_unit.has_acted:
			if active_spell != "":
				var spell = SpellsDatabase.get_spell(active_spell)
				_draw_range_highlight(selected_unit.grid_position, spell["range"], Color(1.0, 0.2, 0.2, 0.3))
			else:
				var wpn = selected_unit.get_active_weapon()
				_draw_range_highlight(selected_unit.grid_position, wpn.get("rng", 1), Color(1.0, 0.5, 0.2, 0.3))

func _draw_range_highlight(origin: Vector2i, rng: int, color: Color):
	var cs = level_gen.cell_size
	for dx in range(-rng, rng + 1):
		for dy in range(-rng, rng + 1):
			var dist = max(abs(dx), abs(dy))
			if dist <= rng:
				var pos = origin + Vector2i(dx, dy)
				if pos.x >= 0 and pos.x < level_gen.grid_width and pos.y >= 0 and pos.y < level_gen.grid_height:
					draw_rect(Rect2(pos.x * cs, pos.y * cs, cs, cs), color)
