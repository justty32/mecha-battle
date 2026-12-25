extends RefCounted
## 稀疏格旗標；界外一律實心。座標與距離皆以格計。
## 淨空表（clearance.gd）只用來跳過附近沒有建築的精確檢查，每個答案都和逐格查相同。

const Clearance = preload("res://sim/clearance.gd")
## 淨空的保守餘量：遠大於座標的浮點誤差，少跳一點不影響答案。
const SLIP: float = 0.01

var w: int
var h: int
var cfg: Dictionary
var solid: Dictionary = {}
var blocks_fire: Dictionary = {}
var cover: Dictionary = {}
var occupant: Dictionary = {}
## 第一次用到才建；空的＝還沒建。
var clear: PackedByteArray = PackedByteArray()
## 上一條不通的線段被哪一格擋住；拉直路徑時相鄰的線段多半被同一格擋，先問它。
var blocker: Vector2i = Vector2i(-1, -1)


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


## 從 pos 往任何方向（各軸）移動這麼遠，半徑 radius 的圓碰到的格都沒有建築也不出界；負的＝沒把握。
func room(pos: Vector2, radius: float) -> float:
	var x: int = floori(pos.x)
	var y: int = floori(pos.y)
	if x < 0 or y < 0 or x >= w or y >= h:
		return -1.0
	if clear.is_empty():
		clear = Clearance.build(w, h, occupant)
	return clear[y * w + x] - 1 - radius - SLIP


## 圓從 a 掃到 b 確定碰不到有建築的格；false＝沒把握，要逐格查。
func open(a: Vector2, b: Vector2, radius: float) -> bool:
	var travel: Vector2 = b - a
	var far: float = maxf(absf(travel.x), absf(travel.y))
	var free: float = room(a, radius)
	if free >= far:
		return true
	var done: float = 0.0
	while free > 0.5:
		done += free
		free = room(a + travel * (done / far), radius)
		if free >= far - done:
			return true
	return false


func circle_hits_solid(pos: Vector2, radius: float) -> bool:
	if not pos.is_finite():
		return true
	if room(pos, radius) >= 0.0:
		return false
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
				if not clear.is_empty():
					Clearance.stamp(clear, w, h, at, Rect2i(0, 0, w, h))
			else:
				solid.erase(at)
				blocks_fire.erase(at)
				cover.erase(at)
				occupant.erase(at)
				if not clear.is_empty():
					Clearance.lift(clear, w, h, at, occupant)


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


## 線段上沒有擋火的格。
func fire_clear(a: Vector2, b: Vector2) -> bool:
	if open(a, b, 0.0):
		return true
	for cell in segment_cells(a, b):
		if blocks_fire.get(cell, false):
			return false
	return true


## 圓從 a 直線走到 b 都不碰實心格。淨空大的地方整段跳過，靠近建築的地方才一格一格精確查；
## 會碰到的取樣點與格必在沒跳過的段裡，所以答案和整段逐點查相同。
func segment_clear(a: Vector2, b: Vector2, radius: float) -> bool:
	if not a.is_finite() or not b.is_finite():
		return false
	var travel: Vector2 = b - a
	var far: float = maxf(absf(travel.x), absf(travel.y))
	var samples: int = 0
	var done: float = 0.0
	while true:
		var free: float = room(a + travel * (done / far) if done > 0.0 else a, radius)
		if free >= far - done:
			return true
		if free > 0.5:
			done += free
			continue
		if samples == 0:
			samples = maxi(1, ceili(a.distance_to(b) / float(cfg.move.segment_sample)))
		var till: float = minf(far, done + 1.0)
		if not _stretch_clear(a, b, radius, samples, done / far if far > 0.0 else 0.0, till / far if far > 0.0 else 1.0):
			return false
		if till >= far:
			return true
		done = till
	return true


## 上次擋路的那一格也擋住這一條：true 就等於 segment_clear 會是 false；false＝不知道。
func same_blocker(a: Vector2, b: Vector2, radius: float) -> bool:
	var reach: Vector2 = Vector2.ONE * radius
	var lo: Vector2 = a.min(b) - reach
	var hi: Vector2 = a.max(b) + reach
	return blocker.x >= floori(lo.x) and blocker.y >= floori(lo.y) and blocker.x <= floori(hi.x) and blocker.y <= floori(hi.y) \
		and _sweeps_cell(a, b, blocker, radius) and is_solid(blocker)


## 線段 [from, till]（0–1）這一段：附近的實心格用連續掃掠查（擋住的多半在這裡就知道），取樣點再逐點查。
func _stretch_clear(a: Vector2, b: Vector2, radius: float, samples: int, from: float, till: float) -> bool:
	var start: Vector2 = a.lerp(b, from)
	var end: Vector2 = a.lerp(b, till)
	var reach: Vector2 = Vector2.ONE * (radius + SLIP)
	var lo: Vector2i = cell_of(start.min(end) - reach).max(cell_of(a.min(b) - Vector2.ONE * radius))
	var hi: Vector2i = cell_of(start.max(end) + reach).min(cell_of(a.max(b) + Vector2.ONE * radius))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var cell := Vector2i(x, y)
			if is_solid(cell) and _sweeps_cell(a, b, cell, radius):
				blocker = cell
				return false
	for i in range(maxi(0, floori(from * samples)), mini(samples, ceili(till * samples)) + 1):
		if circle_hits_solid(a.lerp(b, float(i) / samples), radius):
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
	var wide: float = b.x - a.x
	if is_zero_approx(wide):
		if a.x <= lo.x or a.x >= hi.x:
			return false
	else:
		var first: float = (lo.x - a.x) / wide
		var last: float = (hi.x - a.x) / wide
		enter = maxf(enter, minf(first, last))
		leave = minf(leave, maxf(first, last))
		if enter >= leave:
			return false
	var tall: float = b.y - a.y
	if is_zero_approx(tall):
		return a.y > lo.y and a.y < hi.y
	var top: float = (lo.y - a.y) / tall
	var bottom: float = (hi.y - a.y) / tall
	return maxf(enter, minf(top, bottom)) < minf(leave, maxf(top, bottom))


func push_out(pos: Vector2, radius: float) -> Vector2:
	if room(pos, radius) >= 0.0:
		return pos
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
