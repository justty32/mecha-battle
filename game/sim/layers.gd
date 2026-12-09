extends RefCounted
## 分層規則集中於此；高度僅由整數升降進度推導。


static func count(cfg: Dictionary) -> int:
	return cfg.get("layer_alts", [0.0]).size()


static func valid_alts(raw: Variant, max_count: int, z_min: float = 0.0, z_max: float = INF) -> Array:
	if not raw is Array or raw.is_empty() or raw.size() > max_count:
		return [z_min]
	var alts: Array = []
	for value in raw:
		if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
			return [z_min]
		var altitude: float = float(value)
		if not is_finite(altitude) or altitude > z_max:
			return [z_min]
		if alts.is_empty():
			if altitude != z_min:
				return [z_min]
		elif altitude <= float(alts.back()):
			return [z_min]
		alts.append(altitude)
	return alts


static func reaches(cfg: Dictionary, kind: String, k: int) -> bool:
	return k == 0 or cfg.buildings[kind].height > cfg.layer_alts[k]


static func grid_of(world: Variant, unit: Variant) -> Variant:
	if count(world.cfg) == 1:
		return world.grids[0]
	return world.grids[mini(unit.layer, unit.layer_to)]


static func path_of(world: Variant, unit: Variant) -> Variant:
	return world.pathfinders[mini(unit.layer, unit.layer_to)]


static func shifting(unit: Variant) -> bool:
	return unit.shift_left > 0


static func shares(a: Variant, b: Variant) -> bool:
	return maxi(mini(a.layer, a.layer_to), mini(b.layer, b.layer_to)) <= mini(maxi(a.layer, a.layer_to), maxi(b.layer, b.layer_to))


static func dist(a: Variant, b: Variant) -> float:
	var delta: float = a.alt - b.alt
	if delta == 0.0:
		return a.pos.distance_to(b.pos)
	return sqrt(a.pos.distance_squared_to(b.pos) + delta * delta)


static func fire_layer(a: Variant, b: Variant) -> int:
	return maxi(a.layer, b.layer)


static func can_engage(world: Variant, a: Variant, b: Variant) -> bool:
	return a.layer == b.layer or world.cfg.layers.cross_fire


static func can_shift(world: Variant, unit: Variant, to: int) -> bool:
	return to >= 0 and to < count(world.cfg) and not world.grids[to].circle_hits_solid(unit.pos, unit.radius)


static func begin(world: Variant, unit: Variant, to: int) -> bool:
	if shifting(unit) or not can_shift(world, unit, to):
		return false
	unit.layer_to = to
	unit.shift_left = int(world.cfg.layers.shift_ticks) * absi(to - unit.layer)
	return true


static func tick(world: Variant, unit: Variant) -> bool:
	unit.prev_alt = unit.alt
	if not shifting(unit):
		return false
	unit.shift_left -= 1
	if unit.shift_left == 0:
		unit.layer = unit.layer_to
		unit.alt = float(world.cfg.layer_alts[unit.layer])
		unit.path_epoch = -1
	else:
		var total: int = int(world.cfg.layers.shift_ticks) * absi(unit.layer_to - unit.layer)
		var progress: float = 1.0 - float(unit.shift_left) / float(total)
		unit.alt = lerpf(world.cfg.layer_alts[unit.layer], world.cfg.layer_alts[unit.layer_to], progress)
	return shifting(unit)
