extends SceneTree
## 不開視窗的量測工具（由 dev/bench.sh 啟動）。固定排法、不用亂數；地圖大小只改 defs 的副本。
## 用法：--headless --path game --script res://tools/bench.gd -- <模式> [--n=] [--map=WxH] [--cap=秒] [--ticks=] [--sabotage]
##   tick    各系統每 tick 毫秒（三次取中位數）：contact＝兩軍貼著打（敵方 AI 開）、march＝分兩邊行軍（AI 關）
##   sub     拆開 movement 與 combat 內部
##   verify  從外面照順序呼叫各系統，逐 tick 比對 digest 與 world.step() 相同
##   path    單次尋路隨路長
##   select  全選移動那一下（--n＝選取台數）
##   spike   蓋一座建築後全體重新尋路

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const SimWorld = preload("res://sim/sim_world.gd")
const Fixture = preload("res://tools/bench_fixture.gd")
const Step = preload("res://tools/bench_step.gd")

const REPS := 3
const SYSTEMS := ["ai", "movement", "combat", "objectives", "cleanup", "total"]

var _n: int = 40
var _map := Vector2i(48, 32)
var _cap: float = 10.0
var _ticks: int = 45
var _sabotage: bool = false
## 用變數載入：sub 要呼叫私有函式，movement 改版後缺了只跳過，不讓整支工具解析失敗。
var _movement = load("res://sim/movement.gd")


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg in args.slice(1):
		var value: String = arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--n": _n = value.to_int()
			"--map": _map = Vector2i(value.get_slice("x", 0).to_int(), value.get_slice("x", 1).to_int())
			"--cap": _cap = value.to_float()
			"--ticks": _ticks = value.to_int()
			"--sabotage": _sabotage = true
	_calibrate()
	var ok: bool = true
	match args[0] if args.size() > 0 else "":
		"tick": _run_tick()
		"sub": ok = _run_sub()
		"verify": ok = _run_verify()
		"path": _run_path()
		"select": _run_select()
		"spike": _run_spike()
		_:
			printerr("BENCH 不認得的模式")
			ok = false
	quit(0 if ok else 1)


## 固定工作量的空轉時間：機器被別人佔住時會變大，用來看這一格的數字有多髒。
func _calibrate() -> void:
	var t: int = Time.get_ticks_usec()
	var sum: int = 0
	for i in range(3000000):
		sum += i & 7
	_say("CALIB busy_ms=%.1f" % _ms(t))


func _say(text: String) -> void:
	print("BENCH " + text)


static func _ms(since: int) -> float:
	return Step.ms(since)


static func _median(values: Array) -> float:
	var sorted: Array = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]


## 跑一輪；回傳 {鍵: [逐 tick 毫秒]}。超過 cap 秒就停（至少一 tick）。
func _measure(layout: String, keys: Array, split: bool) -> Dictionary:
	var world = Fixture.battle(_n, _map, layout)
	var samples: Dictionary = {}
	for key in keys:
		samples[key] = []
	var began: int = Time.get_ticks_usec()
	var orders: int = world.order_log.size()
	for tick in range(_ticks):
		var times: Dictionary = {}
		Step.step(world, times, _movement, split, _sabotage)
		world.take_events()
		for key in keys:
			samples[key].append(times[key])
		if _ms(began) > _cap * 1000.0:
			break
	samples["orders"] = world.order_log.size() - orders
	samples["order_bytes"] = var_to_bytes(world.order_log.slice(orders)).size()
	return samples


func _report(layout: String, keys: Array, split: bool, reps: int) -> void:
	var avg: Dictionary = {}
	var worst: Dictionary = {}
	for key in keys:
		avg[key] = []
		worst[key] = []
	var ticks: Array = []
	var last: Dictionary = {}
	for rep in range(reps):
		last = _measure(layout, keys, split)
		ticks.append(last[keys[0]].size())
		for key in keys:
			var sum: float = 0.0
			for value in last[key]:
				sum += value
			avg[key].append(sum / last[key].size())
			worst[key].append(last[key].max())
		var head: String = keys.back()
		_say("rep=%d layout=%s n=%d map=%dx%d ticks=%d %s_avg=%.2f" % [
			rep + 1, layout, _n, _map.x, _map.y, ticks[rep], head, avg[head][rep]])
	var parts: PackedStringArray = []
	for key in keys:
		parts.append("%s=%.2f/%.2f" % [key, _median(avg[key]), _median(worst[key])])
	var note: String = " 太慢，已停（只量到 %d/%d tick）" % [ticks.min(), _ticks] if ticks.min() < _ticks else ""
	_say("MEDIAN layout=%s n=%d map=%dx%d ticks=%d（平均/最慢 ms） %s orders=%d order_bytes=%d%s" % [
		layout, _n, _map.x, _map.y, ticks.min(), " ".join(parts), last["orders"], last["order_bytes"], note])


func _run_tick() -> void:
	for layout in ["contact", "march"]:
		_report(layout, SYSTEMS, false, REPS)


## 拆步計時要呼叫 movement 的私有函式；少一支就整個跳過。
func _can_split() -> bool:
	for name in ["_velocity", "_resolve_pair", "_finish"]:
		if not _movement.get_script_method_list().any(func(m): return m.name == name):
			_say("SKIP 拆步：movement.gd 已沒有 %s" % name)
			return false
	return true


