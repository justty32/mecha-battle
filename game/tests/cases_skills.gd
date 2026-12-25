extends RefCounted
## T24 靈能與技能：付帳、拒收不留痕、冷卻與回復、連鎖、死在半路、分層、AI 放招、兩次結果相同。

const SimWorld = preload("res://sim/sim_world.gd")

const HOME := Vector2(5.5, 5.5)
## 測試自己的招，照 data/skills.gd 的寫法。
const EXTRA := {
	"zap": {"name": "重擊", "draw": 1, "cost": 10, "cd_s": 1.0, "cast_s": 0.0, "range": 8.0, "min_range": 2.0, "aim": "unit",
		"parts": [{"shape": {"target": 1}, "who": "enemy", "do": [{"op": "damage", "amount": 900}]}]},
	"burst": {"name": "地爆", "draw": 1, "cost": 10, "cd_s": 1.0, "cast_s": 0.0, "range": 6.0, "aim": "point",
		"parts": [{"shape": {"circle": 1.5}, "who": "enemy", "do": [{"op": "damage", "amount": 5}]}]},
	"nova": {"name": "環爆", "draw": 1, "cost": 10, "cd_s": 1.0, "cast_s": 0.0, "range": 0.0, "aim": "self",
		"parts": [{"shape": {"circle": 1.5}, "who": "enemy", "do": [{"op": "damage", "amount": 5}]}]},
}


func run(_name: String, ctx: Dictionary) -> String:
	for part: Callable in [_pay_case, _refuse_case, _type_case, _clock_case, _chain_case, _shape_case, _death_case, _layer_case, _ai_case, _ai_aim_case, _twice_case]:
		var reason: String = part.call(ctx)
		if reason != "":
			return "%s：%s" % [part.get_method(), reason]
	return ""


## 沒有武器、敵方不走路，血量只會因為技能變。
func _world(ctx: Dictionary, units: Array, extra: Dictionary = {}):
	var defs: Dictionary = ctx.defs.duplicate(true)
	defs["skills"] = EXTRA.duplicate(true)
	var switches: Dictionary = ctx.switches.duplicate(true)
	switches.enemy_mode = "hold"
	var scenario: Dictionary = {"units": units}
	scenario.merge(extra)
	return SimWorld.create(defs, switches, scenario)


func _lord(team: int, pos: Vector2, skills: Array) -> Dictionary:
	return {"team": team, "kind": "standard_lord", "core": "major_clean", "weapons": [], "skills": skills, "pos": pos}


func _dummy(team: int, pos: Vector2) -> Dictionary:
	return {"team": team, "kind": "digger", "weapons": [], "pos": pos}


func _cast(id: int, skill: String, aim: Variant = null) -> Dictionary:
	var out: Dictionary = {"type": "SKILL", "unit_ids": [id], "skill": skill}
	if aim != null:
		out["target_id" if aim is int else "pos"] = aim
	return out


func _events(world, type: String) -> Array:
	return world.events.filter(func(e): return e.type == type)


func _pay_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_lord(0, HOME, ["arc", "frost_nail"]), _dummy(1, Vector2(9.5, 5.5))])
	var lord = world.units[0]
	var foe = world.units[1]
	world.submit({"type": "MOVE", "unit_ids": [1], "pos": Vector2(5.5, 9.5)})
	if not world.submit(_cast(1, "arc", 2)) or not world.submit(_cast(1, "frost_nail", 2)):
		return "合法的兩招沒收"
	if lord.energy != 50.0 or lord.skills[0].cd_left != 240 or lord.skills[1].cd_left != 240 or lord.casts.size() != 2:
		return "靈能與冷卻要當下付：%s" % str(lord.power_state())
	if foe.hp != 60.0 or not world.events.is_empty():
		return "下令當下就生效了"
	if lord.order.get("type") != "MOVE":
		return "放招清掉了移動命令"
	world.step()
	if foe.hp != 40.0 or not lord.casts.is_empty():
		return "下一個 step 該掉 20 血，剩 %s" % foe.hp
	var want: Dictionary = {"type": "skill", "id": 1, "skill": "arc", "from": HOME, "to": Vector2(9.5, 5.5), "target_id": 2, "hits": [2], "points": [Vector2(9.5, 5.5)]}
	var seen: Array = _events(world, "skill")
	if seen.size() != 2 or seen[0] != want or seen[1].skill != "frost_nail" or seen[1].hits != [2]:
		return "事件不對：%s" % str(seen)
	return "" if lord.pos != HOME else "放招時沒有繼續走"


