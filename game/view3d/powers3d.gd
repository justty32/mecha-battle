extends Node3D
## 靈能、狀態、區域、放招的 3D 外觀；要換長相就整支換掉，別處不用動。2D 的是 view/draw_powers.gd，吃同一份資料。
## 入口：每幀 sync(host, node, items)，一個 item 一個子節點；多的當場釋放，沒有 item 時連這個節點也不留。
## item 的寫法見 view/draw_powers.gd 檔頭（資料由 view/power_feed.gd 給）；不記放招的狀態，只看 item 的 t 與 left。
## 某招、某狀態要自己的樣子：在 _spell、_status 的 match 加一條 id；沒寫的走預設。
## 目前只有發光的薄片（邊緣漸淡的環、帶、圓盤、淡色殼），是佔位。區域的秒數與靈能條由 overlay3d.gd 畫。

const Flat = preload("res://view/draw_powers.gd")

const LIFE_S := 0.35
const LIFT := 0.03  # 離地一點，不和地板、格線搶

var _vertices: PackedVector3Array = []
var _colors: PackedColorArray = []
var _cache: Dictionary = {}  # 不隨時間變的網格只建一次；跟著這個節點一起消失
var _material: StandardMaterial3D = StandardMaterial3D.new()


static func sync(host: Node3D, node: Node3D, items: Array) -> Node3D:
	if items.is_empty():
		return clear(node)
	if node == null:
		node = new()
		node.name = "Powers"
		host.add_child(node)
	node.show_items(items)
	return node


static func clear(node: Node3D) -> Node3D:
	if node != null:
		node.get_parent().remove_child(node)
		node.free()
	return null


func _init() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.render_priority = 1


func show_items(items: Array) -> void:
	while get_child_count() > items.size():
		var extra: Node = get_child(-1)
		remove_child(extra)
		extra.free()
	while get_child_count() < items.size():
		var created: MeshInstance3D = MeshInstance3D.new()
		created.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		created.material_override = _material
		add_child(created)
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var instance: MeshInstance3D = get_child(i)
		if item.kind == "spell":
			_spell(item)
			instance.mesh = _take_mesh()
			instance.transform = Transform3D.IDENTITY
			continue
		var key: Array = [item.kind, item.id, item.r, item.color, item.get("h"), item.get("index"), item.get("frozen"), item.get("ok")]
		if not _cache.has(key):
			_still(item)
			_cache[key] = _take_mesh()
		instance.mesh = _cache[key]
		instance.transform = Transform3D(Basis(Vector3.UP, -item.get("yaw", 0.0)), item.at + Vector3.UP * LIFT)


## 不隨時間變的項目，以原點為中心。
func _still(item: Dictionary) -> void:
	match item.kind:
		"status": _status(item)
		"zone":
			_disc(Vector3.ZERO, item.r, item.color, 0.2, 0.4)
			_ring(Vector3.ZERO, item.r, 0.3, item.color)
		"range": _ring(Vector3.ZERO, item.r, 0.2 if item.ok else 0.12, item.color if item.ok else Flat.BAD)
		"area":
			_disc(Vector3.ZERO, item.r, item.color if item.ok else Flat.BAD, 0.1, 0.3)
			_ring(Vector3.ZERO, item.r, 0.2, item.color if item.ok else Flat.BAD)


func _status(item: Dictionary) -> void:
	match item.id:
		_:
			_ring(Vector3.ZERO, item.r * 1.7 + 0.22 * item.index, 0.2, item.color)
			if item.frozen:
				_shell(Vector3(item.r, item.h * 0.5, item.r) * 1.15, Color(0.9, 0.98, 1.0))