func _run_sub() -> bool:
	if not _can_split():
		return true
	for layout in ["contact", "march"]:
		_report(layout, Step.SUBS, true, 1)
	return true


func _run_verify() -> bool:
	var all_ok: bool = true
	var splits: Array = [false, true] if _can_split() else [false]
	for layout in ["contact", "march"]:
		for split in splits:
			var normal = Fixture.battle(_n, _map, layout)
			var outside = Fixture.battle(_n, _map, layout)
			var began: int = Time.get_ticks_usec()
			var done: int = 0
			var bad: int = -1
			for tick in range(_ticks):
				normal.step()
				Step.step(outside, {}, _movement, split, _sabotage)
				done += 1
				if normal.digest() != outside.digest():
					bad = tick
					break
				normal.take_events()
				outside.take_events()
				if _ms(began) > _cap * 1000.0:
					break
			all_ok = all_ok and bad < 0
			_say("VERIFY %s layout=%s split=%s n=%d map=%dx%d ticks=%d digest=%d%s" % [
				"OK" if bad < 0 else "FAIL", layout, split, _n, _map.x, _map.y, done, outside.digest(),
				"" if bad < 0 else " 第 %d tick 起不同" % bad])
	return all_ok


func _run_path() -> void:
	for variant in ["open", "detour"]:
		for length in [10, 25, 50, 100, 150, 300]:
			var query: Dictionary = Fixture.path_query(_map, length, variant)
			if query.is_empty():
				continue
			var finder = query.world.pathfinder
			var grid = query.world.grid
			var whole: Array = []
			var astar: Array = []
			var line: Array = []
			var points: int = 0
			var began: int = Time.get_ticks_usec()
			for rep in range(REPS):
				var t: int = Time.get_ticks_usec()
				points = finder.find_path(query.from, query.to, 0.45).size()
				whole.append(_ms(t))
				t = Time.get_ticks_usec()
				var cells: int = finder.astar.get_id_path(grid.cell_of(query.from), grid.cell_of(query.to)).size()
				astar.append(_ms(t))
				t = Time.get_ticks_usec()
				grid.segment_clear(query.from, query.to, 0.45)
				line.append(_ms(t))
				if _ms(began) > _cap * 1000.0:
					break
			_say("PATH map=%dx%d kind=%s length=%d find_path=%.2f astar=%.3f one_segment_clear=%.2f waypoints=%d reps=%d%s" % [
				_map.x, _map.y, variant, length, _median(whole), _median(astar), _median(line), points,
				whole.size(), " 太慢，已停" if whole.size() < REPS else ""])


func _run_select() -> void:
	for squad in [0, 10]:
		var times: Array = []
		var slot_times: Array = []
		var accepted: bool = false
		var began: int = Time.get_ticks_usec()
		for rep in range(REPS):
			var world = Fixture.army(_n, _map, squad)
			var ids: Array = world.units.map(func(unit): return unit.id)
			var center := Vector2(_map) * Vector2(0.7, 0.5)
			var t: int = Time.get_ticks_usec()
			_movement.formation_slots(world, center, _n, 1.0, 0.45)
			slot_times.append(_ms(t))
			t = Time.get_ticks_usec()
			accepted = world.submit({"type": "MOVE", "unit_ids": ids, "pos": center})
			times.append(_ms(t))
			if _ms(began) > _cap * 1000.0:
				break
		_say("SELECT selected=%d map=%dx%d squad=%d submit_ms=%.1f formation_slots_ms=%.2f ok=%s reps=%d%s" % [
			_n, _map.x, _map.y, squad, _median(times), _median(slot_times), accepted, times.size(),
			" 太慢，已停" if times.size() < REPS else ""])


func _run_spike() -> void:
	for reach in ["near", "far"]:
		var totals: Array = []
		var placing: Array = []
		var slowest: Array = []
		var done: int = 0
		var ordered: int = 0
		for rep in range(REPS):
			var world = Fixture.battle(_n, _map, "march", reach)
			var t: int = Time.get_ticks_usec()
			var placed: bool = world.submit({"type": "PLACE", "kind": "wall", "cell": _map / 2, "team": 0})
			placing.append(_ms(t))
			assert(placed)
			# 下一 tick movement 會替每台有命令的單位做的事；逐台做才停得下來。
			var began: int = Time.get_ticks_usec()
			var sum: float = 0.0
			var worst: float = 0.0
			done = 0
			ordered = world.units.size()
			for unit in world.units:
				t = Time.get_ticks_usec()
				_movement.repath(world, unit, unit.last_target_pos)
				var cost: float = _ms(t)
				sum += cost
				worst = maxf(worst, cost)
				done += 1
				if _ms(began) > _cap * 1000.0:
					break
			totals.append(sum / done)
			slowest.append(worst)
		_say("SPIKE n=%d map=%dx%d reach=%s place_ms=%.2f repath_each_ms=%.3f repath_worst_ms=%.2f measured=%d/%d all_units_ms=%.0f%s" % [
			_n, _map.x, _map.y, reach, _median(placing), _median(totals), _median(slowest), done, ordered,
			_median(totals) * ordered, " 太慢，已停（總和為外推）" if done < ordered else ""])
