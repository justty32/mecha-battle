extends RefCounted
## T26 地面區域：拍數、範圍、層、對誰、站滿幾秒、場景自帶的區域、兩次結果相同。

const SimWorld = preload("res://sim/sim_world.gd")
const Zones = preload("res://sim/zones.gd")
const HOME := Vector2(10.5, 10.5)
const HIT := {"op": "damage", "amount": 1, "element": "ice"}


func run(_name: String, ctx: Dictionary) -> String:
	for part: Callable in [_beats_case, _reach_case, _who_case, _stay_case, _leave_case, _two_stays_case, _rise_case,
			_death_case, _fields_case, _scenario_case]:
		var reason: String = part.call(ctx)
		if reason != "":
			return "%s：%s" % [part.get_method(), reason]
	return ""


func _zone(ops: Array, more: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"pos": HOME, "r": 2.0, "dur_s": 10.0, "every_s": 1.0, "do": ops}
	out.merge(more, true)
	return out


func _stay(op: Dictionary, seconds: float) -> Dictionary:
	return op.merged({"if": {"stay_s": seconds}})


## places＝每台 [位置, 隊伍, 層]，都不帶武器。
func _world(ctx: Dictionary, places: Array, zones: Array):
	var units: Array = places.map(func(p: Array) -> Dictionary:
		return {"kind": "medium", "team": p[1], "pos": p[0], "layer": p[2], "weapons": []})
	return SimWorld.create(ctx.defs, ctx.switches, {"sides": [{"control": "player"}, {"control": "none"}, {"control": "none"}],
		"hostile": [[0, 1]], "layer_alts": [0.0, 3.0], "units": units, "zones": zones})


## 跑 count 步，回第 index 台在哪些 tick 掉了血。
func _hits(world, count: int, index: int = 0) -> Array:
	var out: Array = []
	var unit = world.units[index]
	for _i in range(count):
		var before: float = unit.hp
		var now: int = world.tick
		world.step()
		if unit.hp != before:
			out.append(now)
	return out


func _lost(world) -> Array:
	return world.units.map(func(unit) -> float: return unit.max_hp - unit.hp)


func _beats_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [[HOME, 0, 0]], [_zone([HIT])])
	var hits: Array = _hits(world, 299)
	if hits != range(0, 300, 30) or world.zones.size() != 1:
		return "10 秒每秒一拍該剛好十拍、第 299 步後還在：%s" % [hits]
	world.step()
	if not world.zones.is_empty():
		return "第 300 步該當場移除"
	return "" if _hits(world, 60).is_empty() else "移除後還在打"


func _reach_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [[HOME + Vector2(1.9, 0), 0, 0], [HOME + Vector2(0, 2.1), 0, 0], [HOME, 0, 1]], [_zone([HIT], {"dur_s": 1.0})])
	world.step()
	if _lost(world) != [1.0, 0.0, 0.0]:
		return "半徑 2 該只打到同層 1.9 那台：%s" % [_lost(world)]
	world = _world(ctx, [[HOME, 0, 0], [HOME, 0, 1]], [_zone([HIT], {"dur_s": 1.0, "layer": 1})])
	world.step()
	return "" if _lost(world) == [0.0, 1.0] else "第 1 層的區域該只打第 1 層：%s" % [_lost(world)]


func _who_case(ctx: Dictionary) -> String:
	var places: Array = [[HOME, 0, 0], [HOME + Vector2(1, 0), 1, 0], [HOME + Vector2(0, 1), 2, 0]]
	# 無主、對全部：場景不寫 team 與 who 就是這樣。
	for want in [[{}, [1.0, 1.0, 1.0]], [{"team": 0, "who": "enemy"}, [0.0, 1.0, 0.0]],
			[{"team": 0, "who": "ally"}, [1.0, 0.0, 0.0]], [{"who": "enemy"}, [0.0, 0.0, 0.0]]]:
		var world = _world(ctx, places, [_zone([HIT], want[0])])
		world.step()
		if _lost(world) != want[1]:
			return "%s 該打到 %s，卻是 %s" % [want[0], want[1], _lost(world)]
	return ""


## 站滿 4 秒是第 5 拍；觸發後從零數，再 5 拍。沒有條件的那一格每拍都做。
func _stay_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [[HOME, 0, 0], [HOME + Vector2(9, 0), 0, 0]], [_zone([_stay(HIT, 4.0)], {"dur_s": 20.0})])
	var hits: Array = _hits(world, 400)
	if hits != [120, 270]:
		return "站滿 4 秒該在 120、270 觸發：%s" % [hits]
	world = _world(ctx, [[HOME, 0, 0]], [_zone([{"op": "status", "id": "slow", "dur_s": 1.0}, _stay({"op": "status", "id": "frozen", "dur_s": 2.0}, 3.0)], {"every_s": 0.5})])
	var unit = world.units[0]
	for i in range(151):
		world.step()
		if not unit.statuses.has("slow") or unit.statuses.has("frozen") != (i >= 90 and i < 150):
			return "第 %d 步：該一直減速、第 90 到 149 步凍結，卻是 %s" % [i, unit.statuses]
	return ""


