extends Node
## 主場景組裝（契約第 7 節、3D 契約第 8 節）：依 --view（預設 3d）建一套呈現節點＋共用 HUD，
## 每幀推進時鐘與世界、轉送事件。F4 釋放目前那套、建另一套（世界與時鐘不動，帶過已選 id）。
## 實驗開關值存在 _switches，切換時同步寫進 world.cfg；重開沿用目前開關值。
## 冒煙：--smoke-frames=N 跑 N 幀後印 SMOKE 行並結束；--smoke-toggle 在第 N/3、2N/3 幀各切一次 F4。
## --scenario=space|sea 使用分層場景、--scenario=squads 使用小隊場景（單層），重開沿用；有效時冒煙行尾附上場景與層數。

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const Scenario = preload("res://data/scenario.gd")
const ScenarioLayers = preload("res://data/scenario_layers.gd")
const ScenarioSquads = preload("res://data/scenario_squads.gd")
const SimWorld = preload("res://sim/sim_world.gd")
const SimClock = preload("res://app/sim_clock.gd")
const WorldView = preload("res://view/world_view.gd")
const InputController = preload("res://view/input_controller.gd")
const Hud = preload("res://view/hud.gd")
const Keymap = preload("res://view/keymap.gd")
const WorldView3D = preload("res://view3d/world_view3d.gd")
const Input3D = preload("res://view3d/input3d.gd")
const Overlay3D = preload("res://view3d/overlay3d.gd")
const Mats = preload("res://view3d/materials3d.gd")

var world
var clock
var world_view
var input_controller
var overlay
var hud
var view_mode: String = "3d"
var _switches: Dictionary = {}
var _scenario: String = ""
var _smoke_frames: int = 0
var _smoke_toggle: bool = false
var _frame: int = 0


func _ready() -> void:
	_switches = Switches.defaults()
	var scenario_warned: bool = false
	for a in OS.get_cmdline_user_args():
		if a == "--view=2d":
			view_mode = "2d"
		elif a.begins_with("--scenario="):
			_scenario = a.trim_prefix("--scenario=")
			if not _scenario in ["space", "sea", "squads"]:
				if not scenario_warned:
					push_warning("未知的 --scenario 值「%s」，使用預設場景。" % _scenario)
					scenario_warned = true
				_scenario = ""
		elif a.begins_with("--smoke-frames="):
			_smoke_frames = maxi(0, int(a.trim_prefix("--smoke-frames=")))
		elif a == "--smoke-toggle":
			_smoke_toggle = true
	hud = Hud.new()
	hud.name = "HUD"
	add_child(hud)
	_build_view(view_mode, [])
	restart()


func restart() -> void:
	var defs: Dictionary = Defs.data()
	if _scenario.is_empty():
		world = SimWorld.create(defs, _switches, Scenario.data())
	elif _scenario == "squads":
		world = SimWorld.create(defs, _switches, ScenarioSquads.data())
	else:
		world = SimWorld.create(defs, _switches, ScenarioLayers.data(_scenario))
	clock = SimClock.create(defs)
	_wire()


func toggle_view() -> void:
	var ids: Array = world_view.selection.ids.duplicate()
	_build_view("2d" if view_mode == "3d" else "3d", ids)


func toggle_switch(key: String) -> void:
	var spec: Dictionary = Switches.data().get(key, {})
	if spec.is_empty():
		return
	var value = _switches[key]
	if spec.has("values"):
		var values: Array = spec["values"]
		value = values[posmod(values.find(value) + 1, values.size())]
	else:
		value = not bool(value)
	_switches[key] = value
	if world != null:
		world.cfg[key] = value


func _view_nodes() -> Array:
	return [world_view, input_controller, overlay].filter(func(node): return node != null)


func _build_view(mode: String, ids: Array) -> void:
	# 同時只存在一套呈現節點：先移出樹並釋放舊的，再建新的。
	for node in _view_nodes():
		remove_child(node)
		node.queue_free()
	view_mode = mode
	overlay = null
	if mode == "2d":
		world_view = WorldView.new()
		world_view.name = "WorldView"
		input_controller = InputController.new()
		input_controller.name = "InputController"
	else:
		world_view = WorldView3D.new()
		world_view.name = "WorldView3D"
		input_controller = Input3D.new()
		input_controller.name = "Input3D"
		overlay = Overlay3D.new()
		overlay.name = "Overlay3D"
	for node in _view_nodes():
		add_child(node)
	move_child(hud, -1)
	if world != null:
		_wire()
		world_view.selection.choose(ids)


func _wire() -> void:
	for node in _view_nodes() + [hud]:
		node.main = self
		node.clock = clock
		node.world = world
	input_controller.world_view = world_view
	if overlay != null:
		overlay.world_view = world_view
	hud.world_view = world_view


func _unhandled_input(event: InputEvent) -> void:
	if world == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: int = event.keycode
	if code == 0:
		code = event.physical_keycode
	if Keymap.action(code) == "view_toggle":
		toggle_view()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if world == null or clock == null:
		return
	if _smoke_frames > 0 and _smoke_tick():
		return
	for i in clock.advance(delta):
		world.step()
	var events: Array = world.take_events()
	if events.is_empty():
		return
	world_view.push_events(events)
	hud.push_events(events)
	if bool(world.cfg.get("auto_pause_on_contact", false)):
		for event in events:
			if event.type == "contact":
				clock.paused = true
				break


func _smoke_tick() -> bool:
	# 回傳 true 表示冒煙已結束（已要求 quit）。
	_frame += 1
	if _smoke_toggle and (_frame == int(_smoke_frames / 3.0) or _frame == int(_smoke_frames * 2 / 3.0)):
		toggle_view()
		print("SMOKE TOGGLE view=%s children=%d" % [view_mode, get_child_count()])
	if _frame < _smoke_frames:
		return false
	var nodes: Dictionary = {"units": 0, "buildings": 0}
	if world_view.has_method("counts"):
		nodes = world_view.counts()
	var ok: bool = view_mode == "2d" or (int(nodes.units) == world.units.size()
		and int(nodes.buildings) == world.buildings.size())
	var smoke_line: String = "SMOKE %s view=%s units=%d nodes=%d buildings=%d building_nodes=%d tick=%d" % [
		"OK" if ok else "FAIL", view_mode, world.units.size(), int(nodes.units),
		world.buildings.size(), int(nodes.buildings), world.tick]
	if not _scenario.is_empty():
		smoke_line += " scenario=%s layers=%d" % [_scenario, world.cfg.get("layer_alts", [0.0]).size()]
	print(smoke_line)
	for node in _view_nodes():
		remove_child(node)
		node.free()
	world_view = null
	input_controller = null
	overlay = null
	world = null
	Mats.clear_cache()
	get_tree().quit(0 if ok else 1)
	return true
