extends RefCounted
## 單位推擠：圓對格、圓對圓；所有配對以單位 id 的既有順序處理。候選配對與「附近沒有牆」的方框來自 neighbors.gd。

const Layers = preload("res://sim/layers.gd")
const Neighbors = preload("res://sim/neighbors.gd")
## 快篩的餘量：平方距離超過半徑和平方這麼多倍，開根號後一定不重疊。
const LOOSE: float = 1.00001


static func step(world) -> void:
	var near: Neighbors = world.near
	var units: Array = world.units
	var fixed := PackedByteArray()
	var moving := PackedByteArray()
	fixed.resize(units.size())
	moving.resize(units.size())
	for i in range(units.size()):
		var unit = units[i]
		fixed[i] = 1 if unit.anchored or unit.shift_left > 0 else 0
		moving[i] = 0 if unit.order.is_empty() else 1
	# 兩輪圓對格、圓對圓修正；不讓推擠把單位送進牆裡。
	for _round in range(2):
		for i in range(units.size()):
			if fixed[i] == 1 or not units[i].alive:
				continue
			var gap: Vector2 = near.pos[i] - near.home[i]
			var room: float = near.room[i]
			if absf(gap.x) > room or absf(gap.y) > room:
				near.place(world, i, Layers.grid_of(world, units[i]).push_out(near.pos[i], near.rad[i]))
		_push_pairs(world, near, fixed, moving)
	for i in range(units.size()):
		units[i].pos = near.pos[i]


## 一輪圓對圓：i 由小到大，每個 i 的對手也由小到大。
static func _push_pairs(world, near: Neighbors, fixed: PackedByteArray, moving: PackedByteArray) -> void:
	var units: Array = world.units
	var pos: PackedVector2Array = near.pos
	var rad: PackedFloat64Array = near.rad
	var layered: bool = world.grids.size() > 1
	for i in range(units.size()):
		var rest: PackedInt32Array = near.after[i]
		while not rest.is_empty():
			var resume: int = -1
			var at: Vector2 = pos[i]
			var radius: float = rad[i]
			for j in rest:
				var reach: float = radius + rad[j]
				if at.distance_squared_to(pos[j]) > reach * reach * LOOSE:
					continue
				var away: Vector2 = at - pos[j]
				var distance: float = away.length()
				var overlap: float = reach - distance
				if overlap <= 0.0 or (fixed[i] == 1 and fixed[j] == 1):
					continue
				if layered and not Layers.shares(units[i], units[j]):
					continue
				var normal: Vector2 = away / distance if distance > 0.0 else Vector2.LEFT
				var share_a: float = 0.5
				var share_b: float = 0.5
				if fixed[i] == 1:
					share_a = 0.0
					share_b = 1.0
				elif fixed[j] == 1:
					share_a = 1.0
					share_b = 0.0
				elif units[i].team == units[j].team:
					if moving[i] != moving[j]:
						var mover: float = world.cfg.move.push_mover if world.cfg.friendly_push else 1.0
						var idle: float = world.cfg.move.push_idle if world.cfg.friendly_push else 0.0
						share_a = mover if moving[i] == 1 else idle
						share_b = idle if moving[i] == 1 else mover
					elif moving[i] == 0 and not world.cfg.friendly_push:
						continue
				var stirred: bool = false
				if fixed[i] == 0:
					stirred = _safe_shift(world, near, i, normal * overlap * share_a)
					at = pos[i]
				if fixed[j] == 0 and _safe_shift(world, near, j, -normal * overlap * share_b):
					stirred = true
				if stirred:
					# 鄰居表剛改過：重拿一次，從 j 之後接著做。
					resume = j + 1
					break
			if resume < 0:
				break
			rest = near.after[i].slice(near.after[i].bsearch(resume))


## 回傳鄰居表有沒有因此改過。
static func _safe_shift(world, near: Neighbors, i: int, shift: Vector2) -> bool:
	var from: Vector2 = near.pos[i]
	var next: Vector2 = from + shift
	var home: Vector2 = near.home[i]
	var room: float = near.room[i]
	# 起點終點都在方框裡：路上沒有牆，直接走。
	if absf(next.x - home.x) <= room and absf(next.y - home.y) <= room and absf(from.x - home.x) <= room and absf(from.y - home.y) <= room:
		near.pos[i] = next
		return false
	var grid: Variant = Layers.grid_of(world, world.units[i])
	var radius: float = near.rad[i]
	next = grid.push_out(next, radius)
	if not grid.circle_hits_solid(next, radius) and grid.segment_clear(from, next, radius):
		return near.place(world, i, next)
	return false
