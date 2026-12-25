extends RefCounted
## 不動單位（anchored）：不走路、不被推、照常開火挨打、擋得開別人。
## 只有一條案例，run() 不看代號；一律用 ctx.defs，破壞跑才會影響。

const SimWorld = preload("res://sim/sim_world.gd")
const HOME := Vector2(10.5, 6.5)


func run(_name: String, ctx: Dictionary) -> String:
	for check in [_spawn_case, _orders_case, _attack_case, _pass_case, _overlap_case, _solid_case, _arrive_case, _repeat_case, _refuse_case]:
		var reason: String = check.call(ctx)
		if reason != "":
			return reason
	return ""


func _world(ctx: Dictionary, units: Array, changes: Dictionary = {}, buildings: Array = []) -> Variant:
	var defs: Dictionary = ctx.defs.duplicate(true)
	defs.map_size = Vector2i(24, 14)
	var switches: Dictionary = ctx.switches.duplicate(true)
	switches.enemy_mode = "player"
	switches.merge(changes, true)
	return SimWorld.create(defs, switches, {"layer_alts": [0.0, 3.0], "units": units, "buildings": buildings})


func _spawn(pos: Vector2, team: int = 0, kind: String = "light") -> Dictionary:
	return {"kind": kind, "team": team, "pos": pos}


func _anchor(pos: Vector2 = HOME, team: int = 0) -> Dictionary:
	return {"kind": "heavy", "team": team, "pos": pos, "anchored": true, "host_id": 3}


func _spawn_case(ctx: Dictionary) -> String:
	var world: Variant = _world(ctx, [_spawn(Vector2(2.5, 2.5)), _anchor()])
	if world.units[0].anchored or world.units[0].host_id != 0:
		return "沒寫 anchored、host_id 的單位不是預設值"
	if not world.units[1].anchored or world.units[1].host_id != 3:
		return "場景的 anchored、host_id 沒讀進單位"
	return ""


func _orders_case(ctx: Dictionary) -> String:
	for order in [{"type": "MOVE", "pos": Vector2(18.5, 6.5)}, {"type": "MOVE", "pos": Vector2(18.5, 6.5), "layer": 1}, {"type": "LAYER", "layer": 1}]:
		var world: Variant = _world(ctx, [_anchor()])
		var unit: Variant = world.units[0]
		order["unit_ids"] = [1]
		world.submit(order)
		if not unit.path.is_empty():
			return "不動單位收到 %s 當下就排了路線" % order.type
		for _i in range(120):
			world.step()
			if unit.pos != HOME or unit.layer != 0 or unit.shift_left != 0:
				return "不動單位收到 %s 後動了" % order.type
		if not unit.order.is_empty() or not unit.path.is_empty() or unit.goal != HOME:
			return "不動單位收到 %s 後沒有回到待命" % order.type
	return ""


func _attack_case(ctx: Dictionary) -> String:
	# 2 號近、會互打；3 號在射程外，指定攻擊它時不得追過去，照打近的。
	var world: Variant = _world(ctx, [_anchor(), _spawn(Vector2(14.5, 6.5), 1), _spawn(Vector2(22.5, 6.5), 1)])
	var unit: Variant = world.units[0]
	var near: Variant = world.units[1]
	var far: Variant = world.units[2]
	if not world.submit({"type": "ATTACK", "unit_ids": [1], "target_id": 3}):
		return "不動單位的 ATTACK 被拒"
	for _i in range(120):
		world.step()
		if unit.pos != HOME or not unit.path.is_empty():
			return "不動單位為了攻擊而走路"
	if near.hp >= near.max_hp:
		return "不動單位沒有開火"
	if unit.hp >= unit.max_hp:
		return "不動單位沒有挨打"
	if far.hp != far.max_hp or unit.order.get("target_id", 0) != 3:
		return "射程外的指定攻擊沒有留著等"
	far.pos = Vector2(19.5, 6.5)
	for _i in range(120):
		world.step()
	if far.hp >= far.max_hp:
		return "指定目標進射程後沒有打它"
	unit.hp = 1.0
	for _i in range(60):
		world.step()
	return "" if not world.units_by_id.has(1) else "不動單位打不死"


## 別人正面走過來：自己一步不動，對方繞過去、不重疊、到得了。敵我都一樣。
func _pass_case(ctx: Dictionary) -> String:
	for team in [0, 1]:
		for ordered in [false, true]:
			var world: Variant = _world(ctx, [_anchor(), _spawn(Vector2(5.5, 6.5), team), _spawn(Vector2(5.5, 7.5), team, "heavy"), _spawn(Vector2(22.5, 12.5), 1)])
			var unit: Variant = world.units[0]
			for one in world.units:
				one.weapons = []
			if ordered:
				world.submit({"type": "ATTACK", "unit_ids": [1], "target_id": 4})
			var goals: Dictionary = {2: Vector2(16.5, 6.5), 3: Vector2(16.5, 5.5)}
			for id in goals:
				if not world.submit({"type": "MOVE", "unit_ids": [id], "pos": goals[id]}):
					return "MOVE 被拒"
			for _i in range(600):
				world.step()
				if unit.pos != HOME:
					return "不動單位被隊 %d 推動了" % team
				if not _clear_of(ctx, unit, [world.units_by_id[2], world.units_by_id[3]]):
					return "隊 %d 的單位穿進不動單位" % team
			for id in goals:
				if world.units_by_id[id].pos.distance_to(goals[id]) >= ctx.defs.move.arrive_occupied:
					return "隊 %d 的單位 %d 繞不過不動單位" % [team, id]
	return ""


