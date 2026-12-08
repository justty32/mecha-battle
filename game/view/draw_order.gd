extends RefCounted
## 0.001 是 view spec 指定的貼牆排序偏移，非玩法數值。


static func objects(units: Array, buildings: Array, alpha: float = 1.0) -> Array:
	var out: Array = []
	for b in buildings:
		out.append({"kind": "building", "item": b, "y": float(b.cell.y + b.size.y), "x": float(b.cell.x), "id": b.id})
	for u in units:
		if not u.alive:
			continue
		var pos: Vector2 = u.prev_pos.lerp(u.pos, alpha)
		out.append({"kind": "unit", "item": u, "y": pos.y + 0.001, "x": pos.x, "id": u.id})
	out.sort_custom(_before)
	return out


static func _before(a: Dictionary, b: Dictionary) -> bool:
	if a.y != b.y:
		return a.y < b.y
	if a.x != b.x:
		return a.x < b.x
	if a.id != b.id:
		return a.id < b.id
	return a.kind < b.kind
