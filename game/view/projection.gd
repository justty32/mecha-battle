extends RefCounted
## cam 使用投影後、縮放前的像素；其餘世界座標一律是格。

var cfg: Dictionary = {}
var cam: Vector2 = Vector2.ZERO
var zoom: float = 1.0
var ky: float = 1.0
var kz: float = 0.5
var theta: float = 0.0
var mode: String = "tilt"
var preset_name: String = ""
var preset_index: int = 0


func _init(defs: Dictionary) -> void:
	cfg = defs.view.duplicate(true)
	set_preset(0)


func set_preset(index: int) -> void:
	preset_index = posmod(index, cfg.presets.size())
	var preset: Dictionary = cfg.presets[preset_index]
	mode = preset.mode
	preset_name = preset.name
	if mode == "square":
		ky = preset.ky
		kz = preset.kz
	else:
		theta = preset.theta
		_update_angle()


func adjust_angle(direction: float) -> void:
	mode = "tilt"
	theta = clampf(theta + direction * cfg.theta_step, cfg.theta_min, cfg.theta_max)
	preset_name = "custom"
	_update_angle()


func _update_angle() -> void:
	ky = sin(deg_to_rad(theta))
	kz = cos(deg_to_rad(theta))


func project(pos: Vector2, height: float = 0.0) -> Vector2:
	return (Vector2(pos.x, pos.y * ky - height * kz) * cfg.cell_px - cam) * zoom


func ground(screen: Vector2) -> Vector2:
	var p: Vector2 = (screen / zoom + cam) / cfg.cell_px
	return Vector2(p.x, p.y / ky)


func zoom_at(screen: Vector2, factor: float) -> void:
	var anchor: Vector2 = screen / zoom + cam
	zoom = clampf(zoom * factor, cfg.zoom_min, cfg.zoom_max)
	cam = anchor - screen / zoom


func fit(map_size: Vector2i, area: Rect2) -> void:
	var extent: Vector2 = Vector2(map_size) * cfg.cell_px * Vector2(1.0, ky)
	zoom = clampf(minf(area.size.x / extent.x, area.size.y / extent.y), cfg.zoom_min, cfg.zoom_max)
	cam = extent * 0.5 - area.get_center() / zoom


func hud_lines() -> PackedStringArray:
	return PackedStringArray(["KY %.3f KZ %.3f ANGLE %s" % [ky, kz, str(theta) if mode == "tilt" else "N/A"]])


static func unit_pos(unit, alpha: float = 1.0) -> Vector2:
	return unit.prev_pos.lerp(unit.pos, clampf(alpha, 0.0, 1.0))


static func unit_alt(u, alpha: float) -> float:
	var value: Variant = u.get("alt")
	var alt: float = 0.0 if value == null else float(value)
	var previous: Variant = u.get("prev_alt")
	var prev_alt: float = alt if previous == null else float(previous)
	return lerpf(prev_alt, alt, alpha)
