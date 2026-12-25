extends RefCounted
## 靈能、狀態、區域、放招的 2D 外觀；要換長相就整支換掉，別處不用動。3D 的是 view3d/powers3d.gd，吃同一份資料。
## 入口：draw(items, proj) 回 2D 圖元；energy_bar() 是血條下那條。不記任何狀態，每幀從資料重畫。
## item（view/power_feed.gd 給的，長度是格，座標 Vector3(x, 高度, y)）都有 kind、id、r、color：
##   spell {shape: target chain circle cone fizzle, points, t＝放出後幾秒}；status {at, h, yaw, index, frozen, left}；
##   zone {at, left, label＝要寫在中間的秒數，空的就不寫}；range、area {at, ok}（選招時的射程與範圍）。left 是剩餘秒數。
## 某招、某狀態要自己的樣子：在 _spell、_status 的 match 加一條 id；沒寫的走預設。

const Shapes = preload("res://view/shapes.gd")

const LIFE_S := 0.35
const BAD := Color("ff4a3a")
const ENERGY := Color("35d0ff")


static func draw(items: Array, proj) -> Array:
	var out: Array = []
	for item in items:
		match item.kind:
			"spell": _spell(out, item, proj)
			"status": _status(out, item, proj)
			"zone":
				out.append(_ring(proj, item.at, item.r, item.color, 3.0, 0.28))
				var label: String = item.label
				out.append(Shapes.text_at(_flat(proj, item.at) + Vector2(-5.0 * label.length(), 6.0), label, 18))
			"range": out.append(_ring(proj, item.at, item.r, item.color if item.ok else BAD, 2.0 if item.ok else 1.0))
			"area": out.append(_ring(proj, item.at, item.r, item.color if item.ok else BAD, 2.0, 0.15))
	return out


## 血條 hp_area 下面那條；沒有靈能的回空陣列。每項 {area, color}。
static func energy_bar(unit, hp_area: Rect2) -> Array:
	var maximum: Variant = unit.get("energy_max")
	if maximum == null or maximum <= 0.0:
		return []
	var area: Rect2 = Rect2(hp_area.position + Vector2(0.0, hp_area.size.y), Vector2(hp_area.size.x, maxf(2.0, hp_area.size.y * 0.75)))
	var out: Array = [{"area": area, "color": Color(0.0, 0.0, 0.0, 0.6)}]
	area.size.x *= clampf(float(unit.energy) / float(maximum), 0.0, 1.0)
	if area.has_area():
		out.append({"area": area, "color": ENERGY})
	return out


static func _spell(out: Array, item: Dictionary, proj) -> void:
	var k: float = item.t / LIFE_S
	var color: Color = Color(item.color, 1.0 - k * k)
	match item.id:
		_:
			match item.shape:
				"circle": out.append(_ring(proj, item.points[0], item.r * lerpf(0.3, 1.0, sqrt(k)), color, 4.0, 0.2 * color.a))
				"fizzle": out.append(_ring(proj, item.points[0], lerpf(0.2, 0.6, k), Color(Color.GRAY, color.a), 1.0, 0.5 * color.a))
				"chain":
					for i in range(1, item.points.size()):
						var bolt: Array = zigzag(item.points[i - 1], item.points[i])
						for j in range(1, bolt.size()):
							_beam(out, proj, bolt[j - 1], bolt[j], color)
				_:
					_beam(out, proj, item.points[0], item.points[-1], color)
					out.append(_ring(proj, item.points[-1], lerpf(0.2, 0.8, k), color, 3.0, 0.4 * color.a))


static func _status(out: Array, item: Dictionary, proj) -> void:
	match item.id:
		_:
			out.append(_ring(proj, item.at, item.r * 1.7 + 0.2 * item.index, item.color, 3.0))
			if item.frozen:
				var top: Vector2 = _flat(proj, item.at + Vector3(-item.r, item.h, -item.r) * 1.15)
				var end: Vector2 = _flat(proj, item.at + Vector3(item.r, 0.0, item.r) * 1.15)
				var shell: Dictionary = Shapes.rect(Rect2(top, end - top), Color(0.9, 0.98, 1.0, 0.35), Color(0.9, 0.98, 1.0))
				shell["width"] = 2.0
				out.append(shell)


static func _beam(out: Array, proj, a: Vector3, b: Vector3, color: Color) -> void:
	out.append(Shapes.line(_flat(proj, a), _flat(proj, b), Color(color, color.a * 0.5), 9.0))
	out.append(Shapes.line(_flat(proj, a), _flat(proj, b), Color(1.0, 1.0, 1.0, color.a), 2.5))


static func _ring(proj, at: Vector3, r: float, color: Color, width: float, fill: float = 0.0) -> Dictionary:
	var radii: Vector2 = Vector2(1.0, proj.ky) * r * proj.cfg.cell_px * proj.zoom
	return Shapes.poly(Shapes.ellipse(_flat(proj, at), radii, proj.cfg.ellipse_points), Color(color, fill), color, width)


static func _flat(proj, point: Vector3) -> Vector2:
	return proj.project(Vector2(point.x, point.z), point.y)


## 兩點間左右交替的折線（水平偏，俯視看得出是鋸齒），頭尾準準落在兩點上；同樣兩點每次都一樣。3D 也用。
static func zigzag(a: Vector3, b: Vector3) -> Array:
	var count: int = maxi(4, roundi(a.distance_to(b) / 0.6))
	var side: Vector3 = (b - a).cross(Vector3.UP).normalized() * 0.27
	var out: Array = [a]
	for i in range(1, count):
		out.append(a.lerp(b, float(i) / count) + side * (1.0 if i % 2 else -1.0) * (0.6 if i % 3 == 0 else 1.0))
	return out + [b]
