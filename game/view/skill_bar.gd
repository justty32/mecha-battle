extends Node2D
## 地圖區底部的技能圖示列。排版與點選是靜態函式，畫面與兩支輸入控制器用同一份。
## 第一排在最下面，放不下往上疊；太多排就整列縮小，不會超出地圖區的下半。

const SkillAim = preload("res://view/skill_aim.gd")
const SkillIcon = preload("res://view/skill_icon.gd")
const Keymap = preload("res://view/keymap.gd")
const SIDE := 56.0
const NAME_H := 16.0
const GAP := 6.0
const FONT := 12.0

var world
var area: Rect2 = Rect2()
var entries: Array = []
var aim: Dictionary = {}


## 每招一格（圖示加下面的名字），順序同 entries。
static func rects(map_area: Rect2, count: int) -> Array:
	var out: Array = []
	if count <= 0 or not map_area.has_area():
		return out
	var k: float = 1.0
	var step: Vector2 = Vector2(SIDE + GAP, SIDE + NAME_H + GAP)
	var columns: int = _columns(map_area, step.x)
	while step.x * k > map_area.size.x or ceilf(count / float(columns)) * step.y * k > map_area.size.y * 0.5:
		k *= 0.9
		columns = _columns(map_area, step.x * k)
	for i in range(count):
		var row: int = floori(i / float(columns))
		out.append(Rect2(map_area.position.x + (i % columns) * step.x * k,
			map_area.end.y - row * step.y * k - (SIDE + NAME_H) * k, SIDE * k, (SIDE + NAME_H) * k))
	return out


static func _columns(map_area: Rect2, width: float) -> int:
	return maxi(1, floori(map_area.size.x / width))


## 點到第幾格；沒點到回 -1。
static func hit(map_area: Rect2, count: int, point: Vector2) -> int:
	var cells: Array = rects(map_area, count)
	for i in range(cells.size()):
		if cells[i].has_point(point):
			return i
	return -1


## 這一點算不算圖示列的地盤；格子之間的縫也算，免得差一點就點到地圖。
static func covers(map_area: Rect2, count: int, point: Vector2) -> bool:
	return rects(map_area, count).any(func(cell: Rect2) -> bool: return cell.grow(GAP).has_point(point))


## 格子上的字：左上按鍵、右上「能放／共有」、左下耗量、中間原因與剩餘秒數、底下名字。
static func texts(entry: Dictionary, index: int) -> Dictionary:
	return {"key": Keymap.skill_label(index), "count": "%d/%d" % [entry.ready, entry.count],
		"cost": str(entry.skill.get("cost", 0)), "name": entry.skill.name, "why": SkillAim.say(entry.why),
		"cd": "%.1f秒" % entry.cd if entry.cd > 0.0 else ""}


func _draw() -> void:
	var cells: Array = rects(area, entries.size())
	for i in range(cells.size()):
		_cell(cells[i], entries[i], texts(entries[i], i))
	if not cells.is_empty() and not aim.is_empty():
		_text(Vector2(area.position.x, cells[-1].position.y - GAP - GAP), area.size.x,
			SkillAim.hint(world, aim), FONT + 2.0, HORIZONTAL_ALIGNMENT_LEFT)


func _cell(cell: Rect2, entry: Dictionary, words: Dictionary) -> void:
	var k: float = cell.size.x / SIDE
	var icon: Rect2 = Rect2(cell.position, Vector2.ONE * cell.size.x)
	var usable: bool = entry.ready > 0
	var font: float = FONT * k
	var left: float = cell.position.x + 2.0 * k
	var width: float = cell.size.x - 4.0 * k
	draw_rect(cell, Color(Color.BLACK, 0.7))
	SkillIcon.paint(self, icon, entry.id, entry.skill, usable)
	if not usable:
		draw_rect(icon, Color(Color.BLACK, 0.5))
	if aim.get("skill", "") == entry.id:
		draw_rect(cell.grow(1.0), Color.GOLD, false, 2.0)
	_text(Vector2(left, icon.position.y + font), width, words.key, font, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(left, icon.position.y + font), width, words.count, font, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(left, icon.end.y - 3.0 * k), width, words.cost, font, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(left, icon.end.y - 3.0 * k), width, words.cd, font, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(left, icon.get_center().y + 4.0 * k), width, words.why, font * 0.9, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(left, cell.end.y - 3.0 * k), width, words.name, font, HORIZONTAL_ALIGNMENT_CENTER)


func _text(pos: Vector2, width: float, text: String, size: float, align: HorizontalAlignment) -> void:
	if text == "":
		return
	var pixels: int = maxi(1, int(size))
	draw_string_outline(ThemeDB.fallback_font, pos, text, align, width, pixels, 3, Color.BLACK)
	draw_string(ThemeDB.fallback_font, pos, text, align, width, pixels, Color.WHITE)
