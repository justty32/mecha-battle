extends RefCounted
## 固定步長移動；所有配對以單位 id 的既有順序處理，推擠在 separation.gd，找鄰居在 neighbors.gd。

const Layers = preload("res://sim/layers.gd")
const Separation = preload("res://sim/separation.gd")
const Statuses = preload("res://sim/statuses.gd")
const Neighbors = preload("res://sim/neighbors.gd")
const Pairing = preload("res://sim/pairing.gd")
const Combat = preload("res://sim/combat.gd")


static func formation_slots(world, center: Vector2, count: int, spacing: float, radius: float, layer: int = 0) -> Array:
	var slots: Array = []
	var grid: Variant = world.grids[layer]
	var rings: int = ceili(maxf(grid.w, grid.h) / spacing)
	for ring in range(rings + 1):
		for y in range(-ring, ring + 1):
			# 只走外圈：上下兩邊整排，中間只有頭尾。
			for x in range(-ring, ring + 1, 1 if absi(y) == ring else 2 * ring):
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
	var people := PackedVector2Array()
	for unit in selected:
		people.append(unit.pos)
	var pairs: PackedInt32Array = Pairing.greedy(people, PackedVector2Array(slots))
	var assigned: Dictionary = {}
	for k in range(0, pairs.size(), 2):
		assigned[selected[pairs[k]].id] = slots[pairs[k + 1]]
	return assigned


static func repath(world, unit, destination: Vector2) -> void:
	if unit.anchored:
		unit.stop()
		return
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
	var units: Array = world.units
	var near: Neighbors = world.near
	for unit in units:
		if unit.alive:
			Layers.tick(world, unit)
	near.gather(world)
	var velocities := PackedVector2Array()
	velocities.resize(units.size())
	for i in range(units.size()):
		var unit = units[i]
		unit.prev_pos = unit.pos
		if unit.alive and not unit.order.is_empty():
			velocities[i] = _velocity(world, unit, i)
	_advance(world, velocities)
	Separation.step(world)
	for i in range(units.size()):
		if units[i].alive and not units[i].order.is_empty():
			_finish(world, units[i], i)


## 照速度走一步；會撞牆就留在原地。升降都決定完了，走動方框在這裡算。
static func _advance(world, velocities: PackedVector2Array) -> void:
	var units: Array = world.units
	var near: Neighbors = world.near
	near.room.resize(units.size())
	for i in range(units.size()):
		near.settle_room(world, i)
		var velocity: Vector2 = velocities[i]
		if velocity == Vector2.ZERO:
			continue
		var unit = units[i]
		var next: Vector2 = unit.pos + velocity * world.dt
		var room: float = near.room[i]
		if (absf(next.x - unit.pos.x) <= room and absf(next.y - unit.pos.y) <= room) or Layers.grid_of(world, unit).segment_clear(unit.pos, next, unit.radius):
			near.pos[i] = next
		if not velocity.is_zero_approx():
			unit.facing = velocity.angle()
	near.follow(world)


static func _velocity(world, unit, index: int) -> Vector2:
	if unit.order.is_empty():
		return Vector2.ZERO
	if not unit.statuses.is_empty() and Statuses.blocked(unit):
		return Vector2.ZERO
	if unit.anchored:
		_hold(world, unit)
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
	if not unit.statuses.is_empty():
		speed = Statuses.mod(unit, "speed", speed)
	var direction: Vector2 = offset.normalized()
	var velocity: Vector2 = direction * minf(speed, offset.length() / world.dt)
	if unit.path_i == unit.path.size() - 1:
		velocity *= minf(1.0, offset.length() / float(world.cfg.move.slow_radius))
	return _avoid(world, index, velocity, direction, offset.length(), speed).limit_length(speed)


## 避讓：看得到的鄰居照 id 序一台一台加進速度（小數相加的先後會影響結果）。
static func _avoid(world, index: int, velocity: Vector2, direction: Vector2, ahead: float, speed: float) -> Vector2:
	var near: Neighbors = world.near
	var units: Array = world.units
	var pos: PackedVector2Array = near.pos
	var rad: PackedFloat64Array = near.rad
	var margin: float = world.cfg.move.sep_margin
	var slow: float = world.cfg.move.slow_radius
	var layered: bool = world.grids.size() > 1
	var at: Vector2 = pos[index]
	var radius: float = rad[index]
	var side := Vector2(-direction.y, direction.x)
	for i in near.around(index):
		var away: Vector2 = at - pos[i]
		var distance: float = away.length()
		var reach: float = radius + rad[i] + margin
		var forward: float = direction.dot(-away)
		var blocking: bool = forward > 0.0 and forward <= ahead and absf(side.dot(away)) < reach and distance < reach + slow
		if distance >= reach and not blocking:
			continue
		var other = units[i]
		if layered and not Layers.shares(units[index], other):
			continue
		if distance < reach:
			var normal: Vector2 = away / distance if distance > 0.0 else Vector2.RIGHT
			if distance == 0.0 and index > i:
				normal = -normal
			velocity += normal * speed * (1.0 - distance / reach)
		# 面對面或遇到待命單位時靠右繞行，打破完全對稱的停滯。
		if blocking and (other.anchored or other.order.is_empty() or direction.dot((other.goal - pos[i]).normalized()) < 0.0):
			velocity += side * speed * (1.0 - distance / (reach + slow))
	return velocity


## 不動單位只留得住 ATTACK：朝向目標、等它進射程；其他命令直接取消。
static func _hold(world, unit) -> void:
	var target = world.units_by_id.get(unit.target_id)
	if unit.order.type != "ATTACK" or target == null or not target.alive:
		unit.stop()
	else:
		unit.facing = unit.pos.angle_to_point(target.pos)


static func _can_descend(world: Variant, unit: Variant, to: int) -> bool:
	# 當下位置在目標層非實心，且在目標層找得到通往命令目的地的路才降。
	# 否則繼續平移、下 tick 重試，避免降在牆的另一側被困。
	return Layers.can_shift(world, unit, to) and not world.pathfinders[to].find_path(unit.pos, unit.order.pos, unit.radius).is_empty()


static func _can_attack(world, unit, target) -> bool:
	return Combat.in_range(world, unit, target) and Combat.fire_clear(world, unit.pos, target.pos, Layers.fire_layer(unit, target))


## 目的地已經有別台站著。
static func _occupied(world, unit, index: int) -> bool:
	var pos: PackedVector2Array = world.near.pos
	var rad: PackedFloat64Array = world.near.rad
	var goal: Vector2 = unit.goal
	for i in range(pos.size()):
		if goal.distance_to(pos[i]) < rad[i] and i != index and world.units[i].alive and Layers.shares(unit, world.units[i]):
			return true
	return false


static func _finish(world, unit, index: int) -> void:
	if unit.anchored or unit.order.is_empty() or Layers.shifting(unit):
		return
	# 被凍住不算卡住，命令留著解凍後接著做。
	if not unit.statuses.is_empty() and Statuses.blocked(unit):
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
		if not arrived and distance < world.cfg.move.arrive_occupied:
			arrived = _occupied(world, unit, index)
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