func _spell(item: Dictionary) -> void:
	var k: float = item.t / LIFE_S
	var color: Color = Color(item.color, 1.0 - k * k)
	var end: Vector3 = item.points[-1]
	match item.id:
		_:
			match item.shape:
				"circle":
					var r: float = item.r * lerpf(0.3, 1.0, sqrt(k))
					_disc(end + Vector3.UP * LIFT, r, color, 0.05, 0.5)
					_ring(end + Vector3.UP * LIFT, r, 0.5, color)
				"fizzle":
					_disc(end, lerpf(0.3, 0.8, k), Color(0.7, 0.7, 0.7, color.a), 0.8, 0.0)
				"chain":
					for i in range(1, item.points.size()):
						_band(Flat.zigzag(item.points[i - 1], item.points[i]), 0.6, color)
						_disc(item.points[i], 0.8, color, 0.9, 0.0)
				_:
					_band([item.points[0], end], 0.6, color)
					_disc(end, lerpf(0.5, 1.1, k), color, 0.9, 0.0)
					_ring(end, lerpf(0.3, 1.1, k), 0.3, color)


## 水平的發光帶：中間白，往兩側淡掉。
func _band(points: Array, width: float, color: Color) -> void:
	for i in range(1, points.size()):
		var way: Vector3 = (points[i] - points[i - 1]).normalized()
		var side: Vector3 = way.cross(Vector3.UP).normalized() * width * 0.5
		for sign in [1.0, -1.0]:
			_strip(points[i - 1], points[i], side * sign, color)


## 從 a–b 這條線往 side 淡出：白芯、本色、透明。
func _strip(a: Vector3, b: Vector3, side: Vector3, color: Color) -> void:
	var core: Color = Color(1.0, 1.0, 1.0, color.a)
	var clear_color: Color = Color(color, 0.0)
	_quad(a, b, b + side * 0.15, a + side * 0.15, core, core)
	_quad(a + side * 0.15, b + side * 0.15, b + side * 0.4, a + side * 0.4, color, color)
	_quad(a + side * 0.4, b + side * 0.4, b + side, a + side, color, clear_color)


## 貼地的發光環：線在半徑 r，往內外兩側淡掉。
func _ring(at: Vector3, r: float, width: float, color: Color) -> void:
	var sides: int = clampi(roundi(r * 16.0), 32, 96)
	for i in range(sides):
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides)
		var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / sides)
		for edge in [0.5, -0.5]:
			var mid: float = width * edge * 0.45
			_quad(at + a * r, at + b * r, at + b * (r + mid), at + a * (r + mid), color, color)
			_quad(at + a * (r + mid), at + b * (r + mid), at + b * (r + width * edge), at + a * (r + width * edge), color, Color(color, 0.0))


## 圓盤：透明度從圓心的 inner 漸變到邊緣的 outer（乘在顏色的透明度上）。
func _disc(at: Vector3, r: float, color: Color, inner: float, outer: float) -> void:
	var sides: int = clampi(roundi(r * 16.0), 32, 96)
	for i in range(sides):
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides) * r
		var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / sides) * r
		_quad(at, at, at + b, at + a, Color(color, color.a * inner), Color(color, color.a * outer))


## 罩住機體的淡色殼：四面加頂，每面中間透、邊緣亮；half 是半邊長。
func _shell(half: Vector3, color: Color) -> void:
	for face in [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
			[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.BACK, Vector3.RIGHT, Vector3.UP]]:
		var mid: Vector3 = (face[0] + Vector3.UP) * half
		var u: Vector3 = face[1] * half
		var v: Vector3 = face[2] * half
		var corners: Array = [mid - u - v, mid + u - v, mid + u + v, mid - u + v]
		for i in range(4):
			var a: Vector3 = corners[i]
			var b: Vector3 = corners[(i + 1) % 4]
			_quad(a, b, b.lerp(mid, 0.25), a.lerp(mid, 0.25), Color(color, 0.95), Color(color, 0.3))
			_quad(a.lerp(mid, 0.25), b.lerp(mid, 0.25), mid, mid, Color(color, 0.3), Color(color, 0.2))


## a、b 用 near 色，c、d 用 far 色。
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, near: Color, far: Color) -> void:
	_vertices.append_array([a, b, c, a, c, d])
	_colors.append_array([near, near, far, near, far, far])


func _take_mesh() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_vertices = PackedVector3Array()
	_colors = PackedColorArray()
	return mesh
