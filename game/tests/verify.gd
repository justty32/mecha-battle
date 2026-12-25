extends SceneTree
## headless 測試執行器：依序跑 T1–T30，每條印一行 PASS／FAIL／SKIP，quit(FAIL 條數)。
## 用法：--headless --path game --script res://tests/verify.gd -- [--sabotage] [--scope=sim|view|view3d|all]
## 案例檔契約：extends RefCounted；func run(name: String, ctx: Dictionary) -> String
##   回 "" ＝ PASS；"SKIP:" 開頭＝略過；其他字串＝FAIL 原因。
## 注意：案例內的執行期錯誤會讓 run() 中止並回傳預設值（typed String 會回 ""，看起來像 PASS），
## 所以 dev/verify.ps1 另以輸出中的 SCRIPT ERROR 判失敗；本執行器不能單獨當證據。

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const Scenario = preload("res://data/scenario.gd")

const CASES_SIM := "res://tests/cases_sim.gd"
const CASES_VIEW := "res://tests/cases_view.gd"
const CASES_VIEW3D := "res://tests/cases_view3d.gd"
const CASES_MESH3D := "res://tests/cases_mesh3d.gd"
const CASES_SCENE3D := "res://tests/cases_scene3d.gd"
const CASES_LAYERS := "res://tests/cases_layers.gd"
const CASES_SQUADS := "res://tests/cases_squads.gd"
const CASES_SQUADS_VIEW := "res://tests/cases_squads_view.gd"
const CASES_DATA := "res://tests/cases_data.gd"
const CASES_SIDES := "res://tests/cases_sides.gd"
const CASES_ANCHOR := "res://tests/cases_anchor.gd"
const CASES_COLORS := "res://tests/cases_colors.gd"
const CASES_TIERS := "res://tests/cases_tiers.gd"
const CASES_VILLAGE := "res://tests/cases_village.gd"
const CASES_SKILLS := "res://tests/cases_skills.gd"
const CASES_STATUSES := "res://tests/cases_statuses.gd"
const CASES_ZONES := "res://tests/cases_zones.gd"
const CASES_SKILL_VIEW := "res://tests/cases_skill_view.gd"
const CASES_POWERS_VIEW := "res://tests/cases_powers_view.gd"
const CASES_VILLAGE_RUN := "res://tests/cases_village_run.gd"
const CASES_NEIGHBORS := "res://tests/cases_neighbors.gd"

