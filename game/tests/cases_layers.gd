extends RefCounted
## 僅實作 T13–T15；保留 ctx.defs 的速度與傷害，讓破壞跑能變紅。

const SimWorld = preload("res://sim/sim_world.gd")
const Layers = preload("res://sim/layers.gd")
const Combat = preload("res://sim/combat.gd")
const ScenarioLayers = preload("res://data/scenario_layers.gd")


func run(name: String, ctx: Dictionary) -> String:
	match name:
		"T13":
			return _movement_case(ctx)
		"T14":
			return _combat_case(ctx)
		"T15":
			return _determinism_case(ctx)
	return "未知案例：" + name


func _defs(ctx: Dictionary) -> Dictionary:
	var defs: Dictionary = ctx.defs.duplicate(true)
	defs.layers.cross_fire = true
	defs.layers.fire_while_shifting = false
	return defs


func _world(ctx: Dictionary, scenario: Dictionary, small: bool = true) -> Variant:
	var defs: Dictionary = _defs(ctx)
	if small:
		defs.map_size = Vector2i(12, 8)
	var switches: Dictionary = ctx.switches.duplicate(true)
	switches.enemy_mode = "player"
	switches.auto_chase = false
	switches.friendly_push = true
	switches.buildings_block_fire = true
	switches.suppression_enabled = false
	return SimWorld.create(defs, switches, scenario)


func _spawn(pos: Vector2, layer: int = 0, team: int = 0) -> Dictionary:
	return {"kind": "light", "team": team, "pos": pos, "layer": layer}


func _scene(units: Array, buildings: Array = []) -> Dictionary:
	return {"layer_alts": [0.0, 3.0], "units": units, "buildings": buildings, "points": []}


func _movement_case(ctx: Dictionary) -> String:
	if Layers.valid_alts([1.0, 4.0], 4, 1.0, 5.0) != [1.0, 4.0]:
		return "有效自訂高度未通過"
	if Layers.valid_alts([1.0, 6.0], 4, 1.0, 5.0) != [1.0]:
		return "超出高度上限未回退"
	if Layers.valid_alts([0.0, 3.0], 4) != [0.0, 3.0]:
		return "預設高度驗證結果改變"
	var walls: Array = []
	for y in range(8):
		walls.append({"kind": "wall", "cell": Vector2i(5, y), "team": -1})
	var start := Vector2(2.5, 3.5)
	var goal := Vector2(8.5, 3.5)
	var world: Variant = _world(ctx, _scene([_spawn(start)], walls))
	var unit: Variant = world.units[0]
	if not world.submit({"type": "MOVE", "unit_ids": [1], "pos": goal}):
		return "地面 MOVE 被拒絕"
	for _i in range(120):
		world.step()
	if unit.pos.distance_to(goal) < 0.3:
		return "地面 MOVE 穿越封閉牆"
	if not world.submit({"type": "MOVE", "unit_ids": [1], "pos": goal, "layer": 1}):
		return "上升 MOVE 被拒絕"
	if unit.order.get("layer", -1) != 1 or unit.goal != goal:
		return "上升 MOVE 下令時清掉命令"
	for _i in range(240):
		world.step()
	if unit.layer != 1 or unit.alt != 3.0 or unit.pos.distance_to(goal) >= 0.3 or not unit.order.is_empty():
		return "上升 MOVE 未越牆抵達高層"
	if not world.submit({"type": "MOVE", "unit_ids": [1], "pos": start, "layer": 0}):
		return "下降 MOVE 被拒絕"
	var descended_early: bool = false
	for _i in range(360):
		world.step()
		if unit.alt < 3.0 and unit.pos.distance_to(start) >= 0.3:
			descended_early = true
	if not descended_early:
		return "移動中下令下降，未抵達前高度未開始下降"
	if unit.layer != 0 or unit.alt != 0.0 or unit.pos.distance_to(start) >= 0.3 or not unit.order.is_empty():
		return "下降 MOVE 未返回地面原側"
	var rising: Variant = _world(ctx, _scene([_spawn(Vector2(2.5, 3.5))]))
	var u: Variant = rising.units[0]
	if not rising.submit({"type": "MOVE", "unit_ids": [1], "pos": Vector2(9.5, 3.5), "layer": 1}):
		return "邊升邊走 MOVE 被拒絕"
	for _i in range(10):
		rising.step()
	if not Layers.shifting(u) or u.pos.x <= 2.5 + 0.1:
		return "升降期間水平位置沒有變化"
	var descending: Variant = _world(ctx, _scene([_spawn(Vector2(2.5, 3.5), 1)]))
	u = descending.units[0]
	if not descending.submit({"type": "MOVE", "unit_ids": [1], "pos": Vector2(9.5, 3.5)}):
		return "移動中下降案例的 MOVE 被拒絕"
	for _i in range(5):
		descending.step()
	var before_x: float = u.pos.x
	if not descending.submit({"type": "MOVE", "unit_ids": [1], "pos": Vector2(9.5, 3.5), "layer": 0}):
		return "移動中下令下降的 MOVE 被拒絕"
	for _i in range(5):
		descending.step()
	if not Layers.shifting(u) or u.alt >= 3.0 or u.pos.x <= before_x + 0.1 or u.pos.distance_to(Vector2(9.5, 3.5)) < 0.3:
		return "移動中下令下降，未抵達前高度未開始下降或停止平移"
	var apart: Variant = _world(ctx, _scene([_spawn(start), _spawn(start, 1)]))
	var together: Variant = _world(ctx, _scene([_spawn(start), _spawn(start)]))
	for _i in range(8):
		apart.step()
		together.step()
	if apart.units[0].pos != start or apart.units[1].pos != start:
		return "異層單位互相推擠"
	if together.units[0].pos.distance_to(together.units[1].pos) < together.units[0].radius + together.units[1].radius - 0.01:
		return "同層重疊單位未被推開"
	return ""


