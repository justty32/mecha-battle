extends RefCounted
## T27 選招、送令與圖示列。假世界自帶 can_cast；兩支輸入控制器用真的，只把視窗大小固定下來。

const Hud = preload("res://view/hud.gd")
const Keymap = preload("res://view/keymap.gd")
const Selection = preload("res://view/selection.gd")
const SkillAim = preload("res://view/skill_aim.gd")
const SkillBar = preload("res://view/skill_bar.gd")
const Proj = preload("res://view/projection.gd")
const CamRig = preload("res://view3d/cam_rig.gd")
const D3 = preload("res://data/defs3d.gd")
const Coords3 = preload("res://view3d/coords3d.gd")
const Input2 = preload("res://view/input_controller.gd")
const Input3 = preload("res://view3d/input3d.gd")
const Grid = preload("res://sim/grid.gd")
const SimWorld = preload("res://sim/sim_world.gd")
const SIZE := Vector2(1280.0, 720.0)
const OLD_LINES := ["PAUSED  TICK 0", "SPEED 1.0  VIEW tilt45", "KY 0.707 KZ 0.707 ANGLE 45.0", "Ctrl+1 orders_while_paused ON",
	"Ctrl+2 fire_while_moving ON", "Ctrl+3 auto_chase OFF", "Ctrl+4 cover_enabled ON", "Ctrl+5 buildings_block_fire ON",
	"Ctrl+6 suppression_enabled OFF", "Ctrl+7 win_mode annihilate", "Ctrl+8 enemy_mode advance", "Ctrl+9 auto_pause_on_contact OFF", "SELECTED 1",
	"#1 light HP100/100 CD0/0", "LMB SELECT SHIFT ADD RMB ORDER", "SPACE PAUSE . STEP -/= SPEED", "WASD/PAN MMB/DRAG WHEEL/ZOOM",
	"B BUILD RMB REMOVE ESC EXIT", "X STOP R RESET F1 DEBUG", "F2 VIEW F3 OUTLINE [/] ANGLE"]


class FakeUnit extends RefCounted:
	var id: int
	var team: int
	var pos: Vector2
	var prev_pos: Vector2:
		get: return pos
	var radius: float = 0.4
	var height: float = 1.8
	var alive: bool = true
	var skills: Array = []


## codes：{單位 id: 原因碼}，沒寫的照距離 6 判。
class FakeWorld extends RefCounted:
	var cfg: Dictionary
	var grid
	var units: Array = []
	var units_by_id: Dictionary = {}
	var codes: Dictionary = {}
	var sent: Array = []

	func add(id: int, team: int, pos: Vector2, skills: Array) -> void:
		var unit := FakeUnit.new()
		unit.id = id
		unit.team = team
		unit.pos = pos
		for skill in skills:
			unit.skills.append({"id": skill, "cd_left": 0})
		units.append(unit)
		units_by_id[id] = unit

	func can_cast(unit_id: int, skill_id: String, target_id: int, pos: Vector2) -> String:
		if codes.has(unit_id):
			return codes[unit_id]
		if cfg.skills[skill_id].aim == "unit" and not units_by_id.has(target_id):
			return "target"
		return "range" if units_by_id[unit_id].pos.distance_to(pos) > 6.0 else ""

	func submit(order: Dictionary) -> bool:
		sent.append(order)
		return true


class FakeView extends RefCounted:
	var proj
	var selection = Selection.new()
	var box_rect: Rect2 = Rect2()
	var placement: Dictionary = {}


class FakeMain extends RefCounted:
	var toggled: Array = []

	func toggle_switch(key: String) -> void: toggled.append(key)


class Fixed2 extends Input2:
	func _viewport_size() -> Vector2: return SIZE


class Fixed3 extends Input3:
	func _viewport_size() -> Vector2: return SIZE


