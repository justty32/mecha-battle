extends "res://tools/snapshot3d.gd"
## Linux 離屏 3D 出圖（由 dev/snapshot3d.sh 啟動）；存圖、輪播沿用 snapshot3d.gd。
## game：現有遊戲畫面，每個情境 × 每個鏡頭預設一張。
## style：執行期用 GLTFDocument 從絕對路徑載入外部 .glb（不進 game/），排兩軍對陣出圖並量數字。
## 用法：--path game --script res://tools/style_preview.gd -- game --out=<絕對夾> [--scenario=space|sea|squads]
##   … -- style --out=<絕對夾> --folder=<絕對夾> [--front=-y|+y|+x|-x] [--cell-m=<一格幾公尺>]

const ScenarioLayers = preload("res://data/scenario_layers.gd")
const ScenarioSquads = preload("res://data/scenario_squads.gd")
const Coords3 = preload("res://view3d/coords3d.gd")
const Models = preload("res://tools/style_models.gd")

const WAIT_FRAMES := 8
const SIDE := 8            # 對陣圖每方台數
const CROWD_SIDE := 20     # 量幀時間時每方台數（共 40）
const MANUAL := 1 << 40      # style 自己排流程；讓父類的倒數輪播永遠不到期
const WARM_FRAMES := 30
const TIMED_FRAMES := 120
const LINEUP := {"yaw": 60.0, "pitch": 18.0, "gap": 1.25, "margin": 1.25}
const BLANK_LEVELS := 6      # 全圖取樣明暗差（0–255）低於此值＝空白或全黑
const BUILDINGS := [
	{"kind": "block", "cell": Vector2i(23, 7), "team": -1},
	{"kind": "cover", "cell": Vector2i(23, 12), "team": -1},
	{"kind": "cover", "cell": Vector2i(23, 19), "team": -1},
]

var _scenario: String = ""
var _opts: Dictionary = {}
var _models: Array = []
var _widest: float = 0.0   # 全夾最寬、最高（格）
var _tallest: float = 0.0
var _scale: float = 1.0    # 模型公尺 → 遊戲格
var _troops: Node3D
var _tints: Dictionary = {}


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var what: String = args[0] if args.size() > 0 else ""
	for arg in args.slice(1):
		_opts[arg.get_slice("=", 0)] = arg.substr(arg.find("=") + 1)
	_output = _opts.get("--out", "")
	_scenario = _opts.get("--scenario", "")
	if not what in ["game", "style"] or not _output.is_absolute_path() \
			or not _scenario in ["", "space", "sea", "squads"] or not Models.FRONT_YAW.has(_opts.get("--front", "-y")):
		_say("FAIL 引數不對：%s" % " ".join(args))
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	_method = "xvfb"
	_wait = WAIT_FRAMES
	if what == "style":
		_left = MANUAL
		_run_style()
		return
	for scene in SCENES:
		for preset in D3.data().camera.order:
			_jobs.append({"scene": scene if _scenario.is_empty() else "%s-%s" % [_scenario, scene],
				"preset": preset, "combat": scene == "combat"})
	_next_job()


func _next_job() -> void:
	if _jobs.is_empty():
		super()
		return
	var defs: Dictionary = Defs.data()
	var layout: Dictionary = Scenario.data()
	if _scenario == "squads":
		layout = ScenarioSquads.data()
	elif not _scenario.is_empty():
		layout = ScenarioLayers.data(_scenario)
	_open_view(layout, String(_jobs[0].preset),
		int(round(defs.tick_hz * defs.points.capture_s)) if _jobs[0].combat else 0)
	_left = _wait


func _open_view(layout: Dictionary, preset: String, ticks: int) -> void:
	var world = load("res://sim/sim_world.gd").create(Defs.data(), Switches.defaults(), layout)
	for tick in range(ticks):
		world.step()
	world.take_events()
	_view = WorldView3D.new()
	_view.name = "WorldView3D"
	root.add_child(_view)
	_view.clock = {"paused": true, "speed": 1.0, "step_requests": 0, "alpha": 1.0}
	_view.world = world
	_view.proj.apply_preset(preset)


