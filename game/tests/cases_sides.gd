extends RefCounted
## 多方陣營：三方混戰、同盟、第三方佔點、地圖大小、場景錯誤。整支檔是一個案例，不看案例編號。

const SimWorld = preload("res://sim/sim_world.gd")
const Sides = preload("res://sim/sides.gd")

const AI := {"control": "ai"}
const PLAYER := {"control": "player"}
const IDLE := {"control": "none"}
const FAR := Vector2(44.5, 28.5)


func run(_name: String, ctx: Dictionary) -> String:
	for part: Callable in [_default_case, _melee_case, _ally_case, _ally_points_case,
			_third_point_case, _control_case, _map_case, _error_case]:
		var reason: String = part.call(ctx)
		if reason != "":
			return reason
	return ""


func _world(ctx: Dictionary, scenario: Dictionary, switches: Dictionary = {}) -> Variant:
	var merged: Dictionary = ctx.switches.duplicate(true)
	merged.merge(switches, true)
	return SimWorld.create(ctx.defs, merged, scenario)


func _unit(team: int, pos: Vector2, kind: String = "medium") -> Dictionary:
	return {"team": team, "kind": kind, "pos": pos}


func _types(events: Array, type: String) -> Array:
	return events.filter(func(event: Dictionary) -> bool: return event.type == type)


## 沒寫 sides、hostile、map_size：玩家對 AI 兩方，地圖照 defs。
func _default_case(ctx: Dictionary) -> String:
	var world = _world(ctx, ctx.scenario)
	if world.sides.size() != 2 or world.controls(0) != "player" or world.controls(1) != "ai":
		return "預設場景不是玩家對 AI 兩方"
	if not world.hostile(0, 1) or not world.hostile(1, 0) or world.hostile(0, 0):
		return "預設兩方的敵我不對"
	if world.hostile(0, -1) or world.hostile(0, 2) or world.controls(2) != "none" or world.controls(-1) != "none":
		return "不存在的方應該沒有敵人、也沒有人下令"
	if world.grid.w != ctx.defs.map_size.x or world.grid.h != ctx.defs.map_size.y:
		return "沒寫 map_size 時地圖大小變了"
	world.cfg.enemy_mode = "player"
	return "" if world.controls(1) == "player" else "enemy_mode=player 時 AI 方應改由玩家下令"


## 三方互打：還有兩方活著就不能分勝負；最後剩一方，而且兩次跑結果相同。
func _melee_case(ctx: Dictionary) -> String:
	var scenario: Dictionary = {"sides": [AI, AI, AI], "units": [
		_unit(0, Vector2(6.5, 6.5)), _unit(0, Vector2(8.5, 6.5)),
		_unit(1, Vector2(40.5, 6.5)), _unit(1, Vector2(38.5, 6.5)), _unit(1, Vector2(40.5, 8.5), "light"),
		_unit(2, Vector2(23.5, 26.5), "heavy"), _unit(2, Vector2(25.5, 26.5), "heavy"), _unit(2, Vector2(24.5, 24.5)),
	]}
	var digests: Array = []
	for _run in range(2):
		var world = _world(ctx, scenario)
		var limit: int = 300 * int(ctx.defs.tick_hz)
		while world.winner == -1 and world.tick < limit:
			world.step()
			var alive: Dictionary = {}
			for unit in world.units:
				alive[unit.team] = true
			if (alive.size() == 1) != (world.winner != -1):
				return "第 %d tick 剩 %s 方，winner=%d" % [world.tick, str(alive.keys()), world.winner]
			if world.winner != -1 and (not alive.has(world.winner) or world.winners != [world.winner]):
				return "剩 %s 方，卻是 %s 贏" % [str(alive.keys()), str(world.winners)]
		if world.winner == -1:
			return "三方混戰 %d tick 內沒打到剩一方" % limit
		digests.append(world.digest())
	return "" if digests[0] == digests[1] else "三方混戰兩次跑結果不同"