func _leave_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [[HOME, 0, 0]], [_zone([_stay(HIT, 2.0)], {"dur_s": 20.0})])
	var unit = world.units[0]
	var early: Array = _hits(world, 45)
	unit.pos = HOME + Vector2(5, 0)
	early += _hits(world, 30)
	if not early.is_empty() or not world.zones[0].stay.is_empty():
		return "離開的不該觸發，也不該還記著：%s %s" % [early, world.zones[0].stay]
	unit.pos = HOME
	# 第 90 tick 起重新數，90、120、150 才滿 2 秒。
	var hits: Array = _hits(world, 90)
	return "" if hits == [150] else "回來該從頭數，在 150 觸發：%s" % [hits]


func _two_stays_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [[HOME, 0, 0]], [_zone([_stay(HIT, 1.0), _stay({"op": "damage", "amount": 10}, 3.0)])])
	for want in [[31, 1.0], [59, 1.0], [31, 11.0], [59, 12.0]]:
		for _i in range(want[0]):
			world.step()
		if _lost(world) != [want[1]]:
			return "長短兩個條件各一輪一次：第 %d 步後該掉 %s，卻是 %s" % [world.tick, want[1], _lost(world)]
	return ""


func _rise_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [[HOME, 0, 0]], [_zone([HIT])])
	_hits(world, 31)
	world.submit({"type": "LAYER", "unit_ids": [1], "layer": 1})
	var hits: Array = _hits(world, 100)
	return "" if hits.is_empty() and world.units[0].layer == 1 and world.zones[0].stay.is_empty() else "升降中與升走後都不該被打：%s" % [hits]


## 前一個區域打死的，後面的區域不再碰；放下的人死了區域還在。
func _death_case(ctx: Dictionary) -> String:
	var kill: Dictionary = {"op": "damage", "amount": 9999}
	var world = _world(ctx, [[HOME, 0, 0], [HOME + Vector2(9, 0), 0, 0]], [])
	world.powered = true
	world.cfg["statuses"] = {}
	var source: Dictionary = {"team": 0, "unit_id": 1, "skill": "x", "layer": 0}
	for _i in range(2):
		Zones.add(world, {"op": "zone", "r": 2.0, "dur_s": 5.0, "every_s": 1.0, "do": [kill, HIT]}, "all", source, HOME)
	world.step()
	if world.units.size() != 1 or world.events.filter(func(e): return e.type == "death").size() != 1:
		return "該剛好死一台、一個死亡事件"
	if not world.zones[1].stay.is_empty():
		return "屍體不該算進第二個區域：%s" % world.zones[1].stay
	world.units[0].pos = HOME
	for _i in range(30):
		world.step()
	return "" if world.units.is_empty() else "放下的人死了，區域該照樣有效"


func _fields_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [[HOME, 0, 0]], [])
	var op: Dictionary = {"op": "zone", "r": 1.5, "dur_s": 6.0, "every_s": 0.5, "do": [HIT]}
	var source: Dictionary = {"team": 1, "unit_id": 7, "skill": "patch", "layer": 1}
	var ids: Array = [Zones.add(world, op, "enemy", source, HOME), Zones.add(world, op, "ally", source, HOME)]
	if ids != [1, 2] or world.next_zone_id != 3:
		return "編號該是 1、2，下一個 3：%s" % [ids]
	var want: Dictionary = {"id": 1, "pos": HOME, "r": 1.5, "layer": 1, "team": 1, "owner": 7, "skill": "patch", "who": "enemy",
		"left": 180, "every": 15, "next": 0, "do": [HIT], "stay": {}}
	return "" if world.zones[0] == want else "欄位不對：%s" % world.zones[0]


## 場景自帶霜地：進得來、不改場景資料、跑兩次一樣、真的凍得住路過的。
func _scenario_case(ctx: Dictionary) -> String:
	var patch: Dictionary = _zone([{"op": "status", "id": "slow", "dur_s": 0.5}, _stay({"op": "status", "id": "frozen", "dur_s": 2.0}, 3.0)], {"dur_s": 60.0, "every_s": 0.5})
	var copy: Dictionary = patch.duplicate(true)
	var digests: Array = []
	for _run in range(2):
		var world = _world(ctx, [[HOME - Vector2(1.9, 0), 0, 0], [HOME + Vector2(12, 0), 1, 0]], [patch])
		if world == null or not world.powered or world.zones.size() != 1 or world.zones[0].team != -1 or world.zones[0].who != "all":
			return "場景的區域沒建起來"
		world.submit({"type": "MOVE", "unit_ids": [1], "pos": HOME + Vector2(6, 0)})
		var froze: bool = false
		for _i in range(360):
			world.step()
			froze = froze or world.units[0].statuses.has("frozen")
		if not froze or world.units[0].pos.distance_to(HOME + Vector2(6, 0)) > 0.2:
			return "該先被凍、解凍後走完：凍過 %s，在 %s" % [froze, world.units[0].pos]
		digests.append(world.digest())
	if patch != copy:
		return "場景那份資料被改了"
	return "" if digests[0] == digests[1] else "同樣的場景跑兩次不一樣"
