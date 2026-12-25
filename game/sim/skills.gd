extends RefCounted
## 靈能與技能：下令當下驗證、扣靈能、掛冷卻；下一次 step 才生效。
## 指令 {type:"SKILL", unit_ids:[一台], skill, target_id 或 pos}；只接受剛好一台，多台同放由呼叫端各送一筆。
## 事件：{type:"skill", id, skill, from, to, target_id, hits, points}，hits＝打到的單位 id，連鎖照跳的順序，
##   points＝它們當時的位置（打死的已不在 world.units，畫面靠這個）；
##   {type:"fizzle", id, skill}＝目標已死，靈能不退。

const Combat = preload("res://sim/combat.gd")
const Effects = preload("res://sim/effects.gd")
const Layers = preload("res://sim/layers.gd")
const Statuses = preload("res://sim/statuses.gd")

const ENERGY_EPS: float = 0.0001


static func order(world, request: Dictionary) -> bool:
	var ids: Variant = request.get("unit_ids")
	if typeof(ids) != TYPE_ARRAY or ids.size() != 1 or typeof(ids[0]) != TYPE_INT or not world.units_by_id.has(ids[0]):
		return false
	if typeof(request.get("skill")) != TYPE_STRING:
		return false
	var target_id: Variant = request.get("target_id", 0)
	var pos: Variant = request.get("pos", Vector2.INF)
	if typeof(target_id) != TYPE_INT or typeof(pos) != TYPE_VECTOR2:
		return false
	var unit = world.units_by_id[ids[0]]
	if can_cast(world, unit, request.skill, target_id, pos) != "":
		return false
	var skill: Dictionary = world.cfg.skills[request.skill]
	unit.energy = maxf(0.0, unit.energy - skill.cost)
	_entry(unit, request.skill).cd_left = _span(world, skill.cd_s)
	unit.casts.append({"skill": request.skill, "target_id": target_id if skill.aim == "unit" else 0,
		"pos": pos if skill.aim == "point" else Vector2.ZERO, "left": _span(world, skill.cast_s)})
	return true


## ""＝可以放；否則回原因碼：no_skill unplayable cooldown energy blocked aim target range sight。
## 沒瞄東西（target_id 0、pos 不是有限值）是 aim；target_id 查不到是 target。
static func can_cast(world, unit, skill_id: String, target_id: int, pos: Vector2) -> String:
	var wrong: String = ready(world, unit, skill_id)
	if wrong != "":
		return wrong
	var skill: Dictionary = world.cfg.skills[skill_id]
	match skill.aim:
		"unit": return _aim_unit(world, unit, skill, target_id)
		"point":
			if not pos.is_finite() or not world.grid.in_bounds(world.grid.cell_of(pos)):
				return "aim"
			return "" if _reaches(skill, unit.pos.distance_to(pos)) else "range"
	return ""


## can_cast 裡和瞄哪裡無關的那一半：不管瞄誰都放不出來的原因。
static func ready(world, unit, skill_id: String) -> String:
	var entry: Dictionary = _entry(unit, skill_id)
	if entry.is_empty() or not unit.alive:
		return "no_skill"
	if not Effects.playable(world.cfg, skill_id):
		return "unplayable"
	var skill: Dictionary = world.cfg.skills[skill_id]
	if entry.cd_left > 0:
		return "cooldown"
	if unit.energy + ENERGY_EPS < skill.cost:
		return "energy"
	if Layers.shifting(unit) or (not unit.statuses.is_empty() and Statuses.blocked(unit)):
		return "blocked"
	return ""


static func step(world) -> void:
	for unit in world.units:
		if not unit.alive:
			continue
		unit.energy = minf(unit.energy_max, unit.energy + unit.energy_regen)
		for entry in unit.skills:
			entry.cd_left = maxi(0, entry.cd_left - 1)
	for unit in world.units:
		var waiting: Array = []
		for cast in unit.casts:
			# 施法者可能死在這一步的前面，剩下的招作廢。
			if not unit.alive:
				break
			if cast.left > 0:
				cast.left -= 1
				waiting.append(cast)
			else:
				_resolve(world, unit, cast)
		unit.casts = waiting


static func _aim_unit(world, unit, skill: Dictionary, target_id: int) -> String:
	if target_id == 0:
		return "aim"
	var target = world.units_by_id.get(target_id)
	var source: Dictionary = {"team": unit.team, "unit_id": unit.id}
	# 對自己的 part 不挑目標，不拿來判斷。
	if target == null or not target.alive or not skill.parts.any(func(part) -> bool:
			return part.who != "self" and Effects.matches(world, part.who, source, target)):
		return "target"
	if not Layers.can_engage(world, unit, target) or not _reaches(skill, Layers.dist(unit, target)):
		return "range"
	return "" if Combat.fire_clear(world, unit.pos, target.pos, Layers.fire_layer(unit, target)) else "sight"


static func _reaches(skill: Dictionary, distance: float) -> bool:
	return distance >= skill.get("min_range", 0.0) and distance <= skill.range


static func _resolve(world, unit, cast: Dictionary) -> void:
	var skill: Dictionary = world.cfg.skills[cast.skill]
	var target = null
	var to: Vector2 = cast.pos if skill.aim == "point" else unit.pos
	if skill.aim == "unit":
		target = world.units_by_id.get(cast.target_id)
		if target == null or not target.alive:
			world.events.append({"type": "fizzle", "id": unit.id, "skill": cast.skill})
			return
		to = target.pos
	# 事件先放，死亡事件才會排在後面；hits 隨著各 part 補上。
	var hits: Array = []
	var points: Array = []
	world.events.append({"type": "skill", "id": unit.id, "skill": cast.skill, "from": unit.pos, "to": to,
		"target_id": cast.target_id, "hits": hits, "points": points})
	for part in skill.parts:
		var at_self: bool = part.get("at", "aim") == "self"
		var source: Dictionary = {"team": unit.team, "unit_id": unit.id, "skill": cast.skill,
			"layer": unit.layer if at_self or target == null else target.layer}
		# 只放區域的 part 當下沒打到誰。
		if part.do.any(func(op) -> bool: return op.op != "zone"):
			for hit in Effects.pick(world, part.shape, part.who, source, unit.pos if at_self else to, target):
				if not hits.has(hit.id):
					hits.append(hit.id)
					points.append(hit.pos)
		Effects.run_part(world, part, source, to, target)


static func _entry(unit, skill_id: String) -> Dictionary:
	for entry in unit.skills:
		if entry.id == skill_id:
			return entry
	return {}


## 秒換 tick；0 秒就是 0，Effects.ticks 最少回 1。
static func _span(world, seconds: float) -> int:
	return 0 if seconds <= 0.0 else Effects.ticks(world, seconds)
