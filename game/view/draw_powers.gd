extends RefCounted
## 靈能、狀態、區域、放招長什麼樣，2D、3D 共用：這裡只算「圖塊」，兩個視圖各自畫出來。
## 圖塊的長度都是格，座標是 Vector3(x, 高度, y)：
##   seg {a, b, w}、ring {c, r, w}、disc {c, r}、box {c, size, yaw}；都帶 color，top＝疊在上層的次序。
## 顏色只從 data/elements.gd 查：招看道途的第一個元素，狀態看第一個標籤（標籤與元素同名）；查不到是白色。

const Elements = preload("res://data/elements.gd")
const D3 = preload("res://data/defs3d.gd")
const Proj = preload("res://view/projection.gd")
const Shapes = preload("res://view/shapes.gd")

static var _tables: Dictionary = Elements.data()
static var _look: Dictionary = D3.data()["powers"]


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


## 貼著地面、畫在機體下面的：區域、狀態環、選招時的射程與範圍。
static func ground(world, aim: Dictionary, alpha: float) -> Array:
	var out: Array = []
	var zones: Variant = world.get("zones")
	for zone in zones if zones != null else []:
		var color: Color = zone_color(world.cfg, zone)
		var center: Vector3 = zone_center(world.cfg, zone)
		out.append(_disc(center, zone.r, Color(color, _look.zone_fill)))
		out.append(_ring(center, zone.r, _look.edge_w, color))
	for unit in world.units:
		var statuses: Variant = unit.get("statuses")
		if statuses == null or not unit.alive:
			continue
		var r: float = unit.radius * _look.status_r
		for id in statuses:
			out.append(_ring(_at(Proj.unit_pos(unit, alpha), Proj.unit_alt(unit, alpha)), r, _look.status_w, status_color(world.cfg, id)))
			r += _look.status_gap
	if not aim.is_empty():
		_aim(out, world, aim, alpha)
	return out


static func _aim(out: Array, world, aim: Dictionary, alpha: float) -> void:
	var skill: Dictionary = _row(world.cfg, "skills", aim.skill)
	var color: Color = skill_color(world.cfg, aim.skill) if aim.get("why", "") == "" else _look.aim_bad
	var caster = world.units_by_id.get(aim.get("caster", 0))
	var alt: float = 0.0
	if caster != null:
		alt = Proj.unit_alt(caster, alpha)
		if skill.get("range", 0.0) > 0.0:
			out.append(_ring(_at(Proj.unit_pos(caster, alpha), alt), skill.range, _look.edge_w, color))
	var r: float = area_radius(skill)
	if r > 0.0 and aim.get("pos") is Vector2:
		out.append(_disc(_at(aim.pos, alt), r, Color(color, _look.aim_fill)))
		out.append(_ring(_at(aim.pos, alt), r, _look.edge_w, color))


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
	var base: Dictionary = {"left": _look.life_s, "color": skill_color(world.cfg, event.skill)}
	var caster = world.units_by_id.get(event.id)
	if event.type == "fizzle":
		return [] if caster == null else [base.merged({"kind": "puff", "points": [_body(caster)], "color": _look.fizzle}, true)]
	var from: Vector3 = _at(event.from, _look.body_h) if caster == null else _at(event.from, _body(caster).y)
	var target = world.units_by_id.get(event.get("target_id", 0))
	var to: Vector3 = _at(event.to, from.y if target == null else _body(target).y)
	var out: Array = []
	for part in _row(world.cfg, "skills", event.skill).get("parts", [{"shape": {"target": 1}}]):
		if part.shape.has("circle"):
			var center: Vector3 = from if part.get("at", "aim") == "self" else to
			center.y = 0.0 if caster == null else Proj.unit_alt(caster, 1.0)
			out.append(base.merged({"kind": "ring", "points": [center], "r": part.shape.circle}))
		elif part.shape.has("chain"):
			var points: Array = [from]
			for id in event.get("hits", []):
				if world.units_by_id.has(id):
					points.append(_body(world.units_by_id[id]))
			# 打到的全死了：至少還看得到打向哪裡。
			if points.size() == 1:
				points.append(to)
			out.append(base.merged({"kind": "chain", "points": points}))
		else:
			out.append(base.merged({"kind": "beam", "points": [from, to]}))
	return out


static func age(effects: Array, delta: float) -> Array:
	for effect in effects:
		effect.left -= delta
	return effects.filter(func(effect: Dictionary) -> bool: return effect.left > 0.0)


## 畫在機體上面的：凍結的冰殼、放招效果。
static func top(world, effects: Array, alpha: float) -> Array:
	var out: Array = []
	for unit in world.units:
		if unit.alive and is_frozen(unit):
			var size: Vector3 = Vector3(unit.radius * 2.0, unit.height, unit.radius * 2.0) * _look.ice_k
			var center: Vector3 = _at(Proj.unit_pos(unit, alpha), Proj.unit_alt(unit, alpha) + size.y * 0.5)
			out.append({"t": "box", "c": center, "size": size, "yaw": -unit.facing, "w": _look.ice_w,
				"color": Color(_look.ice, _look.ice_fill), "edge": _look.ice, "top": 1})
	for effect in effects:
		_effect(out, effect)
	return out


