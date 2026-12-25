extends RefCounted
## 小隊＝機甲之上的標籤＋查表；不影響任何單位的行動順序。
## world.squads：squad_id(int) → 存活成員 id（升序）；world.next_squad_id 從 1 起遞增、不重用。


const Movement = preload("res://sim/movement.gd")
const Pairing = preload("res://sim/pairing.gd")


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
	# 有任兩個落點太近就退回；每點只要問已放進去的裡面最近的那個。
	var placed := AStar2D.new()
	for point: Vector2 in result.values():
		var closest: int = placed.get_closest_point(point)
		if closest >= 0 and placed.get_point_position(closest).distance_to(point) < spacing * 0.5:
			return Movement.assign_slots(world, selected, center, layer)
		placed.add_point(placed.get_point_count(), point)
	return result


## 隊質心與錨點的貪婪配對（嚴格 <，平手取先出現者）。
static func _pair_anchors(order: Array, centroids: Dictionary, anchors: Array) -> Dictionary:
	var people := PackedVector2Array(order.map(func(sid: int) -> Vector2: return centroids[sid]))
	var pairs: PackedInt32Array = Pairing.greedy(people, PackedVector2Array(anchors))
	var paired: Dictionary = {}
	for k in range(0, pairs.size(), 2):
		paired[order[pairs[k]]] = anchors[pairs[k + 1]]
	return paired
