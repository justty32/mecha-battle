extends SceneTree
## 基準軌跡工具：預設場景跑固定命令，每 tick 印一行舊式摘要 hash，供單層行為逐位元比對。
## 用法：--headless --path game --script res://tools/trace.gd -- --out <repo>/.local/tmp/<線>/<名>.txt [--ticks=N] [--perturb]
## 摘要不含 cfg、不含 z 軸新欄位、不呼叫 digest()，所以後續只做加法的改動不會改變輸出。
## 本檔是 z 軸契約第 7 節的固定工具，後續線不得修改。

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const Scenario = preload("res://data/scenario.gd")

const DEFAULT_TICKS: int = 1800
const DUMP_EVERY: int = 300
const PERTURB_SPEED: float = 1.01


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var output: String = ""
	var ticks: int = DEFAULT_TICKS
	var perturb: bool = false
	var index: int = 0
	while index < args.size():
		if args[index] == "--out" and index + 1 < args.size():
			index += 1
			output = args[index]
		elif args[index].begins_with("--ticks="):
			ticks = args[index].trim_prefix("--ticks=").to_int()
		elif args[index] == "--perturb":
			perturb = true
		else:
			push_error("TRACE: unknown or incomplete argument: " + args[index])
			quit(2)
			return
		index += 1
	var repo: String = ProjectSettings.globalize_path("res://").replace("\\", "/").trim_suffix("/").get_base_dir()
	var allowed: String = repo.path_join(".local/tmp").simplify_path() + "/"
	output = output.replace("\\", "/").simplify_path()
	if ticks < 1 or not output.is_absolute_path() or not output.to_lower().begins_with(allowed.to_lower()):
		push_error("TRACE: use --out <repo>/.local/tmp/<name>.txt [--ticks=N] [--perturb]")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(output.get_base_dir()) != OK:
		push_error("TRACE: cannot create " + output.get_base_dir())
		quit(2)
		return

	var defs: Dictionary = Defs.data().duplicate(true)
	if perturb:
		for kind in defs.frames:
			defs.frames[kind].speed *= PERTURB_SPEED
	var script = load("res://sim/sim_world.gd")
	var world = script.create(defs, Switches.defaults(), Scenario.data())
	var lines: PackedStringArray = PackedStringArray()
	for t in range(ticks):
		var result: String = "-"
		var order: Dictionary = _order_at(t)
		if not order.is_empty():
			result = str(world.submit(order))
		world.step()
		var events: Array = world.take_events()
		lines.append("%d %s %d" % [t, result, _summary(world, events)])
		if world.tick % DUMP_EVERY == 0:
			lines.append(_dump(world))
	var done: String = "TRACE OK ticks=%d" % ticks
	lines.append(done)
	var file: FileAccess = FileAccess.open(output, FileAccess.WRITE)
	if file == null:
		push_error("TRACE: cannot write " + output)
		quit(2)
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print(done)
	quit(0)


## 契約第 7 節的固定命令；該 tick 的 step 前送出。
static func _order_at(t: int) -> Dictionary:
	match t:
		10:
			return {"type": "MOVE", "unit_ids": [1, 2, 3, 4, 5, 6], "pos": Vector2(24, 16)}
		300:
			return {"type": "ATTACK", "unit_ids": [1, 2], "target_id": 7}
		450:
			return {"type": "STOP", "unit_ids": [3]}
		500:
			return {"type": "PLACE", "kind": "block", "cell": Vector2i(22, 4), "team": 0}
		700:
			return {"type": "REMOVE", "building_id": 13}
		900:
			return {"type": "MOVE", "unit_ids": [4, 5, 6], "pos": Vector2(40, 16)}
	return {}


## 照 HEAD 時的 digest() 自組：單位 25 欄、第 0 層格四旗標；不含 cfg 與 dt。
static func _summary(world, events: Array) -> int:
	var unit_rows: Array = []
	for unit in world.units:
		unit_rows.append([unit.id, unit.team, unit.kind, unit.pos, unit.prev_pos,
			unit.facing, unit.radius, unit.height, unit.hp, unit.max_hp, unit.speed,
			unit.weapons, unit.order, unit.path, unit.path_i, unit.target_id,
			unit.suppression, unit.alive, unit.stuck_ticks, unit.stuck_distance,
			unit.stuck_retries, unit.path_epoch, unit.goal, unit.last_target_pos,
			unit.last_repath_tick])
	var grid = world.grid
	var cells: Array = []
	for y in range(grid.h):
		for x in range(grid.w):
			var cell := Vector2i(x, y)
			cells.append([grid.is_solid(cell), grid.blocks_fire.get(cell, false),
				grid.cover.get(cell, false), grid.occupant.get(cell, 0)])
	return hash([world.tick, unit_rows, world.buildings, world.points, world.winner,
		world.order_log, world.path_epoch, events, world.next_building_id, cells,
		world.contacted_enemies, world.point_hold_team, world.point_hold_ticks])


static func _dump(world) -> String:
	var parts: PackedStringArray = PackedStringArray(["D %d" % world.tick])
	for unit in world.units:
		parts.append("%d:%s:%s" % [unit.id, var_to_str(unit.pos), var_to_str(unit.hp)])
	return " ".join(parts)