## 0、1 同盟對 2：貼著也不互打、不算接敵、不能下令攻擊；打倒 2 就一起贏。
func _ally_case(ctx: Dictionary) -> String:
	var scenario: Dictionary = {"sides": [PLAYER, AI, IDLE], "hostile": [[0, 2], [2, 1]], "units": [
		_unit(0, Vector2(8.5, 8.5)), _unit(1, Vector2(10.5, 8.5)), _unit(2, FAR)]}
	var world = _world(ctx, scenario, {"enemy_mode": "hold", "auto_chase": true})
	for _i in range(60):
		world.step()
	if world.units[0].hp != world.units[0].max_hp or world.units[1].hp != world.units[1].max_hp:
		return "同盟互相開火"
	if world.units[0].target_id != 0 or world.units[1].target_id != 0 or not world.take_events().is_empty():
		return "同盟互相鎖定或觸發事件"
	if world.submit({"type": "ATTACK", "unit_ids": [1], "target_id": 2}):
		return "攻擊同盟的命令沒被拒絕"
	if not world.submit({"type": "ATTACK", "unit_ids": [1, 2], "target_id": 3}):
		return "兩個同盟一起攻擊敵方被拒絕"
	# 把敵方搬進射程：只有它算接敵。
	world.units_by_id[3].pos = Vector2(9.5, 11.5)
	world.step()
	var contacts: Array = _types(world.take_events(), "contact")
	if contacts.size() != 1 or contacts[0].id != 3:
		return "接敵事件應只有單位 3，得到 %s" % str(contacts)
	if world.winner != -1:
		return "敵方還活著就分出勝負"
	world.units_by_id[3].alive = false
	world.step()
	if world.winner != 0 or world.winners != [0, 1]:
		return "同盟應一起贏，得到 winner=%d winners=%s" % [world.winner, str(world.winners)]
	return ""


## 同盟佔點：不搶盟友的點、一起站不算爭奪、分著佔滿也算贏；敵方站進來才暫停。
func _ally_points_case(ctx: Dictionary) -> String:
	var here := Vector2(8.5, 8.5)
	var there := Vector2(24.5, 8.5)
	var scenario: Dictionary = {"sides": [IDLE, IDLE, IDLE], "hostile": [[0, 2], [1, 2]],
		"points": [{"pos": here, "radius": 2.0}, {"pos": there, "radius": 2.0}],
		"units": [_unit(0, here), _unit(1, here + Vector2.RIGHT), _unit(1, there), _unit(2, FAR)]}
	var world = _world(ctx, scenario, {"win_mode": "points"})
	var ticks: int = world.cfg.points.capture_ticks
	for _i in range(ticks):
		world.step()
	if world.points[0].owner != 0 or world.points[1].owner != 1:
		return "同盟一起站點應照常佔下，得到 %d、%d" % [world.points[0].owner, world.points[1].owner]
	world.units_by_id[1].pos = there
	world.units_by_id[3].pos = here + Vector2.DOWN
	for _i in range(ticks):
		world.step()
	if world.points[0].owner != 0 or world.points[1].owner != 1:
		return "同盟搶了盟友的點"
	for _i in range(world.cfg.points.hold_win_ticks):
		world.step()
	if world.winner != 0 or world.winners != [0, 1]:
		return "同盟分著佔滿全部據點應一起贏，得到 %s" % str(world.winners)
	world = _world(ctx, scenario, {"win_mode": "points"})
	world.units_by_id[4].pos = here + Vector2.LEFT
	world.step()
	if world.points[0].capture_ticks != 0 or world.points[1].capture_ticks != 1:
		return "敵方站在圈內時應暫停佔領"
	return ""


## 第三方（team 2）單獨站點：能佔下、能靠佔點贏，也能把別人的點搶過來。
func _third_point_case(ctx: Dictionary) -> String:
	var pos := Vector2(24.5, 16.5)
	var world = _world(ctx, {"sides": [IDLE, IDLE, IDLE], "points": [{"pos": pos, "radius": 2.0}],
		"units": [_unit(0, Vector2(4.5, 4.5)), _unit(1, FAR), _unit(2, pos)]}, {"win_mode": "points"})
	world.points[0].owner = 1
	for _i in range(world.cfg.points.capture_ticks):
		world.step()
	var captures: Array = _types(world.take_events(), "capture")
	if world.points[0].owner != 2 or captures.size() != 1 or captures[0].team != 2:
		return "第三方佔點失敗：owner=%d" % world.points[0].owner
	for _i in range(world.cfg.points.hold_win_ticks):
		world.step()
	return "" if world.winner == 2 else "第三方佔滿據點沒贏，winner=%d" % world.winner


