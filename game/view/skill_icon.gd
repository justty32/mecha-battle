extends RefCounted
## 技能圖示：在 item 的 draw 時機裡用程式畫，不用圖檔。形狀查 data/skill_icons.gd，顏色查道途的元素。

const Icons = preload("res://data/skill_icons.gd")
const Elements = preload("res://data/elements.gd")

const BACK := Color(0.07, 0.08, 0.11, 0.92)
const STROKE := 0.09


## 這招的筆畫；表裡沒有的招照第一個 part 的形狀給通用圖。
static func strokes(skill_id: String, skill: Dictionary) -> Array:
	var table: Dictionary = Icons.data()
	var plain: String = "_" + str(skill.parts[0].shape.keys()[0])
	return table.get(skill_id, table.get(plain, table["_target"]))


static func color_of(skill: Dictionary) -> Color:
	var t: Dictionary = Elements.data()
	if not t.paths.has(skill.get("path", "")):
		return Color.WHITE
	return Color(t.elements[t.paths[skill.path].elements[0]].color)


## skill＝cfg.skills 的一列；ready＝現在放得出來（否則畫暗）。
static func paint(item: CanvasItem, rect: Rect2, skill_id: String, skill: Dictionary, ready: bool) -> void:
	var color: Color = color_of(skill)
	if not ready:
		color = color.lerp(Color(0.3, 0.32, 0.36), 0.75)
	item.draw_rect(rect, BACK)
	var width: float = maxf(1.0, rect.size.x * STROKE)
	for stroke in strokes(skill_id, skill):
		match stroke[0]:
			"fill": item.draw_colored_polygon(_points(rect, stroke), color)
			"line": item.draw_polyline(_points(rect, stroke), color, width, true)
			"disc": item.draw_circle(_at(rect, stroke[1]), stroke[2] * rect.size.x, color)
			"ring": item.draw_arc(_at(rect, stroke[1]), stroke[2] * rect.size.x, 0.0, TAU, 32, color, width * 0.7, true)
	item.draw_rect(rect, color, false, maxf(1.0, rect.size.x * 0.04))


static func _at(rect: Rect2, point: Array) -> Vector2:
	return rect.position + Vector2(point[0], point[1]) * rect.size


static func _points(rect: Rect2, stroke: Array) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in range(1, stroke.size()):
		out.append(_at(rect, stroke[i]))
	return out
