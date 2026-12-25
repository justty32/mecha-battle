extends RefCounted
## 測試專用的慢版對照：加速前（7ab0371）的原樣，每台比每台。不要跟著 sim/ 改快；規則真的改了才照改。
## 稀疏格旗標；界外一律實心。座標與距離皆以格計。

var w: int
var h: int
var cfg: Dictionary
var solid: Dictionary = {}
var blocks_fire: Dictionary = {}
var cover: Dictionary = {}
var occupant: Dictionary = {}


func _init(config: Dictionary) -> void:
	cfg = config
	w = cfg.map_size.x
	h = cfg.map_size.y


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < w and cell.y < h


func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x), floori(pos.y))


func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2.ONE * 0.5


func is_solid(cell: Vector2i) -> bool:
	return not in_bounds(cell) or solid.get(cell, false)


func circle_hits_solid(pos: Vector2, radius: float) -> bool:
	if not pos.is_finite():
		return true
	var lo: Vector2i = cell_of(pos - Vector2.ONE * radius)
	var hi: Vector2i = cell_of(pos + Vector2.ONE * radius)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var cell := Vector2i(x, y)
			if is_solid(cell) and _circle_rect(pos, radius, Vector2(cell), Vector2.ONE):
				return true
	return false


func _circle_rect(pos: Vector2, radius: float, origin: Vector2, size: Vector2) -> bool:
	var near: Vector2 = pos.clamp(origin, origin + size)
	var distance_sq: float = pos.distance_squared_to(near)
	return distance_sq < radius * radius and not is_equal_approx(distance_sq, radius * radius)


func can_place(kind: String, cell: Vector2i, units: Array) -> bool:
	if not cfg.buildings.has(kind):
		return false
	var size: Vector2i = cfg.buildings[kind].size
	for y in range(cell.y, cell.y + size.y):
		for x in range(cell.x, cell.x + size.x):
			var at := Vector2i(x, y)
			if not in_bounds(at) or occupant.get(at, 0) != 0:
				return false
	for unit in units:
		if unit.alive and _circle_rect(unit.pos, unit.radius, Vector2(cell), Vector2(size)):
			return false
	return true


func write_building(building: Dictionary, present: bool) -> void:
	var rule: Dictionary = cfg.buildings[building.kind]
	for y in range(building.cell.y, building.cell.y + building.size.y):
		for x in range(building.cell.x, building.cell.x + building.size.x):
			var at := Vector2i(x, y)
			if present:
				solid[at] = rule.solid
				blocks_fire[at] = rule.blocks_fire
				cover[at] = rule.cover
				occupant[at] = building.id
			else:
				solid.erase(at)
				blocks_fire.erase(at)
				cover.erase(at)
				occupant.erase(at)


func segment_cells(a: Vector2, b: Vector2) -> Array:
	var cells: Array = []
	var cell: Vector2i = cell_of(a)
	var end: Vector2i = cell_of(b)
	cells.append(cell)
	var direction: Vector2 = b - a
	var stride := Vector2i(signi(end.x - cell.x), signi(end.y - cell.y))
	var step_x: float = absf(1.0 / direction.x) if stride.x != 0 else INF
	var step_y: float = absf(1.0 / direction.y) if stride.y != 0 else INF
	var edge_x: float = cell.x + (1 if stride.x > 0 else 0)
	var edge_y: float = cell.y + (1 if stride.y > 0 else 0)
	var next_x: float = (edge_x - a.x) / direction.x if stride.x != 0 else INF
	var next_y: float = (edge_y - a.y) / direction.y if stride.y != 0 else INF
	while cell != end:
		if cell.x == end.x:
			next_x = INF
		if cell.y == end.y:
			next_y = INF
		if next_x == next_y:
			# 穿過格角時保留兩側格，火線不穿過相接的牆角。
			cells.append(cell + Vector2i(stride.x, 0))
			cells.append(cell + Vector2i(0, stride.y))
			cell += stride
			next_x += step_x
			next_y += step_y
		elif next_x < next_y:
			cell.x += stride.x
			next_x += step_x
		else:
			cell.y += stride.y
			next_y += step_y
		cells.append(cell)
	return cells


