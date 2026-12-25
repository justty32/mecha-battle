extends RefCounted
## 效果：找出打到誰、把動詞落到單位身上。技能、狀態、地面區域都經過這裡。
## WORDS 是「程式已經會做的字」唯一一份；多做一個就加一個，資料表檢查器也讀它。
## ops 是效果動詞清單，寫法見 data/skills.gd。source＝{team, unit_id, skill, layer}；team −1＝不屬於任何一方。

const Combat = preload("res://sim/combat.gd")
const Layers = preload("res://sim/layers.gd")
const Statuses = preload("res://sim/statuses.gd")
const Zones = preload("res://sim/zones.gd")

const WORDS := {
	"動詞": ["damage", "status", "zone"],
	"形狀": ["target", "circle", "chain"],
	"數值": ["speed", "cooldown", "act"],
	"條件": ["stay_s", "ally_within"],
}
## 每個動詞看得懂的欄；帶了別的欄（例如會走的區域 trail_s）就是還沒做。
const KEYS := {
	"damage": ["op", "if", "amount", "element"],
	"status": ["op", "if", "id", "dur_s"],
	"zone": ["op", "r", "dur_s", "every_s", "do"],
}
## 動詞寫在哪裡，能用哪些動詞、哪些條件。
const PLACES := {
	"skill": {"ops": ["damage", "status", "zone"], "ifs": []},
	"zone": {"ops": ["damage", "status"], "ifs": ["stay_s"]},
	"status": {"ops": ["damage"], "ifs": ["ally_within"]},
}


static func ticks(world, seconds: float) -> int:
	return maxi(1, roundi(seconds * world.cfg.tick_hz))


## 這招用到的字、欄與狀態是不是全都做了；沒做完的招可以帶，但放不出來。
static func playable(cfg: Dictionary, skill_id: String) -> bool:
	var skill: Dictionary = cfg.get("skills", {}).get(skill_id, {})
	if skill.is_empty() or skill.cast_s > 0.0 or skill.aim == "dir":
		return false
	for part in skill.parts:
		if part.has("if") or not part.shape.keys()[0] in WORDS["形狀"] or not ops_ok(cfg, part.do, "skill"):
			return false
	return true


## place＝PLACES 的鍵。
static func ops_ok(cfg: Dictionary, ops: Array, place: String) -> bool:
	for op in ops:
		if not op.op in PLACES[place].ops:
			return false
		for key in op:
			if not key in KEYS[op.op]:
				return false
		for condition in op.get("if", {}):
			if not condition in PLACES[place].ifs:
				return false
		if op.op == "zone" and not ops_ok(cfg, op.do, "zone"):
			return false
		if op.op == "status" and not _status_ok(cfg, op.id):
			return false
	return true


static func _status_ok(cfg: Dictionary, status_id: String) -> bool:
	var row: Dictionary = cfg.get("statuses", {}).get(status_id, {})
	if row.is_empty() or row.stack != "refresh" or row.has("absorb") or row.has("seen_within"):
		return false
	for stat in row.get("mods", {}):
		if not stat in WORDS["數值"]:
			return false
	return ops_ok(cfg, row.get("do", []), "status")


## who（enemy、ally、all、self）算不算到這台；ally 含自己。
static func matches(world, who: String, source: Dictionary, unit) -> bool:
	match who:
		"enemy": return world.hostile(source.team, unit.team)
		"ally": return source.team == unit.team
		"self": return source.unit_id == unit.id
	return who == "all"


## 圈內的單位（id 序）：活著、同一層、沒在升降、圓心在圈裡。
static func inside(world, layer: int, center: Vector2, r: float) -> Array:
	var out: Array = []
	for unit in world.units:
		if unit.pos.distance_to(center) <= r and unit.alive and unit.layer == layer and not Layers.shifting(unit):
			out.append(unit)
	return out


## 形狀打到誰。target、circle 照 id 序；chain 照跳的順序，第一台是 target，每跳取最近、還沒打過的（同距取 id 小）。
static func pick(world, shape: Dictionary, who: String, source: Dictionary, center: Vector2, target) -> Array:
	if shape.has("circle"):
		return inside(world, source.layer, center, shape.circle).filter(func(unit) -> bool: return matches(world, who, source, unit))
	var first = world.units_by_id.get(source.unit_id) if who == "self" else target
	if first == null or not first.alive or not matches(world, who, source, first):
		return []
	var out: Array = [first]
	for _hop in range(int(shape.get("chain", 0))):
		var last = out.back()
		var next = null
		var best: float = INF
		for unit in inside(world, last.layer, last.pos, shape.r):
			var distance: float = unit.pos.distance_squared_to(last.pos)
			if distance < best and not out.has(unit) and matches(world, who, source, unit):
				next = unit
				best = distance
		if next == null:
			break
		out.append(next)
	return out


## 跑技能的一個 part。aim_pos＝瞄的地方；瞄單位時是那台現在的位置。
static func run_part(world, part: Dictionary, source: Dictionary, aim_pos: Vector2, target) -> void:
	var center: Vector2 = aim_pos
	var caster = world.units_by_id.get(source.unit_id)
	if part.get("at", "aim") == "self" and caster != null:
		center = caster.pos
	do_ops(world, part.do, part.who, source, center, pick(world, part.shape, part.who, source, center, target))


## zone 動詞放在 center，不看有沒有打到人；其餘逐台落在 targets 上。stay_s 由區域自己判過才會叫進來。
static func do_ops(world, ops: Array, who: String, source: Dictionary, center: Vector2, targets: Array) -> void:
	for op in ops:
		if op.op == "zone":
			Zones.add(world, op, who, source, center)
			continue
		for unit in targets:
			if not unit.alive or not _near_ally(world, op.get("if", {}), unit):
				continue
			match op.op:
				"damage": Combat.hurt(world, unit, op.amount)
				"status": Statuses.apply(world, unit, op.id, ticks(world, op.get("dur_s", world.cfg.statuses[op.id].dur_s)))


static func _near_ally(world, condition: Dictionary, unit) -> bool:
	if not condition.has("ally_within"):
		return true
	return inside(world, unit.layer, unit.pos, condition.ally_within).any(func(other) -> bool:
		return other != unit and other.team == unit.team)
