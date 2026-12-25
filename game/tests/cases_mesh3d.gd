extends RefCounted
## T11 僅檢查 summary 的部件數、武器掛點及包圍盒；不建立呈現節點。

const Builder = preload("res://view3d/mech_builder.gd")
const Parts = preload("res://data/mech_parts.gd")
const EXPECTED_BASE_Y: float = 0.0
const EXPECTED_HEIGHT_SCALE: float = 1.0


func run(name: String, ctx: Dictionary) -> String:
	if name != "T11":
		return "SKIP: cases_mesh3d only handles T11"
	var parts: Dictionary = Parts.data()
	var defs: Dictionary = ctx.defs
	var epsilon: float = float(defs.view.verify_eps)
	for kind in ["light", "medium", "heavy"]:
		var frame: Dictionary = parts.frames[kind]
		var config: Dictionary = defs.frames[kind]
		var radius: float = float(config.radius)
		var height: float = float(config.height)
		var result: Dictionary = Builder.summary(kind, config.weapons, parts, radius, height)
		if result.parts != frame.parts.size():
			return "%s part count: got %s, expected %s" % [kind, result.parts, frame.parts.size()]
		var count: int = mini(config.weapons.size(), frame.mount_order.size())
		if result.weapons.size() != count:
			return "%s weapon count: got %s, expected %s" % [kind, result.weapons.size(), count]
		for index in range(count):
			var weapon: Dictionary = result.weapons[index]
			if weapon.kind != config.weapons[index] or weapon.mount != frame.mount_order[index]:
				return "%s weapon %s must be %s at %s" % [kind, index, config.weapons[index], frame.mount_order[index]]
		var body: AABB = result.body_aabb
		var total: AABB = result.aabb
		for box in [body, total]:
			if absf(box.position.y - EXPECTED_BASE_Y) > epsilon:
				return "%s base y: got %s, expected %s" % [kind, box.position.y, EXPECTED_BASE_Y]
			if absf(box.size.y - height * EXPECTED_HEIGHT_SCALE) > epsilon:
				return "%s height: got %s, expected %s" % [kind, box.size.y, height * EXPECTED_HEIGHT_SCALE]
		# 武器可伸出半徑；不含武器的 body_aabb 也只准肩與手伸到 OVERHANG 倍。
		if maxf(absf(body.position.x), absf(body.end.x)) > radius * Parts.OVERHANG + epsilon:
			return "%s body x exceeds radius %s × OVERHANG: %s" % [kind, radius, body]
		if maxf(absf(body.position.z), absf(body.end.z)) > radius * Parts.OVERHANG + epsilon:
			return "%s body z exceeds radius %s × OVERHANG: %s" % [kind, radius, body]
	return ""
