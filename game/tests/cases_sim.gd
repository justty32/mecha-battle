extends RefCounted
## 僅實作 verify 指定的 T3–T8；所有世界都接收 ctx.defs。

const SimWorld = preload("res://sim/sim_world.gd")
const SimClock = preload("res://app/sim_clock.gd")


func run(name: String, ctx: Dictionary) -> String:
	match name:
		"T3":
			return _grid_case(ctx)
		"T4":
			return _path_case(ctx)
		"T5":
			return _avoidance_case(ctx)
		"T6":
			return _clock_case(ctx)
		"T7":
			return _combat_case(ctx)
		"T8":
			return _determinism_case(ctx)
	return "未知案例：" + name


func _world(ctx: Dictionary, units: Array, buildings: Array = []):
	var switches: Dictionary = ctx.switches.duplicate(true)
	switches.enemy_mode = "player"
	return SimWorld.create(ctx.defs, switches, {"units": units, "buildings": buildings, "points": []})


func _spawn(pos: Vector2, team: int = 0) -> Dictionary:
	return {"team": team, "kind": "medium", "pos": pos}


func _grid_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_spawn(Vector2(8.5, 8.5))])
	var cell := Vector2i(3, 3)
	if world.grid.cell_of(world.grid.cell_center(cell)) != cell:
		return "格中心無法轉回原格"
	if world.grid.cell_of(Vector2(-0.1, 0.5)) != Vector2i(-1, 0):
		return "cell_of 未使用 floor"
	if not world.submit({"type": "PLACE", "kind": "block", "cell": cell, "team": -1}):
		return "合法的 2×2 建築放置被拒絕"
	for y in range(3, 5):
		for x in range(3, 5):
			if not world.grid.is_solid(Vector2i(x, y)):
				return "2×2 建築未完整寫入 solid"
	if world.grid.can_place("block", Vector2i(4, 4), world.units):
		return "重疊建築仍可放置"
	if world.grid.can_place("block", Vector2i(8, 8), world.units):
		return "壓到單位的建築仍可放置"
	var building_id: int = world.buildings[0].id
	if not world.submit({"type": "REMOVE", "building_id": building_id}):
		return "無法移除已放置建築"
	for y in range(3, 5):
		for x in range(3, 5):
			var at := Vector2i(x, y)
			if world.grid.is_solid(at) or world.grid.occupant.get(at, 0) != 0:
				return "移除建築後佔格未恢復"
	if not world.grid.can_place("block", cell, world.units):
		return "移除後無法重新放置"
	return ""


func _path_case(ctx: Dictionary) -> String:
	var walls: Array = []
	for y in range(3, 10):
		walls.append({"kind": "wall", "cell": Vector2i(10, y), "team": -1})
	var world = _world(ctx, [_spawn(Vector2(5.5, 6.5))], walls)
	var destination := Vector2(15.5, 6.5)
	if not world.submit({"type": "MOVE", "unit_ids": [1], "pos": destination}):
		return "繞路 MOVE 被拒絕"
	var unit = world.units[0]
	for i in range(600):
		world.step()
		if world.grid.circle_hits_solid(unit.pos, unit.radius):
			return "第 %d tick 單位圓壓進實心格" % (i + 1)
		if unit.pos.distance_to(destination) < 0.3:
			return ""
	return "600 tick 內未繞牆抵達；剩餘距離 %.3f" % unit.pos.distance_to(destination)


func _avoidance_case(ctx: Dictionary) -> String:
	var spawns: Array = []
	for y in range(3):
		for x in range(2):
			spawns.append(_spawn(Vector2(4.5 + x, 8.5 + y)))
	var world = _world(ctx, spawns)
	var destination := Vector2(14.5, 9.5)
	if not world.submit({"type": "MOVE", "unit_ids": [1, 2, 3, 4, 5, 6], "pos": destination}):
		return "六台共同 MOVE 被拒絕"
	var goals: Dictionary = {}
	for unit in world.units:
		if unit.order.is_empty():
			return "六台 MOVE 未建立有效路徑"
		goals[unit.id] = unit.goal
	var reached: Dictionary = {}
	for _i in range(600):
		world.step()
		for unit in world.units:
			if unit.order.is_empty() and not reached.has(unit.id):
				# 檢查首次待命的位置；其後允許被友軍推開。
				if unit.pos.distance_to(goals[unit.id]) >= world.cfg.move.arrive_occupied:
					return "單位 %d 尚未到分配落點就停止" % unit.id
				reached[unit.id] = true
	for unit in world.units:
		if not unit.order.is_empty():
			return "六台 MOVE 在 600 tick 後仍非待命"
	for i in range(world.units.size()):
		for j in range(i + 1, world.units.size()):
			var a = world.units[i]
			var b = world.units[j]
			if a.radius + b.radius - a.pos.distance_to(b.pos) >= 0.05:
				return "六台抵達後重疊量達 0.05 格"
	var left := Vector2(6.5, 16.5)
	var right := Vector2(14.5, 16.5)
	var exchange = _world(ctx, [_spawn(left), _spawn(right)])
	if not exchange.submit({"type": "MOVE", "unit_ids": [1], "pos": right}):
		return "互換第一筆 MOVE 被拒絕"
	if not exchange.submit({"type": "MOVE", "unit_ids": [2], "pos": left}):
		return "互換第二筆 MOVE 被拒絕"
	for _i in range(600):
		exchange.step()
	if exchange.units[0].pos.distance_to(right) >= 0.3 or exchange.units[1].pos.distance_to(left) >= 0.3:
		return "面對面互換在 600 tick 內未抵達"
	if not exchange.units[0].order.is_empty() or not exchange.units[1].order.is_empty():
		return "互換抵達後未待命"
	return ""


