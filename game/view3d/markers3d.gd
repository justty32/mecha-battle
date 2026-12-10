extends Node3D
## 標記共用單位網格，以變換調整尺寸；池內節點跨幀重用，不保存模擬物件。

const Mats = preload("res://view3d/materials3d.gd")
const Coords3 = preload("res://view3d/coords3d.gd")
const SquadsView = preload("res://view/squads_view.gd")

var _pool: Array[MeshInstance3D] = []
var _used: int = 0
var _d3: Dictionary = {}
var _lift: float = 0.0


func reset_world() -> void:
	_pool.clear()
	_used = 0
	for child in get_children():
		remove_child(child)
		child.free()


func sync_now(world: Variant, selection: Variant, placement: Dictionary,
		tracers: Array, show_debug: bool, alpha: float, d3: Dictionary) -> void:
	_d3 = d3
	_lift = float(world.cfg.view.sort_bias)
	_used = 0
	var colors: Dictionary = d3["colors"]
	for unit in world.units:
		if not unit.get("alive"):
			continue
		var point: Vector2 = Coords3.unit_pos(unit, alpha)
		var radius: float = float(unit.get("radius"))
		var selected: bool = selection.ids.has(unit.get("id"))
		if selected:
			_ring(point, radius * float(d3["pick"]["fallback_k"]), colors["select"])
			var order: Dictionary = unit.get("order")
			if order.get("type", "") == "MOVE":
				_disk(order["pos"], radius * 0.5, colors["dest"])
		if show_debug:
			_ring(point, radius, colors["dest"])
			var previous: Vector3 = Coords3.to_world(point, _lift)
			var path: Variant = unit.get("path")
			for index in range(int(unit.get("path_i")), path.size()):
				var next: Vector3 = Coords3.to_world(path[index], _lift)
				_segment(previous, next, colors["dest"])
				previous = next
		_height_cue(unit, point, radius, colors["select"], alpha)
	for tracer in tracers:
		_segment(tracer["start3"], tracer["end3"], colors["tracer"], false)
	if not placement.is_empty():
		_preview(world, placement)
	for group in SquadsView.groups(world, selection.ids):
		if group["ids"].size() >= 2:
			_squad_ring(world, group["ids"], alpha, colors["squad"])
	for index in range(_used, _pool.size()):
		_pool[index].visible = false


func _instance(mesh: Mesh, color: Color, transform: Transform3D,
		no_depth: bool = true) -> void:
	if _used == _pool.size():
		var created: MeshInstance3D = MeshInstance3D.new()
		created.name = "Marker_%d" % _used
		created.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(created)
		_pool.append(created)
	var instance: MeshInstance3D = _pool[_used]
	_used += 1
	instance.mesh = mesh
	instance.material_override = Mats.material(color, {"unshaded": true,
		"no_depth": no_depth, "priority": 1 if no_depth else 0})
	instance.transform = transform
	instance.visible = true


func _ring(point: Vector2, radius: float, color: Color) -> void:
	var width: float = float(_d3["tracer_w"])
	var mesh: Mesh = Mats.mesh({"type": "torus", "inner_radius": 1.0 - width, "outer_radius": 1.0})
	_instance(mesh, color, Transform3D(Basis.from_scale(Vector3(radius, 1.0, radius)),
		Coords3.to_world(point, _lift + width * 0.5)))


## 隊環：圓心＝存活成員平均位置，半徑＝涵蓋最外成員選取環再外擴 squad_pad。
func _squad_ring(world: Variant, ids: Array, alpha: float, color: Color) -> void:
	var members: Array = []
	for id in ids:
		var u: Variant = world.units_by_id.get(id)
		if u != null and u.get("alive"):
			members.append(u)
	if members.size() < 2:
		return
	var center: Vector2 = Vector2.ZERO
	for u in members:
		center += Coords3.unit_pos(u, alpha)
	center /= float(members.size())
	var radius: float = 0.0
	for u in members:
		var reach: float = center.distance_to(Coords3.unit_pos(u, alpha)) \
			+ float(u.get("radius")) * float(_d3["pick"]["fallback_k"])
		radius = maxf(radius, reach)
	_ring(center, radius + float(_d3["squad_pad"]), color)


func _disk(point: Vector2, radius: float, color: Color) -> void:
	var width: float = float(_d3["tracer_w"])
	_instance(Mats.mesh({"type": "cyl", "radius": 1.0, "length": 1.0}), color,
		Transform3D(Basis.from_scale(Vector3(radius, width, radius)),
			Coords3.to_world(point, _lift + width * 0.5)))


func _segment(start: Vector3, end: Vector3, color: Color, no_depth: bool = true) -> void:
	var delta: Vector3 = end - start
	if delta.length_squared() == 0.0:
		return
	var direction: Vector3 = delta.normalized()
	var up: Vector3 = Vector3.FORWARD if absf(direction.dot(Vector3.UP)) > 1.0 - _lift else Vector3.UP
	var width: float = float(_d3["tracer_w"])
	var basis: Basis = Basis.looking_at(direction, up)
	basis = basis * Basis.from_scale(Vector3(width, width, delta.length()))
	_instance(Mats.mesh({"type": "box", "size": Vector3.ONE}), color,
		Transform3D(basis, (start + end) * 0.5), no_depth)


func _height_cue(unit: Variant, point: Vector2, radius: float, color: Color, alpha: float) -> void:
	var altitude: float = Coords3.unit_alt_at(unit, alpha)
	if altitude <= 0.0:
		return
	_ring(point, radius, color)
	_segment(Coords3.to_world(point, _lift), Coords3.to_world(point, altitude), color)
	var step: float = float(_d3["alt_tick"])
	var height: float = step
	while height <= altitude:
		var center: Vector3 = Coords3.to_world(point, height)
		var arm: Vector3 = Vector3.RIGHT * radius * 0.5
		_segment(center - arm, center + arm, color)
		height += step


func _preview(world: Variant, placement: Dictionary) -> void:
	var box: AABB = Coords3.building_box(placement, world.cfg)
	var color: Color = _d3["colors"]["place_ok" if placement["ok"] else "place_bad"]
	_instance(Mats.mesh({"type": "box", "size": Vector3.ONE}), color,
		Transform3D(Basis.from_scale(box.size), box.get_center()), false)
	_instance(Mats.mesh({"type": "plane", "size": Vector2.ONE}), color,
		Transform3D(Basis.from_scale(Vector3(box.size.x, 1.0, box.size.z)),
			Vector3(box.get_center().x, _lift, box.get_center().z)))
