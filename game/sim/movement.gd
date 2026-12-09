extends RefCounted
## 固定步長移動；所有配對與推擠以單位 id 的既有順序處理。

const Layers = preload("res://sim/layers.gd")


static func formation_slots(world, center: Vector2, count: int, spacing: float, radius: float, layer: int = 0) -> Array:
	var slots: Array = []
	var grid: Variant = world.grids[layer]
	var rings: int = ceili(maxf(grid.w, grid.h) / spacing)
	for ring in range(rings + 1):
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var point: Vector2 = center + Vector2(x, y) * spacing
				if not grid.circle_hits_solid(point, radius):
					slots.append(point)
					if slots.size() == count:
						return slots
	return slots


static func assign_slots(world, selected: Array, center: Vector2, layer: int = 0) -> Dictionary:
	if selected.size() == 1:
		return {selected[0].id: center}
	var radius: float = 0.0
	for unit in selected:
		radius = maxf(radius, unit.radius)
	var slots: Array = formation_slots(world, center, selected.size(), world.cfg.move.formation_spacing, radius, layer)
	var available: Array = selected.duplicate()
	var assigned: Dictionary = {}
	while not slots.is_empty() and not available.is_empty():
		var best_unit: int = 0
		var best_slot: int = 0
		var distance: float = INF
		for i in range(available.size()):
			for j in range(slots.size()):
				var candidate: float = available[i].pos.distance_squared_to(slots[j])
				if candidate < distance:
					distance = candidate
					best_unit = i
					best_slot = j
		assigned[available[best_unit].id] = slots[best_slot]
		available.remove_at(best_unit)
		slots.remove_at(best_slot)
	return assigned


static func repath(world, unit, destination: Vector2) -> void:
	unit.path = Layers.path_of(world, unit).find_path(unit.pos, destination, unit.radius)
	unit.path_i = 0
	unit.path_epoch = world.path_epoch
	unit.last_repath_tick = world.tick
	unit.last_target_pos = destination
	if unit.path.is_empty():
		if _rising(unit):
			unit.goal = destination
		else:
			unit.stop()
	else:
		unit.goal = unit.path[unit.path.size() - 1]


static func _rising(unit: Variant) -> bool:
	return unit.layer_to > unit.layer or (unit.order.get("type", "") == "MOVE" and int(unit.order.get("layer", unit.layer)) > unit.layer)


static func step(world) -> void:
	var velocities: Dictionary = {}
	for unit in world.units:
		if unit.alive:
			Layers.tick(world, unit)
	for unit in world.units:
		unit.prev_pos = unit.pos
		if unit.alive:
			velocities[unit.id] = _velocity(world, unit)
	for unit in world.units:
		if not unit.alive:
			continue
		var velocity: Vector2 = velocities[unit.id]
		var next: Vector2 = unit.pos + velocity * world.dt
		if Layers.grid_of(world, unit).segment_clear(unit.pos, next, unit.radius):
			unit.pos = next
		if not velocity.is_zero_approx():
			unit.facing = velocity.angle()
	# 兩輪圓對格、圓對圓修正；不讓推擠把單位送進牆裡。
	for _round in range(2):
		for unit in world.units:
			if unit.alive and not Layers.shifting(unit):
				unit.pos = Layers.grid_of(world, unit).push_out(unit.pos, unit.radius)
		for i in range(world.units.size()):
			for j in range(i + 1, world.units.size()):
				_resolve_pair(world, world.units[i], world.units[j])
	for unit in world.units:
		if unit.alive:
			_finish(world, unit)


static func _velocity(world, unit) -> Vector2:
	if unit.order.is_empty():
		return Vector2.ZERO
	if unit.order.type == "LAYER":
		if not Layers.shifting(unit) and (unit.layer == unit.order.layer or not Layers.begin(world, unit, unit.order.layer)):
			unit.stop()
		return Vector2.ZERO
	if unit.order.type == "MOVE" and not Layers.shifting(unit):
		var to_layer: int = int(unit.order.get("layer", unit.layer))
		if to_layer > unit.layer and not Layers.begin(world, unit, to_layer):
			unit.stop()
			return Vector2.ZERO
		if to_layer < unit.layer and _can_descend(world, unit, to_layer):
			Layers.begin(world, unit, to_layer)
			unit.path_epoch = -1
	if unit.order.type == "ATTACK":
		var target = world.units_by_id.get(unit.target_id)
		if target == null or not target.alive:
			unit.stop()
			return Vector2.ZERO
		unit.facing = unit.pos.angle_to_point(target.pos)
		if _can_attack(world, unit, target):
			unit.path = PackedVector2Array()
			unit.path_i = 0
			return Vector2.ZERO
		if unit.path.is_empty() or unit.path_epoch != world.path_epoch or world.tick - unit.last_repath_tick >= world.cfg.move.repath_ticks or unit.last_target_pos.distance_to(target.pos) > world.cfg.move.repath_target_move:
			repath(world, unit, target.pos)
	elif unit.path_epoch != world.path_epoch:
		repath(world, unit, unit.order.pos)
	if unit.order.is_empty() or unit.path_i >= unit.path.size():
		return Vector2.ZERO
	while unit.path_i < unit.path.size() - 1 and unit.pos.distance_to(unit.path[unit.path_i]) < world.cfg.move.waypoint_reach:
		# 提早轉彎仍需通行檢查，避免在牆角削掉必要的轉折。
		if not Layers.grid_of(world, unit).segment_clear(unit.pos, unit.path[unit.path_i + 1], unit.radius):
			break
		unit.path_i += 1
	var offset: Vector2 = unit.path[unit.path_i] - unit.pos
	var speed: float = unit.speed
	if world.cfg.suppression_enabled and unit.suppression > world.cfg.suppression.threshold:
		speed *= world.cfg.suppression.speed_mult
	var direction: Vector2 = offset.normalized()
	var velocity: Vector2 = direction * minf(speed, offset.length() / world.dt)
	if unit.path_i == unit.path.size() - 1:
		velocity *= minf(1.0, offset.length() / float(world.cfg.move.slow_radius))
	for other in world.units:
		if other == unit or not other.alive or not Layers.shares(unit, other):
			continue
		var away: Vector2 = unit.pos - other.pos
		var distance: float = away.length()
		var reach: float = unit.radius + other.radius + world.cfg.move.sep_margin
		if distance < reach:
			var normal: Vector2 = away / distance if distance > 0.0 else Vector2.RIGHT
			if distance == 0.0 and unit.id > other.id:
				normal = -normal
			velocity += normal * speed * (1.0 - distance / reach)
		# 面對面或遇到待命單位時靠右繞行，打破完全對稱的停滯。
		var look_ahead: float = reach + world.cfg.move.slow_radius
		var side := Vector2(-direction.y, direction.x)
		var forward: float = direction.dot(-away)
		if distance < look_ahead and forward > 0.0 and forward <= offset.length() and absf(side.dot(away)) < reach:
			var other_direction: Vector2 = (other.goal - other.pos).normalized()
			if other.order.is_empty() or direction.dot(other_direction) < 0.0:
				velocity += side * speed * (1.0 - distance / look_ahead)
	return velocity.limit_length(speed)