## 路徑拉直會先問這個；慢版一律回不知道，照舊整條查。
func same_blocker(_a: Vector2, _b: Vector2, _radius: float) -> bool:
	return false


## 原本寫在 combat.gd 的 fire_clear 裡；技能共用 sim/combat.gd，會問到這裡。
func fire_clear(a: Vector2, b: Vector2) -> bool:
	for cell in segment_cells(a, b):
		if blocks_fire.get(cell, false):
			return false
	return true


func segment_clear(a: Vector2, b: Vector2, radius: float) -> bool:
	if not a.is_finite() or not b.is_finite():
		return false
	var samples: int = maxi(1, ceili(a.distance_to(b) / float(cfg.move.segment_sample)))
	for i in range(samples + 1):
		if circle_hits_solid(a.lerp(b, float(i) / samples), radius):
			return false
	# 補上連續掃掠，避免取樣點之間擦過格角。
	var lo: Vector2i = cell_of(a.min(b) - Vector2.ONE * radius)
	var hi: Vector2i = cell_of(a.max(b) + Vector2.ONE * radius)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var cell := Vector2i(x, y)
			if is_solid(cell) and _sweeps_cell(a, b, cell, radius):
				return false
	return true


func _sweeps_cell(a: Vector2, b: Vector2, cell: Vector2i, radius: float) -> bool:
	var origin := Vector2(cell)
	if _crosses_box(a, b, origin, origin + Vector2.ONE):
		return true
	var travel: Vector2 = b - a
	var length_sq: float = travel.length_squared()
	if length_sq == 0.0:
		return false
	# 端點對矩形由取樣涵蓋；剩餘最短距離必在矩形頂點對線段上。
	for corner in [origin, origin + Vector2.RIGHT, origin + Vector2.DOWN, origin + Vector2.ONE]:
		var fraction: float = clampf((corner - a).dot(travel) / length_sq, 0.0, 1.0)
		var distance_sq: float = corner.distance_squared_to(a + travel * fraction)
		if distance_sq < radius * radius and not is_equal_approx(distance_sq, radius * radius):
			return true
	return false


func _crosses_box(a: Vector2, b: Vector2, lo: Vector2, hi: Vector2) -> bool:
	var enter: float = 0.0
	var leave: float = 1.0
	for axis in range(2):
		var distance: float = b[axis] - a[axis]
		if is_zero_approx(distance):
			if a[axis] <= lo[axis] or a[axis] >= hi[axis]:
				return false
		else:
			var first: float = (lo[axis] - a[axis]) / distance
			var last: float = (hi[axis] - a[axis]) / distance
			enter = maxf(enter, minf(first, last))
			leave = minf(leave, maxf(first, last))
			if enter >= leave:
				return false
	return enter < leave


func push_out(pos: Vector2, radius: float) -> Vector2:
	var out: Vector2 = pos.clamp(Vector2.ONE * radius, Vector2(w, h) - Vector2.ONE * radius)
	var lo: Vector2i = cell_of(out - Vector2.ONE * radius)
	var hi: Vector2i = cell_of(out + Vector2.ONE * radius)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var cell := Vector2i(x, y)
			if not is_solid(cell):
				continue
			var origin := Vector2(cell)
			var near: Vector2 = out.clamp(origin, origin + Vector2.ONE)
			var away: Vector2 = out - near
			var distance: float = away.length()
			if distance > 0.0:
				if distance < radius:
					out += away / distance * (radius - distance)
			else:
				var exits: Array = [Vector2(origin.x - radius, out.y),
					Vector2(origin.x + 1.0 + radius, out.y),
					Vector2(out.x, origin.y - radius), Vector2(out.x, origin.y + 1.0 + radius)]
				var best: Vector2 = exits[0]
				for candidate in exits:
					if out.distance_squared_to(candidate) < out.distance_squared_to(best):
						best = candidate
				out = best
	return out.clamp(Vector2.ONE * radius, Vector2(w, h) - Vector2.ONE * radius)
