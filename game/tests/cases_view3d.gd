extends RefCounted
## 僅 T9、T10；假資料與小型格物件供 headless 驗證。

const Coords3 = preload("res://view3d/coords3d.gd")
const Rig = preload("res://view3d/cam_rig.gd")
const Pick3 = preload("res://view3d/pick3d.gd")
const D3 = preload("res://data/defs3d.gd")
const T9_EXPECTED_WORLD := Vector3(1.0, 2.0, 0.5)
const T10_NEAREST_ID := 2


class FakeGrid extends RefCounted:
	func cell_of(pos: Vector2) -> Vector2i:
		return Vector2i(floori(pos.x), floori(pos.y))


func run(name: String, ctx: Dictionary) -> String:
	match name:
		"T9":
			return _t9(ctx["defs"])
		"T10":
			return _t10(ctx["defs"])
	return "SKIP: cases_view3d only handles T9 and T10"


func _t9(defs: Dictionary) -> String:
	var epsilon: float = float(defs["view"]["verify_eps"])
	var sample: Vector2 = Vector2(1.0, 0.5)
	var world: Vector3 = Coords3.to_world(sample, 2.0)
	if world.distance_to(T9_EXPECTED_WORLD) >= epsilon:
		return "coordinate mapping differs from expected world point"
	if Coords3.to_sim(world).distance_to(sample) >= epsilon:
		return "sim/world round trip failed"
	var d3: Dictionary = D3.data()
	var rig = Rig.new()
	rig.setup(d3, Vector2(defs["map_size"]))
	var viewport: Vector2 = Vector2(defs["view"]["snapshot_size"])
	var points: Array[Vector2] = [Vector2.ZERO, rig.map_size,
		Vector2(rig.map_size.x, 0.0), Vector2(0.0, rig.map_size.y),
		rig.focus, rig.focus + sample]
	for name in d3["camera"]["order"]:
		rig.apply_preset(String(name))
		for point in points:
			var projected: Dictionary = rig.project(Coords3.to_world(point), viewport)
			if not projected["visible"]:
				return "ground point behind camera: %s at %s" % [name, point]
			var hit: Dictionary = Pick3.ground(rig.ray(projected["pos"], viewport))
			if not hit["hit"]:
				return "ground ray missed: %s at %s" % [name, point]
			var returned: Vector2 = hit["pos"]
			if returned.distance_to(point) >= epsilon:
				return "camera round trip failed: %s at %s" % [name, point]
	# 固定同一鏡頭，只切換投影模式，比較注視平面上一格的長度。
	rig.apply_preset(String(d3["camera"]["order"][0]))
	var center: Vector3 = Coords3.to_world(rig.focus)
	var camera: Transform3D = rig.transform()
	var end: Vector3 = center + camera.basis.x
	var persp_start: Vector2 = rig.project(center, viewport)["pos"]
	var persp_end: Vector2 = rig.project(end, viewport)["pos"]
	var persp_length: float = persp_start.distance_to(persp_end)
	rig.mode = "ortho"
	var ortho_start: Vector2 = rig.project(center, viewport)["pos"]
	var ortho_end: Vector2 = rig.project(end, viewport)["pos"]
	var ortho_length: float = ortho_start.distance_to(ortho_end)
	if persp_length <= 0.0 or absf(ortho_length / persp_length - 1.0) >= epsilon:
		return "perspective/orthographic one-cell scale differs at focus"
	return ""


