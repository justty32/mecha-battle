extends RefCounted
## 把世界裡的靈能、狀態、區域、選招與放招事件整理成純資料，餵給外觀檔（2D view/draw_powers.gd、3D view3d/powers3d.gd）。
## 這裡只有「是什麼、在哪裡、多大、什麼顏色、過了多久」，沒有長相；項目的寫法見外觀檔檔頭。
## 顏色只從 data/elements.gd 查：招看道途的第一個元素，狀態看第一個標籤（標籤與元素同名）；查不到是白色。

const Elements = preload("res://data/elements.gd")
const Proj = preload("res://view/projection.gd")
const SkillAim = preload("res://view/skill_aim.gd")

const LABEL_MAX_S := 99.0

static var _tables: Dictionary = Elements.data()


static func element_color(element: String) -> Color:
	return Color(_tables.elements[element].color) if _tables.elements.has(element) else Color.WHITE


static func skill_color(cfg: Dictionary, skill_id: String) -> Color:
	var path: Dictionary = _tables.paths.get(_row(cfg, "skills", skill_id).get("path", ""), {})
	var elements: Array = path.get("elements", [])
	return Color.WHITE if elements.is_empty() else element_color(elements[0])


static func status_color(cfg: Dictionary, status_id: String) -> Color:
	var tags: Array = _row(cfg, "statuses", status_id).get("tags", [])
	return Color.WHITE if tags.is_empty() else element_color(tags[0])


## 區域看它給的第一個狀態；沒給狀態就看是哪招放的。
static func zone_color(cfg: Dictionary, zone: Dictionary) -> Color:
	for op in zone.get("do", []):
		if op.op == "status":
			return status_color(cfg, op.id)
	return skill_color(cfg, zone.get("skill", ""))


static func _row(cfg: Dictionary, table: String, id: String) -> Dictionary:
	return cfg.get(table, {}).get(id, {})


## 地面的項目：區域、選招時的射程與範圍。
static func ground(world, selection, main, alpha: float) -> Array:
	var out: Array = []
	var zones: Variant = world.get("zones")
	var alts: Array = world.cfg.get("layer_alts", [0.0])
	for zone in zones if zones != null else []:
		var alt: float = float(alts[clampi(int(zone.get("layer", 0)), 0, alts.size() - 1)])
		# 場景自帶的區域等於一直在，倒數沒有意義，不寫秒數。
		var left: float = float(zone.left) / world.cfg.tick_hz
		out.append({"kind": "zone", "id": zone.get("skill", ""), "at": _at(zone.pos, alt), "r": zone.r,
			"color": zone_color(world.cfg, zone), "left": left, "label": str(ceili(left)) if left <= LABEL_MAX_S else ""})
	if not selection.aim.is_empty():
		_aim(out, world, selection, main, alpha)
	return out


## 有人能放：那台一圈。沒人能放：會這招的每台都一圈，看得出要走多近。
static func _aim(out: Array, world, selection, main, alpha: float) -> void:
	var aim: Dictionary = selection.aim
	var skill: Dictionary = _row(world.cfg, "skills", aim.skill)
	var color: Color = skill_color(world.cfg, aim.skill)
	var ready: bool = world.units_by_id.has(aim.caster)
	var alt: float = 0.0
	for id in [aim.caster] if ready else SkillAim.carriers(world, main, selection.ids, aim.skill):
		var unit = world.units_by_id[id]
		alt = Proj.unit_alt(unit, alpha)
		if skill.get("range", 0.0) > 0.0:
			out.append({"kind": "range", "id": aim.skill, "at": _at(Proj.unit_pos(unit, alpha), alt), "r": skill.range, "color": color, "ok": ready and aim.why == ""})
	var r: float = area_radius(skill)
	if r > 0.0:
		out.append({"kind": "area", "id": aim.skill, "at": _at(aim.pos, alt), "r": r, "color": color, "ok": aim.why == ""})


## 瞄的地方周圍多大一圈會受影響：圓形、每跳距離或區域半徑取最大；以自己為準的段落不算。
static func area_radius(skill: Dictionary) -> float:
	var r: float = 0.0
	for part in skill.get("parts", []):
		if part.get("at", "aim") == "self" or part.shape.has("cone"):
			continue
		r = maxf(r, maxf(part.shape.get("circle", 0.0), part.shape.get("r", 0.0)))
		for op in part.do:
			r = maxf(r, op.get("r", 0.0))
	return r


## 單位身上的狀態，一種一項；index＝這台的第幾種。
static func statuses(world, alpha: float) -> Array:
	var out: Array = []
	for unit in world.units:
		var have: Variant = unit.get("statuses")
		if have == null or not unit.alive:
			continue
		var index: int = 0
		for id in have:
			var act: Array = _row(world.cfg, "statuses", id).get("mods", {}).get("act", [0.0, 1.0])
			out.append({"kind": "status", "id": id, "at": _at(Proj.unit_pos(unit, alpha), Proj.unit_alt(unit, alpha)),
				"r": unit.radius, "h": unit.height, "yaw": unit.facing, "color": status_color(world.cfg, id),
				"index": index, "frozen": act[1] == 0.0, "left": float(have[id].left) / world.cfg.tick_hz})
			index += 1
	return out


## skill、fizzle 事件 → 一招的每個 part 一項；別的事件回空陣列。位置在事件當下就定下來，t 由視圖累加。
static func spells_of(world, event: Dictionary) -> Array:
	if not event.type in ["skill", "fizzle"]:
		return []
	var caster = world.units_by_id.get(event.id)
	var base: Dictionary = {"kind": "spell", "id": event.skill, "shape": event.type, "r": 0.5, "color": skill_color(world.cfg, event.skill), "t": 0.0}
	if event.type == "fizzle":
		return [] if caster == null else [base.merged({"points": [_body(caster)]})]
	var from: Vector3 = _at(event.from, 0.8) if caster == null else _at(event.from, _body(caster).y)
	var target = world.units_by_id.get(event.get("target_id", 0))
	var to: Vector3 = _at(event.to, from.y if target == null else _body(target).y)
	var out: Array = []
	for part in _row(world.cfg, "skills", event.skill).get("parts", [{"shape": {"target": 1}}]):
		var item: Dictionary = base.merged({"shape": part.shape.keys()[0], "points": [from, to]}, true)
		if part.shape.has("circle"):
			var center: Vector3 = from if part.get("at", "aim") == "self" else to
			center.y = 0.0 if caster == null else Proj.unit_alt(caster, 1.0)
			item.merge({"points": [center], "r": part.shape.circle}, true)
		elif part.shape.has("chain") and not event.get("points", []).is_empty():
			# 打死的已不在 world.units，位置只看事件的 points。
			item.points = [from] + event.points.map(func(p: Vector2) -> Vector3: return _at(p, to.y))
		out.append(item)
	return out


## 過了 delta 秒；超過 life_s（外觀檔的 LIFE_S）的拿掉。
static func age(spells: Array, delta: float, life_s: float) -> Array:
	for spell in spells:
		spell.t += delta
	return spells.filter(func(spell: Dictionary) -> bool: return spell.t < life_s)


static func _at(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)


static func _body(unit) -> Vector3:
	return _at(unit.pos, Proj.unit_alt(unit, 1.0) + unit.height * 0.6)
