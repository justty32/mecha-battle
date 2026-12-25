extends RefCounted
## 技能圖示：在 item 的 draw 時機裡用程式畫，不用圖檔。形狀查 data/skill_icons.gd，顏色查道途的元素。
## 小招細框；ranks 的 order 到 GREAT_ORDER 的大招粗框加右下角。

const Icons = preload("res://data/skill_icons.gd")
const Elements = preload("res://data/elements.gd")

const INK := Color("#0C0C12")
const FADED := Color(0.3, 0.32, 0.36)
const GREAT_ORDER := 2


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
	var main: Color = color_of(skill)
	var great: bool = Elements.data().ranks.get(skill.get("rank", ""), {}).get("order", 0) >= GREAT_ORDER
	_fill(item, rect, _frame(0.0, 12.0), INK)
	_fill(item, rect, _frame(2.5, 12.0), _shade(main, ready))
	_fill(item, rect, _frame(11.0 if great else 7.5, 12.0), _shade(main.lerp(INK, 0.78), ready))
	for stroke in strokes(skill_id, skill):
		var color: Color = main
		if stroke[1] == "light":
			color = main.lerp(Color.WHITE, 0.72)
		elif stroke[1] != "main":
			color = Color(stroke[1])
		if stroke[0] == "fill":
			_fill(item, rect, stroke.slice(2), _shade(color, ready))
		else:
			item.draw_polyline(_points(rect, stroke.slice(3)), _shade(color, ready), maxf(1.0, stroke[2] * rect.size.x / 100.0), true)
	if great:
		_fill(item, rect, [[100, 66], [100, 100], [66, 100]], INK)
		_fill(item, rect, [[97, 74], [97, 97], [74, 97]], _shade(main.lerp(Color.WHITE, 0.72), ready))


static func _shade(color: Color, ready: bool) -> Color:
	return color if ready else color.lerp(FADED, 0.65).darkened(0.35)


## 切角方框，離邊 inset。
static func _frame(inset: float, cut: float) -> Array:
	var a: float = inset
	var b: float = 100.0 - inset
	return [[a + cut, a], [b - cut, a], [b, a + cut], [b, b - cut], [b - cut, b], [a + cut, b], [a, b - cut], [a, a + cut]]


static func _fill(item: CanvasItem, rect: Rect2, points: Array, color: Color) -> void:
	item.draw_colored_polygon(_points(rect, points), color)


static func _points(rect: Rect2, points: Array) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for point in points:
		out.append(rect.position + Vector2(point[0], point[1]) * rect.size / 100.0)
	return out
