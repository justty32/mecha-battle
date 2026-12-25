extends RefCounted
## 靈能、狀態、區域、放招長什麼樣，2D、3D 共用：這裡只算「圖塊」，draw_ground.gd 與 powers3d.gd 各自畫出來。
## 圖塊＝{c, top, layers, r, h, main, yaw}：c 是 Vector3(x, 高度, y)，top＝疊放次序，layers 寫法見 data/power_looks.gd，
##   用 polys() 展開成 [多邊形, 顏色] 清單，由下往上疊；一閃而過的效果直接帶 polys。長度都是格。
## 顏色只從 data/elements.gd 查：招看道途的第一個元素，狀態看第一個標籤（標籤與元素同名）；查不到是白色。

const Elements = preload("res://data/elements.gd")
const D3 = preload("res://data/defs3d.gd")
const Looks = preload("res://data/power_looks.gd")
const Proj = preload("res://view/projection.gd")

static var _tables: Dictionary = Elements.data()
static var _look: Dictionary = D3.data()["powers"]
static var _shapes: Dictionary = Looks.data()

const CARD_UP := Vector3(0.0, 0.9, -0.43)  # 身上的薄片朝遊戲鏡頭斜立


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


static func is_frozen(unit) -> bool:
	var mods: Variant = unit.get("mods")
	return mods != null and mods.has("act") and mods.act[1] == 0.0


static func zone_seconds(cfg: Dictionary, zone: Dictionary) -> String:
	return str(ceili(float(zone.left) / float(cfg.tick_hz)))


static func zone_center(cfg: Dictionary, zone: Dictionary) -> Vector3:
	var alts: Array = cfg.get("layer_alts", [0.0])
	return _at(zone.pos, float(alts[clampi(int(zone.get("layer", 0)), 0, alts.size() - 1)]))


## 血條 hp_area 下面那條；沒有靈能的回空陣列。每項 {area, color}。
static func energy_bar(unit, hp_area: Rect2) -> Array:
	var maximum: Variant = unit.get("energy_max")
	if maximum == null or maximum <= 0.0:
		return []
	var area: Rect2 = Rect2(hp_area.position + Vector2(0.0, hp_area.size.y),
		Vector2(hp_area.size.x, maxf(2.0, hp_area.size.y * _look.energy_h)))
	var out: Array = [{"area": area, "color": _look.energy_bg}]
	area.size.x *= clampf(float(unit.energy) / float(maximum), 0.0, 1.0)
	if area.has_area():
		out.append({"area": area, "color": _look.energy_fg})
	return out


## 貼著地面、畫在機體下面的：區域、狀態記號、選招時的射程與範圍。
static func ground(world, aim: Dictionary, alpha: float) -> Array:
	var out: Array = []
	var zones: Variant = world.get("zones")
	for zone in zones if zones != null else []:
		out.append(_circle(zone_center(world.cfg, zone), zone.r, zone_color(world.cfg, zone), _look.zone_fill, 0))
	for unit in world.units:
		var newest: String = newest_status(world.cfg, unit)
		if newest != "" and unit.alive:
			out.append(_mark(world, unit, newest, "ground", alpha, 1))
	if not aim.is_empty():
		_aim(out, world, aim, alpha)
	return out


## 地面只畫一個記號：不能動的優先（最要緊），再來剩最久的；同分取先列出的。
static func newest_status(cfg: Dictionary, unit) -> String:
	var best: String = ""
	var most: float = -1.0
	var statuses: Variant = unit.get("statuses")
	for id in statuses if statuses != null else {}:
		var act: Array = _row(cfg, "statuses", id).get("mods", {}).get("act", [0.0, 1.0])
		var left: float = float(statuses[id].left) + (1.0e9 if act[1] == 0.0 else 0.0)
		if left > most:
			most = left
			best = id
	return best


static func _mark(world, unit, id: String, part: String, alpha: float, top: int) -> Dictionary:
	var row: Dictionary = _shapes.marks.get(id, _shapes.mark_default)
	if not row.has(part):
		return {}
	var yaw: float = 0.0
	if part == "ground" and row.has("turn_s"):
		yaw = deg_to_rad(row.turn) * floorf(world.tick / (row.turn_s * world.cfg.tick_hz))
	return {"c": _at(Proj.unit_pos(unit, alpha), Proj.unit_alt(unit, alpha)), "top": top, "layers": row[part],
		"r": unit.radius, "h": unit.height, "main": status_color(world.cfg, id), "yaw": yaw}


