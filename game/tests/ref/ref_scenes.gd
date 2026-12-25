extends RefCounted
## 測試專用：用自寫的整數亂數排出難纏的戰場，新舊兩個世界吃同樣的命令，逐 tick 比 digest。
## 同一個種子永遠同一場。內容：三方混戰、不動單位、分層與升降、減速凍結的區域、會放招的、疊在一起、貼著牆、打到一半蓋牆拆牆。

const SimWorld = preload("res://sim/sim_world.gd")
const RefWorld = preload("res://tests/ref/ref_world.gd")
const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const LOADOUTS := ["crest_rime", "lord_volt", "squire_frost", "squire_storm", "trooper_volt", "hound_storm"]

var _seed: int


func _init(number: int) -> void:
	_seed = number * 7919 + 17


## 0 到 below−1。
func roll(below: int) -> int:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return (_seed >> 8) % below


func spot(map: Vector2i) -> Vector2:
	return Vector2(roll((map.x - 1) * 64), roll((map.y - 1) * 64)) / 64.0 + Vector2.ONE * 0.5


## 回 [defs, switches, scenario]。count＝台數；map 越小越擠。
func scene(count: int, map: Vector2i) -> Array:
	var defs: Dictionary = Defs.data()
	if roll(3) == 0:
		for kind in defs.frames:
			defs.frames[kind].hp *= 20
	if roll(4) == 0:
		defs.frames.light.speed = 40.0  # 一步走一格多：離開鄰居表的餘裕
	if roll(4) == 0:
		defs.frames.heavy.radius = 0.75
	var switches: Dictionary = Switches.defaults()
	for key in ["fire_while_moving", "auto_chase", "cover_enabled", "buildings_block_fire", "suppression_enabled", "friendly_push"]:
		if roll(3) == 0:
			switches[key] = not switches[key]
	var layered: bool = roll(3) == 0
	var buildings: Array = []
	var taken: Dictionary = {}
	for _i in range(map.x * map.y / 40):
		var kind: String = ["block", "cover", "wall", "wall"][roll(4)]
		var cell := Vector2i(roll(map.x - 2), roll(map.y - 2))
		var size: Vector2i = defs.buildings[kind].size
		var cells: Array = range(size.x * size.y).map(func(k: int) -> Vector2i: return cell + Vector2i(k % size.x, k / size.x))
		if not cells.any(func(at: Vector2i) -> bool: return taken.has(at)):
			buildings.append({"kind": kind, "cell": cell, "team": -1})
			for at in cells:
				taken[at] = true
	var units: Array = []
	var skilled: bool = roll(3) == 0
	for i in range(count):
		var unit: Dictionary = {"team": roll(3), "kind": ["light", "medium", "heavy"][roll(3)], "pos": spot(map)}
		match roll(8):
			0: unit["anchored"] = true
			1: unit.pos = units[roll(i)].pos if i > 0 else unit.pos  # 完全疊在一起
			2: unit.pos = Vector2(buildings[roll(buildings.size())].cell) + Vector2(-0.25, 0.5) if not buildings.is_empty() else unit.pos  # 卡在牆邊
		if skilled and roll(3) == 0:
			unit.erase("kind")
			unit["loadout"] = LOADOUTS[roll(LOADOUTS.size())]
		if roll(2) == 0:
			unit["squad"] = roll(6)
		if layered:
			unit["layer"] = roll(2)
		units.append(unit)
	var scenario: Dictionary = {"map_size": map, "units": units, "buildings": buildings,
		"points": [{"pos": spot(map), "radius": 2.0}],
		"sides": [{"control": "player"}, {"control": "ai"}, {"control": ["ai", "none", "player"][roll(3)]}]}
	if roll(4) == 0:
		scenario["hostile"] = [[0, 1], [1, 2]]
	if layered:
		scenario["layer_alts"] = [0.0, 3.0]
		defs.layers.cross_fire = roll(2) == 0
	if roll(2) == 0:
		scenario["zones"] = [{"pos": Vector2(map) * 0.5, "r": 5.0, "dur_s": 600.0, "every_s": 0.5, "do": [
			{"op": "status", "id": "slow", "dur_s": 1.0}, {"op": "status", "id": "frozen", "dur_s": 1.0, "if": {"stay_s": 1.5}}]}]
	return [defs, switches, scenario]


## 這一 tick 要下的命令；多半沒有。
func orders(world, map: Vector2i) -> Array:
	if world.units.is_empty() or (world.tick != 1 and roll(8) != 0):
		return []
	var team: int = roll(3)
	var ids: Array = []
	for unit in world.units:
		if unit.team == team and roll(3) != 0:
			ids.append(unit.id)
	var some: int = world.units[roll(world.units.size())].id
	match roll(8):
		0, 1, 2: return [{"type": "MOVE", "unit_ids": ids, "pos": spot(map)}]
		3: return [{"type": "MOVE", "unit_ids": ids, "pos": spot(map), "layer": roll(world.grids.size())}]
		4: return [{"type": "ATTACK", "unit_ids": ids, "target_id": some}]
		5: return [{"type": "LAYER", "unit_ids": ids, "layer": roll(world.grids.size())}]
		6: return [{"type": "PLACE", "kind": ["wall", "block"][roll(2)], "cell": Vector2i(roll(map.x), roll(map.y)), "team": 0}]
	return [{"type": "REMOVE", "building_id": 1 + roll(maxi(1, world.next_building_id))}, {"type": "STOP", "unit_ids": [some]}]


## 新舊同跑 ticks 步；回 "" 或第一個不同的地方。
static func compare(number: int, count: int, map: Vector2i, ticks: int) -> String:
	var dice = new(number)
	var made: Array = dice.scene(count, map)
	var fast = SimWorld.create(made[0], made[1], made[2])
	var slow = RefWorld.create(made[0], made[1], made[2])
	for t in range(ticks):
		for order in dice.orders(slow, map):
			var taken: bool = slow.submit(order)
			if fast.submit(order) != taken:
				return "種子 %d 第 %d tick：命令 %s 一邊收一邊不收" % [number, t, order]
		fast.step()
		RefWorld.step(slow)
		if fast.digest() != slow.digest():
			return "種子 %d（%d 台）第 %d tick 起和慢版不同：%s" % [number, count, t, _first(fast, slow)]
		if str(fast.take_events()) != str(slow.take_events()):
			return "種子 %d 第 %d tick 事件不同" % [number, t]
	return ""


static func _first(fast, slow) -> String:
	if fast.units.size() != slow.units.size():
		return "活著 %d 台，慢版 %d 台" % [fast.units.size(), slow.units.size()]
	for i in range(slow.units.size()):
		var a = fast.units[i]
		var b = slow.units[i]
		for key in ["pos", "facing", "hp", "target_id", "order", "path", "goal", "weapons", "layer", "stuck_ticks"]:
			if a.get(key) != b.get(key):
				return "單位 %d 的 %s 是 %s，慢版 %s" % [b.id, key, var_to_str(a.get(key)), var_to_str(b.get(key))]
	return "單位都相同，差在別處（事件、紀錄、接敵名單）"