func run(name: String, ctx: Dictionary) -> String:
	if name != "T27":
		return "未知案例：" + name
	for check in [_entries, _casting, _bar, _hud]:
		var wrong: String = check.call(ctx)
		if wrong != "":
			return wrong
	for flat in [true, false]:
		var pad: Node = Fixed2.new() if flat else Fixed3.new()
		var wrong: String = _controller(ctx, pad, flat)
		pad.free()
		if wrong != "":
			return ("2D：" if flat else "3D：") + wrong
	return ""


## 1、2 有霜釘，3 沒有，9 是敵機；2 離敵機最近。
func _world(ctx: Dictionary) -> FakeWorld:
	var world := FakeWorld.new()
	world.cfg = ctx.defs.duplicate(true)
	world.cfg.merge(ctx.switches, true)
	world.grid = Grid.new(world.cfg)
	world.cfg.skills = {"frost_nail": {"name": "霜釘", "cost": 25, "aim": "unit"},
		"dust": {"name": "揚沙", "cost": 25, "aim": "self"}, "patch": {"name": "霜地", "cost": 35, "aim": "point"}}
	world.add(1, 0, Vector2(8.0, 8.0), ["frost_nail"])
	world.add(2, 0, Vector2(10.0, 8.0), ["frost_nail"])
	world.add(3, 0, Vector2(11.0, 10.0), [])
	world.add(9, 1, Vector2(13.0, 8.0), [])
	return world


func _entries(ctx: Dictionary) -> String:
	var world: FakeWorld = _world(ctx)
	var list: Array = SkillAim.entries(world, null, [1, 2, 3])
	if list.size() != 1 or list[0].count != 2 or list[0].ready != 2 or list[0].why != "":
		return "三台兩台有霜釘應一項、2/2，實得 %s" % str(list)
	world.codes = {1: "cooldown", 2: "cooldown"}
	world.units_by_id[1].skills[0].cd_left = 3 * int(world.cfg.tick_hz)
	world.units_by_id[2].skills[0].cd_left = 2 * int(world.cfg.tick_hz)
	list = SkillAim.entries(world, null, [1, 2, 3])
	if list[0].ready != 0 or list[0].why != "cooldown" or not is_equal_approx(list[0].cd, 2.0):
		return "全在冷卻應顯示最短 2 秒，實得 %s" % str(list)
	world.codes = {1: "unplayable", 2: "unplayable"}
	if SkillBar.texts(SkillAim.entries(world, null, [1])[0], 0).why != "還沒做":
		return "unplayable 應寫「還沒做」"
	if not SkillAim.entries(world, null, [3]).is_empty() or not SkillAim.entries(world, null, []).is_empty():
		return "選取中沒有招就不該有項目"
	if not SkillAim.REASONS.has_all(["no_skill", "unplayable", "cooldown", "energy", "blocked", "aim", "target", "range", "sight"]):
		return "有原因碼沒有中文"
	return ""


func _casting(ctx: Dictionary) -> String:
	var world: FakeWorld = _world(ctx)
	var clock: Dictionary = {"paused": false}
	var sel := Selection.new()
	var spot: Dictionary = {"target_id": 9, "pos": Vector2(13.0, 8.0)}
	sel.choose([1, 2, 3])
	SkillAim.toggle(world, null, sel, 0)
	SkillAim.refresh(world, null, clock, sel, spot)
	if sel.aim != {"skill": "frost_nail", "caster": 2, "target_id": 9, "pos": spot.pos, "why": ""}:
		return "aim 應指 2 號對 9 號，實得 %s" % str(sel.aim)
	if not SkillAim.cast(world, null, clock, sel, spot, false) or not sel.aim.is_empty():
		return "放出後應離開選招"
	if world.sent != [{"type": "SKILL", "unit_ids": [2], "skill": "frost_nail", "target_id": 9}]:
		return "應只送近的 2 號，實得 %s" % str(world.sent)
	world.sent.clear()
	SkillAim.toggle(world, null, sel, 0)
	SkillAim.cast(world, null, clock, sel, spot, true)
	if world.sent.map(func(order): return order.unit_ids) != [[2], [1]]:
		return "Shift 應兩台都送、各自一筆，實得 %s" % str(world.sent)
	world.sent.clear()
	world.cfg.orders_while_paused = false
	clock.paused = true
	SkillAim.toggle(world, null, sel, 0)
	if SkillAim.cast(world, null, clock, sel, spot, true) or not world.sent.is_empty() or sel.aim.get("why") != "paused":
		return "暫停且開關關著不該送、要留著並說原因，實得 %s %s" % [world.sent, sel.aim]
	clock.paused = false
	world.codes = {1: "energy", 2: "cooldown"}
	if SkillAim.cast(world, null, clock, sel, spot, false) or sel.aim.get("why") != "energy" or sel.aim.caster != 0:
		return "沒人能放應留著並說靈能不足，實得 %s" % str(sel.aim)
	world.units_by_id[1].alive = false
	world.units_by_id[2].alive = false
	sel.prune(world)
	if not sel.aim.is_empty() or sel.ids != [3]:
		return "有這招的都死了 aim 應清空，實得 %s" % str(sel.aim)
	return ""


