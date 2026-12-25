extends RefCounted
## 網格與材質共用快取；取出的資源由呼叫端視為唯讀。

const D3 = preload("res://data/defs3d.gd")
const Solid = preload("res://view3d/solid3d.gd")
const OPAQUE = preload("res://view3d/solid.gdshader")
const FADING = preload("res://view3d/solid_fade.gdshader")

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}
static var _warned: Dictionary = {}


static func team_color(team: int, _d3: Dictionary) -> Color:
	return D3.team_color(team)


static func mesh(def: Dictionary) -> Mesh:
	var kind: String = str(def.get("type", "box"))
	if kind not in ["box", "cyl", "prism", "torus", "plane"]:
		if not _warned.has(kind):
			push_warning("Unknown mesh type '%s'; using box" % kind)
			_warned[kind] = true
		kind = "box"
	var size: Vector3 = mesh_size(def)
	var inner: float = float(def.get("inner_radius", 0.5))
	var outer: float = float(def.get("outer_radius", 1.0))
	var key: String = var_to_str([kind, size, inner if kind == "torus" else 0.0,
		outer if kind == "torus" else 0.0])
	if _meshes.has(key):
		return _meshes[key]
	var result: Mesh
	match kind:
		"cyl":
			var cylinder: CylinderMesh = CylinderMesh.new()
			cylinder.top_radius = size.x * 0.5
			cylinder.bottom_radius = size.x * 0.5
			cylinder.height = size.y
			result = cylinder
		"prism":
			var prism: PrismMesh = PrismMesh.new()
			prism.size = size
			result = prism
		"torus":
			var torus: TorusMesh = TorusMesh.new()
			torus.inner_radius = inner
			torus.outer_radius = outer
			result = torus
		"plane":
			var plane: PlaneMesh = PlaneMesh.new()
			plane.size = Vector2(size.x, size.z)
			result = plane
		_:
			var box: BoxMesh = BoxMesh.new()
			box.size = size
			result = box
	_meshes[key] = result
	return result


static func material(color: Color, opts: Dictionary = {}) -> StandardMaterial3D:
	var tint: Color = color
	var alpha: Variant = opts.get("alpha", color.a < 1.0)
	# 布林值切換透明；數值則乘上原色的 alpha，供淡出使用。
	var transparent: bool = color.a < 1.0
	if alpha is bool:
		transparent = transparent or bool(alpha)
	else:
		tint.a *= clampf(float(alpha), 0.0, 1.0)
		transparent = tint.a < 1.0
	var unshaded: bool = bool(opts.get("unshaded", false))
	var no_depth: bool = bool(opts.get("no_depth", false))
	var priority: int = clampi(int(opts.get("priority", 0)),
		Material.RENDER_PRIORITY_MIN, Material.RENDER_PRIORITY_MAX)
	var key: String = var_to_str([tint, transparent, unshaded, no_depth, priority])
	if _materials.has(key):
		return _materials[key]
	var result: StandardMaterial3D = StandardMaterial3D.new()
	result.albedo_color = tint
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unshaded else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if transparent else BaseMaterial3D.TRANSPARENCY_DISABLED
	result.no_depth_test = no_depth
	result.render_priority = priority
	_materials[key] = result
	return result


## 不透明物共用的一份材質；fade < 1 是另一份半透明的（看穿建築用）。
static func solid(fade: float = 1.0) -> ShaderMaterial:
	var key: String = "solid %.2f" % fade
	if not _materials.has(key):
		var created: ShaderMaterial = ShaderMaterial.new()
		created.shader = OPAQUE if fade >= 1.0 else FADING
		if fade < 1.0:
			created.set_shader_parameter("fade", fade)
		_materials[key] = created
	return _materials[key]


## 陰影裡剩多少光，換環境時設一次。
static func set_shade(up: Vector3, down: Vector3, fades: Array) -> void:
	for fade in fades:
		solid(fade).set_shader_parameter("shade_up", up)
		solid(fade).set_shader_parameter("shade_down", down)


## 很多列塊合成一張網格；key 相同就重用。
static func solids(key: String, rows: Array, scale: Vector3, paint: Dictionary) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = Solid.build(rows, scale, paint)
	return _meshes[key]


static func clear_cache() -> void:
	_meshes.clear()
	_materials.clear()
	# 未知類型的警告每個程序只印一次，不隨資源快取重設。


static func mesh_size(def: Dictionary) -> Vector3:
	# 純尺寸計算，不建立網格，供 summary 使用。
	match str(def.get("type", "box")):
		"cyl":
			var diameter: float = float(def.get("radius", 0.5)) * 2.0
			return Vector3(diameter, float(def.get("length", def.get("height", 1.0))), diameter)
		"torus":
			var outer: float = float(def.get("outer_radius", 1.0))
			var inner: float = float(def.get("inner_radius", 0.5))
			return Vector3(outer * 2.0, outer - inner, outer * 2.0)
		"plane":
			var value: Variant = def.get("size", Vector2.ONE)
			if value is Vector2:
				return Vector3(value.x, 0.0, value.y)
			if value is Vector3:
				return Vector3(value.x, 0.0, value.z)
			return Vector3(float(value[0]), 0.0, float(value[-1]))
		_:
			return vector3(def.get("size", Vector3.ONE))


static func vector3(value: Variant) -> Vector3:
	if value is Vector3:
		return value
	return Vector3(float(value[0]), float(value[1]), float(value[2]))
