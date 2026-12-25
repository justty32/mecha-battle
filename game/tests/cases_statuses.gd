extends RefCounted
## T25 狀態：剩餘時間、數值修正、凍結與破冰、定時的燃燒與連電、旁邊的機體不受影響。
## 狀態多半由只活一拍的區域上身，時序就和真的放招一樣；一律用 ctx.defs，破壞跑才會影響。

const SimWorld = preload("res://sim/sim_world.gd")
const Statuses = preload("res://sim/statuses.gd")
const Combat = preload("res://sim/combat.gd")
const HOME := Vector2(5.5, 5.5)
const FAR := Vector2(40.5, 5.5)


func run(_name: String, ctx: Dictionary) -> String:
	for part: Callable in [_slow_case, _apply_case, _mods_case, _frozen_move_case, _frozen_fire_case, _cooldown_case, _break_case,
			_layer_case, _anchor_case, _burning_case, _beat_death_case, _beat_break_case, _shock_case, _bystander_case, _repeat_case]:
		var reason: String = part.call(ctx)
		if reason != "":
			return "%s：%s" % [part.get_method(), reason]
	return ""


## extra 是另塞的狀態列；沒有敵方下令。
func _world(ctx: Dictionary, units: Array, zones: Array = [], extra: Dictionary = {}):
	var defs: Dictionary = ctx.defs.duplicate(true)
	defs["statuses"] = extra
	var switches: Dictionary = ctx.switches.duplicate(true)
	switches.suppression_enabled = false
	switches.auto_chase = false
	var idle: Dictionary = {"pos": Vector2(1.0, 30.0), "r": 0.1, "dur_s": 600.0, "every_s": 600.0, "do": []}
	return SimWorld.create(defs, switches, {"sides": [{"control": "player"}, {"control": "none"}],
		"layer_alts": [0.0, 3.0], "units": units, "zones": zones + [idle]})


func _unit(pos: Vector2, team: int = 0, more: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"kind": "medium", "team": team, "pos": pos}
	out.merge(more)
	return out


## 只有一拍的區域：第一個 step 的區域那步把狀態上給圈內所有人。
func _touch(pos: Vector2, id: String, dur_s: float) -> Dictionary:
	return {"pos": pos, "r": 0.2, "dur_s": 0.01, "every_s": 1.0, "do": [{"op": "status", "id": id, "dur_s": dur_s}]}


func _steps(world, count: int) -> void:
	for _i in range(count):
		world.step()


func _lost(unit) -> float:
	return unit.max_hp - unit.hp


func _slow_case(ctx: Dictionary) -> String:
	var plain = _world(ctx, [_unit(HOME)])
	var slowed = _world(ctx, [_unit(HOME)], [_touch(HOME, "slow", 1.0)])
	for world in [plain, slowed]:
		world.submit({"type": "MOVE", "unit_ids": [1], "pos": FAR})
	_steps(plain, 30)
	_steps(slowed, 30)
	var full: float = plain.units[0].pos.x - HOME.x
	var half: float = slowed.units[0].pos.x - HOME.x
	if full < 1.0 or not is_equal_approx(half, full * 0.5):
		return "減速 30 tick 走了 %s，對照組 %s，該是一半" % [half, full]
	_steps(slowed, 1)
	if not is_equal_approx(slowed.units[0].pos.x - HOME.x - half, full / 30.0):
		return "第 31 次移動該回到全速"
	return "" if slowed.units[0].power_state().slice(8) == [{}, {}] else "減速過了還留著 %s" % [slowed.units[0].power_state().slice(8)]