func _bar(ctx: Dictionary) -> String:
	var style: Dictionary = Hud.layout(ctx.defs, SIZE)
	for count in [1, 9, 40, 400]:
		var cells: Array = SkillBar.rects(style.map_area, count)
		if cells.size() != count:
			return "%d 招只排出 %d 格" % [count, cells.size()]
		for i in range(count):
			if not style.map_area.grow(0.01).encloses(cells[i]) or cells[i].intersects(style.panel):
				return "%d 招的第 %d 格跑出地圖區：%s" % [count, i, cells[i]]
			if SkillBar.hit(style.map_area, count, cells[i].get_center()) != i:
				return "%d 招的第 %d 格點不到" % [count, i]
	var labels: Array = range(40).map(func(i): return Keymap.skill_label(i))
	if labels.slice(0, 9) != ["1", "2", "3", "4", "5", "6", "7", "8", "9"] or labels.slice(9).any(func(text): return text != ""):
		return "只有前九招該有數字鍵，實得 %s" % str(labels)
	return "沒有招時不該佔地圖" if SkillBar.covers(style.map_area, 0, style.map_area.end - Vector2.ONE) else ""


func _hud(ctx: Dictionary) -> String:
	var defs: Dictionary = preload("res://data/defs.gd").data()
	var clock: Dictionary = {"paused": true, "speed": 1.0}
	var sel := Selection.new()
	sel.choose([1])
	var lines: Array = Array(Hud.lines(SimWorld.create(defs, ctx.switches, ctx.scenario), clock, Proj.new(defs), sel))
	if lines != OLD_LINES:
		return "預設場景右欄變了：%s" % str(lines)
	var scenario: Dictionary = {"units": [{"loadout": "squire_sand", "team": 0, "pos": Vector2(5.5, 5.5)},
		{"loadout": "squire_sand", "team": 0, "pos": Vector2(7.5, 5.5)}]}
	var world = SimWorld.create(defs, ctx.switches, scenario)
	lines = Array(Hud.lines(world, clock, Proj.new(defs), sel))
	if not "普通機 特殊 潔淨小核 靈能100/100" in lines:
		return "單選分級機體少了一行：%s" % str(lines)
	sel.choose([1, 2])
	if Array(Hud.lines(world, clock, Proj.new(defs), sel)).any(func(line): return line.begins_with("普通機")):
		return "多選不該有分級行"
	return ""


func _click(pad: Node, point: Vector2, button: int = MOUSE_BUTTON_LEFT, pressed: bool = true) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = pressed
	pad._unhandled_input(event)


