extends Node
## 輸入只改鏡頭與呈現狀態；所有模擬命令經共用 Cmds。

const Keymap = preload("res://view/keymap.gd")
const DrawList = preload("res://view/draw_list.gd")
const Hud = preload("res://view/hud.gd")
const Cmds = preload("res://view/commands.gd")
const Pick3 = preload("res://view3d/pick3d.gd")
const D3 = preload("res://data/defs3d.gd")

var main: Variant
var clock: Variant
var world_view: Variant
var world: Variant:
	set(value):
		world = value
		_dragging = false
		_panning = false
		_build_kind = ""

var _dragging: bool = false
var _panning: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _pan_anchor: Vector2 = Vector2.ZERO
var _mouse: Vector2 = Vector2.ZERO
var _build_kind: String = ""
var _d3: Dictionary = D3.data()


func _ready_for_input() -> bool:
	return world != null and clock != null and main != null and world_view != null and world_view.proj != null


func _process(delta: float) -> void:
	if not _ready_for_input():
		return
	var direction: Vector2 = Vector2(float(_held(Keymap.PAN_RIGHT)) - float(_held(Keymap.PAN_LEFT)),
		float(_held(Keymap.PAN_DOWN)) - float(_held(Keymap.PAN_UP)))
	world_view.proj.pan(direction.normalized(), delta)
	var turn: float = float(_action_held("rot_right")) - float(_action_held("rot_left"))
	world_view.proj.rotate_yaw(turn * float(_d3["camera"]["yaw_speed"]) * delta)
	if _panning:
		_pan_to_mouse()
	_refresh_placement()


func _held(keys: Array) -> bool:
	for code in keys:
		if Input.is_physical_key_pressed(code):
			return true
	return false


func _action_held(action: String) -> bool:
	for code in Keymap.ACTIONS:
		if Keymap.ACTIONS[code] == action and Input.is_physical_key_pressed(code):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event.keycode if event.keycode != 0 else event.physical_keycode)
	elif event is InputEventMouseMotion:
		_mouse = event.position
		if _panning:
			_pan_to_mouse()
		if _dragging:
			world_view.box_rect = Rect2(_drag_start, _mouse - _drag_start).abs()
		_refresh_placement()
	elif event is InputEventMouseButton:
		_mouse = event.position
		_button(event)


func _key(code: int) -> void:
	var switch_key: String = Keymap.switch_key(code)
	if not switch_key.is_empty():
		main.toggle_switch(switch_key)
		return
	match Keymap.action(code):
		"pause": clock.paused = not clock.paused
		"step":
			clock.paused = true
			clock.step_requests += 1
		"slower": _speed(-1)
		"faster": _speed(1)
		"debug": world_view.show_debug = not world_view.show_debug
		"occluded": world_view.show_occluded = not world_view.show_occluded
		"preset": world_view.proj.cycle_preset()
		"angle_down": world_view.proj.tilt(-1)
		"angle_up": world_view.proj.tilt(1)
		"cam_reset": world_view.proj.reset()
		"restart": main.restart()
		"stop": Cmds.stop(world, main, clock, world_view.selection.ids)
		"build":
			_build_kind = Cmds.next_build_kind(world.cfg, _build_kind)
			_dragging = false
			world_view.box_rect = Rect2()
			_refresh_placement()
		"cancel":
			_build_kind = ""
			_dragging = false
			_panning = false
			world_view.box_rect = Rect2()
			world_view.placement = {}
		"alt_up": Cmds.shift_layer(world, main, clock, world_view.selection.ids, 1)
		"alt_down": Cmds.shift_layer(world, main, clock, world_view.selection.ids, -1)
		"view_toggle":
			# F4 由 Main 接手。
			pass


func _speed(direction: int) -> void:
	var speeds: Array = world.cfg.speeds
	var index: int = speeds.find(clock.speed)
	clock.speed = speeds[clampi(index + direction, 0, speeds.size() - 1)]


func _viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _ray() -> Dictionary:
	return world_view.proj.ray(_mouse, _viewport_size())


func _on_map(point: Vector2) -> bool:
	var size: Vector2 = _viewport_size()
	return Rect2(Vector2.ZERO, size).has_point(point) and not Hud.layout(world.cfg, size).panel.has_point(point)


func _pan_to_mouse() -> void:
	if not _on_map(_mouse):
		return
	var hit: Dictionary = Pick3.ground(_ray())
	if hit["hit"]:
		var focus: Vector2 = world_view.proj.focus + _pan_anchor - Vector2(hit["pos"])
		world_view.proj.focus = focus.clamp(Vector2.ZERO, world_view.proj.map_size)


func _button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_MIDDLE:
		_panning = false
		if event.pressed and _on_map(_mouse):
			var hit: Dictionary = Pick3.ground(_ray())
			_panning = bool(hit["hit"])
			_pan_anchor = hit["pos"]
		return
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _dragging:
		_finish_selection(event.shift_pressed)
		return
	if not event.pressed or not _on_map(_mouse):
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP: world_view.proj.zoom_at(1, _mouse, _viewport_size())
		MOUSE_BUTTON_WHEEL_DOWN: world_view.proj.zoom_at(-1, _mouse, _viewport_size())
		MOUSE_BUTTON_LEFT:
			if not _build_kind.is_empty():
				_refresh_placement()
				if world_view.placement.get("ok", false):
					Cmds.place(world, main, clock, _build_kind, world_view.placement["cell"])
			else:
				_drag_start = _mouse
				_dragging = true
		MOUSE_BUTTON_RIGHT:
			if not _build_kind.is_empty():
				_remove_building()
			else:
				_order()


func _finish_selection(additive: bool) -> void:
	_dragging = false
	world_view.box_rect = Rect2()
	if not _on_map(_mouse):
		return
	var alpha: float = DrawList.interpolation(world, clock)
	var hits: Array = []
	if _mouse.distance_to(_drag_start) > float(_d3["pick"]["drag_px"]):
		hits = Pick3.units_in_rect(Rect2(_drag_start, _mouse - _drag_start),
			world.units, world_view.proj, _viewport_size(), alpha)
	else:
		var id: int = Pick3.unit_at(_ray(), world.units, alpha, _d3)
		if id >= 0:
			hits.append(id)
	world_view.selection.choose(Cmds.controllable_ids(world, main, hits), additive)


func _order() -> void:
	var ray: Dictionary = _ray()
	var hit: Dictionary = Pick3.ground(ray)
	if not hit["hit"]:
		return
	var target: int = Pick3.unit_at(ray, world.units, DrawList.interpolation(world, clock), _d3)
	Cmds.order_right(world, main, clock, world_view.selection.ids, target, hit["pos"])


func _refresh_placement() -> void:
	if _build_kind.is_empty() or not _on_map(_mouse):
		world_view.placement = {}
		return
	var hit: Dictionary = Pick3.cell_at(_ray(), world.grid)
	if not hit["hit"]:
		world_view.placement = {}
		return
	var cell: Vector2i = hit["cell"]
	world_view.placement = {"kind": _build_kind, "cell": cell,
		"ok": world.grid.can_place(_build_kind, cell, world.units)}


func _remove_building() -> void:
	var id: int = Pick3.building_at(_ray(), world.buildings, world.cfg, world.grid)
	if id < 0:
		return
	for building in world.buildings:
		if int(building.get("id")) == id:
			Cmds.remove_at_cell(world, main, clock, building.get("cell"))
			return
