extends RefCounted
## 測試專用的慢版對照：加速前（7ab0371）的原樣，每台比每台。不要跟著 sim/ 改快；規則真的改了才照改。
## 行為只經 submit 下令；同距離保留 id 較小的候選。

const Combat = preload("res://tests/ref/ref_combat.gd")
const Layers = preload("res://sim/layers.gd")


static func step(world) -> void:
	for unit in world.units:
		if not unit.alive:
			continue
		var control: String = world.controls(unit.team)
		var hold: bool = control == "ai" and world.cfg.enemy_mode == "hold"
		if hold or (unit.order.get("auto_chase", false) and not world.cfg.auto_chase):
			if not unit.order.is_empty():
				world.submit({"type": "STOP", "unit_ids": [unit.id]})
			if hold:
				continue
		if control == "ai" and world.cfg.enemy_mode == "advance":
			if world.tick % int(world.cfg.ai.think_ticks) == 0:
				_advance(world, unit)
		elif control != "none" and world.cfg.auto_chase and unit.order.is_empty():
			var enemy = _nearest_enemy(world, unit, world.cfg.combat.chase_range)
			if enemy != null:
				world.submit({"type": "ATTACK", "unit_ids": [unit.id], "target_id": enemy.id, "auto_chase": true})


static func _nearest_enemy(world, unit, reach: float):
	var nearest = null
	var best: float = reach * reach
	for enemy in Combat.visible_enemies(world, unit):
		var distance: float = unit.pos.distance_squared_to(enemy.pos)
		if distance <= best and (nearest == null or distance < best):
			nearest = enemy
			best = distance
	return nearest


static func _advance(world, unit) -> void:
	var enemy = _nearest_enemy(world, unit, INF)
	var best: float = unit.pos.distance_squared_to(enemy.pos) if enemy != null else INF
	var objective: Dictionary = {}
	for point in world.points if not unit.anchored else []:
		# 自己與盟友的點都不用去搶。
		if point.owner != -1 and not world.hostile(unit.team, point.owner):
			continue
		var distance: float = unit.pos.distance_squared_to(point.pos)
		if distance < best:
			objective = point
			best = distance
	if not objective.is_empty():
		var at_capture_layer: bool = Layers.count(world.cfg) == 1 or (unit.layer == world.cfg.layers.capture_layer and not Layers.shifting(unit))
		if unit.pos.distance_to(objective.pos) <= objective.radius and at_capture_layer:
			if not unit.order.is_empty():
				world.submit({"type": "STOP", "unit_ids": [unit.id]})
		elif unit.order.get("type", "") != "MOVE" or unit.order.get("pos") != objective.pos:
			var order: Dictionary = {"type": "MOVE", "unit_ids": [unit.id], "pos": objective.pos}
			if Layers.count(world.cfg) > 1:
				order["layer"] = world.cfg.layers.capture_layer
			world.submit(order)
	elif enemy != null:
		if unit.order.get("type", "") != "ATTACK" or unit.order.get("target_id") != enemy.id:
			world.submit({"type": "ATTACK", "unit_ids": [unit.id], "target_id": enemy.id})
