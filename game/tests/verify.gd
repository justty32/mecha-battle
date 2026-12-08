extends SceneTree
## headless 測試執行器：依序跑 T1–T8，每條印一行 PASS／FAIL／SKIP，quit(FAIL 條數)。
## 用法：--headless --path game --script res://tests/verify.gd -- [--sabotage] [--scope=sim|view|all]
## 案例檔契約：extends RefCounted；func run(name: String, ctx: Dictionary) -> String
##   回 "" ＝ PASS；"SKIP:" 開頭＝略過；其他字串＝FAIL 原因。
## 注意：案例內的執行期錯誤會讓 run() 中止並回傳預設值（typed String 會回 ""，看起來像 PASS），
## 所以 dev/verify.ps1 另以輸出中的 SCRIPT ERROR 判失敗；本執行器不能單獨當證據。

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const Scenario = preload("res://data/scenario.gd")

const CASES_SIM := "res://tests/cases_sim.gd"
const CASES_VIEW := "res://tests/cases_view.gd"

# T1 清單：files.json 的 27 支 .gd ＋ 快照附錄追加 3 支，共 30 支。
const SCRIPTS_COMMON := [
	"res://data/defs.gd",
	"res://data/switches.gd",
	"res://data/scenario.gd",
	"res://tests/verify.gd",
]
const SCRIPTS_SIM := [
	"res://sim/sim_world.gd",
	"res://sim/unit.gd",
	"res://sim/grid.gd",
	"res://sim/pathfinder.gd",
	"res://sim/movement.gd",
	"res://sim/combat.gd",
	"res://sim/orders.gd",
	"res://sim/objectives.gd",
	"res://sim/enemy_ai.gd",
	"res://app/sim_clock.gd",
	"res://tests/cases_sim.gd",
]
const SCRIPTS_VIEW := [
	"res://view/projection.gd",
	"res://view/draw_order.gd",
	"res://view/world_view.gd",
	"res://view/draw_ground.gd",
	"res://view/shapes.gd",
	"res://view/draw_overlay.gd",
	"res://view/input_controller.gd",
	"res://view/selection.gd",
	"res://view/hud.gd",
	"res://view/keymap.gd",
	"res://view/draw_list.gd",
	"res://view/svg_backend.gd",
	"res://tests/cases_view.gd",
	"res://tools/snapshot.gd",
]
const SCRIPTS_ALL_ONLY := [
	"res://app/main.gd",
]

const TESTS := [
	["T2", "投影與排序", CASES_VIEW, "view"],
	["T3", "格與佔格", CASES_SIM, "sim"],
	["T4", "繞路抵達", CASES_SIM, "sim"],
	["T5", "避讓", CASES_SIM, "sim"],
	["T6", "時鐘與暫停下令", CASES_SIM, "sim"],
	["T7", "戰鬥", CASES_SIM, "sim"],
	["T8", "整局決定性", CASES_SIM, "sim"],
]

var _fails: int = 0


func _init() -> void:
	var sabotage: bool = false
	var scope: String = "all"
	for a in OS.get_cmdline_user_args():
		if a == "--sabotage":
			sabotage = true
		elif a.begins_with("--scope="):
			scope = a.substr(8)
	if not scope in ["all", "sim", "view"]:
		print("FAIL T0 參數: 未知的 scope=%s" % scope)
		quit(1)
		return

	var defs: Dictionary = Defs.data().duplicate(true)
	if sabotage:
		_sabotage(defs)
	var ctx: Dictionary = {
		"defs": defs,
		"switches": Switches.defaults(),
		"scenario": Scenario.data(),
		"sabotage": sabotage,
	}

	_t1(scope)
	var cache: Dictionary = {}
	for t in TESTS:
		_run_case(t[0], t[1], t[2], t[3], scope, ctx, cache)
	quit(_fails)


func _sabotage(defs: Dictionary) -> void:
	for k in defs["frames"]:
		defs["frames"][k]["speed"] = 0.0
	for k in defs["weapons"]:
		defs["weapons"][k]["damage"] = 0
	defs["combat"]["cover_mult"] = 1.0


func _t1(scope: String) -> void:
	var list: Array = SCRIPTS_COMMON.duplicate()
	if scope == "sim" or scope == "all":
		list.append_array(SCRIPTS_SIM)
	if scope == "view" or scope == "all":
		list.append_array(SCRIPTS_VIEW)
	if scope == "all":
		list.append_array(SCRIPTS_ALL_ONLY)
	var loaded: int = 0
	var missing: int = 0
	var bad: Array = []
	for p in list:
		if not FileAccess.file_exists(p):
			missing += 1
			continue
		var s: Script = load(p) as Script
		if s == null or not s.can_instantiate():
			bad.append(p)
		else:
			loaded += 1
	var tail: String = "(載入 %d／缺 %d)" % [loaded, missing]
	if bad.is_empty():
		print("PASS T1 腳本可載入 %s" % tail)
	else:
		_fails += 1
		print("FAIL T1 腳本可載入: 載入失敗 %s %s" % [", ".join(bad), tail])


func _run_case(id: String, title: String, path: String, need: String, scope: String, ctx: Dictionary, cache: Dictionary) -> void:
	if scope != "all" and scope != need:
		print("SKIP %s %s: scope=%s" % [id, title, scope])
		return
	if not FileAccess.file_exists(path):
		print("SKIP %s %s: 案例檔不存在 %s" % [id, title, path])
		return
	if not cache.has(path):
		var s: Script = load(path) as Script
		cache[path] = s.new() if s != null and s.can_instantiate() else null
	var inst = cache[path]
	if inst == null:
		_fails += 1
		print("FAIL %s %s: 案例檔載入失敗 %s" % [id, title, path])
		return
	var r = inst.run(id, ctx)
	if typeof(r) != TYPE_STRING:
		_fails += 1
		print("FAIL %s %s: run() 未回傳字串（可能是執行期錯誤）" % [id, title])
	elif r == "":
		print("PASS %s %s" % [id, title])
	elif r.begins_with("SKIP:"):
		print("SKIP %s %s: %s" % [id, title, r.substr(5).strip_edges()])
	else:
		_fails += 1
		print("FAIL %s %s: %s" % [id, title, r])
