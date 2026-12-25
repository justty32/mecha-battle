extends RefCounted
## 純資料世界；各系統依固定順序推進，公開欄位供呈現層讀取。

const Grid = preload("res://sim/grid.gd")
const Pathfinder = preload("res://sim/pathfinder.gd")
const Unit = preload("res://sim/unit.gd")
const Orders = preload("res://sim/orders.gd")
const Movement = preload("res://sim/movement.gd")
const Combat = preload("res://sim/combat.gd")
const Objectives = preload("res://sim/objectives.gd")
const EnemyAI = preload("res://sim/enemy_ai.gd")
const Layers = preload("res://sim/layers.gd")
const Squads = preload("res://sim/squads.gd")
const Sides = preload("res://sim/sides.gd")
const Loadouts = preload("res://sim/loadouts.gd")
const Skills = preload("res://sim/skills.gd")
const SkillAI = preload("res://sim/skill_ai.gd")
const Statuses = preload("res://sim/statuses.gd")
const Zones = preload("res://sim/zones.gd")
const Neighbors = preload("res://sim/neighbors.gd")

var cfg: Dictionary = {}
var tick: int = 0
var dt: float
var grid
var pathfinder
var grids: Array = []
var pathfinders: Array = []
var units: Array = []
var units_by_id: Dictionary = {}
var buildings: Array = []
var points: Array = []
var winner: int = -1
## 一起贏的各方（升序）；winner 是其中第一個，未分勝負時是空的。
var winners: Array = []
## 第幾方 → 場景 sides 的那一項；敵對表見 sides.gd，外面一律問 hostile()。
var sides: Array = []
var hostility: Dictionary = {}
var order_log: Array = []
var path_epoch: int = 0
var events: Array = []
var next_building_id: int = 1
var contacted_enemies: Dictionary = {}
var point_hold_team: int = -1
var point_hold_ticks: int = 0
## 小隊查表：squad_id → 存活成員 id（升序）；只查表，不拿來決定迭代順序。
var squads: Dictionary = {}
var next_squad_id: int = 1
## 有核心或場景自帶區域才為真；假的時候技能、狀態、區域整段不跑。
var powered: bool = false
## 地上的區域，寫法見 zones.gd。
var zones: Array = []
var next_zone_id: int = 1
## 分格找鄰居的暫存，每 tick 重建；不是模擬狀態，不進 digest。
var near: Neighbors = Neighbors.new()


static func _ticks(seconds: float, tick_hz: int) -> int:
	return maxi(1, roundi(seconds * tick_hz))


## 場景的 sides、hostile、map_size 或 team 寫錯時報錯並回 null，不建半套世界。
static func create(defs: Dictionary, switches: Dictionary, scenario: Dictionary):
	var wrong: String = Sides.check(scenario)
	if wrong != "":
		push_error("場景不合法：" + wrong)
		return null
	var world = new()
	world.sides = Sides.of(scenario)
	world.hostility = Sides.hostility(scenario, world.sides.size())
	world.cfg = defs.duplicate(true)
	world.cfg.merge(switches.duplicate(true), true)
	world.dt = 1.0 / float(world.cfg.tick_hz)
	world.cfg.map_size = scenario.get("map_size", world.cfg.map_size)
	world.cfg.env = scenario.get("env", "ground")
	var z_min_value: Variant = scenario.get("z_min", 0.0)
	var z_min: float = float(z_min_value) if typeof(z_min_value) == TYPE_INT or typeof(z_min_value) == TYPE_FLOAT else 0.0
	var z_max_value: Variant = scenario.get("z_max", INF)
	var z_max: float = float(z_max_value) if typeof(z_max_value) == TYPE_INT or typeof(z_max_value) == TYPE_FLOAT else INF
	var max_layers: int = world.cfg.layers.max_count
	var max_layers_value: Variant = scenario.get("max_layers", max_layers)
	if typeof(max_layers_value) == TYPE_INT and max_layers_value >= 1 and max_layers_value <= max_layers:
		max_layers = int(max_layers_value)
	world.cfg.z_min = z_min
	world.cfg.z_max = z_max
	world.cfg.layer_alts = Layers.valid_alts(scenario.get("layer_alts"), max_layers, z_min, z_max)
	world.cfg.layers.shift_ticks = _ticks(world.cfg.layers.shift_s, world.cfg.tick_hz)
	wrong = Loadouts.install(world, scenario)
	if wrong != "":
		push_error("場景不合法：" + wrong)
		return null
	# 保留秒制原值，另外提供規則直接使用的整數 tick 欄位。
	for weapon in world.cfg.weapons.values():
		weapon.cooldown_ticks = _ticks(weapon.cooldown, world.cfg.tick_hz)
	world.cfg.move.stuck_ticks = _ticks(world.cfg.move.stuck_s, world.cfg.tick_hz)
	world.cfg.move.repath_ticks = _ticks(world.cfg.move.repath_s, world.cfg.tick_hz)
	world.cfg.ai.think_ticks = _ticks(world.cfg.ai.think_s, world.cfg.tick_hz)
	world.cfg.points.capture_ticks = _ticks(world.cfg.points.capture_s, world.cfg.tick_hz)
	world.cfg.points.hold_win_ticks = _ticks(world.cfg.points.hold_win_s, world.cfg.tick_hz)
	for k in range(Layers.count(world.cfg)):
		world.grids.append(Grid.new(world.cfg))
		world.pathfinders.append(Pathfinder.new(world.grids[k]))
	world.grid = world.grids[0]
	world.pathfinder = world.pathfinders[0]
	var squad_keys: Dictionary = {}
	for spawn in scenario.get("units", []):
		var unit = Unit.new(world.units.size() + 1, spawn, world.cfg)
		world.units.append(unit)
		world.units_by_id[unit.id] = unit
		Squads.enroll(world, unit, spawn.get("squad"), squad_keys)
	for building in scenario.get("buildings", []):
		world.add_building(building.kind, building.cell, building.team)
	for point in scenario.get("points", []):
		world.points.append({"id": world.points.size() + 1, "pos": point.pos,
			"radius": point.radius, "owner": -1, "progress": 0.0,
			"capture_team": -1, "capture_ticks": 0})
	# 場景自帶的區域：{pos, r, dur_s, every_s, do}，選填 team（預設 −1 無主）、layer、who（預設 all）。
	for zone in scenario.get("zones", []):
		Zones.add(world, zone, zone.get("who", "all"), {"team": zone.get("team", -1), "unit_id": 0, "skill": "", "layer": zone.get("layer", 0)}, zone.pos)
	return world


