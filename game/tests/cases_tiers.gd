extends RefCounted
## T22 分級與配裝：配裝展開、負載與輸出超標要擋、沒做完的招認得出來、形狀打到誰、預設場景一格不多。

const SimWorld = preload("res://sim/sim_world.gd")
const Loadouts = preload("res://sim/loadouts.gd")
const Effects = preload("res://sim/effects.gd")
const SkillTable = preload("res://data/skills.gd")
const StatusTable = preload("res://data/statuses.gd")


func run(_name: String, ctx: Dictionary) -> String:
	for part: Callable in [_default_case, _loadout_case, _limit_case, _playable_case, _pick_case, _hurt_case]:
		var reason: String = part.call(ctx)
		if reason != "":
			return reason
	return ""


func _world(ctx: Dictionary, units: Array):
	return SimWorld.create(ctx.defs, ctx.switches, {"units": units})


func _default_case(ctx: Dictionary) -> String:
	var world = SimWorld.create(ctx.defs, ctx.switches, ctx.scenario)
	for _i in range(300):
		world.step()
	if world.powered or not world.zones.is_empty() or world.cfg.has("skills"):
		return "預設場景不該有靈能、區域或新表"
	for unit in world.units:
		if unit.power_state() != ["", "", "", 0.0, 0.0, 0.0, [], [], {}, {}]:
			return "舊機體 #%d 的新欄不是空的：%s" % [unit.id, unit.power_state()]
	return ""


func _loadout_case(ctx: Dictionary) -> String:
	var spawn: Dictionary = {"team": 0, "loadout": "lord_storm", "pos": Vector2(5.5, 5.5)}
	var world = _world(ctx, [spawn, {"team": 1, "kind": "digger", "pos": Vector2(20.5, 5.5)}])
	if world == null or not world.powered:
		return "律七建不起來或沒有靈能"
	var lord = world.units[0]
	var core: Dictionary = world.cfg.cores.major_clean
	if lord.kind != "standard_lord" or lord.tier != "lord" or lord.system != "made" or lord.energy != core.pool:
		return "配裝展開不對：%s" % str(lord.power_state())
	if lord.skills.map(func(s): return s.id) != ["arc", "blink"] or not is_equal_approx(lord.energy_regen, core.regen / 30.0):
		return "招或回復不對：%s" % str(lord.power_state())
	if spawn.size() != 3:
		return "場景的那份字典被改了"
	return "" if world.units[1].energy_max == 0.0 and world.units[1].tier == "militia" else "掘工該是沒有靈能的民兵機"


## 每一項都只壞一處，都不准建成世界。照規矩會報錯，所以直接問 Loadouts，不經 create。
func _limit_case(ctx: Dictionary) -> String:
	var good: Dictionary = {"kind": "trooper", "core": "minor_clean", "skills": ["arc", "frost_nail"]}
	if _wrong(ctx, good) != "":
		return "剛好滿的配裝被擋：" + _wrong(ctx, good)
	for bad in [
		[{"loadout": "nobody"}, "沒有配裝"], [{"kind": "nothing"}, "沒有機體"], [{"core": "sun"}, "沒有核心"],
		[{"skills": ["arc", "frost_nail", "dust"]}, "超過核心輸出"], [{"skills": ["arc", "arc"]}, "重複"],
		[{"skills": ["zap"]}, "查不到"], [{"core": "major_clean"}, "裝不了"], [{"core": ""}, "超過核心輸出"],
		[{"weapons": ["great_blade", "rifle"]}, "超過機體負載"], [{"weapons": ["spoon"]}, "沒有武器"],
		[{"kind": "crest_a", "core": "relic_frost", "skills": ["arc"]}, "不收技能"],
	]:
		var spawn: Dictionary = good.duplicate(true)
		spawn.merge(bad[0], true)
		if not bad[1] in _wrong(ctx, spawn):
			return "%s 該說「%s」，卻說「%s」" % [bad[0], bad[1], _wrong(ctx, spawn)]
	return ""


func _wrong(ctx: Dictionary, spawn: Dictionary) -> String:
	var world = SimWorld.new()
	world.cfg = ctx.defs.duplicate(true)
	return Loadouts.install(world, {"units": [spawn]})


func _playable_case(_ctx: Dictionary) -> String:
	var cfg: Dictionary = SkillTable.data()
	cfg.merge(StatusTable.data())
	var ready: Array = cfg.skills.keys().filter(func(id): return Effects.playable(cfg, id))
	for id in ["frost_nail", "arc"]:
		if not id in ready:
			return "%s 該放得出來" % id
	for id in ["ember_trail", "blister", "fall_fire", "frost_domain", "surge", "rock_guard", "nobody"]:
		if id in ready:
			return "%s 還沒做完，不該算放得出來" % id
	return ""


func _pick_case(ctx: Dictionary) -> String:
	var units: Array = [{"team": 0, "loadout": "lord_storm", "pos": Vector2(5.5, 5.5)}]
	for x in [10.0, 12.4, 14.8, 17.4]:
		units.append({"team": 1, "kind": "digger", "pos": Vector2(x, 5.5)})
	units.append({"team": 0, "kind": "digger", "pos": Vector2(10.0, 6.5)})
	var world = _world(ctx, units)
	var source: Dictionary = {"team": 0, "unit_id": 1, "skill": "arc", "layer": 0}
	var ids: Callable = func(shape: Dictionary, who: String) -> Array:
		return Effects.pick(world, shape, who, source, Vector2(10.0, 5.5), world.units_by_id[2]).map(func(u): return u.id)
	for want in [
		[{"target": 1}, "enemy", [2]], [{"target": 1}, "ally", []], [{"target": 1}, "self", [1]],
		[{"circle": 2.4}, "enemy", [2, 3]], [{"circle": 2.3}, "enemy", [2]], [{"circle": 2.4}, "all", [2, 3, 6]],
		[{"chain": 1, "r": 2.5}, "enemy", [2, 3]], [{"chain": 9, "r": 2.5}, "enemy", [2, 3, 4]], [{"chain": 1, "r": 2.3}, "enemy", [2]],
	]:
		if ids.call(want[0], want[1]) != want[2]:
			return "%s 對 %s 該打到 %s，卻是 %s" % [want[0], want[1], want[2], ids.call(want[0], want[1])]
	return ""


func _hurt_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [{"team": 0, "loadout": "lord_storm", "pos": Vector2(5.5, 5.5)}, {"team": 1, "kind": "digger", "pos": Vector2(9.5, 5.5)}])
	var victim = world.units[1]
	var part: Dictionary = {"shape": {"circle": 1.0}, "who": "enemy", "do": [{"op": "damage", "amount": 40}]}
	for want in [20.0, 0.0, 0.0]:
		Effects.run_part(world, part, {"team": 0, "unit_id": 1, "skill": "", "layer": 0}, Vector2(9.5, 5.5), null)
		if victim.hp != want:
			return "圈內敵人該剩 %s，卻是 %s" % [want, victim.hp]
	if world.units[0].hp != world.units[0].max_hp or victim.alive:
		return "圈外的被打到，或血歸零還活著"
	return "" if world.events.filter(func(e): return e.type == "death").size() == 1 else "死亡事件該剛好一個"
