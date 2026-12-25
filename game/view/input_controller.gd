extends Node

const Keymap = preload("res://view/keymap.gd")
const Selection = preload("res://view/selection.gd")
const DrawList = preload("res://view/draw_list.gd")
const Hud = preload("res://view/hud.gd")
const Cmds = preload("res://view/commands.gd")
const SquadsView = preload("res://view/squads_view.gd")
const SkillAim = preload("res://view/skill_aim.gd")
const SkillBar = preload("res://view/skill_bar.gd")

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
		if world_view != null:
			world_view.selection.aim = {}


func _process(delta: float) -> void:
	if not _ready_for_input():
		return
	var direction: Vector2 = Vector2(float(_held(Keymap.PAN_RIGHT)) - float(_held(Keymap.PAN_LEFT)),
		float(_held(Keymap.PAN_DOWN)) - float(_held(Keymap.PAN_UP)))
	world_view.proj.cam += direction.normalized() * world.cfg.view.pan_px_per_s * delta / world_view.proj.zoom
	_refresh_placement()
	_refresh_aim()


func _ready_for_input() -> bool:
	return world != null and clock != null and world_view != null and world_view.proj != null


func _viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size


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
		_key(code, event.ctrl_pressed)
	elif event is InputEventMouseMotion:
		_mouse = event.position
		if _panning:
			world_view.proj.cam -= event.relative / world_view.proj.zoom
		if _dragging:
			world_view.box_rect = Rect2(_drag_start, _mouse - _drag_start).abs()
		_refresh_placement()
		_refresh_aim()
	elif event is InputEventMouseButton:
		_mouse = event.position
		_button(event)


func _key(code: int, ctrl: bool) -> void:
	var switch_key: String = Keymap.switch_key(code, ctrl)
	if not switch_key.is_empty():
		main.toggle_switch(switch_key)
		return
	var skill_index: int = Keymap.skill_index(code, ctrl)
	if skill_index >= 0:
		_choose_skill(skill_index)
		return
	match Keymap.action(code):
		"pause": clock.paused = not clock.paused
		"step":
			clock.paused = true
			clock.step_requests += 1
		"slower": Cmds.step_speed(world, clock, -1)
		"faster": Cmds.step_speed(world, clock, 1)
		"debug": world_view.show_debug = not world_view.show_debug
		"occluded": world_view.show_occluded = not world_view.show_occluded
		"preset": world_view.proj.set_preset(world_view.proj.preset_index + 1)
		"angle_down": world_view.proj.adjust_angle(-1.0)
		"angle_up": world_view.proj.adjust_angle(1.0)
		"alt_up": Cmds.shift_layer(world, main, clock, world_view.selection.ids, 1)
		"alt_down": Cmds.shift_layer(world, main, clock, world_view.selection.ids, -1)
		"restart": main.restart()
		"stop": Cmds.stop(world, main, clock, world_view.selection.ids)
		"build":
			_build_kind = Cmds.next_build_kind(world.cfg, _build_kind)
			world_view.selection.aim = {}
			_dragging = false
			world_view.box_rect = Rect2()
			_refresh_placement()
		"cancel":
			world_view.selection.aim = {}
			_build_kind = ""
			_dragging = false
			world_view.box_rect = Rect2()
			world_view.placement = {}


func _button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_MIDDLE:
		_panning = event.pressed and _on_map(_mouse)
		return
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _dragging:
		_finish_selection(event.shift_pressed)
		return
	if event.pressed and _press_skill(event):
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
					Cmds.place(world, main, clock, _build_kind, world_view.placement.cell)
			else:
				_drag_start = _mouse
				_dragging = true
		MOUSE_BUTTON_RIGHT:
			if not _build_kind.is_empty():
				_remove_building()
			else:
				_order()


## 右欄以外的畫面，圖示列也算在內。
func _in_view(point: Vector2) -> bool:
	var size: Vector2 = _viewport_size()
	return Rect2(Vector2.ZERO, size).has_point(point) and not Hud.layout(world.cfg, size).panel.has_point(point)


func _on_map(point: Vector2) -> bool:
	return _in_view(point) and not SkillBar.covers(_map_area(), _skill_count(), point)


## 圖示列與選招中的按鍵；回 true＝這一下已經用掉，不再當成框選或命令。
func _press_skill(event: InputEventMouseButton) -> bool:
	var aiming: bool = not world_view.selection.aim.is_empty()
	if event.button_index == MOUSE_BUTTON_RIGHT and aiming:
		world_view.selection.aim = {}
		return true
	if event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if _in_view(_mouse) and not _on_map(_mouse):
		_choose_skill(SkillBar.hit(_map_area(), _skill_count(), _mouse))
		return true
	if aiming and _on_map(_mouse):
		SkillAim.cast(world, main, clock, world_view.selection, _spot(), event.shift_pressed)
		return true
	return false


## 游標指著什麼，寫法見 skill_aim.gd。
func _spot() -> Dictionary:
	var target: int = Selection.hit(world.units, _mouse, world_view.proj, DrawList.interpolation(world, clock))
	return {"target_id": maxi(target, 0), "pos": world_view.proj.ground(_mouse)}


func _choose_skill(index: int) -> void:
	if index < 0 or index >= _skill_count():
		return
	if SkillAim.toggle(world, main, world_view.selection, index):
		_build_kind = ""
		_dragging = false
		world_view.box_rect = Rect2()
		world_view.placement = {}
	_refresh_aim()


func _refresh_aim() -> void:
	if not world_view.selection.aim.is_empty():
		SkillAim.refresh(world, main, clock, world_view.selection, _spot() if _on_map(_mouse) else {})


func _skill_count() -> int:
	return SkillAim.skill_ids(world, main, world_view.selection.ids).size()


func _map_area() -> Rect2:
	return Hud.layout(world.cfg, _viewport_size()).map_area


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
	hits = SquadsView.expand(world, hits)
	hits = hits.filter(func(id): return Cmds.is_controllable(world, main, world.units_by_id[id]))
	world_view.selection.choose(hits, additive)
	world_view.box_rect = Rect2()


func _order() -> void:
	var ids: Array = Cmds.controllable_ids(world, main, world_view.selection.ids)
	if ids.is_empty():
		return
	var target: int = Selection.hit(world.units, _mouse, world_view.proj, DrawList.interpolation(world, clock))
	Cmds.order_right(world, main, clock, ids, target, world_view.proj.ground(_mouse))


func _refresh_placement() -> void:
	if _build_kind.is_empty() or not _on_map(_mouse):
		world_view.placement = {}
		return
	var cell: Vector2i = world.grid.cell_of(world_view.proj.ground(_mouse))
	world_view.placement = {"kind": _build_kind, "cell": cell,
		"ok": world.grid.can_place(_build_kind, cell, world.units)}


func _remove_building() -> void:
	Cmds.remove_at_cell(world, main, clock, world.grid.cell_of(world_view.proj.ground(_mouse)))
