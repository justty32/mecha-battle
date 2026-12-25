extends RefCounted
## 地面圓形區域：world.zones＝[{id, pos, r, layer, team, owner, skill, who, left, every, next, do, stay}]（tick）。空殼，由狀態線寫。


## op＝zone 動詞那一格。回新區域的 id。
static func add(_world, _op: Dictionary, _who: String, _source: Dictionary, _center: Vector2) -> int:
	return 0


static func step(_world) -> void:
	pass
