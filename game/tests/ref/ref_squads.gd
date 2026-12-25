extends RefCounted
## 測試專用的慢版對照：加速前（7ab0371）的原樣。
## 小隊＝機甲之上的標籤＋查表；不影響任何單位的行動順序。
## world.squads：squad_id(int) → 存活成員 id（升序）；world.next_squad_id 從 1 起遞增、不重用。


const Movement = preload("res://tests/ref/ref_movement.gd")


## 編隊：有效標籤（int 或非空 String）依「陣營:標籤」併隊，否則自成一隊。
static func enroll(world, unit, label: Variant, keys: Dictionary) -> void:
	var valid: bool = typeof(label) == TYPE_INT or (typeof(label) == TYPE_STRING and not label.is_empty())
	var key: String = ""
	var sid: int = 0
	if valid:
		key = "%d:%s" % [unit.team, str(label)]
		if keys.has(key):
			sid = keys[key]
	if sid == 0:
		sid = world.next_squad_id
		world.next_squad_id += 1
		world.squads[sid] = []
		if valid:
			keys[key] = sid
	unit.squad_id = sid
	world.squads[sid].append(unit.id)


## 單位陣亡移出名冊；隊空則刪除該隊。不產生事件。
static func bury(world, unit) -> void:
	if not world.squads.has(unit.squad_id):
		return
	var members: Array = world.squads[unit.squad_id]
	members.erase(unit.id)
	if members.is_empty():
		world.squads.erase(unit.squad_id)


## MOVE 落點分配：多隊且有多台隊時走小隊方塊陣形，否則與 Movement.assign_slots 完全相同。
static func assign(world, selected: Array, center: Vector2, layer: int = 0) -> Dictionary:
	var groups: Dictionary = {}
	var max_size: int = 0
	for unit in selected:
		if not groups.has(unit.squad_id):
			groups[unit.squad_id] = []
		groups[unit.squad_id].append(unit)
		max_size = maxi(max_size, groups[unit.squad_id].size())
	var order: Array = groups.keys()
	order.sort()
	if order.size() <= 1 or max_size <= 1:
		return Movement.assign_slots(world, selected, center, layer)
	var spacing: float = world.cfg.move.formation_spacing
	var r: int = 0
	while (2 * r + 1) * (2 * r + 1) < max_size:
		r += 1
	var block: float = (2 * r + 1) * spacing + world.cfg.move.squad_gap
	var radius: float = 0.0
	for unit in selected:
		radius = maxf(radius, unit.radius)
	var anchors: Array = Movement.formation_slots(world, center, order.size(), block, radius, layer)
	if anchors.size() < order.size():
		return Movement.assign_slots(world, selected, center, layer)
	var centroids: Dictionary = {}
	for sid in order:
		var sum: Vector2 = Vector2.ZERO
		for unit in groups[sid]:
			sum += unit.pos
		centroids[sid] = sum / groups[sid].size()
	var anchor_of: Dictionary = _pair_anchors(order, centroids, anchors)
	var result: Dictionary = {}
	for sid in order:
		var members: Array = groups[sid]
		var part: Dictionary = Movement.assign_slots(world, members, anchor_of[sid], layer)
		if part.size() != members.size():
			return Movement.assign_slots(world, selected, center, layer)
		result.merge(part)
	var points: Array = result.values()
	for i in range(points.size()):
		for j in range(i + 1, points.size()):
			if points[i].distance_to(points[j]) < spacing * 0.5:
				return Movement.assign_slots(world, selected, center, layer)
	return result


## 隊質心與錨點的貪婪配對（嚴格 <，平手取先出現者）。
static func _pair_anchors(order: Array, centroids: Dictionary, anchors: Array) -> Dictionary:
	var available: Array = order.duplicate()
	var free: Array = anchors.duplicate()
	var paired: Dictionary = {}
	while not free.is_empty() and not available.is_empty():
		var best_group: int = 0
		var best_anchor: int = 0
		var distance: float = INF
		for i in range(available.size()):
			for j in range(free.size()):
				var candidate: float = centroids[available[i]].distance_squared_to(free[j])
				if candidate < distance:
					distance = candidate
					best_group = i
					best_anchor = j
		paired[available[best_group]] = free[best_anchor]
		available.remove_at(best_group)
		free.remove_at(best_anchor)
	return paired
