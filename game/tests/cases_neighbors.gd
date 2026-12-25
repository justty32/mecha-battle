extends RefCounted
## T30 加速過的路徑和慢版（tests/ref/）答案相同：整場逐 tick 比 digest、落點分配、格子查詢、最近的敵人、彈道落在誰身上。
## 這裡只跑短的；長比對用 tools/compare.gd 手動跑。

const Scenes = preload("res://tests/ref/ref_scenes.gd")
const SimWorld = preload("res://sim/sim_world.gd")
const Grid = preload("res://sim/grid.gd")
const RefGrid = preload("res://tests/ref/ref_grid.gd")
const Movement = preload("res://sim/movement.gd")
const RefMovement = preload("res://tests/ref/ref_movement.gd")
const Squads = preload("res://sim/squads.gd")
const RefSquads = preload("res://tests/ref/ref_squads.gd")
const RefEnemyAI = preload("res://tests/ref/ref_enemy_ai.gd")
const ShotFinder = preload("res://view3d/shot_finder.gd")

## [種子, 台數, 地圖, tick 數]，每場比到底、加起來要短。種子挑過：14、2 分層（前者不能跨層打），14、2、7 有會放招的，
## 22、24 有一步走一格多的，7、3 有大半徑的，2、24 有減速與凍結的區域；全部都有不動單位、疊在一起與卡在牆邊的。
const RUNS := [[14, 45, Vector2i(16, 14), 80], [2, 30, Vector2i(16, 14), 90], [22, 60, Vector2i(20, 16), 40],
	[24, 40, Vector2i(14, 14), 60], [7, 50, Vector2i(16, 14), 50], [3, 150, Vector2i(26, 20), 6]]


func run(_name: String, _ctx: Dictionary) -> String:
	for part: Callable in [_grid_case, _slots_case, _foe_case, _shot_case, _battle_case]:
		var reason: String = part.call()
		if reason != "":
			return "%s：%s" % [part.get_method(), reason]
	return ""


func _battle_case() -> String:
	for row in RUNS:
		var wrong: String = Scenes.compare(row[0], row[1], row[2], row[3])
		if wrong != "":
			return wrong
	return ""


## 蓋蓋拆拆，每次都拿同樣的點與線段問兩邊。
func _grid_case() -> String:
	var dice = Scenes.new(5)
	var made: Array = dice.scene(1, Vector2i(24, 18))
	var cfg: Dictionary = SimWorld.create(made[0], made[1], made[2]).cfg
	var fast = Grid.new(cfg)
	var slow = RefGrid.new(cfg)
	var built: Array = []
	for turn in range(60):
		if built.size() > 8 and dice.roll(2) == 0:
			var gone: Dictionary = built.pop_at(dice.roll(built.size()))
			fast.write_building(gone, false)
			slow.write_building(gone, false)
		else:
			var kind: String = ["block", "cover", "wall"][dice.roll(3)]
			var cell := Vector2i(dice.roll(22), dice.roll(16))
			if slow.can_place(kind, cell, []):
				built.append({"id": turn + 1, "kind": kind, "cell": cell, "size": cfg.buildings[kind].size})
				fast.write_building(built.back(), true)
				slow.write_building(built.back(), true)
		for _k in range(25):
			var a: Vector2 = dice.spot(Vector2i(26, 20)) - Vector2.ONE
			var b: Vector2 = dice.spot(Vector2i(26, 20)) - Vector2.ONE
			if dice.roll(3) == 0:
				b = a.lerp(b, 0.02)
			var radius: float = [0.3, 0.45, 0.75, 1.3][dice.roll(4)]
			if fast.segment_clear(a, b, radius) != slow.segment_clear(a, b, radius):
				return "segment_clear %s→%s 半徑 %s 不同" % [a, b, radius]
			var beside: Vector2 = b + Vector2(0.5, -0.5)
			if fast.same_blocker(a, beside, radius) and slow.segment_clear(a, beside, radius):
				return "same_blocker 說 %s→%s 半徑 %s 不通" % [a, beside, radius]
			if fast.circle_hits_solid(a, radius) != slow.circle_hits_solid(a, radius) or fast.push_out(a, radius) != slow.push_out(a, radius):
				return "%s 半徑 %s 的碰撞或推出不同" % [a, radius]
			var blocked: bool = slow.segment_cells(a, b).any(func(cell: Vector2i) -> bool: return slow.blocks_fire.get(cell, false))
			if fast.fire_clear(a, b) == blocked:
				return "fire_clear %s→%s 不同" % [a, b]
	return ""


## 位置取整格，同距離到處都是；重疊的也有。
func _slots_case() -> String:
	var dice = Scenes.new(9)
	for count in [2, 7, 24, 60]:
		var made: Array = dice.scene(count, Vector2i(24, 18))
		var world = SimWorld.create(made[0], made[1], made[2])
		for unit in world.units:
			unit.pos = unit.pos.round()
		for center in [Vector2(12, 9), Vector2(3.5, 3.5), Vector2(20, 15)]:
			var fast: Dictionary = Movement.assign_slots(world, world.units, center)
			var slow: Dictionary = RefMovement.assign_slots(world, world.units, center)
			if str(fast) != str(slow):
				return "%d 台到 %s 的落點不同" % [count, center]
			if str(Squads.assign(world, world.units, center)) != str(RefSquads.assign(world, world.units, center)):
				return "%d 台分隊到 %s 的落點不同" % [count, center]
	return ""


func _foe_case() -> String:
	var dice = Scenes.new(12)
	var made: Array = dice.scene(80, Vector2i(24, 18))
	var world = SimWorld.create(made[0], made[1], made[2])
	for unit in world.units:
		unit.pos = unit.pos.round()
		unit.alive = dice.roll(5) != 0
	world.near.muster(world)
	for unit in world.units:
		if world.near.nearest_foe(world, unit.team, unit.pos) != RefEnemyAI._nearest_enemy(world, unit, INF):
			return "單位 %d 的最近敵人不同" % unit.id
	return ""


## 原本的寫法：每個點掃全部單位。
func _shot_case() -> String:
	var dice = Scenes.new(21)
	var made: Array = dice.scene(120, Vector2i(16, 14))
	var units: Array = SimWorld.create(made[0], made[1], made[2]).units
	var finder: ShotFinder = ShotFinder.new(units)
	for k in range(300):
		var point: Vector2 = units[k % units.size()].pos if k % 3 == 0 else dice.spot(Vector2i(16, 14))
		var want: Variant = null
		var nearest: float = INF
		for unit in units:
			var separation: float = unit.pos.distance_squared_to(point)
			if separation < nearest and separation <= unit.radius * unit.radius:
				nearest = separation
				want = unit
		if finder.at_point(point) != want:
			return "%s 找到的單位不同" % point
	return ""
