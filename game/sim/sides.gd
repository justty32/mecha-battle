extends RefCounted
## 這一場有幾方、誰打誰、誰替哪一方下令。單位的 team 就是 sides 的第幾項；敵我只查表，不比 team 是否相同。
## 場景選填 sides＝[{control, …}]、hostile＝[[a, b], …]、map_size＝Vector2i；
## 沒寫 sides＝玩家對 AI 兩方，沒寫 hostile＝各方互相為敵。

const CONTROLS: Array = ["player", "ai", "none"]


static func of(scenario: Dictionary) -> Array:
	return scenario.get("sides", [{"control": "player"}, {"control": "ai"}]).duplicate(true)


## 敵對表：Vector2i(a, b) → true，兩個方向都寫；查不到就是不打。
static func hostility(scenario: Dictionary, count: int) -> Dictionary:
	var pairs: Array = []
	if scenario.has("hostile"):
		pairs = scenario.hostile
	else:
		for a in range(count):
			for b in range(a + 1, count):
				pairs.append([a, b])
	var table: Dictionary = {}
	for pair in pairs:
		table[Vector2i(pair[0], pair[1])] = true
		table[Vector2i(pair[1], pair[0])] = true
	return table


## 場景的 sides、hostile、map_size 與各處 team 對不對；對回空字串，錯回一句指出哪一項的話。
static func check(scenario: Dictionary) -> String:
	if scenario.has("map_size"):
		var size: Variant = scenario.map_size
		if typeof(size) != TYPE_VECTOR2I or size.x < 1 or size.y < 1:
			return "map_size 要是長寬都至少 1 的 Vector2i，現在是 %s" % str(size)
	if scenario.has("sides"):
		if typeof(scenario.sides) != TYPE_ARRAY or scenario.sides.is_empty():
			return "sides 要是至少一項的陣列，現在是 %s" % str(scenario.sides)
		for i in range(scenario.sides.size()):
			var side: Variant = scenario.sides[i]
			if typeof(side) != TYPE_DICTIONARY:
				return "sides[%d] 要是字典，現在是 %s" % [i, str(side)]
			if not side.get("control") in CONTROLS:
				return "sides[%d].control 要是 %s 之一，現在是 %s" % [i, "／".join(CONTROLS), str(side.get("control"))]
	var count: int = of(scenario).size()
	if scenario.has("hostile"):
		if typeof(scenario.hostile) != TYPE_ARRAY:
			return "hostile 要是 [[a, b], …]，現在是 %s" % str(scenario.hostile)
		for i in range(scenario.hostile.size()):
			var pair: Variant = scenario.hostile[i]
			if typeof(pair) != TYPE_ARRAY or pair.size() != 2 or not _is_team(pair[0], 0, count) or not _is_team(pair[1], 0, count) or pair[0] == pair[1]:
				return "hostile[%d] 要是兩個不同的方（0 到 %d），現在是 %s" % [i, count - 1, str(pair)]
	for key: String in ["units", "buildings"]:
		var lowest: int = -1 if key == "buildings" else 0
		var list: Array = scenario.get(key, [])
		for i in range(list.size()):
			if not _is_team(list[i].get("team"), lowest, count):
				return "%s[%d].team 要在 %d 到 %d，現在是 %s" % [key, i, lowest, count - 1, str(list[i].get("team"))]
	return ""


static func _is_team(value: Variant, lowest: int, count: int) -> bool:
	return typeof(value) == TYPE_INT and value >= lowest and value < count


## 這幾方裡有沒有任何兩方互相為敵。
static func any_hostile(world, teams: Array) -> bool:
	for i in range(teams.size()):
		for j in range(i + 1, teams.size()):
			if world.hostile(teams[i], teams[j]):
				return true
	return false


## 有沒有敵人：從頭到尾沒有敵人的中立方不算贏家。
static func has_enemy(world, team: int) -> bool:
	for other in range(world.sides.size()):
		if world.hostile(team, other):
			return true
	return false
