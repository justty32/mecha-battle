extends RefCounted
## 格路徑只在此檔計算；輸出不含起點，轉折之間保留圓形通行空間。

var grid
var astar: AStarGrid2D


func _init(world_grid) -> void:
	grid = world_grid
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, grid.w, grid.h)
	astar.cell_size = Vector2.ONE
	astar.cell_shape = AStarGrid2D.CELL_SHAPE_SQUARE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for y in range(grid.h):
		for x in range(grid.w):
			set_solid(Vector2i(x, y), grid.is_solid(Vector2i(x, y)))


func set_solid(cell: Vector2i, value: bool) -> void:
	if grid.in_bounds(cell):
		astar.set_point_solid(cell, value)


func find_path(from_pos: Vector2, to_pos: Vector2, radius: float) -> PackedVector2Array:
	var empty := PackedVector2Array()
	if not from_pos.is_finite() or not to_pos.is_finite():
		return empty
	var start: Vector2i = grid.cell_of(from_pos)
	if grid.is_solid(start) or grid.circle_hits_solid(from_pos, radius):
		return empty
	var goal: Vector2i = _nearest_free(grid.cell_of(to_pos), radius)
	if not grid.in_bounds(goal):
		return empty
	var endpoint: Vector2 = grid.cell_center(goal)
	if grid.cell_of(to_pos) == goal and not grid.circle_hits_solid(to_pos, radius):
		endpoint = to_pos
	if grid.segment_clear(from_pos, endpoint, radius):
		return PackedVector2Array([endpoint])
	var ids: Array[Vector2i] = astar.get_id_path(start, goal)
	if ids.is_empty():
		return empty
	var points := PackedVector2Array()
	# 起點可能偏離格中心，必要時先回格中心才轉彎。
	for cell in ids:
		points.append(grid.cell_center(cell))
	if grid.segment_clear(points[points.size() - 1], endpoint, radius):
		points.append(endpoint)
	var result := PackedVector2Array()
	var current: Vector2 = from_pos
	var first: int = 0
	while first < points.size():
		var chosen: int = -1
		for i in range(points.size() - 1, first - 1, -1):
			if not grid.same_blocker(current, points[i], radius) and grid.segment_clear(current, points[i], radius):
				chosen = i
				break
		if chosen < 0:
			return empty
		if not current.is_equal_approx(points[chosen]):
			result.append(points[chosen])
		current = points[chosen]
		first = chosen + 1
	return result


func _nearest_free(cell: Vector2i, radius: float) -> Vector2i:
	var center := Vector2i(clampi(cell.x, 0, grid.w - 1), clampi(cell.y, 0, grid.h - 1))
	for ring in range(maxi(grid.w, grid.h)):
		var best := Vector2i(-1, -1)
		var best_distance: float = INF
		for y in range(maxi(0, center.y - ring), mini(grid.h - 1, center.y + ring) + 1):
			for x in range(maxi(0, center.x - ring), mini(grid.w - 1, center.x + ring) + 1):
				if maxi(absi(x - center.x), absi(y - center.y)) != ring:
					continue
				var candidate := Vector2i(x, y)
				if grid.is_solid(candidate) or grid.circle_hits_solid(grid.cell_center(candidate), radius):
					continue
				var distance: float = Vector2(candidate).distance_squared_to(Vector2(cell))
				if distance < best_distance:
					best = candidate
					best_distance = distance
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)