# T1 清單：files.json 的 27 支 .gd ＋ 快照附錄追加 3 支，共 30 支；z 軸再加 4 支（sim/layers.gd、
# tests/cases_layers.gd 由 Z1 建，未建前計「缺」）；小隊再加 5 支（view/squads_view.gd、tests/cases_squads_view.gd 由 S2a 建，未建前計「缺」）。
# 開放資料第一批：data/ 七支表檔與 data_check.gd、cases_data.gd；sim/sides.gd、cases_sides.gd、sim/separation.gd、cases_anchor.gd
# 由別條線寫，檔還沒進來時 T1 計「缺」、T19／T20 印 SKIP，合併後自動開跑。
const SCRIPTS_COMMON := [
	"res://data/scenarios.gd",
	"res://data/defs.gd",
	"res://data/switches.gd",
	"res://data/scenario.gd",
	"res://data/scenario_layers.gd",
	"res://data/scenario_squads.gd",
	"res://data/factions.gd",
	"res://data/elements.gd",
	"res://data/statuses.gd",
	"res://data/skills.gd",
	"res://data/mechs.gd",
	"res://data/scales.gd",
	"res://data/bodies.gd",
	"res://data/scenario_village.gd",
	"res://data/skill_icons.gd",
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
	"res://sim/layers.gd",
	"res://tests/cases_layers.gd",
	"res://tools/trace.gd",
	"res://tools/bench.gd",
	"res://tools/bench_step.gd",
	"res://tools/bench_fixture.gd",
	"res://sim/squads.gd",
	"res://tests/cases_squads.gd",
	"res://tests/data_check.gd",
	"res://tests/cases_data.gd",
	"res://sim/sides.gd",
	"res://tests/cases_sides.gd",
	"res://sim/separation.gd",
	"res://tests/cases_anchor.gd",
	"res://sim/loadouts.gd",
	"res://sim/effects.gd",
	"res://sim/skills.gd",
	"res://sim/skill_ai.gd",
	"res://sim/statuses.gd",
	"res://sim/zones.gd",
	"res://sim/neighbors.gd",
	"res://sim/pairing.gd",
	"res://sim/clearance.gd",
	"res://tests/ref/ref_world.gd",
	"res://tests/ref/ref_scenes.gd",
	"res://tests/cases_neighbors.gd",
	"res://tools/compare.gd",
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
	"res://tests/cases_colors.gd",
	"res://tools/snapshot.gd",
	"res://view/squads_view.gd",
	"res://tests/cases_squads_view.gd",
	"res://view/skill_aim.gd",
	"res://view/skill_bar.gd",
	"res://view/skill_icon.gd",
	"res://view/draw_powers.gd",
	"res://view/power_feed.gd",
]
# T1 view3d 清單：尚未存在的計為「未建」不算失敗；OPTIONAL 存在才載入。
const SCRIPTS_VIEW3D := [
	"res://data/defs3d.gd",
	"res://data/mech_parts.gd",
	"res://data/environments.gd",
	"res://view/commands.gd",
	"res://view3d/coords3d.gd",
	"res://view3d/cam_rig.gd",
	"res://view3d/pick3d.gd",
	"res://view3d/materials3d.gd",
	"res://view3d/mech_builder.gd",
	"res://view3d/world_view3d.gd",
	"res://view3d/env3d.gd",
	"res://view3d/ground3d.gd",
	"res://view3d/markers3d.gd",
	"res://view3d/overlay3d.gd",
	"res://view3d/input3d.gd",
	"res://view3d/powers3d.gd",
	"res://view3d/shot_finder.gd",
]
const SCRIPTS_VIEW3D_OPTIONAL := [
	"res://view3d/voxel_mesh.gd",
	"res://view3d/unit_nodes.gd",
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
	["T9", "3D 座標與鏡頭", CASES_VIEW3D, "view3d"],
	["T10", "3D 點選", CASES_VIEW3D, "view3d"],
	["T11", "機體網格", CASES_MESH3D, "view3d"],
	["T12", "3D 場景對帳", CASES_SCENE3D, "view3d"],
	["T13", "分層移動", CASES_LAYERS, "sim"],
	["T14", "跨層戰鬥", CASES_LAYERS, "sim"],
	["T15", "分層決定性", CASES_LAYERS, "sim"],
	["T16", "小隊資料與陣形", CASES_SQUADS, "sim"],
	["T17", "小隊選取與 HUD", CASES_SQUADS_VIEW, "view"],
	["T18", "資料表", CASES_DATA, "sim"],
	["T19", "多方陣營", CASES_SIDES, "sim"],
	["T20", "不動單位", CASES_ANCHOR, "sim"],
	["T21", "陣營色與場景表", CASES_COLORS, "view"],
	["T22", "分級與配裝", CASES_TIERS, "sim"],
	["T23", "村莊場景", CASES_VILLAGE, "sim"],
	["T24", "靈能與技能", CASES_SKILLS, "sim"],
	["T25", "狀態", CASES_STATUSES, "sim"],
	["T26", "地面區域", CASES_ZONES, "sim"],
	["T27", "選招與圖示列", CASES_SKILL_VIEW, "view"],
	["T28", "靈能與狀態畫面", CASES_POWERS_VIEW, "view3d"],
	["T29", "村莊整場", CASES_VILLAGE_RUN, "sim"],
	["T30", "分格找鄰居同結果", CASES_NEIGHBORS, "sim"],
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
	if not scope in ["all", "sim", "view", "view3d"]:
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
	var unbuilt: int = 0
	if scope == "view3d" or scope == "all":
		for p in SCRIPTS_VIEW3D:
			if FileAccess.file_exists(p):
				list.append(p)
			else:
				unbuilt += 1
		for p in SCRIPTS_VIEW3D_OPTIONAL:
			if FileAccess.file_exists(p):
				list.append(p)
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
	var tail: String = "(載入 %d／缺 %d／未建 %d)" % [loaded, missing, unbuilt]
	if bad.is_empty():
		print("PASS T1 腳本可載入 %s" % tail)
	else:
		_fails += 1
		print("FAIL T1 腳本可載入: 載入失敗 %s %s" % [", ".join(bad), tail])


func _run_case(id: String, title: String, path: String, need: String, scope: String, ctx: Dictionary, cache: Dictionary) -> void:
	if scope != "all" and scope != need:
		print("SKIP %s %s: scope=%s" % [id, title, scope])
		return
	if need == "view3d" and not FileAccess.file_exists(path):
		print("SKIP %s 未建" % id)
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
