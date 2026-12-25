extends RefCounted
## 單位身上的狀態：unit.statuses＝{id: {left, hurt, next}}（tick），unit.mods＝{數值名: [加, 乘]}。空殼，由狀態線寫。


static func apply(_world, _unit, _status_id: String, _ticks: int) -> void:
	pass


## 套上修正後的數值；呼叫端先看 statuses 不是空的才叫。
static func mod(_unit, _stat: String, base: float) -> float:
	return base


## 不能動也不能打（act 的乘數是 0）。
static func blocked(_unit) -> bool:
	return false


## 受傷後叫；累到 break_damage 就解除。
static func on_damage(_world, _unit, _amount: float) -> void:
	pass


static func step(_world) -> void:
	pass
