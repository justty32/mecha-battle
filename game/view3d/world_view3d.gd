extends Node3D
## 場景只持有呈現節點；每幀對帳，不把模擬資料留在節點上。

const D3 = preload("res://data/defs3d.gd")
const Parts = preload("res://data/mech_parts.gd")
const Coords3 = preload("res://view3d/coords3d.gd")
const Rig = preload("res://view3d/cam_rig.gd")
const Mats = preload("res://view3d/materials3d.gd")
const Builder = preload("res://view3d/mech_builder.gd")
const Props = preload("res://view3d/props3d.gd")
const Envs = preload("res://view3d/env3d.gd")
const Ground = preload("res://view3d/ground3d.gd")
const Markers = preload("res://view3d/markers3d.gd")
const Selection = preload("res://view/selection.gd")
const DrawList = preload("res://view/draw_list.gd")
const Feed = preload("res://view/power_feed.gd")
const Powers3 = preload("res://view3d/powers3d.gd")

var main: Variant
var clock: Variant
var proj: Rig
var selection: Selection = Selection.new()
var show_debug: bool = false
var show_occluded: bool = false
var box_rect: Rect2 = Rect2()
var placement: Dictionary = {}
var tracers: Array = []
var spells: Array = []
var world: Variant:
	set(value):
		world = value
		selection.choose([])
		selection.aim = {}
		tracers.clear()
		placement.clear()
		box_rect = Rect2()
		reset_world()
		proj = null
		if world != null:
			proj = Rig.new()
			proj.setup(_d3, Vector2(world.grid.w, world.grid.h))

var _d3: Dictionary = D3.data()
var _parts: Dictionary = Parts.data()
var _units: Dictionary = {}
var _buildings: Dictionary = {}
var _epoch: int = -1
var _ground_ready: bool = false
var _facing_weight: float = 1.0
var _camera: Camera3D
var _light: DirectionalLight3D
var _environment: WorldEnvironment
var _ground: Ground
var _markers: Markers
var _powers: Node3D
var _unit_root: Node3D
var _building_root: Node3D


func _ready() -> void:
	# Main 與輸入先更新，鏡頭與節點再一起同步，避免顯示落後點選一幀。
	process_priority = 1
	_ensure_nodes()
	if world != null:
		sync_now(DrawList.interpolation(world, clock) if clock != null else 1.0)


func _process(delta: float) -> void:
	if world == null or clock == null:
		return
	selection.prune(world)
	for tracer in tracers:
		tracer["left"] -= delta
	tracers = tracers.filter(func(event: Dictionary) -> bool: return event["left"] > 0.0)
	spells = Feed.age(spells, delta, Powers3.LIFE_S)
	_facing_weight = clampf(delta * float(_d3["facing_rate"]), 0.0, 1.0)
	sync_now(DrawList.interpolation(world, clock))


func reset_world() -> void:
	# 先脫離父節點再釋放，未進樹的 T12 也會立即看到空表與空容器。
	_units.clear()
	_buildings.clear()
	for root in [_unit_root, _building_root]:
		if root != null:
			for child in root.get_children():
				root.remove_child(child)
				child.free()
	if _ground != null:
		_ground.reset_world()
	if _markers != null:
		_markers.reset_world()
	_powers = Powers3.clear(_powers)
	tracers.clear()
	spells.clear()
	_epoch = -1
	_ground_ready = false
	_facing_weight = 1.0


func sync_now(alpha: float) -> void:
	if world == null:
		return
	_ensure_nodes()
	if not _ground_ready:
		var definition: Dictionary = Envs.definition(world.cfg)
		Envs.apply(_light, _environment, definition, _d3)
		_ground.setup(world, definition, _d3)
		_ground_ready = true
	else:
		_ground.sync_points(world, _d3)
	_sync_units(clampf(alpha, 0.0, 1.0))
	_sync_buildings()
	_markers.sync_now(world, selection, placement, tracers, show_debug, alpha, _d3)
	_powers = Powers3.sync(self, _powers, Feed.ground(world, selection, main, alpha) + Feed.statuses(world, alpha) + spells)
	_apply_camera()


func counts() -> Dictionary:
	return {"units": _units.size(), "buildings": _buildings.size()}


func _ensure_nodes() -> void:
	if _camera != null:
		return
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.current = true
	_light = DirectionalLight3D.new()
	_light.name = "DirectionalLight3D"
	_environment = WorldEnvironment.new()
	_environment.name = "WorldEnvironment"
	_ground = Ground.new()
	_ground.name = "Ground"
	_building_root = Node3D.new()
	_building_root.name = "Buildings"
	_unit_root = Node3D.new()
	_unit_root.name = "Units"
	_markers = Markers.new()
	_markers.name = "Markers"
	for child in [_camera, _light, _environment, _ground, _building_root, _unit_root, _markers]:
		add_child(child)