func _save_image(path: String) -> bool:
	if DisplayServer.get_name() == "headless":
		_say("FAIL headless 沒有畫面，要經 dev/snapshot3d.sh 跑")
		return false
	if is_blank(root.get_texture().get_image()):
		_say("FAIL 圖是空白或全黑：" + path)
		return false
	return super(path)


static func is_blank(image: Image) -> bool:
	if image == null or image.is_empty():
		return true
	var small: Image = image.duplicate()
	small.convert(Image.FORMAT_L8)
	small.resize(64, 36, Image.INTERPOLATE_NEAREST)
	var levels: Array = Array(small.get_data())
	return levels.max() - levels.min() < BLANK_LEVELS


# ---- style ----

func _run_style() -> void:
	var folder: String = _opts.get("--folder", "")
	await process_frame  # _initialize 當下 root 還沒進樹，量不到 global_transform
	var loaded: Dictionary = Models.load_folder(folder, _opts.get("--front", "-y"), root)
	_models = loaded.models
	for line in loaded.lines:
		_say(line)
	if loaded.broken > 0 or _models.is_empty():
		_finish("%d 個 .glb 載不進來，沒有出圖" % loaded.broken if loaded.broken > 0 else "夾裡沒有 .glb：" + folder)
		return
	for model in _models:
		_tallest = maxf(_tallest, model.box.size.y)
		_widest = maxf(_widest, maxf(model.box.size.x, model.box.size.z))
	var cell_m: float = float(_opts.get("--cell-m", _tallest / float(Defs.data().frames.heavy.height)))
	_say("比例 1 格=%.3f 公尺（缺省：最高的一台縮成遊戲重型機高）；前方=Blender %s" % [cell_m, _opts.get("--front", "-y")])
	_scale = 1.0 / cell_m
	_tallest *= _scale
	_widest *= _scale
	_open_view({"units": [], "buildings": BUILDINGS, "points": []}, "persp55", 0)
	_troops = Node3D.new()
	root.add_child(_troops)
	await _shoot("battle", _army.bind(SIDE, 3, 2.8))
	await _shoot("closeup", _lineup)
	await _shoot("crowd40", _army.bind(CROWD_SIDE, 5, 2.4))
	await _time_frames()
	_finish("" if _fails == 0 else "%d 張圖沒存成" % _fails)


func _finish(problem: String) -> void:
	_say("OK models=%d" % _models.size() if problem.is_empty() else "FAIL " + problem)
	for model in _models:
		model.scene.free()
	if _troops != null:
		_troops.free()
		_view.free()
	_view = null
	_tints.clear()
	Mats.clear_cache()
	quit(0 if problem.is_empty() else 1)


func _shoot(label: String, arrange: Callable) -> void:
	for child in _troops.get_children():
		child.free()
	_view.proj.reset()
	arrange.call()
	for frame in range(WAIT_FRAMES):
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = _output.path_join("style-%s-%s.png" % [String(_opts["--folder"]).get_file(), label])
	if _save_image(path):
		_say("SAVED %s %dx%d" % [path, root.size.x, root.size.y])
	else:
		_fails += 1


func _time_frames() -> void:
	# 只量畫、不貼到視窗：xvfb 用 CPU 搬圖，每幀多花二十幾毫秒，實機沒有。
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	for frame in range(WARM_FRAMES):
		RenderingServer.force_draw(false)
	var gpu: float = 0.0
	var began: int = Time.get_ticks_usec()
	for frame in range(TIMED_FRAMES):
		RenderingServer.force_draw(false)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	_say("FRAME units=%d frames=%d avg_ms=%.2f gpu_ms=%.2f draw_calls=%d on %s" % [
		_troops.get_child_count(), TIMED_FRAMES, (Time.get_ticks_usec() - began) / 1000.0 / TIMED_FRAMES, gpu / TIMED_FRAMES,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_video_adapter_name()])