func _refuse_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_lord(0, HOME, ["arc", "zap", "burst", "ember_trail"]), _dummy(1, Vector2(9.5, 5.5)),
		_dummy(1, Vector2(11.6, 5.5)), _dummy(0, Vector2(5.5, 7.5)), _dummy(1, Vector2(5.5, 9.5)), _dummy(1, Vector2(7.0, 4.5))],
		{"buildings": [{"kind": "wall", "cell": Vector2i(5, 8), "team": -1}]})
	var lord = world.units[0]
	var nothing: Callable = func() -> void: pass
	for row in [
		["energy", _cast(1, "arc", 2), func() -> void: lord.energy = 24.0],
		["cooldown", _cast(1, "arc", 2), func() -> void: lord.skills[0].cd_left = 1],
		["blocked", _cast(1, "arc", 2), func() -> void: lord.shift_left = 1],
		["unplayable", _cast(1, "ember_trail"), nothing],
		["no_skill", _cast(1, "frost_nail", 2), nothing],
		["no_skill", _cast(1, "nobody", 2), nothing],
		["no_skill", _cast(2, "arc", 1), nothing],
		["aim", _cast(1, "arc"), nothing],
		["aim", _cast(1, "burst"), nothing],
		["aim", _cast(1, "burst", Vector2(-0.5, 5.5)), nothing],
		["aim", _cast(1, "burst", Vector2(NAN, 5.5)), nothing],
		["target", _cast(1, "arc", 99), nothing],
		["target", _cast(1, "arc", 4), nothing],
		["target", _cast(1, "arc", 1), nothing],
		["range", _cast(1, "arc", 3), nothing],
		["range", _cast(1, "zap", 6), nothing],
		["range", _cast(1, "burst", Vector2(11.6, 5.5)), nothing],
		["sight", _cast(1, "arc", 5), nothing],
		["", _cast(1, "arc", 2), nothing],
		["", _cast(1, "burst", Vector2(5.5, 9.5)), nothing],
	]:
		lord.energy = 100.0
		lord.skills[0].cd_left = 0
		lord.shift_left = 0
		row[2].call()
		var request: Dictionary = row[1]
		var said: String = world.can_cast(request.unit_ids[0], request.skill, request.get("target_id", 0), request.get("pos", Vector2.INF))
		if said != row[0]:
			return "%s 該說「%s」，卻說「%s」" % [request, row[0], said]
		var before: int = world.digest()
		if world.submit(request) != (row[0] == ""):
			return "%s 收不收跟 can_cast 不一致" % str(request)
		if row[0] != "" and world.digest() != before:
			return "被拒的 %s 改了世界" % str(request)
	return ""


func _type_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_lord(0, HOME, ["arc", "burst"]), _dummy(1, Vector2(9.5, 5.5)), _lord(0, Vector2(5.5, 7.5), ["arc"])])
	var before: int = world.digest()
	for wrong in [{"target_id": "2"}, {"target_id": 2.0}, {"target_id": null}, {"pos": Vector2i(9, 5)}, {"pos": "x"},
		{"skill": 3}, {"skill": null}, {"unit_ids": 1}, {"unit_ids": []}, {"unit_ids": [1, 3]}, {"unit_ids": ["1"]},
		{"unit_ids": [1.0]}, {"unit_ids": [99]}, {"skill": "burst", "pos": Vector3.ONE}]:
		var request: Dictionary = _cast(1, "arc", 2)
		request.merge(wrong, true)
		if world.submit(request) or world.digest() != before:
			return "型別錯的 %s 被收下或改了世界" % str(wrong)
	return ""


func _clock_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_lord(0, HOME, ["arc"]), _dummy(1, Vector2(9.5, 5.5))])
	var lord = world.units[0]
	world.submit(_cast(1, "arc", 2))
	world.step()
	if not is_equal_approx(lord.energy, 75.0 + 2.0 / 30.0):
		return "一個 tick 該回 2/30，現在 %s" % lord.energy
	for _i in range(238):
		world.step()
	if world.can_cast(1, "arc", 2, HOME) != "cooldown":
		return "第 239 個 tick 還差 1，不該能放"
	world.step()
	if not world.submit(_cast(1, "arc", 2)):
		return "第 240 個 tick 該剛好能再放"
	lord.energy = 99.99
	world.step()
	if lord.energy != 100.0:
		return "回復該封頂在 100，現在 %s" % lord.energy
	lord.skills[0].cd_left = 0
	lord.energy = 24.99995
	return "" if world.submit(_cast(1, "arc", 2)) and lord.energy == 0.0 else "差在誤差內的靈能該夠用，且不變負"


