extends Node3D
## 靜態地面與格線只建一次；據點節點按索引重用，顏色與進度即時讀取。

const Mats = preload("res://view3d/materials3d.gd")
const Coords3 = preload("res://view3d/coords3d.gd")

var _points: Array[Node3D] = []


func reset_world() -> void:
	_points.clear()
	for child in get_children():
		remove_child(child)
		child.free()


func setup(world: Variant, environment: Dictionary, d3: Dictionary) -> void:
	reset_world()
	var extent: Vector2 = Vector2(world.grid.w, world.grid.h)
	if bool(environment["has_ground"]):
		var floor_node: MeshInstance3D = MeshInstance3D.new()
		floor_node.name = "Floor"
		floor_node.mesh = Mats.mesh({"type": "plane", "size": extent})
		floor_node.material_override = Mats.material(environment["ground_color"])
		floor_node.position = Coords3.to_world(extent * 0.5)
		add_child(floor_node)
	var vertices: PackedVector3Array = []
	var lift: float = float(world.cfg.view.sort_bias)
	for x in range(world.grid.w + 1):
		vertices.append(Vector3(x, lift, 0.0))
		vertices.append(Vector3(x, lift, extent.y))
	for z in range(world.grid.h + 1):
		vertices.append(Vector3(0.0, lift, z))
		vertices.append(Vector3(extent.x, lift, z))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var grid_mesh: ArrayMesh = ArrayMesh.new()
	grid_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var grid_node: MeshInstance3D = MeshInstance3D.new()
	grid_node.name = "Grid"
	grid_node.mesh = grid_mesh
	grid_node.material_override = Mats.material(environment["grid_color"], {"unshaded": true})
	grid_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grid_node)
	sync_points(world, d3)


func sync_points(world: Variant, d3: Dictionary) -> void:
	while _points.size() > world.points.size():
		var obsolete: Node3D = _points.pop_back()
		remove_child(obsolete)
		obsolete.free()
	while _points.size() < world.points.size():
		var root: Node3D = Node3D.new()
		root.name = "Point_%d" % _points.size()
		for label in ["Ring", "Progress"]:
			var instance: MeshInstance3D = MeshInstance3D.new()
			instance.name = label
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(instance)
		add_child(root)
		_points.append(root)
	var width: float = float(d3["tracer_w"])
	for index in range(world.points.size()):
		var point: Variant = world.points[index]
		var root: Node3D = _points[index]
		var radius: float = float(point.get("radius"))
		root.position = Coords3.to_world(point.get("pos"), float(world.cfg.view.sort_bias))
		var ring: MeshInstance3D = root.get_node("Ring") as MeshInstance3D
		ring.mesh = Mats.mesh({"type": "torus", "inner_radius": 1.0 - width, "outer_radius": 1.0})
		ring.scale = Vector3(radius, 1.0, radius)
		ring.position.y = width * 0.5
		ring.material_override = Mats.material(_team_color(int(point.get("owner")), d3), {"unshaded": true})
		var disk: MeshInstance3D = root.get_node("Progress") as MeshInstance3D
		var progress: float = clampf(float(point.get("progress")), 0.0, 1.0)
		disk.visible = progress > 0.0
		if not disk.visible:
			continue
		disk.mesh = Mats.mesh({"type": "cyl", "radius": 1.0, "length": 1.0})
		disk.scale = Vector3(radius * progress, width, radius * progress)
		disk.position.y = width * 0.5
		disk.material_override = Mats.material(_team_color(_capturing_team(point, world), d3),
			{"unshaded": true, "alpha": 0.5})


static func _team_color(team: int, d3: Dictionary) -> Color:
	var colors: Dictionary = d3["colors"]
	var teams: Array = colors["team"]
	return teams[team] if team >= 0 and team < teams.size() else colors["neutral"]


static func _capturing_team(point: Variant, world: Variant) -> int:
	# 以圈內唯一陣營顯示佔領色，不依賴模擬私有的佔領計時欄位。
	var team: int = -1
	for unit in world.units:
		if not unit.get("alive"):
			continue
		var position: Vector2 = unit.get("pos")
		if position.distance_to(point.get("pos")) > float(point.get("radius")):
			continue
		var candidate: int = int(unit.get("team"))
		if team >= 0 and team != candidate:
			return -1
		team = candidate
	return team