## 誰下令照 sides：第 0 方也能是 AI、第 1 方也能是玩家；none 誰都不替它下令。蓋建築收得下第三方。
func _control_case(ctx: Dictionary) -> String:
	var scenario: Dictionary = {"sides": [AI, PLAYER, IDLE], "units": [
		_unit(0, Vector2(4.5, 4.5)), _unit(1, Vector2(24.5, 16.5)), _unit(2, FAR)]}
	var world = _world(ctx, scenario)
	world.step()
	if world.units[0].order.get("type", "") != "ATTACK" or not world.units[1].order.is_empty() or not world.units[2].order.is_empty():
		return "AI 應只替 control=ai 的方下令"
	scenario.units[2].pos = Vector2(24.5, 20.5)
	world = _world(ctx, scenario, {"auto_chase": true, "enemy_mode": "hold"})
	world.step()
	if world.units[1].order.get("type", "") != "ATTACK" or not world.units[2].order.is_empty():
		return "自動追擊應作用在玩家方、不作用在 none 方"
	if not world.submit({"type": "PLACE", "kind": "wall", "cell": Vector2i(30, 4), "team": 2}):
		return "第三方蓋建築被拒絕"
	if world.submit({"type": "PLACE", "kind": "wall", "cell": Vector2i(32, 4), "team": 3}):
		return "不存在的方蓋得了建築"
	return ""


## 64×48：格子、下令、走路、蓋建築都到得了舊邊界外；defs 本身不被改掉。
func _map_case(ctx: Dictionary) -> String:
	var before: Vector2i = ctx.defs.map_size
	var world = _world(ctx, {"map_size": Vector2i(64, 48), "units": [_unit(0, Vector2(46.5, 40.5))]})
	if world.grid.w != 64 or world.grid.h != 48 or ctx.defs.map_size != before:
		return "64×48 地圖沒建起來，或改到了 defs"
	var goal := Vector2(60.5, 44.5)
	if not world.submit({"type": "PLACE", "kind": "block", "cell": Vector2i(53, 42), "team": -1}):
		return "64×48 地圖舊邊界外不能蓋建築"
	if not world.submit({"type": "MOVE", "unit_ids": [1], "pos": goal}):
		return "64×48 地圖舊邊界外不能下令"
	for _i in range(600):
		world.step()
	if world.units[0].pos.distance_to(goal) > world.cfg.move.arrive_occupied:
		return "64×48 地圖單位沒走到，停在 %s" % str(world.units[0].pos)
	return ""


## 每種寫錯都要指出是哪個鍵、哪一項；create 擋下、不建半套世界。
func _error_case(ctx: Dictionary) -> String:
	var units: Array = [_unit(0, Vector2(4.5, 4.5)), _unit(2, FAR)]
	var wrong: Array = [
		[{"sides": {}}, "sides 要"],
		[{"sides": []}, "sides 要"],
		[{"sides": [PLAYER, "ai"]}, "sides[1]"],
		[{"sides": [PLAYER, {"control": "robot"}]}, "sides[1].control"],
		[{"sides": [PLAYER, {"name": "星獸"}]}, "sides[1].control"],
		[{"hostile": [0, 1]}, "hostile[0]"],
		[{"hostile": 1}, "hostile 要"],
		[{"hostile": [[0, 1], [0, 2]]}, "hostile[1]"],
		[{"hostile": [[0, 1, 2]]}, "hostile[0]"],
		[{"hostile": [["0", 1]]}, "hostile[0]"],
		[{"hostile": [[1, 1]]}, "hostile[0]"],
		[{"map_size": [64, 48]}, "map_size"],
		[{"map_size": Vector2i(64, 0)}, "map_size"],
		[{"units": units}, "units[1].team"],
		[{"buildings": [{"kind": "wall", "cell": Vector2i.ONE, "team": 2}]}, "buildings[0].team"],
	]
	for row in wrong:
		var reason: String = Sides.check(row[0])
		if not reason.contains(row[1]):
			return "%s 的錯誤訊息應提到「%s」，得到「%s」" % [str(row[0]), row[1], reason]
	for good in [{}, ctx.scenario, {"sides": [PLAYER, AI, AI], "hostile": [[2, 0]], "units": units}]:
		if Sides.check(good) != "":
			return "合法場景被擋：" + Sides.check(good)
	print("（下一行 ERROR 是故意的：不合法的場景要被擋下）")
	return "" if _world(ctx, {"hostile": [[0, 5]]}) == null else "不合法的 hostile 仍建出世界"
