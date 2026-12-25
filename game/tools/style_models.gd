extends RefCounted
## 執行期載入外部 .glb（絕對路徑，不進 game/ 匯入）並量三角面、材質、尺寸；style_preview.gd 使用。
## 回傳的 scene 由呼叫端釋放；壞檔回 {"error": 原因}。

## Blender 裡機體面向的軸 → 轉到遊戲前方 +X 要繞 Y 幾度（glTF 匯出把 Blender -Y 變成 +Z）。
const FRONT_YAW := {"-y": 90.0, "+y": -90.0, "+x": 0.0, "-x": 180.0}
const ANCHOR_SLACK := 0.03  # 腳底離原點超過身高這個比例就移正


static func load_folder(folder: String, front: String, tree_root: Node) -> Dictionary:
	var files: Array = Array(DirAccess.get_files_at(folder)).filter(
		func(file: String) -> bool: return file.get_extension().to_lower() == "glb")
	files.sort()
	var result: Dictionary = {"models": [], "lines": PackedStringArray(), "broken": 0}
	for file in files:
		var model: Dictionary = load_glb(folder.path_join(file), front, tree_root)
		if model.has("error"):
			result.broken += 1
			result.lines.append("BROKEN %s：%s" % [file, model.error])
			continue
		result.models.append(model)
		var size: Vector3 = model.box.size
		result.lines.append("MODEL %s triangles=%d materials=%d surfaces=%d size_m=寬%.2f×高%.2f×長%.2f load_ms=%.1f" % [
			file, model.triangles, model.materials, model.surfaces, size.z, size.y, size.x, model.ms])
		if model.anchor != Vector3.ZERO:
			result.lines.append("WARN %s 原點不在兩腳中間的地面，已移正 %s 公尺" % [file, model.anchor.snappedf(0.01)])
	return result


static func load_glb(path: String, front: String, tree_root: Node) -> Dictionary:
	var began: int = Time.get_ticks_usec()
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.size() < 20 or bytes.slice(0, 4).get_string_from_ascii() != "glTF":
		return {"error": "不是 GLB（檔頭不是 glTF，共 %d bytes）" % bytes.size()}
	if bytes.decode_u32(8) != bytes.size():
		return {"error": "檔案不完整（檔頭寫 %d bytes，實際 %d）" % [bytes.decode_u32(8), bytes.size()]}
	var state: GLTFState = GLTFState.new()
	var document: GLTFDocument = GLTFDocument.new()
	var code: int = document.append_from_file(path, state)
	var scene: Node3D = document.generate_scene(state) as Node3D if code == OK else null
	if scene == null:
		return {"error": "GLTFDocument 讀不了（%s）" % error_string(code)}
	for extra in scene.find_children("*", "Light3D", true, false) + scene.find_children("*", "Camera3D", true, false):
		extra.free()
	var model: Dictionary = {"scene": scene, "triangles": 0, "surfaces": 0, "box": AABB(), "anchor": Vector3.ZERO,
		"ms": (Time.get_ticks_usec() - began) / 1000.0,
		"turn": Transform3D(Basis(Vector3.UP, deg_to_rad(FRONT_YAW[front])), Vector3.ZERO)}
	var materials: Dictionary = {}
	tree_root.add_child(scene)  # 進樹才有 global_transform；量完就拿出來
	for mesh in meshes(scene):
		var box: AABB = model.turn * mesh.global_transform * mesh.mesh.get_aabb()
		model.box = box if model.surfaces == 0 else model.box.merge(box)
		for surface in range(mesh.mesh.get_surface_count()):
			var indices: int = mesh.mesh.surface_get_array_index_len(surface)
			model.triangles += (indices if indices > 0 else mesh.mesh.surface_get_array_len(surface)) / 3
			materials[mesh.get_active_material(surface)] = true
			model.surfaces += 1
	tree_root.remove_child(scene)
	model.materials = materials.size()
	if model.triangles == 0 or model.box.size.y <= 0.0:
		scene.free()
		return {"error": "裡面沒有網格（triangles=%d）" % model.triangles}
	# 原點應在腳底、落在機身範圍內；偏了就移正並警告，免得浮空或跑出畫面。
	var low: Vector3 = model.box.position
	if absf(low.y) > model.box.size.y * ANCHOR_SLACK:
		model.anchor.y = low.y
	if not Rect2(low.x, low.z, model.box.size.x, model.box.size.z).has_point(Vector2.ZERO):
		model.anchor += Vector3(model.box.get_center().x, 0.0, model.box.get_center().z)
	return model


static func meshes(body: Node) -> Array:
	var found: Array = body.find_children("*", "MeshInstance3D", true, false)
	return found + [body] if body is MeshInstance3D else found
