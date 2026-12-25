extends RefCounted
## 下令邏輯（2D、3D 共用）：可控判定、分組、暫停把關與送出。game/view* 只有本檔呼叫 world.submit。
## 供 2D、3D 共用下令與速度切換；main 參數保留給呼叫端一致，目前未用。


## 這一方是不是玩家的；世界沒有 controls() 時退回「team 0＝玩家」。
static func is_player(world, team: int) -> bool:
	if world is Object and world.has_method("controls"):
		return world.controls(team) == "player"
	return team == 0


## 兩方能否互打；世界沒有 hostile() 時退回「team 不同」。
static func is_hostile(world, a: int, b: int) -> bool:
	if world is Object and world.has_method("hostile"):
		return world.hostile(a, b)
	return a != b


## 玩家蓋建築掛在哪一方：有單位的玩家方中編號最小者；找不到用 0。
static func player_team(world) -> int:
	var teams: Array = [0]
	for unit in world.units:
		teams.append(unit.team)
	teams.sort()
	for team in teams:
		if is_player(world, team):
			return team
	return 0


static func is_controllable(world, _main, unit) -> bool:
	return unit.alive and (is_player(world, unit.team) or world.cfg.enemy_mode == "player")


static func controllable_ids(world, main, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		if world.units_by_id.has(id) and is_controllable(world, main, world.units_by_id[id]):
			out.append(id)
	return out


## 現在收不收這種命令：暫停中看開關 orders_while_paused。
static func accepts(world, clock, type: String) -> bool:
	return not clock.paused or world.cfg.orders_while_paused or not type in ["MOVE", "ATTACK", "STOP", "LAYER", "SKILL"]


static func submit(world, clock, order: Dictionary) -> bool:
	if not accepts(world, clock, order.type):
		return false
	if order.has("unit_ids") and order.unit_ids.is_empty():
		return false
	return world.submit(order)


## 叫一台放招；spot＝{target_id, pos}，照這招瞄什麼只送用得到的那個。
static func cast(world, clock, id: int, skill_id: String, spot: Dictionary) -> bool:
	var order: Dictionary = {"type": "SKILL", "unit_ids": [id], "skill": skill_id}
	match world.cfg.skills[skill_id].aim:
		"unit": order["target_id"] = spot.target_id
		"self": order["pos"] = world.units_by_id[id].pos
		_: order["pos"] = spot.pos
	return submit(world, clock, order)


static func order_right(world, main, clock, ids: Array, target_id: int, ground: Vector2) -> void:
	var controlled: Array = controllable_ids(world, main, ids)
	if controlled.is_empty():
		return
	var movers: Array = []
	var attackers: Array = []
	for id in controlled:
		if target_id != -1 and is_hostile(world, world.units_by_id[id].team, world.units_by_id[target_id].team):
			attackers.append(id)
		else:
			movers.append(id)
	if not attackers.is_empty():
		submit(world, clock, {"type": "ATTACK", "unit_ids": attackers, "target_id": target_id})
	if not movers.is_empty():
		submit(world, clock, {"type": "MOVE", "unit_ids": movers, "pos": ground})


static func shift_layer(world, main, clock, ids: Array, delta: int) -> void:
	var count: int = world.cfg.get("layer_alts", [0.0]).size()
	if count <= 1:
		return
	var controlled: Array = controllable_ids(world, main, ids)
	controlled.sort()
	for id in controlled:
		var u: Variant = world.units_by_id[id]
		var value: Variant = u.get("layer_to")
		var layer_to: int = 0 if value == null else int(value)
		var target: int = clampi(layer_to + delta, 0, count - 1)
		if target == layer_to:
			continue
		if u.order.get("type", "") == "MOVE":
			submit(world, clock, {"type": "MOVE", "unit_ids": [id], "pos": u.order.pos, "layer": target})
		else:
			submit(world, clock, {"type": "LAYER", "unit_ids": [id], "layer": target})


static func next_build_kind(cfg, kind: String) -> String:
	var kinds: Array = cfg.buildings.keys()
	return kinds[posmod(kinds.find(kind) + 1, kinds.size())]


static func place(world, _main, clock, kind: String, cell: Vector2i) -> void:
	submit(world, clock, {"type": "PLACE", "kind": kind, "cell": cell, "team": player_team(world)})


static func remove_at_cell(world, _main, clock, cell: Vector2i) -> void:
	for b in world.buildings:
		if Rect2i(b.cell, b.size).has_point(cell):
			submit(world, clock, {"type": "REMOVE", "building_id": b.id})
			return


static func stop(world, main, clock, ids: Array) -> void:
	submit(world, clock, {"type": "STOP", "unit_ids": controllable_ids(world, main, ids)})


static func step_speed(world, clock, direction: int) -> void:
	var speeds: Array = world.cfg.speeds
	var index: int = speeds.find(clock.speed)
	clock.speed = speeds[clampi(index + direction, 0, speeds.size() - 1)]