func _clear_of(ctx: Dictionary, unit: Variant, others: Array) -> bool:
	for other in others:
		if other.pos.distance_to(unit.pos) < other.radius + unit.radius - ctx.defs.view.verify_eps:
			return false
	return true


## 一開始就重疊：全部由對方讓開；兩台不動單位、不動單位對升降中的單位，誰都不動。
func _overlap_case(ctx: Dictionary) -> String:
	for push in [true, false]:
		for first in [true, false]:
			var spawns: Array = [_anchor(), _spawn(HOME + Vector2(0.2, 0.0))]
			if not first:
				spawns.reverse()
			var world: Variant = _world(ctx, spawns, {"friendly_push": push})
			world.step()
			var fixed: Variant = world.units[0 if first else 1]
			if fixed.pos != HOME:
				return "重疊時不動單位被推開（friendly_push=%s）" % push
			if not _clear_of(ctx, fixed, [world.units[1 if first else 0]]):
				return "重疊時對方沒被擋開（friendly_push=%s）" % push
	var pair: Variant = _world(ctx, [_anchor(), _anchor(HOME + Vector2(0.2, 0.0))])
	pair.step()
	if pair.units[0].pos != HOME or pair.units[1].pos != HOME + Vector2(0.2, 0.0):
		return "兩台不動單位互推"
	var lift: Variant = _world(ctx, [_anchor(), _spawn(HOME + Vector2(0.2, 0.0))])
	lift.submit({"type": "LAYER", "unit_ids": [2], "layer": 1})
	lift.step()
	if lift.units[1].shift_left == 0:
		return "升降沒開始"
	if lift.units[0].pos != HOME or lift.units[1].pos != HOME + Vector2(0.2, 0.0):
		return "升降中的單位與不動單位互推"
	return ""


## 巨體的底座會佔格，部位就坐在實心格上：不得被格子擠出去。
func _solid_case(ctx: Dictionary) -> String:
	var world: Variant = _world(ctx, [_anchor()], {}, [{"kind": "block", "cell": Vector2i(10, 6), "team": -1}])
	for _i in range(5):
		world.step()
	return "" if world.units[0].pos == HOME else "實心格上的不動單位被擠走"


## 目的地被不動單位佔住：走到旁邊就停，不得一直繞圈。
func _arrive_case(ctx: Dictionary) -> String:
	for kind in ["light", "heavy"]:
		for offset in [Vector2.ZERO, Vector2(0.4, 0.0), Vector2(0.0, 0.8)]:
			var world: Variant = _world(ctx, [_anchor(), _spawn(Vector2(5.5, 6.5), 0, kind)])
			var walker: Variant = world.units[1]
			world.submit({"type": "MOVE", "unit_ids": [2], "pos": HOME + offset})
			for _i in range(300):
				world.step()
			if not walker.order.is_empty():
				return "%s 走向不動單位佔住的點 %s，停不下來" % [kind, offset]
			if walker.pos.distance_to(HOME) > 1.5:
				return "%s 走向不動單位佔住的點 %s，太早停" % [kind, offset]
	return ""


func _repeat_case(ctx: Dictionary) -> String:
	var digests: Array = []
	for _run in range(2):
		var world: Variant = _world(ctx, [_anchor(), _spawn(Vector2(5.5, 6.5)), _spawn(Vector2(15.5, 6.5), 1)], {"enemy_mode": "advance"})
		world.submit({"type": "MOVE", "unit_ids": [1, 2], "pos": Vector2(16.5, 6.5)})
		for _i in range(300):
			world.step()
		digests.append(world.digest())
	return "" if digests[0] == digests[1] else "有不動單位時兩次跑 digest 不同"


## 不動單位不收 MOVE／LAYER：單獨下回 false 且不進命令紀錄；混選時略過它、它的 ATTACK 留著；AI 不叫它去佔點。
func _refuse_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_anchor(), _spawn(HOME + Vector2(4.0, 0.0)), _spawn(Vector2(20.5, 6.5), 1)])
	for order in [{"type": "MOVE", "unit_ids": [1], "pos": Vector2(18.5, 6.5)}, {"type": "LAYER", "unit_ids": [1], "layer": 1}]:
		if world.submit(order) or not world.order_log.is_empty():
			return "只有不動單位的 %s 應拒收" % order.type
	if not world.submit({"type": "ATTACK", "unit_ids": [1], "target_id": 3}) or not world.submit({"type": "MOVE", "unit_ids": [1, 2], "pos": Vector2(16.5, 6.5)}):
		return "混選的 MOVE 應收下"
	if world.units_by_id[1].order.get("type", "") != "ATTACK" or world.units_by_id[2].order.get("type", "") != "MOVE":
		return "混選 MOVE 應略過不動單位並保留它的 ATTACK"
	var defs: Dictionary = ctx.defs.duplicate(true)
	var switches: Dictionary = ctx.switches.duplicate(true)
	switches.enemy_mode = "advance"
	var ai = SimWorld.create(defs, switches, {"units": [_anchor(Vector2(40.5, 16.5), 1), _spawn(Vector2(4.5, 28.5))], "points": [{"pos": Vector2(24.0, 16.0), "radius": 2.0}]})
	for i in range(60):
		ai.step()
	for entry in ai.order_log:
		if str(entry).contains("MOVE"):
			return "AI 對不動單位下了 MOVE"
	return ""
