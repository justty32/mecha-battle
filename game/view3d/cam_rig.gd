extends RefCounted
## 無節點鏡頭；基底的 -Z 為視線，+X 為畫面右側。

const Coords3 = preload("res://view3d/coords3d.gd")
const Pick3 = preload("res://view3d/pick3d.gd")

var focus: Vector2 = Vector2.ZERO
var yaw: float = 0.0
var pitch: float = 0.0
var distance: float = 1.0
var fov: float = 0.0
var mode: String = "persp"
var preset: String = ""
## 共用 HUD 讀 proj.preset_name（與 2D projection 同名）；唯讀別名。
var preset_name: String:
	get:
		return preset
var map_size: Vector2 = Vector2.ZERO
var _camera: Dictionary = {}


func setup(d3: Dictionary, map_size: Vector2) -> void:
	_camera = d3["camera"].duplicate(true)
	self.map_size = map_size
	fov = float(_camera["fov"])
	apply_preset(String(_camera["order"][0]))


func apply_preset(name: String) -> void:
	if not _camera["presets"].has(name):
		return
	preset = name
	reset()


func cycle_preset() -> String:
	var order: Array = _camera["order"]
	var index: int = (order.find(preset) + 1) % order.size()
	apply_preset(String(order[index]))
	return preset


func reset() -> void:
	var settings: Dictionary = _camera["presets"][preset]
	focus = map_size * 0.5
	yaw = float(settings["yaw"])
	pitch = clampf(float(settings["pitch"]), _camera["pitch_min"], _camera["pitch_max"])
	distance = clampf(float(settings["distance"]), _camera["dist_min"], _camera["dist_max"])
	fov = float(_camera["fov"])
	mode = String(settings["mode"])


func position() -> Vector3:
	return Coords3.to_world(focus) + _basis().z * distance


func transform() -> Transform3D:
	var basis: Basis = _basis()
	return Transform3D(basis, Coords3.to_world(focus) + basis.z * distance)


func ortho_size() -> float:
	return 2.0 * distance * tan(deg_to_rad(fov) * 0.5)


func ray(screen: Vector2, viewport: Vector2) -> Dictionary:
	var camera: Transform3D = transform()
	var ndc: Vector2 = screen / viewport * 2.0 - Vector2.ONE
	var half_height: float = tan(deg_to_rad(fov) * 0.5)
	var offset: Vector3 = camera.basis.x * ndc.x * half_height * viewport.x / viewport.y
	offset -= camera.basis.y * ndc.y * half_height
	if mode == "ortho":
		var origin: Vector3 = camera.origin + offset * distance
		origin -= camera.basis.z * float(_camera["near"])
		return {"origin": origin, "dir": -camera.basis.z.normalized()}
	return {"origin": camera.origin, "dir": (offset - camera.basis.z).normalized()}


func project(point: Vector3, viewport: Vector2) -> Dictionary:
	var camera: Transform3D = transform()
	var delta: Vector3 = point - camera.origin
	var depth: float = -delta.dot(camera.basis.z)
	if depth == 0.0:
		return {"pos": Vector2.ZERO, "visible": false}
	var half_height: float = ortho_size() * 0.5
	if mode == "persp":
		half_height = depth * tan(deg_to_rad(fov) * 0.5)
	var ndc: Vector2 = Vector2(delta.dot(camera.basis.x), -delta.dot(camera.basis.y))
	ndc /= Vector2(half_height * viewport.x / viewport.y, half_height)
	return {"pos": (ndc + Vector2.ONE) * viewport * 0.5, "visible": depth > 0.0}


func pan(move: Vector2, dt: float) -> void:
	var angle: float = deg_to_rad(yaw)
	var right: Vector2 = Vector2(cos(angle), -sin(angle))
	var down: Vector2 = Vector2(sin(angle), cos(angle))
	focus += (right * move.x + down * move.y) * distance * float(_camera["pan_speed"]) * dt
	_clamp_focus()


func zoom_at(steps: int, screen: Vector2, viewport: Vector2) -> void:
	# 正步數拉近；縮放前後的地面差補到注視點，地圖邊界優先。
	var before: Dictionary = Pick3.ground(ray(screen, viewport))
	distance = clampf(distance * pow(float(_camera["zoom_step"]), -steps),
		_camera["dist_min"], _camera["dist_max"])
	var after: Dictionary = Pick3.ground(ray(screen, viewport))
	if before["hit"] and after["hit"]:
		focus += Vector2(before["pos"]) - Vector2(after["pos"])
	_clamp_focus()


func rotate_yaw(deg: float) -> void:
	yaw += deg


func tilt(steps: int) -> void:
	pitch = clampf(pitch + steps * float(_camera["pitch_step"]),
		_camera["pitch_min"], _camera["pitch_max"])


func hud_lines() -> PackedStringArray:
	return PackedStringArray([
		"鏡頭 %s (%s)" % [preset, mode],
		"偏航 %.1f 仰角 %.1f 距離 %.1f" % [yaw, pitch, distance],
	])


func _basis() -> Basis:
	var heading: float = deg_to_rad(yaw)
	var elevation: float = deg_to_rad(pitch)
	var right: Vector3 = Vector3(cos(heading), 0.0, -sin(heading))
	var back: Vector3 = Vector3(sin(heading) * cos(elevation), sin(elevation),
		cos(heading) * cos(elevation))
	return Basis(right, back.cross(right).normalized(), back.normalized())


func _clamp_focus() -> void:
	focus = focus.clamp(Vector2.ZERO, map_size)
