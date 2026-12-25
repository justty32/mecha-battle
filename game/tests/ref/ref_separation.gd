extends RefCounted
## 測試專用的慢版對照：加速前（7ab0371）的原樣，每台比每台。不要跟著 sim/ 改快；規則真的改了才照改。
## 單位推擠：圓對格、圓對圓；所有配對以單位 id 的既有順序處理。

const Layers = preload("res://sim/layers.gd")


static func step(world) -> void:
	# 兩輪圓對格、圓對圓修正；不讓推擠把單位送進牆裡。
	for _round in range(2):
		for unit in world.units:
			if unit.alive and not _fixed(unit):
				unit.pos = Layers.grid_of(world, unit).push_out(unit.pos, unit.radius)
		for i in range(world.units.size()):
			for j in range(i + 1, world.units.size()):
				_resolve_pair(world, world.units[i], world.units[j])


## 推不動的：升降中，或不動單位；重疊時全由對方讓開。
static func _fixed(unit: Variant) -> bool:
	return unit.anchored or Layers.shifting(unit)


static func _resolve_pair(world, a, b) -> void:
	if not a.alive or not b.alive or not Layers.shares(a, b):
		return
	if _fixed(a) and _fixed(b):
		return
	var away: Vector2 = a.pos - b.pos
	var distance: float = away.length()
	var overlap: float = a.radius + b.radius - distance
	if overlap <= 0.0:
		return
	var normal: Vector2 = away / distance if distance > 0.0 else Vector2.LEFT
	var share_a: float = 0.5
	var share_b: float = 0.5
	if _fixed(a):
		share_a = 0.0
		share_b = 1.0
	elif _fixed(b):
		share_a = 1.0
		share_b = 0.0
	elif a.team == b.team:
		var moving_a: bool = not a.order.is_empty()
		var moving_b: bool = not b.order.is_empty()
		if moving_a != moving_b:
			var mover: float = world.cfg.move.push_mover if world.cfg.friendly_push else 1.0
			var idle: float = world.cfg.move.push_idle if world.cfg.friendly_push else 0.0
			share_a = mover if moving_a else idle
			share_b = idle if moving_a else mover
		elif not moving_a and not world.cfg.friendly_push:
			return
	_safe_shift(world, a, normal * overlap * share_a)
	_safe_shift(world, b, -normal * overlap * share_b)


static func _safe_shift(world, unit, shift: Vector2) -> void:
	if _fixed(unit):
		return
	var grid: Variant = Layers.grid_of(world, unit)
	var next: Vector2 = grid.push_out(unit.pos + shift, unit.radius)
	if not grid.circle_hits_solid(next, unit.radius) and grid.segment_clear(unit.pos, next, unit.radius):
		unit.pos = next
