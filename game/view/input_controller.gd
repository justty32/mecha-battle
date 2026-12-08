extends Node

const Keymap = preload("res://view/keymap.gd")
const Selection = preload("res://view/selection.gd")
const DrawList = preload("res://view/draw_list.gd")
const Hud = preload("res://view/hud.gd")

var clock
var main
var world_view
var _dragging: bool = false
var _panning: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _mouse: Vector2 = Vector2.ZERO
var _build_kind: String = ""
var world:
	set(value):
		world = value
		_dragging = false
		_panning = false
		_build_kind = ""


func _process(delta: float) -> void:
	if not _ready_for_input():
		return
	var direction: Vector2 = Vector2(float(_held(Keymap.PAN_RIGHT)) - float(_held(Keymap.PAN_LEFT)),
		float(_held(Keymap.PAN_DOWN)) - float(_held(Keymap.PAN_UP)))
	world_view.proj.cam += direction.normalized() * world.cfg.view.pan_px_per_s * delta / world_view.proj.zoom
	_refresh_placement()


func _ready_for_input() -> bool:
	return world != null and clock != null and world_view != null and world_view.proj != null


func _held(keys: Array) -> bool:
	for code in keys:
		if Input.is_physical_key_pressed(code):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.keycode
		if code == 0:
			code = event.physical_keycode
		_key(code)
	elif event is InputEventMouseMotion:
		_mouse = event.position
		if _panning:
			world_view.proj.cam -= event.relative / world_view.proj.zoom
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
		"preset": world_view.proj.set_preset(world_view.proj.preset_index + 1)
		"angle_down": world_view.proj.adjust_angle(-1.0)
		"angle_up": world_view.proj.adjust_angle(1.0)
		"restart": main.restart()
		"stop": _submit({"type": "STOP", "unit_ids": _controlled_ids()})
		"build":
			var kinds: Array = world.cfg.buildings.keys()
			_build_kind = kinds[posmod(kinds.find(_build_kind) + 1, kinds.size())]
			_dragging = false
			world_view.box_rect = Rect2()
			_refresh_placement()
		"cancel":
			_build_kind = ""
			_dragging = false
			world_view.box_rect = Rect2()
			world_view.placement = {}


func _speed(direction: int) -> void:
	var speeds: Array = world.cfg.speeds
	var index: int = speeds.find(clock.speed)
	clock.speed = speeds[clampi(index + direction, 0, speeds.size() - 1)]


func _button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_MIDDLE:
		_panning = event.pressed and _on_map(_mouse)
		return
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _dragging:
		_finish_selection(event.shift_pressed)
		return
	if not event.pressed or not _on_map(_mouse):
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			world_view.proj.zoom_at(_mouse, world.cfg.view.zoom_step)
		MOUSE_BUTTON_WHEEL_DOWN:
			world_view.proj.zoom_at(_mouse, 1.0 / world.cfg.view.zoom_step)
		MOUSE_BUTTON_LEFT:
			if not _build_kind.is_empty():
				_refresh_placement()
				if world_view.placement.ok:
					_submit({"type": "PLACE", "kind": _build_kind, "cell": world_view.placement.cell, "team": 0})
			else:
				_drag_start = _mouse
				_dragging = true
		MOUSE_BUTTON_RIGHT:
			if not _build_kind.is_empty():
				_remove_building()
			else:
				_order()


func _on_map(point: Vector2) -> bool:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return Rect2(Vector2.ZERO, size).has_point(point) and not Hud.layout(world.cfg, size).panel.has_point(point)


func _controllable(unit) -> bool:
	return unit.alive and (unit.team == 0 or world.cfg.enemy_mode == "player")


func _controlled_ids() -> Array:
	var ids: Array = []
	for id in world_view.selection.ids:
		if world.units_by_id.has(id) and _controllable(world.units_by_id[id]):
			ids.append(id)
	return ids


func _finish_selection(additive: bool) -> void:
	_dragging = false
	var alpha: float = DrawList.interpolation(world, clock)
	var hits: Array = []
	var threshold: float = world.cfg.view.cell_px / world.cfg.view.ellipse_points
	if _mouse.distance_to(_drag_start) > threshold:
		hits = Selection.box(world.units, Rect2(_drag_start, _mouse - _drag_start), world_view.proj, alpha)
	else:
		var id: int = Selection.hit(world.units, _mouse, world_view.proj, alpha)
		if id != -1:
			hits.append(id)
	hits = hits.filter(func(id): return _controllable(world.units_by_id[id]))
	world_view.selection.choose(hits, additive)
	world_view.box_rect = Rect2()


func _order() -> void:
	var ids: Array = _controlled_ids()
	if ids.is_empty():
		return
	var target: int = Selection.hit(world.units, _mouse, world_view.proj, DrawList.interpolation(world, clock))
	var movers: Array = []
	var attackers: Array = []
	for id in ids:
		if target != -1 and world.units_by_id[target].team != world.units_by_id[id].team:
			attackers.append(id)
		else:
			movers.append(id)
	if not attackers.is_empty():
		_submit({"type": "ATTACK", "unit_ids": attackers, "target_id": target})
	if not movers.is_empty():
		_submit({"type": "MOVE", "unit_ids": movers, "pos": world_view.proj.ground(_mouse)})


func _submit(order: Dictionary) -> void:
	if clock.paused and not world.cfg.orders_while_paused and order.type in ["MOVE", "ATTACK", "STOP"]:
		return
	if order.has("unit_ids") and order.unit_ids.is_empty():
		return
	world.submit(order)


func _refresh_placement() -> void:
	if _build_kind.is_empty() or not _on_map(_mouse):
		world_view.placement = {}
		return
	var cell: Vector2i = world.grid.cell_of(world_view.proj.ground(_mouse))
	world_view.placement = {"kind": _build_kind, "cell": cell,
		"ok": world.grid.can_place(_build_kind, cell, world.units)}


func _remove_building() -> void:
	var cell: Vector2i = world.grid.cell_of(world_view.proj.ground(_mouse))
	for b in world.buildings:
		if Rect2i(b.cell, b.size).has_point(cell):
			_submit({"type": "REMOVE", "building_id": b.id})
			return
