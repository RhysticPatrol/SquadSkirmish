class_name Unit extends Node2D

enum Team { PLAYER, ENEMY }

# Visual representation
var cell_size: int = 64 # Size of a single grid cell

# Core identifiers
var unit_name: String = "Unit"
var team: Team = Team.PLAYER
var grid_position: Vector2i = Vector2i.ZERO
var tile_size: int = 1 # 1x1 for civilian, 2x2 for marine, 3x3 for terminator
var is_swarm: bool = false # Acts as multiple models
var is_main: bool = false

# Base Stats
var hp: int = 1
var max_hp: int = 1
var brawn: int = 0
var brains: int = 0
var spirit: int = 0
var speed: int = 0
var endurance: int = 0

# Gear
var gear: Dictionary = {}

# Turn State
var has_moved: bool = false
var has_acted: bool = false
var is_sprinting: bool = false
var reserve_cooldown: int = 0 # If deployed from reserve or sprinting

signal unit_died(unit)
signal stats_changed(unit)

func initialize_with_gear(u_name: String, u_team: Team, t_size: int, is_main_arg: bool, class_id: String, gear_dict: Dictionary):
	unit_name = u_name
	team = u_team
	tile_size = t_size
	is_main = is_main_arg
	gear = gear_dict.duplicate(true)
	
	var base_brawn = 0
	var base_brains = 0
	var base_spirit = 0
	var base_speed = 0
	var base_endurance = 0
	
	# Extract and save class initial for drawing
	if class_id != "":
		gear["_class_initial"] = class_id.substr(0, 1).to_upper()
	else:
		if unit_name == "Necron Overlord":
			gear["_class_initial"] = "O"
		else:
			gear["_class_initial"] = unit_name.substr(0, 1).to_upper()
	
	# Load base class stats
	if class_id != "" and StatsDatabase.CLASSES.has(class_id):
		var c_stats = StatsDatabase.CLASSES[class_id]
		base_brawn = c_stats["brawn"]
		base_brains = c_stats["brains"]
		base_spirit = c_stats["spirit"]
		base_speed = c_stats["speed"]
		base_endurance = c_stats["endurance"]
		
	# Add gear stats
	for slot in gear.keys():
		var item_id = gear[slot]
		var item_data = StatsDatabase.get_gear(item_id)
		if item_data.has("stats"):
			var stats = item_data["stats"]
			base_brawn += stats.get("brawn", 0)
			base_brains += stats.get("brains", 0)
			base_spirit += stats.get("spirit", 0)
			base_speed += stats.get("speed", 0)
			base_endurance += stats.get("endurance", 0)
			
	brawn = base_brawn
	brains = base_brains
	spirit = base_spirit
	speed = base_speed
	endurance = base_endurance
	
	hp = 3 if is_main else 1
	hp += floor(endurance / 3.0) # Endurance bonus (3 raw points = 1 actual stat effect)
	max_hp = hp
	
	# Setup visual
	queue_redraw()

func _draw():
	var center = Vector2(cell_size * tile_size / 2.0, cell_size * tile_size / 2.0)
	var radius = (cell_size * tile_size / 2.0) * 0.8
	
	var color = Color.GREEN if team == Team.PLAYER else Color.RED
	if is_swarm:
		color = Color.DARK_RED
		
	# Grey out if exhausted for the current phase
	var is_exhausted = false
	if TurnManager.current_phase == TurnManager.Phase.MOVEMENT and has_moved:
		is_exhausted = true
	elif TurnManager.current_phase == TurnManager.Phase.COMBAT and has_acted:
		is_exhausted = true
		
	if is_exhausted:
		color = Color.GRAY
		
	if team == Team.PLAYER:
		var tex = preload("res://mc.jpg") if is_main else preload("res://squadmate.jpg")
		var target_rect = Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0)
		# Tint grey if exhausted, otherwise white to show full texture color
		var tint = Color.GRAY if is_exhausted else Color.WHITE
		draw_texture_rect(tex, target_rect, false, tint)
	else:
		var p1 = center + Vector2(0, -radius)
		var p2 = center + Vector2(-radius, radius * 0.8)
		var p3 = center + Vector2(radius, radius * 0.8)
		draw_polygon(PackedVector2Array([p1, p2, p3]), PackedColorArray([color]))
		
	# Draw class initial for enemies (players have pictures)
	if team == Team.ENEMY and gear.has("_class_initial"):
		var f = ThemeDB.fallback_font
		var size = int(radius)
		var initial = gear["_class_initial"]
		var string_size = f.get_string_size(initial, HORIZONTAL_ALIGNMENT_CENTER, -1, size)
		var text_pos = center - (string_size / 2.0) + Vector2(0, size * 0.3)
		var text_color = Color.BLACK if color.get_luminance() > 0.5 else Color.WHITE
		draw_string(f, text_pos, initial, HORIZONTAL_ALIGNMENT_CENTER, -1, size, text_color)

func get_active_weapon() -> Dictionary:
	# Prefer right hand, fallback to left hand
	if gear.has("r_hand"):
		var w = StatsDatabase.get_gear(gear["r_hand"])
		if w.get("type") == "weapon": return w
	if gear.has("l_hand"):
		var w = StatsDatabase.get_gear(gear["l_hand"])
		if w.get("type") == "weapon": return w
	# Unarmed fallback
	return { "name": "Unarmed", "str": 1, "atk": 1, "acc": 5, "rng": 1, "dmg": 1, "effect": "melee" }

func get_total_save() -> int:
	# Get best armor save from gear
	var best_save = 6
	for slot in gear.values():
		var item = StatsDatabase.get_gear(slot)
		if item.has("save"):
			if item["save"] < best_save: # Lower save is better (e.g. 4+ is better than 6+)
				best_save = item["save"]
	return best_save

func set_grid_position(pos: Vector2i):
	grid_position = pos
	position = Vector2(pos.x * cell_size, pos.y * cell_size)

func get_movement_range() -> int:
	var rng = speed + 3 # base move range derived from speed
	# Check for scouting keyword
	var has_scouting = false
	for slot in gear.values():
		var item = StatsDatabase.get_gear(slot)
		if "scouting" in item.get("keywords", []):
			has_scouting = true
			break
			
	if has_scouting and TurnManager.current_round == 1:
		rng += 2
		
	return rng

func reset_turn():
	has_moved = false
	has_acted = false
	is_sprinting = false
	if reserve_cooldown > 0:
		reserve_cooldown -= 1
		# If cooldown is active, they can't act this turn
		if reserve_cooldown > 0:
			has_moved = true
			has_acted = true

func take_damage(amount: int):
	hp -= amount
	emit_signal("stats_changed", self)
	if hp <= 0:
		die()

func die():
	emit_signal("unit_died", self)
	queue_free()

func get_occupied_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(tile_size):
		for y in range(tile_size):
			cells.append(grid_position + Vector2i(x, y))
	return cells