## 這兩方打不打；同一方、盟友、中立與不存在的方（含 -1）都是 false。
func hostile(team_a: int, team_b: int) -> bool:
	return hostility.has(Vector2i(team_a, team_b))


## 誰替這一方下令："player"／"ai"／"none"。開關 enemy_mode＝player 時，AI 方改由玩家下令。
func controls(team: int) -> String:
	if team < 0 or team >= sides.size():
		return "none"
	var control: String = sides[team].control
	return "player" if control == "ai" and cfg.enemy_mode == "player" else control


## 這台現在能不能放這招；""＝可以，否則回原因碼（見 skills.gd）。畫面層由此問，不直接用 sim 的檔。
func can_cast(unit_id: int, skill_id: String, target_id: int, pos: Vector2) -> String:
	if not units_by_id.has(unit_id):
		return "no_skill"
	return Skills.can_cast(self, units_by_id[unit_id], skill_id, target_id, pos)


func submit(order: Dictionary) -> bool:
	if not Orders.apply(self, order):
		return false
	order_log.append({"tick": tick, "order": order.duplicate(true)})
	return true


func step() -> void:
	EnemyAI.step(self)
	if powered:
		SkillAI.step(self)
		Statuses.step(self)
		Skills.step(self)
		Zones.step(self)
	Movement.step(self)
	Combat.step(self)
	Objectives.step(self)
	settle()


## 一個 tick 的收尾：移除死者、清掉指向死者的目標、推進 tick。
func settle() -> void:
	var survivors: Array = []
	for unit in units:
		if unit.alive:
			survivors.append(unit)
		else:
			units_by_id.erase(unit.id)
			Squads.bury(self, unit)
	units = survivors
	for unit in units:
		if unit.target_id != 0 and not units_by_id.has(unit.target_id):
			if unit.order.get("type", "") == "ATTACK":
				unit.stop()
			else:
				unit.target_id = 0
	tick += 1


func take_events() -> Array:
	var taken: Array = events
	events = []
	return taken


func add_building(kind: String, cell: Vector2i, team: int) -> void:
	var building: Dictionary = {"id": next_building_id, "kind": kind,
		"cell": cell, "size": cfg.buildings[kind].size, "team": team}
	next_building_id += 1
	buildings.append(building)
	_sync_building(building, true)


func remove_building(building: Dictionary) -> void:
	_sync_building(building, false)
	buildings.erase(building)


func _sync_building(building: Dictionary, present: bool) -> void:
	for k in range(grids.size()):
		if not Layers.reaches(cfg, building.kind, k):
			continue
		grids[k].write_building(building, present)
		for y in range(building.cell.y, building.cell.y + building.size.y):
			for x in range(building.cell.x, building.cell.x + building.size.x):
				var cell := Vector2i(x, y)
				pathfinders[k].set_solid(cell, grids[k].is_solid(cell))
	path_epoch += 1


func digest() -> int:
	var unit_state: Array = []
	for unit in units:
		unit_state.append([unit.id, unit.team, unit.kind, unit.pos, unit.prev_pos,
			unit.facing, unit.radius, unit.height, unit.hp, unit.max_hp, unit.speed,
			unit.weapons, unit.order, unit.path, unit.path_i, unit.target_id,
			unit.suppression, unit.alive, unit.stuck_ticks, unit.stuck_distance,
			unit.stuck_retries, unit.path_epoch, unit.goal, unit.last_target_pos,
			unit.last_repath_tick, unit.layer, unit.layer_to, unit.shift_left,
			unit.alt, unit.prev_alt, unit.squad_id, unit.anchored, unit.host_id, unit.power_state()])
	var cells: Array = []
	for k in range(grids.size()):
		var layer_cells: Array = []
		for y in range(grids[k].h):
			for x in range(grids[k].w):
				var cell := Vector2i(x, y)
				layer_cells.append([grids[k].is_solid(cell), grids[k].blocks_fire.get(cell, false),
					grids[k].cover.get(cell, false), grids[k].occupant.get(cell, 0)])
		cells.append(layer_cells)
	return hash([cfg, tick, dt, unit_state, buildings, points, winner,
		order_log, path_epoch, events, next_building_id, cells,
		contacted_enemies, point_hold_team, point_hold_ticks, squads, next_squad_id,
		sides, hostility, winners, powered, zones, next_zone_id])
