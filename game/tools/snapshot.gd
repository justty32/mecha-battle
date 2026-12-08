extends SceneTree
## fixture 不載入 sim；sim 分支只在執行時依跨線契約 load。

const Defs = preload("res://data/defs.gd")
const Switches = preload("res://data/switches.gd")
const Scenario = preload("res://data/scenario.gd")
const Proj = preload("res://view/projection.gd")
const Selection = preload("res://view/selection.gd")
const DrawList = preload("res://view/draw_list.gd")
const Svg = preload("res://view/svg_backend.gd")
const Hud = preload("res://view/hud.gd")

const NAMES = ["start-tilt45", "start-tilt60", "start-tilt30", "start-square", "combat", "occluded", "placement"]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var output: String = ""
	var source: String = "fixture"
	var index: int = 0
	while index < args.size():
		if args[index] == "--out" and index + 1 < args.size():
			index += 1
			output = args[index]
		elif args[index].begins_with("--source="):
			source = args[index].trim_prefix("--source=")
		else:
			push_error("SNAPSHOT: unknown or incomplete argument: " + args[index])
			quit(1)
			return
		index += 1
	var repo: String = ProjectSettings.globalize_path("res://").replace("\\", "/").trim_suffix("/").get_base_dir()
	var expected: String = repo.path_join(".local/snapshots").simplify_path()
	output = output.replace("\\", "/").simplify_path().trim_suffix("/")
	if source not in ["fixture", "sim"] or not output.is_absolute_path() or output.to_lower() != expected.to_lower():
		push_error("SNAPSHOT: use --out <repo>/.local/snapshots --source=fixture|sim")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("SNAPSHOT: cannot create " + output)
		quit(1)
		return
	var defs: Dictionary = Defs.data()
	var fails: int = 0
	for name in NAMES:
		var prims: Array = _scene(name, source, defs)
		if prims.is_empty() or not _save(name, prims, output, defs.view.snapshot_size):
			fails += 1
	print("SNAPSHOT %s source=%s failures=%d" % ["OK" if fails == 0 else "FAIL", source, fails])
	quit(fails)


func _scene(name: String, source: String, defs: Dictionary) -> Array:
	var scenario: Dictionary = _scenario(name, defs)
	var world
	var tracers: Array = []
	if source == "sim":
		var script = load("res://sim/sim_world.gd")
		if script == null or not script.can_instantiate():
			push_error("SNAPSHOT: sim source unavailable")
			return []
		world = script.create(defs, Switches.defaults(), scenario)
		if world == null:
			return []
		if name == "combat":
			for tick in range(int(round(defs.tick_hz * defs.points.capture_s))):
				world.step()
				for event in world.take_events():
					if event.type == "shot":
						var shot: Dictionary = event.duplicate(true)
						shot["expires"] = world.tick + int(ceil(defs.tick_hz * defs.view.tracer_s))
						tracers.append(shot)
			tracers = tracers.filter(func(event): return event.expires >= world.tick)
	else:
		world = _fixture(defs, scenario)
	var clock: Dictionary = {"paused": true, "speed": 1.0, "step_requests": 0, "alpha": 1.0}
	var selection = Selection.new()
	var proj = Proj.new(defs)
	var size: Vector2 = Vector2(defs.view.snapshot_size)
	var area: Rect2 = Hud.layout(defs, size).map_area
	if name.begins_with("start-"):
		for i in range(defs.view.presets.size()):
			if name == "start-" + defs.view.presets[i].name:
				proj.set_preset(i)
		proj.fit(defs.map_size, area)
	else:
		var focus: Vector2 = scenario.points[1].pos
		if name in ["occluded", "placement"]:
			focus = Vector2(scenario.buildings[0].cell) + Vector2(defs.buildings.block.size) * 0.5
		proj.cam = Vector2(focus.x, focus.y * proj.ky) * defs.view.cell_px - area.get_center() / proj.zoom
	if name == "combat":
		for u in world.units:
			if u.team == 0 and selection.ids.size() < defs.buildings.block.size.x:
				selection.ids.append(u.id)
		if source == "fixture":
			_fixture_combat(world, selection, tracers)
		clock.paused = false
	if name == "occluded":
		selection.ids.append(world.units[0].id)
	var ui: Dictionary = {"show_debug": false, "show_occluded": true, "box_rect": Rect2(),
		"placement": {}, "tracers": tracers, "hud_lines": Hud.lines(world, clock, proj, selection)}
	if name == "placement":
		var blocked: Vector2i = scenario.buildings[0].cell
		var valid: Vector2i = blocked - Vector2i(defs.buildings.block.size.x + 1, 0)
		ui.placement = {"kind": "block", "cell": valid, "ok": true}
		ui.hud_lines.append("GREEN VALID / RED BLOCKED")
		var prims: Array = DrawList.build(world, clock, proj, selection, ui)
		ui.placement = {"kind": "block", "cell": blocked, "ok": false}
		# 同一份建清單邏輯產生兩個預覽；兩者都留在物件上方的疊加層。
		for p in DrawList.build(world, clock, proj, selection, ui):
			if p.has("placement_preview"):
				for i in range(prims.size()):
					if prims[i].get("placement_preview", "") == p.placement_preview:
						prims.insert(i + 1, p)
						break
		return prims
	return DrawList.build(world, clock, proj, selection, ui)