func _t10(defs: Dictionary) -> String:
	var d3: Dictionary = D3.data()
	var frame: Dictionary = defs["frames"]["medium"]
	var rig = Rig.new()
	rig.setup(d3, Vector2(defs["map_size"]))
	var near_unit: Dictionary = _unit(2, rig.focus, frame)
	var far_unit: Dictionary = _unit(1, rig.focus - Vector2(0.0, 2.0), frame)
	var ray: Dictionary = {
		"origin": Coords3.to_world(rig.focus + Vector2(0.0, 2.0), float(frame["height"]) * 0.5),
		"dir": Vector3.FORWARD,
	}
	if Pick3.unit_at(ray, [far_unit, near_unit], 1.0, d3) != T10_NEAREST_ID:
		return "ray crossing two units did not select nearest unit"
	var grid = FakeGrid.new()
	var building: Dictionary = {"id": 1, "kind": "block", "cell": Vector2i.ONE}
	var building_def: Dictionary = defs["buildings"]["block"]
	var center: Vector2 = Vector2(building["cell"]) + Vector2(building_def["size"]) * 0.5
	# 水平射線命中側面，不能靠地面格備援掩蓋包圍盒求交錯誤。
	var approach: Vector2 = center + Vector2(0.0, float(building_def["size"].y) + 1.0)
	ray = {"origin": Coords3.to_world(approach, float(building_def["height"]) * 0.5),
		"dir": Vector3.FORWARD}
	if Pick3.building_at(ray, [building], defs, grid) != building["id"]:
		return "ray on building box did not select building"
	var viewport: Vector2 = Vector2(defs["view"]["snapshot_size"])
	var inside: Dictionary = _unit(1, rig.focus, frame)
	var outside: Dictionary = _unit(2, rig.focus + Vector2.RIGHT * rig.distance, frame)
	var camera: Transform3D = rig.transform()
	var behind_point: Vector3 = camera.origin + camera.basis.z * rig.distance
	var behind: Dictionary = _unit(2 + 1, Coords3.to_sim(behind_point), frame)
	behind["alt"] = behind_point.y
	var waist: Vector3 = Coords3.to_world(rig.focus, float(frame["height"]) * 0.5)
	var screen: Vector2 = rig.project(waist, viewport)["pos"]
	var half_size: Vector2 = Vector2.ONE * float(defs["view"]["cell_px"])
	var rect: Rect2 = Rect2(screen - half_size, half_size * 2.0)
	var selected: Array = Pick3.units_in_rect(rect, [outside, behind, inside], rig, viewport, 1.0)
	if selected != [inside["id"]]:
		return "rectangle must select inside unit and exclude outside/behind units: %s" % [selected]
	var ground_point: Vector2 = Vector2(-0.5, 1.0 + 0.5)
	ray = {"origin": Coords3.to_world(ground_point, 1.0), "dir": Vector3.DOWN}
	var snapped: Dictionary = Pick3.cell_at(ray, grid)
	if not snapped["hit"] or snapped["cell"] != grid.cell_of(ground_point):
		return "ground cell differs from grid.cell_of"
	var spot: Vector2 = rig.focus
	var low: Dictionary = _unit(1, spot, frame)
	var high: Dictionary = _unit(2, spot, frame)
	high["alt"] = 3.0
	high["prev_alt"] = 3.0
	var point3: Vector3 = Coords3.to_world(spot, 3.0 + float(frame["height"]) * 0.5)
	ray = rig.ray(rig.project(point3, viewport)["pos"], viewport)
	if Pick3.unit_at(ray, [low, high], 1.0, d3) != 2:
		return "ray at airborne unit body did not select it"
	point3 = Coords3.to_world(spot, float(frame["height"]) * 0.5)
	ray = rig.ray(rig.project(point3, viewport)["pos"], viewport)
	if Pick3.unit_at(ray, [low, high], 1.0, d3) != 1:
		return "ray at ground unit body did not select it"
	point3 = Coords3.to_world(spot, 0.0)
	ray = rig.ray(rig.project(point3, viewport)["pos"], viewport)
	if Pick3.unit_at(ray, [high], 1.0, d3) != -1:
		return "ground projection selected airborne unit"
	return ""


func _unit(id: int, pos: Vector2, frame: Dictionary) -> Dictionary:
	return {"id": id, "pos": pos, "prev_pos": pos, "radius": frame["radius"],
		"height": frame["height"], "alive": true}
