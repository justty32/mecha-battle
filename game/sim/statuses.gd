extends RefCounted
## 單位身上的狀態：unit.statuses＝{id: {left, hurt, next}}，unit.mods＝{數值名: [加, 乘]}，寫法見 data/statuses.gd。
## left＝還剩幾 tick；hurt＝上身後累計受的傷；next＝再幾 tick 做下一拍（不是定時的狀態恆為 0）。
## 在技能、區域那兩步上的 N tick，剛好影響 N 次移動與戰鬥。

const Effects = preload("res://sim/effects.gd")


## 同一種已經在身上：只取剩餘較長的，累計傷害與節拍不重來。
static func apply(world, unit, status_id: String, ticks: int) -> void:
	if not unit.alive or ticks <= 0:
		return
	if unit.statuses.has(status_id):
		var entry: Dictionary = unit.statuses[status_id]
		entry.left = maxi(entry.left, ticks)
		return
	var row: Dictionary = world.cfg.statuses[status_id]
	unit.statuses[status_id] = {"left": ticks, "hurt": 0.0,
		"next": Effects.ticks(world, row.every_s) if row.has("every_s") else 0}
	_refresh(world, unit)


## 套上修正後的數值；呼叫端先看 statuses 不是空的才叫。
static func mod(unit, stat: String, base: float) -> float:
	if not unit.mods.has(stat):
		return base
	return (base + unit.mods[stat][0]) * unit.mods[stat][1]


## 不能動也不能打（act 的乘數是 0）。
static func blocked(unit) -> bool:
	return unit.mods.has("act") and unit.mods.act[1] == 0.0


## 受傷後叫；累到 break_damage 就解除。
static func on_damage(world, unit, amount: float) -> void:
	for id in _ids(unit):
		var entry: Dictionary = unit.statuses[id]
		entry.hurt += amount
		if entry.hurt >= world.cfg.statuses[id].get("break_damage", INF):
			_remove(world, unit, id)


## 先做這一拍再倒數，所以 3 秒、每秒一拍剛好三拍。
static func step(world) -> void:
	for unit in world.units:
		if not unit.alive or unit.statuses.is_empty():
			continue
		for id in _ids(unit):
			# 前一個狀態的那一拍可能打死這台，或把後面的狀態打掉。
			if not unit.alive:
				break
			if not unit.statuses.has(id):
				continue
			var entry: Dictionary = unit.statuses[id]
			if entry.next > 0:
				entry.next -= 1
				if entry.next == 0:
					entry.next = Effects.ticks(world, world.cfg.statuses[id].every_s)
					_beat(world, unit, id)
			entry.left -= 1
			if entry.left <= 0 and unit.statuses.has(id):
				_remove(world, unit, id)


## 只落在自己身上，不屬於任何一方。
static func _beat(world, unit, status_id: String) -> void:
	var source: Dictionary = {"team": -1, "unit_id": 0, "skill": "", "layer": unit.layer}
	Effects.do_ops(world, world.cfg.statuses[status_id].get("do", []), "all", source, unit.pos, [unit])


static func _remove(world, unit, status_id: String) -> void:
	unit.statuses.erase(status_id)
	_refresh(world, unit)


## 照字母序，不看上身先後：小數相加的先後會影響結果。
static func _ids(unit) -> Array:
	var ids: Array = unit.statuses.keys()
	ids.sort()
	return ids


static func _refresh(world, unit) -> void:
	unit.mods = {}
	for id in _ids(unit):
		var changes: Dictionary = world.cfg.statuses[id].get("mods", {})
		for stat in changes:
			var total: Array = unit.mods.get(stat, [0.0, 1.0])
			unit.mods[stat] = [total[0] + changes[stat][0], total[1] * changes[stat][1]]