func _chain_case(ctx: Dictionary) -> String:
	for row in [[2.4, [3, 2], 40.0], [2.6, [3], 60.0]]:
		# 瞄的是 id 大的那台，順序才分得出是照跳的還是照 id。
		var world = _world(ctx, [_lord(0, HOME, ["arc"]), _dummy(1, Vector2(9.5 + row[0], 5.5)), _dummy(1, Vector2(9.5, 5.5))])
		world.submit(_cast(1, "arc", 3))
		world.step()
		var seen: Array = _events(world, "skill")
		if seen.size() != 1 or seen[0].hits != row[1] or world.units_by_id[3].hp != 40.0 or world.units_by_id[2].hp != row[2]:
			return "相距 %s 該打到 %s：%s" % [row[0], row[1], seen]
	return ""


func _shape_case(ctx: Dictionary) -> String:
	var units: Array = [_lord(0, HOME, ["burst", "nova"]), _dummy(1, Vector2(9.5, 5.5)), _dummy(1, Vector2(9.5, 6.9)), _dummy(1, Vector2(9.5, 7.1)), _dummy(1, Vector2(5.5, 6.9))]
	for row in [["burst", Vector2(9.5, 5.5), [2, 3], Vector2(9.5, 5.5)], ["nova", null, [5], HOME]]:
		var world = _world(ctx, units)
		world.submit(_cast(1, row[0], row[1]))
		world.step()
		var seen: Array = _events(world, "skill")
		if seen.size() != 1 or seen[0].hits != row[2] or seen[0].to != row[3] or seen[0].target_id != 0:
			return "%s 該打到 %s：%s" % [row[0], row[2], seen]
		if world.units.filter(func(u): return u.hp == u.max_hp - 5.0).map(func(u): return u.id) != row[2]:
			return "%s 事件說的跟真的掉血的不同" % row[0]
	return ""


func _death_case(ctx: Dictionary) -> String:
	# 一台一個 tick 放兩招，第一招就打死；第二招落空，靈能不退。
	var world = _world(ctx, [_lord(0, HOME, ["zap", "arc"]), _dummy(1, Vector2(9.5, 5.5)), _dummy(1, Vector2(30.5, 5.5))])
	world.submit(_cast(1, "zap", 2))
	world.submit(_cast(1, "arc", 2))
	world.step()
	if world.events.map(func(e): return e.type).slice(0, 3) != ["skill", "death", "fizzle"] or world.events[2] != {"type": "fizzle", "id": 1, "skill": "arc"}:
		return "該是放招、死亡、落空：%s" % str(world.events)
	if world.units[0].energy > 66.0:
		return "落空不該退靈能"
	# 下令後目標整台被清掉。
	world = _world(ctx, [_lord(0, HOME, ["arc"]), _dummy(1, Vector2(9.5, 5.5)), _dummy(1, Vector2(30.5, 5.5))])
	world.submit(_cast(1, "arc", 2))
	world.units_by_id.erase(2)
	world.units.remove_at(1)
	world.step()
	if _events(world, "fizzle").size() != 1:
		return "目標不在了該落空"
	# 互打：id 小的先，後面那台的招作廢。
	world = _world(ctx, [_lord(0, HOME, ["zap"]), _lord(1, Vector2(9.5, 5.5), ["zap"])])
	world.submit(_cast(2, "zap", 1))
	world.submit(_cast(1, "zap", 2))
	world.step()
	if _events(world, "skill").map(func(e): return e.id) != [1] or not _events(world, "fizzle").is_empty() or not world.units_by_id.has(1):
		return "施法者先死，招該作廢：%s" % str(world.events)
	return ""


func _layer_case(ctx: Dictionary) -> String:
	for row in [[4.0, true, ""], [5.5, true, "range"], [4.0, false, "range"]]:
		var upper: Dictionary = _lord(1, HOME + Vector2(row[0], 0.0), ["arc"])
		upper["layer"] = 1
		# 矮牆只擋第 0 層的火線；跨層照高的那層算。
		var world = _world(ctx, [_lord(0, HOME, ["arc"]), upper], {"layer_alts": [0.0, 3.0], "buildings": [{"kind": "wall", "cell": Vector2i(7, 5), "team": -1}]})
		world.cfg.layers.cross_fire = row[1]
		if world.can_cast(1, "arc", 2, HOME) != row[2]:
			return "高 3 格、平面 %s、跨層互射 %s 該是「%s」" % [row[0], row[1], row[2]]
		if row[2] == "":
			world.submit(_cast(1, "arc", 2))
			world.step()
			if world.units[1].hp != world.units[1].max_hp - 20.0:
				return "上層的有核機體沒被打到"
	return ""