func _scenario(name: String, defs: Dictionary) -> Dictionary:
	var scenario: Dictionary = Scenario.data().duplicate(true)
	if name == "combat":
		var center: Vector2 = scenario.points[1].pos
		var distance: float = defs.weapons.rifle.range * 0.5
		var enemy_start: int = scenario.units.size() >> 1
		for i in range(defs.buildings.block.size.x):
			var offset: Vector2 = Vector2(distance, (float(i) - 0.5) * (defs.buildings.block.size.y + defs.buildings.block.size.y))
			scenario.units[i].pos = center + Vector2(-offset.x, offset.y)
			scenario.units[enemy_start + i].pos = center + offset
	elif name == "occluded":
		var b: Dictionary = scenario.buildings[0]
		var u: Dictionary = scenario.units[0]
		u.pos = Vector2(b.cell) + Vector2(defs.buildings[b.kind].size.x * 0.5,
			-defs.frames[u.kind].radius - defs.move.sep_margin)
	return scenario


func _fixture(defs: Dictionary, scenario: Dictionary) -> Dictionary:
	var cfg: Dictionary = defs.duplicate(true)
	cfg.merge(Switches.defaults(), true)
	var world: Dictionary = {"cfg": cfg, "tick": 0, "dt": 1.0 / defs.tick_hz,
		"grid": {"w": defs.map_size.x, "h": defs.map_size.y}, "units": [], "units_by_id": {},
		"buildings": [], "points": [], "winner": -1, "order_log": [], "path_epoch": 0}
	for entry in scenario.units:
		var frame: Dictionary = defs.frames[entry.kind]
		var u: Dictionary = entry.duplicate(true)
		u.merge({"id": world.units.size() + 1, "prev_pos": u.pos, "facing": 0.0 if u.team == 0 else PI,
			"radius": frame.radius, "height": frame.height, "hp": frame.hp, "max_hp": frame.hp,
			"speed": frame.speed, "weapons": [], "order": {}, "path": PackedVector2Array(), "path_i": 0,
			"target_id": -1, "suppression": 0.0, "alive": true, "stuck_ticks": 0})
		for kind in frame.weapons:
			u.weapons.append({"kind": kind, "cd_left": 0})
		world.units.append(u)
		world.units_by_id[u.id] = u
	for entry in scenario.buildings:
		var b: Dictionary = entry.duplicate(true)
		b.merge({"id": world.buildings.size() + 1, "size": defs.buildings[b.kind].size})
		world.buildings.append(b)
	for entry in scenario.points:
		var point: Dictionary = entry.duplicate(true)
		point.merge({"id": world.points.size() + 1, "owner": -1, "progress": 0.0})
		world.points.append(point)
	return world


func _fixture_combat(world: Dictionary, selection, tracers: Array) -> void:
	world.tick = int(round(world.cfg.tick_hz * world.cfg.points.capture_s))
	for id in selection.ids:
		var u: Dictionary = world.units_by_id[id]
		u.hp = int(u.max_hp * 0.5)
		var goal: Vector2 = u.pos + Vector2(world.cfg.weapons.rifle.range * 0.5, 0.0)
		u.order = {"type": "MOVE", "unit_ids": [id], "pos": goal}
		u.path = PackedVector2Array([u.pos.lerp(goal, 0.5), goal])
		for weapon in u.weapons:
			weapon.cd_left = int(round(world.cfg.tick_hz * world.cfg.weapons[weapon.kind].cooldown * 0.5))
		for enemy in world.units:
			if enemy.team != u.team and enemy.pos.y == u.pos.y:
				tracers.append({"type": "shot", "from": u.pos, "to": enemy.pos, "weapon": u.weapons[0].kind})
				break
	world.points[1].owner = 0
	world.points[1].progress = 0.5


func _save(name: String, prims: Array, output: String, size: Vector2i) -> bool:
	var svg: String = Svg.to_svg(prims, size)
	var svg_path: String = output.path_join(name + ".svg")
	var file: FileAccess = FileAccess.open(svg_path, FileAccess.WRITE)
	if file == null:
		push_error("SNAPSHOT: cannot write " + svg_path)
		return false
	file.store_string(svg)
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		push_error("SNAPSHOT: write failed " + svg_path)
		return false
	var image: Image = Image.new()
	error = image.load_svg_from_string(svg)
	if error == OK:
		error = image.save_png(output.path_join(name + ".png"))
	if error != OK:
		push_error("SNAPSHOT: PNG failed %s error=%d" % [name, error])
		return false
	print("SNAPSHOT SAVED " + name)
	return true
