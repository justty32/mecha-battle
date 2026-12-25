extends RefCounted
## 地面圓形區域：world.zones＝[{id, pos, r, layer, team, owner, skill, who, left, every, next, do, stay}]，時間都是 tick。
## stay＝{單位 id: 連續幾拍都在圈內}。放下的人死了，區域照樣留到時間到。

const Effects = preload("res://sim/effects.gd")


## op＝zone 動詞那一格。回新區域的 id。
static func add(world, op: Dictionary, who: String, source: Dictionary, center: Vector2) -> int:
	var id: int = world.next_zone_id
	world.next_zone_id += 1
	world.zones.append({"id": id, "pos": center, "r": op.r, "layer": source.layer, "team": source.team,
		"owner": source.unit_id, "skill": source.skill, "who": who, "left": Effects.ticks(world, op.dur_s),
		"every": Effects.ticks(world, op.every_s), "next": 0, "do": op.do.duplicate(true), "stay": {}})
	return id


## 放下的當 tick 就有第一拍：10 秒、每秒一拍剛好十拍。
static func step(world) -> void:
	for zone in world.zones:
		if zone.next == 0:
			zone.next = zone.every
			_beat(world, zone)
		zone.next -= 1
		zone.left -= 1
	world.zones = world.zones.filter(func(zone: Dictionary) -> bool: return zone.left > 0)


static func _beat(world, zone: Dictionary) -> void:
	var source: Dictionary = {"team": zone.team, "unit_id": zone.owner, "skill": zone.skill, "layer": zone.layer}
	var targets: Array = Effects.inside(world, zone.layer, zone.pos, zone.r).filter(
		func(unit) -> bool: return Effects.matches(world, zone.who, source, unit))
	# 這一拍不在的不抄過來，回來就從頭數。
	var stay: Dictionary = {}
	for unit in targets:
		stay[unit.id] = zone.stay.get(unit.id, 0) + 1
	var longest: int = -1
	for op in zone.do:
		var hit: Array = targets
		if op.get("if", {}).has("stay_s"):
			var need: int = roundi(op["if"].stay_s * world.cfg.tick_hz)
			longest = maxi(longest, need)
			hit = targets.filter(func(unit) -> bool: return _reached(zone, stay[unit.id], need))
		Effects.do_ops(world, [op], zone.who, source, zone.pos, hit)
	# 最久的那個條件觸發後才重數；同一區寫了長短兩個條件時，短的不會讓長的永遠等不到。
	for unit in targets:
		if longest >= 0 and _reached(zone, stay[unit.id], longest):
			stay[unit.id] = 0
	zone.stay = stay


## 第 beats 拍算站了 (beats−1)×every；只有剛跨過 need 的那一拍算，之後不連發。
static func _reached(zone: Dictionary, beats: int, need: int) -> bool:
	var stayed: int = (beats - 1) * zone.every
	return stayed >= need and stayed - zone.every < need
