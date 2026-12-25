extends RefCounted
## AI 方自己放招：照招的清單順序，放第一個放得出的，一次想只放一招。
## 各台依 id 錯開想的 tick；enemy_mode＝hold 時照放，跟開火一樣。

const Combat = preload("res://sim/combat.gd")
const Layers = preload("res://sim/layers.gd")
const Skills = preload("res://sim/skills.gd")


static func step(world) -> void:
	var every: int = world.cfg.ai.think_ticks
	for unit in world.units:
		if unit.alive and not unit.skills.is_empty() and world.tick % every == unit.id % every and world.controls(unit.team) == "ai":
			_think(world, unit)


static func _think(world, unit) -> void:
	for entry in unit.skills:
		var target = _nearest(world, unit, entry.id)
		if target == null or _carries(world.cfg.skills[entry.id], target):
			continue
		var request: Dictionary = {"type": "SKILL", "unit_ids": [unit.id], "skill": entry.id}
		match world.cfg.skills[entry.id].aim:
			"unit": request["target_id"] = target.id
			"point": request["pos"] = target.pos
		if world.submit(request):
			return


## 這招現在放得到的最近敵人；同距取 id 小。
static func _nearest(world, unit, skill_id: String):
	var skill: Dictionary = world.cfg.skills[skill_id]
	if not skill.parts.any(func(part) -> bool: return part.who in ["enemy", "all"]):
		return null
	var nearest = null
	var best: float = INF
	for enemy in Combat.visible_enemies(world, unit):
		var distance: float = Layers.dist(unit, enemy)
		if distance < best and _covers(world, unit, skill, enemy) and Skills.can_cast(world, unit, skill_id, enemy.id, enemy.pos) == "":
			nearest = enemy
			best = distance
	return nearest


## can_cast 對地點與自己不看敵人，這裡補：圓只打自己這一層；瞄地點要看得到；瞄自己要在圈內。
static func _covers(world, unit, skill: Dictionary, enemy) -> bool:
	if skill.aim == "unit":
		return true
	if enemy.layer != unit.layer or Layers.shifting(enemy):
		return false
	if skill.aim == "point":
		return Combat.fire_clear(world, unit.pos, enemy.pos, unit.layer)
	return skill.parts.any(func(part) -> bool:
		return part.who in ["enemy", "all"] and unit.pos.distance_to(enemy.pos) <= part.shape.get("circle", 0.0))


## 目標身上已有這招直接給的狀態（區域裡面的不算）。
static func _carries(skill: Dictionary, target) -> bool:
	return skill.parts.any(func(part) -> bool:
		return part.who != "self" and part.do.any(func(op) -> bool: return op.op == "status" and target.statuses.has(op.id)))
