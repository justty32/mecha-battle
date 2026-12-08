extends RefCounted
## 先驗證整筆指令，再提交變更；呼叫者保有的字典不會成為模擬狀態。

const Movement = preload("res://sim/movement.gd")
const MOVE: String = "MOVE"
const ATTACK: String = "ATTACK"
const STOP: String = "STOP"
const PLACE: String = "PLACE"
const REMOVE: String = "REMOVE"


static func apply(world, order: Dictionary) -> bool:
	if typeof(order.get("type")) != TYPE_STRING:
		return false
	match order.type:
		PLACE:
			if typeof(order.get("kind")) != TYPE_STRING or typeof(order.get("cell")) != TYPE_VECTOR2I or typeof(order.get("team")) != TYPE_INT:
				return false
			if not order.team in [-1, 0, 1] or not world.grid.can_place(order.kind, order.cell, world.units):
				return false
			world.add_building(order.kind, order.cell, order.team)
			return true
		REMOVE:
			if typeof(order.get("building_id")) != TYPE_INT:
				return false
			for building in world.buildings:
				if building.id == order.building_id:
					world.remove_building(building)
					return true
			return false
		MOVE, ATTACK, STOP:
			return _units_order(world, order)
	return false


static func _units_order(world, order: Dictionary) -> bool:
	if typeof(order.get("unit_ids")) != TYPE_ARRAY or order.unit_ids.is_empty():
		return false
	var ids: Array = order.unit_ids.duplicate()
	var seen: Dictionary = {}
	for id in ids:
		if typeof(id) != TYPE_INT or seen.has(id) or not world.units_by_id.has(id):
			return false
		if not world.units_by_id[id].alive:
			return false
		seen[id] = true
	ids.sort()
	var selected: Array = []
	for id in ids:
		selected.append(world.units_by_id[id])
	var slots: Dictionary = {}
	if order.type == MOVE:
		if typeof(order.get("pos")) != TYPE_VECTOR2:
			return false
		if not order.pos.is_finite() or not world.grid.in_bounds(world.grid.cell_of(order.pos)):
			return false
		slots = Movement.assign_slots(world, selected, order.pos)
		if slots.size() != selected.size():
			return false
	elif order.type == ATTACK:
		if order.has("auto_chase") and typeof(order.auto_chase) != TYPE_BOOL:
			return false
		if typeof(order.get("target_id")) != TYPE_INT or not world.units_by_id.has(order.target_id):
			return false
		var target = world.units_by_id[order.target_id]
		if not target.alive:
			return false
		for unit in selected:
			if unit.team == target.team:
				return false
	for unit in selected:
		unit.stop()
		if order.type == MOVE:
			unit.order = {"type": MOVE, "pos": slots[unit.id]}
			Movement.repath(world, unit, slots[unit.id])
		elif order.type == ATTACK:
			unit.order = {"type": ATTACK, "target_id": order.target_id}
			if order.get("auto_chase", false) == true:
				unit.order["auto_chase"] = true
			unit.target_id = order.target_id
			# 射程內不必尋路；追擊在下一個 tick 處理。
			unit.goal = world.units_by_id[order.target_id].pos
	return true