func _sync_units(alpha: float) -> void:
	var present: Dictionary = {}
	for unit in world.units:
		if not unit.get("alive"):
			continue
		var id: int = int(unit.get("id"))
		present[id] = true
		var facing: float = Coords3.yaw_of(float(unit.get("facing")))
		if not _units.has(id):
			var weapons: Array = []
			for weapon in unit.get("weapons"):
				weapons.append(weapon.get("kind"))
			var created: Node3D = Builder.build(str(unit.get("kind")), weapons,
				int(unit.get("team")), float(unit.get("radius")), float(unit.get("height")), _parts, _d3)
			created.name = "Unit_%d" % id
			created.rotation.y = facing
			_unit_root.add_child(created)
			_units[id] = created
		var node: Node3D = _units[id]
		node.position = Coords3.to_world(Coords3.unit_pos(unit, alpha), Coords3.unit_alt_at(unit, alpha))
		node.rotation.y = lerp_angle(node.rotation.y, facing, _facing_weight)
	for id in _units.keys():
		if not present.has(id):
			var obsolete: Node3D = _units[id]
			_units.erase(id)
			_unit_root.remove_child(obsolete)
			obsolete.free()


func _sync_buildings() -> void:
	if _epoch != int(world.path_epoch):
		_buildings.clear()
		for child in _building_root.get_children():
			_building_root.remove_child(child)
			child.free()
		var colors: Dictionary = Envs.definition(world.cfg)["props"]
		for building in world.buildings:
			var node: MeshInstance3D = MeshInstance3D.new()
			var id: int = int(building.get("id"))
			node.name = "Building_%d" % id
			var kind: String = str(building.get("kind"))
			var box: AABB = Coords3.building_box(building, world.cfg)
			node.mesh = Props.mesh(kind, box.size, colors, _d3["paint"]["ink"], bool(world.cfg.buildings[kind]["blocks_fire"]))
			node.position = box.get_center() - Vector3(0.0, box.size.y * 0.5, 0.0)
			_building_root.add_child(node)
			_buildings[id] = node
		_epoch = int(world.path_epoch)
	for building in world.buildings:
		var node: MeshInstance3D = _buildings[int(building.get("id"))]
		node.material_override = Mats.solid(0.5 if show_occluded else 1.0)


func _apply_camera() -> void:
	if proj == null:
		return
	_camera.transform = proj.transform()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL if proj.mode == "ortho" else Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = proj.fov
	_camera.size = proj.ortho_size()
	_camera.near = float(_d3["camera"]["near"])
	_camera.far = float(_d3["camera"]["far"])
	_light.directional_shadow_max_distance = proj.distance * float(_d3["shadow"]["reach"])


func push_events(events: Array) -> void:
	if world == null:
		return
	for event in events:
		if event.get("type") != "shot":
			spells.append_array(Feed.spells_of(world, event))
			continue
		var tracer: Dictionary = event.duplicate(true)
		tracer["left"] = float(world.cfg.view.tracer_s)
		tracer["start3"] = _shot_point(event["from"], true, event["from_alt"]) if event.has("from_alt") \
			else _shot_point(event["from"], true)
		tracer["end3"] = _shot_point(event["to"], false, event["to_alt"]) if event.has("to_alt") \
			else _shot_point(event["to"], false)
		tracers.append(tracer)


func _shot_point(point: Vector2, weapon_height: bool, event_alt: Variant = null) -> Vector3:
	# 優先採事件層高；缺鍵才還原機體高度，機身比例與舊事件路徑相同。
	var altitude: float = 0.0 if event_alt == null else float(event_alt)
	var height: float = altitude + float(world.cfg.frames["medium"]["height"]) * 0.5
	var nearest: float = INF
	for unit in world.units:
		var position: Vector2 = unit.get("pos")
		var separation: float = position.distance_squared_to(point)
		var radius: float = float(unit.get("radius"))
		if separation >= nearest or separation > radius * radius:
			continue
		nearest = separation
		var fraction: float = 0.5
		if weapon_height:
			var frame: Dictionary = _parts["frames"][str(unit.get("kind"))]
			if not frame["mount_order"].is_empty():
				var mount: Vector3 = Mats.vector3(frame["mounts"][frame["mount_order"][0]])
				fraction = mount.y
		var base: float = Coords3.unit_alt(unit) if event_alt == null else altitude
		height = base + float(unit.get("height")) * fraction
	return Coords3.to_world(point, height)


func camera_ray_error(viewport: Vector2) -> Dictionary:
	var error: Dictionary = {"angle": 0.0, "origin": 0.0}
	if not is_inside_tree() or proj == null or DisplayServer.get_name() == "headless":
		return error
	for screen in [Vector2.ZERO, Vector2(viewport.x, 0.0), viewport,
			Vector2(0.0, viewport.y), viewport * 0.5]:
		var ray: Dictionary = proj.ray(screen, viewport)
		var direction: Vector3 = ray["dir"]
		var origin: Vector3 = ray["origin"]
		error["angle"] = maxf(error["angle"], rad_to_deg(direction.angle_to(_camera.project_ray_normal(screen))))
		error["origin"] = maxf(error["origin"], origin.distance_to(_camera.project_ray_origin(screen)))
	return error