func _army(per_side: int, rows: int, spacing: float) -> void:
	var center: Vector2 = _view.proj.map_size * 0.5
	for team in [0, 1]:
		var side: float = -1.0 if team == 0 else 1.0
		for index in range(per_side):
			var column: int = index / rows
			var row: float = index % rows - (rows - 1) * 0.5 + (0.5 if column % 2 == 1 else 0.0)
			var offset: Vector2 = Vector2(side * (1.0 + column) * spacing, row * spacing)
			_spawn(index % _models.size(), team, center + offset, 0.0 if team == 0 else PI)


func _lineup() -> void:
	# 每種一台並排，斜前方低角度；只有一種時兩陣營各放一台。
	var count: int = maxi(_models.size(), 2)
	var rig = _view.proj
	var yaw: float = deg_to_rad(LINEUP.yaw)
	var pitch: float = deg_to_rad(LINEUP.pitch)
	var right: Vector2 = Vector2(cos(yaw), -sin(yaw))
	var center: Vector2 = Vector2(rig.map_size.x * 0.75, rig.map_size.y * 0.5)
	for index in range(count):
		_spawn(index % _models.size(), index % 2, center + right * (index - (count - 1) * 0.5) * _widest * LINEUP.gap, 0.0)
	var span: float = maxf(count * _widest * LINEUP.gap * root.size.y / root.size.x, _tallest) * LINEUP.margin
	# 鏡頭注視點固定在地面，往後推到視線剛好穿過半身高。
	var lift: float = _tallest * 0.5
	rig.yaw = LINEUP.yaw
	rig.pitch = LINEUP.pitch
	rig.focus = center - Vector2(sin(yaw), cos(yaw)) * lift / tan(pitch)
	rig.distance = span * 0.5 / tan(deg_to_rad(rig.fov) * 0.5) + lift / sin(pitch) + _widest * 0.5


func _spawn(which: int, team: int, at: Vector2, facing: float) -> void:
	var model: Dictionary = _models[which]
	var unit: Node3D = Node3D.new()
	unit.position = Coords3.to_world(at)
	unit.rotation.y = Coords3.yaw_of(facing)
	_troops.add_child(unit)
	var body: Node3D = model.scene.duplicate()
	unit.add_child(body)
	body.transform = Transform3D(Basis.from_scale(Vector3.ONE * _scale), -model.anchor * _scale) * model.turn * body.transform
	for mesh in Models.meshes(body):
		for surface in range(mesh.mesh.get_surface_count()):
			var source: Material = mesh.get_active_material(surface)
			if source is BaseMaterial3D and source.resource_name.to_lower().begins_with("team"):
				mesh.set_surface_override_material(surface, _tint(source, team))
	# 腳下陣營環與朝前的小三角：朝向錯一眼看得出來。
	var radius: float = maxf(model.box.size.x, model.box.size.z) * _scale * 0.5
	var paint: Material = Mats.material(Mats.team_color(team, D3.data()), {"unshaded": true})
	_mark(unit, {"type": "torus", "inner_radius": radius - 0.06, "outer_radius": radius}, Transform3D(), paint)
	_mark(unit, {"type": "prism", "size": Vector3(0.4, 0.3, 0.02)},
		Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(radius + 0.2, 0.02, 0.0)), paint)


func _mark(unit: Node3D, shape: Dictionary, at: Transform3D, paint: Material) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = Mats.mesh(shape)
	node.material_override = paint
	node.transform = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unit.add_child(node)


func _tint(source: BaseMaterial3D, team: int) -> Material:
	var key: String = "%d/%d" % [source.get_instance_id(), team]
	if not _tints.has(key):
		_tints[key] = source.duplicate()
		_tints[key].albedo_color = Mats.team_color(team, D3.data())
	return _tints[key]


func _say(text: String) -> void:
	print("STYLE " + text)
