class_name GridPathfinding extends Node

var astar: AStarGrid2D
var level_gen: LevelGenerator

func setup(generator: LevelGenerator):
	level_gen = generator
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, level_gen.grid_width, level_gen.grid_height)
	astar.cell_size = Vector2(level_gen.cell_size, level_gen.cell_size)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	
	_update_solid_cells()

func _update_solid_cells():
	for x in range(level_gen.grid_width):
		for y in range(level_gen.grid_height):
			# Full cover blocks movement (and line of sight)
			if level_gen.grid_data[x][y] == 2:
				astar.set_point_solid(Vector2i(x, y), true)
			# Half cover blocks movement? Usually yes, acting like a barrier
			elif level_gen.grid_data[x][y] == 1:
				astar.set_point_solid(Vector2i(x, y), true)
			else:
				astar.set_point_solid(Vector2i(x, y), false)
				
	# TODO: Dynamic solid cells for unit positions, taking into account multi-tile units.

func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var path_vector2 = astar.get_id_path(from, to)
	var result: Array[Vector2i] = []
	for p in path_vector2:
		result.append(p)
	return result

func check_line_of_sight(from: Vector2i, to: Vector2i) -> bool:
	# Simple Bresenham's line algorithm for Line of Sight
	var x0 = from.x
	var y0 = from.y
	var x1 = to.x
	var y1 = to.y
	
	var dx = abs(x1 - x0)
	var sx = 1 if x0 < x1 else -1
	var dy = -abs(y1 - y0)
	var sy = 1 if y0 < y1 else -1
	var err = dx + dy
	
	while true:
		# Check if current cell is full cover
		if x0 >= 0 and x0 < level_gen.grid_width and y0 >= 0 and y0 < level_gen.grid_height:
			if level_gen.grid_data[x0][y0] == 2: # Full cover blocks LOS
				# But don't block if it's the target or origin itself (maybe they are next to cover)
				if Vector2i(x0, y0) != from and Vector2i(x0, y0) != to:
					return false
					
		if x0 == x1 and y0 == y1:
			break
			
		var e2 = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy
			
	return true