func _type(pad: Node, code: int, ctrl: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code as Key
	event.ctrl_pressed = ctrl
	event.pressed = true
	pad._unhandled_input(event)


func _controller(ctx: Dictionary, pad: Node, flat: bool) -> String:
	var world: FakeWorld = _world(ctx)
	var view := FakeView.new()
	var enemy: Vector2
	if flat:
		view.proj = Proj.new(world.cfg)
		view.proj.zoom = 0.5
		enemy = view.proj.project(Vector2(13.0, 8.0), 0.9)
	else:
		view.proj = CamRig.new()
		view.proj.setup(D3.data(), Vector2(24.0, 16.0))
		enemy = view.proj.project(Coords3.to_world(Vector2(13.0, 8.0), 0.9), SIZE).pos
	var main := FakeMain.new()
	pad.world_view = view
	pad.main = main
	pad.clock = {"paused": false}
	pad.world = world
	view.selection.choose([1, 2, 3])
	var icon: Vector2 = SkillBar.rects(Hud.layout(world.cfg, SIZE).map_area, 1)[0].get_center()
	_click(pad, icon)
	if view.selection.aim.get("skill") != "frost_nail" or pad._dragging or pad._on_map(icon) or not world.sent.is_empty():
		return "點圖示應選招，不框選、不送令：%s" % str(view.selection.aim)
	_click(pad, icon, MOUSE_BUTTON_LEFT, false)
	_click(pad, enemy)
	if world.sent.size() != 1 or world.sent[0].type != "SKILL" or world.sent[0].target_id != 9 or pad._dragging:
		return "選招後點敵機應放招：%s %s" % [world.sent, view.selection.aim]
	world.sent.clear()
	_type(pad, KEY_1)
	if view.selection.aim.is_empty() or not main.toggled.is_empty():
		return "按 1 應選招、不動開關：%s" % str(main.toggled)
	_click(pad, enemy, MOUSE_BUTTON_RIGHT)
	if not view.selection.aim.is_empty() or not world.sent.is_empty():
		return "右鍵應只取消，不下命令：%s" % str(world.sent)
	for code in [KEY_1, KEY_ESCAPE]:
		_type(pad, KEY_1)
		_type(pad, code)
		if not view.selection.aim.is_empty():
			return "再按一次 1 或按 Esc 都應收起來"
	_type(pad, KEY_1, true)
	if main.toggled != ["orders_while_paused"] or not view.selection.aim.is_empty():
		return "Ctrl+1 應只切開關：%s" % str(main.toggled)
	# 從地圖拉框、在圖示列上放開：照樣選完，不卡在拖曳。
	_click(pad, Vector2(20.0, 20.0))
	if not pad._dragging:
		return "沒選招時左鍵應開始框選"
	_click(pad, icon, MOUSE_BUTTON_LEFT, false)
	if pad._dragging or view.selection.ids == [1, 2, 3]:
		return "在圖示列放開應完成框選，實得 %s" % str(view.selection.ids)
	view.selection.choose([])
	_type(pad, KEY_1)
	if main.toggled.size() != 1 or not view.selection.aim.is_empty():
		return "沒選機體時按 1 不該有事"
	world.units_by_id[1].skills = [{"id": "dust", "cd_left": 0}, {"id": "patch", "cd_left": 0}]
	view.selection.choose([1])
	_type(pad, KEY_1)
	_click(pad, enemy)
	_type(pad, KEY_2)
	_click(pad, enemy)
	if world.sent.size() != 2 or world.sent[0].get("pos") != Vector2(8.0, 8.0) or world.sent[1].pos.distance_to(Vector2(13.0, 8.0)) > 2.0:
		return "瞄自己應送自己的位置、瞄地面應送游標處：%s" % str(world.sent)
	_type(pad, KEY_1)
	_type(pad, KEY_B)
	if not view.selection.aim.is_empty() or pad._build_kind.is_empty():
		return "B 應離開選招、進建築"
	_type(pad, KEY_1)
	if view.selection.aim.is_empty() or not pad._build_kind.is_empty():
		return "選招應離開建築"
	pad.world = world
	return "" if view.selection.aim.is_empty() else "重開應清掉選招"