func _clock_case(ctx: Dictionary) -> String:
	var world = _world(ctx, [_spawn(Vector2(4.5, 4.5))])
	var clock = SimClock.create(ctx.defs)
	clock.paused = true
	var before: int = world.digest()
	for _i in range(ctx.defs.tick_hz):
		var count: int = clock.advance(world.dt)
		if count != 0:
			return "暫停時仍產生 tick"
		for _tick in range(count):
			world.step()
	if world.digest() != before:
		return "暫停時世界摘要改變"
	var start: Vector2 = world.units[0].pos
	if not world.submit({"type": "MOVE", "unit_ids": [1], "pos": Vector2(8.5, 4.5)}):
		return "暫停下令失敗"
	if world.units[0].pos != start or world.tick != 0 or world.units[0].path.is_empty():
		return "暫停下令未只建立路徑"
	before = world.digest()
	if clock.advance(world.dt) != 0 or world.digest() != before:
		return "下令後暫停未維持世界"
	clock.paused = false
	for _i in range(ctx.defs.tick_hz):
		for _tick in range(clock.advance(world.dt)):
			world.step()
	if world.units[0].pos == start:
		return "解除暫停後 MOVE 沒有生效"
	clock.paused = true
	var tick_before: int = world.tick
	clock.step_requests += 1
	var single: int = clock.advance(world.dt)
	if single != 1:
		return "單步不是恰好一個 tick"
	for _tick in range(single):
		world.step()
	if world.tick != tick_before + 1 or clock.advance(world.dt) != 0:
		return "單步未推進一次或請求未清除"
	var normal = SimClock.create(ctx.defs)
	var fast = SimClock.create(ctx.defs)
	fast.speed = 2.0
	var normal_ticks: int = 0
	var fast_ticks: int = 0
	for _i in range(ctx.defs.tick_hz):
		normal_ticks += normal.advance(world.dt)
		fast_ticks += fast.advance(world.dt)
	if normal_ticks == 0 or absi(fast_ticks - normal_ticks * 2) > 1:
		return "雙倍速度未產生約兩倍 tick"
	return ""


func _combat_case(ctx: Dictionary) -> String:
	var spawns: Array = [_spawn(Vector2(4.5, 8.5)), _spawn(Vector2(9.5, 8.5), 1)]
	var open = _world(ctx, spawns)
	var covered = _world(ctx, spawns, [{"kind": "cover", "cell": Vector2i(7, 8), "team": -1}])
	var blocked = _world(ctx, spawns, [{"kind": "block", "cell": Vector2i(6, 8), "team": -1}])
	# 三個世界同樣的單位、位置與時間；只差火線上的建築。
	var open_target = open.units_by_id[2]
	var covered_target = covered.units_by_id[2]
	var blocked_a = blocked.units_by_id[1]
	var blocked_b = blocked.units_by_id[2]
	for _i in range(ctx.defs.tick_hz):
		open.step()
		covered.step()
		blocked.step()
	var open_damage: float = open_target.max_hp - open_target.hp
	var covered_damage: float = covered_target.max_hp - covered_target.hp
	if open_damage <= 0.0:
		return "射程內交火後 HP 未下降"
	if covered_damage <= 0.0 or covered_damage >= open_damage:
		return "掩體後總傷害未小於無掩體傷害（%.3f / %.3f）" % [covered_damage, open_damage]
	if blocked_a.hp != blocked_a.max_hp or blocked_b.hp != blocked_b.max_hp:
		return "阻擋物隔開火線後仍然扣血"
	for _i in range(600):
		if open.units.size() < 2:
			break
		open.step()
	if open.units.size() != 1 or open.units_by_id.size() != 1:
		return "交火後未有一方陣亡並移出 units 與 units_by_id"
	var dead_id: int = 2 if open.units[0].id == 1 else 1
	if open.units_by_id.has(dead_id) or not open.units[0].alive:
		return "死亡索引未清理或存活陣列仍包含陣亡單位"
	return ""


func _determinism_case(ctx: Dictionary) -> String:
	var digests: Array = []
	for _run in range(2):
		var world = SimWorld.create(ctx.defs, ctx.switches, ctx.scenario)
		for i in range(1800):
			world.step()
			for unit in world.units:
				if not unit.pos.is_finite():
					return "第 %d tick 單位 %d 座標非有限值" % [i + 1, unit.id]
				if unit.pos.x < 0.0 or unit.pos.y < 0.0 or unit.pos.x >= world.grid.w or unit.pos.y >= world.grid.h:
					return "第 %d tick 單位 %d 座標越界" % [i + 1, unit.id]
		digests.append(world.digest())
	if digests[0] != digests[1]:
		return "預設場景與 AI 跑 1800 tick 的兩次摘要不同"
	return ""
