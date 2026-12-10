extends RefCounted
## T16 小隊資料與陣形（前半：資料、陣亡、決定性）；一律用 ctx.defs，破壞跑才會影響。

const SimWorld = preload("res://sim/sim_world.gd")
const Scenario = preload("res://data/scenario.gd")
const Squads = preload("res://sim/squads.gd")
const Movement = preload("res://sim/movement.gd")
const ScenarioSquads = preload("res://data/scenario_squads.gd")
const NO_FIRE_EVENTS := ["shot", "death", "contact", "capture", "win"]


func run(name: String, ctx: Dictionary) -> String:
	match name:
		"T16":
			return _squads_case(ctx)
	return "未知案例：" + name


func _world(ctx: Dictionary, scenario: Dictionary, ai: bool = false) -> Variant:
	var switches: Dictionary = ctx.switches.duplicate(true)
	if not ai:
		switches.enemy_mode = "player"
	return SimWorld.create(ctx.defs, switches, scenario)


func _squads_case(ctx: Dictionary) -> String:
	var reason: String = _data_case(ctx)
	if reason != "":
		return reason
	reason = _death_case(ctx)
	if reason != "":
		return reason
	reason = _determinism_case(ctx)
	if reason != "":
		return reason
	return _formation_case(ctx)


func _data_case(ctx: Dictionary) -> String:
	var plain = _world(ctx, Scenario.data())
	for unit in plain.units:
		if unit.squad_id != unit.id:
			return "預設場景單位 %d 的 squad_id=%d，應等於 id" % [unit.id, unit.squad_id]
	if plain.squads.size() != 12:
		return "預設場景小隊數 %d，應為 12" % plain.squads.size()
	var world = _world(ctx, ScenarioSquads.data())
	var expect: Dictionary = {1: [1, 2, 3], 2: [4, 5], 3: [6], 4: [7, 8], 5: [9], 6: [10, 11, 12]}
	for sid in expect:
		if world.squads.get(sid) != expect[sid]:
			return "squads[%d]=%s，應為 %s" % [sid, str(world.squads.get(sid)), str(expect[sid])]
	if world.squads.size() != 10:
		return "小隊場景小隊數 %d，應為 10" % world.squads.size()
	if world.next_squad_id != 11:
		return "next_squad_id=%d，應為 11" % world.next_squad_id
	return ""


func _death_case(ctx: Dictionary) -> String:
	var world = _world(ctx, ScenarioSquads.data())
	world.units_by_id[2].alive = false
	world.step()
	if world.squads.get(1) != [1, 3] or world.units_by_id.has(2):
		return "單位 2 陣亡後 squads[1]=%s，應為 [1, 3] 且移出 units_by_id" % str(world.squads.get(1))
	world.take_events()
	world.units_by_id[4].alive = false
	world.units_by_id[5].alive = false
	world.step()
	if world.squads.has(2):
		return "小隊 2 全滅後仍留在 squads"
	for event in world.take_events():
		if not event.type in NO_FIRE_EVENTS:
			return "出現未預期的事件型別：%s" % str(event.type)
	return ""


func _determinism_case(ctx: Dictionary) -> String:
	var digests: Array = []
	for i in range(2):
		var world = _world(ctx, ScenarioSquads.data(), true)
		var order: Dictionary = {"type": "MOVE", "unit_ids": [1, 2, 3, 4, 5, 6, 7, 8, 9],
			"pos": Vector2(10.5, 26.5)}
		if not world.submit(order):
			return "小隊場景 MOVE 下令被拒"
		for t in range(300):
			world.step()
		digests.append(world.digest())
	if digests[0] != digests[1]:
		return "小隊場景兩次跑 digest 不同"
	return ""


func _formation_case(ctx: Dictionary) -> String:
	var plain = _world(ctx, Scenario.data())
	var sel: Array = []
	for id in range(1, 7):
		sel.append(plain.units_by_id[id])
	var center := Vector2(14.5, 16.5)
	if Squads.assign(plain, sel, center, 0) != Movement.assign_slots(plain, sel, center, 0):
		return "單台小隊陣形與平鋪結果不同"
	var world = _world(ctx, ScenarioSquads.data())
	var ids: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	if not world.submit({"type": "MOVE", "unit_ids": ids, "pos": Vector2(10.5, 26.5)}):
		return "小隊場景 MOVE 下令被拒"
	var slot: Dictionary = {}
	for id in ids:
		var unit = world.units_by_id[id]
		if unit.order.is_empty():
			return "單位 %d 下令後 order 為空" % id
		slot[id] = unit.order.pos
	var spacing: float = world.cfg.move.formation_spacing
	var gap: float = world.cfg.move.squad_gap
	var eps: float = world.cfg.view.verify_eps
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var d: float = slot[ids[i]].distance_to(slot[ids[j]])
			if d < spacing - eps:
				return "落點 %d 與 %d 距離 %.3f 小於間距" % [ids[i], ids[j], d]
			var a = world.units_by_id[ids[i]]
			var b = world.units_by_id[ids[j]]
			if a.squad_id != b.squad_id and d < spacing + gap - eps:
				return "隊間落點 %d 與 %d 距離 %.3f 小於隊間距" % [ids[i], ids[j], d]
	var reached: Dictionary = {}
	for _t in range(900):
		world.step()
		for id in ids:
			var unit = world.units_by_id[id]
			if unit.order.is_empty() and not reached.has(id):
				if unit.pos.distance_to(slot[id]) >= world.cfg.move.arrive_occupied:
					return "單位 %d 未到小隊落點就停止" % id
				reached[id] = true
	for id in ids:
		if not world.units_by_id[id].order.is_empty():
			return "小隊 MOVE 在 900 tick 後仍非待命"
	return ""
