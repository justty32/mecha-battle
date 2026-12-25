extends RefCounted
## bench.gd／bench3d.gd 共用的固定排法：同樣引數永遠生出同一個世界。

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const SimWorld = preload("res://sim/sim_world.gd")

const KINDS := ["light", "medium", "heavy"]
const HP_SCALE := 1000000.0  # 量測中不死人，台數固定為 N
const NEAR := 8.0            # 短命令的距離（格）


static func defs(map: Vector2i) -> Dictionary:
	var out: Dictionary = Defs.data().duplicate(true)
	out.map_size = map
	for kind in out.frames:
		out.frames[kind].hp *= HP_SCALE
	return out


## 一方的方陣。front＝最前排的 x，dir＝往後排的方向；塞不下就縮間距（單位會重疊）。
static func _block(team: int, count: int, map: Vector2i, front: float, dir: float, depth: float) -> Array:
	var spacing: float = minf(1.0, sqrt(depth * (map.y - 2.0) / maxi(1, count)) * 0.95)
	var rows: int = clampi(ceili(sqrt(count * 2.0)), ceili(count * spacing / depth), int((map.y - 2.0) / spacing))
	var out: Array = []
	for i in range(count):
		var at := Vector2(front + dir * (i / rows) * spacing, map.y * 0.5 + (i % rows - (rows - 1) * 0.5) * spacing)
		out.append({"team": team, "kind": KINDS[i % KINDS.size()], "pos": at.clamp(Vector2.ONE * 0.5, Vector2(map) - Vector2.ONE * 0.5)})
	return out


## 每 16×16 一塊擺一座方塊與三段牆；碰到單位的不擺。
static func _buildings(map: Vector2i, units: Array) -> Array:
	var taken: Dictionary = {}
	for unit in units:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				taken[Vector2i(unit.pos) + Vector2i(dx, dy)] = true
	var out: Array = []
	for ty in range(map.y / 16):
		for tx in range(map.x / 16):
			var base := Vector2i(tx * 16, ty * 16)
			for entry in [["block", Vector2i(7, 3)], ["wall", Vector2i(3, 10)], ["wall", Vector2i(3, 11)], ["wall", Vector2i(3, 12)]]:
				var cell: Vector2i = base + entry[1]
				if not [cell, cell + Vector2i.RIGHT, cell + Vector2i.DOWN, cell + Vector2i.ONE].any(func(c): return taken.has(c)):
					out.append({"kind": entry[0], "cell": cell, "team": -1})
	return out


## layout：contact＝兩軍在中線貼著打、敵方 AI 開；march＝各在一邊走向對面、AI 關。
## 開場命令直接給直線路徑，不在佈置時尋路（尋路另外量）。
static func battle(n: int, map: Vector2i, layout: String, reach: String = "far"):
	var half: int = n / 2
	var units: Array
	if layout == "contact":
		units = _block(0, half, map, map.x * 0.5 - 1.0, -1.0, map.x * 0.5 - 2.0) \
			+ _block(1, n - half, map, map.x * 0.5 + 1.0, 1.0, map.x * 0.5 - 2.0)
	else:
		units = _block(0, half, map, map.x * 0.3, -1.0, map.x * 0.3 - 1.0) \
			+ _block(1, n - half, map, map.x * 0.7, 1.0, map.x * 0.3 - 1.0)
	var switches: Dictionary = Switches.defaults()
	switches.enemy_mode = "advance" if layout == "contact" else "player"
	var world = SimWorld.create(defs(map), switches, {"units": units, "buildings": _buildings(map, units), "points": []})
	for unit in world.units:
		if layout == "contact" and unit.team == 1:
			continue  # 交給 AI
		var to: Vector2 = Vector2(map.x - unit.pos.x, unit.pos.y)
		if layout == "contact" or reach == "near":
			to = unit.pos + Vector2(NEAR if unit.team == 0 else -NEAR, 0.0)
		unit.order = {"type": "MOVE", "pos": to}
		unit.path = PackedVector2Array([to])
		unit.path_epoch = world.path_epoch
		unit.last_repath_tick = 0
		unit.last_target_pos = to
		unit.goal = to
	return world


## 全選下令用：只有一方、無建築。squad>0＝每 squad 台一隊。
static func army(n: int, map: Vector2i, squad: int):
	var units: Array = _block(0, n, map, map.x * 0.4, -1.0, map.x * 0.4 - 1.0)
	if squad > 0:
		for i in range(units.size()):
			units[i]["squad"] = i / squad
	return SimWorld.create(defs(map), Switches.defaults(), {"units": units, "buildings": [], "points": []})


## 沿地圖對角線取長度 length 的起訖；detour＝中點擋一道牆。放不下回空字典。
static func path_query(map: Vector2i, length: int, variant: String) -> Dictionary:
	var from := Vector2(2.5, 2.5)
	var span: Vector2 = Vector2(map) - from * 2.0
	if length > span.length():
		return {}
	var to: Vector2 = (from + span.normalized() * length).floor() + Vector2.ONE * 0.5
	var buildings: Array = []
	if variant == "detour":
		var middle := Vector2i((from + to) * 0.5)
		for y in range(0, mini(map.y - 3, middle.y + maxi(3, int(absf(to.y - from.y) * 0.3)))):
			buildings.append({"kind": "wall", "cell": Vector2i(middle.x, y), "team": -1})
	var world = SimWorld.create(defs(map), Switches.defaults(), {"units": [], "buildings": buildings, "points": []})
	return {"world": world, "from": from, "to": to}