static func _can_descend(world: Variant, unit: Variant, to: int) -> bool:
	# 當下位置在目標層非實心，且在目標層找得到通往命令目的地的路才降。
	# 否則繼續平移、下 tick 重試，避免降在牆的另一側被困。
	return Layers.can_shift(world, unit, to) and not world.pathfinders[to].find_path(unit.pos, unit.order.pos, unit.radius).is_empty()


static func _can_attack(world, unit, target) -> bool:
	if not Layers.can_engage(world, unit, target):
		return false
	var distance: float = Layers.dist(unit, target)
	var in_range: bool = false
	for weapon in unit.weapons:
		var rule: Dictionary = world.cfg.weapons[weapon.kind]
		if distance >= rule.min_range and distance <= rule.range:
			in_range = true
	if not in_range:
		return false
	if world.cfg.buildings_block_fire:
		var grid: Variant = world.grids[Layers.fire_layer(unit, target)]
		for cell in grid.segment_cells(unit.pos, target.pos):
			if grid.blocks_fire.get(cell, false):
				return false
	return true


static func _resolve_pair(world, a, b) -> void:
	if not a.alive or not b.alive or not Layers.shares(a, b):
		return
	if Layers.shifting(a) and Layers.shifting(b):
		return
	var away: Vector2 = a.pos - b.pos
	var distance: float = away.length()
	var overlap: float = a.radius + b.radius - distance
	if overlap <= 0.0:
		return
	var normal: Vector2 = away / distance if distance > 0.0 else Vector2.LEFT
	var share_a: float = 0.5
	var share_b: float = 0.5
	if Layers.shifting(a):
		share_a = 0.0
		share_b = 1.0
	elif Layers.shifting(b):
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
	if Layers.shifting(unit):
		return
	var grid: Variant = Layers.grid_of(world, unit)
	var next: Vector2 = grid.push_out(unit.pos + shift, unit.radius)
	if not grid.circle_hits_solid(next, unit.radius) and grid.segment_clear(unit.pos, next, unit.radius):
		unit.pos = next


static func _finish(world, unit) -> void:
	if unit.order.is_empty() or Layers.shifting(unit):
		return
	if unit.order.type == "LAYER":
		if unit.layer == unit.order.layer:
			unit.stop()
		return
	if unit.order.type == "ATTACK":
		var target = world.units_by_id.get(unit.target_id)
		if target != null and target.alive:
			unit.facing = unit.pos.angle_to_point(target.pos)
			if _can_attack(world, unit, target):
				unit.stuck_ticks = 0
				unit.stuck_distance = 0.0
				return
	else:
		var distance: float = unit.pos.distance_to(unit.goal)
		var arrived: bool = distance < world.cfg.move.arrive_eps
		if distance < world.cfg.move.arrive_occupied:
			for other in world.units:
				if other != unit and other.alive and Layers.shares(unit, other) and other.pos.distance_to(unit.goal) < other.radius:
					arrived = true
		if arrived:
			var destination_layer: int = unit.order.get("layer", unit.layer)
			if destination_layer < unit.layer and Layers.begin(world, unit, destination_layer):
				return
			unit.stop()
			return
	unit.stuck_ticks += 1
	unit.stuck_distance += unit.prev_pos.distance_to(unit.pos)
	if unit.stuck_ticks >= world.cfg.move.stuck_ticks:
		if unit.stuck_distance < world.cfg.move.stuck_dist:
			if unit.stuck_retries > 0:
				unit.stop()
				return
			unit.stuck_retries += 1
			repath(world, unit, unit.last_target_pos if unit.order.type == "ATTACK" else unit.order.pos)
		else:
			unit.stuck_retries = 0
		unit.stuck_ticks = 0
		unit.stuck_distance = 0.0