func _apply_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_unit(HOME)])
	var unit = world.units[0]
	Statuses.apply(world, unit, "burning", 90)
	if unit.statuses != {"burning": {"left": 90, "hurt": 0.0, "next": 30}}:
		return "剛上身該是 90、0、30，卻是 %s" % unit.statuses
	_steps(world, 10)
	Statuses.on_damage(world, unit, 7.0)
	Statuses.apply(world, unit, "burning", 50)
	if unit.statuses.burning != {"left": 80, "hurt": 7.0, "next": 20}:
		return "短的不該蓋掉長的，也不該重來：%s" % unit.statuses
	Statuses.apply(world, unit, "burning", 200)
	if unit.statuses.burning != {"left": 200, "hurt": 7.0, "next": 20}:
		return "長的只該換掉剩餘時間：%s" % unit.statuses
	Combat.hurt(world, unit, 9999.0)
	Statuses.apply(world, unit, "slow", 30)
	return "死掉的還能上狀態" if unit.statuses.has("slow") else ""


func _mods_case(ctx: Dictionary) -> String:
	var rows: Dictionary = {}
	for pair in [["a", 0.1], ["b", 0.2], ["c", 0.3]]:
		rows[pair[0]] = {"name": pair[0], "tags": [], "dur_s": 1.0, "stack": "refresh", "mods": {"speed": [pair[1], 0.5]}}
	var world = _world(ctx, [_unit(HOME)], [], rows)
	var unit = world.units[0]
	for id in ["c", "b", "a"]:
		Statuses.apply(world, unit, id, 30)
	# 0.1+0.2+0.3 與 0.3+0.2+0.1 差最後一位，正好驗先後。
	if unit.mods.speed[0] != 0.1 + 0.2 + 0.3 or unit.mods.speed[1] != 0.125:
		return "三個狀態合起來不對或沒照字母序：%s" % unit.mods
	if not is_equal_approx(Statuses.mod(unit, "speed", 2.0), 2.6 * 0.125) or Statuses.mod(unit, "cooldown", 2.0) != 2.0:
		return "修正後的數值不對：%s" % Statuses.mod(unit, "speed", 2.0)
	_steps(world, 30)
	return "" if unit.statuses.is_empty() and unit.mods.is_empty() else "全部過了該是空的：%s %s" % [unit.statuses, unit.mods]


## 凍 3 秒，比卡住上限 1.5 秒長：命令要留著，解凍後走得到。
func _frozen_move_case(ctx: Dictionary) -> String:
	var goal := Vector2(9.5, 5.5)
	var world = _world(ctx, [_unit(HOME)], [_touch(HOME, "frozen", 3.0)])
	var unit = world.units[0]
	world.submit({"type": "MOVE", "unit_ids": [1], "pos": goal})
	_steps(world, 90)
	if unit.pos != HOME or unit.order.get("type", "") != "MOVE":
		return "凍 90 tick 該停在原地、留著移動命令：%s %s" % [unit.pos, unit.order]
	_steps(world, 1)
	if unit.pos == HOME:
		return "第 91 次移動該解凍了"
	world.submit({"type": "STOP", "unit_ids": [1]})
	Statuses.apply(world, unit, "frozen", 30)
	if not world.submit({"type": "MOVE", "unit_ids": [1], "pos": goal}):
		return "凍結中該照收命令"
	_steps(world, 150)
	return "" if unit.pos.distance_to(goal) < 0.2 and unit.order.is_empty() else "解凍後沒走到：%s" % unit.pos


func _shots(world, count: int, weapon: String) -> Array:
	var out: Array = []
	world.take_events()
	for _i in range(count):
		var now: int = world.tick
		world.step()
		for event in world.take_events():
			if event.type == "shot" and event.weapon == weapon:
				out.append(now)
	return out


func _duel(pos: Vector2, weapons: Array = ["rifle"]) -> Array:
	return [_unit(pos, 0, {"weapons": weapons}), _unit(pos + Vector2(4, 0), 1, {"weapons": []})]


func _frozen_fire_case(ctx: Dictionary) -> String:
	var shots: Array = _shots(_world(ctx, _duel(HOME), [_touch(HOME, "frozen", 1.0)]), 40, "rifle")
	return "" if shots == [30] else "凍 30 tick 該在第 30 tick 才開第一槍：%s" % [shots]


