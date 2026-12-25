extends RefCounted
## 靈能與技能：下令當下驗證、扣靈能、掛冷卻；下一次 step 才生效。空殼，由技能線寫。


static func order(_world, _order: Dictionary) -> bool:
	return false


## ""＝可以放；否則回原因碼：no_skill unplayable cooldown energy blocked aim target range sight。
static func can_cast(_world, _unit, _skill_id: String, _target_id: int, _pos: Vector2) -> String:
	return "unplayable"


static func step(_world) -> void:
	pass
