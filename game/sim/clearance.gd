extends RefCounted
## 淨空表：每格到最近一格建築或界外的棋盤距離（0＝自己就有建築），上限 CAP。
## 只拿來跳過「附近什麼都沒有」的精確檢查；有建築的格一律算擋，寧可少跳不可多跳。

const CAP: int = 8


static func build(w: int, h: int, occupied: Dictionary) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	_border(out, w, h, Rect2i(0, 0, w, h))
	for cell in occupied:
		stamp(out, w, h, cell, Rect2i(0, 0, w, h))
	return out


## 這格多了建築：周圍的距離只會變小。
static func stamp(out: PackedByteArray, w: int, h: int, cell: Vector2i, area: Rect2i) -> void:
	if cell.x < 0 or cell.y < 0 or cell.x >= w or cell.y >= h:
		return
	for y in range(maxi(area.position.y, cell.y - CAP + 1), mini(area.end.y, cell.y + CAP)):
		var tall: int = absi(y - cell.y)
		for x in range(maxi(area.position.x, cell.x - CAP + 1), mini(area.end.x, cell.x + CAP)):
			var distance: int = maxi(tall, absi(x - cell.x))
			if out[y * w + x] > distance:
				out[y * w + x] = distance


## 這格的建築拆了：只重算它影響得到的那一塊。
static func lift(out: PackedByteArray, w: int, h: int, cell: Vector2i, occupied: Dictionary) -> void:
	var area: Rect2i = Rect2i(cell - Vector2i.ONE * (CAP - 1), Vector2i.ONE * (2 * CAP - 1)).intersection(Rect2i(0, 0, w, h))
	_border(out, w, h, area)
	for y in range(area.position.y - CAP, area.end.y + CAP):
		for x in range(area.position.x - CAP, area.end.x + CAP):
			if occupied.has(Vector2i(x, y)):
				stamp(out, w, h, Vector2i(x, y), area)


static func _border(out: PackedByteArray, w: int, h: int, area: Rect2i) -> void:
	for y in range(area.position.y, area.end.y):
		var tall: int = mini(CAP, mini(y + 1, h - y))
		for x in range(area.position.x, area.end.x):
			out[y * w + x] = mini(tall, mini(x + 1, w - x))