static func _effect(out: Array, effect: Dictionary) -> void:
	var t: float = 1.0 - effect.left / _look.life_s
	# 淡出分幾階：3D 材質按顏色快取，連續變化會無限長大。
	var fade: float = ceilf((1.0 - t * t) * _look.fade_steps) / _look.fade_steps
	var color: Color = Color(effect.color, fade)
	var points: Array = effect.points
	match effect.kind:
		"beam":
			_glow(out, points[0], points[1], _look.beam_w, color)
			_burst(out, points[1], _look.burst_r * (0.5 + 0.5 * t), 8, color)
		"chain":
			for i in range(1, points.size()):
				var bolt: Array = _jagged(points[i - 1], points[i])
				for k in range(1, bolt.size()):
					_glow(out, bolt[k - 1], bolt[k], _look.bolt_w, color)
				_burst(out, points[i], _look.burst_r * 0.5, 5, color)
		"ring":
			var r: float = effect.r * lerpf(0.3, 1.0, sqrt(t))
			out.append(_disc(points[0], r, Color(color, fade * _look.zone_fill)).merged({"top": 1}, true))
			out.append(_ring(points[0], r, _look.wave_w, color).merged({"top": 2}, true))
			out.append(_ring(points[0], r, _look.wave_w * 0.35, Color(1.0, 1.0, 1.0, fade)).merged({"top": 3}, true))
		"puff":
			for i in range(6):
				var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0)
				var side: float = _look.puff * (1.0 - 0.5 * t)
				out.append({"t": "box", "c": points[0] + way * _look.puff * (0.7 + t) + Vector3.UP * t * 0.5,
					"size": Vector3.ONE * side, "yaw": i * 0.7, "color": color, "top": 1})


## 亮色外層加白芯，任何底色上都看得到。
static func _glow(out: Array, a: Vector3, b: Vector3, w: float, color: Color) -> void:
	out.append({"t": "seg", "a": a, "b": b, "w": w, "color": color, "top": 2})
	out.append({"t": "seg", "a": a, "b": b, "w": w * 0.35, "color": Color(1.0, 1.0, 1.0, color.a), "top": 3})


static func _burst(out: Array, center: Vector3, r: float, spikes: int, color: Color) -> void:
	for i in range(spikes):
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 0.25) / spikes)
		_glow(out, center + way * r * 0.2, center + way * r, _look.bolt_w, color)


## 水平方向左右折，俯視才看得出是鋸齒；頭尾準準落在兩點上。
static func _jagged(a: Vector3, b: Vector3) -> Array:
	var steps: int = maxi(4, roundi(a.distance_to(b) * _look.jag_per_cell))
	var side: Vector3 = (b - a).cross(Vector3.UP).normalized() * _look.jag
	var out: Array = [a]
	for i in range(1, steps):
		out.append(a.lerp(b, float(i) / steps) + side * (1.0 if i % 2 == 0 else -1.0) * (1.0 if i % 3 == 0 else 0.6))
	out.append(b)
	return out


static func _at(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)


static func _body(unit) -> Vector3:
	return _at(unit.pos, Proj.unit_alt(unit, 1.0) + unit.height * 0.6)


static func _disc(center: Vector3, r: float, color: Color) -> Dictionary:
	return {"t": "disc", "c": center, "r": r, "color": color, "top": 0}


static func _ring(center: Vector3, r: float, w: float, color: Color) -> Dictionary:
	return {"t": "ring", "c": center, "r": r, "w": w, "color": color, "top": 0}


## 圖塊 → 2D 圖元（shapes.gd 的寫法）。
static func flat(pieces: Array, proj) -> Array:
	var out: Array = []
	var px: float = proj.cfg.cell_px * proj.zoom
	for piece in pieces:
		var width: float = maxf(1.0, piece.get("w", 0.0) * px)
		match piece.t:
			"seg":
				out.append(Shapes.line(_flat(proj, piece.a), _flat(proj, piece.b), piece.color, width))
			"ring", "disc":
				var points: PackedVector2Array = Shapes.ellipse(_flat(proj, piece.c), Vector2(1.0, proj.ky) * piece.r * px, proj.cfg.ellipse_points)
				out.append(Shapes.poly(points, piece.color) if piece.t == "disc" else Shapes.poly(points, Color.TRANSPARENT, piece.color, width))
			"box":
				var half: Vector3 = piece.size * 0.5
				var from: Vector2 = _flat(proj, piece.c + Vector3(-half.x, half.y, -half.z))
				var area: Rect2 = Rect2(from, _flat(proj, piece.c + Vector3(half.x, -half.y, half.z)) - from)
				var outline: Dictionary = Shapes.rect(area, piece.color, piece.get("edge", Color.TRANSPARENT))
				outline["width"] = width
				out.append(outline)
	return out


static func _flat(proj, point: Vector3) -> Vector2:
	return proj.project(Vector2(point.x, point.z), point.y)
