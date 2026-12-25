extends RefCounted
## AI 方自己放招：照招的清單順序，放第一個放得出的，一次想只放一招。
## 各台依 id 錯開想的 tick；enemy_mode＝hold 時照放，跟開火一樣。

const Combat = preload("res://sim/combat.gd")
const Layers = preload("res://sim/layers.gd")
const Skills = preload("res://sim/skills.gd")
## 快篩的餘量，遠大於浮點誤差；留下來的仍做原本的精確判斷。
const LOOSE: float = 1.0001


static func step(world) -> void:
	var every: int = world.cfg.ai.think_ticks
	for unit in world.units:
		if unit.alive and not unit.skills.is_empty() and world.tick % every == unit.id % every and world.controls(unit.team) == "ai":
			_think(world, unit)


static func _think(world, unit) -> void:
	for entry in unit.skills:
		var target = _nearest(world, unit, entry.id)
		if target == null:
			continue
		var request: Dictionary = {"type": "SKILL", "unit_ids": [unit.id], "skill": entry.id}
		match world.cfg.skills[entry.id].aim:
			"unit": request["target_id"] = target.id
			"point": request["pos"] = target.pos
		if world.submit(request):
			return


## 這招現在放得到、身上還沒有這招狀態的最近敵人；同距取 id 小。
static func _nearest(world, unit, skill_id: String):
	var skill: Dictionary = world.cfg.skills[skill_id]
	if not skill.parts.any(func(part) -> bool: return part.who in ["enemy", "all"]):
		return null
	# 冷卻中、靈能不夠：不管瞄誰都放不出來，不必掃敵人。
	if Skills.ready(world, unit, skill_id) != "":
		return null
	var nearest = null
	var best: float = INF
	var limit: float = _reach(skill) * LOOSE
	limit *= limit
	for enemy in Combat.visible_enemies(world, unit):
		if unit.pos.distance_squared_to(enemy.pos) > limit:
			continue
		var distance: float = Layers.dist(unit, enemy)
		if distance < best and not _carries(skill, enemy) and _covers(world, unit, skill, enemy) and Skills.can_cast(world, unit, skill_id, enemy.id, enemy.pos) == "":
			nearest = enemy
			best = distance
	return nearest


## 平面上超過這麼遠一定放不到，先篩掉：瞄人瞄地看射程，瞄自己看最大的圈。
static func _reach(skill: Dictionary) -> float:
	if skill.aim in ["unit", "point"]:
		return skill.range
	var widest: float = 0.0
	for part in skill.parts:
		widest = maxf(widest, part.shape.get("circle", 0.0))
	return widest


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
