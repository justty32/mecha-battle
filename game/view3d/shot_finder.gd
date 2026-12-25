extends RefCounted
## 一批開火事件共用一次的查表：這個點落在哪台身上。每台登記進它的圓蓋到的格，查的時候只看點所在的那一格。

## 登記時多蓋一點，免得圓剛好壓在格線上時因浮點誤差漏掉。
const SLIP: float = 0.01

var _cells: Dictionary = {}


func _init(units: Array) -> void:
	for unit in units:
		var at: Vector2 = unit.pos
		var reach: Vector2 = Vector2.ONE * (float(unit.radius) + SLIP)
		var lo := Vector2i((at - reach).floor())
		var hi := Vector2i((at + reach).floor())
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var cell := Vector2i(x, y)
				if not _cells.has(cell):
					_cells[cell] = []
				_cells[cell].append(unit)


## 圓蓋到這個點的單位裡圓心最近的，同距取排前面的；沒有就 null。
func at_point(point: Vector2) -> Variant:
	var found: Variant = null
	var nearest: float = INF
	for unit in _cells.get(Vector2i(point.floor()), []):
		var separation: float = unit.pos.distance_squared_to(point)
		var radius: float = unit.radius
		if separation < nearest and separation <= radius * radius:
			nearest = separation
			found = unit
	return found
