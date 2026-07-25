class_name LevelGenerator extends Node2D

var grid_width: int = 30
var grid_height: int = 60
var cell_size: int = 64

# Simple representation of the map grid: 0 = empty, 1 = half cover, 2 = full cover
var grid_data: Array = []

var turn_manager: TurnManager

func _ready():
	turn_manager = get_node_or_null("/root/TurnManager")
	if turn_manager:
		turn_manager.round_started.connect(_on_round_started)
		
	
	# Create floor background
	var floor_rect = TextureRect.new()
	floor_rect.texture = preload("res://steelfloor.jpg")
	floor_rect.stretch_mode = TextureRect.STRETCH_TILE
	floor_rect.size = Vector2(grid_width * cell_size, grid_height * cell_size)
	floor_rect.z_index = -10 # ensure it's behind everything
	add_child(floor_rect)
	
	generate_map()
	spawn_units()
	if turn_manager:
		turn_manager.start_game()

func generate_map():
	# Initialize grid
	for x in range(grid_width):
		grid_data.append([])
		for y in range(grid_height):
			grid_data[x].append(0)
	
	# Generate cover in middle 2/4ths (rows 15 to 44)
	for x in range(grid_width):
		for y in range(15, 45):
			var roll = randf()
			if roll < 0.01:
				grid_data[x][y] = 2 # Full cover
			elif roll < 0.03:
				grid_data[x][y] = 1 # Half cover

	# Ensure objective area is clear (14, 29) to (16, 31)
	for x in range(14, 17):
		for y in range(29, 32):
			grid_data[x][y] = 0

	# Set objective in TurnManager
	if turn_manager:
		turn_manager.objective_pos = Vector2i(15, 30)
		
	# Visualization
	var half_cover_tex = preload("res://crate.png")
	var full_cover_tex = preload("res://brickwall.jpeg")
	
	for x in range(grid_width):
		for y in range(grid_height):
			var tile_type = grid_data[x][y]
			if tile_type > 0:
				var cover_sprite = Sprite2D.new()
				var tex = half_cover_tex if tile_type == 1 else full_cover_tex
				cover_sprite.texture = tex
				
				# Scale sprite to exactly cell_size
				var tex_size = tex.get_size()
				cover_sprite.scale = Vector2(cell_size / tex_size.x, cell_size / tex_size.y)
				
				cover_sprite.position = Vector2(x * cell_size + cell_size/2.0, y * cell_size + cell_size/2.0)
				add_child(cover_sprite)

func spawn_units():
	# Spawn Player Units from PlayerData
	# We have 5 units max. Deployment row starting at y=55.
	var deploy_positions = [
		Vector2i(15, 55),
		Vector2i(13, 56),
		Vector2i(17, 56),
		Vector2i(14, 57),
		Vector2i(16, 57)
	]
	
	for i in range(PlayerData.squad.size()):
		if i >= 3: break # Only spawn first 3
		var unit_data = PlayerData.squad[i]
		spawn_unit_from_data(unit_data, Unit.Team.PLAYER, deploy_positions[i])

func _on_round_started(round_number: int):
	if round_number == 5:
		var deploy_positions = [
			Vector2i(15, 55),
			Vector2i(13, 56),
			Vector2i(17, 56),
			Vector2i(14, 57),
			Vector2i(16, 57)
		]
		for i in range(3, PlayerData.squad.size()):
			if i >= deploy_positions.size(): break
			var unit_data = PlayerData.squad[i]
			var unit = spawn_unit_from_data(unit_data, Unit.Team.PLAYER, deploy_positions[i])
			if get_node_or_null("/root/HUD"):
				get_node("/root/HUD").show_message("Reinforcements have arrived!")
			unit.queue_redraw()

	# Spawn Enemy Units (Necrons)
	var e_overlord = {
		"name": "Necron Overlord", "class_id": "soldier", "is_main": true, "size": 2,
		"gear": { "r_hand": "chainsword", "chest": "necrodermis_chest" }
	}
	var e_warrior1 = {
		"name": "Warrior 1", "class_id": "soldier", "is_main": false, "size": 1,
		"gear": { "r_hand": "gauss_flayer", "chest": "necrodermis_chest" }
	}
	var e_warrior2 = {
		"name": "Warrior 2", "class_id": "soldier", "is_main": false, "size": 1,
		"gear": { "r_hand": "gauss_flayer", "chest": "necrodermis_chest" }
	}
	
	spawn_unit_from_data(e_overlord, Unit.Team.ENEMY, Vector2i(14, 2))
	spawn_unit_from_data(e_warrior1, Unit.Team.ENEMY, Vector2i(10, 5))
	spawn_unit_from_data(e_warrior2, Unit.Team.ENEMY, Vector2i(18, 5))

func spawn_unit_from_data(data: Dictionary, team: Unit.Team, pos: Vector2i) -> Unit:
	var unit = Unit.new()
	add_child(unit)
	unit.initialize_with_gear(
		data["name"], team, data.get("size", 1), 
		data.get("is_main", false), data["class_id"], data.get("gear", {})
	)
	unit.set_grid_position(pos)
	if turn_manager:
		turn_manager.register_unit(unit)
	return unit