func _combat_case(ctx: Dictionary) -> String:
	var a := Vector2(2.5, 3.5)
	var b := Vector2(6.5, 3.5)
	var block: Array = [{"kind": "block", "cell": Vector2i(4, 3), "team": -1}]
	var ground: Variant = _world(ctx, _scene([_spawn(a), _spawn(b, 0, 1)], block))
	var high: Variant = _world(ctx, _scene([_spawn(a, 1), _spawn(b, 0, 1)], block))
	ground.units[1].weapons.clear()
	high.units[1].weapons.clear()
	var ground_target: Variant = ground.units[1]
	var high_target: Variant = high.units[1]
	for _i in range(30):
		ground.step()
		high.step()
	if ground_target.hp != ground_target.max_hp:
		return "同層火線穿過 block 扣血"
	if high_target.hp >= high_target.max_hp:
		return "高層射手未越過 block 傷害地面目標"
	var near: Variant = _world(ctx, _scene([_spawn(Vector2(2.0, 2.0)), _spawn(Vector2(7.9, 2.0), 0, 1)]))
	var far: Variant = _world(ctx, _scene([_spawn(Vector2(2.0, 2.0), 1), _spawn(Vector2(7.9, 2.0), 0, 1)]))
	near.units[0].weapons = [{"kind": "rifle", "cd_left": 0}]
	far.units[0].weapons = [{"kind": "rifle", "cd_left": 0}]
	if not Combat.in_range(near, near.units[0], near.units[1]) or Combat.in_range(far, far.units[0], far.units[1]):
		return "5.9 格步槍射程未計入高差"
	var shifting: Variant = _world(ctx, _scene([_spawn(a), _spawn(b, 0, 1)]))
	shifting.units[1].weapons.clear()
	if not shifting.submit({"type": "LAYER", "unit_ids": [1], "layer": 1}):
		return "升降停火案例的 LAYER 被拒絕"
	for _i in range(shifting.cfg.layers.shift_ticks):
		shifting.step()
		if not Layers.shifting(shifting.units[0]):
			return "升降未維持規定的 tick 數"
		for event in shifting.take_events():
			if event.type == "shot":
				return "升降期間仍產生 shot"
	return ""


func _determinism_case(ctx: Dictionary) -> String:
	var scenario: Dictionary = ScenarioLayers.data().duplicate(true)
	scenario.layer_alts = [0.0, 3.0]
	var digests: Array = []
	for _run in range(2):
		var world: Variant = _world(ctx, scenario, false)
		var destination: Vector2 = world.units[0].pos
		for i in range(900):
			if i == 0 and not world.submit({"type": "MOVE", "unit_ids": [1], "pos": destination, "layer": 1}):
				return "決定性案例的 MOVE 被拒絕"
			if i == 1 and not world.submit({"type": "LAYER", "unit_ids": [1], "layer": 0}):
				return "決定性案例的 LAYER 被拒絕"
			world.step()
		digests.append(world.digest())
	if digests[0] != digests[1]:
		return "兩層場景跑 900 tick 的兩次摘要不同"
	var changed: Dictionary = scenario.duplicate(true)
	scenario.units[0].layer = 0
	changed.units[0].layer = 1
	var low: Variant = _world(ctx, scenario, false)
	var high: Variant = _world(ctx, changed, false)
	var before: int = low.digest()
	if before == high.digest():
		return "出生層不同但初始摘要相同"
	# 單獨改 layer，避免其他新欄位掩蓋 digest 漏掉 layer 的錯誤。
	low.units[0].layer = 1
	if before == low.digest():
		return "digest 未包含 layer 欄位"
	var legacy: Variant = SimWorld.create(_defs(ctx), ctx.switches, ctx.scenario)
	for i in range(301):
		if legacy.grids.size() != 1 or legacy.grid != legacy.grids[0] or legacy.pathfinder != legacy.pathfinders[0]:
			return "預設場景非單層或舊別名不指向第 0 層"
		for unit in legacy.units:
			if unit.layer != 0 or unit.alt != 0.0:
				return "預設場景出現非零層或高度"
		if i == 0 and legacy.submit({"type": "LAYER", "unit_ids": [1], "layer": 1}):
			return "單層場景接受超範圍 LAYER"
		if i < 300:
			legacy.step()
	return ""