func _cooldown_case(ctx: Dictionary) -> String:
	var plain: Array = _shots(_world(ctx, _duel(HOME)), 50, "rifle")
	var slowed: Array = _shots(_world(ctx, _duel(HOME), [_touch(HOME, "suppressed", 6.0)]), 50, "rifle")
	if plain != [0, 15, 30, 45] or slowed != [0, 23, 46]:
		return "冷卻該是 15 與 23 tick：%s %s" % [plain, slowed]
	return ""


func _break_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_unit(HOME)])
	var unit = world.units[0]
	Statuses.apply(world, unit, "slow", 300)
	Statuses.apply(world, unit, "frozen", 90)
	Combat.hurt(world, unit, 20.0)
	_steps(world, 5)
	Statuses.apply(world, unit, "frozen", 90)
	Combat.hurt(world, unit, 19.0)
	if not Statuses.blocked(unit):
		return "累計 39 傷就破了"
	Combat.hurt(world, unit, 1.0)
	if Statuses.blocked(unit) or unit.statuses.keys() != ["slow"] or unit.mods != {"speed": [0.0, 0.5]}:
		return "累計 40 傷該當場解凍、只剩減速：%s %s" % [unit.statuses, unit.mods]
	return ""


func _layer_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_unit(HOME), _unit(Vector2(5.5, 9.5))])
	var unit = world.units[0]
	world.submit({"type": "LAYER", "unit_ids": [1], "layer": 1})
	_steps(world, 5)
	for each in world.units:
		Statuses.apply(world, each, "frozen", 120)
	world.submit({"type": "LAYER", "unit_ids": [2], "layer": 1})
	_steps(world, 60)
	if unit.layer != 1 or unit.shift_left != 0 or unit.alt != 3.0:
		return "升到一半被凍，該升完：第 %d 層、高 %s" % [unit.layer, unit.alt]
	if world.units[1].shift_left != 0 or world.units[1].layer != 0 or world.units[1].order.get("type", "") != "LAYER":
		return "凍住時不該開始升降，命令要留著"
	_steps(world, 120)
	return "" if world.units[1].layer == 1 else "解凍後該接著升"


func _anchor_case(ctx: Dictionary) -> String:
	var units: Array = _duel(HOME)
	units[0]["anchored"] = true
	var world = _world(ctx, units)
	world.submit({"type": "ATTACK", "unit_ids": [1], "target_id": 2})
	Statuses.apply(world, world.units[0], "frozen", 90)
	_steps(world, 80)
	if world.units[0].order.get("target_id", 0) != 2 or _lost(world.units[1]) != 0.0:
		return "凍住的不動單位該留著攻擊命令、不開火"
	_steps(world, 20)
	return "" if _lost(world.units[1]) > 0.0 else "解凍後該照命令開火"


func _burning_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_unit(HOME), _unit(FAR)], [_touch(HOME, "burning", 3.0)])
	var unit = world.units[0]
	var beats: Array = []
	var before: float = unit.hp
	for _i in range(200):
		var now: int = world.tick
		world.step()
		if unit.hp != before:
			beats.append([now, before - unit.hp])
			before = unit.hp
	if beats != [[30, 6.0], [60, 6.0], [90, 6.0]]:
		return "燒 3 秒該剛好三拍各 6：%s" % [beats]
	if _lost(world.units[1]) != 0.0:
		return "燒到別人了"
	Statuses.apply(world, unit, "burning", 90)
	_steps(world, 45)
	Statuses.apply(world, unit, "burning", 90)
	_steps(world, 120)
	return "" if _lost(unit) == 18.0 + 24.0 else "燒到一半續燒，節拍不該重來：共掉 %s" % _lost(unit)


func _beat_death_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_unit(HOME), _unit(HOME + Vector2(1, 0))])
	var unit = world.units[0]
	unit.hp = 6.0
	for id in ["burning", "shock", "slow"]:
		Statuses.apply(world, unit, id, 90)
	_steps(world, 29)
	if not unit.alive:
		return "第一拍之前就死了"
	world.take_events()
	_steps(world, 3)
	if unit.alive or world.units.size() != 1 or unit.statuses.shock.next != 1:
		return "第一拍該燒死，死後連電不再跑：%s" % unit.statuses
	return "" if world.take_events().filter(func(e): return e.type == "death").size() == 1 else "死亡事件該剛好一個"