## 跑到每台都想過一次；回放出的 [tick, 誰, 招, 目標]。
func _thought(world) -> Array:
	var from: int = world.order_log.size()
	for _i in range(world.cfg.ai.think_ticks):
		world.step()
	return world.order_log.slice(from).map(func(e): return [e.tick, e.order.unit_ids[0], e.order.skill, e.order.get("target_id", e.order.get("pos"))])


func _ai_case(ctx: Dictionary) -> String:
	# 1 號玩家機不自動放；2、3 號錯開；燼痕放不出就跳過。
	var units: Array = [_lord(0, HOME, ["arc"]), _lord(1, Vector2(9.5, 5.5), ["ember_trail", "frost_nail", "arc"]), _lord(1, Vector2(9.5, 7.5), ["arc"])]
	var seen: Array = _thought(_world(ctx, units))
	if seen != [[2, 2, "frost_nail", 1], [3, 3, "arc", 1]]:
		return "AI 該各放一招且錯開：%s" % str(seen)
	var slowed = _world(ctx, units.slice(0, 2))
	slowed.units[0].statuses = {"slow": {"left": 900, "hurt": 0.0, "next": 0}}
	seen = _thought(slowed)
	if seen != [[2, 2, "arc", 1]]:
		return "已減速的不該再釘，該換引弧：%s" % str(seen)
	# 3 號最近但在牆後，該打看得到的裡面最近的 4 號。
	seen = _thought(_world(ctx, [_dummy(0, Vector2(9.5, 10.5)), _lord(1, Vector2(9.5, 5.5), ["arc"]), _dummy(0, Vector2(12.5, 5.5)), _dummy(0, Vector2(9.5, 9.0))],
		{"buildings": [{"kind": "wall", "cell": Vector2i(11, 5), "team": -1}]}))
	if seen != [[2, 2, "arc", 4]]:
		return "該挑看得到的最近敵人：%s" % str(seen)
	var mine = _world(ctx, units.slice(0, 2))
	mine.cfg.enemy_mode = "player"
	return "" if _thought(mine).is_empty() else "改由玩家下令的一方不該自動放"


func _ai_aim_case(ctx: Dictionary) -> String:
	for row in [["burst", 4.0, 0, [[2, 2, "burst", Vector2(5.5, 5.5)]]], ["burst", 4.0, 1, []], ["burst", 6.1, 0, []],
		["nova", 1.4, 0, [[2, 2, "nova", null]]], ["nova", 1.6, 0, []]]:
		var foe: Dictionary = _dummy(0, HOME)
		foe["layer"] = row[2]
		var seen: Array = _thought(_world(ctx, [foe, _lord(1, HOME + Vector2(row[1], 0.0), [row[0]])], {"layer_alts": [0.0, 3.0]}))
		if seen != row[3]:
			return "%s 距離 %s 第 %s 層該是 %s，卻是 %s" % [row[0], row[1], row[2], row[3], seen]
	return ""


func _twice_case(ctx: Dictionary) -> String:
	var ends: Array = []
	for _run in range(2):
		var units: Array = []
		for i in range(4):
			units.append({"team": 0, "loadout": "crest_frost" if i == 0 else "hound_storm", "pos": Vector2(8.5, 5.5 + i * 1.5)})
			units.append({"team": 1, "loadout": "lord_storm" if i == 0 else "hound_storm", "pos": Vector2(20.5, 5.5 + i * 1.5)})
		var world = SimWorld.create(ctx.defs, ctx.switches, {"units": units, "sides": [{"control": "ai"}, {"control": "ai"}]})
		var casters: Dictionary = {}
		for _i in range(400):
			world.step()
			for event in world.take_events():
				if event.type == "skill":
					casters[1 - event.id % 2] = true
		if casters.size() != 2:
			return "兩邊都該放過招，只有 %s" % str(casters.keys())
		ends.append(world.digest())
	return "" if ends[0] == ends[1] else "同樣開局兩次結果不同"
