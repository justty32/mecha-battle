extends RefCounted
## T17 小隊選取展開與 HUD 摘要；世界以 load() 取得，載入失敗回原因。

const SquadsView = preload("res://view/squads_view.gd")
const Hud = preload("res://view/hud.gd")
const Selection = preload("res://view/selection.gd")
const Proj = preload("res://view/projection.gd")
const Scenario = preload("res://data/scenario.gd")
const ScenarioSquads = preload("res://data/scenario_squads.gd")
const HUD_CLOCK := {"paused": true, "speed": 1.0}


func run(name: String, ctx: Dictionary) -> String:
	if name == "T17":
		return _case(ctx)
	return "未知案例：" + name


func _world(factory: Variant, ctx: Dictionary, scenario: Dictionary) -> Variant:
	var switches: Dictionary = ctx.switches.duplicate(true)
	switches.enemy_mode = "player"
	return factory.create(ctx.defs, switches, scenario)


func _lines(world: Variant, ids: Array, ctx: Dictionary) -> PackedStringArray:
	var sel: Selection = Selection.new()
	sel.ids = ids
	return Hud.lines(world, HUD_CLOCK, Proj.new(ctx.defs), sel)


func _count(lines: PackedStringArray, prefix: String) -> int:
	var n: int = 0
	for line in lines:
		if line.begins_with(prefix):
			n += 1
	return n


func _case(ctx: Dictionary) -> String:
	var factory: Variant = load("res://sim/sim_world.gd")
	if factory == null or not factory.can_instantiate():
		return "世界腳本無法載入"
	var world: Variant = _world(factory, ctx, ScenarioSquads.data())
	if SquadsView.expand(world, [2]) != [1, 2, 3]:
		return "expand([2])=%s，應為 [1, 2, 3]" % str(SquadsView.expand(world, [2]))
	if SquadsView.expand(world, [6]) != [6]:
		return "expand([6])=%s，應為 [6]" % str(SquadsView.expand(world, [6]))
	if SquadsView.expand(world, [2, 9]) != [1, 2, 3, 9]:
		return "expand([2, 9])=%s，應為 [1, 2, 3, 9]" % str(SquadsView.expand(world, [2, 9]))
	var fake: Dictionary = {"units": [{"id": 1, "team": 0}, {"id": 2, "team": 0}]}
	if SquadsView.expand(fake, [2]) != [2] or SquadsView.expand(fake, [1, 2]) != [1, 2]:
		return "假世界（無 squad_id）expand 應原樣保留"
	var lines: PackedStringArray = _lines(world, [1, 2, 3], ctx)
	if _count(lines, "SQ1 x3") != 1:
		return "squads 世界選 [1,2,3] 應恰一行 SQ1 x3，實得 %d 行" % _count(lines, "SQ1 x3")
	if _count(lines, "#1 ") != 0:
		return "整隊選取時不應再印逐台行 #1"
	var plain: Variant = _world(factory, ctx, Scenario.data())
	lines = _lines(plain, [1, 2], ctx)
	if _count(lines, "SQ") != 0:
		return "預設場景不應有 SQ 行"
	if _count(lines, "#1 ") != 1 or _count(lines, "#2 ") != 1:
		return "預設場景應各有一行 #1、#2"
	world.units_by_id[2].alive = false
	if SquadsView.expand(world, [1]) != [1, 3]:
		return "成員 2 陣亡後 expand([1])=%s，應為 [1, 3]" % str(SquadsView.expand(world, [1]))
	return ""