## 自己的那一拍把冰打破，也可能把正在跑的狀態自己打掉。
func _beat_break_case(ctx: Dictionary) -> String:
	var row: Dictionary = {"name": "自破", "tags": [], "dur_s": 9.0, "stack": "refresh", "every_s": 1.0, "break_damage": 10,
		"mods": {"speed": [0.0, 0.5]}, "do": [{"op": "damage", "amount": 6, "element": "fire"}]}
	var world = _world(ctx, [_unit(HOME)], [], {"brittle": row})
	var unit = world.units[0]
	for id in ["brittle", "burning", "frozen"]:
		Statuses.apply(world, unit, id, 270)
	Combat.hurt(world, unit, 1.0)
	unit.statuses.frozen.hurt = 28.0
	_steps(world, 30)
	# 第一拍：自破打 6（自己累計 7），燃燒再打 6（累計 13，解除），冰累計剛好 40。
	if unit.statuses.keys() != ["burning"] or unit.mods != {} or _lost(unit) != 13.0:
		return "該只剩燃燒：%s，掉血 %s" % [unit.statuses, _lost(unit)]
	unit.statuses = {}
	Statuses.apply(world, unit, "brittle", 270)
	_steps(world, 90)
	return "" if unit.statuses.is_empty() and _lost(unit) == 25.0 else "第二拍該把自己打掉、不再有第三拍：掉血 %s" % _lost(unit)


func _shock_case(ctx: Dictionary) -> String:
	# [另一台的隊伍、距離、層, 該掉的血]
	for want in [[0, 2.4, 0, 18.0], [0, 2.6, 0, 0.0], [1, 2.0, 0, 0.0], [0, 2.0, 1, 0.0]]:
		var other: Dictionary = _unit(HOME + Vector2(want[1], 0), want[0], {"weapons": [], "layer": want[2]})
		var world = _world(ctx, [_unit(HOME, 0, {"weapons": []}), other])
		Statuses.apply(world, world.units[0], "shock", 90)
		_steps(world, 100)
		if _lost(world.units[0]) != want[3] or _lost(world.units[1]) != 0.0:
			return "旁邊是 %s 時該掉 %s，卻掉 %s" % [want.slice(0, 3), want[3], _lost(world.units[0])]
	return ""


func _bystander_case(ctx: Dictionary) -> String:
	var states: Array = []
	for touched in [false, true]:
		var zones: Array = [_touch(HOME, "frozen", 2.0), _touch(HOME, "burning", 3.0)] if touched else []
		var world = _world(ctx, [_unit(HOME)] + _duel(Vector2(30.5, 5.5), ["rifle", "cannon"]) + [_unit(Vector2(30.5, 20.5))], zones)
		world.submit({"type": "MOVE", "unit_ids": [1], "pos": Vector2(9.5, 5.5)})
		world.submit({"type": "MOVE", "unit_ids": [4], "pos": Vector2(40.5, 24.5)})
		var trail: Array = []
		for _i in range(200):
			world.step()
			for unit in world.units.slice(1):
				trail.append([unit.pos, unit.facing, unit.hp, unit.weapons.duplicate(true), unit.order.duplicate(), unit.stuck_ticks, unit.power_state().duplicate(true)])
		states.append([hash(trail), world.units[0].hp])
	if states[0][1] == states[1][1]:
		return "對照沒有意義：第一台沒被燒到"
	return "" if states[0][0] == states[1][0] else "身上沒狀態的機體也變了"


func _repeat_case(ctx: Dictionary) -> String:
	var digests: Array = []
	for _run in range(2):
		var world = _world(ctx, _duel(HOME, ["rifle", "cannon"]), [_touch(HOME, "shock", 5.0), _touch(HOME + Vector2(4, 0), "frozen", 5.0)])
		_steps(world, 200)
		digests.append(world.digest())
	return "" if digests[0] == digests[1] else "同樣的場景跑兩次不一樣"