static func _circle(center: Vector3, r: float, color: Color, fill: float, top: int) -> Dictionary:
	var sides: int = clampi(roundi(r * 12.0), 24, 72)
	var layers: Array = [{"arcs": sides, "sweep": 1.0, "r": 1.0, "w": _look.edge_w, "color": "main", "ink": 0.03}]
	if fill > 0.0:
		layers.push_front({"sides": sides, "r": 1.0, "color": "main", "alpha": fill})
	return {"c": center, "top": top, "layers": layers, "r": r, "h": 0.0, "main": color, "yaw": 0.0}


static func _aim(out: Array, world, aim: Dictionary, alpha: float) -> void:
	var skill: Dictionary = _row(world.cfg, "skills", aim.skill)
	var color: Color = skill_color(world.cfg, aim.skill) if aim.get("why", "") == "" else _look.aim_bad
	var caster = world.units_by_id.get(aim.get("caster", 0))
	var alt: float = 0.0
	if caster != null:
		alt = Proj.unit_alt(caster, alpha)
		if skill.get("range", 0.0) > 0.0:
			out.append(_circle(_at(Proj.unit_pos(caster, alpha), alt), skill.range, color, 0.0, 2))
	var r: float = area_radius(skill)
	if r > 0.0 and aim.get("pos") is Vector2:
		out.append(_circle(_at(aim.pos, alt), r, color, _look.aim_fill, 2))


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


## 把 skill、fizzle 事件變成要播一小段時間的效果；別的事件回空陣列。位置在事件當下就定下來。
static func effects_of(world, event: Dictionary) -> Array:
	if not event.type in ["skill", "fizzle"]:
		return []
	var caster = world.units_by_id.get(event.id)
	var base: Dictionary = {"color": skill_color(world.cfg, event.skill), "r": 0.5, "status": "", "seed": hash(event)}
	if event.type == "fizzle":
		return [] if caster == null else [_effect("puff", [_at(caster.pos, Proj.unit_alt(caster, 1.0))], base)]
	var target = world.units_by_id.get(event.get("target_id", 0))
	var alt: float = 0.0 if caster == null else Proj.unit_alt(caster, 1.0)
	var from: Vector3 = _at(event.from, alt)
	var to: Vector3 = _at(event.to, alt if target == null else Proj.unit_alt(target, 1.0))
	if target != null:
		base.r = target.radius
	var out: Array = []
	for part in _row(world.cfg, "skills", event.skill).get("parts", [{"shape": {"target": 1}, "do": []}]):
		if part.shape.has("circle"):
			out.append(_effect("wave", [from if part.get("at", "aim") == "self" else to], base.merged({"r": part.shape.circle}, true)))
		elif part.shape.has("chain"):
			# 打死的已不在 world.units，位置只看事件的 points。
			var hits: Array = event.get("points", []).map(func(p: Vector2) -> Vector3: return _at(p, to.y))
			out.append(_effect("chain", [from] + (hits if not hits.is_empty() else [to]), base))
		else:
			var given: Array = part.do.filter(func(op: Dictionary) -> bool: return op.op == "status")
			out.append(_effect("needle", [from, to], base.merged({"status": "" if given.is_empty() else given[0].id}, true)))
	return out


static func _effect(kind: String, points: Array, base: Dictionary) -> Dictionary:
	return base.merged({"kind": kind, "points": points, "left": _shapes[kind].life_s})


static func age(effects: Array, delta: float) -> Array:
	for effect in effects:
		effect.left -= delta
	return effects.filter(func(effect: Dictionary) -> bool: return effect.left > 0.0)


## 畫在機體上面的：狀態在身上的件（每種都留）、凍結的冰殼、放招效果。
static func top(world, effects: Array, alpha: float) -> Array:
	var out: Array = []
	for unit in world.units:
		var statuses: Variant = unit.get("statuses")
		if not unit.alive or statuses == null:
			continue
		for id in statuses:
			out.append(_mark(world, unit, id, "body", alpha, 3))
		if is_frozen(unit):
			out.append({"c": _at(Proj.unit_pos(unit, alpha), Proj.unit_alt(unit, alpha)), "top": 3, "layers": [{"shell": _look.ice_k, "w": _look.ice_w, "alpha": _look.ice_fill}],
				"r": unit.radius, "h": unit.height, "main": _look.ice, "yaw": 0.0})
	for effect in effects:
		var polys: Array = []
		Casts.draw(polys, effect, _shapes, status_color)
		out.append({"c": Vector3.ZERO, "top": 4, "polys": polys, "yaw": 0.0})
	return out.filter(func(piece: Dictionary) -> bool: return not piece.is_empty())
